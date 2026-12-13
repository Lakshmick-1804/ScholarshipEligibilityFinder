package com.scholarship.finder.model;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.JoinTable;
import jakarta.persistence.ManyToMany;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Represents one row of the `scholarships` table.
 *
 * This is the MOST IMPORTANT class in the project: one object = one
 * scholarship, including its official links and current status.
 *
 * LINK RULES (as agreed in the plan)
 *   applicationUrl  -> where the student submits the form
 *   infoUrl         -> the provider's information page (may differ)
 *   Both can be null. If null, the frontend shows
 *   "Application link currently unavailable" - we never invent a URL.
 *
 *   applicationStatus decides what the button says:
 *       OPEN     -> "Apply Now"
 *       UPCOMING -> "Opens on <date>"
 *       CLOSED   -> "Applications closed"
 *       UNKNOWN  -> "Check info page"
 */
@Entity
@Table(name = "scholarships")
public class Scholarship {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(name = "name", nullable = false, length = 200)
    private String name;

    @Column(name = "provider_name", nullable = false, length = 150)
    private String providerName;

    @Column(name = "logo_url", length = 500)
    private String logoUrl;

    /** CENTRAL / STATE / PRIVATE / NGO */
    @Column(name = "provider_type", nullable = false, length = 20)
    private String providerType;

    /** Foreign key to the providers master table. */
    @Column(name = "provider_id")
    private Integer providerId;

    /** GOVERNMENT / PRIVATE, as classified in the workbook. */
    @Column(name = "government_category", length = 20)
    private String governmentCategory;

    @Column(name = "scholarship_type", length = 150)
    private String scholarshipType;

    /** Raw workbook wording, e.g. "KCET first-year", "BOTH", "Not applicable". */
    @Column(name = "admission_type_text", length = 100)
    private String admissionTypeText;

    @Column(name = "eligible_category_text", length = 500)
    private String eligibleCategoryText;

    @Column(name = "gender_criteria", length = 100)
    private String genderCriteria;

    /** Numeric income ceiling used by the matcher (rupees). */
    @Column(name = "income_limit_value")
    private Integer incomeLimitValue;

    /** Numeric minimum marks used by the matcher (percent). */
    @Column(name = "marks_min")
    private Integer marksMin;

    /** Amount exactly as written in the workbook / official source. */
    @Column(name = "amount_text", length = 500)
    private String amountText;

    /** e.g. "Classes IX-XII", "First-year B.E./B.Tech". */
    @Column(name = "eligible_class_text", length = 250)
    private String eligibleClassText;

    @Column(name = "fresh_entry_class", length = 150)
    private String freshEntryClass;

    /** PRIMARY / SECONDARY / DIPLOMA / UNDERGRADUATE ... */
    @Column(name = "eligible_stage", length = 40)
    private String eligibleStage;

    /** VERIFIED / TO_BE_REVERIFIED / NOT_CONFIRMED / ARCHIVED */
    @Column(name = "verification_status", nullable = false, length = 30)
    private String verificationStatus;

    @Column(name = "verification_note", length = 1000)
    private String verificationNote;

    /** FK to official_sources.source_code (e.g. S01). */
    @Column(name = "source_code", length = 10)
    private String sourceCode;

    @Column(name = "source_notes", length = 1000)
    private String sourceNotes;

    @Column(name = "renewal_available", length = 200)
    private String renewalAvailable;

    /** Official notification / guideline URL (can differ from the apply page). */
    @Column(name = "notification_url", length = 500)
    private String notificationUrl;

    /** CURATED / LEGACY_IMPORT / SCHOOL_IMPORT */
    @Column(name = "record_origin", nullable = false, length = 20)
    private String recordOrigin;

    @Column(name = "description", nullable = false, length = 1000)
    private String description;

    /** Full eligibility text from official source. */
    @Column(name = "eligibility_text", columnDefinition = "TEXT")
    private String eligibilityText;

    /** Course/level eligibility details from official source. */
    @Column(name = "course_eligibility", columnDefinition = "TEXT")
    private String courseEligibility;

    /** Human-friendly benefit summary, e.g. "Tuition + maintenance". */
    @Column(name = "benefit_text", length = 500)
    private String benefitText;

    /** Integer rupees. null = amount not officially stated. */
    @Column(name = "amount_min")
    private Integer amountMin;

    @Column(name = "amount_max")
    private Integer amountMax;

    /** Human readable income limit, e.g. "₹8,00,000 per annum". */
    @Column(name = "income_limit_text", length = 200)
    private String incomeLimitText;

    /** Human readable marks limit, e.g. "60% marks". */
    @Column(name = "marks_limit_text", length = 100)
    private String marksLimitText;

    // ---------------- Official links (requirement 7) ----------------

