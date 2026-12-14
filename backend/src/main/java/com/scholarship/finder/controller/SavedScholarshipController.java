package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.SessionService;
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

    public SavedScholarshipController(SessionService sessionService,
                                      NamedParameterJdbcTemplate jdbc) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
    }

    @GetMapping("/saved-scholarships")
    public List<Map<String, Object>> listSaved(HttpServletRequest request) {
        User user = requireUser(request);
        return jdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.government_category AS governmentCategory,
                       s.benefit_text AS benefitText,
                       s.amount_text AS amountText,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       DATEDIFF(s.application_deadline, CURDATE()) AS daysRemaining,
                       s.verification_status AS verificationStatus,
                       s.application_url AS applicationUrl,
                       s.info_url AS infoUrl,
                       ss.saved_at AS savedAt
                FROM saved_scholarships ss
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE ss.user_id = :userId
                ORDER BY ss.saved_at DESC
                """, new MapSqlParameterSource("userId", user.getId()));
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
        jdbc.update("""
                INSERT IGNORE INTO saved_scholarships (user_id, scholarship_id)
                VALUES (:userId, :scholarshipId)
                """, new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId));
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

        jdbc.update("DELETE FROM saved_scholarships WHERE user_id = :userId AND scholarship_id = :scholarshipId", params);
        jdbc.update("DELETE FROM scholarship_reminders WHERE user_id = :userId AND scholarship_id = :scholarshipId", params);
        jdbc.update("DELETE FROM notifications WHERE user_id = :userId AND scholarship_id = :scholarshipId AND is_read = 0", params);

        return ResponseEntity.ok(Map.of(
                "success", true,
                "saved", false,
                "message", "Removed from saved scholarships."));
    }

    /**
     * Deadline Tracker: returns ONLY scholarships saved by the logged-in student,
     * ordered by nearest deadline first.
     */
    @GetMapping("/deadlines")
    public List<Map<String, Object>> savedDeadlines(HttpServletRequest request) {
        User user = requireUser(request);
        return jdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       DATEDIFF(s.application_deadline, CURDATE()) AS daysRemaining,
                       s.application_url AS applicationUrl,
                       s.info_url AS infoUrl,
                       ss.saved_at AS savedAt
                FROM saved_scholarships ss
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE ss.user_id = :userId
                  AND s.status = 'ACTIVE'
                ORDER BY (s.application_deadline IS NULL) ASC,
                         (s.application_deadline < CURDATE()) ASC,
                         s.application_deadline ASC,
                         s.id ASC
                """, new MapSqlParameterSource("userId", user.getId()));
    }

    @GetMapping("/reminders")
    public List<Map<String, Object>> listReminders(HttpServletRequest request) {
        User user = requireUser(request);
        return jdbc.queryForList("""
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

        jdbc.update("""
                INSERT INTO scholarship_reminders (user_id, scholarship_id, reminder_date, reminder_status)
                VALUES (:userId, :scholarshipId, :reminderDate, 'PENDING')
                ON DUPLICATE KEY UPDATE reminder_date = :reminderDate, reminder_status = 'PENDING'
                """, new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId)
                .addValue("reminderDate", reminderDate));

        return ResponseEntity.ok(Map.of(
                "success", true,
                "message", "Deadline reminder saved."));
    }

    @DeleteMapping("/reminders/{scholarshipId}")
    public ResponseEntity<Map<String, Object>> deleteReminder(@PathVariable int scholarshipId,
                                                              HttpServletRequest request) {
        User user = requireUser(request);
        jdbc.update("""
                DELETE FROM scholarship_reminders
                WHERE user_id = :userId AND scholarship_id = :scholarshipId
                """, new MapSqlParameterSource()
                .addValue("userId", user.getId())
                .addValue("scholarshipId", scholarshipId));
        return ResponseEntity.ok(Map.of("success", true, "message", "Reminder removed."));
    }

    private User requireUser(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        return sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
    }
}
