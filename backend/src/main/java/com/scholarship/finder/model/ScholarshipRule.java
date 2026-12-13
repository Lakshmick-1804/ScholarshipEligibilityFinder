package com.scholarship.finder.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/**
 * Represents one row of the `scholarship_rules` table.
 *
 * WHY THIS FILE EXISTS
 *   Instead of adding a new column to `scholarships` every time a
 *   scholarship has a new condition, each condition is stored as a ROW.
 *
 *   Example rows for one scholarship:
 *     CATEGORY | IN  | value_text = "SC"
 *     INCOME   | LTE | value_num  = 250000
 *     STATE    | IN  | value_text = "All India"
 *     MARKS    | GTE | value_num  = 50      (mandatory = false)
 *     QUESTION | EQUALS | question_text = "Are you currently enrolled?"
 *
 *   Adding a brand-new criterion later = one INSERT, no redesign.
 *
 * FIELD MEANINGS
 *   ruleType      CATEGORY | INCOME | STATE | MARKS | QUESTION
 *   operator      IN (is in list) | LTE (<=) | GTE (>=) | EQUALS
 *   valueText     text value used by CATEGORY / STATE / QUESTION
 *   valueNum      number used by INCOME (rupees) / MARKS (percent)
 *   questionText  only filled when ruleType = QUESTION
 *   mandatory     true  -> a clear fail EXCLUDES the scholarship
 *                 false -> soft criterion, only adds extra info
 *   helpText      extra explanation shown on the result card
 */
@Entity
@Table(name = "scholarship_rules")
public class ScholarshipRule {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    /**
     * Many rules belong to one scholarship.
     * LAZY = load the parent only when actually needed (saves memory).
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "scholarship_id", nullable = false)
    private Scholarship scholarship;

    @Column(name = "rule_type", nullable = false, length = 20)
    private String ruleType;

    @Column(name = "operator", nullable = false, length = 10)
    private String operator;

    @Column(name = "value_text", length = 200)
    private String valueText;

    @Column(name = "value_num")
    private Integer valueNum;

    @Column(name = "question_text", length = 300)
    private String questionText;

    @Column(name = "mandatory", nullable = false)
    private Boolean mandatory;

    @Column(name = "help_text", length = 300)
    private String helpText;

    public ScholarshipRule() {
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

    public Scholarship getScholarship() {
        return scholarship;
    }

    public void setScholarship(Scholarship scholarship) {
        this.scholarship = scholarship;
    }

    public String getRuleType() {
        return ruleType;
    }

    public void setRuleType(String ruleType) {
        this.ruleType = ruleType;
    }

    public String getOperator() {
        return operator;
    }

    public void setOperator(String operator) {
        this.operator = operator;
    }

    public String getValueText() {
        return valueText;
    }

    public void setValueText(String valueText) {
        this.valueText = valueText;
    }

    public Integer getValueNum() {
        return valueNum;
    }

    public void setValueNum(Integer valueNum) {
        this.valueNum = valueNum;
    }

    public String getQuestionText() {
        return questionText;
    }

    public void setQuestionText(String questionText) {
        this.questionText = questionText;
    }

    public Boolean getMandatory() {
        return mandatory;
    }

    public void setMandatory(Boolean mandatory) {
        this.mandatory = mandatory;
    }

    public String getHelpText() {
        return helpText;
    }

    public void setHelpText(String helpText) {
        this.helpText = helpText;
    }
}
