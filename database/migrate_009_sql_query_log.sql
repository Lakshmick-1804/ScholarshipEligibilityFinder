-- =============================================================
-- Migration 009: SQL query execution log (additive, MySQL only)
-- Purpose: store app-triggered SQL execution records for export.
-- Safe: creates a NEW table only. Does NOT modify existing data/tables.
-- Rollback: DROP TABLE IF EXISTS sql_query_log;
-- =============================================================

CREATE TABLE IF NOT EXISTS sql_query_log (
    id BIGINT NOT NULL AUTO_INCREMENT,
    executed_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    execution_status ENUM('SUCCESS','FAILURE') NOT NULL,
    operation_type VARCHAR(20) NOT NULL,
    page_name VARCHAR(120) DEFAULT NULL,
    action_name VARCHAR(160) DEFAULT NULL,
    api_endpoint VARCHAR(255) DEFAULT NULL,
    http_method VARCHAR(10) DEFAULT NULL,
    controller_method VARCHAR(180) DEFAULT NULL,
    sql_statement MEDIUMTEXT NOT NULL,
    tables_affected VARCHAR(255) DEFAULT NULL,
    rows_affected INT DEFAULT NULL,
    error_message VARCHAR(500) DEFAULT NULL,
    PRIMARY KEY (id),
    KEY idx_sql_query_log_executed_at (executed_at),
    KEY idx_sql_query_log_status (execution_status),
    KEY idx_sql_query_log_operation (operation_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
