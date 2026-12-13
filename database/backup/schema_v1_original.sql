-- =====================================================================
-- Scholarship Eligibility Finder - Database Schema (v2 - level-based)
-- File: database/schema.sql
-- ---------------------------------------------------------------------
-- This file creates:
--   1. education_levels   -> the selectable cards on Screen 1
--   2. states             -> Indian states + union territories + All India
--   3. scholarships       -> main record, INCLUDES official URLs
--   4. scholarship_levels -> link table (one scholarship -> many levels)
--   5. scholarship_rules  -> eligibility rules as rows (extensible!)
--
-- HOW TO RUN (explained before running - requires approval):
--   mysql -u root -p < database/schema.sql
-- =====================================================================

-- Part 1: Create and select the database
-- IF NOT EXISTS = safe to run more than once, no error
CREATE DATABASE IF NOT EXISTS scholarship_db;
USE scholarship_db;

-- =====================================================================
-- TABLE 1: education_levels
-- Screen 1 reads its cards from THIS table.
-- Adding a new level later = one INSERT, zero code changes.
-- =====================================================================
CREATE TABLE IF NOT EXISTS education_levels (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    code         VARCHAR(30)  NOT NULL UNIQUE,  -- short machine name, e.g. CLASS_10
    display_name VARCHAR(60)  NOT NULL,         -- what the student sees, e.g. "Class 10"
    category     ENUM('SCHOOL','DIPLOMA','UNDERGRADUATE','POSTGRADUATE','OTHER') NOT NULL,
    sort_order   INT NOT NULL DEFAULT 0,        -- controls card order on screen
    active       BOOLEAN NOT NULL DEFAULT TRUE  -- FALSE hides a level without deleting it
);

-- =====================================================================
-- TABLE 2: states
-- Spelling stays consistent so matching never breaks
-- ("Odisha" is stored once, in one exact way).
-- =====================================================================
CREATE TABLE IF NOT EXISTS states (
    id   INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(60) NOT NULL UNIQUE,
    type ENUM('STATE','UT','ALL_INDIA') NOT NULL DEFAULT 'STATE'
);

