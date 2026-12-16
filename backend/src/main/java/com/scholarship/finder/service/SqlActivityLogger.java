package com.scholarship.finder.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/**
 * Records application-triggered CRUD operations and safe parameterized SQL
 * templates into {@code sql_activity_log} so they can be inspected in MySQL
 * Workbench without enabling server-wide general_log or exposing secrets.
 */
@Service
public class SqlActivityLogger {

    private static final Logger log = LoggerFactory.getLogger(SqlActivityLogger.class);

    private final JdbcTemplate jdbc;

    public SqlActivityLogger(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void log(String operationType,
                    String targetTable,
                    Integer userId,
                    String endpoint,
                    String sqlTemplate,
                    int affectedRows) {
        try {
            jdbc.update("""
                    INSERT INTO sql_activity_log
                        (operation_type, target_table, user_id, endpoint, sql_template, affected_rows)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    normalizeOp(operationType),
                    truncate(targetTable, 64),
                    userId,
                    truncate(endpoint, 120),
                    truncate(sqlTemplate, 600),
                    Math.max(0, affectedRows));
        } catch (Exception ex) {
            log.debug("Could not write sql_activity_log entry: {}", ex.getMessage());
        }
    }

    private String normalizeOp(String op) {
        if (op == null) return "SELECT";
        String upper = op.trim().toUpperCase();
        return switch (upper) {
            case "INSERT", "UPDATE", "DELETE" -> upper;
            default -> "SELECT";
        };
    }

    private String truncate(String val, int max) {
        if (val == null) return "";
        String clean = val.replaceAll("\\s+", " ").trim();
        return clean.length() > max ? clean.substring(0, max - 3) + "..." : clean;
    }
}
