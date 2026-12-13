-- =====================================================================
-- Migration 001 – Add missing columns + Reliance Foundation UG Scholarship
-- File: database/migrate_001_add_columns_and_rf_ug.sql
-- Compatible with: MySQL 8.0
-- ---------------------------------------------------------------------
-- HOW TO RUN:
--   "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
--       -u root -p scholarship_db < migrate_001_add_columns_and_rf_ug.sql
-- =====================================================================

USE scholarship_db;

-- =====================================================================
-- PART 1 – Add missing columns safely on MySQL 8.0
-- We use a stored procedure so we can check INFORMATION_SCHEMA first.
-- =====================================================================

DROP PROCEDURE IF EXISTS add_col_if_missing;

DELIMITER $$

CREATE PROCEDURE add_col_if_missing()
BEGIN
    -- logo_url
    IF NOT EXISTS (
        SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'scholarship_db'
          AND TABLE_NAME   = 'scholarships'
          AND COLUMN_NAME  = 'logo_url'
    ) THEN
        ALTER TABLE scholarships
            ADD COLUMN logo_url VARCHAR(500) NULL
            COMMENT 'URL or local path of the official logo image';
    END IF;

    -- eligibility_text
    IF NOT EXISTS (
        SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'scholarship_db'
          AND TABLE_NAME   = 'scholarships'
          AND COLUMN_NAME  = 'eligibility_text'
    ) THEN
        ALTER TABLE scholarships
            ADD COLUMN eligibility_text TEXT NULL
            COMMENT 'Full eligibility text copied from official source';
    END IF;

    -- course_eligibility
    IF NOT EXISTS (
        SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'scholarship_db'
          AND TABLE_NAME   = 'scholarships'
          AND COLUMN_NAME  = 'course_eligibility'
    ) THEN
        ALTER TABLE scholarships
            ADD COLUMN course_eligibility TEXT NULL
            COMMENT 'Which courses/streams are eligible (official text)';
    END IF;

    -- income_limit_text
    IF NOT EXISTS (
        SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'scholarship_db'
          AND TABLE_NAME   = 'scholarships'
          AND COLUMN_NAME  = 'income_limit_text'
    ) THEN
        ALTER TABLE scholarships
            ADD COLUMN income_limit_text VARCHAR(200) NULL
            COMMENT 'Human-readable income limit';
    END IF;

    -- marks_limit_text
    IF NOT EXISTS (
        SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'scholarship_db'
          AND TABLE_NAME   = 'scholarships'
          AND COLUMN_NAME  = 'marks_limit_text'
    ) THEN
        ALTER TABLE scholarships
            ADD COLUMN marks_limit_text VARCHAR(100) NULL
            COMMENT 'Human-readable marks requirement';
    END IF;
END$$

DELIMITER ;

CALL add_col_if_missing();
DROP PROCEDURE IF EXISTS add_col_if_missing;

-- =====================================================================
-- PART 2 – Insert the Reliance Foundation Undergraduate Scholarship
--
-- SOURCE (verified 29 Oct 2026):
--   https://scholarships.reliancefoundation.org
--   https://www.reliancefoundation.org/scholarships/
--
-- PROVIDER TYPE: PRIVATE (corporate / philanthropic foundation)
-- STATUS: 2026-27 cycle closed ~5 Oct 2026; next cycle ~Aug 2027.
-- =====================================================================

