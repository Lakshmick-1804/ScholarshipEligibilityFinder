-- =====================================================================
-- Migration 005: Syllabus Alignment (Unit 2 CHECK Constraints,
--                Assertion-enforcing Triggers, and Automatic Triggers)
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- Note: MySQL 8.0 does not support SQL-92 `CREATE ASSERTION` directly.
--       Single-row invariants are enforced with `CHECK` constraints
--       (MySQL 8.0.16+), and cross-column / business-rule assertions
--       are enforced with BEFORE INSERT / BEFORE UPDATE triggers using
--       `SIGNAL SQLSTATE '45000'`.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. CHECK constraints (row-level SQL assertions)
-- ---------------------------------------------------------------------
ALTER TABLE scholarships
    ADD CONSTRAINT chk_scholarships_amounts
        CHECK ((amount_min IS NULL OR amount_min >= 0)
           AND (amount_max IS NULL OR amount_max >= 0)
           AND (amount_min IS NULL OR amount_max IS NULL OR amount_min <= amount_max)),
    ADD CONSTRAINT chk_scholarships_income_marks
        CHECK ((income_limit_value IS NULL OR income_limit_value >= 0)
           AND (marks_min IS NULL OR (marks_min >= 0 AND marks_min <= 100))),
    ADD CONSTRAINT chk_scholarships_dates
        CHECK (application_open_date IS NULL
            OR application_deadline IS NULL
            OR application_deadline >= application_open_date);

ALTER TABLE student_searches
    ADD CONSTRAINT chk_searches_income_range
        CHECK ((income_min IS NULL OR income_min >= 0)
           AND (income_max IS NULL OR income_max >= 0)
           AND (income_min IS NULL OR income_max IS NULL OR income_min <= income_max)),
    ADD CONSTRAINT chk_searches_marks_range
        CHECK (marks_percentage IS NULL OR (marks_percentage >= 0 AND marks_percentage <= 100)),
    ADD CONSTRAINT chk_searches_result_count
        CHECK (result_count >= 0);

-- ---------------------------------------------------------------------
-- 2. Triggers (assertions via SIGNAL + automatic field maintenance)
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_scholarships_before_insert;
DROP TRIGGER IF EXISTS trg_scholarships_before_update;
DROP TRIGGER IF EXISTS trg_student_searches_before_insert;

DELIMITER $$

CREATE TRIGGER trg_scholarships_before_insert
BEFORE INSERT ON scholarships
FOR EACH ROW
BEGIN
    -- Assertion: an OPEN scholarship cannot be inserted with an already-expired deadline
    IF NEW.application_status = 'OPEN'
       AND NEW.application_deadline IS NOT NULL
       AND NEW.application_deadline < CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assertion failed: An OPEN scholarship cannot have a past application_deadline.';
    END IF;

    -- Assertion: a VERIFIED scholarship must provide at least one official URL
    IF NEW.verification_status = 'VERIFIED'
       AND (NEW.application_url IS NULL OR TRIM(NEW.application_url) = '')
       AND (NEW.info_url IS NULL OR TRIM(NEW.info_url) = '') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assertion failed: A VERIFIED scholarship must have an application_url or info_url.';
    END IF;

    -- Automatic trigger action: stamp last_verified_date when inserted as VERIFIED
    IF NEW.verification_status = 'VERIFIED' AND NEW.last_verified_date IS NULL THEN
        SET NEW.last_verified_date = CURDATE();
    END IF;
END$$

CREATE TRIGGER trg_scholarships_before_update
BEFORE UPDATE ON scholarships
FOR EACH ROW
BEGIN
    -- Assertion: an OPEN scholarship cannot keep a past deadline
    IF NEW.application_status = 'OPEN'
       AND NEW.application_deadline IS NOT NULL
       AND NEW.application_deadline < CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assertion failed: Cannot set application_status to OPEN when application_deadline is in the past.';
    END IF;

    -- Assertion: imported rows cannot be promoted to VERIFIED without a human verification_note
    IF NEW.verification_status = 'VERIFIED'
       AND NEW.record_origin <> 'CURATED'
       AND (NEW.verification_note IS NULL
            OR TRIM(NEW.verification_note) = ''
            OR TRIM(NEW.verification_note) = 'To be re-verified') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assertion failed: Imported scholarships require a meaningful verification_note before marking VERIFIED.';
    END IF;

    -- Automatic trigger action: stamp last_verified_date when promoted to VERIFIED
    IF NEW.verification_status = 'VERIFIED' AND NEW.last_verified_date IS NULL THEN
        SET NEW.last_verified_date = CURDATE();
    END IF;
END$$

CREATE TRIGGER trg_student_searches_before_insert
BEFORE INSERT ON student_searches
FOR EACH ROW
BEGIN
    -- Automatic trigger action: normalize blank category to General
    IF NEW.category IS NULL OR TRIM(NEW.category) = '' THEN
        SET NEW.category = 'General';
    END IF;

    -- Assertion: marks_percentage must stay in [0, 100]
    IF NEW.marks_percentage IS NOT NULL
       AND (NEW.marks_percentage < 0 OR NEW.marks_percentage > 100) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assertion failed: marks_percentage must be between 0 and 100.';
    END IF;
END$$

DELIMITER ;
