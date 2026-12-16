package com.scholarship.finder.service;

import nl.martijndwars.webpush.Notification;
import nl.martijndwars.webpush.PushService;
import org.apache.http.HttpResponse;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.security.Security;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;

/**
 * Generates in-app and Web Push (VAPID) deadline reminders for saved scholarships
 * at 7 days, 3 days, and 1 day before application_deadline.
 */
@Service
public class NotificationService {

    private static final Logger log = LoggerFactory.getLogger(NotificationService.class);

    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final String vapidPublicKey;
    private final String vapidPrivateKey;
    private final String vapidSubject;
    private PushService pushService;

    public NotificationService(JdbcTemplate jdbc,
                               NamedParameterJdbcTemplate namedJdbc,
                               @Value("${app.push.vapid-public-key:}") String vapidPublicKey,
                               @Value("${app.push.vapid-private-key:}") String vapidPrivateKey,
                               @Value("${app.push.vapid-subject:mailto:admin@scholarshipfinder.app}") String vapidSubject) {
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.vapidPublicKey = vapidPublicKey == null ? "" : vapidPublicKey.trim();
        this.vapidPrivateKey = vapidPrivateKey == null ? "" : vapidPrivateKey.trim();
        this.vapidSubject = vapidSubject == null ? "mailto:admin@scholarshipfinder.app" : vapidSubject.trim();
        initPushService();
    }

    private void initPushService() {
        if (!isPushConfigured()) {
            return;
        }
        try {
            if (Security.getProvider(BouncyCastleProvider.PROVIDER_NAME) == null) {
                Security.addProvider(new BouncyCastleProvider());
            }
            this.pushService = new PushService(vapidPublicKey, vapidPrivateKey, vapidSubject);
        } catch (Exception ex) {
            log.warn("Web Push could not be initialized: {}", ex.getMessage());
            this.pushService = null;
        }
    }

    public boolean isPushConfigured() {
        return !vapidPublicKey.isBlank() && !vapidPrivateKey.isBlank();
    }

    public String getVapidPublicKey() {
        return vapidPublicKey;
    }

    @Scheduled(cron = "0 0 */6 * * *")
    public void scheduledCheck() {
        com.scholarship.finder.config.SqlCaptureContext.set("scheduled", "Scheduled deadline notifications", "/internal/scheduler/notifications", "SCHEDULED");
        try {
            processDeadlineReminders(LocalDate.now(), null);
        } finally {
            com.scholarship.finder.config.SqlCaptureContext.clear();
        }
    }

    /**
     * Checks saved scholarships against referenceDate and creates reminders for
     * 7-day, 3-day, and 1-day intervals without creating duplicates.
     */
    public int processDeadlineReminders(LocalDate referenceDate, Integer onlyUserId) {
        String sql = """
                SELECT ss.user_id,
                       u.notifications_enabled,
                       u.remind_7_days,
                       u.remind_3_days,
                       u.remind_1_day,
                       s.id AS scholarship_id,
                       s.name AS scholarship_name,
                       s.application_deadline
                FROM saved_scholarships ss
                JOIN users u ON u.id = ss.user_id
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE u.notifications_enabled = 1
                  AND s.status = 'ACTIVE'
                  AND s.application_deadline IS NOT NULL
                """;

        MapSqlParameterSource params = new MapSqlParameterSource();
        if (onlyUserId != null) {
            sql += " AND ss.user_id = :userId ";
            params.addValue("userId", onlyUserId);
        }

        List<Map<String, Object>> rows = namedJdbc.queryForList(sql, params);
        int created = 0;

        for (Map<String, Object> row : rows) {
            Object deadlineObj = row.get("application_deadline");
            if (!(deadlineObj instanceof java.sql.Date sqlDate)) {
                continue;
            }
            LocalDate deadline = sqlDate.toLocalDate();
            long daysLeft = ChronoUnit.DAYS.between(referenceDate, deadline);

            int interval = 0;
            if (daysLeft == 7 && isTrue(row.get("remind_7_days"))) {
                interval = 7;
            } else if (daysLeft == 3 && isTrue(row.get("remind_3_days"))) {
                interval = 3;
            } else if (daysLeft == 1 && isTrue(row.get("remind_1_day"))) {
                interval = 1;
            }
            if (interval == 0) {
                continue;
            }

            int userId = ((Number) row.get("user_id")).intValue();
            int scholarshipId = ((Number) row.get("scholarship_id")).intValue();
            String scholarshipName = String.valueOf(row.get("scholarship_name"));
            String dayLabel = interval == 1 ? "1 day" : interval + " days";
            String title = "Scholarship Deadline Reminder";
            String message = "The application deadline for " + scholarshipName
                    + " is in " + dayLabel + ". Open the scholarship to review its details.";

            int inserted = jdbc.update("""
                    INSERT IGNORE INTO notifications
                        (user_id, scholarship_id, reminder_interval, title, message)
                    VALUES (?, ?, ?, ?, ?)
                    """, userId, scholarshipId, interval, title, message);

            if (inserted > 0) {
                created++;
                sendWebPush(userId, scholarshipId, title, message);
            }
        }
        return created;
    }

    private void sendWebPush(int userId, int scholarshipId, String title, String message) {
        if (pushService == null) {
            return;
        }
        List<Map<String, Object>> subs = jdbc.queryForList("""
                SELECT id, endpoint, p256dh, auth_key
                FROM push_subscriptions
                WHERE user_id = ?
                """, userId);
        if (subs.isEmpty()) {
            return;
        }

        String payload = "{\"title\":" + json(title)
                + ",\"body\":" + json(message)
                + ",\"url\":\"/browse.html?id=" + scholarshipId + "\"}";

        boolean anySent = false;
        for (Map<String, Object> sub : subs) {
            String endpoint = String.valueOf(sub.get("endpoint"));
            try {
                Notification notification = new Notification(
                        endpoint,
                        String.valueOf(sub.get("p256dh")),
                        String.valueOf(sub.get("auth_key")),
                        payload);
                HttpResponse response = pushService.send(notification);
                int status = response.getStatusLine().getStatusCode();
                if (status >= 200 && status < 300) {
                    anySent = true;
                } else if (status == 404 || status == 410) {
                    jdbc.update("DELETE FROM push_subscriptions WHERE endpoint = ?", endpoint);
                }
            } catch (Exception ex) {
                log.warn("Failed to send push to user {}: {}", userId, ex.getMessage());
            }
        }

        if (anySent) {
            jdbc.update("""
                    UPDATE notifications
                    SET push_sent = 1
                    WHERE user_id = ? AND scholarship_id = ?
                    """, userId, scholarshipId);
        }
    }

    private boolean isTrue(Object val) {
        if (val instanceof Boolean b) return b;
        if (val instanceof Number n) return n.intValue() != 0;
        return false;
    }

    private String json(String val) {
        return "\"" + val.replace("\\", "\\\\").replace("\"", "\\\"") + "\"";
    }
}
