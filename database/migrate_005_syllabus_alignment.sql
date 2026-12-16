-- =====================================================================
-- Scholarship Eligibility Finder
-- Migration 005 - DBMS syllabus alignment (Modules 1-4)
-- File: database/migrate_005_syllabus_alignment.sql
-- ---------------------------------------------------------------------
-- What this script adds, without renaming or removing existing objects:
--   1. CHECK constraints for single-row business rules. MySQL 8.0 does
--      not support the SQL standard CREATE ASSERTION statement, so CHECK
--      constraints plus triggers are the closest SQL mechanisms.
--   2. A normalized child table for the comma-separated values stored in
--      scholarship_rules.value_text. This removes the strict 1NF caveat
--      while keeping value_text as a readable display cache.
--   3. An audit table and triggers that record scholarship status changes.
--   4. Triggers that keep the normalized values and parent timestamp in
--      sync, auto-fill last_verified_date, and reject links to inactive
--      education levels (an assertion-style cross-table check).
--   5. v_assertion_violations, a queryable assertion report. It returns
--      NO rows when every global invariant holds.
--
-- The script is idempotent: CHECK constraints are added only when missing,
-- triggers are dropped and recreated, and views use CREATE OR REPLACE.
--
-- Run once with:
--   mysql --defaults-extra-file=... scholarship_db < database/migrate_005_syllabus_alignment.sql
-- =====================================================================

USE scholarship_db;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. HELPER: add a CHECK constraint only when it does not already exist
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS add_check_if_missing;

DELIMITER $$
CREATE PROCEDURE add_check_if_missing(
    IN p_table      VARCHAR(64),
    IN p_constraint VARCHAR(64),
    IN p_expression VARCHAR(2000))
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.TABLE_CONSTRAINTS
        WHERE CONSTRAINT_SCHEMA = DATABASE()
          AND TABLE_NAME = p_table
          AND CONSTRAINT_NAME = p_constraint
          AND CONSTRAINT_TYPE = 'CHECK')
    THEN
        SET @ddl = CONCAT('ALTER TABLE `', p_table,
                          '` ADD CONSTRAINT `', p_constraint,
                          '` CHECK (', p_expression, ')');
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 2. CHECK CONSTRAINTS (the closest SQL alternative to assertions)
-- ---------------------------------------------------------------------

-- Scholarship amounts and dates must be internally consistent.
CALL add_check_if_missing('scholarships', 'chk_scholarships_amount_order',
    'amount_min IS NULL OR amount_max IS NULL OR amount_min <= amount_max');

CALL add_check_if_missing('scholarships', 'chk_scholarships_income_nonnegative',
    'income_limit_value IS NULL OR income_limit_value >= 0');

CALL add_check_if_missing('scholarships', 'chk_scholarships_marks_range',
    'marks_min IS NULL OR (marks_min >= 0 AND marks_min <= 100)');

CALL add_check_if_missing('scholarships', 'chk_scholarships_date_order',
    'application_open_date IS NULL OR application_deadline IS NULL OR application_open_date <= application_deadline');

CALL add_check_if_missing('scholarships', 'chk_scholarships_verified_date',
    'verification_status <> ''VERIFIED'' OR last_verified_date IS NOT NULL');

CALL add_check_if_missing('scholarships', 'chk_scholarships_name_not_blank',
    'TRIM(name) <> '''' ');

CALL add_check_if_missing('scholarships', 'chk_scholarships_provider_name_not_blank',
    'TRIM(provider_name) <> '''' ');

-- Rule values must match the rule type.
CALL add_check_if_missing('scholarship_rules', 'chk_rules_income_positive',
    'rule_type <> ''INCOME'' OR (value_num IS NOT NULL AND value_num > 0)');

CALL add_check_if_missing('scholarship_rules', 'chk_rules_marks_range',
    'rule_type <> ''MARKS'' OR (value_num IS NOT NULL AND value_num >= 0 AND value_num <= 100)');

