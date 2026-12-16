-- =====================================================================
-- Scholarship Eligibility Finder
-- Demonstration for the DBMS syllabus alignment (Modules 1-4)
-- File: database/syllabus_demo.sql
-- ---------------------------------------------------------------------
-- HOW TO RUN
--   mysql --force --table -u root scholarship_db < database/syllabus_demo.sql
--
-- The --force option is intentional: some statements are SUPPOSED to fail
-- so that the CHECK constraints and triggers can be observed. Every test
-- that changes data is wrapped in a transaction and rolled back at the
-- end, so the live catalogue is not modified.
--
-- MySQL 8.0 does not implement the SQL-standard CREATE ASSERTION
-- statement. The project uses CHECK constraints for single-row rules,
-- triggers for cross-table rules, and the v_assertion_violations view as
-- a queryable assertion report.
-- =====================================================================

USE scholarship_db;
SET NAMES utf8mb4;

-- =====================================================================
-- 1. ASSERTION REPORT: no rows means every global invariant holds
-- =====================================================================
SELECT '1. Assertion report (no rows = all checks pass)' AS demo_section;
SELECT * FROM v_assertion_violations;

-- =====================================================================
-- 2. CHECK CONSTRAINT: amount_min must be <= amount_max
--    Expected result: ERROR 3819 (check constraint violated)
-- =====================================================================
SELECT '2. Attempting an invalid scholarship amount (this SHOULD fail)' AS demo_section;

INSERT INTO scholarships
    (name, provider_name, provider_type, description, amount_min, amount_max)
VALUES
    ('DBMS demo - invalid amount', 'Demo Provider', 'PRIVATE',
     'This row must never be inserted.', 500000, 100000);

-- =====================================================================
-- 3. CHECK CONSTRAINT: an INCOME rule needs a positive value_num
--    Expected result: ERROR 3819 (check constraint violated)
-- =====================================================================
SELECT '3. Attempting an INCOME rule without a positive value (this SHOULD fail)' AS demo_section;

INSERT INTO scholarship_rules
    (scholarship_id, rule_type, operator, value_text, value_num, mandatory)
VALUES
    (1, 'INCOME', 'LTE', NULL, NULL, 1);

-- =====================================================================
-- 4. TRIGGER: a scholarship may not be linked to an inactive level
--    The test deactivates level 16 inside a transaction, tries the link,
--    then rolls the whole transaction back.
--    Expected result: ERROR 1644 (SIGNAL from the trigger)
-- =====================================================================
SELECT '4. Attempting to link an inactive education level (this SHOULD fail)' AS demo_section;

START TRANSACTION;
UPDATE education_levels SET active = 0 WHERE id = 16;
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
VALUES (1, 16);
ROLLBACK;

-- =====================================================================
-- 5. TRIGGER: VERIFIED auto-fills last_verified_date and writes audit log
--    All changes are rolled back.
-- =====================================================================
SELECT '5. VERIFIED status auto-fills the verification date and logs an audit row' AS demo_section;

START TRANSACTION;
UPDATE scholarships
SET verification_status = 'VERIFIED',
    last_verified_date = NULL
WHERE id = 1;

SELECT id, verification_status, last_verified_date
FROM scholarships
WHERE id = 1;

SELECT scholarship_id, action, old_verification_status,
       new_verification_status, changed_by, note
FROM scholarship_audit_log
WHERE scholarship_id = 1
ORDER BY id DESC
LIMIT 1;
ROLLBACK;

-- =====================================================================
-- 6. TRIGGERS: INSERT / UPDATE / DELETE audit trail
--    A temporary scholarship is created, changed and deleted inside one
--    transaction, then the transaction is rolled back.
-- =====================================================================
SELECT '6. Insert / update / delete audit trail' AS demo_section;

START TRANSACTION;

INSERT INTO scholarships
    (name, provider_name, provider_type, description, application_status, status)
VALUES
    ('DBMS demo - audit trail', 'Demo Provider', 'PRIVATE',
     'Temporary row for the trigger demonstration.', 'OPEN', 'ACTIVE');

