package com.scholarship.finder.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

import java.util.HashMap;
import java.util.Map;

/**
 * DTO = Data Transfer Object.
 *
 * This class is NOT a database table. It is the shape of the JSON that
 * Screen 2 sends to the backend when the student presses "Find
 * scholarships".
 *
 * Example JSON the frontend will send:
 * {
 *   "educationLevelId": 10,
 *   "stateName": "Karnataka",
 *   "category": "OBC",
 *   "incomeRangeMin": 100000,
 *   "incomeRangeMax": 250000,
 *   "marksPercentage": 78,
 *   "courseName": "BSc Computer Science",
 *   "yearOfStudy": "2nd year",
 *   "answers": { "Are you currently enrolled?": "Yes" }
 * }
 *
 * PRIVACY: this class deliberately has NO fields for Aadhaar number,
 * bank account, password, phone or address. If a field is not here,
 * it can never reach our backend.
 */
public class StudentProfile {

    /** Which card the student tapped on Screen 1. Required. */
    @NotNull(message = "Please select your education level")
    private Integer educationLevelId;

    /** e.g. "Karnataka", "Delhi". Optional (some rules may need it). */
    private String stateName;

    /** General / SC / ST / OBC / EWS / Minority. Optional. */
    private String category;

    /**
     * Annual family income RANGE in rupees (the student picks a range,
     * because asking for an exact amount felt intrusive and inaccurate).
     *
     * Example from the frontend:
     *   "1,00,000 - 2,50,000"  ->  incomeRangeMin = 100000,
     *                              incomeRangeMax = 250000
     *   "Above 8,00,000"       ->  incomeRangeMin = 800001,
     *                              incomeRangeMax = null
     *
     * Both null means "prefer not to say".
     */
    @Min(value = 0, message = "Income cannot be negative")
    private Integer incomeRangeMin;

    @Min(value = 0, message = "Income cannot be negative")
    private Integer incomeRangeMax;

    /** Previous academic marks as a percentage (0-100). Optional. */
    @Min(value = 0, message = "Marks cannot be below 0")
    @Max(value = 100, message = "Marks cannot be above 100")
    private Integer marksPercentage;

    /** School or college name. Optional; some schemes are school-specific. */
    private String instituteName;

    /** e.g. "BSc Computer Science" - only relevant for some levels. */
    private String courseName;

    /** Branch / specialisation, e.g. "Computer Science". */
    private String branchName;

    /** e.g. "1st year", "2nd year". */
    private String yearOfStudy;

    /** Female / Male / Other / Prefer not to say. Optional. */
    private String gender;

    /** KCET / DCET / OTHER / NA. Separate from the education level. */
    private String admissionRoute;

    /** Government / Government-aided / Private / Not sure. */
    private String instituteType;

    /** FRESH (first year) or RENEWAL (continuing student). */
    private String freshOrRenewal;

    /** Exact class label (used for search logging, not for matching). */
    private String currentClass;

    /** Logged-in user id, when available. Only used to store search history. */
    private Integer userId;

    /**
     * Answers to scholarship-specific questions, e.g.
     *   { "Are you a first-generation learner?": "Yes" }
     * The key must match the rule's questionText exactly.
     */
    private Map<String, String> answers = new HashMap<>();

    public StudentProfile() {
    }

    // ------------------------------------------------------------------
    // Getters and setters (Spring uses these to read the incoming JSON)
    // ------------------------------------------------------------------

    public Integer getEducationLevelId() {
        return educationLevelId;
    }

    public void setEducationLevelId(Integer educationLevelId) {
        this.educationLevelId = educationLevelId;
    }

    public String getStateName() {
        return stateName;
    }

    public void setStateName(String stateName) {
        this.stateName = stateName;
    }

    public String getCategory() {
        return category;
    }

    public void setCategory(String category) {
        this.category = category;
    }

    public Integer getIncomeRangeMin() {
        return incomeRangeMin;
    }

    public void setIncomeRangeMin(Integer incomeRangeMin) {
        this.incomeRangeMin = incomeRangeMin;
    }

    public Integer getIncomeRangeMax() {
        return incomeRangeMax;
    }

    public void setIncomeRangeMax(Integer incomeRangeMax) {
        this.incomeRangeMax = incomeRangeMax;
    }

    public Integer getMarksPercentage() {
        return marksPercentage;
    }

    public void setMarksPercentage(Integer marksPercentage) {
        this.marksPercentage = marksPercentage;
    }

    public String getInstituteName() {
        return instituteName;
    }

    public void setInstituteName(String instituteName) {
        this.instituteName = instituteName;
    }

    public String getCourseName() {
        return courseName;
    }

    public void setCourseName(String courseName) {
        this.courseName = courseName;
    }

    public String getBranchName() {
        return branchName;
    }

    public void setBranchName(String branchName) {
        this.branchName = branchName;
    }

    public String getYearOfStudy() {
        return yearOfStudy;
    }

    public void setYearOfStudy(String yearOfStudy) {
        this.yearOfStudy = yearOfStudy;
    }

    public String getGender() {
        return gender;
    }

    public void setGender(String gender) {
        this.gender = gender;
    }

    public String getAdmissionRoute() {
        return admissionRoute;
    }

    public void setAdmissionRoute(String admissionRoute) {
        this.admissionRoute = admissionRoute;
    }

    public String getInstituteType() {
        return instituteType;
    }

    public void setInstituteType(String instituteType) {
        this.instituteType = instituteType;
    }

    public String getFreshOrRenewal() {
        return freshOrRenewal;
    }

    public void setFreshOrRenewal(String freshOrRenewal) {
        this.freshOrRenewal = freshOrRenewal;
    }

    public String getCurrentClass() {
        return currentClass;
    }

    public void setCurrentClass(String currentClass) {
        this.currentClass = currentClass;
    }

    public Integer getUserId() {
        return userId;
    }

    public void setUserId(Integer userId) {
        this.userId = userId;
    }

    public Map<String, String> getAnswers() {
        return answers;
    }

    public void setAnswers(Map<String, String> answers) {
        this.answers = answers == null ? new HashMap<>() : answers;
    }
}
