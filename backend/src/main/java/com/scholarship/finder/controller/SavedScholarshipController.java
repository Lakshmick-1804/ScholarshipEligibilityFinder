package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.NotificationService;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlActivityLogger;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.Comparator;
import java.util.List;
import java.util.Map;

/**
 * Manages student saved scholarships (Many-to-Many), saved-only deadline
 * tracker, and deadline reminders.
 */
@RestController
@RequestMapping("/api")
public class SavedScholarshipController {

    private final SessionService sessionService;
    private final NamedParameterJdbcTemplate jdbc;
    private final NotificationService notificationService;
    private final SqlActivityLogger sqlActivityLogger;

    public SavedScholarshipController(SessionService sessionService,
                                      NamedParameterJdbcTemplate jdbc,
                                      NotificationService notificationService,
                                      SqlActivityLogger sqlActivityLogger) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
        this.notificationService = notificationService;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    @GetMapping("/saved-scholarships")
    public List<Map<String, Object>> listSaved(HttpServletRequest request) {
        User user = requireUser(request);
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.government_category AS governmentCategory,
                       s.benefit_text AS benefitText,
                       s.amount_text AS amountText,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.verification_status AS verificationStatus,
                       s.application_url AS applicationUrl,
                       s.info_url AS infoUrl,
                       ss.saved_at AS savedAt
                FROM saved_scholarships ss
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE ss.user_id = :userId
                ORDER BY ss.saved_at DESC
                """, new MapSqlParameterSource("userId", user.getId()));
        LocalDate today = notificationService.todayInAppZone();
        rows.forEach(row -> normalizeDeadline(row, today));
        sqlActivityLogger.log("SELECT", "saved_scholarships", user.getId(), "GET /api/saved-scholarships",
                "SELECT s.*, ss.saved_at FROM saved_scholarships ss JOIN scholarships s ON s.id = ss.scholarship_id WHERE ss.user_id = ? ORDER BY ss.saved_at DESC",
                rows.size());
        return rows;
    }

    @GetMapping("/saved-scholarships/ids")
    public List<Integer> listSavedIds(HttpServletRequest request) {
        User user = requireUser(request);
        return jdbc.queryForList("""
                SELECT scholarship_id
                FROM saved_scholarships
                WHERE user_id = :userId
                """, new MapSqlParameterSource("userId", user.getId()), Integer.class);
    }

    @PostMapping("/saved-scholarships/{scholarshipId}")
    public ResponseEntity<Map<String, Object>> save(@PathVariable int scholarshipId,
                                                    HttpServletRequest request) {
        User user = requireUser(request);
        int inserted = jdbc.update("""
                INSERT IGNORE INTO saved_scholarships (user_id, scholarship_id)
                VALUES (:userId, :scholarshipId)
                """, new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId));
        sqlActivityLogger.log("INSERT", "saved_scholarships", user.getId(), "POST /api/saved-scholarships/" + scholarshipId,
                "INSERT IGNORE INTO saved_scholarships (user_id, scholarship_id) VALUES (?, ?)",
                inserted);
        return ResponseEntity.ok(Map.of(
                "success", true,
                "saved", true,
                "message", "Scholarship saved to your account."));
    }

    @DeleteMapping("/saved-scholarships/{scholarshipId}")
    @Transactional
    public ResponseEntity<Map<String, Object>> remove(@PathVariable int scholarshipId,
                                                      HttpServletRequest request) {
        User user = requireUser(request);
        MapSqlParameterSource params = new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId);

        int delSaved = jdbc.update("DELETE FROM saved_scholarships WHERE user_id = :userId AND scholarship_id = :scholarshipId", params);
        int delRem = jdbc.update("DELETE FROM scholarship_reminders WHERE user_id = :userId AND scholarship_id = :scholarshipId", params);
        jdbc.update("DELETE FROM notifications WHERE user_id = :userId AND scholarship_id = :scholarshipId AND is_read = 0", params);
        sqlActivityLogger.log("DELETE", "saved_scholarships", user.getId(), "DELETE /api/saved-scholarships/" + scholarshipId,
                "DELETE FROM saved_scholarships WHERE user_id = ? AND scholarship_id = ?",
                delSaved);
        if (delRem > 0) {
            sqlActivityLogger.log("DELETE", "scholarship_reminders", user.getId(), "DELETE /api/saved-scholarships/" + scholarshipId,
                    "DELETE FROM scholarship_reminders WHERE user_id = ? AND scholarship_id = ?",
                    delRem);
        }
        try {
            jdbc.update("""
                    DELETE FROM email_reminders
                    WHERE user_id = :userId
                      AND scholarship_id = :scholarshipId
                      AND sent_status <> 'SENT'
                    """, params);
        } catch (Exception ignored) {
            // Keep remove resilient if table is absent during isolated tests.
        }

        return ResponseEntity.ok(Map.of(
                "success", true,
                "saved", false,
                "message", "Removed from saved scholarships."));
    }

    /**
     * Deadline Tracker: returns ONLY scholarships saved by the logged-in student,
     * ordered by nearest deadline first (using Asia/Kolkata date).
     */
    @GetMapping("/deadlines")
    public List<Map<String, Object>> savedDeadlines(HttpServletRequest request) {
        User user = requireUser(request);
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.application_url AS applicationUrl,
                       s.info_url AS infoUrl,
                       ss.saved_at AS savedAt
                FROM saved_scholarships ss
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE ss.user_id = :userId
                  AND s.status = 'ACTIVE'
                """, new MapSqlParameterSource("userId", user.getId()));

