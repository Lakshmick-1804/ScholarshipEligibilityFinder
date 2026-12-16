package com.scholarship.finder.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Idempotently ensures the email_reminders table, UTF-8 text repairs, and
 * performance indexes exist in the target MySQL database on startup.
 *
 * <p>Preserves all existing tables and rows and respects database triggers
 * such as {@code trg_scholarships_before_update}.</p>
 */
@Service
public class SchemaMaintenanceService {

    private static final Logger log = LoggerFactory.getLogger(SchemaMaintenanceService.class);

    private final JdbcTemplate jdbc;
    private final boolean autoEnsure;

    public SchemaMaintenanceService(JdbcTemplate jdbc,
                                    @Value("${app.schema.auto-ensure:true}") boolean autoEnsure) {
        this.jdbc = jdbc;
        this.autoEnsure = autoEnsure;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void ensureSchemaAndEncoding() {
        if (!autoEnsure) {
            return;
        }
        try {
            ensureEmailRemindersTable();
        } catch (Exception ex) {
            log.warn("Could not ensure email_reminders table: {}", ex.getMessage());
        }

        try {
            ensureSqlActivityLogTable();
        } catch (Exception ex) {
            log.warn("Could not ensure sql_activity_log table: {}", ex.getMessage());
        }

        try {
            int closed = closeExpiredOpenScholarships();
            if (closed > 0) {
                log.info("Closed {} expired OPEN scholarship(s) whose deadline had passed.", closed);
            }
            int repaired = repairScholarshipMojibake();
            if (repaired > 0) {
                log.info("Repaired UTF-8 text encoding in {} scholarship row(s).", repaired);
            }
        } catch (Exception ex) {
            log.warn("UTF-8 repair step skipped or failed: {}", ex.getMessage());
        }

        try {
            ensureIndex("saved_scholarships", "idx_saved_user_saved_at", "user_id, saved_at");
            ensureIndex("scholarships", "idx_scholarships_status_app_deadline",
                    "status, application_status, application_deadline");
            ensureIndex("scholarship_rules", "idx_rules_scholarship_type", "scholarship_id, rule_type");
        } catch (Exception ex) {
            log.warn("Index check skipped or failed: {}", ex.getMessage());
        }
    }

    private void ensureSqlActivityLogTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS sql_activity_log (
                    id BIGINT NOT NULL AUTO_INCREMENT,
                    operation_type ENUM('SELECT','INSERT','UPDATE','DELETE') NOT NULL,
                    target_table VARCHAR(64) NOT NULL,
                    user_id INT DEFAULT NULL,
                    endpoint VARCHAR(120) NOT NULL,
                    sql_template VARCHAR(600) NOT NULL,
                    affected_rows INT NOT NULL DEFAULT 0,
                    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    PRIMARY KEY (id),
                    KEY idx_sql_act_created (created_at, operation_type),
                    KEY idx_sql_act_user (user_id, created_at),
                    CONSTRAINT fk_sql_act_user
                        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
                """);
    }

    private void ensureEmailRemindersTable() {
        jdbc.execute("""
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
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
                """);
    }

    /**
     * Marks scholarships whose application_deadline is before CURDATE() as CLOSED
     * when they are still flagged OPEN, satisfying trg_scholarships_before_update
     * before running text repairs.
     */
    int closeExpiredOpenScholarships() {
        return jdbc.update("""
                UPDATE scholarships
                SET application_status = 'CLOSED'
                WHERE application_status = 'OPEN'
                  AND application_deadline IS NOT NULL
                  AND application_deadline < CURDATE()
                """);
    }

    int repairScholarshipMojibake() {
        return jdbc.update("""
                UPDATE scholarships
                SET
                    application_status = CASE
                        WHEN application_status = 'OPEN'
                             AND application_deadline IS NOT NULL
                             AND application_deadline < CURDATE()
                        THEN 'CLOSED'
                        ELSE application_status
                    END,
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
                    OR source_notes LIKE '%ΓÇô%' OR source_notes LIKE '%Γé╣%'
                """);
    }

    private void ensureIndex(String tableName, String indexName, String columns) {
        Integer count = jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM information_schema.statistics
                WHERE table_schema = DATABASE()
                  AND table_name = ?
                  AND index_name = ?
                """, Integer.class, tableName, indexName);
        if (count == null || count == 0) {
            jdbc.execute("CREATE INDEX " + indexName + " ON " + tableName + " (" + columns + ")");
        }
    }
}