INSERT INTO scholarships (
    name,
    provider_name,
    provider_type,
    description,
    eligibility_text,
    course_eligibility,
    benefit_text,
    amount_min,
    amount_max,
    income_limit_text,
    marks_limit_text,
    application_url,
    info_url,
    application_status,
    application_open_date,
    application_deadline,
    academic_year,
    last_verified_date,
    required_documents,
    requires_verification_note,
    logo_url,
    status
) VALUES (
    'Reliance Foundation Undergraduate Scholarship',
    'Reliance Foundation',
    'PRIVATE',
    'A merit-cum-means scholarship that supports up to 5,000 first-year undergraduate students across India every year. Recipients receive financial support of up to \u20B92,00,000 for the full duration of their undergraduate degree, along with mentorship, leadership programmes, and access to the Reliance Foundation alumni network. No application fee is charged.',
    'Must be a resident Indian citizen. Must have passed Class 12 board examinations with a minimum of 60% marks. Must be enrolled in the 1st year of a regular, full-time undergraduate (UG) degree programme in any stream. Total annual household income must be below \u20B915,00,000 (preference given to incomes below \u20B92,50,000). Must appear in the mandatory Reliance Foundation Online Aptitude Test. Students in 2nd year or above, or those studying via online/distance/non-regular modes, or those who passed a diploma directly after Class 10, are not eligible.',
    'All streams and disciplines (BA, BSc, BCom, BTech, BE, BArch, etc.) in regular, full-time programmes at NAAC-accredited or UGC-recognised institutions. 2-year and 6-year UG programmes are not eligible. Online, hybrid, remote and distance learning programmes are not eligible.',
    'Up to \u20B92,00,000 for the full duration of the undergraduate degree, disbursed in annual instalments. Scholars also receive mentorship, leadership development, and access to the Reliance Foundation alumni professional network.',
    NULL,
    200000,
    'Below \u20B915,00,000 per annum (household). Priority given to incomes below \u20B92,50,000.',
    'Minimum 60% marks in Class 12 board examinations',
    'https://scholarships.reliancefoundation.org',
    'https://scholarships.reliancefoundation.org',
    'CLOSED',
    NULL,
    '2026-10-05',
    '2026-27',
    '2026-10-29',
    'Passport-size photograph; Aadhaar Card (proof of identity); Class 12 marksheet (minimum 60%); Current year Admission Proof / Bonafide Student Certificate; Family Income Certificate (household income below \u20B915,00,000 p.a.); Disability Certificate if applicable',
    'Final selection requires passing the mandatory Reliance Foundation Online Aptitude Test. Shortlisting is based on academic merit, test score, and household income.',
    'https://upload.wikimedia.org/wikipedia/en/thumb/1/13/Reliance_Foundation_Logo.png/200px-Reliance_Foundation_Logo.png',
    'ACTIVE'
);

SET @rf_ug_id = LAST_INSERT_ID();

-- =====================================================================
-- PART 3 – Link to education level: UG only
-- =====================================================================

INSERT IGNORE INTO scholarship_levels (scholarship_id, education_level_id)
    SELECT @rf_ug_id, id FROM education_levels WHERE code = 'UG';

-- =====================================================================
-- PART 4 – Eligibility rules for the matching engine
-- =====================================================================

-- Rule 1: Income must be below Rs 15,00,000 (mandatory)
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_num, mandatory, help_text)
VALUES (@rf_ug_id, 'INCOME', 'LTE', 1500000, TRUE,
        'Total annual household income must be below \u20B915,00,000');

-- Rule 2: Class 12 marks >= 60% (mandatory)
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_num, mandatory, help_text)
VALUES (@rf_ug_id, 'MARKS', 'GTE', 60, TRUE,
        'Minimum 60% marks in Class 12 board examinations');

-- Rule 3: All India – open to students from every state (non-mandatory, always passes)
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, mandatory, help_text)
VALUES (@rf_ug_id, 'STATE', 'IN', 'All India', FALSE,
        'Open to students from all states and union territories of India');

-- =====================================================================
-- VERIFICATION
-- =====================================================================
SELECT s.id, s.name, s.application_status, s.amount_max, s.last_verified_date,
       GROUP_CONCAT(el.code) AS levels
FROM   scholarships s
JOIN   scholarship_levels sl ON sl.scholarship_id = s.id
JOIN   education_levels   el ON el.id = sl.education_level_id
WHERE  s.name LIKE '%Reliance%'
GROUP  BY s.id;

SELECT id, rule_type, operator, value_text, value_num, mandatory
FROM   scholarship_rules
WHERE  scholarship_id = @rf_ug_id;

-- =====================================================================
-- End of migrate_001_add_columns_and_rf_ug.sql
-- =====================================================================
