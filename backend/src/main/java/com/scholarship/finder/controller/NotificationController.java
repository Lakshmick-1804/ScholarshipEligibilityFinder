package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.NotificationService;
import com.scholarship.finder.service.SessionService;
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
 * In-app and Web Push notification endpoints for logged-in students.
 */
@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

    private final SessionService sessionService;
    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final NotificationService notificationService;

    public NotificationController(SessionService sessionService,
                                  JdbcTemplate jdbc,
                                  NamedParameterJdbcTemplate namedJdbc,
                                  NotificationService notificationService) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.notificationService = notificationService;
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

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("notifications", items);
        result.put("unreadCount", unreadCount == null ? 0 : unreadCount);
        result.put("preferences", prefs);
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

        jdbc.update("""
                UPDATE users
                SET notifications_enabled = ?,
                    remind_7_days = ?,
                    remind_3_days = ?,
                    remind_1_day = ?
                WHERE id = ?
                """, enabled, r7, r3, r1, user.getId());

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

        jdbc.update("""
                INSERT INTO push_subscriptions (user_id, endpoint, p256dh, auth_key, user_agent)
                VALUES (?, ?, ?, ?, ?)
                ON DUPLICATE KEY UPDATE user_id = VALUES(user_id),
                                        p256dh = VALUES(p256dh),
                                        auth_key = VALUES(auth_key)
                """, user.getId(), endpoint, p256dh, auth,
                truncate(request.getHeader("User-Agent"), 255));

        return ResponseEntity.ok(Map.of("success", true, "message", "Push notifications enabled for this device."));
    }

    @DeleteMapping("/unsubscribe")
    public ResponseEntity<Map<String, Object>> unsubscribe(HttpServletRequest request) {
        User user = requireUser(request);
        jdbc.update("DELETE FROM push_subscriptions WHERE user_id = ?", user.getId());
        return ResponseEntity.ok(Map.of("success", true, "message", "Push notifications disabled."));
    }

    @PostMapping("/{id}/read")
    public ResponseEntity<Map<String, Object>> markRead(@PathVariable long id, HttpServletRequest request) {
        User user = requireUser(request);
        jdbc.update("UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?", id, user.getId());
        return ResponseEntity.ok(Map.of("success", true));
    }

    @PostMapping("/test-schedule")
    public ResponseEntity<Map<String, Object>> testSchedule(@RequestBody(required = false) Map<String, Object> body,
                                                            HttpServletRequest request) {
        User user = requireUser(request);
        LocalDate refDate = LocalDate.now();
        if (body != null && body.get("testDate") != null && !body.get("testDate").toString().isBlank()) {
            refDate = LocalDate.parse(body.get("testDate").toString().trim());
        }
        int created = notificationService.processDeadlineReminders(refDate, user.getId());
        return ResponseEntity.ok(Map.of(
                "success", true,
                "referenceDate", refDate.toString(),
                "notificationsCreated", created));
    }

    private User requireUser(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        return sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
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
