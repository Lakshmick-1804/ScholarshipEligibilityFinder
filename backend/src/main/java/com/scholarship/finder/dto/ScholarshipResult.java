package com.scholarship.finder.dto;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * One result card on Screen 3.
 *
 * This class decides what the frontend is ALLOWED to show, which keeps
 * the matching rules on the server (a student cannot edit them in the
 * browser).
 *
 * matchStatus values:
 *   "POTENTIALLY_ELIGIBLE" -> everything we could check passed
 *   "NEEDS_VERIFICATION"   -> no clear failure, but some information
 *                             is missing, so a human must confirm
 *
 * We NEVER say "eligible" or "selected". Final decisions belong to the
 * scholarship provider.
 */
public class ScholarshipResult {

    // ---------------- Scholarship identity ----------------
    private Integer id;
    private String name;
    private String providerName;
    private String providerType;
    private String logoUrl;
    private String description;

    // ---------------- Benefit ----------------
    private String benefitText;
    private String amountText;
    private String eligibilityText;
    private String courseEligibility;
    private String incomeLimitText;
    private String marksLimitText;

    // ---------------- Catalogue / verification ----------------
    private String governmentCategory;
    private String scholarshipType;
    private String admissionTypeText;
    private String eligibleCategoryText;
    private String genderCriteria;
    private String eligibleClassText;
    private String eligibleStage;
    private String freshEntryClass;
    private String renewalAvailable;
    private String verificationStatus;
    private String verificationNote;
    private String sourceCode;
    private String sourceNotes;
    private String recordOrigin;

    // ---------------- Matching outcome ----------------
    private String matchStatus;
    private List<String> reasons = new ArrayList<>();
    private List<String> pendingChecks = new ArrayList<>();

    // ---------------- Official links (requirement 7) ----------------
    private String applicationStatus;
    private String applicationUrl;
    private String infoUrl;
    private String notificationUrl;
    private String linkNotice;
    private LocalDate applicationOpenDate;
    private LocalDate applicationDeadline;
    private LocalDate lastVerifiedDate;
    private String academicYear;
    private String requiredDocuments;

    public ScholarshipResult() {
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

    public String getEligibleClassText() {
        return eligibleClassText;
    }

    public void setEligibleClassText(String eligibleClassText) {
        this.eligibleClassText = eligibleClassText;
    }

    public String getEligibleStage() {
        return eligibleStage;
    }

    public void setEligibleStage(String eligibleStage) {
        this.eligibleStage = eligibleStage;
    }

    public String getFreshEntryClass() {
        return freshEntryClass;
    }

    public void setFreshEntryClass(String freshEntryClass) {
        this.freshEntryClass = freshEntryClass;
    }

    public String getRenewalAvailable() {
        return renewalAvailable;
    }

    public void setRenewalAvailable(String renewalAvailable) {
        this.renewalAvailable = renewalAvailable;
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

    public String getRecordOrigin() {
        return recordOrigin;
    }

    public void setRecordOrigin(String recordOrigin) {
        this.recordOrigin = recordOrigin;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public String getBenefitText() {
        return benefitText;
    }

    public void setBenefitText(String benefitText) {
        this.benefitText = benefitText;
    }

    public String getAmountText() {
        return amountText;
    }

    public void setAmountText(String amountText) {
        this.amountText = amountText;
    }

    public String getMatchStatus() {
        return matchStatus;
    }

    public void setMatchStatus(String matchStatus) {
        this.matchStatus = matchStatus;
    }

    public List<String> getReasons() {
        return reasons;
    }

    public void setReasons(List<String> reasons) {
        this.reasons = reasons;
    }

    public List<String> getPendingChecks() {
        return pendingChecks;
    }

    public void setPendingChecks(List<String> pendingChecks) {
        this.pendingChecks = pendingChecks;
    }

    public String getApplicationStatus() {
        return applicationStatus;
    }

    public void setApplicationStatus(String applicationStatus) {
        this.applicationStatus = applicationStatus;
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

    public String getNotificationUrl() {
        return notificationUrl;
    }

    public void setNotificationUrl(String notificationUrl) {
        this.notificationUrl = notificationUrl;
    }

    public String getLinkNotice() {
        return linkNotice;
    }

    public void setLinkNotice(String linkNotice) {
        this.linkNotice = linkNotice;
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

    public LocalDate getLastVerifiedDate() {
        return lastVerifiedDate;
    }

    public void setLastVerifiedDate(LocalDate lastVerifiedDate) {
        this.lastVerifiedDate = lastVerifiedDate;
    }

    public String getAcademicYear() {
        return academicYear;
    }

    public void setAcademicYear(String academicYear) {
        this.academicYear = academicYear;
    }

    public String getRequiredDocuments() {
        return requiredDocuments;
    }

    public void setRequiredDocuments(String requiredDocuments) {
        this.requiredDocuments = requiredDocuments;
    }
}