    /** Official application page. null = unverified / unavailable. */
    @Column(name = "application_url", length = 500)
    private String applicationUrl;

    /** Official information page of the provider. */
    @Column(name = "info_url", length = 500)
    private String infoUrl;

    /** OPEN / CLOSED / UPCOMING / UNKNOWN */
    @Column(name = "application_status", nullable = false, length = 20)
    private String applicationStatus;

    @Column(name = "application_open_date")
    private LocalDate applicationOpenDate;

    @Column(name = "application_deadline")
    private LocalDate applicationDeadline;

    /** e.g. "2025-26" */
    @Column(name = "academic_year", length = 250)
    private String academicYear;

    /** The date WE last checked the official source. Shown on the card. */
    @Column(name = "last_verified_date")
    private LocalDate lastVerifiedDate;

    /** Comma separated list shown in the "documents" section. */
    @Column(name = "required_documents", length = 1000)
    private String requiredDocuments;

    /** Shown in the "still needs verification" box, e.g.
     *  "Income certificate must be uploaded and institute-verified". */
    @Column(name = "requires_verification_note", length = 500)
    private String requiresVerificationNote;

    /** ACTIVE / CLOSED / UNDER_REVIEW.
     *  UNDER_REVIEW rows never appear in search results. */
    @Column(name = "status", nullable = false, length = 20)
    private String status;