CALL add_check_if_missing('scholarship_rules', 'chk_rules_text_required',
    'rule_type NOT IN (''CATEGORY'',''STATE'',''GENDER'',''ADMISSION_ROUTE'',''INSTITUTE_TYPE'',''FRESH_ENTRY'',''COURSE'') OR (value_text IS NOT NULL AND TRIM(value_text) <> '''')');

CALL add_check_if_missing('scholarship_rules', 'chk_rules_question_required',
    'rule_type <> ''QUESTION'' OR (question_text IS NOT NULL AND TRIM(question_text) <> '''')');

-- Search history values must be sensible.
CALL add_check_if_missing('student_searches', 'chk_searches_income_order',
    'income_min IS NULL OR income_max IS NULL OR income_min <= income_max');

CALL add_check_if_missing('student_searches', 'chk_searches_marks_range',
    'marks_percentage IS NULL OR (marks_percentage >= 0 AND marks_percentage <= 100)');

CALL add_check_if_missing('student_searches', 'chk_searches_result_nonnegative',
    'result_count >= 0');

-- Security rows must expire after they are created.
CALL add_check_if_missing('user_sessions', 'chk_sessions_expiry',
    'expires_at > created_at');

CALL add_check_if_missing('password_reset_tokens', 'chk_reset_expiry',
    'expires_at > created_at');

CALL add_check_if_missing('users', 'chk_users_google_id',
    'provider = ''LOCAL'' OR google_id IS NOT NULL');

CALL add_check_if_missing('users', 'chk_users_email_not_blank',
    'TRIM(email) <> '''' ');

-- Lookup tables must not contain blank labels.
CALL add_check_if_missing('providers', 'chk_providers_name_not_blank',
    'TRIM(name) <> '''' ');

CALL add_check_if_missing('categories', 'chk_categories_name_not_blank',
    'TRIM(name) <> '''' ');

CALL add_check_if_missing('education_levels', 'chk_education_levels_display_name_not_blank',
    'TRIM(display_name) <> '''' ');

CALL add_check_if_missing('education_levels', 'chk_education_levels_sort_nonnegative',
    'sort_order >= 0');

CALL add_check_if_missing('states', 'chk_states_name_not_blank',
    'TRIM(name) <> '''' ');

CALL add_check_if_missing('admission_routes', 'chk_admission_routes_code_not_blank',
    'TRIM(code) <> '''' ');

