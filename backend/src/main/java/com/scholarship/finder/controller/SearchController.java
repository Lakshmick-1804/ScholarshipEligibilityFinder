package com.scholarship.finder.controller;

import com.scholarship.finder.dto.ScholarshipResult;
import com.scholarship.finder.dto.StudentProfile;
import com.scholarship.finder.service.MatchingService;
import jakarta.validation.Valid;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * The door Screen 2 knocks on.
 *
 * POST http://localhost:8080/api/scholarships/search
 *
 * The frontend sends the student's answers as JSON in the request body;
 * we hand them to MatchingService and send the result cards back.
 */
@RestController
@RequestMapping("/api/scholarships")
@CrossOrigin(origins = "*")
public class SearchController {

    private final MatchingService matchingService;
    private final JdbcTemplate jdbc;

    public SearchController(MatchingService matchingService, JdbcTemplate jdbc) {
        this.matchingService = matchingService;
        this.jdbc = jdbc;
    }

    /**
     * @RequestBody -> read the JSON body and turn it into a StudentProfile
     * @Valid       -> run the checks written in StudentProfile
     *                 (e.g. educationLevelId must not be null)
     *
     * Returns a JSON array of result cards. An EMPTY array [] simply
     * means "no scholarships matched" - the frontend shows a friendly
     * message for that case.
     */
    @PostMapping("/search")
    public List<ScholarshipResult> search(@Valid @RequestBody StudentProfile profile) {
        List<ScholarshipResult> results = matchingService.search(profile);
        logSearch(profile, results.size());
        return results;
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
