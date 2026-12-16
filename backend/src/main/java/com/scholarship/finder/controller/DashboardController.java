package com.scholarship.finder.controller;

import com.scholarship.finder.dto.ScholarshipResult;
import com.scholarship.finder.dto.StudentProfile;
import com.scholarship.finder.model.User;
import com.scholarship.finder.service.MatchingService;
import com.scholarship.finder.service.NotificationService;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlActivityLogger;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Personalized Student Dashboard API.
 * All counts, recommendations, saved items, and deadlines are queried from MySQL.
 */
@RestController
@RequestMapping("/api/dashboard")
public class DashboardController {

    private final SessionService sessionService;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final MatchingService matchingService;
    private final NotificationService notificationService;
    private final SqlActivityLogger sqlActivityLogger;

    public DashboardController(SessionService sessionService,
                               NamedParameterJdbcTemplate namedJdbc,
                               MatchingService matchingService,
                               NotificationService notificationService,
                               SqlActivityLogger sqlActivityLogger) {
        this.sessionService = sessionService;
        this.namedJdbc = namedJdbc;
        this.matchingService = matchingService;
        this.notificationService = notificationService;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    @GetMapping
    public Map<String, Object> dashboard(HttpServletRequest request) {
        User user = requireUser(request);
        MapSqlParameterSource userParam = new MapSqlParameterSource("userId", user.getId());
        Map<String, Object> response = new LinkedHashMap<>();

        // 1. Student profile joined with education_levels and institutions
        Map<String, Object> student = namedJdbc.queryForMap("""
                SELECT u.id,
                       u.full_name AS fullName,
                       u.email,
                       u.role,
                       u.education_level_id AS educationLevelId,
                       el.display_name AS educationLevelName,
                       u.institution_id AS institutionId,
                       i.name AS institutionName,
                       u.course,
                       u.current_class AS currentClass,
                       u.category,
                       u.state_name AS stateName
                FROM users u
                LEFT JOIN education_levels el ON el.id = u.education_level_id
                LEFT JOIN institutions i ON i.id = u.institution_id
                WHERE u.id = :userId
                """, userParam);
        response.put("student", student);

        // 2. Saved scholarships (private to this user)
        List<Map<String, Object>> saved = namedJdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.benefit_text AS benefitText,
                       s.amount_text AS amountText,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.application_url AS applicationUrl,
                       s.info_url AS infoUrl,
                       ss.saved_at AS savedAt
                FROM saved_scholarships ss
                JOIN scholarships s ON s.id = ss.scholarship_id
                WHERE ss.user_id = :userId
                ORDER BY ss.saved_at DESC
                """, userParam);

        LocalDate today = notificationService.todayInAppZone();
        for (Map<String, Object> row : saved) {
            LocalDate deadline = toLocalDate(row.get("applicationDeadline"));
            if (deadline == null) {
                row.put("applicationDeadline", null);
                row.put("daysRemaining", null);
            } else {
                row.put("applicationDeadline", deadline.toString());
                row.put("daysRemaining", ChronoUnit.DAYS.between(today, deadline));
            }
        }
        response.put("savedScholarships", saved);

        Set<Integer> savedIds = saved.stream()
                .map(row -> ((Number) row.get("id")).intValue())
                .collect(Collectors.toSet());

        // 3. Upcoming deadlines ONLY from the student's saved scholarships
        List<Map<String, Object>> savedDeadlines = saved.stream()
                .filter(row -> row.get("applicationDeadline") != null
                        && row.get("daysRemaining") instanceof Number n
                        && n.longValue() >= 0)
                .sorted((a, b) -> Long.compare(
                        ((Number) a.get("daysRemaining")).longValue(),
                        ((Number) b.get("daysRemaining")).longValue()))
                .toList();
        response.put("savedDeadlines", savedDeadlines);

        // 4. Overview counts in a single fast SQL query
        Map<String, Object> dbCounts = namedJdbc.queryForMap("""
                SELECT
                    (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE') AS totalScholarships,
                    (SELECT COUNT(*) FROM notifications WHERE user_id = :userId AND is_read = 0) AS unreadNotifications
                """, userParam);

        // 5. Profile-matched recommendations
        List<Map<String, Object>> recommendations = Collections.emptyList();
        long matchingCount = 0;
        if (user.getEducationLevelId() != null) {
            StudentProfile profile = new StudentProfile();
            profile.setUserId(user.getId());
            profile.setEducationLevelId(user.getEducationLevelId());
            profile.setStateName(user.getStateName());
            profile.setCategory(user.getCategory());
            profile.setCourseName(user.getCourse());
            profile.setCurrentClass(user.getCurrentClass());

            List<ScholarshipResult> matched = matchingService.search(profile);
            List<ScholarshipResult> relevant = matched.stream()
                    .filter(r -> !"NOT_ELIGIBLE".equalsIgnoreCase(r.getMatchStatus()))
                    .toList();
            matchingCount = relevant.size();

            Object lvlObj = student.get("educationLevelName");
            String levelName = lvlObj == null ? "" : lvlObj.toString();
            recommendations = relevant.stream().limit(6).map(r -> {
                Map<String, Object> card = new LinkedHashMap<>();
                card.put("id", r.getId());
                card.put("name", r.getName());
                card.put("providerName", r.getProviderName());
                card.put("benefitText", r.getBenefitText());
                card.put("amountText", r.getAmountText());
                card.put("applicationDeadline", r.getApplicationDeadline() != null
                        ? r.getApplicationDeadline().toString() : null);
                card.put("educationLevelName", levelName);
                card.put("matchStatus", r.getMatchStatus());
                card.put("reasons", r.getReasons());
                card.put("applicationUrl", r.getApplicationUrl());
                card.put("infoUrl", r.getInfoUrl());
                card.put("isSaved", savedIds.contains(r.getId()));
                return card;
            }).toList();
        }
        response.put("recommendations", recommendations);

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("totalScholarships", dbCounts.get("totalScholarships"));
        summary.put("matchingLevel", matchingCount);
        summary.put("savedScholarships", saved.size());
        summary.put("savedUpcomingDeadlines", savedDeadlines.size());
        summary.put("unreadNotifications", dbCounts.get("unreadNotifications"));
        response.put("summary", summary);
        sqlActivityLogger.log("SELECT", "users,saved_scholarships,scholarships", user.getId(), "GET /api/dashboard",
                "SELECT u.*, el.display_name, i.name FROM users u ...; SELECT s.* FROM saved_scholarships ss JOIN scholarships s ... WHERE ss.user_id = ?",
                1 + saved.size());

        return response;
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
