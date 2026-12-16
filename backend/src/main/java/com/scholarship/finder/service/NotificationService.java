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
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;

/**
 * Generates in-app, email, and Web Push (VAPID) deadline reminders for saved
 * scholarships at 7 days, 3 days, and 1 day before application_deadline.
 */
@Service
public class NotificationService {

    private static final Logger log = LoggerFactory.getLogger(NotificationService.class);
    private static final int MAX_EMAIL_ATTEMPTS = 3;

    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final EmailService emailService;
    private final String vapidPublicKey;
    private final String vapidPrivateKey;
    private final String vapidSubject;
    private final String frontendBaseUrl;
    private final ZoneId appZone;
    private PushService pushService;

    public NotificationService(JdbcTemplate jdbc,
                               NamedParameterJdbcTemplate namedJdbc,
                               EmailService emailService,
                               @Value("${app.push.vapid-public-key:}") String vapidPublicKey,
                               @Value("${app.push.vapid-private-key:}") String vapidPrivateKey,
                               @Value("${app.push.vapid-subject:mailto:admin@scholarshipfinder.app}") String vapidSubject,
                               @Value("${app.password-reset.frontend-url:http://localhost:5500}") String frontendBaseUrl,
                               @Value("${app.timezone:Asia/Kolkata}") String timezone) {
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.emailService = emailService;
        this.vapidPublicKey = vapidPublicKey == null ? "" : vapidPublicKey.trim();
        this.vapidPrivateKey = vapidPrivateKey == null ? "" : vapidPrivateKey.trim();
        this.vapidSubject = vapidSubject == null ? "mailto:admin@scholarshipfinder.app" : vapidSubject.trim();
        this.frontendBaseUrl = trimTrailingSlash(frontendBaseUrl);
        this.appZone = resolveZone(timezone);
        initPushService();
    }

    private ZoneId resolveZone(String tz) {
        try {
            return (tz == null || tz.isBlank()) ? ZoneId.of("Asia/Kolkata") : ZoneId.of(tz.trim());
        } catch (Exception ex) {
            return ZoneId.of("Asia/Kolkata");
        }
    }

