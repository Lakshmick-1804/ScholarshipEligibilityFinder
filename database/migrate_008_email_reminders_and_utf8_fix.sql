-- =====================================================================
-- Migration 008: Email Deadline Reminders, UTF-8 Repair & Performance Indexes
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- Safe and idempotent: preserves all existing tables, triggers, and user data.
-- =====================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;

-- 1. Email reminder delivery log & deduplication table
--    FK types match users.id (INT) and scholarships.id (INT).
--    uq_email_rem_dedup matches NotificationService.sendEmailWithDedup().
CREATE TABLE IF NOT EXISTS email_reminders (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    deadline_date DATE NOT NULL,
    reminder_type VARCHAR(16) NOT NULL,
    reminder_interval INT NOT NULL,
    recipient_email VARCHAR(100) NOT NULL,
    sent_status VARCHAR(20) NOT NULL DEFAULT 'PROCESSING',
    provider VARCHAR(30) DEFAULT NULL,
    attempt_count INT NOT NULL DEFAULT 1,
    error_message VARCHAR(500) DEFAULT NULL,
    sent_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_email_rem_dedup (user_id, scholarship_id, deadline_date, reminder_interval),
    KEY idx_email_rem_user_status (user_id, sent_status, created_at),
    KEY idx_email_rem_deadline (deadline_date, sent_status),
    CONSTRAINT fk_email_rem_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_email_rem_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 2. Close expired OPEN scholarships first so trg_scholarships_before_update
--    (from Migration 005) allows updating those rows without SQLSTATE '45000'.
UPDATE scholarships
SET application_status = 'CLOSED'
WHERE application_status = 'OPEN'
  AND application_deadline IS NOT NULL
  AND application_deadline < CURDATE();

-- 3. Repair verified UTF-8 mojibake ('ΓÇô' -> '–', 'Γé╣' -> '₹') and exact
--    known '?' currency-symbol corruptions without touching legitimate '?'.
UPDATE scholarships
SET
    name = REPLACE(REPLACE(name, 'ΓÇô', '–'), 'Γé╣', '₹'),
    admission_type_text = REPLACE(REPLACE(admission_type_text, 'ΓÇô', '–'), 'Γé╣', '₹'),
    description = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        description, 'ΓÇô', '–'), 'Γé╣', '₹'),
        'under ?15', 'under ₹15'),
        'below ?4,50,000', 'below ₹4,50,000'),
        'less than ?4.00', 'less than ₹4.00'),
    eligibility_text = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        eligibility_text, 'ΓÇô', '–'), 'Γé╣', '₹'),
        '< ?15', '< ₹15'),
        'below ?2.5', 'below ₹2.5'),
        'below ?4,50,000', 'below ₹4,50,000'),
        'less than ?4.00', 'less than ₹4.00'),
    course_eligibility = REPLACE(REPLACE(course_eligibility, 'ΓÇô', '–'), 'Γé╣', '₹'),
    benefit_text = REPLACE(REPLACE(REPLACE(
        benefit_text, 'ΓÇô', '–'), 'Γé╣', '₹'),
        'up to ?2 lakhs', 'up to ₹2 lakhs'),
    amount_text = REPLACE(REPLACE(amount_text, 'ΓÇô', '–'), 'Γé╣', '₹'),
    income_limit_text = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        income_limit_text, 'ΓÇô', '–'), 'Γé╣', '₹'),
        '< ?15', '< ₹15'),
        '< ?2.5', '< ₹2.5'),
        'below ?4,50,000', 'below ₹4,50,000'),
        'less than ?4.00', 'less than ₹4.00'),
    eligible_class_text = REPLACE(REPLACE(eligible_class_text, 'ΓÇô', '–'), 'Γé╣', '₹'),
    source_notes = REPLACE(REPLACE(source_notes, 'ΓÇô', '–'), 'Γé╣', '₹')
WHERE
    name LIKE '%ΓÇô%' OR name LIKE '%Γé╣%'
    OR admission_type_text LIKE '%ΓÇô%' OR admission_type_text LIKE '%Γé╣%'
    OR description LIKE '%ΓÇô%' OR description LIKE '%Γé╣%'
    OR description LIKE '%under ?15%' OR description LIKE '%below ?4,50,000%' OR description LIKE '%less than ?4.00%'
    OR eligibility_text LIKE '%ΓÇô%' OR eligibility_text LIKE '%Γé╣%'
    OR eligibility_text LIKE '%< ?15%' OR eligibility_text LIKE '%below ?2.5%' OR eligibility_text LIKE '%below ?4,50,000%' OR eligibility_text LIKE '%less than ?4.00%'
    OR course_eligibility LIKE '%ΓÇô%' OR course_eligibility LIKE '%Γé╣%'
    OR benefit_text LIKE '%ΓÇô%' OR benefit_text LIKE '%Γé╣%' OR benefit_text LIKE '%up to ?2 lakhs%'
    OR amount_text LIKE '%ΓÇô%' OR amount_text LIKE '%Γé╣%'
    OR income_limit_text LIKE '%ΓÇô%' OR income_limit_text LIKE '%Γé╣%'
    OR income_limit_text LIKE '%< ?15%' OR income_limit_text LIKE '%< ?2.5%' OR income_limit_text LIKE '%below ?4,50,000%' OR income_limit_text LIKE '%less than ?4.00%'
    OR eligible_class_text LIKE '%ΓÇô%' OR eligible_class_text LIKE '%Γé╣%'
    OR source_notes LIKE '%ΓÇô%' OR source_notes LIKE '%Γé╣%';

-- 4. Additional performance indexes (safe on MySQL 8.0 via conditional procedure)
DROP PROCEDURE IF EXISTS sp_add_index_if_missing;
DELIMITER $$
CREATE PROCEDURE sp_add_index_if_missing(
    IN p_table VARCHAR(64),
    IN p_index VARCHAR(64),
    IN p_cols VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = p_table
          AND index_name = p_index
    ) THEN
        SET @ddl = CONCAT('CREATE INDEX ', p_index, ' ON ', p_table, ' (', p_cols, ')');
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$
DELIMITER ;

CALL sp_add_index_if_missing('saved_scholarships', 'idx_saved_user_saved_at', 'user_id, saved_at');
CALL sp_add_index_if_missing('scholarships', 'idx_scholarships_status_app_deadline', 'status, application_status, application_deadline');
CALL sp_add_index_if_missing('scholarship_rules', 'idx_rules_scholarship_type', 'scholarship_id, rule_type');

DROP PROCEDURE IF EXISTS sp_add_index_if_missing;