SET @demo_scholarship_id = LAST_INSERT_ID();

UPDATE scholarships
SET application_status = 'CLOSED'
WHERE id = @demo_scholarship_id;

DELETE FROM scholarships
WHERE id = @demo_scholarship_id;

SELECT action, old_status, new_status,
       old_application_status, new_application_status, changed_by, note
FROM scholarship_audit_log
WHERE note IN ('Scholarship row created',
               'Status, verification or application status changed',
               'Scholarship row deleted')
ORDER BY id;

ROLLBACK;

-- =====================================================================
-- 7. TRIGGER: split a comma list into scholarship_rule_values (1NF)
--    All changes are rolled back.
-- =====================================================================
SELECT '7. Comma-separated rule values are split into one row per value' AS demo_section;

START TRANSACTION;

INSERT INTO scholarship_rules
    (scholarship_id, rule_type, operator, value_text, value_num, mandatory)
VALUES
    (1, 'CATEGORY', 'IN', 'SC,ST,OBC', NULL, 1);

SET @demo_rule_id = LAST_INSERT_ID();

SELECT rule_id, value_text
FROM scholarship_rule_values
WHERE rule_id = @demo_rule_id
ORDER BY value_text;

UPDATE scholarship_rules
SET value_text = 'SC,ST'
WHERE id = @demo_rule_id;

SELECT rule_id, value_text
FROM scholarship_rule_values
WHERE rule_id = @demo_rule_id
ORDER BY value_text;

DELETE FROM scholarship_rules WHERE id = @demo_rule_id;
ROLLBACK;

-- =====================================================================
-- 8. TRIGGER: normalize a new account email and name
--    The insert is rolled back.
-- =====================================================================
SELECT '8. A new account email is trimmed and lower-cased' AS demo_section;

START TRANSACTION;
INSERT INTO users (full_name, email, provider)
VALUES ('  Demo User  ', '  DEMO.User@Example.COM  ', 'LOCAL');

SELECT id, full_name, email, provider
FROM users
WHERE email = 'demo.user@example.com';
ROLLBACK;

-- =====================================================================
-- 9. INVENTORY: CHECK constraints and triggers currently installed
-- =====================================================================
SELECT '9. CHECK constraints installed' AS demo_section;
SELECT tc.TABLE_NAME,
       tc.CONSTRAINT_NAME,
       cc.CHECK_CLAUSE
FROM information_schema.TABLE_CONSTRAINTS tc
JOIN information_schema.CHECK_CONSTRAINTS cc
  ON cc.CONSTRAINT_SCHEMA = tc.CONSTRAINT_SCHEMA
 AND cc.CONSTRAINT_NAME = tc.CONSTRAINT_NAME
WHERE tc.CONSTRAINT_SCHEMA = 'scholarship_db'
  AND tc.CONSTRAINT_TYPE = 'CHECK'
ORDER BY tc.TABLE_NAME, tc.CONSTRAINT_NAME;

SELECT '10. Triggers installed' AS demo_section;
SELECT TRIGGER_NAME, ACTION_TIMING, EVENT_MANIPULATION, EVENT_OBJECT_TABLE
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'scholarship_db'
ORDER BY EVENT_OBJECT_TABLE, ACTION_TIMING, TRIGGER_NAME;

-- =====================================================================
-- 11. NORMALIZED VALUES: compare the readable cache with the child rows
-- =====================================================================
SELECT '11. Normalized rule values for scholarship 1' AS demo_section;
SELECT r.id,
       r.rule_type,
       r.value_text AS display_cache,
       GROUP_CONCAT(v.value_text ORDER BY v.value_text SEPARATOR ', ') AS normalized_rows,
       COUNT(v.value_text) AS value_count
FROM scholarship_rules r
LEFT JOIN scholarship_rule_values v ON v.rule_id = r.id
WHERE r.scholarship_id = 1
GROUP BY r.id, r.rule_type, r.value_text
ORDER BY r.id;

-- =====================================================================
-- End of demonstration
-- =====================================================================
