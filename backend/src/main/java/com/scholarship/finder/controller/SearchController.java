package com.scholarship.finder.controller;

import com.scholarship.finder.dto.ScholarshipResult;
import com.scholarship.finder.dto.StudentProfile;
import com.scholarship.finder.model.User;
import com.scholarship.finder.service.MatchingService;
import com.scholarship.finder.service.SessionService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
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

import java.util.Arrays;
import java.util.List;
import java.util.Map;

/**
 * The door Screen 2 knocks on.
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

    public SearchController(MatchingService matchingService,
                            JdbcTemplate jdbc,
                            NamedParameterJdbcTemplate namedJdbc,
                            SessionService sessionService) {
        this.matchingService = matchingService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.sessionService = sessionService;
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
        if (loggedInUser != null) {
            saveEligibilityResults(loggedInUser.getId(), results);
        }
        return results;
    }

    @GetMapping("/eligibility-results")
    public List<Map<String, Object>> eligibilityResults(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        User user = sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
        return namedJdbc.queryForList("""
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
    }

    @GetMapping("/compare")
    public List<Map<String, Object>> compare(@RequestParam String ids) {
        List<Integer> idList = Arrays.stream(ids.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .map(Integer::parseInt)
                .distinct()
                .limit(4)
                .toList();
        if (idList.isEmpty()) {
            return List.of();
        }
        return namedJdbc.queryForList("""
                SELECT s.id,
                       s.name,
                       s.provider_name AS providerName,
                       s.government_category AS governmentCategory,
                       s.scholarship_type AS scholarshipType,
                       s.benefit_text AS benefitText,
                       s.amount_text AS amountText,
                       s.income_limit_text AS incomeLimitText,
                       s.marks_limit_text AS marksLimitText,
                       s.application_status AS applicationStatus,
                       s.application_deadline AS applicationDeadline,
                       s.verification_status AS verificationStatus,
                       s.renewal_available AS renewalAvailable,
                       s.application_url AS applicationUrl,
                       GROUP_CONCAT(DISTINCT el.display_name ORDER BY el.sort_order SEPARATOR ', ') AS levels,
                       GROUP_CONCAT(DISTINCT c.name ORDER BY c.name SEPARATOR ', ') AS categories,
                       GROUP_CONCAT(DISTINCT rd.document_name ORDER BY rd.document_name SEPARATOR ', ') AS documents
                FROM scholarships s
                LEFT JOIN scholarship_levels sl ON sl.scholarship_id = s.id
                LEFT JOIN education_levels el ON el.id = sl.education_level_id
                LEFT JOIN scholarship_categories sc ON sc.scholarship_id = s.id
                LEFT JOIN categories c ON c.id = sc.category_id
                LEFT JOIN scholarship_documents sd ON sd.scholarship_id = s.id
                LEFT JOIN required_documents rd ON rd.id = sd.document_id
                WHERE s.id IN (:ids)
                GROUP BY s.id, s.name, s.provider_name, s.government_category, s.scholarship_type,
                         s.benefit_text, s.amount_text, s.income_limit_text, s.marks_limit_text,
                         s.application_status, s.application_deadline, s.verification_status,
                         s.renewal_available, s.application_url
                ORDER BY FIELD(s.id, :ids)
                """, new MapSqlParameterSource("ids", idList));
    }

    private void saveEligibilityResults(Integer userId, List<ScholarshipResult> results) {
        try {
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
                jdbc.update("""
                        INSERT INTO eligibility_results (user_id, scholarship_id, eligibility_status, reason)
                        VALUES (?, ?, ?, ?)
                        """, userId, r.getId(), status, reason);
            }
        } catch (Exception ignored) {
            // Never block search response if history persistence fails.
        }
    }

    /**
     * Privacy-safe search history.
     *
     * We store only what is needed to improve the catalogue (level, state,
     * category, income band, marks, route). We NEVER store Aadhaar, bank
     * details, passwords or private documents.
     *
     * Logging must never break the search, so every failure is swallowed.
     */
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
