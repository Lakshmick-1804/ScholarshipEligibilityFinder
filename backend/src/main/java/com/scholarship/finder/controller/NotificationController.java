package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.EmailService;
import com.scholarship.finder.service.NotificationService;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlActivityLogger;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * In-app, Email, and Web Push notification endpoints for logged-in students.
 */
@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

    private final SessionService sessionService;
    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final NotificationService notificationService;
    private final EmailService emailService;
    private final SqlActivityLogger sqlActivityLogger;

    public NotificationController(SessionService sessionService,
                                  JdbcTemplate jdbc,
                                  NamedParameterJdbcTemplate namedJdbc,
                                  NotificationService notificationService,
                                  EmailService emailService,
                                  SqlActivityLogger sqlActivityLogger) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.notificationService = notificationService;
        this.emailService = emailService;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    @GetMapping
    public Map<String, Object> list(HttpServletRequest request) {
        User user = requireUser(request);

        List<Map<String, Object>> items = namedJdbc.queryForList("""
                SELECT n.id,
                       n.scholarship_id AS scholarshipId,
                       s.name AS scholarshipName,
                       s.application_deadline AS applicationDeadline,
                       n.reminder_interval AS reminderInterval,
                       n.title,
                       n.message,
                       n.is_read AS isRead,
                       n.push_sent AS pushSent,
                       n.created_at AS createdAt
                FROM notifications n
                JOIN scholarships s ON s.id = n.scholarship_id
                WHERE n.user_id = :userId
                ORDER BY n.created_at DESC
                LIMIT 30
                """, new MapSqlParameterSource("userId", user.getId()));
        items.forEach(row -> row.put("applicationDeadline", isoDate(row.get("applicationDeadline"))));

        Map<String, Object> prefs = jdbc.queryForMap("""
                SELECT notifications_enabled AS notificationsEnabled,
                       remind_7_days AS remind7Days,
                       remind_3_days AS remind3Days,
                       remind_1_day AS remind1Day
                FROM users
                WHERE id = ?
                """, user.getId());

        Integer unreadCount = jdbc.queryForObject(
                "SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0",
                Integer.class, user.getId());

        Integer subCount = jdbc.queryForObject(
                "SELECT COUNT(*) FROM push_subscriptions WHERE user_id = ?",
                Integer.class, user.getId());

        List<Map<String, Object>> emailLogs;
        try {
            emailLogs = namedJdbc.queryForList("""
                    SELECT er.id,
                           er.scholarship_id AS scholarshipId,
                           s.name AS scholarshipName,
                           er.deadline_date AS deadlineDate,
                           er.reminder_interval AS reminderInterval,
                           er.reminder_type AS reminderType,
                           er.recipient_email AS recipientEmail,
                           er.sent_status AS sentStatus,
                           er.sent_at AS sentAt
                    FROM email_reminders er
                    JOIN scholarships s ON s.id = er.scholarship_id
                    WHERE er.user_id = :userId
                    ORDER BY er.created_at DESC
                    LIMIT 20
                    """, new MapSqlParameterSource("userId", user.getId()));
            emailLogs.forEach(row -> row.put("deadlineDate", isoDate(row.get("deadlineDate"))));
        } catch (Exception ex) {
            emailLogs = List.of();
        }

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("notifications", items);
        result.put("unreadCount", unreadCount == null ? 0 : unreadCount);
        result.put("preferences", prefs);
        result.put("userEmail", user.getEmail());
        result.put("emailConfigured", emailService.isConfigured());
        result.put("emailProvider", emailService.getActiveProviderName());
        result.put("emailReminders", emailLogs);
        result.put("timezone", notificationService.getAppZone().getId());
        result.put("pushConfigured", notificationService.isPushConfigured());
        result.put("vapidPublicKey", notificationService.getVapidPublicKey());
        result.put("pushSubscribed", subCount != null && subCount > 0);
        return result;
    }

    @PutMapping("/preferences")
    public ResponseEntity<Map<String, Object>> updatePreferences(@RequestBody Map<String, Object> body,
                                                                 HttpServletRequest request) {
        User user = requireUser(request);
        int enabled = toBit(body.get("notificationsEnabled"), 1);
        int r7 = toBit(body.get("remind7Days"), 1);
        int r3 = toBit(body.get("remind3Days"), 1);
        int r1 = toBit(body.get("remind1Day"), 1);

        int updated = jdbc.update("""
                UPDATE users
                SET notifications_enabled = ?,
                    remind_7_days = ?,
                    remind_3_days = ?,
                    remind_1_day = ?
                WHERE id = ?
                """, enabled, r7, r3, r1, user.getId());
        sqlActivityLogger.log("UPDATE", "users", user.getId(), "PUT /api/notifications/preferences",
                "UPDATE users SET notifications_enabled = ?, remind_7_days = ?, remind_3_days = ?, remind_1_day = ? WHERE id = ?",
                updated);

        return ResponseEntity.ok(Map.of("success", true, "message", "Notification preferences updated."));
    }

    @PostMapping("/subscribe")
    public ResponseEntity<Map<String, Object>> subscribe(@RequestBody Map<String, Object> body,
                                                         HttpServletRequest request) {
        User user = requireUser(request);
        String endpoint = str(body.get("endpoint"));
        @SuppressWarnings("unchecked")
        Map<String, Object> keys = body.get("keys") instanceof Map<?, ?> m ? (Map<String, Object>) m : Map.of();
        String p256dh = str(keys.get("p256dh"));
        String auth = str(keys.get("auth"));

        if (endpoint.isBlank() || p256dh.isBlank() || auth.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("success", false, "message", "Invalid push subscription."));
        }

        int subRows = jdbc.update("""
                INSERT INTO push_subscriptions (user_id, endpoint, p256dh, auth_key, user_agent)
                VALUES (?, ?, ?, ?, ?)
                ON DUPLICATE KEY UPDATE user_id = VALUES(user_id),
                                        p256dh = VALUES(p256dh),
                                        auth_key = VALUES(auth_key)
                """, user.getId(), endpoint, p256dh, auth,
                truncate(request.getHeader("User-Agent"), 255));
        sqlActivityLogger.log("INSERT", "push_subscriptions", user.getId(), "POST /api/notifications/subscribe",
                "INSERT INTO push_subscriptions (user_id, endpoint, p256dh, auth_key) VALUES (?, ?, '[REDACTED]', '[REDACTED]') ON DUPLICATE KEY UPDATE ...",
                subRows);

        return ResponseEntity.ok(Map.of("success", true, "message", "Push notifications enabled for this device."));
    }

    @DeleteMapping("/unsubscribe")
    public ResponseEntity<Map<String, Object>> unsubscribe(HttpServletRequest request) {
        User user = requireUser(request);
        int del = jdbc.update("DELETE FROM push_subscriptions WHERE user_id = ?", user.getId());
        sqlActivityLogger.log("DELETE", "push_subscriptions", user.getId(), "DELETE /api/notifications/unsubscribe",
                "DELETE FROM push_subscriptions WHERE user_id = ?", del);
        return ResponseEntity.ok(Map.of("success", true, "message", "Browser push notifications disabled."));
    }

    @PostMapping("/{id}/read")
    public ResponseEntity<Map<String, Object>> markRead(@PathVariable long id, HttpServletRequest request) {
        User user = requireUser(request);
        int readRows = jdbc.update("UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?", id, user.getId());
        sqlActivityLogger.log("UPDATE", "notifications", user.getId(), "POST /api/notifications/" + id + "/read",
                "UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?", readRows);
        return ResponseEntity.ok(Map.of("success", true));
    }

    @PostMapping("/test-schedule")
    public ResponseEntity<Map<String, Object>> testSchedule(@RequestBody(required = false) Map<String, Object> body,
                                                            HttpServletRequest request) {
        User user = requireUser(request);
        LocalDate refDate = notificationService.todayInAppZone();
        if (body != null && body.get("testDate") != null && !body.get("testDate").toString().isBlank()) {
            try {
                refDate = LocalDate.parse(body.get("testDate").toString().trim());
            } catch (Exception ex) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid testDate format (expected YYYY-MM-DD).");
            }
        }
        NotificationService.ReminderRunSummary summary =
                notificationService.processDeadlineRemindersDetailed(refDate, user.getId());

        Map<String, Object> out = new LinkedHashMap<>();
        out.put("success", true);
        out.put("referenceDate", summary.referenceDate());
        out.put("timezone", summary.timezone());
        out.put("emailConfigured", summary.emailConfigured());
        out.put("emailProvider", summary.emailProvider());
        out.put("notificationsCreated", summary.notificationsCreated());
        out.put("emailsSent", summary.emailsSent());
        out.put("emailsFailed", summary.emailsFailed());
        out.put("emailsSkipped", summary.emailsSkipped());
        out.put("pushesSent", summary.pushesSent());
        return ResponseEntity.ok(out);
    }

    private User requireUser(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        return sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
    }

    private Object isoDate(Object value) {
        if (value instanceof java.sql.Date date) return date.toLocalDate().toString();
        if (value instanceof java.sql.Timestamp ts) return ts.toLocalDateTime().toLocalDate().toString();
        if (value instanceof java.util.Date date) return new java.sql.Date(date.getTime()).toLocalDate().toString();
        return value;
    }

    private int toBit(Object val, int def) {
        if (val == null) return def;
        if (val instanceof Boolean b) return b ? 1 : 0;
        return "true".equalsIgnoreCase(val.toString()) || "1".equals(val.toString()) ? 1 : 0;
    }

    private String str(Object val) {
        return val == null ? "" : val.toString().trim();
    }

    private String truncate(String s, int max) {
        if (s == null) return null;
        return s.length() > max ? s.substring(0, max) : s;
    }
}