-- =====================================================================
-- TABLE 3: scholarships (the main record)
-- ---------------------------------------------------------------------
-- LINK POLICY (important!):
--   * application_url = where the student SUBMITS the form
--   * info_url        = provider's information page (may differ)
--   * Both are NULLABLE on purpose. If a link cannot be verified,
--     it stays NULL and the app shows
--     "Application link currently unavailable" - NEVER a guessed URL.
--   * application_status tells the frontend whether to show a live
--     Apply Now button or a "closed / upcoming" message.
-- =====================================================================
CREATE TABLE IF NOT EXISTS scholarships (
    id                         INT AUTO_INCREMENT PRIMARY KEY,
    name                       VARCHAR(200) NOT NULL,
    provider_name              VARCHAR(150) NOT NULL,
    provider_type              ENUM('CENTRAL','STATE','PRIVATE','NGO') NOT NULL,
    description                VARCHAR(1000) NOT NULL,
    benefit_text               VARCHAR(500) NULL,
    amount_min                 INT NULL,          -- NULL = amount not stated officially
    amount_max                 INT NULL,
    application_url            VARCHAR(500) NULL, -- official apply link (NULL if unverified)
    info_url                   VARCHAR(500) NULL, -- official info page
    application_status         ENUM('OPEN','CLOSED','UPCOMING','UNKNOWN') NOT NULL DEFAULT 'UNKNOWN',
    application_open_date      DATE NULL,
    application_deadline       DATE NULL,
    academic_year              VARCHAR(20) NULL,  -- e.g. '2025-26'
    last_verified_date         DATE NULL,         -- when WE last checked the source
    required_documents         VARCHAR(1000) NULL,
    requires_verification_note VARCHAR(500) NULL, -- shown in the "still needs verification" box
    status                     ENUM('ACTIVE','CLOSED','UNDER_REVIEW') NOT NULL DEFAULT 'UNDER_REVIEW',
    created_at                 TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at                 TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- =====================================================================
-- TABLE 4: scholarship_levels (link / many-to-many table)
-- Why: one scholarship can cover Class 11 AND Class 12,
-- and one level is covered by many scholarships.
-- =====================================================================
CREATE TABLE IF NOT EXISTS scholarship_levels (
    scholarship_id     INT NOT NULL,
    education_level_id INT NOT NULL,
    PRIMARY KEY (scholarship_id, education_level_id),
    FOREIGN KEY (scholarship_id)     REFERENCES scholarships(id)     ON DELETE CASCADE,
    FOREIGN KEY (education_level_id) REFERENCES education_levels(id)
);

-- =====================================================================
-- TABLE 5: scholarship_rules (the matching engine's data)
-- ---------------------------------------------------------------------
-- Each eligibility condition is a ROW, not a new column.
-- Adding a brand-new criterion for a new scholarship
-- = one INSERT. No table redesign. (Approved requirement!)
--
-- rule_type:  CATEGORY | INCOME | STATE | MARKS | QUESTION
-- operator:   IN (value is in a list) | LTE (<=) | GTE (>=) | EQUALS
-- mandatory:  TRUE  -> clear fail = scholarship is EXCLUDED
--             FALSE -> soft criterion, used for extra "why you match" info
-- question_text is only filled when rule_type = 'QUESTION'
-- =====================================================================
CREATE TABLE IF NOT EXISTS scholarship_rules (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    scholarship_id INT NOT NULL,
    rule_type      ENUM('CATEGORY','INCOME','STATE','MARKS','QUESTION') NOT NULL,
    operator       ENUM('IN','LTE','GTE','EQUALS') NOT NULL,
    value_text     VARCHAR(200) NULL,   -- used by CATEGORY / STATE / QUESTION
    value_num      INT NULL,            -- used by INCOME / MARKS (rupees or percent)
    question_text  VARCHAR(300) NULL,   -- only for rule_type = 'QUESTION'
    mandatory      BOOLEAN NOT NULL DEFAULT TRUE,
    help_text      VARCHAR(300) NULL,   -- extra explanation shown on the card
    FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
);

-- =====================================================================
-- SEED DATA - reference tables only
-- NOTE: NO scholarship rows are inserted here on purpose.
-- Real scholarships will be added ONLY from official government /
-- provider sources (National Scholarship Portal, UGC, AICTE, state
-- portals...), each with its verified URL and last_verified_date.
-- Inventing names, amounts or deadlines is forbidden in this project.
-- =====================================================================

-- education_levels: exactly the 16 cards from the approved Screen 1 design
INSERT IGNORE INTO education_levels (code, display_name, category, sort_order) VALUES
    ('CLASS_1',  'Class 1',                                          'SCHOOL', 1),
    ('CLASS_2',  'Class 2',                                          'SCHOOL', 2),
    ('CLASS_3',  'Class 3',                                          'SCHOOL', 3),
    ('CLASS_4',  'Class 4',                                          'SCHOOL', 4),
    ('CLASS_5',  'Class 5',                                          'SCHOOL', 5),
    ('CLASS_6',  'Class 6',                                          'SCHOOL', 6),
    ('CLASS_7',  'Class 7',                                          'SCHOOL', 7),
    ('CLASS_8',  'Class 8',                                          'SCHOOL', 8),
    ('CLASS_9',  'Class 9',                                          'SCHOOL', 9),
    ('CLASS_10', 'Class 10',                                         'SCHOOL', 10),
    ('CLASS_11', 'Class 11',                                         'SCHOOL', 11),
    ('CLASS_12', 'Class 12',                                         'SCHOOL', 12),
    ('DIPLOMA',  'Diploma',                                          'DIPLOMA', 13),
    ('UG',       'Undergraduate degree (BA, BSc, BCom, BTech, BE)', 'UNDERGRADUATE', 14),
    ('PG',       'Postgraduate degree',                              'POSTGRADUATE', 15),
    ('OTHER',    'Other eligible courses',                           'OTHER', 16);

-- states: 28 states + 8 union territories + All India row (used by
-- nationwide schemes, stored as the word 'All India' in rules)
INSERT IGNORE INTO states (name, type) VALUES
    ('All India', 'ALL_INDIA'),
    ('Andaman and Nicobar Islands', 'UT'),
    ('Andhra Pradesh', 'STATE'),
    ('Arunachal Pradesh', 'STATE'),
    ('Assam', 'STATE'),
    ('Bihar', 'STATE'),
    ('Chandigarh', 'UT'),
    ('Chhattisgarh', 'STATE'),
    ('Dadra and Nagar Haveli and Daman and Diu', 'UT'),
    ('Delhi', 'UT'),
    ('Goa', 'STATE'),
    ('Gujarat', 'STATE'),
    ('Haryana', 'STATE'),
    ('Himachal Pradesh', 'STATE'),
    ('Jammu and Kashmir', 'UT'),
    ('Jharkhand', 'STATE'),
    ('Karnataka', 'STATE'),
    ('Kerala', 'STATE'),
    ('Ladakh', 'UT'),
    ('Lakshadweep', 'UT'),
    ('Madhya Pradesh', 'STATE'),
    ('Maharashtra', 'STATE'),
    ('Manipur', 'STATE'),
    ('Meghalaya', 'STATE'),
    ('Mizoram', 'STATE'),
    ('Nagaland', 'STATE'),
    ('Odisha', 'STATE'),
    ('Puducherry', 'UT'),
    ('Punjab', 'STATE'),
    ('Rajasthan', 'STATE'),
    ('Sikkim', 'STATE'),
    ('Tamil Nadu', 'STATE'),
    ('Telangana', 'STATE'),
    ('Tripura', 'STATE'),
    ('Uttar Pradesh', 'STATE'),
    ('Uttarakhand', 'STATE'),
    ('West Bengal', 'STATE');

-- =====================================================================
-- VERIFICATION QUERIES - run these to confirm everything worked
-- =====================================================================
SELECT 'education_levels' AS table_name, COUNT(*) AS rows_found FROM education_levels
UNION ALL
SELECT 'states', COUNT(*) FROM states
UNION ALL
SELECT 'scholarships', COUNT(*) FROM scholarships
UNION ALL
SELECT 'scholarship_levels', COUNT(*) FROM scholarship_levels
UNION ALL
SELECT 'scholarship_rules', COUNT(*) FROM scholarship_rules;

SELECT id, code, display_name, category FROM education_levels ORDER BY sort_order;

-- =====================================================================
-- End of schema.sql
-- scholarships table starts EMPTY by design - real, verified records
-- are added in Step 10 from official sources only.
-- =====================================================================
