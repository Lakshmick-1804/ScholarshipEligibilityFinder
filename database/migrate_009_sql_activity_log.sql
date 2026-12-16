-- =====================================================================
-- Migration 009: Application-level SQL Activity Audit Log
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- Captures safe parameterized SQL templates and CRUD metadata from
-- Spring Boot operations. Never stores passwords, hashes, or tokens.
-- =====================================================================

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
