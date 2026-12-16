package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlActivityLogger;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Student profile and institution lookup endpoints.
 */
@RestController
@RequestMapping("/api")
public class ProfileController {

    private final SessionService sessionService;
    private final JdbcTemplate jdbc;
    private final NamedParameterJdbcTemplate namedJdbc;
    private final SqlActivityLogger sqlActivityLogger;

    public ProfileController(SessionService sessionService,
                             JdbcTemplate jdbc,
                             NamedParameterJdbcTemplate namedJdbc,
                             SqlActivityLogger sqlActivityLogger) {
        this.sessionService = sessionService;
        this.jdbc = jdbc;
        this.namedJdbc = namedJdbc;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    @Cacheable("institutions")
    @GetMapping("/institutions")
    public List<Map<String, Object>> institutions() {
        return jdbc.queryForList("""
                SELECT id, name, institution_type AS institutionType, location
                FROM institutions
                ORDER BY id
                """);
    }

    @GetMapping("/profile")
    public ResponseEntity<Map<String, Object>> getProfile(HttpServletRequest request) {
        User user = requireUser(request);
        List<Map<String, Object>> rows = namedJdbc.queryForList("""
                SELECT u.id,
                       u.full_name AS fullName,
                       u.email,
                       u.provider,
                       u.role,
                       u.phone,
                       u.education_level_id AS educationLevelId,
                       el.display_name AS educationLevelName,
                       u.institution_id AS institutionId,
                       i.name AS institutionName,
                       i.institution_type AS institutionType,
                       u.course,
                       u.current_class AS currentClass,
                       u.category,
                       u.state_name AS stateName,
                       u.created_at AS createdAt,
                       u.updated_at AS updatedAt
                FROM users u
                LEFT JOIN education_levels el ON el.id = u.education_level_id
                LEFT JOIN institutions i ON i.id = u.institution_id
                WHERE u.id = :userId
                """, new MapSqlParameterSource("userId", user.getId()));

        if (rows.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Student profile not found.");
        }
        sqlActivityLogger.log("SELECT", "users", user.getId(), "GET /api/profile",
                "SELECT u.*, el.display_name, i.name FROM users u LEFT JOIN education_levels el ON el.id = u.education_level_id LEFT JOIN institutions i ON i.id = u.institution_id WHERE u.id = ?",
                rows.size());
        return ResponseEntity.ok(rows.get(0));
    }

    @PutMapping("/profile")
    public ResponseEntity<Map<String, Object>> updateProfile(@RequestBody Map<String, Object> body,
                                                             HttpServletRequest request) {
        User user = requireUser(request);
        String fullName = trimOrNull(body.get("fullName"));
        if (fullName == null || fullName.length() < 2 || fullName.length() > 100) {
            return ResponseEntity.badRequest().body(Map.of(
                    "success", false,
                    "message", "Full name must be between 2 and 100 characters."));
        }

        Integer educationLevelId = toIntOrNull(body.get("educationLevelId"));
        Integer institutionId = toIntOrNull(body.get("institutionId"));

        MapSqlParameterSource params = new MapSqlParameterSource()
                .addValue("id", user.getId())
                .addValue("fullName", fullName)
                .addValue("phone", trimMax(body.get("phone"), 20))
                .addValue("educationLevelId", educationLevelId)
                .addValue("institutionId", institutionId)
                .addValue("course", trimMax(body.get("course"), 120))
                .addValue("currentClass", trimMax(body.get("currentClass"), 60))
                .addValue("category", trimMax(body.get("category"), 50))
                .addValue("stateName", trimMax(body.get("stateName"), 80));

        int updated = namedJdbc.update("""
                UPDATE users
                SET full_name = :fullName,
                    phone = :phone,
                    education_level_id = :educationLevelId,
                    institution_id = :institutionId,
                    course = :course,
                    current_class = :currentClass,
                    category = :category,
                    state_name = :stateName
                WHERE id = :id
                """, params);

        sqlActivityLogger.log("UPDATE", "users", user.getId(), "PUT /api/profile",
                "UPDATE users SET full_name = ?, phone = ?, education_level_id = ?, institution_id = ?, course = ?, current_class = ?, category = ?, state_name = ? WHERE id = ?",
                updated);

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("success", true);
        result.put("message", "Student profile updated.");
        result.put("profile", getProfile(request).getBody());
        return ResponseEntity.ok(result);
    }

    private User requireUser(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        return sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Please sign in first."));
    }

    private String trimOrNull(Object value) {
        if (value == null) return null;
        String text = value.toString().trim();
        return text.isEmpty() ? null : text;
    }

    private String trimMax(Object value, int maxLen) {
        String text = trimOrNull(value);
        if (text == null) return null;
        return text.length() > maxLen ? text.substring(0, maxLen) : text;
    }

    private Integer toIntOrNull(Object value) {
        if (value == null || value.toString().trim().isEmpty()) return null;
        try {
            return Integer.parseInt(value.toString().trim());
        } catch (NumberFormatException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid numeric id.");
        }
    }
}
