package com.scholarship.finder.controller;

import org.springframework.cache.annotation.Cacheable;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.Map;

/**
 * METADATA API - the filter options shown on the Browse page.
 *
 * GET /api/meta
 */
@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class MetaController {

    private final JdbcTemplate jdbc;

    public MetaController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @GetMapping("/health")
    public Map<String, Object> health() {
        return Map.of("status", "ok");
    }

    @Cacheable("meta")
    @GetMapping("/meta")
    public Map<String, Object> meta() {
        Map<String, Object> response = new LinkedHashMap<>();

        response.put("levels", jdbc.queryForList("""
                SELECT id, code, display_name AS displayName, category,
                       sort_order AS sortOrder, stage
                FROM education_levels
                WHERE active = 1
                ORDER BY sort_order
                """));

        response.put("stages", jdbc.queryForList("""
                SELECT DISTINCT eligible_stage AS stage
                FROM scholarships
                WHERE eligible_stage IS NOT NULL
                ORDER BY eligible_stage
                """));

        response.put("providers", jdbc.queryForList("""
                SELECT id, name, provider_type AS providerType
                FROM providers
                ORDER BY name
                """));

        response.put("scholarshipTypes", jdbc.queryForList("""
                SELECT DISTINCT scholarship_type AS scholarshipType
                FROM scholarships
                WHERE scholarship_type IS NOT NULL AND scholarship_type <> ''
                ORDER BY scholarship_type
                """));

        response.put("categories", jdbc.queryForList("""
                SELECT id, name FROM categories ORDER BY id
                """));

        response.put("admissionRoutes", jdbc.queryForList("""
                SELECT id, code, name FROM admission_routes ORDER BY id
                """));

        response.put("applicationStatuses", jdbc.queryForList("""
                SELECT DISTINCT application_status AS applicationStatus
                FROM scholarships
                ORDER BY application_status
                """));

        response.put("verificationStatuses", jdbc.queryForList("""
                SELECT DISTINCT verification_status AS verificationStatus
                FROM scholarships
                ORDER BY verification_status
                """));

        response.put("officialSources", jdbc.queryForList("""
                SELECT source_code AS sourceCode, title, url, scope, caution
                FROM official_sources
                ORDER BY source_code
                """));

        response.put("counts", jdbc.queryForMap("""
                SELECT (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE') AS scholarships,
                       (SELECT COUNT(*) FROM providers)      AS providers,
                       (SELECT COUNT(*) FROM categories)     AS categories,
                       (SELECT COUNT(*) FROM official_sources) AS officialSources,
                       (SELECT COUNT(*) FROM scholarship_rules) AS rules,
                       (SELECT COUNT(*) FROM student_searches) AS searches
                """));

        return response;
    }
}
