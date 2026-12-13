package com.scholarship.finder.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/**
 * Represents one row of the `states` table.
 *
 * WHY THIS FILE EXISTS
 *   Screen 2 asks "Which state or union territory do you live in?".
 *   We keep every state name in ONE table so the spelling is always
 *   identical (e.g. "Odisha" is never "Orissa"). Identical spelling
 *   is what makes state-based matching reliable.
 *
 *   The special row "All India" is used by nationwide scholarships.
 */
@Entity
@Table(name = "states")
public class State {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    /** e.g. "Karnataka", "Delhi", "All India". UNIQUE in the database. */
    @Column(name = "name", nullable = false, unique = true, length = 60)
    private String name;

    /** STATE / UT / ALL_INDIA (stored as text in Java). */
    @Column(name = "type", nullable = false, length = 10)
    private String type;

    public State() {
    }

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

    public String getType() {
        return type;
    }

    public void setType(String type) {
        this.type = type;
    }
}
