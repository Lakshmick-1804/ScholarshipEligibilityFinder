-- =====================================================================
-- Migration 008: repair legacy mojibake in scholarship text columns
-- Target: MySQL 8.0 / Aiven MySQL, utf8mb4
-- File: database/migrate_008_repair_mojibake.sql
--
-- WHY
--   A live API audit on 2026-12-16 found two encoding artifacts in the
--   deployed scholarship data:
--     1) the byte sequence for "ΓÇô" was stored where an en dash belongs;
--     2) "?" was stored immediately before digits where the Indian rupee
--        sign belongs, for example "?4.00 lakhs".
--
-- SCOPE
--   Only the columns listed below are changed. Every UPDATE is guarded,
--   so this file is safe to re-run after the data is already clean.
--
-- IMPORTANT
--   Take a database backup before running this on the deployed database.
--   After applying it, restart or evict the cache on the Render API because
--   /api/analytics uses Spring @Cacheable.
-- =====================================================================

SET NAMES utf8mb4;

START TRANSACTION;

-- Exact strings, expressed as UTF-8 hex so this file remains portable.
-- 0xCE93C387C3B4 = U+0393 U+00C7 U+00F4 ("ΓÇô")
-- 0xE28093       = U+2013 en dash
-- 0xE282B9       = U+20B9 Indian rupee sign
SET @bad_dash  = CONVERT(0xCE93C387C3B4 USING utf8mb4);
SET @good_dash = CONVERT(0xE28093 USING utf8mb4);
SET @rupee     = CONVERT(0xE282B9 USING utf8mb4);

-- ---------------------------------------------------------------------
-- 1) Replace the mojibake dash sequence with a real en dash.
-- ---------------------------------------------------------------------
UPDATE scholarships
   SET name = REPLACE(name, @bad_dash, @good_dash)
 WHERE name LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET description = REPLACE(description, @bad_dash, @good_dash)
 WHERE description LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET benefit_text = REPLACE(benefit_text, @bad_dash, @good_dash)
 WHERE benefit_text LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET amount_text = REPLACE(amount_text, @bad_dash, @good_dash)
 WHERE amount_text LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET course_eligibility = REPLACE(course_eligibility, @bad_dash, @good_dash)
 WHERE course_eligibility LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET eligible_class_text = REPLACE(eligible_class_text, @bad_dash, @good_dash)
 WHERE eligible_class_text LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET admission_type_text = REPLACE(admission_type_text, @bad_dash, @good_dash)
 WHERE admission_type_text LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET eligibility_text = REPLACE(eligibility_text, @bad_dash, @good_dash)
 WHERE eligibility_text LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET income_limit_text = REPLACE(income_limit_text, @bad_dash, @good_dash)
 WHERE income_limit_text LIKE CONCAT('%', @bad_dash, '%');

UPDATE scholarships
   SET source_notes = REPLACE(source_notes, @bad_dash, @good_dash)
 WHERE source_notes LIKE CONCAT('%', @bad_dash, '%');

-- ---------------------------------------------------------------------
-- 2) Restore the rupee sign where "?" is immediately followed by a digit.
--    Only columns where this pattern was actually observed are updated.
--    The [?] character class avoids backslash-escaping differences.
-- ---------------------------------------------------------------------
UPDATE scholarships
   SET description = REGEXP_REPLACE(description, '[?]([0-9])', CONCAT(@rupee, '$1'))
 WHERE REGEXP_LIKE(description, '[?][0-9]');

UPDATE scholarships
   SET benefit_text = REGEXP_REPLACE(benefit_text, '[?]([0-9])', CONCAT(@rupee, '$1'))
 WHERE REGEXP_LIKE(benefit_text, '[?][0-9]');

UPDATE scholarships
   SET eligibility_text = REGEXP_REPLACE(eligibility_text, '[?]([0-9])', CONCAT(@rupee, '$1'))
 WHERE REGEXP_LIKE(eligibility_text, '[?][0-9]');

UPDATE scholarships
   SET income_limit_text = REGEXP_REPLACE(income_limit_text, '[?]([0-9])', CONCAT(@rupee, '$1'))
 WHERE REGEXP_LIKE(income_limit_text, '[?][0-9]');

COMMIT;

-- ---------------------------------------------------------------------
-- 3) Verification: all columns below should return 0.
-- ---------------------------------------------------------------------
SELECT
    SUM(IF(name LIKE CONCAT('%', @bad_dash, '%'), 1, 0))                AS bad_dash_name,
    SUM(IF(description LIKE CONCAT('%', @bad_dash, '%'), 1, 0))         AS bad_dash_description,
    SUM(IF(benefit_text LIKE CONCAT('%', @bad_dash, '%'), 1, 0))        AS bad_dash_benefit,
    SUM(IF(amount_text LIKE CONCAT('%', @bad_dash, '%'), 1, 0))         AS bad_dash_amount,
    SUM(IF(course_eligibility LIKE CONCAT('%', @bad_dash, '%'), 1, 0))  AS bad_dash_course,
    SUM(IF(eligible_class_text LIKE CONCAT('%', @bad_dash, '%'), 1, 0)) AS bad_dash_class,
    SUM(IF(admission_type_text LIKE CONCAT('%', @bad_dash, '%'), 1, 0)) AS bad_dash_admission,
    SUM(IF(eligibility_text LIKE CONCAT('%', @bad_dash, '%'), 1, 0))    AS bad_dash_eligibility,
    SUM(IF(income_limit_text LIKE CONCAT('%', @bad_dash, '%'), 1, 0))   AS bad_dash_income,
    SUM(IF(source_notes LIKE CONCAT('%', @bad_dash, '%'), 1, 0))        AS bad_dash_source_notes
FROM scholarships;

SELECT
    SUM(IF(REGEXP_LIKE(description, '[?][0-9]'), 1, 0))      AS bad_rupee_description,
    SUM(IF(REGEXP_LIKE(benefit_text, '[?][0-9]'), 1, 0))     AS bad_rupee_benefit,
    SUM(IF(REGEXP_LIKE(eligibility_text, '[?][0-9]'), 1, 0)) AS bad_rupee_eligibility,
    SUM(IF(REGEXP_LIKE(income_limit_text, '[?][0-9]'), 1, 0)) AS bad_rupee_income_limit
FROM scholarships;
