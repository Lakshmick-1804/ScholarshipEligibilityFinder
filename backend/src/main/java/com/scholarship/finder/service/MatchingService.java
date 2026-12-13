package com.scholarship.finder.service;

import com.scholarship.finder.dto.ScholarshipResult;
import com.scholarship.finder.dto.StudentProfile;
import com.scholarship.finder.model.EducationLevel;
import com.scholarship.finder.model.Scholarship;
import com.scholarship.finder.model.ScholarshipRule;
import com.scholarship.finder.repository.EducationLevelRepository;
import com.scholarship.finder.repository.ScholarshipRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.text.NumberFormat;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;

/**
 * THE MATCHING ENGINE - the brain of the project.
 *
 * For every scholarship that covers the student's education level:
 *   1. read its rules (category, income, state, marks, gender, admission
 *      route, institute type, fresh/renewal, questions);
 *   2. compare each rule with the student's answers;
 *   3. decide one of three outcomes:
 *        NOT_ELIGIBLE         -> a confirmed mandatory condition fails
 *        NEEDS_VERIFICATION   -> information is missing, the record is not
 *                                verified, or only a preference fails
 *        POTENTIALLY_ELIGIBLE -> every rule we could check passed
 *
 * It NEVER says "you will get this scholarship" and never guarantees
 * selection. The final decision belongs to the provider.
 */
@Service
public class MatchingService {

    // Outcome of checking ONE rule
    private static final String PASS = "PASS";
    private static final String FAIL = "FAIL";
    private static final String UNKNOWN = "UNKNOWN";

    // Overall result labels
    private static final String POTENTIALLY_ELIGIBLE = "POTENTIALLY_ELIGIBLE";
    private static final String NEEDS_VERIFICATION = "NEEDS_VERIFICATION";
    private static final String NOT_ELIGIBLE = "NOT_ELIGIBLE";

    private final ScholarshipRepository scholarshipRepository;
    private final EducationLevelRepository educationLevelRepository;

    public MatchingService(ScholarshipRepository scholarshipRepository,
                           EducationLevelRepository educationLevelRepository) {
        this.scholarshipRepository = scholarshipRepository;
        this.educationLevelRepository = educationLevelRepository;
    }

    /**
     * Main entry point used by SearchController.
     *
     * @Transactional(readOnly = true) keeps one database session open for
     * the whole method so lazy relationships (levels, rules) can be read.
     */
    @Transactional(readOnly = true)
    public List<ScholarshipResult> search(StudentProfile profile) {

        EducationLevel level = educationLevelRepository
                .findById(profile.getEducationLevelId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "Education level not found: " + profile.getEducationLevelId()));

        List<Scholarship> candidates =
                scholarshipRepository.findByLevelAndStatus(level.getId(), "ACTIVE");

        List<ScholarshipResult> results = new ArrayList<>();

        for (Scholarship scholarship : candidates) {
            results.add(evaluateScholarship(scholarship, level, profile));
        }

        // Strongest / most useful records first.
        results.sort(Comparator
                .comparing((ScholarshipResult r) -> "Reliance Foundation".equalsIgnoreCase(r.getProviderName()) ? 0 : 1)
                .thenComparing(r -> "OPEN".equals(r.getApplicationStatus()) ? 0 : 1)
                .thenComparing(r -> switch (r.getMatchStatus() == null ? "" : r.getMatchStatus()) {
                    case POTENTIALLY_ELIGIBLE -> 0;
                    case NEEDS_VERIFICATION -> 1;
                    case NOT_ELIGIBLE -> 2;
                    default -> 3;
                })
                .thenComparing(ScholarshipResult::getId));