    // Database fills these two automatically; Java only reads them.
    @Column(name = "created_at", insertable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", insertable = false, updatable = false)
    private LocalDateTime updatedAt;

    // ---------------- Relationships ----------------

    /**
     * Which education levels this scholarship covers.
     *
     * The database keeps this in the `scholarship_levels` link table.
     * @ManyToMany + @JoinTable tells JPA to read/write that table for us,
     * so we do NOT need a separate Java class for it.
     */
    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(
            name = "scholarship_levels",
            joinColumns = @JoinColumn(name = "scholarship_id"),
            inverseJoinColumns = @JoinColumn(name = "education_level_id")
    )
    private List<EducationLevel> levels = new ArrayList<>();

    /**
     * The eligibility rules of this scholarship (income, category, ...).
     * cascade = ALL  -> saving a scholarship saves its rules too.
     * orphanRemoval  -> removing a rule from the list deletes that row.
     */
    @OneToMany(mappedBy = "scholarship", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<ScholarshipRule> rules = new ArrayList<>();

    public Scholarship() {
    }

    // ------------------------------------------------------------------
    // Getters and setters
    // ------------------------------------------------------------------

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getProviderName() {
        return providerName;
    }

    public void setProviderName(String providerName) {
        this.providerName = providerName;
    }

    public String getProviderType() {
        return providerType;
    }

    public void setProviderType(String providerType) {
        this.providerType = providerType;
    }

    public Integer getProviderId() {
        return providerId;
    }

    public void setProviderId(Integer providerId) {
        this.providerId = providerId;
    }

    public String getGovernmentCategory() {
        return governmentCategory;
    }

    public void setGovernmentCategory(String governmentCategory) {
        this.governmentCategory = governmentCategory;
    }

    public String getScholarshipType() {
        return scholarshipType;
    }

    public void setScholarshipType(String scholarshipType) {
        this.scholarshipType = scholarshipType;
    }

    public String getAdmissionTypeText() {
        return admissionTypeText;
    }

    public void setAdmissionTypeText(String admissionTypeText) {
        this.admissionTypeText = admissionTypeText;
    }

    public String getEligibleCategoryText() {
        return eligibleCategoryText;
    }

    public void setEligibleCategoryText(String eligibleCategoryText) {
        this.eligibleCategoryText = eligibleCategoryText;
    }

    public String getGenderCriteria() {
        return genderCriteria;
    }

    public void setGenderCriteria(String genderCriteria) {
        this.genderCriteria = genderCriteria;
    }

    public Integer getIncomeLimitValue() {
        return incomeLimitValue;
    }

    public void setIncomeLimitValue(Integer incomeLimitValue) {
        this.incomeLimitValue = incomeLimitValue;
    }

    public Integer getMarksMin() {
        return marksMin;
    }

    public void setMarksMin(Integer marksMin) {
        this.marksMin = marksMin;
    }

    public String getAmountText() {
        return amountText;
    }

    public void setAmountText(String amountText) {
        this.amountText = amountText;
    }

    public String getEligibleClassText() {
        return eligibleClassText;
    }

    public void setEligibleClassText(String eligibleClassText) {
        this.eligibleClassText = eligibleClassText;
    }

    public String getFreshEntryClass() {
        return freshEntryClass;
    }

    public void setFreshEntryClass(String freshEntryClass) {
        this.freshEntryClass = freshEntryClass;
    }

    public String getEligibleStage() {
        return eligibleStage;
    }

    public void setEligibleStage(String eligibleStage) {
        this.eligibleStage = eligibleStage;
    }

    public String getVerificationStatus() {
        return verificationStatus;
    }

    public void setVerificationStatus(String verificationStatus) {
        this.verificationStatus = verificationStatus;
    }

    public String getVerificationNote() {
        return verificationNote;
    }

    public void setVerificationNote(String verificationNote) {
        this.verificationNote = verificationNote;
    }

    public String getSourceCode() {
        return sourceCode;
    }

    public void setSourceCode(String sourceCode) {
        this.sourceCode = sourceCode;
    }

    public String getSourceNotes() {
        return sourceNotes;
    }

    public void setSourceNotes(String sourceNotes) {
        this.sourceNotes = sourceNotes;
    }

    public String getRenewalAvailable() {
        return renewalAvailable;
    }

    public void setRenewalAvailable(String renewalAvailable) {
        this.renewalAvailable = renewalAvailable;
    }

    public String getNotificationUrl() {
        return notificationUrl;
    }

    public void setNotificationUrl(String notificationUrl) {
        this.notificationUrl = notificationUrl;
    }

    public String getRecordOrigin() {
        return recordOrigin;
    }

    public void setRecordOrigin(String recordOrigin) {
        this.recordOrigin = recordOrigin;
    }

    public String getLogoUrl() {
        return logoUrl;
    }

    public void setLogoUrl(String logoUrl) {
        this.logoUrl = logoUrl;
    }

    public String getEligibilityText() {
        return eligibilityText;
    }

    public void setEligibilityText(String eligibilityText) {
        this.eligibilityText = eligibilityText;
    }

    public String getCourseEligibility() {
        return courseEligibility;
    }

    public void setCourseEligibility(String courseEligibility) {
        this.courseEligibility = courseEligibility;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public String getIncomeLimitText() {
        return incomeLimitText;
    }

    public void setIncomeLimitText(String incomeLimitText) {
        this.incomeLimitText = incomeLimitText;
    }

    public String getMarksLimitText() {
        return marksLimitText;
    }

    public void setMarksLimitText(String marksLimitText) {
        this.marksLimitText = marksLimitText;
    }

    public String getBenefitText() {
        return benefitText;
    }

    public void setBenefitText(String benefitText) {
        this.benefitText = benefitText;
    }

    public Integer getAmountMin() {
        return amountMin;
    }

    public void setAmountMin(Integer amountMin) {
        this.amountMin = amountMin;
    }

    public Integer getAmountMax() {
        return amountMax;
    }

    public void setAmountMax(Integer amountMax) {
        this.amountMax = amountMax;
    }

    public String getApplicationUrl() {
        return applicationUrl;
    }

    public void setApplicationUrl(String applicationUrl) {
        this.applicationUrl = applicationUrl;
    }

    public String getInfoUrl() {
        return infoUrl;
    }

    public void setInfoUrl(String infoUrl) {
        this.infoUrl = infoUrl;
    }

    public String getApplicationStatus() {
        return applicationStatus;
    }

    public void setApplicationStatus(String applicationStatus) {
        this.applicationStatus = applicationStatus;
    }

    public LocalDate getApplicationOpenDate() {
        return applicationOpenDate;
    }

    public void setApplicationOpenDate(LocalDate applicationOpenDate) {
        this.applicationOpenDate = applicationOpenDate;
    }

    public LocalDate getApplicationDeadline() {
        return applicationDeadline;
    }

    public void setApplicationDeadline(LocalDate applicationDeadline) {
        this.applicationDeadline = applicationDeadline;
    }

    public String getAcademicYear() {
        return academicYear;
    }

    public void setAcademicYear(String academicYear) {
        this.academicYear = academicYear;
    }

    public LocalDate getLastVerifiedDate() {
        return lastVerifiedDate;
    }

    public void setLastVerifiedDate(LocalDate lastVerifiedDate) {
        this.lastVerifiedDate = lastVerifiedDate;
    }

    public String getRequiredDocuments() {
        return requiredDocuments;
    }

    public void setRequiredDocuments(String requiredDocuments) {
        this.requiredDocuments = requiredDocuments;
    }

    public String getRequiresVerificationNote() {
        return requiresVerificationNote;
    }

    public void setRequiresVerificationNote(String requiresVerificationNote) {
        this.requiresVerificationNote = requiresVerificationNote;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }

    public LocalDateTime getUpdatedAt() {
        return updatedAt;
    }

    public List<EducationLevel> getLevels() {
        return levels;
    }

    public void setLevels(List<EducationLevel> levels) {
        this.levels = levels;
    }

    public List<ScholarshipRule> getRules() {
        return rules;
    }

    public void setRules(List<ScholarshipRule> rules) {
        this.rules = rules;
    }
}
