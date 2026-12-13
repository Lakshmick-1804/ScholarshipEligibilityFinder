package com.scholarship.finder.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/**
 * Represents one row of the `education_levels` table.
 *
 * WHY THIS FILE EXISTS
 *   Screen 1 shows cards like "Class 10" or "Undergraduate".
 *   Those cards are NOT hardcoded in HTML - they come from this table.
 *   Adding a new level later = one INSERT in MySQL, no code change.
 *
 * BEGINNER NOTE
 *   @Entity      -> "this Java class is a database table"
 *   @Table(name) -> which table it matches (must be spelled exactly)
 *   @Column      -> which database column each field matches
 *   @Id          -> the primary key (the unique roll number)
 */
@Entity
@Table(name = "education_levels")
public class EducationLevel {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    /** Short machine name, e.g. CLASS_10. UNIQUE in the database. */
    @Column(name = "code", nullable = false, unique = true, length = 30)
    private String code;

    /** What the student sees on the card, e.g. "Class 10". */
    @Column(name = "display_name", nullable = false, length = 60)
    private String displayName;

    /** SCHOOL / DIPLOMA / UNDERGRADUATE / POSTGRADUATE / OTHER.
     *  The database column is an ENUM; we store it as text in Java
     *  to keep things simple for now. */
    @Column(name = "category", nullable = false, length = 20)
    private String category;

    /** Controls the order the cards appear on screen. */
    @Column(name = "sort_order", nullable = false)
    private Integer sortOrder;

    /** FALSE hides a level from Screen 1 without deleting its data. */
    @Column(name = "active", nullable = false)
    private Boolean active;

    /** PRIMARY / UPPER_PRIMARY / SECONDARY / HIGHER_SECONDARY /
     *  DIPLOMA / ITI / UNDERGRADUATE / POSTGRADUATE / OTHER.
     *  Used by the form to show the right follow-up questions. */
    @Column(name = "stage", length = 30)
    private String stage;

    // ------------------------------------------------------------------
    // Constructors
    // ------------------------------------------------------------------

    /** JPA needs an empty constructor to build objects when reading rows. */
    public EducationLevel() {
    }

    // ------------------------------------------------------------------
    // Getters and setters
    // A "getter" reads a field, a "setter" changes it.
    // Spring uses these automatically when converting to/from JSON.
    // ------------------------------------------------------------------

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public String getCode() {
        return code;
    }

    public void setCode(String code) {
        this.code = code;
    }

    public String getDisplayName() {
        return displayName;
    }

    public void setDisplayName(String displayName) {
        this.displayName = displayName;
    }

    public String getCategory() {
        return category;
    }

    public void setCategory(String category) {
        this.category = category;
    }

    public Integer getSortOrder() {
        return sortOrder;
    }

    public void setSortOrder(Integer sortOrder) {
        this.sortOrder = sortOrder;
    }

    public Boolean getActive() {
        return active;
    }

    public void setActive(Boolean active) {
        this.active = active;
    }

    public String getStage() {
        return stage;
    }

    public void setStage(String stage) {
        this.stage = stage;
    }
}
