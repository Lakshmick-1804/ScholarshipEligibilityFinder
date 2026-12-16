package com.scholarship.finder.service;

import com.scholarship.finder.config.SqlCaptureBypass;
import com.scholarship.finder.config.SqlCaptureContext;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class SqlQueryLogService {

    private static final Logger log = LoggerFactory.getLogger(SqlQueryLogService.class);
    private static final Pattern TABLE_PATTERN = Pattern.compile(
            "(?i)\\b(?:from|into|update|join|table|delete\\s+from)\\s+`?([a-zA-Z0-9_]+)`?");

    private final DataSource dataSource;
    private volatile Boolean tableReady;

    public SqlQueryLogService(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    public void record(String sql, boolean success, int rowsAffected, String errorMessage) {
        if (sql == null || sql.isBlank()) return;
        String normalized = sql.trim();
        if (shouldSkip(normalized)) return;
        if (SqlCaptureBypass.isBypassed()) return;
        if (!isTableReady()) return;

        SqlCaptureContext ctx = SqlCaptureContext.get();
        String page = ctx != null ? ctx.getPageName() : "scheduled/app";
        String action = ctx != null ? ctx.getActionName() : "Background/scheduled task";
        String endpoint = ctx != null ? ctx.getEndpoint() : null;
        String httpMethod = ctx != null ? ctx.getHttpMethod() : null;
        String op = detectOperation(normalized);
        String tables = detectTables(normalized);
        String err = sanitizeError(errorMessage);

        final String insert = "INSERT INTO sql_query_log " +
                "(executed_at, execution_status, operation_type, page_name, action_name, api_endpoint, http_method, controller_method, sql_statement, tables_affected, rows_affected, error_message) " +
                "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";

        boolean prev = SqlCaptureBypass.isBypassed();
        SqlCaptureBypass.set(true);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(insert)) {
            ps.setTimestamp(1, Timestamp.from(Instant.now()));
            ps.setString(2, success ? "SUCCESS" : "FAILURE");
            ps.setString(3, op);
            ps.setString(4, trimTo(page, 120));
            ps.setString(5, trimTo(action, 160));
            ps.setString(6, trimTo(endpoint, 255));
            ps.setString(7, trimTo(httpMethod, 10));
            ps.setString(8, null);
            ps.setString(9, normalized);
            ps.setString(10, trimTo(tables, 255));
            if (rowsAffected >= 0) ps.setInt(11, rowsAffected); else ps.setNull(11, java.sql.Types.INTEGER);
            ps.setString(12, trimTo(err, 500));
            ps.executeUpdate();
        } catch (Exception e) {
            // Fail-safe: never break application flow because logging failed.
            log.debug("SQL capture log insert skipped: {}", e.toString());
            tableReady = null; // recheck next time (table may have been created later)
        } finally {
            SqlCaptureBypass.set(prev);
        }
    }

    public List<Map<String, Object>> listRecent(int limit) {
        List<Map<String, Object>> out = new ArrayList<>();
        if (!isTableReady()) return out;
        int safeLimit = Math.max(1, Math.min(limit, 500));
        String sql = "SELECT id, executed_at, execution_status, operation_type, page_name, action_name, api_endpoint, http_method, sql_statement, tables_affected, rows_affected, error_message " +
                "FROM sql_query_log ORDER BY id DESC LIMIT " + safeLimit;
        boolean prev = SqlCaptureBypass.isBypassed();
        SqlCaptureBypass.set(true);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("id", rs.getLong("id"));
                row.put("executedAt", rs.getTimestamp("executed_at"));
                row.put("status", rs.getString("execution_status"));
                row.put("operationType", rs.getString("operation_type"));
                row.put("pageName", rs.getString("page_name"));
                row.put("actionName", rs.getString("action_name"));
                row.put("endpoint", rs.getString("api_endpoint"));
                row.put("httpMethod", rs.getString("http_method"));
                row.put("sql", rs.getString("sql_statement"));
                row.put("tablesAffected", rs.getString("tables_affected"));
                row.put("rowsAffected", rs.getObject("rows_affected"));
                row.put("errorMessage", rs.getString("error_message"));
                out.add(row);
            }
        } catch (Exception e) {
            log.warn("Failed to read sql_query_log: {}", e.toString());
        } finally {
            SqlCaptureBypass.set(prev);
        }
        return out;
    }

    public String exportCompleteSqlFile() {
        StringBuilder sb = new StringBuilder();
        sb.append(readSchemaHeader());
        sb.append("\n\n-- =============================================================\n");
        sb.append("-- CAPTURED WEBSITE SQL OPERATIONS (APP-ONLY, REDACTED/PARAMETERIZED)\n");
        sb.append("-- Generated at: ").append(Instant.now()).append(" UTC\n");
        sb.append("-- Note: Values are not logged; SQL is parameterized/redacted where applicable.\n");
        sb.append("-- Note: SUCCESS/FAILURE indicates execution outcome observed by the app.\n");
        sb.append("-- =============================================================\n\n");

        if (!isTableReady()) {
            sb.append("-- sql_query_log table not found. Run database/migrate_009_sql_query_log.sql on MySQL first.\n");
            return sb.toString();
        }

        String sql = "SELECT id, executed_at, execution_status, operation_type, page_name, action_name, api_endpoint, http_method, sql_statement, tables_affected, rows_affected, error_message " +
                "FROM sql_query_log ORDER BY id ASC";
        boolean prev = SqlCaptureBypass.isBypassed();
        SqlCaptureBypass.set(true);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            int count = 0;
            while (rs.next()) {
                count++;
                sb.append("-- [#").append(rs.getLong("id")).append("] ")
                        .append(rs.getTimestamp("executed_at"))
                        .append(" | ").append(rs.getString("execution_status"))
                        .append(" | ").append(rs.getString("operation_type"))
                        .append(" | page=").append(nullSafe(rs.getString("page_name")))
                        .append(" | action=").append(nullSafe(rs.getString("action_name")))
                        .append(" | endpoint=").append(nullSafe(rs.getString("http_method"))).append(" ").append(nullSafe(rs.getString("api_endpoint")))
                        .append(" | tables=").append(nullSafe(rs.getString("tables_affected")))
                        .append(" | rowsAffected=").append(rs.getObject("rows_affected") == null ? "n/a" : rs.getObject("rows_affected"));
                String err = rs.getString("error_message");
                if (err != null && !err.isBlank()) {
                    sb.append(" | error=").append(sanitizeError(err).replace('\n', ' ').replace('\r', ' '));
                }
                sb.append("\n");
                String stmt = rs.getString("sql_statement");
                stmt = stmt == null ? "" : stmt.trim();
                sb.append(stmt);
                if (!stmt.endsWith(";")) sb.append(";");
                sb.append("\n\n");
            }
            if (count == 0) {
                sb.append("-- No captured app SQL operations yet.\n");
            }
        } catch (Exception e) {
            sb.append("-- Failed to read sql_query_log: ").append(sanitizeError(e.getMessage())).append("\n");
        } finally {
            SqlCaptureBypass.set(prev);
        }
        return sb.toString();
    }

    private String readSchemaHeader() {
        try (InputStream is = new ClassPathResource("sql/complete_schema_header.sql").getInputStream()) {
            return new String(is.readAllBytes(), StandardCharsets.UTF_8);
        } catch (Exception e) {
            return "-- Schema header resource not found: " + sanitizeError(e.getMessage());
        }
    }

    private boolean isTableReady() {
        Boolean cached = tableReady;
        if (Boolean.TRUE.equals(cached)) return true;
        String check = "SELECT 1 FROM sql_query_log LIMIT 1";
        boolean prev = SqlCaptureBypass.isBypassed();
        SqlCaptureBypass.set(true);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(check)) {
            ps.executeQuery();
            tableReady = true;
            return true;
        } catch (Exception e) {
            tableReady = false;
            return false;
        } finally {
            SqlCaptureBypass.set(prev);
        }
    }

    private boolean shouldSkip(String sql) {
        String lower = sql.toLowerCase(Locale.ROOT);
        if (lower.contains("sql_query_log")) return true;
        if (lower.startsWith("set ") || lower.startsWith("/* ping */") || lower.equals("select 1")) return true;
        if (lower.contains("@@") || lower.contains("information_schema") || lower.contains("performance_schema")) return true;
        return false;
    }

    private String detectOperation(String sql) {
        String s = sql.trim().toLowerCase(Locale.ROOT);
        if (s.startsWith("select") || s.startsWith("with")) return "SELECT";
        if (s.startsWith("insert")) return "INSERT";
        if (s.startsWith("update")) return "UPDATE";
        if (s.startsWith("delete")) return "DELETE";
        return "OTHER";
    }

    private String detectTables(String sql) {
        List<String> found = new ArrayList<>();
        Matcher m = TABLE_PATTERN.matcher(sql);
        while (m.find()) {
            String t = m.group(1);
            if (t == null) continue;
            String tl = t.toLowerCase(Locale.ROOT);
            if (tl.equals("dual") || tl.equals("sql_query_log")) continue;
            if (!found.contains(tl)) found.add(tl);
        }
        return String.join(",", found);
    }

    private String sanitizeError(String msg) {
        if (msg == null) return null;
        String m = msg.replaceAll("\\s+", " ").trim();
        return m.length() > 500 ? m.substring(0, 500) : m;
    }

    private String trimTo(String s, int max) {
        if (s == null) return null;
        return s.length() <= max ? s : s.substring(0, max);
    }

    private String nullSafe(String s) { return s == null ? "" : s; }
}