        LocalDate today = notificationService.todayInAppZone();
        rows.forEach(row -> normalizeDeadline(row, today));
        rows.sort(Comparator
                .comparing((Map<String, Object> r) -> r.get("daysRemaining") == null ? 1 : 0)
                .thenComparing(r -> {
                    Object d = r.get("daysRemaining");
                    return (d instanceof Number n && n.longValue() < 0) ? 1 : 0;
                })
                .thenComparing(r -> {
                    Object d = r.get("daysRemaining");
                    return d instanceof Number n ? n.longValue() : Long.MAX_VALUE;
                })
                .thenComparing(r -> ((Number) r.get("id")).intValue()));
        sqlActivityLogger.log("SELECT", "saved_scholarships", user.getId(), "GET /api/deadlines",
                "SELECT s.*, ss.saved_at FROM saved_scholarships ss JOIN scholarships s ON s.id = ss.scholarship_id WHERE ss.user_id = ? AND s.status = 'ACTIVE'",
                rows.size());
        return rows;
    }

    @GetMapping("/reminders")
    public List<Map<String, Object>> listReminders(HttpServletRequest request) {
        User user = requireUser(request);
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT r.id,
                       r.scholarship_id AS scholarshipId,
                       s.name AS scholarshipName,
                       s.provider_name AS providerName,
                       s.application_deadline AS applicationDeadline,
                       r.reminder_date AS reminderDate,
                       r.reminder_status AS reminderStatus,
                       r.created_at AS createdAt
                FROM scholarship_reminders r
                JOIN scholarships s ON s.id = r.scholarship_id
                WHERE r.user_id = :userId
                ORDER BY r.reminder_date ASC
                """, new MapSqlParameterSource("userId", user.getId()));
        rows.forEach(row -> {
            LocalDate dl = toLocalDate(row.get("applicationDeadline"));
            if (dl != null) row.put("applicationDeadline", dl.toString());
            LocalDate rd = toLocalDate(row.get("reminderDate"));
            if (rd != null) row.put("reminderDate", rd.toString());
        });
        return rows;
    }

    @PostMapping("/reminders")
    public ResponseEntity<Map<String, Object>> upsertReminder(@RequestBody Map<String, Object> body,
                                                              HttpServletRequest request) {
        User user = requireUser(request);
        Object sidObj = body.get("scholarshipId");
        Object dateObj = body.get("reminderDate");
        if (sidObj == null || dateObj == null || dateObj.toString().isBlank()) {
            return ResponseEntity.badRequest().body(Map.of(
                    "success", false,
                    "message", "scholarshipId and reminderDate are required."));
        }
        int scholarshipId = Integer.parseInt(sidObj.toString());
        LocalDate reminderDate = LocalDate.parse(dateObj.toString().trim());

        int affected = jdbc.update("""
                INSERT INTO scholarship_reminders (user_id, scholarship_id, reminder_date, reminder_status)
                VALUES (:userId, :scholarshipId, :reminderDate, 'PENDING')
                ON DUPLICATE KEY UPDATE reminder_date = :reminderDate, reminder_status = 'PENDING'
                """, new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId)
                .addValue("reminderDate", reminderDate));
        sqlActivityLogger.log("INSERT", "scholarship_reminders", user.getId(), "POST /api/reminders",
                "INSERT INTO scholarship_reminders (user_id, scholarship_id, reminder_date, reminder_status) VALUES (?, ?, ?, 'PENDING') ON DUPLICATE KEY UPDATE ...",
                affected);

        return ResponseEntity.ok(Map.of(
                "success", true,
                "message", "Deadline reminder saved."));
    }

    @DeleteMapping("/reminders/{scholarshipId}")
    public ResponseEntity<Map<String, Object>> deleteReminder(@PathVariable int scholarshipId,
                                                              HttpServletRequest request) {
        User user = requireUser(request);
        int deleted = jdbc.update("""
                DELETE FROM scholarship_reminders
                WHERE user_id = :userId AND scholarship_id = :scholarshipId
                """, new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId));
        sqlActivityLogger.log("DELETE", "scholarship_reminders", user.getId(), "DELETE /api/reminders/" + scholarshipId,
                "DELETE FROM scholarship_reminders WHERE user_id = ? AND scholarship_id = ?",
                deleted);
        return ResponseEntity.ok(Map.of("success", true, "message", "Reminder removed."));
    }

    private void normalizeDeadline(Map<String, Object> row, LocalDate today) {
        LocalDate deadline = toLocalDate(row.get("applicationDeadline"));
        if (deadline == null) {
            row.put("applicationDeadline", null);
            row.put("daysRemaining", null);
        } else {
            row.put("applicationDeadline", deadline.toString());
            row.put("daysRemaining", ChronoUnit.DAYS.between(today, deadline));
        }
    }

    private LocalDate toLocalDate(Object value) {
        if (value instanceof java.sql.Date date) return date.toLocalDate();
        if (value instanceof java.sql.Timestamp ts) return ts.toLocalDateTime().toLocalDate();
        if (value instanceof LocalDate ld) return ld;
        if (value != null) {
            try {
                return LocalDate.parse(value.toString().substring(0, 10));
            } catch (Exception ignored) {
                return null;
            }
        }
        return null;
    }

    private User requireUser(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        return sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
    }
}
