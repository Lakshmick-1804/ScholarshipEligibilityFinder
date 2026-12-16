package com.scholarship.finder.controller;

import com.scholarship.finder.dto.ScholarshipResult;
import com.scholarship.finder.dto.StudentProfile;
import com.scholarship.finder.model.User;
import com.scholarship.finder.service.MatchingService;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlActivityLogger;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

/**
 * Search, eligibility matching, and side-by-side comparison endpoints.
 *
 * POST /api/scholarships/search
 * GET  /api/scholarships/eligibility-results
 * GET  /api/scholarships/compare?ids=1,2,3
 */
@RestController
@RequestMapping("/api/scholarships")
@CrossOrigin(origins = "*")
public class SearchController {

    private final MatchingService matchingService;
    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final SessionService sessionService;
    private final SqlActivityLogger sqlActivityLogger;

    public SearchController(MatchingService matchingService,
                            JdbcTemplate jdbc,
                            NamedParameterJdbcTemplate namedJdbc,
                            SessionService sessionService) {
        this(matchingService, jdbc, namedJdbc, sessionService, null);
    }

    @Autowired
    public SearchController(MatchingService matchingService,
                            JdbcTemplate jdbc,
                            NamedParameterJdbcTemplate namedJdbc,
                            SessionService sessionService,
                            SqlActivityLogger sqlActivityLogger) {
        this.matchingService = matchingService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.sessionService = sessionService;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    @PostMapping("/search")
    public List<ScholarshipResult> search(@Valid @RequestBody StudentProfile profile,
                                          HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        User loggedInUser = sessionService.validate(token).orElse(null);
        if (loggedInUser != null && profile.getUserId() == null) {
            profile.setUserId(loggedInUser.getId());
        }

        List<ScholarshipResult> results = matchingService.search(profile);
        logSearch(profile, results.size());
        if (sqlActivityLogger != null) {
            Integer uid = loggedInUser != null ? loggedInUser.getId() : profile.getUserId();
            sqlActivityLogger.log("SELECT", "scholarships", uid, "POST /api/scholarships/search",
                    "SELECT s.*, r.* FROM scholarships s JOIN scholarship_levels sl ON sl.scholarship_id = s.id LEFT JOIN scholarship_rules r ON r.scholarship_id = s.id WHERE sl.education_level_id = ? AND s.status = 'ACTIVE'",
                    results.size());
            sqlActivityLogger.log("INSERT", "student_searches", uid, "POST /api/scholarships/search",
                    "INSERT INTO student_searches (user_id, education_level_id, state_name, category, result_count) VALUES (?, ?, ?, ?, ?)",
                    1);
        }
        if (loggedInUser != null) {
            saveEligibilityResults(loggedInUser.getId(), results);
            if (sqlActivityLogger != null && !results.isEmpty()) {
                sqlActivityLogger.log("INSERT", "eligibility_results", loggedInUser.getId(), "POST /api/scholarships/search",
                        "INSERT INTO eligibility_results (user_id, scholarship_id, eligibility_status, reason) VALUES (?, ?, ?, ?)",
                        Math.min(15, results.size()));
            }
        }
        return results;
    }

    @GetMapping("/eligibility-results")
    public List<Map<String, Object>> eligibilityResults(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        User user = sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
        List<Map<String, Object>> rows = namedJdbc.queryForList("""
                SELECT er.id,
                       er.scholarship_id AS scholarshipId,
                       s.name AS scholarshipName,
                       s.provider_name AS providerName,
                       er.eligibility_status AS eligibilityStatus,
                       er.reason,
                       er.checked_at AS checkedAt,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.application_url AS applicationUrl
                FROM eligibility_results er
                JOIN scholarships s ON s.id = er.scholarship_id
                WHERE er.user_id = :userId
                ORDER BY er.checked_at DESC
                LIMIT 30
                """, new MapSqlParameterSource("userId", user.getId()));
        rows.forEach(row -> row.put("applicationDeadline", isoDate(row.get("applicationDeadline"))));
        if (sqlActivityLogger != null) {
            sqlActivityLogger.log("SELECT", "scholarships", null, "GET /api/scholarships/compare",
                    "SELECT s.*, (SELECT GROUP_CONCAT(...) FROM education_levels ...), (SELECT GROUP_CONCAT(...) FROM required_documents ...) FROM scholarships s WHERE s.id IN (?)",
                    rows.size());
        }
        return rows;
    }

    @GetMapping("/compare")
    public List<Map<String, Object>> compare(@RequestParam String ids) {
        List<Integer> idList;
        try {
            idList = Arrays.stream(ids.split(","))
                    .map(String::trim)
                    .filter(s -> !s.isEmpty())
                    .map(Integer::parseInt)
                    .distinct()
                    .limit(4)
                    .toList();
        } catch (NumberFormatException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Scholarship IDs must be integers.");
        }

        if (idList.isEmpty()) {
            return List.of();
        }

        List<Map<String, Object>> rows = namedJdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.government_category AS governmentCategory,
                       s.scholarship_type AS scholarshipType,
                       s.description,
                       s.eligibility_text AS eligibilityText,
                       s.benefit_text AS benefitText,
                       s.amount_text AS amountText,
                       s.income_limit_text AS incomeLimitText,
                       s.marks_limit_text AS marksLimitText,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.verification_status AS verificationStatus,
                       s.renewal_available AS renewalAvailable,
                       s.application_url AS applicationUrl,
                       (SELECT GROUP_CONCAT(el.display_name ORDER BY el.sort_order SEPARATOR ', ')
                        FROM scholarship_levels sl
                        JOIN education_levels el ON el.id = sl.education_level_id
                        WHERE sl.scholarship_id = s.id) AS levels,
                       (SELECT GROUP_CONCAT(c.name ORDER BY c.name SEPARATOR ', ')
                        FROM scholarship_categories sc
                        JOIN categories c ON c.id = sc.category_id
                        WHERE sc.scholarship_id = s.id) AS categories,
                       (SELECT GROUP_CONCAT(rd.document_name ORDER BY rd.document_name SEPARATOR ', ')
                        FROM scholarship_documents sd
                        JOIN required_documents rd ON rd.id = sd.document_id
                        WHERE sd.scholarship_id = s.id) AS documents
                FROM scholarships s
                WHERE s.id IN (:ids)
                ORDER BY FIELD(s.id, :ids)
                """, new MapSqlParameterSource("ids", idList));

        rows.forEach(row -> row.put("applicationDeadline", isoDate(row.get("applicationDeadline"))));
        if (sqlActivityLogger != null) {
            sqlActivityLogger.log("SELECT", "scholarships", null, "GET /api/scholarships/compare",
                    "SELECT s.*, (SELECT GROUP_CONCAT(...) FROM education_levels ...), (SELECT GROUP_CONCAT(...) FROM required_documents ...) FROM scholarships s WHERE s.id IN (?)",
                    rows.size());
        }
        return rows;
    }

    private Object isoDate(Object value) {
        if (value instanceof java.sql.Date date) return date.toLocalDate().toString();
        if (value instanceof java.sql.Timestamp ts) return ts.toLocalDateTime().toLocalDate().toString();
        if (value instanceof java.util.Date date) return new java.sql.Date(date.getTime()).toLocalDate().toString();
        return value;
    }

    private void saveEligibilityResults(Integer userId, List<ScholarshipResult> results) {
        try {
            List<Object[]> batchArgs = new ArrayList<>();
            for (ScholarshipResult r : results.stream().limit(15).toList()) {
                String status = switch (r.getMatchStatus()) {
                    case "POTENTIALLY_ELIGIBLE" -> "ELIGIBLE";
                    case "NOT_ELIGIBLE" -> "NOT_ELIGIBLE";
                    default -> "NEEDS_MORE_INFO";
                };
                String reason = (r.getReasons() != null && !r.getReasons().isEmpty())
                        ? String.join("; ", r.getReasons())
                        : "Checked against scholarship rules.";
                if (reason.length() > 490) {
                    reason = reason.substring(0, 490) + "...";
                }
                batchArgs.add(new Object[]{userId, r.getId(), status, reason});
            }
            if (!batchArgs.isEmpty()) {
                jdbc.batchUpdate("""
                        INSERT INTO eligibility_results (user_id, scholarship_id, eligibility_status, reason)
                        VALUES (?, ?, ?, ?)
                        """, batchArgs);
            }
        } catch (Exception ignored) {
            // Never block search response if history persistence fails.
        }
    }

    private void logSearch(StudentProfile profile, int resultCount) {
        try {
            jdbc.update("""
                    INSERT INTO student_searches
                        (user_id, education_level_id, class_or_year, state_name, category,
                         gender, income_min, income_max, marks_percentage, admission_route,
                         institute_type, course_name, branch_name, year_of_study,
                         fresh_or_renewal, result_count)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    profile.getUserId(),
                    profile.getEducationLevelId(),
                    profile.getCurrentClass(),
                    profile.getStateName(),
                    profile.getCategory(),
                    profile.getGender(),
                    profile.getIncomeRangeMin(),
                    profile.getIncomeRangeMax(),
                    profile.getMarksPercentage(),
                    profile.getAdmissionRoute(),
                    profile.getInstituteType(),
                    profile.getCourseName(),
                    profile.getBranchName(),
                    profile.getYearOfStudy(),
                    profile.getFreshOrRenewal(),
                    resultCount);
        } catch (Exception ignored) {
            // Search history is optional; a logging error must not stop the student.
        }
    }
}