CALL add_check_if_missing('official_sources', 'chk_official_sources_title_not_blank',
    'TRIM(title) <> '''' ');

DROP PROCEDURE IF EXISTS add_check_if_missing;

-- ---------------------------------------------------------------------
-- 3. NORMALIZED RULE VALUES (1NF)
-- ---------------------------------------------------------------------
-- scholarship_rules.value_text still holds a readable value/list for the
-- existing matcher and the UI. This child table stores one allowed value
-- per row so the data can be queried relationally without parsing commas.
CREATE TABLE IF NOT EXISTS scholarship_rule_values (
    rule_id    INT          NOT NULL,
    value_text VARCHAR(100) NOT NULL,
    PRIMARY KEY (rule_id, value_text),
    CONSTRAINT fk_srv_rule FOREIGN KEY (rule_id)
        REFERENCES scholarship_rules (id) ON DELETE CASCADE,
    CONSTRAINT chk_srv_value_not_blank CHECK (TRIM(value_text) <> '')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Populate the new table from the existing comma-separated values.
INSERT IGNORE INTO scholarship_rule_values (rule_id, value_text)
WITH RECURSIVE split AS (
    SELECT id AS rule_id,
           value_text AS raw_value,
           1 AS token_no
    FROM scholarship_rules
    WHERE value_text IS NOT NULL
      AND TRIM(value_text) <> ''
    UNION ALL
    SELECT rule_id,
           raw_value,
           token_no + 1
    FROM split
    WHERE token_no < 1 + LENGTH(raw_value) - LENGTH(REPLACE(raw_value, ',', ''))
)
SELECT rule_id,
       TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(raw_value, ',', token_no), ',', -1)) AS value_text
FROM split
WHERE TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(raw_value, ',', token_no), ',', -1)) <> '';

-- ---------------------------------------------------------------------
-- 4. AUDIT LOG FOR SCHOLARSHIP STATUS CHANGES
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS scholarship_audit_log (
    id                      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    scholarship_id          INT             NULL,
    action                  ENUM('INSERT','UPDATE','DELETE') NOT NULL,
    old_status              VARCHAR(20)     NULL,
    new_status              VARCHAR(20)     NULL,
    old_verification_status VARCHAR(30)     NULL,
    new_verification_status VARCHAR(30)     NULL,
    old_application_status  VARCHAR(20)     NULL,
    new_application_status  VARCHAR(20)     NULL,
    changed_by              VARCHAR(100)    NOT NULL,
    changed_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note                    VARCHAR(500)    NULL,
    PRIMARY KEY (id),
    KEY idx_audit_scholarship (scholarship_id),
    KEY idx_audit_changed_at (changed_at),
    CONSTRAINT fk_audit_scholarship FOREIGN KEY (scholarship_id)
        REFERENCES scholarships (id) ON DELETE SET NULL,
    CONSTRAINT chk_audit_changed_by_not_blank CHECK (TRIM(changed_by) <> '')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 5. TRIGGERS
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_scholarships_before_insert;
DROP TRIGGER IF EXISTS trg_scholarships_before_update;
DROP TRIGGER IF EXISTS trg_scholarships_after_insert;
DROP TRIGGER IF EXISTS trg_scholarships_after_update;
DROP TRIGGER IF EXISTS trg_scholarships_before_delete;
DROP TRIGGER IF EXISTS trg_scholarship_rules_after_insert;
DROP TRIGGER IF EXISTS trg_scholarship_rules_after_update;
DROP TRIGGER IF EXISTS trg_scholarship_rules_after_delete;
DROP TRIGGER IF EXISTS trg_scholarship_levels_before_insert;
DROP TRIGGER IF EXISTS trg_scholarship_levels_before_update;
DROP TRIGGER IF EXISTS trg_users_before_insert;
DROP TRIGGER IF EXISTS trg_users_before_update;

DELIMITER $$

-- 5a. A VERIFIED scholarship must always carry the date it was checked.
CREATE TRIGGER trg_scholarships_before_insert
BEFORE INSERT ON scholarships
FOR EACH ROW
BEGIN
    IF NEW.verification_status = 'VERIFIED' AND NEW.last_verified_date IS NULL THEN
        SET NEW.last_verified_date = CURDATE();
    END IF;
END$$

CREATE TRIGGER trg_scholarships_before_update
BEFORE UPDATE ON scholarships
FOR EACH ROW
BEGIN
    IF NEW.verification_status = 'VERIFIED' AND NEW.last_verified_date IS NULL THEN
        SET NEW.last_verified_date = CURDATE();
    END IF;
END$$

-- 5b. Audit every inserted scholarship.
CREATE TRIGGER trg_scholarships_after_insert
AFTER INSERT ON scholarships
FOR EACH ROW
BEGIN
    INSERT INTO scholarship_audit_log
        (scholarship_id, action, new_status, new_verification_status,
         new_application_status, changed_by, note)
    VALUES
        (NEW.id, 'INSERT', NEW.status, NEW.verification_status,
         NEW.application_status, CURRENT_USER(), 'Scholarship row created');
END$$

-- 5c. Audit status / verification / application-status changes only.
CREATE TRIGGER trg_scholarships_after_update
AFTER UPDATE ON scholarships
FOR EACH ROW
BEGIN
    IF NOT (NEW.status <=> OLD.status)
       OR NOT (NEW.verification_status <=> OLD.verification_status)
       OR NOT (NEW.application_status <=> OLD.application_status)
    THEN
        INSERT INTO scholarship_audit_log
            (scholarship_id, action, old_status, new_status,
             old_verification_status, new_verification_status,
             old_application_status, new_application_status,
             changed_by, note)
        VALUES
            (NEW.id, 'UPDATE', OLD.status, NEW.status,
             OLD.verification_status, NEW.verification_status,
             OLD.application_status, NEW.application_status,
             CURRENT_USER(), 'Status, verification or application status changed');
    END IF;
END$$

-- 5d. Preserve the audit row when a scholarship is deleted. The foreign
--     key is ON DELETE SET NULL, so the history survives the parent row.
CREATE TRIGGER trg_scholarships_before_delete
BEFORE DELETE ON scholarships
FOR EACH ROW
BEGIN
    INSERT INTO scholarship_audit_log
        (scholarship_id, action, old_status, old_verification_status,
         old_application_status, changed_by, note)
    VALUES
        (OLD.id, 'DELETE', OLD.status, OLD.verification_status,
         OLD.application_status, CURRENT_USER(), 'Scholarship row deleted');
END$$

-- 5e. Keep scholarship_rule_values in sync with the readable value_text
--     column, and mark the parent scholarship as changed. The loop splits
--     values such as 'SC,ST,OBC' into one row per value.
CREATE TRIGGER trg_scholarship_rules_after_insert
AFTER INSERT ON scholarship_rules
FOR EACH ROW
BEGIN
    DECLARE v_rest  VARCHAR(200);
    DECLARE v_token VARCHAR(100);

    IF NEW.value_text IS NOT NULL AND TRIM(NEW.value_text) <> '' THEN
        SET v_rest = NEW.value_text;
        WHILE v_rest <> '' DO
            SET v_token = TRIM(SUBSTRING_INDEX(v_rest, ',', 1));
            IF v_token <> '' THEN
                INSERT IGNORE INTO scholarship_rule_values (rule_id, value_text)
                VALUES (NEW.id, v_token);
            END IF;
            IF LOCATE(',', v_rest) > 0 THEN
                SET v_rest = SUBSTRING(v_rest, LOCATE(',', v_rest) + 1);
            ELSE
                SET v_rest = '';
            END IF;
        END WHILE;
    END IF;

    UPDATE scholarships
    SET updated_at = CURRENT_TIMESTAMP
    WHERE id = NEW.scholarship_id;
END$$

CREATE TRIGGER trg_scholarship_rules_after_update
AFTER UPDATE ON scholarship_rules
FOR EACH ROW
BEGIN
    DECLARE v_rest  VARCHAR(200);
    DECLARE v_token VARCHAR(100);

    IF NOT (NEW.value_text <=> OLD.value_text) THEN
        DELETE FROM scholarship_rule_values WHERE rule_id = OLD.id;

        IF NEW.value_text IS NOT NULL AND TRIM(NEW.value_text) <> '' THEN
            SET v_rest = NEW.value_text;
            WHILE v_rest <> '' DO
                SET v_token = TRIM(SUBSTRING_INDEX(v_rest, ',', 1));
                IF v_token <> '' THEN
                    INSERT IGNORE INTO scholarship_rule_values (rule_id, value_text)
                    VALUES (NEW.id, v_token);
                END IF;
                IF LOCATE(',', v_rest) > 0 THEN
                    SET v_rest = SUBSTRING(v_rest, LOCATE(',', v_rest) + 1);
                ELSE
                    SET v_rest = '';
                END IF;
            END WHILE;
        END IF;
    END IF;

    UPDATE scholarships
    SET updated_at = CURRENT_TIMESTAMP
    WHERE id = NEW.scholarship_id;
END$$

CREATE TRIGGER trg_scholarship_rules_after_delete
AFTER DELETE ON scholarship_rules
FOR EACH ROW
BEGIN
    -- During a parent DELETE the cascade removes the parent too; the
    -- EXISTS test avoids touching a row that is already gone.
    IF EXISTS (SELECT 1 FROM scholarships WHERE id = OLD.scholarship_id) THEN
        UPDATE scholarships
        SET updated_at = CURRENT_TIMESTAMP
        WHERE id = OLD.scholarship_id;
    END IF;
END$$

-- 5f. Assertion-style cross-table check: a scholarship may only be linked
--     to an education level that is active. MySQL has no CREATE ASSERTION,
--     so the trigger enforces this rule on new writes and the
--     v_assertion_violations view checks the whole table.
CREATE TRIGGER trg_scholarship_levels_before_insert
BEFORE INSERT ON scholarship_levels
FOR EACH ROW
BEGIN
    DECLARE v_active TINYINT;

    SELECT active INTO v_active
    FROM education_levels
    WHERE id = NEW.education_level_id;

    IF v_active IS NULL OR v_active = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot link a scholarship to an inactive or missing education level';
    END IF;
END$$

CREATE TRIGGER trg_scholarship_levels_before_update
BEFORE UPDATE ON scholarship_levels
FOR EACH ROW
BEGIN
    DECLARE v_active TINYINT;

    SELECT active INTO v_active
    FROM education_levels
    WHERE id = NEW.education_level_id;

    IF v_active IS NULL OR v_active = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot link a scholarship to an inactive or missing education level';
    END IF;
END$$

-- 5g. Normalize account identifiers on write. The application already
--     treats email as case-insensitive; this keeps the stored value tidy.
CREATE TRIGGER trg_users_before_insert
BEFORE INSERT ON users
FOR EACH ROW
BEGIN
    SET NEW.email = LOWER(TRIM(NEW.email));
    SET NEW.full_name = TRIM(NEW.full_name);
END$$

CREATE TRIGGER trg_users_before_update
BEFORE UPDATE ON users
FOR EACH ROW
BEGIN
    SET NEW.email = LOWER(TRIM(NEW.email));
    SET NEW.full_name = TRIM(NEW.full_name);
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- 6. ASSERTION REPORT VIEW
-- ---------------------------------------------------------------------
-- A SQL-standard assertion is a named, schema-wide condition. MySQL 8.0
-- does not implement CREATE ASSERTION. This view is the queryable
-- alternative: every branch returns a row only when that invariant is
-- violated, so an empty result means all checks pass.
CREATE OR REPLACE VIEW v_assertion_violations AS
SELECT 'scholarships.amount_min <= amount_max' AS assertion_name,
       'scholarships' AS table_name,
       COUNT(*) AS violation_count,
       MIN(id) AS sample_key
FROM scholarships
WHERE amount_min IS NOT NULL AND amount_max IS NOT NULL AND amount_min > amount_max
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarships.income_limit_value >= 0', 'scholarships', COUNT(*), MIN(id)
FROM scholarships
WHERE income_limit_value < 0
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarships.marks_min BETWEEN 0 AND 100', 'scholarships', COUNT(*), MIN(id)
FROM scholarships
WHERE marks_min IS NOT NULL AND (marks_min < 0 OR marks_min > 100)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarships.application_open_date <= application_deadline', 'scholarships', COUNT(*), MIN(id)
FROM scholarships
WHERE application_open_date IS NOT NULL
  AND application_deadline IS NOT NULL
  AND application_open_date > application_deadline
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarships.VERIFIED has last_verified_date', 'scholarships', COUNT(*), MIN(id)
FROM scholarships
WHERE verification_status = 'VERIFIED' AND last_verified_date IS NULL
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarships.name is not blank', 'scholarships', COUNT(*), MIN(id)
FROM scholarships
WHERE TRIM(name) = ''
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarships.provider_name is not blank', 'scholarships', COUNT(*), MIN(id)
FROM scholarships
WHERE TRIM(provider_name) = ''
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarship_rules.INCOME value_num > 0', 'scholarship_rules', COUNT(*), MIN(id)
FROM scholarship_rules
WHERE rule_type = 'INCOME' AND (value_num IS NULL OR value_num <= 0)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarship_rules.MARKS value_num BETWEEN 0 AND 100', 'scholarship_rules', COUNT(*), MIN(id)
FROM scholarship_rules
WHERE rule_type = 'MARKS' AND (value_num IS NULL OR value_num < 0 OR value_num > 100)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarship_rules.list rule has value_text', 'scholarship_rules', COUNT(*), MIN(id)
FROM scholarship_rules
WHERE rule_type IN ('CATEGORY','STATE','GENDER','ADMISSION_ROUTE','INSTITUTE_TYPE','FRESH_ENTRY','COURSE')
  AND (value_text IS NULL OR TRIM(value_text) = '')
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarship_rules.QUESTION has question_text', 'scholarship_rules', COUNT(*), MIN(id)
FROM scholarship_rules
WHERE rule_type = 'QUESTION' AND (question_text IS NULL OR TRIM(question_text) = '')
HAVING COUNT(*) > 0
UNION ALL
SELECT 'student_searches.income_min <= income_max', 'student_searches', COUNT(*), MIN(search_id)
FROM student_searches
WHERE income_min IS NOT NULL AND income_max IS NOT NULL AND income_min > income_max
HAVING COUNT(*) > 0
UNION ALL
SELECT 'student_searches.marks_percentage BETWEEN 0 AND 100', 'student_searches', COUNT(*), MIN(search_id)
FROM student_searches
WHERE marks_percentage IS NOT NULL AND (marks_percentage < 0 OR marks_percentage > 100)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'student_searches.result_count >= 0', 'student_searches', COUNT(*), MIN(search_id)
FROM student_searches
WHERE result_count < 0
HAVING COUNT(*) > 0
UNION ALL
SELECT 'user_sessions.expires_at > created_at', 'user_sessions', COUNT(*), MIN(id)
FROM user_sessions
WHERE expires_at <= created_at
HAVING COUNT(*) > 0
UNION ALL
SELECT 'password_reset_tokens.expires_at > created_at', 'password_reset_tokens', COUNT(*), MIN(id)
FROM password_reset_tokens
WHERE expires_at <= created_at
HAVING COUNT(*) > 0
UNION ALL
SELECT 'users.GOOGLE/BOTH has google_id', 'users', COUNT(*), MIN(id)
FROM users
WHERE provider IN ('GOOGLE','BOTH') AND google_id IS NULL
HAVING COUNT(*) > 0
UNION ALL
SELECT 'ACTIVE scholarship has at least one education level', 'scholarships', COUNT(*), MIN(s.id)
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND NOT EXISTS (SELECT 1 FROM scholarship_levels sl WHERE sl.scholarship_id = s.id)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'ACTIVE scholarship has at least one category', 'scholarships', COUNT(*), MIN(s.id)
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND NOT EXISTS (SELECT 1 FROM scholarship_categories sc WHERE sc.scholarship_id = s.id)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'ACTIVE scholarship has at least one rule', 'scholarships', COUNT(*), MIN(s.id)
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND NOT EXISTS (SELECT 1 FROM scholarship_rules r WHERE r.scholarship_id = s.id)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'list rule has normalized scholarship_rule_values', 'scholarship_rules', COUNT(*), MIN(r.id)
FROM scholarship_rules r
WHERE r.rule_type IN ('CATEGORY','STATE','GENDER','ADMISSION_ROUTE','INSTITUTE_TYPE','FRESH_ENTRY','COURSE')
  AND r.value_text IS NOT NULL
  AND TRIM(r.value_text) <> ''
  AND NOT EXISTS (SELECT 1 FROM scholarship_rule_values v WHERE v.rule_id = r.id)
HAVING COUNT(*) > 0
UNION ALL
SELECT 'scholarship_rule_values.value_text is not blank', 'scholarship_rule_values', COUNT(*), MIN(rule_id)
FROM scholarship_rule_values
WHERE TRIM(value_text) = ''
HAVING COUNT(*) > 0;

-- ---------------------------------------------------------------------
-- End of migration 005
-- ---------------------------------------------------------------------
