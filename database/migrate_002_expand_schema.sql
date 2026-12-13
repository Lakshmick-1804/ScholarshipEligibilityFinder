-- =====================================================================
-- Scholarship Eligibility Finder
-- Migration 002 - expand the schema for the workbook integration
-- File: database/migrate_002_expand_schema.sql
-- ---------------------------------------------------------------------
-- What this script does (safe to run on the current database):
--   * creates reference tables: providers, categories, admission_routes,
--     official_sources, institution_types, scholarship_categories,
--     scholarship_admission_routes, student_searches
--   * adds the extra scholarship columns needed by the workbook
--     (verification status, source, stage, renewal, notification link...)
--   * adds extra rule types: GENDER, ADMISSION_ROUTE, INSTITUTE_TYPE,
--     FRESH_ENTRY, COURSE
--   * adds the ITI education level and a "stage" column
--   * creates two reporting views
--
-- It does NOT delete any existing row.
-- Run once with:
--   mysql --defaults-extra-file=... scholarship_db -e "source database/migrate_002_expand_schema.sql"
-- =====================================================================

USE scholarship_db;

-- ---------------------------------------------------------------------
-- Small helper procedures so the script can be re-run without errors
-- (MySQL does not support ADD COLUMN IF NOT EXISTS directly).
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS add_column_if_missing;
DROP PROCEDURE IF EXISTS add_index_if_missing;
DROP PROCEDURE IF EXISTS add_fk_if_missing;

DELIMITER $$

CREATE PROCEDURE add_column_if_missing(
    IN p_table VARCHAR(64),
    IN p_column VARCHAR(64),
    IN p_definition VARCHAR(1000))
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = p_table
          AND COLUMN_NAME = p_column)
    THEN
        SET @ddl = CONCAT('ALTER TABLE `', p_table, '` ADD COLUMN `', p_column, '` ', p_definition);
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$

CREATE PROCEDURE add_index_if_missing(
    IN p_table VARCHAR(64),
    IN p_index VARCHAR(64),
    IN p_columns VARCHAR(300))
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = p_table
          AND INDEX_NAME = p_index)
    THEN
        SET @ddl = CONCAT('ALTER TABLE `', p_table, '` ADD INDEX `', p_index, '` (', p_columns, ')');
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$

CREATE PROCEDURE add_fk_if_missing(
    IN p_table VARCHAR(64),
    IN p_constraint VARCHAR(64),
    IN p_definition VARCHAR(1000))
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
        WHERE CONSTRAINT_SCHEMA = DATABASE()
          AND TABLE_NAME = p_table
          AND CONSTRAINT_NAME = p_constraint)
    THEN
        SET @ddl = CONCAT('ALTER TABLE `', p_table, '` ADD CONSTRAINT `', p_constraint, '` ', p_definition);
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$

DELIMITER ;

-- =====================================================================
-- 1. REFERENCE TABLES
-- =====================================================================