        return results;
    }

    /**
     * Checks one scholarship against the student profile and ALWAYS returns
     * a card, so the student can see why a scheme is not eligible.
     */
    private ScholarshipResult evaluateScholarship(Scholarship scholarship,
                                                  EducationLevel level,
                                                  StudentProfile profile) {

        List<String> reasons = new ArrayList<>();
        List<String> pending = new ArrayList<>();
        List<String> failures = new ArrayList<>();
        boolean needsVerification = false;

        reasons.add("Your education level (" + level.getDisplayName()
                + ") is covered by this scholarship");

        List<ScholarshipRule> rules = scholarship.getRules();

        if (rules == null || rules.isEmpty()) {
            needsVerification = true;
            pending.add("Detailed eligibility criteria are not stored yet - please check the official page");
        } else {
            for (ScholarshipRule rule : rules) {
                String outcome = evaluateRule(rule, profile);

                if (PASS.equals(outcome)) {
                    reasons.add(reasonText(rule, profile));

                } else if (FAIL.equals(outcome)) {
                    if (Boolean.TRUE.equals(rule.getMandatory())) {
                        failures.add(describeRule(rule));
                    } else {
                        pending.add("Does not meet a preferred criterion: " + describeRule(rule));
                        needsVerification = true;
                    }

                } else {
                    needsVerification = true;
                    pending.add(missingText(rule));
                }
            }
        }

        // A record that has not been checked against the current official
        // notification can never be shown as fully eligible.
        if (scholarship.getVerificationStatus() != null
                && !"VERIFIED".equalsIgnoreCase(scholarship.getVerificationStatus())) {
            needsVerification = true;
            pending.add("Verification status: " + prettyVerification(scholarship.getVerificationStatus())
                    + (scholarship.getLastVerifiedDate() != null
                        ? " (last checked " + scholarship.getLastVerifiedDate() + ")"
                        : "")
                    + ". Confirm current-year details on the official page.");
        }

        if (scholarship.getRequiresVerificationNote() != null
                && !scholarship.getRequiresVerificationNote().isBlank()) {
            pending.add(scholarship.getRequiresVerificationNote());
        }

        ScholarshipResult result = new ScholarshipResult();
        result.setId(scholarship.getId());
        result.setName(scholarship.getName());
        result.setProviderName(scholarship.getProviderName());
        result.setProviderType(scholarship.getProviderType());
        result.setLogoUrl(scholarship.getLogoUrl());
        result.setDescription(scholarship.getDescription());
        result.setEligibilityText(scholarship.getEligibilityText());
        result.setCourseEligibility(scholarship.getCourseEligibility());
        result.setIncomeLimitText(scholarship.getIncomeLimitText());
        result.setMarksLimitText(scholarship.getMarksLimitText());
        result.setBenefitText(scholarship.getBenefitText());
        result.setAmountText(scholarship.getAmountText() != null
                ? scholarship.getAmountText()
                : formatAmount(scholarship.getAmountMin(), scholarship.getAmountMax()));

        // Catalogue / verification fields
        result.setGovernmentCategory(scholarship.getGovernmentCategory());
        result.setScholarshipType(scholarship.getScholarshipType());
        result.setAdmissionTypeText(scholarship.getAdmissionTypeText());
        result.setEligibleCategoryText(scholarship.getEligibleCategoryText());
        result.setGenderCriteria(scholarship.getGenderCriteria());
        result.setEligibleClassText(scholarship.getEligibleClassText());
        result.setEligibleStage(scholarship.getEligibleStage());
        result.setFreshEntryClass(scholarship.getFreshEntryClass());
        result.setRenewalAvailable(scholarship.getRenewalAvailable());
        result.setVerificationStatus(scholarship.getVerificationStatus());
        result.setVerificationNote(scholarship.getVerificationNote());
        result.setSourceCode(scholarship.getSourceCode());
        result.setSourceNotes(scholarship.getSourceNotes());
        result.setRecordOrigin(scholarship.getRecordOrigin());

        // Decide the final label. A hard failure always wins.
        if (!failures.isEmpty()) {
            result.setMatchStatus(NOT_ELIGIBLE);
            for (String failure : failures) {
                reasons.add("Not eligible: does not satisfy " + failure);
            }
        } else if (needsVerification) {
            result.setMatchStatus(NEEDS_VERIFICATION);
        } else {
            result.setMatchStatus(POTENTIALLY_ELIGIBLE);
        }

        result.setReasons(reasons);
        result.setPendingChecks(pending);

        // Official links
        result.setApplicationStatus(scholarship.getApplicationStatus());
        result.setApplicationUrl(scholarship.getApplicationUrl());
        result.setInfoUrl(scholarship.getInfoUrl());
        result.setNotificationUrl(scholarship.getNotificationUrl());
        result.setLinkNotice(buildLinkNotice(scholarship));
        result.setApplicationOpenDate(scholarship.getApplicationOpenDate());
        result.setApplicationDeadline(scholarship.getApplicationDeadline());
        result.setLastVerifiedDate(scholarship.getLastVerifiedDate());
        result.setAcademicYear(scholarship.getAcademicYear());
        result.setRequiredDocuments(scholarship.getRequiredDocuments());

        return result;
    }

    // ==================================================================
    // Rule checking
    // ==================================================================

    private String evaluateRule(ScholarshipRule rule, StudentProfile profile) {
        String type = rule.getRuleType() == null ? "" : rule.getRuleType().toUpperCase();

        switch (type) {

            case "CATEGORY": {
                if (isBlank(profile.getCategory())) {
                    return UNKNOWN;
                }
                return matchesList(rule.getValueText(), profile.getCategory()) ? PASS : FAIL;
            }

            case "STATE": {
                if (isBlank(profile.getStateName())) {
                    return UNKNOWN;
                }
                // "All India" means the scheme is open in every state.
                if (rule.getValueText() != null
                        && rule.getValueText().trim().equalsIgnoreCase("All India")) {
                    return PASS;
                }
                return matchesList(rule.getValueText(), profile.getStateName()) ? PASS : FAIL;
            }

            case "INCOME": {
                Integer incomeMin = profile.getIncomeRangeMin();
                Integer incomeMax = profile.getIncomeRangeMax();

                if (incomeMin == null && incomeMax == null) {
                    return UNKNOWN;   // "prefer not to say"
                }
                if (rule.getValueNum() == null) {
                    return UNKNOWN;
                }

                int limit = rule.getValueNum();
                String op = rule.getOperator() == null ? "" : rule.getOperator().toUpperCase();

                /* The student gave a RANGE, so we only answer when the whole
                   range is safely on one side of the limit:
                     max <= limit  -> clearly inside   -> PASS
                     min >  limit  -> clearly outside  -> FAIL
                     otherwise     -> partly inside    -> UNKNOWN */
                return switch (op) {
                    case "LTE" -> {
                        if (incomeMax != null && incomeMax <= limit) {
                            yield PASS;
                        }
                        if (incomeMin != null && incomeMin > limit) {
                            yield FAIL;
                        }
                        yield UNKNOWN;
                    }
                    case "GTE" -> {
                        if (incomeMin != null && incomeMin >= limit) {
                            yield PASS;
                        }
                        if (incomeMax != null && incomeMax < limit) {
                            yield FAIL;
                        }
                        yield UNKNOWN;
                    }
                    default -> UNKNOWN;
                };
            }

            case "MARKS": {
                if (profile.getMarksPercentage() == null || rule.getValueNum() == null) {
                    return UNKNOWN;
                }
                int marks = profile.getMarksPercentage();
                int required = rule.getValueNum();
                String op = rule.getOperator() == null ? "" : rule.getOperator().toUpperCase();

                return switch (op) {
                    case "GTE" -> marks >= required ? PASS : FAIL;
                    case "LTE" -> marks <= required ? PASS : FAIL;
                    default -> UNKNOWN;
                };
            }

            case "GENDER": {
                if (isBlank(profile.getGender())) {
                    return UNKNOWN;
                }
                String ruleValue = safe(rule.getValueText()).trim();
                if (ruleValue.equalsIgnoreCase("All")
                        || ruleValue.equalsIgnoreCase("All genders")
                        || ruleValue.equalsIgnoreCase("Any")) {
                    return PASS;
                }
                return matchesList(ruleValue, profile.getGender()) ? PASS : FAIL;
            }

            case "ADMISSION_ROUTE": {
                String route = safe(profile.getAdmissionRoute()).trim();
                if (isBlank(route) || route.equalsIgnoreCase("NA")
                        || route.equalsIgnoreCase("Not applicable")) {
                    // We do not know the route yet; do not declare a failure.
                    return UNKNOWN;
                }
                return matchesList(rule.getValueText(), route) ? PASS : FAIL;
            }

            case "INSTITUTE_TYPE": {
                String typeValue = normaliseInstituteType(profile.getInstituteType());
                if (isBlank(typeValue) || typeValue.equalsIgnoreCase("Not sure")) {
                    return UNKNOWN;
                }
                return matchesList(rule.getValueText(), typeValue) ? PASS : FAIL;
            }

            case "FRESH_ENTRY": {
                String fresh = safe(profile.getFreshOrRenewal()).trim();
                if (isBlank(fresh)) {
                    return UNKNOWN;
                }
                return fresh.equalsIgnoreCase("FRESH") ? PASS : FAIL;
            }

            case "COURSE": {
                if (isBlank(profile.getCourseName())) {
                    return UNKNOWN;
                }
                return matchesList(rule.getValueText(), profile.getCourseName()) ? PASS : FAIL;
            }

            case "QUESTION": {
                if (rule.getQuestionText() == null || rule.getValueText() == null) {
                    return UNKNOWN;
                }
                String answer = profile.getAnswers() == null
                        ? null
                        : profile.getAnswers().get(rule.getQuestionText());
                if (isBlank(answer)) {
                    return UNKNOWN;
                }
                return answer.trim().equalsIgnoreCase(rule.getValueText().trim())
                        ? PASS
                        : FAIL;
            }

            default:
                // Unknown rule type: we cannot check it, so we stay honest.
                return UNKNOWN;
        }
    }

    // ==================================================================
    // Human-readable texts for the result card
    // ==================================================================

    private String reasonText(ScholarshipRule rule, StudentProfile profile) {
        String type = rule.getRuleType() == null ? "" : rule.getRuleType().toUpperCase();

        return switch (type) {
            case "CATEGORY" -> "Your category (" + profile.getCategory() + ") is accepted";
            case "STATE" -> {
                boolean allIndia = rule.getValueText() != null
                        && rule.getValueText().trim().equalsIgnoreCase("All India");
                yield allIndia
                        ? "Open to students from all states and union territories"
                        : "Available in your state (" + profile.getStateName() + ")";
            }
            case "INCOME" -> "Your family income range (" + formatIncomeRange(profile)
                    + ") is within the limit of \u20B9" + formatNumber(rule.getValueNum());
            case "MARKS" -> "Your marks (" + profile.getMarksPercentage()
                    + "%) meet the requirement of " + rule.getValueNum() + "%";
            case "GENDER" -> "The scheme's gender condition matches your answer";
            case "ADMISSION_ROUTE" -> "Your admission route (" + profile.getAdmissionRoute()
                    + ") is accepted";
            case "INSTITUTE_TYPE" -> "Your institution type ("
                    + normaliseInstituteType(profile.getInstituteType()) + ") is accepted";
            case "FRESH_ENTRY" -> "You are applying as a fresh / first-year student";
            case "COURSE" -> "Your course (" + profile.getCourseName() + ") is accepted";
            case "QUESTION" -> "Your answer to \"" + rule.getQuestionText() + "\": "
                    + profile.getAnswers().get(rule.getQuestionText());
            default -> "Criterion accepted";
        };
    }

    private String missingText(ScholarshipRule rule) {
        String type = rule.getRuleType() == null ? "" : rule.getRuleType().toUpperCase();

        return switch (type) {
            case "CATEGORY" -> "Your social category is needed to confirm this scholarship";
            case "STATE" -> "Your state or union territory is needed to confirm this scholarship";
            case "INCOME" -> "Your annual family income is needed to confirm this scholarship";
            case "MARKS" -> "Your previous marks are needed to confirm this scholarship";
            case "GENDER" -> "Your gender is needed to confirm this scholarship";
            case "ADMISSION_ROUTE" -> "Your admission route (KCET / DCET / other) is needed to confirm this scholarship";
            case "INSTITUTE_TYPE" -> "Your school/college type (government, aided or private) is needed";
            case "FRESH_ENTRY" -> "Whether you are a fresh or continuing student is needed";
            case "COURSE" -> "Your course name is needed to confirm this scholarship";
            case "QUESTION" -> "Please answer: " + rule.getQuestionText();
            default -> "A criterion could not be checked - please see the official page";
        };
    }

    private String describeRule(ScholarshipRule rule) {
        String type = rule.getRuleType() == null ? "" : rule.getRuleType().toUpperCase();
        return switch (type) {
            case "CATEGORY" -> "the category condition (" + safe(rule.getValueText()) + ")";
            case "STATE" -> "the state condition (" + safe(rule.getValueText()) + ")";
            case "INCOME" -> "the income limit of \u20B9" + formatNumber(rule.getValueNum());
            case "MARKS" -> "the minimum marks (" + rule.getValueNum() + "%)";
            case "GENDER" -> "the gender condition (" + safe(rule.getValueText()) + ")";
            case "ADMISSION_ROUTE" -> "the admission-route condition (" + safe(rule.getValueText()) + ")";
            case "INSTITUTE_TYPE" -> "the institution-type condition (" + safe(rule.getValueText()) + ")";
            case "FRESH_ENTRY" -> "the fresh-entry condition";
            case "COURSE" -> "the course condition (" + safe(rule.getValueText()) + ")";
            case "QUESTION" -> safe(rule.getQuestionText());
            default -> "an extra criterion";
        };
    }

    // ==================================================================
    // Official link handling (requirement 7)
    // ==================================================================

    /**
     * Decides what the card should say about applications.
     * Never invents a URL: if the link is missing, we say so.
     */
    private String buildLinkNotice(Scholarship scholarship) {
        String status = scholarship.getApplicationStatus() == null
                ? "UNKNOWN"
                : scholarship.getApplicationStatus().toUpperCase();

        boolean hasApplyLink = scholarship.getApplicationUrl() != null
                && !scholarship.getApplicationUrl().isBlank();

        return switch (status) {
            case "OPEN" -> hasApplyLink
                    ? null
                    : "Application link currently unavailable";
            case "UPCOMING" -> scholarship.getApplicationOpenDate() != null
                    ? "Applications open on " + scholarship.getApplicationOpenDate()
                    : "Applications are not open yet";
            case "CLOSED" -> "Applications are closed for the current cycle";
            default -> "Application status not confirmed - please check the official page";
        };
    }

    // ==================================================================
    // Small helpers
    // ==================================================================

    private boolean isBlank(String value) {
        return value == null || value.trim().isEmpty();
    }

    /** Supports comma separated rule values, e.g. "SC, ST". */
    private boolean matchesList(String ruleValue, String studentValue) {
        if (isBlank(ruleValue) || isBlank(studentValue)) {
            return false;
        }
        for (String part : ruleValue.split(",")) {
            if (part.trim().equalsIgnoreCase(studentValue.trim())) {
                return true;
            }
        }
        return false;
    }

    /** The form sends codes; the database stores readable labels. */
    private String normaliseInstituteType(String value) {
        if (isBlank(value)) {
            return "";
        }
        return switch (value.trim().toUpperCase()) {
            case "GOVERNMENT" -> "Government";
            case "AIDED" -> "Government-aided";
            case "PRIVATE" -> "Private";
            case "NOT_SURE" -> "Not sure";
            default -> value.trim();
        };
    }

    private String prettyVerification(String status) {
        if (status == null) {
            return "Not confirmed";
        }
        return switch (status.toUpperCase()) {
            case "VERIFIED" -> "Verified";
            case "TO_BE_REVERIFIED" -> "To be re-verified";
            case "NOT_CONFIRMED" -> "Not confirmed";
            case "ARCHIVED" -> "Archived";
            default -> status;
        };
    }

    /** Turns the stored range into readable text, e.g. "₹1,00,000 - ₹2,50,000". */
    private String formatIncomeRange(StudentProfile profile) {
        Integer min = profile.getIncomeRangeMin();
        Integer max = profile.getIncomeRangeMax();

        if (min == null && max == null) {
            return "not provided";
        }
        if (min != null && max != null) {
            return "\u20B9" + formatNumber(min) + " - \u20B9" + formatNumber(max);
        }
        if (min != null) {
            return "above \u20B9" + formatNumber(min);
        }
        return "up to \u20B9" + formatNumber(max);
    }

    private String formatAmount(Integer min, Integer max) {
        if (min == null && max == null) {
            return null;   // amount not officially stated
        }
        if (min != null && max != null && !min.equals(max)) {
            return "\u20B9" + formatNumber(min) + " - \u20B9" + formatNumber(max);
        }
        Integer value = (max != null) ? max : min;
        return "\u20B9" + formatNumber(value);
    }

    /** Indian digit grouping, e.g. 250000 -> 2,50,000. */
    private String formatNumber(Integer value) {
        if (value == null) {
            return "-";
        }
        NumberFormat format = NumberFormat.getNumberInstance(Locale.of("en", "IN"));
        return format.format(value);
    }

    private String safe(String value) {
        return value == null ? "" : value;
    }
}
