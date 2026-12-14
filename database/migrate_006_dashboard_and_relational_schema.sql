-- =====================================================================
-- Migration 006: Personalized Student Dashboard & Complete Relational Schema
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- Preserves all existing tables, rows, triggers, and constraints.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Institutions table (referenced by Student/users profile)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS institutions (
    id INT NOT NULL AUTO_INCREMENT,
    name VARCHAR(180) NOT NULL,
    institution_type ENUM('GOVERNMENT','AIDED','PRIVATE','OTHER') NOT NULL DEFAULT 'OTHER',
    location VARCHAR(120) DEFAULT NULL,
    created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_institutions_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO institutions (name, institution_type, location) VALUES
    ('Government School / PU College', 'GOVERNMENT', 'Karnataka'),
    ('Government-Aided School / College', 'AIDED', 'Karnataka'),
    ('Government Polytechnic / ITI', 'GOVERNMENT', 'Karnataka'),
    ('BMS College of Engineering (BMSCE)', 'AIDED', 'Bengaluru, Karnataka'),
    ('University Visvesvaraya College of Engineering (UVCE)', 'GOVERNMENT', 'Bengaluru, Karnataka'),
    ('Other Recognised Institution', 'OTHER', 'India');

-- ---------------------------------------------------------------------
-- 2. Extend users table for Student Profile + Admin Role
-- ---------------------------------------------------------------------
ALTER TABLE users
    ADD COLUMN role ENUM('STUDENT','ADMIN') NOT NULL DEFAULT 'STUDENT' AFTER provider,
    ADD COLUMN phone VARCHAR(20) DEFAULT NULL AFTER role,
    ADD COLUMN education_level_id INT DEFAULT NULL AFTER phone,
    ADD COLUMN institution_id INT DEFAULT NULL AFTER education_level_id,
    ADD COLUMN course VARCHAR(120) DEFAULT NULL AFTER institution_id,
    ADD COLUMN current_class VARCHAR(60) DEFAULT NULL AFTER course,
    ADD COLUMN category VARCHAR(50) DEFAULT NULL AFTER current_class,
    ADD COLUMN state_name VARCHAR(80) DEFAULT NULL AFTER category,
    ADD CONSTRAINT fk_users_education_level
        FOREIGN KEY (education_level_id) REFERENCES education_levels(id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    ADD CONSTRAINT fk_users_institution
        FOREIGN KEY (institution_id) REFERENCES institutions(id)
        ON DELETE SET NULL ON UPDATE CASCADE;

-- ---------------------------------------------------------------------
-- 3. Required Documents + Many-to-Many Scholarship_Documents
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS required_documents (
    id INT NOT NULL AUTO_INCREMENT,
    document_name VARCHAR(120) NOT NULL,
    description VARCHAR(300) DEFAULT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_required_documents_name (document_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS scholarship_documents (
    scholarship_id INT NOT NULL,
    document_id INT NOT NULL,
    mandatory TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (scholarship_id, document_id),
    KEY idx_sd_document (document_id),
    CONSTRAINT fk_sd_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE,
    CONSTRAINT fk_sd_document
        FOREIGN KEY (document_id) REFERENCES required_documents(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO required_documents (document_name, description) VALUES
    ('Income Certificate', 'Valid family annual income certificate issued by a competent authority'),
    ('Caste / Category Certificate', 'Valid SC/ST/OBC/EWS/Minority certificate where applicable'),
    ('Previous Year Marksheet', 'Latest qualifying examination marks card or scorecard'),
    ('Admission / Bonafide Proof', 'Current year admission letter, fee receipt, or college bonafide certificate'),
    ('Bank Passbook Copy', 'Student bank account passbook for DBT scholarship transfer'),
    ('Disability Certificate', 'Official UDID / benchmark disability certificate where applicable'),
    ('Entrance Rank / Counselling Letter', 'KCET/DCET/JEE/NEET/CLAT rank card or seat allotment letter'),
    ('Worker Identity Certificate', 'Official Beedi/Cine/IOMC/LSDM worker ID where applicable');

-- Link normalized documents from existing scholarships.required_documents text
INSERT IGNORE INTO scholarship_documents (scholarship_id, document_id, mandatory)
SELECT s.id, d.id, 1
FROM scholarships s
JOIN required_documents d
  ON (d.document_name = 'Income Certificate' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%income%')
  OR (d.document_name = 'Caste / Category Certificate' AND (LOWER(COALESCE(s.required_documents, '')) LIKE '%caste%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%category%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%minority%'))
  OR (d.document_name = 'Previous Year Marksheet' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%mark%')
  OR (d.document_name = 'Admission / Bonafide Proof' AND (LOWER(COALESCE(s.required_documents, '')) LIKE '%admission%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%bonafide%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%fee%'))
  OR (d.document_name = 'Bank Passbook Copy' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%bank%')
  OR (d.document_name = 'Disability Certificate' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%disability%')
  OR (d.document_name = 'Entrance Rank / Counselling Letter' AND (LOWER(COALESCE(s.required_documents, '')) LIKE '%rank%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%counselling%'))
  OR (d.document_name = 'Worker Identity Certificate' AND LOWER(COALESCE(s.eligibility_text, '')) LIKE '%beedi%');

-- ---------------------------------------------------------------------
-- 4. Saved Scholarships (Many-to-Many: users <-> scholarships)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS saved_scholarships (
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    saved_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, scholarship_id),
    KEY idx_saved_scholarship (scholarship_id),
    CONSTRAINT fk_saved_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_saved_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 5. Eligibility Results (persisted per-student eligibility checks)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS eligibility_results (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    eligibility_status ENUM('ELIGIBLE','NEEDS_MORE_INFO','NOT_ELIGIBLE') NOT NULL,
    reason VARCHAR(500) NOT NULL,
    checked_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_er_user_checked (user_id, checked_at),
    KEY idx_er_scholarship (scholarship_id),
    CONSTRAINT fk_er_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_er_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 6. Scholarship Reminders (deadline tracking per student)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS scholarship_reminders (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    reminder_date DATE NOT NULL,
    reminder_status ENUM('PENDING','SENT','DISMISSED') NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_user_scholarship_reminder (user_id, scholarship_id),
    KEY idx_rem_date (reminder_date),
    CONSTRAINT fk_rem_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_rem_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 7. Views, Stored Function, and Stored Procedure
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_upcoming_deadlines AS
SELECT s.id,
       s.name,
       s.provider_name,
       s.government_category,
       s.application_status,
       s.application_deadline,
       DATEDIFF(s.application_deadline, CURDATE()) AS days_remaining,
       s.verification_status,
       s.application_url
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND s.application_deadline IS NOT NULL
  AND s.application_deadline >= CURDATE()
ORDER BY s.application_deadline ASC;

CREATE OR REPLACE VIEW v_category_scholarship_counts AS
SELECT c.id AS category_id,
       c.name AS category_name,
       c.description,
       COUNT(DISTINCT s.id) AS scholarship_count
FROM categories c
LEFT JOIN scholarship_categories sc ON sc.category_id = c.id
LEFT JOIN scholarships s ON s.id = sc.scholarship_id AND s.status = 'ACTIVE'
GROUP BY c.id, c.name, c.description
ORDER BY scholarship_count DESC, c.name ASC;

DROP FUNCTION IF EXISTS fn_days_until_deadline;
DROP PROCEDURE IF EXISTS sp_get_student_dashboard_summary;

DELIMITER $$

CREATE FUNCTION fn_days_until_deadline(p_deadline DATE)
RETURNS INT
DETERMINISTIC
NO SQL
BEGIN
    IF p_deadline IS NULL THEN
        RETURN NULL;
    END IF;
    RETURN DATEDIFF(p_deadline, CURDATE());
END$$

CREATE PROCEDURE sp_get_student_dashboard_summary(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE') AS total_scholarships,
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE' AND government_category = 'GOVERNMENT') AS government_scholarships,
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE' AND government_category = 'PRIVATE') AS private_scholarships,
        (SELECT COUNT(*) FROM saved_scholarships WHERE user_id = p_user_id) AS saved_scholarships,
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE' AND application_deadline IS NOT NULL AND application_deadline >= CURDATE()) AS upcoming_deadlines,
        (SELECT COUNT(*) FROM eligibility_results WHERE user_id = p_user_id) AS checks_recorded;
END$$

DELIMITER ;