-- Provider / department master (replaces repeated provider text)
CREATE TABLE IF NOT EXISTS providers (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(200) NOT NULL UNIQUE,
    provider_type ENUM('GOVERNMENT','PRIVATE') NOT NULL DEFAULT 'GOVERNMENT',
    website       VARCHAR(500) NULL,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Social / student category master
CREATE TABLE IF NOT EXISTS categories (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(200) NULL
);

INSERT IGNORE INTO categories (name, description) VALUES
    ('General',  'General / open category'),
    ('OBC',      'Other Backward Classes'),
    ('SC',       'Scheduled Castes'),
    ('ST',       'Scheduled Tribes'),
    ('EWS',      'Economically Weaker Sections'),
    ('Minority', 'Notified minority communities'),
    ('EBC',      'Economically Backward Classes'),
    ('DNT',      'De-notified, Nomadic and Semi-Nomadic Tribes'),
    ('Other',    'Any other notified category');

-- Admission route master: KCET and DCET are separate routes.
CREATE TABLE IF NOT EXISTS admission_routes (
    id   INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(80) NOT NULL
);

INSERT IGNORE INTO admission_routes (code, name) VALUES
    ('KCET',   'KCET - first-year degree entrance'),
    ('DCET',   'DCET - lateral-entry diploma route'),
    ('OTHER',  'Other admission route'),
    ('NA',     'Not applicable');

-- School / institute type master
CREATE TABLE IF NOT EXISTS institution_types (
    id   INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    name VARCHAR(80) NOT NULL
);

INSERT IGNORE INTO institution_types (code, name) VALUES
    ('GOVERNMENT', 'Government'),
    ('AIDED',      'Government-aided'),
    ('PRIVATE',    'Private'),
    ('NOT_SURE',   'Not sure');

-- Official sources listed in the workbook's "Official Source Register"
CREATE TABLE IF NOT EXISTS official_sources (
    source_code VARCHAR(10) PRIMARY KEY,
    title       VARCHAR(250) NOT NULL,
    url         VARCHAR(500) NOT NULL,
    verify_note VARCHAR(500) NULL,
    scope       VARCHAR(200) NULL,
    caution     VARCHAR(500) NULL
);

INSERT IGNORE INTO official_sources (source_code, title, url, verify_note, scope, caution) VALUES
    ('S01', 'National Scholarship Portal - All Scholarships',
     'https://scholarships.gov.in/All-Scholarships',
     'Current academic-year schemes, names, application open/close dates and FAQs',
     'AY 2026-27 portal view accessed 11-Dec-2026',
     'Portal status can change; check the live page before displaying an application as open.'),
    ('S02', 'National Scholarship Portal - Pre/Post Matric listings',
     'https://scholarships.gov.in/fresh1819/All-Scholarships',
     'Pre-matric and post-matric scheme listings and dates',
     'AY 2026-27 portal view accessed 11-Dec-2026',
     'Check scheme specification and state applicability, not just the listing title.'),
    ('S03', 'Ministry of Education - NMMSS scheme guideline',
     'https://www.education.gov.in/sites/upload_files/mhrd/files/upload_document/Scheme_NMMS.pdf',
     'Original scheme structure, fresh award at Class IX and continuation conditions',
     'Older guideline document',
     'Contains older amounts/income limits; do not use older figures as current without confirmation.'),
    ('S04', 'Ministry of Education - Annual Report 2024-25',
     'https://www.education.gov.in/sites/upload_files/mhrd/files/document-reports/MoE_AR_En.pdf',
     'More recent reported NMMSS amount and income ceiling',
     'Annual Report 2024-25',
     'Verify the 2026-27 notification because annual-report figures may not replace current instructions.'),
    ('S05', 'Ministry of Social Justice - PM YASASVI scheme guidelines',
     'https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf',
     'Pre-matric OBC/EBC/DNT and Top Class School education conditions',
     'Scheme guideline document',
     'Confirm current-year amendment, school list, class slots and Karnataka status.'),
    ('S06', 'Ministry of Social Justice - PM YASASVI overview',
     'https://socialjustice.gov.in/schemes/101',
     'Scheme components and current Ministry updates',
     'Ministry scheme page',
     'Follow the latest linked notice/guidelines.'),
    ('S07', 'NSP - Labour Ministry scholarship guidelines (Beedi/Cine/IOMC/LSDM)',
     'https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf',
     'Worker conditions, income ceiling, class-wise amount and documents',
     'Guideline available on NSP, accessed 11-Dec-2026',
     'Applies only to eligible worker families; not a general scholarship.');

-- =====================================================================
-- 2. LINK TABLES
-- =====================================================================

CREATE TABLE IF NOT EXISTS scholarship_categories (
    scholarship_id INT NOT NULL,
    category_id    INT NOT NULL,
    PRIMARY KEY (scholarship_id, category_id),
    CONSTRAINT fk_sc_scholarship FOREIGN KEY (scholarship_id)
        REFERENCES scholarships(id) ON DELETE CASCADE,
    CONSTRAINT fk_sc_category FOREIGN KEY (category_id)
        REFERENCES categories(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS scholarship_admission_routes (
    scholarship_id     INT NOT NULL,
    admission_route_id INT NOT NULL,
    PRIMARY KEY (scholarship_id, admission_route_id),
    CONSTRAINT fk_sar_scholarship FOREIGN KEY (scholarship_id)
        REFERENCES scholarships(id) ON DELETE CASCADE,
    CONSTRAINT fk_sar_route FOREIGN KEY (admission_route_id)
        REFERENCES admission_routes(id) ON DELETE CASCADE
);

-- =====================================================================
-- 3. STUDENT SEARCH HISTORY (privacy-safe: no Aadhaar / bank details)
-- =====================================================================
CREATE TABLE IF NOT EXISTS student_searches (
    search_id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id            INT NULL,
    education_level_id INT NULL,
    class_or_year      VARCHAR(50) NULL,
    state_name         VARCHAR(60) NULL,
    category           VARCHAR(50) NULL,
    gender             VARCHAR(20) NULL,
    income_min         INT NULL,
    income_max         INT NULL,
    marks_percentage   INT NULL,
    admission_route    VARCHAR(20) NULL,
    institute_type     VARCHAR(40) NULL,
    course_name        VARCHAR(150) NULL,
    branch_name        VARCHAR(150) NULL,
    year_of_study      VARCHAR(30) NULL,
    fresh_or_renewal   VARCHAR(20) NULL,
    result_count       INT NOT NULL DEFAULT 0,
    searched_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ss_user FOREIGN KEY (user_id)
        REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT fk_ss_level FOREIGN KEY (education_level_id)
        REFERENCES education_levels(id) ON DELETE SET NULL
);

-- =====================================================================
-- 4. EXTRA COLUMNS ON scholarships
-- =====================================================================
CALL add_column_if_missing('scholarships', 'provider_id', 'INT NULL');
CALL add_column_if_missing('scholarships', 'government_category', "ENUM('GOVERNMENT','PRIVATE') NULL");
CALL add_column_if_missing('scholarships', 'scholarship_type', 'VARCHAR(150) NULL');
CALL add_column_if_missing('scholarships', 'admission_type_text', 'VARCHAR(100) NULL');
CALL add_column_if_missing('scholarships', 'eligible_category_text', 'VARCHAR(500) NULL');
CALL add_column_if_missing('scholarships', 'gender_criteria', 'VARCHAR(100) NULL');
CALL add_column_if_missing('scholarships', 'income_limit_value', 'INT NULL');
CALL add_column_if_missing('scholarships', 'marks_min', 'INT NULL');
CALL add_column_if_missing('scholarships', 'amount_text', 'VARCHAR(500) NULL');
CALL add_column_if_missing('scholarships', 'eligible_class_text', 'VARCHAR(250) NULL');
CALL add_column_if_missing('scholarships', 'fresh_entry_class', 'VARCHAR(150) NULL');
CALL add_column_if_missing('scholarships', 'eligible_stage', 'VARCHAR(40) NULL');
CALL add_column_if_missing('scholarships', 'verification_status',
    "ENUM('VERIFIED','TO_BE_REVERIFIED','NOT_CONFIRMED','ARCHIVED') NOT NULL DEFAULT 'NOT_CONFIRMED'");
CALL add_column_if_missing('scholarships', 'verification_note', 'VARCHAR(1000) NULL');
CALL add_column_if_missing('scholarships', 'source_code', 'VARCHAR(10) NULL');
CALL add_column_if_missing('scholarships', 'source_notes', 'VARCHAR(1000) NULL');
CALL add_column_if_missing('scholarships', 'renewal_available', 'VARCHAR(200) NULL');
CALL add_column_if_missing('scholarships', 'notification_url', 'VARCHAR(500) NULL');
CALL add_column_if_missing('scholarships', 'record_origin',
    "ENUM('CURATED','LEGACY_IMPORT','SCHOOL_IMPORT') NOT NULL DEFAULT 'LEGACY_IMPORT'");

-- The workbook stores a descriptive value here, not just "2026-27".
ALTER TABLE scholarships MODIFY COLUMN academic_year VARCHAR(250) NULL;

-- The 3 manually curated records must not be treated as workbook imports.
UPDATE scholarships SET record_origin = 'CURATED' WHERE id IN (1, 2, 3);

-- Indexes for filtering and analytics
CALL add_index_if_missing('scholarships', 'idx_scholarships_provider', '`provider_id`');
CALL add_index_if_missing('scholarships', 'idx_scholarships_verification', '`verification_status`');
CALL add_index_if_missing('scholarships', 'idx_scholarships_application', '`application_status`');
CALL add_index_if_missing('scholarships', 'idx_scholarships_name', '`name`');

-- Foreign keys
CALL add_fk_if_missing('scholarships', 'fk_scholarships_provider',
    'FOREIGN KEY (`provider_id`) REFERENCES `providers` (`id`) ON DELETE SET NULL');
CALL add_fk_if_missing('scholarships', 'fk_scholarships_source',
    'FOREIGN KEY (`source_code`) REFERENCES `official_sources` (`source_code`) ON DELETE SET NULL');

-- =====================================================================
-- 5. EXTRA RULE TYPES
-- =====================================================================
ALTER TABLE scholarship_rules
    MODIFY COLUMN rule_type
    ENUM('CATEGORY','INCOME','STATE','MARKS','QUESTION',
         'GENDER','ADMISSION_ROUTE','INSTITUTE_TYPE','FRESH_ENTRY','COURSE') NOT NULL;

-- =====================================================================
-- 6. EDUCATION LEVELS - add stage + ITI
-- =====================================================================
CALL add_column_if_missing('education_levels', 'stage', 'VARCHAR(30) NULL');

UPDATE education_levels
SET stage = CASE
    WHEN code IN ('CLASS_1','CLASS_2','CLASS_3','CLASS_4','CLASS_5') THEN 'PRIMARY'
    WHEN code IN ('CLASS_6','CLASS_7','CLASS_8')                     THEN 'UPPER_PRIMARY'
    WHEN code IN ('CLASS_9','CLASS_10')                              THEN 'SECONDARY'
    WHEN code IN ('CLASS_11','CLASS_12')                             THEN 'HIGHER_SECONDARY'
    WHEN code = 'DIPLOMA'  THEN 'DIPLOMA'
    WHEN code = 'ITI'      THEN 'ITI'
    WHEN code = 'UG'       THEN 'UNDERGRADUATE'
    WHEN code = 'PG'       THEN 'POSTGRADUATE'
    ELSE 'OTHER'
END;

-- Add ITI, then renumber the "higher education" cards so ITI sits after Diploma.
INSERT IGNORE INTO education_levels (code, display_name, category, sort_order, stage)
VALUES ('ITI', 'ITI (Industrial Training Institute)', 'OTHER', 14, 'ITI');

UPDATE education_levels SET sort_order = 15 WHERE code = 'UG';
UPDATE education_levels SET sort_order = 16 WHERE code = 'PG';
UPDATE education_levels SET sort_order = 17 WHERE code = 'OTHER';

-- =====================================================================
-- 7. REPORTING VIEWS (used by the Analytics page)
-- =====================================================================
CREATE OR REPLACE VIEW v_scholarship_overview AS
SELECT
    s.id,
    s.name,
    s.provider_name,
    p.name              AS provider_master_name,
    s.government_category,
    s.scholarship_type,
    s.application_status,
    s.application_deadline,
    s.verification_status,
    s.last_verified_date,
    s.income_limit_value,
    s.amount_max,
    s.record_origin,
    GROUP_CONCAT(DISTINCT el.display_name ORDER BY el.sort_order SEPARATOR ', ') AS levels,
    GROUP_CONCAT(DISTINCT c.name ORDER BY c.name SEPARATOR ', ')                AS categories
FROM scholarships s
LEFT JOIN providers p               ON p.id = s.provider_id
LEFT JOIN scholarship_levels sl      ON sl.scholarship_id = s.id
LEFT JOIN education_levels el        ON el.id = sl.education_level_id
LEFT JOIN scholarship_categories sc  ON sc.scholarship_id = s.id
LEFT JOIN categories c               ON c.id = sc.category_id
GROUP BY
    s.id, s.name, s.provider_name, p.name, s.government_category,
    s.scholarship_type, s.application_status, s.application_deadline,
    s.verification_status, s.last_verified_date, s.income_limit_value,
    s.amount_max, s.record_origin;

CREATE OR REPLACE VIEW v_active_applications AS
SELECT
    id, name, provider_name, application_open_date, application_deadline,
    verification_status, last_verified_date
FROM scholarships
WHERE application_status = 'OPEN'
  AND (application_deadline IS NULL OR application_deadline >= CURDATE())
ORDER BY application_deadline IS NULL, application_deadline;

-- Clean up helper procedures (keep the database tidy)
DROP PROCEDURE IF EXISTS add_column_if_missing;
DROP PROCEDURE IF EXISTS add_index_if_missing;
DROP PROCEDURE IF EXISTS add_fk_if_missing;

-- =====================================================================
-- End of migration 002
-- =====================================================================
