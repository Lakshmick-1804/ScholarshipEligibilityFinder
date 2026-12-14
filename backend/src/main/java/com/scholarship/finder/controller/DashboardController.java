package com.scholarship.finder.controller;

import com.scholarship.finder.dto.ScholarshipResult;
import com.scholarship.finder.dto.StudentProfile;
import com.scholarship.finder.model.User;
import com.scholarship.finder.service.MatchingService;
import com.scholarship.finder.service.SessionService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Personalized Student Dashboard API.
 * Every statistic, recommendation, deadline list, and activity item is
 * queried live from MySQL.
 */
@RestController
@RequestMapping("/api/dashboard")
public class DashboardController {

    private final SessionService sessionService;
    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final MatchingService matchingService;

    public DashboardController(SessionService sessionService,
                               JdbcTemplate jdbc,
                               NamedParameterJdbcTemplate namedJdbc,
                               MatchingService matchingService) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.matchingService = matchingService;
    }

    @GetMapping
    public Map<String, Object> dashboard(HttpServletRequest request) {
        User user = requireUser(request);
        Map<String, Object> response = new LinkedHashMap<>();

        // 1. Student profile joined with education level & institution
        Map<String, Object> student = namedJdbc.queryForMap("""
                SELECT u.id,
                       u.full_name AS fullName,
                       u.email,
                       u.role,
                       u.phone,
                       u.education_level_id AS educationLevelId,
                       el.display_name AS educationLevelName,
                       u.institution_id AS institutionId,
                       i.name AS institutionName,
                       i.institution_type AS institutionType,
                       u.course,
                       u.current_class AS currentClass,
                       u.category,
                       u.state_name AS stateName
                FROM users u
                LEFT JOIN education_levels el ON el.id = u.education_level_id
                LEFT JOIN institutions i ON i.id = u.institution_id
                WHERE u.id = :userId
                """, new MapSqlParameterSource("userId", user.getId()));
        response.put("student", student);

        // 2. Summary counts via stored procedure + profile matching
        Map<String, Object> spSummary = jdbc.queryForMap(
                "CALL sp_get_student_dashboard_summary(?)", user.getId());

        List<ScholarshipResult> recommendations = Collections.emptyList();
        long matchingProfileCount = 0;
        if (user.getEducationLevelId() != null) {
            StudentProfile profile = new StudentProfile();
            profile.setUserId(user.getId());
            profile.setEducationLevelId(user.getEducationLevelId());
            profile.setStateName(user.getStateName());
            profile.setCategory(user.getCategory());
            profile.setCourseName(user.getCourse());
            profile.setCurrentClass(user.getCurrentClass());
            recommendations = matchingService.search(profile);
            matchingProfileCount = recommendations.stream()
                    .filter(r -> !"NOT_ELIGIBLE".equalsIgnoreCase(r.getMatchStatus()))
                    .count();
        }

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("totalScholarships", spSummary.get("total_scholarships"));
        summary.put("governmentScholarships", spSummary.get("government_scholarships"));
        summary.put("privateScholarships", spSummary.get("private_scholarships"));
        summary.put("matchingProfile", matchingProfileCount);
        summary.put("savedScholarships", spSummary.get("saved_scholarships"));
        summary.put("upcomingDeadlines", spSummary.get("upcoming_deadlines"));
        summary.put("checksRecorded", spSummary.get("checks_recorded"));
        response.put("summary", summary);

        // 3. Personalized recommendations (top 8 relevant results)
        response.put("recommendations", recommendations.stream().limit(8).toList());

        // 4. Saved scholarships (M:N join)
        response.put("savedScholarships", namedJdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.government_category AS governmentCategory,
                       s.benefit_text AS benefitText,
                       s.amount_text AS amountText,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.application_url AS applicationUrl,
                       ss.saved_at AS savedAt
                FROM saved_scholarships ss
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE ss.user_id = :userId
                ORDER BY ss.saved_at DESC
                """, new MapSqlParameterSource("userId", user.getId())));

        // 5. Deadline tracker (upcoming, closed, unconfirmed from scholarships)
        Map<String, Object> deadlines = new LinkedHashMap<>();
        deadlines.put("upcoming", jdbc.queryForList("""
                SELECT id, name, provider_name AS providerName,
                       application_status AS applicationStatus,
                       application_deadline AS applicationDeadline,
                       days_remaining AS daysRemaining,
                       verification_status AS verificationStatus,
                       application_url AS applicationUrl
                FROM v_upcoming_deadlines
                LIMIT 10
                """));
        deadlines.put("closed", jdbc.queryForList("""
                SELECT id, name, provider_name AS providerName,
                       application_deadline AS applicationDeadline
                FROM scholarships
                WHERE status = 'ACTIVE' AND application_status = 'CLOSED'
                ORDER BY application_deadline DESC, id
                LIMIT 8
                """));
        deadlines.put("unconfirmed", jdbc.queryForList("""
                SELECT id, name, provider_name AS providerName,
                       academic_year AS academicYear
                FROM scholarships
                WHERE status = 'ACTIVE' AND application_deadline IS NULL
                ORDER BY id
                LIMIT 8
                """));
        response.put("deadlines", deadlines);

        // 6. Recent database activity (saved, eligibility checks, searches)
        response.put("recentActivity", namedJdbc.queryForList("""
                SELECT activityType, title, detail, activityAt
                FROM (
                    SELECT 'SAVED' AS activityType,
                           s.name AS title,
                           'Saved scholarship' AS detail,
                           ss.saved_at AS activityAt
                    FROM saved_scholarships ss
                    JOIN scholarships s ON s.id = ss.scholarship_id
                    WHERE ss.user_id = :userId
                    UNION ALL
                    SELECT 'ELIGIBILITY' AS activityType,
                           s.name AS title,
                           CONCAT(er.eligibility_status, ' — ', LEFT(er.reason, 90)) AS detail,
                           er.checked_at AS activityAt
                    FROM eligibility_results er
                    JOIN scholarships s ON s.id = er.scholarship_id
                    WHERE er.user_id = :userId
                    UNION ALL
                    SELECT 'SEARCH' AS activityType,
                           COALESCE(el.display_name, 'Scholarship Search') AS title,
                           CONCAT(ss.result_count, ' results found') AS detail,
                           ss.searched_at AS activityAt
                    FROM student_searches ss
                    LEFT JOIN education_levels el ON el.id = ss.education_level_id
                    WHERE ss.user_id = :userId
                ) combined
                ORDER BY activityAt DESC
                LIMIT 10
                """, new MapSqlParameterSource("userId", user.getId())));

        // 7. Reminders
        response.put("reminders", namedJdbc.queryForList("""
                SELECT r.scholarship_id AS scholarshipId,
                       s.name AS scholarshipName,
                       r.reminder_date AS reminderDate,
                       r.reminder_status AS reminderStatus
                FROM scholarship_reminders r
                JOIN scholarships s ON s.id = r.scholarship_id
                WHERE r.user_id = :userId
                ORDER BY r.reminder_date ASC
                """, new MapSqlParameterSource("userId", user.getId())));

        return response;
    }

    private User requireUser(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        return sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
    }
}
