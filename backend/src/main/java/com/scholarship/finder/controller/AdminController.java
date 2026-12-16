package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlActivityLogger;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Role-protected Admin Management API (/api/admin/**).
 * Only users with role = 'ADMIN' can access these endpoints.
 */
@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private final SessionService sessionService;
    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final SqlActivityLogger sqlActivityLogger;

    public AdminController(SessionService sessionService,
                           JdbcTemplate jdbc,
                           NamedParameterJdbcTemplate namedJdbc) {
        this(sessionService, jdbc, namedJdbc, null);
    }

    @Autowired
    public AdminController(SessionService sessionService,
                           JdbcTemplate jdbc,
                           NamedParameterJdbcTemplate namedJdbc,
                           SqlActivityLogger sqlActivityLogger) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    private void logSql(String op, String table, Integer userId, String endpoint, String sql, int rows) {
        if (sqlActivityLogger != null) {
            sqlActivityLogger.log(op, table, userId, endpoint, sql, rows);
        }
    }

    @GetMapping("/overview")
    public Map<String, Object> overview(HttpServletRequest request) {
        User admin = requireAdmin(request);
        Map<String, Object> data = new LinkedHashMap<>();
        List<Map<String, Object>> scholarships = jdbc.queryForList("""
                SELECT id, name, provider_name AS providerName,
                       provider_type AS providerType,
                       government_category AS governmentCategory,
                       application_status AS applicationStatus,
                       application_deadline AS applicationDeadline,
                       verification_status AS verificationStatus,
                       verification_note AS verificationNote,
                       status,
                       income_limit_value AS incomeLimitValue,
                       amount_max AS amountMax,
                       application_url AS applicationUrl,
                       info_url AS infoUrl,
                       record_origin AS recordOrigin
                FROM scholarships
                ORDER BY id
                """);
        scholarships.forEach(row -> row.put("applicationDeadline", isoDate(row.get("applicationDeadline"))));
        data.put("scholarships", scholarships);
        data.put("providers", jdbc.queryForList(
                "SELECT id, name, provider_type AS providerType, website FROM providers ORDER BY name"));
        data.put("educationLevels", jdbc.queryForList(
                "SELECT id, code, display_name AS displayName FROM education_levels WHERE active = 1 ORDER BY sort_order"));
        data.put("categories", jdbc.queryForList(
                "SELECT id, name, description FROM categories ORDER BY name"));
        data.put("documents", jdbc.queryForList(
                "SELECT id, document_name AS documentName, description FROM required_documents ORDER BY document_name"));
        return data;
    }

    @PostMapping("/scholarships")
    @Transactional
    @CacheEvict(value = {"meta", "analytics", "scholarshipOptions"}, allEntries = true)
    public ResponseEntity<Map<String, Object>> createScholarship(@RequestBody Map<String, Object> body,
                                                                 HttpServletRequest request) {
        User admin = requireAdmin(request);
        String name = reqText(body.get("name"), "Scholarship name is required.");
        String providerName = reqText(body.get("providerName"), "Provider name is required.");
        String description = reqText(body.get("description"), "Description is required.");

        MapSqlParameterSource params = new MapSqlParameterSource()
                .addValue("name", name)
                .addValue("providerName", providerName)
                .addValue("providerType", optEnum(body.get("providerType"), "PRIVATE"))
                .addValue("governmentCategory", optEnum(body.get("governmentCategory"), "PRIVATE"))
                .addValue("description", description)
                .addValue("benefitText", trimOrNull(body.get("benefitText")))
                .addValue("amountMax", toIntOrNull(body.get("amountMax")))
                .addValue("incomeLimitValue", toIntOrNull(body.get("incomeLimitValue")))
                .addValue("applicationStatus", optEnum(body.get("applicationStatus"), "UNKNOWN"))
                .addValue("applicationDeadline", toDateOrNull(body.get("applicationDeadline")))
                .addValue("verificationStatus", optEnum(body.get("verificationStatus"), "TO_BE_REVERIFIED"))
                .addValue("verificationNote", trimOrNull(body.get("verificationNote")))
                .addValue("applicationUrl", trimOrNull(body.get("applicationUrl")))
                .addValue("infoUrl", trimOrNull(body.get("infoUrl")));

        try {
            int createdRows = namedJdbc.update("""
                    INSERT INTO scholarships (
                        name, provider_name, provider_type, government_category,
                        description, benefit_text, amount_max, income_limit_value,
                        application_status, application_deadline, verification_status,
                        verification_note, application_url, info_url, status, record_origin
                    ) VALUES (
                        :name, :providerName, :providerType, :governmentCategory,
                        :description, :benefitText, :amountMax, :incomeLimitValue,
                        :applicationStatus, :applicationDeadline, :verificationStatus,
                        :verificationNote, :applicationUrl, :infoUrl, 'ACTIVE', 'CURATED'
                    )
                    """, params);
            logSql("INSERT", "scholarships", admin.getId(), "POST /api/admin/scholarships",
                    "INSERT INTO scholarships (name, provider_name, provider_type, government_category, description, ...) VALUES (?, ?, ?, ?, ?, ...)",
                    createdRows);
        } catch (DataAccessException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, dbErrorMessage(ex));
        }

        return ResponseEntity.status(HttpStatus.CREATED)
                .body(Map.of("success", true, "message", "Scholarship created."));
    }

    @PutMapping("/scholarships/{id}")
    @Transactional
    @CacheEvict(value = {"meta", "analytics", "scholarshipOptions"}, allEntries = true)
    public ResponseEntity<Map<String, Object>> updateScholarship(@PathVariable int id,
                                                                 @RequestBody Map<String, Object> body,
                                                                 HttpServletRequest request) {
        User admin = requireAdmin(request);
        MapSqlParameterSource params = new MapSqlParameterSource()
                .addValue("id", id)
                .addValue("applicationStatus", optEnum(body.get("applicationStatus"), "UNKNOWN"))
                .addValue("applicationDeadline", toDateOrNull(body.get("applicationDeadline")))
                .addValue("verificationStatus", optEnum(body.get("verificationStatus"), "TO_BE_REVERIFIED"))
                .addValue("verificationNote", trimOrNull(body.get("verificationNote")))
                .addValue("hasApplicationUrl", body.containsKey("applicationUrl") ? 1 : 0)
                .addValue("applicationUrl", trimOrNull(body.get("applicationUrl")))
                .addValue("hasInfoUrl", body.containsKey("infoUrl") ? 1 : 0)
                .addValue("infoUrl", trimOrNull(body.get("infoUrl")))
                .addValue("hasIncomeLimitValue", body.containsKey("incomeLimitValue") ? 1 : 0)
                .addValue("incomeLimitValue", toIntOrNull(body.get("incomeLimitValue")))
                .addValue("hasAmountMax", body.containsKey("amountMax") ? 1 : 0)
                .addValue("amountMax", toIntOrNull(body.get("amountMax")))
                .addValue("hasStatus", body.containsKey("status") ? 1 : 0)
                .addValue("status", optEnum(body.get("status"), "ACTIVE"));

        int updated;
        try {
            updated = namedJdbc.update("""
                    UPDATE scholarships
                    SET application_status = :applicationStatus,
                        application_deadline = :applicationDeadline,
                        verification_status = :verificationStatus,
                        verification_note = :verificationNote,
                        application_url = CASE WHEN :hasApplicationUrl = 1 THEN :applicationUrl ELSE application_url END,
                        info_url = CASE WHEN :hasInfoUrl = 1 THEN :infoUrl ELSE info_url END,
                        income_limit_value = CASE WHEN :hasIncomeLimitValue = 1 THEN :incomeLimitValue ELSE income_limit_value END,
                        amount_max = CASE WHEN :hasAmountMax = 1 THEN :amountMax ELSE amount_max END,
                        status = CASE WHEN :hasStatus = 1 THEN :status ELSE status END
                    WHERE id = :id
                    """, params);
        } catch (DataAccessException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, dbErrorMessage(ex));
        }

        if (updated == 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Scholarship not found.");
        }
        logSql("UPDATE", "scholarships", admin.getId(), "PUT /api/admin/scholarships/" + id,
                "UPDATE scholarships SET application_status = ?, application_deadline = ?, verification_status = ?, verification_note = ? WHERE id = ?",
                updated);
        return ResponseEntity.ok(Map.of("success", true, "message", "Scholarship updated."));
    }

    @DeleteMapping("/scholarships/{id}")
    @Transactional
    @CacheEvict(value = {"meta", "analytics", "scholarshipOptions"}, allEntries = true)
    public ResponseEntity<Map<String, Object>> archiveScholarship(@PathVariable int id,
                                                                  HttpServletRequest request) {
        User admin = requireAdmin(request);
        int updated = jdbc.update(
                "UPDATE scholarships SET status = 'CLOSED', application_status = 'CLOSED' WHERE id = ?", id);
        if (updated == 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Scholarship not found.");
        }
        logSql("UPDATE", "scholarships", admin.getId(), "DELETE /api/admin/scholarships/" + id,
                "UPDATE scholarships SET status = 'CLOSED', application_status = 'CLOSED' WHERE id = ?",
                updated);
        return ResponseEntity.ok(Map.of("success", true, "message", "Scholarship archived safely (status = CLOSED)."));
    }

    @PostMapping("/providers")
    public ResponseEntity<Map<String, Object>> addProvider(@RequestBody Map<String, Object> body,
                                                           HttpServletRequest request) {
        User admin = requireAdmin(request);
        String name = reqText(body.get("name"), "Provider name is required.");
        int provRows = namedJdbc.update("""
                INSERT IGNORE INTO providers (name, provider_type, website)
                VALUES (:name, :providerType, :website)
                """, new MapSqlParameterSource()
                .addValue("name", name)
                .addValue("providerType", optEnum(body.get("providerType"), "PRIVATE"))
                .addValue("website", trimOrNull(body.get("website"))));
        logSql("INSERT", "providers", admin.getId(), "POST /api/admin/providers",
                "INSERT IGNORE INTO providers (name, provider_type, website) VALUES (?, ?, ?)", provRows);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(Map.of("success", true, "message", "Provider saved."));
    }

    @PostMapping("/rules")
    public ResponseEntity<Map<String, Object>> addRule(@RequestBody Map<String, Object> body,
                                                       HttpServletRequest request) {
        User admin = requireAdmin(request);
        int scholarshipId = toIntOrReq(body.get("scholarshipId"), "Valid scholarshipId is required.");
        String ruleType = optEnum(body.get("ruleType"), "OTHER");
        String operator = optEnum(body.get("operator"), "CUSTOM");
        String helpText = reqText(body.get("helpText"), "Rule description is required.");

        try {
            int ruleRows = namedJdbc.update("""
                    INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
                    VALUES (:scholarshipId, :ruleType, :operator, :valueText, :valueNum, :mandatory, :helpText)
                    """, new MapSqlParameterSource()
                    .addValue("scholarshipId", scholarshipId)
                    .addValue("ruleType", ruleType)
                    .addValue("operator", operator)
                    .addValue("valueText", trimOrNull(body.get("valueText")))
                    .addValue("valueNum", toIntOrNull(body.get("valueNum")))
                    .addValue("mandatory", 1)
                    .addValue("helpText", helpText));
            logSql("INSERT", "scholarship_rules", admin.getId(), "POST /api/admin/rules",
                    "INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text) VALUES (?, ?, ?, ?, ?, 1, ?)",
                    ruleRows);
        } catch (DataAccessException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, dbErrorMessage(ex));
        }
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(Map.of("success", true, "message", "Eligibility rule added."));
    }

    private User requireAdmin(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        User user = sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
        if (!"ADMIN".equalsIgnoreCase(user.getRole())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Admin role required for this operation.");
        }
        return user;
    }

    private String dbErrorMessage(DataAccessException ex) {
        Throwable root = ex.getMostSpecificCause();
        return (root != null && root.getMessage() != null && !root.getMessage().isBlank())
                ? root.getMessage()
                : "Database constraint validation failed.";
    }

    private Object isoDate(Object value) {
        if (value instanceof java.sql.Date date) return date.toLocalDate().toString();
        if (value instanceof java.sql.Timestamp ts) return ts.toLocalDateTime().toLocalDate().toString();
        if (value instanceof java.util.Date date) return new java.sql.Date(date.getTime()).toLocalDate().toString();
        return value;
    }

    private String reqText(Object val, String msg) {
        String s = trimOrNull(val);
        if (s == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, msg);
        return s;
    }

    private String trimOrNull(Object val) {
        if (val == null) return null;
        String s = val.toString().trim();
        return s.isEmpty() ? null : s;
    }

    private String optEnum(Object val, String def) {
        String s = trimOrNull(val);
        return s == null ? def : s.toUpperCase();
    }

    private Integer toIntOrNull(Object val) {
        String s = trimOrNull(val);
        if (s == null) return null;
        try {
            return Integer.parseInt(s);
        } catch (NumberFormatException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid numeric value: " + s);
        }
    }

    private int toIntOrReq(Object val, String msg) {
        Integer n = toIntOrNull(val);
        if (n == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, msg);
        return n;
    }

    private LocalDate toDateOrNull(Object val) {
        String s = trimOrNull(val);
        if (s == null) return null;
        try {
            return LocalDate.parse(s);
        } catch (DateTimeParseException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid date format (expected YYYY-MM-DD): " + s);
        }
    }
}