    private void initPushService() {
        if (vapidPublicKey.isBlank() || vapidPrivateKey.isBlank()) {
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
        return pushService != null && !vapidPublicKey.isBlank() && !vapidPrivateKey.isBlank();
    }

    public String getVapidPublicKey() {
        return vapidPublicKey;
    }

    public ZoneId getAppZone() {
        return appZone;
    }

    public LocalDate todayInAppZone() {
        return LocalDate.now(appZone);
    }

    @Scheduled(cron = "0 0 8,14,20 * * *", zone = "${app.timezone:Asia/Kolkata}")
    public void scheduledCheck() {
        ReminderRunSummary summary = processDeadlineRemindersDetailed(todayInAppZone(), null);
        log.info("Scheduled deadline reminder run ({}): {}", todayInAppZone(), summary);
    }

    /**
     * Backward-compatible entry point returning created in-app notification count.
     */
    public int processDeadlineReminders(LocalDate referenceDate, Integer onlyUserId) {
        return processDeadlineRemindersDetailed(referenceDate, onlyUserId).notificationsCreated();
    }

    /**
     * Checks saved scholarships against referenceDate (in Asia/Kolkata by default)
     * and dispatches in-app, Web Push, and email reminders for 7-day, 3-day, and
     * 1-day intervals without duplicates.
     */
    public ReminderRunSummary processDeadlineRemindersDetailed(LocalDate referenceDate, Integer onlyUserId) {
        LocalDate refDate = referenceDate == null ? todayInAppZone() : referenceDate;

        String sql = """
                SELECT ss.user_id,
                       u.email AS user_email,
                       u.full_name AS user_name,
                       u.notifications_enabled,
                       u.remind_7_days,
                       u.remind_3_days,
                       u.remind_1_day,
                       s.id AS scholarship_id,
                       s.name AS scholarship_name,
                       s.provider_name AS provider_name,
                       s.application_url AS application_url,
                       s.info_url AS info_url,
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
        int notificationsCreated = 0;
        int emailsSent = 0;
        int emailsFailed = 0;
        int emailsSkipped = 0;
        int pushesSent = 0;

        for (Map<String, Object> row : rows) {
            LocalDate deadline = toLocalDate(row.get("application_deadline"));
            if (deadline == null) {
                continue;
            }
            long daysLeft = ChronoUnit.DAYS.between(refDate, deadline);
            if (daysLeft < 0) {
                continue;
            }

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
            String providerName = row.get("provider_name") == null ? "" : String.valueOf(row.get("provider_name"));
            String userEmail = row.get("user_email") == null ? "" : String.valueOf(row.get("user_email")).trim();
            String userName = row.get("user_name") == null ? "" : String.valueOf(row.get("user_name")).trim();
            String applyUrl = safeUrl(row.get("application_url"), row.get("info_url"));

            String dayLabel = interval == 1 ? "1 day" : interval + " days";
            String title = "Scholarship Deadline Reminder";
            String message = "The application deadline for " + scholarshipName
                    + " (" + deadline + ") is in " + dayLabel + ". Open the scholarship to review its details.";

            // 1. In-app notification + Browser Web Push (separate from email delivery)
            boolean notifTriggered = createOrRefreshInAppNotification(userId, scholarshipId, interval, title, message);
            if (notifTriggered) {
                notificationsCreated++;
                if (sendWebPush(userId, scholarshipId, interval, title, message)) {
                    pushesSent++;
                }
            }

            // 2. Email reminder with strict DB-backed deduplication (per user, scholarship, deadline, interval)
            EmailOutcome outcome = sendEmailWithDedup(
                    userId, userEmail, userName, scholarshipId, scholarshipName,
                    providerName, applyUrl, deadline, interval);
            switch (outcome) {
                case SENT -> emailsSent++;
                case FAILED -> emailsFailed++;
                case SKIPPED -> emailsSkipped++;
            }
        }

        return new ReminderRunSummary(
                refDate.toString(),
                appZone.getId(),
                emailService.isConfigured(),
                emailService.getActiveProviderName(),
                notificationsCreated,
                emailsSent,
                emailsFailed,
                emailsSkipped,
                pushesSent
        );
    }

    private boolean createOrRefreshInAppNotification(
            int userId, int scholarshipId, int interval, String title, String message) {
        int inserted = jdbc.update("""
                INSERT IGNORE INTO notifications
                    (user_id, scholarship_id, reminder_interval, title, message)
                VALUES (?, ?, ?, ?, ?)
                """, userId, scholarshipId, interval, title, message);
        if (inserted > 0) {
            return true;
        }

        // If the scholarship's deadline moved (changing the message) or >14 days passed, refresh it once.
        int refreshed = jdbc.update("""
                UPDATE notifications
                SET title = ?,
                    message = ?,
                    is_read = 0,
                    push_sent = 0,
                    created_at = CURRENT_TIMESTAMP
                WHERE user_id = ?
                  AND scholarship_id = ?
                  AND reminder_interval = ?
                  AND (message <> ? OR created_at < DATE_SUB(NOW(), INTERVAL 14 DAY))
                """, title, message, userId, scholarshipId, interval, message);
        return refreshed > 0;
    }

    private EmailOutcome sendEmailWithDedup(
            int userId,
            String userEmail,
            String userName,
            int scholarshipId,
            String scholarshipName,
            String providerName,
            String applyUrl,
            LocalDate deadline,
            int interval) {

        String reminderType = switch (interval) {
            case 7 -> "7_DAYS";
            case 3 -> "3_DAYS";
            case 1 -> "1_DAY";
            default -> interval + "_DAYS";
        };

        if (!EmailService.isValidEmail(userEmail)) {
            jdbc.update("""
                    INSERT IGNORE INTO email_reminders
                        (user_id, scholarship_id, deadline_date, reminder_type, reminder_interval,
                         recipient_email, sent_status, error_message)
                    VALUES (?, ?, ?, ?, ?, ?, 'SKIPPED', 'Missing or invalid user email address.')
                    """, userId, scholarshipId, java.sql.Date.valueOf(deadline), reminderType, interval,
                    truncate(userEmail, 100));
            return EmailOutcome.SKIPPED;
        }

        if (!emailService.isConfigured()) {
            log.debug("Email service is not configured; skipping email reminder for user {} scholarship {}",
                    userId, scholarshipId);
            return EmailOutcome.SKIPPED;
        }

        java.sql.Date sqlDeadline = java.sql.Date.valueOf(deadline);
        int claimed = jdbc.update("""
                INSERT IGNORE INTO email_reminders
                    (user_id, scholarship_id, deadline_date, reminder_type, reminder_interval,
                     recipient_email, sent_status)
                VALUES (?, ?, ?, ?, ?, ?, 'PROCESSING')
                """, userId, scholarshipId, sqlDeadline, reminderType, interval, userEmail);

        if (claimed == 0) {
            List<Map<String, Object>> existing = jdbc.queryForList("""
                    SELECT id, sent_status, attempt_count, updated_at
                    FROM email_reminders
                    WHERE user_id = ?
                      AND scholarship_id = ?
                      AND deadline_date = ?
                      AND reminder_interval = ?
                    """, userId, scholarshipId, sqlDeadline, interval);
            if (existing.isEmpty()) {
                return EmailOutcome.SKIPPED;
            }
            Map<String, Object> row = existing.get(0);
            String status = String.valueOf(row.get("sent_status"));
            int attempts = row.get("attempt_count") instanceof Number n ? n.intValue() : 1;
            if (!"FAILED".equalsIgnoreCase(status) || attempts >= MAX_EMAIL_ATTEMPTS || !olderThanMinutes(row.get("updated_at"), 5)) {
                return EmailOutcome.SKIPPED;
            }
            long id = ((Number) row.get("id")).longValue();
            int reclaimed = jdbc.update("""
                    UPDATE email_reminders
                    SET sent_status = 'PROCESSING',
                        attempt_count = attempt_count + 1,
                        recipient_email = ?
                    WHERE id = ? AND sent_status = 'FAILED'
                    """, userEmail, id);
            if (reclaimed == 0) {
                return EmailOutcome.SKIPPED;
            }
        }

        String detailsUrl = frontendBaseUrl + "/browse.html?id=" + scholarshipId;
        String preferencesUrl = frontendBaseUrl + "/deadlines.html#notifications";

        EmailService.EmailSendResult result = emailService.sendDeadlineReminder(
                userEmail,
                userName,
                scholarshipName,
                providerName,
                deadline,
                interval,
                detailsUrl,
                preferencesUrl,
                applyUrl
        );

        if (result.sent()) {
            jdbc.update("""
                    UPDATE email_reminders
                    SET sent_status = 'SENT',
                        provider = ?,
                        error_message = NULL,
                        sent_at = CURRENT_TIMESTAMP
                    WHERE user_id = ?
                      AND scholarship_id = ?
                      AND deadline_date = ?
                      AND reminder_interval = ?
                    """, result.provider(), userId, scholarshipId, sqlDeadline, interval);
            return EmailOutcome.SENT;
        }

        jdbc.update("""
                UPDATE email_reminders
                SET sent_status = 'FAILED',
                    provider = ?,
                    error_message = ?
                WHERE user_id = ?
                  AND scholarship_id = ?
                  AND deadline_date = ?
                  AND reminder_interval = ?
                """, result.provider(), truncate(result.errorMessage(), 480),
                userId, scholarshipId, sqlDeadline, interval);
        return EmailOutcome.FAILED;
    }

    private boolean sendWebPush(int userId, int scholarshipId, int reminderInterval, String title, String message) {
        if (pushService == null) {
            return false;
        }
        List<Map<String, Object>> subs = jdbc.queryForList("""
                SELECT id, endpoint, p256dh, auth_key
                FROM push_subscriptions
                WHERE user_id = ?
                """, userId);
        if (subs.isEmpty()) {
            return false;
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
                    WHERE user_id = ? AND scholarship_id = ? AND reminder_interval = ?
                    """, userId, scholarshipId, reminderInterval);
        }
        return anySent;
    }

    private LocalDate toLocalDate(Object val) {
        if (val instanceof java.sql.Date sqlDate) {
            return sqlDate.toLocalDate();
        }
        if (val instanceof Timestamp ts) {
            return ts.toLocalDateTime().toLocalDate();
        }
        if (val instanceof LocalDate ld) {
            return ld;
        }
        if (val != null) {
            try {
                return LocalDate.parse(val.toString().substring(0, 10));
            } catch (Exception ignored) {
                return null;
            }
        }
        return null;
    }

    private boolean olderThanMinutes(Object tsObj, int minutes) {
        if (tsObj instanceof Timestamp ts) {
            return ts.toInstant().isBefore(Instant.now().minus(minutes, ChronoUnit.MINUTES));
        }
        return true;
    }

    private String safeUrl(Object primary, Object fallback) {
        String candidate = primary != null ? primary.toString().trim() : "";
        if (candidate.startsWith("http://") || candidate.startsWith("https://")) {
            return candidate;
        }
        String fb = fallback != null ? fallback.toString().trim() : "";
        if (fb.startsWith("http://") || fb.startsWith("https://")) {
            return fb;
        }
        return null;
    }

    private boolean isTrue(Object val) {
        if (val instanceof Boolean b) return b;
        if (val instanceof Number n) return n.intValue() != 0;
        return false;
    }

    private String json(String val) {
        if (val == null) return "\"\"";
        StringBuilder sb = new StringBuilder(val.length() + 2);
        sb.append('"');
        for (int i = 0; i < val.length(); i++) {
            char c = val.charAt(i);
            switch (c) {
                case '"' -> sb.append("\\\"");
                case '\\' -> sb.append("\\\\");
                case '\n' -> sb.append("\\n");
                case '\r' -> sb.append("\\r");
                case '\t' -> sb.append("\\t");
                default -> {
                    if (c < 0x20) sb.append(String.format("\\u%04x", (int) c));
                    else sb.append(c);
                }
            }
        }
        sb.append('"');
        return sb.toString();
    }

    private String trimTrailingSlash(String value) {
        String base = value == null || value.isBlank() ? "http://localhost:5500" : value.trim();
        while (base.endsWith("/")) {
            base = base.substring(0, base.length() - 1);
        }
        return base;
    }

    private String truncate(String s, int max) {
        if (s == null) return "";
        return s.length() > max ? s.substring(0, max) : s;
    }

    private enum EmailOutcome { SENT, FAILED, SKIPPED }

    public record ReminderRunSummary(
            String referenceDate,
            String timezone,
            boolean emailConfigured,
            String emailProvider,
            int notificationsCreated,
            int emailsSent,
            int emailsFailed,
            int emailsSkipped,
            int pushesSent
    ) {}
}
