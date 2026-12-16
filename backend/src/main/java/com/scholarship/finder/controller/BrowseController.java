package com.scholarship.finder.controller;

import com.scholarship.finder.model.Scholarship;
import com.scholarship.finder.repository.ScholarshipRepository;
import com.scholarship.finder.service.SqlActivityLogger;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * BROWSE / SEARCH API.
 *
 * GET /api/scholarships         -> filtered catalogue (SQL, paginated)
 * GET /api/scholarships/options -> lightweight list (id, name) for Compare dropdowns
 * GET /api/scholarships/{id}    -> full details for one record
 */
@RestController
@RequestMapping("/api/scholarships")
@CrossOrigin(origins = "*")
public class BrowseController {

    private final NamedParameterJdbcTemplate jdbc;
    private final ScholarshipRepository scholarshipRepository;
    private final SqlActivityLogger sqlActivityLogger;

    public BrowseController(NamedParameterJdbcTemplate jdbc,
                            ScholarshipRepository scholarshipRepository,
                            SqlActivityLogger sqlActivityLogger) {
        this.jdbc = jdbc;
        this.scholarshipRepository = scholarshipRepository;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    /**
     * Lightweight, cached list of active scholarships (id and name) used by
     * dropdowns on the Compare page without triggering multi-table joins.
     */
    @Cacheable("scholarshipOptions")
    @GetMapping("/options")
    public List<Map<String, Object>> options() {
        return jdbc.queryForList("""
                SELECT s.id, s.name, s.provider_name AS providerName
                FROM scholarships s
                WHERE s.status = 'ACTIVE'
                ORDER BY (s.provider_name = 'Reliance Foundation') DESC,
                         (s.application_status = 'OPEN') DESC,
                         s.id
                """, new MapSqlParameterSource());
    }

    /**
     * Returns a page of scholarship summaries.
     * Paginates scholarship IDs first, then resolves levels/categories only for
     * the returned page so there is no Cartesian join explosion.
     */
    @GetMapping
    public Map<String, Object> browse(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Integer levelId,
            @RequestParam(required = false) String governmentCategory,
            @RequestParam(required = false) String providerType,
            @RequestParam(required = false) String category,
            @RequestParam(required = false) String admissionRoute,
            @RequestParam(required = false) String applicationStatus,
            @RequestParam(required = false) String verificationStatus,
            @RequestParam(required = false) String stage,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "24") int size) {

        int safePage = Math.max(1, page);
        int safeSize = Math.min(100, Math.max(1, size));
        int offset = (safePage - 1) * safeSize;

        StringBuilder where = new StringBuilder(" WHERE s.status = 'ACTIVE' ");
        MapSqlParameterSource params = new MapSqlParameterSource();

        if (q != null && !q.isBlank()) {
            where.append(" AND (s.name LIKE :q OR s.provider_name LIKE :q) ");
            params.addValue("q", "%" + q.trim() + "%");
        }
        if (levelId != null) {
            where.append(" AND EXISTS (SELECT 1 FROM scholarship_levels sl2 ")
                 .append("WHERE sl2.scholarship_id = s.id AND sl2.education_level_id = :levelId) ");
            params.addValue("levelId", levelId);
        }
        if (governmentCategory != null && !governmentCategory.isBlank()) {
            where.append(" AND s.government_category = :governmentCategory ");
            params.addValue("governmentCategory", governmentCategory.trim().toUpperCase());
        }
        if (providerType != null && !providerType.isBlank()) {
            where.append(" AND s.provider_type = :providerType ");
            params.addValue("providerType", providerType.trim().toUpperCase());
        }
        if (category != null && !category.isBlank()) {
            where.append(" AND EXISTS (SELECT 1 FROM scholarship_categories sc2 ")
                 .append("JOIN categories c2 ON c2.id = sc2.category_id ")
                 .append("WHERE sc2.scholarship_id = s.id AND c2.name = :category) ");
            params.addValue("category", category.trim());
        }
        if (admissionRoute != null && !admissionRoute.isBlank()) {
            where.append(" AND EXISTS (SELECT 1 FROM scholarship_admission_routes sar2 ")
                 .append("JOIN admission_routes ar2 ON ar2.id = sar2.admission_route_id ")
                 .append("WHERE sar2.scholarship_id = s.id AND ar2.code = :admissionRoute) ");
            params.addValue("admissionRoute", admissionRoute.trim().toUpperCase());
        }
        if (applicationStatus != null && !applicationStatus.isBlank()) {
            where.append(" AND s.application_status = :applicationStatus ");
            params.addValue("applicationStatus", applicationStatus.trim().toUpperCase());
        }
        if (verificationStatus != null && !verificationStatus.isBlank()) {
            where.append(" AND s.verification_status = :verificationStatus ");
            params.addValue("verificationStatus", verificationStatus.trim().toUpperCase());
        }
        if (stage != null && !stage.isBlank()) {
            where.append(" AND s.eligible_stage = :stage ");
            params.addValue("stage", stage.trim().toUpperCase());
        }

        String select = """
                SELECT s.id, s.name, s.provider_name, s.provider_type,
                       s.government_category, s.scholarship_type,
                       s.application_status, s.application_deadline,
                       s.verification_status, s.last_verified_date,
                       s.eligible_class_text, s.eligible_stage, s.amount_text,
                       s.income_limit_text, s.logo_url, s.record_origin,
                       s.application_url, s.notification_url,
                       (SELECT GROUP_CONCAT(el.display_name ORDER BY el.sort_order SEPARATOR ', ')
                        FROM scholarship_levels sl
                        JOIN education_levels el ON el.id = sl.education_level_id
                        WHERE sl.scholarship_id = s.id) AS levels,
                       (SELECT GROUP_CONCAT(c.name ORDER BY c.name SEPARATOR ', ')
                        FROM scholarship_categories sc
                        JOIN categories c ON c.id = sc.category_id
                        WHERE sc.scholarship_id = s.id) AS categories
                FROM scholarships s
                """ + where + """
                 ORDER BY (s.provider_name = 'Reliance Foundation') DESC,
                          (s.application_status = 'OPEN') DESC,
                          s.id
                 LIMIT :limit OFFSET :offset
                """;

        params.addValue("limit", safeSize);
        params.addValue("offset", offset);

        List<Map<String, Object>> rows = jdbc.queryForList(select, params);

        String countSql = "SELECT COUNT(*) FROM scholarships s " + where;
        Long total = jdbc.queryForObject(countSql, params, Long.class);

        List<Map<String, Object>> items = new ArrayList<>(rows.size());
        for (Map<String, Object> row : rows) {
            items.add(toSummary(row));
        }

        Map<String, Object> response = new LinkedHashMap<>();
        response.put("items", items);
        response.put("total", total == null ? 0 : total);
        response.put("page", safePage);
        response.put("size", safeSize);
        response.put("totalPages", total == null ? 0 : (int) Math.ceil((double) total / safeSize));
        sqlActivityLogger.log("SELECT", "scholarships", null, "GET /api/scholarships",
                "SELECT s.*, GROUP_CONCAT(DISTINCT el.display_name), GROUP_CONCAT(DISTINCT c.name) FROM scholarships s LEFT JOIN ... WHERE s.status = 'ACTIVE' GROUP BY s.id LIMIT ? OFFSET ?",
                items.size());
        return response;
    }

    /**
     * Returns everything the details panel needs, including linked
     * categories, education levels and admission routes.
     */
    @GetMapping("/{id:\\d+}")
    @Transactional(readOnly = true)
    public Map<String, Object> details(@PathVariable Integer id) {
        Scholarship s = scholarshipRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Scholarship not found: " + id));
        sqlActivityLogger.log("SELECT", "scholarships", null, "GET /api/scholarships/" + id,
                "SELECT s.*, el.*, c.*, ar.*, r.* FROM scholarships s WHERE s.id = ?",
                1);

        Map<String, Object> response = new LinkedHashMap<>();
        response.put("id", s.getId());
        response.put("name", s.getName());
        response.put("providerName", s.getProviderName());
        response.put("providerType", s.getProviderType());
        response.put("providerId", s.getProviderId());
        response.put("governmentCategory", s.getGovernmentCategory());
        response.put("scholarshipType", s.getScholarshipType());
        response.put("logoUrl", s.getLogoUrl());
        response.put("description", s.getDescription());
        response.put("eligibilityText", s.getEligibilityText());
        response.put("courseEligibility", s.getCourseEligibility());
        response.put("benefitText", s.getBenefitText());
        response.put("amountText", s.getAmountText());
        response.put("amountMin", s.getAmountMin());
        response.put("amountMax", s.getAmountMax());
        response.put("incomeLimitText", s.getIncomeLimitText());
        response.put("incomeLimitValue", s.getIncomeLimitValue());
        response.put("marksLimitText", s.getMarksLimitText());
        response.put("marksMin", s.getMarksMin());
        response.put("admissionTypeText", s.getAdmissionTypeText());
        response.put("eligibleCategoryText", s.getEligibleCategoryText());
        response.put("genderCriteria", s.getGenderCriteria());
        response.put("eligibleClassText", s.getEligibleClassText());
        response.put("freshEntryClass", s.getFreshEntryClass());
        response.put("eligibleStage", s.getEligibleStage());
        response.put("renewalAvailable", s.getRenewalAvailable());
        response.put("applicationStatus", s.getApplicationStatus());
        response.put("applicationOpenDate", s.getApplicationOpenDate());
        response.put("applicationDeadline", s.getApplicationDeadline());
        response.put("academicYear", s.getAcademicYear());
        response.put("verificationStatus", s.getVerificationStatus());
        response.put("verificationNote", s.getVerificationNote());
        response.put("lastVerifiedDate", s.getLastVerifiedDate());
        response.put("sourceCode", s.getSourceCode());
        response.put("sourceNotes", s.getSourceNotes());
        response.put("recordOrigin", s.getRecordOrigin());
        response.put("requiredDocuments", s.getRequiredDocuments());
        response.put("applicationUrl", s.getApplicationUrl());
        response.put("infoUrl", s.getInfoUrl());
        response.put("notificationUrl", s.getNotificationUrl());

        response.put("levels", jdbc.queryForList("""
                SELECT el.display_name AS name, el.stage AS stage
                FROM scholarship_levels sl
                JOIN education_levels el ON el.id = sl.education_level_id
                WHERE sl.scholarship_id = :id
                ORDER BY el.sort_order
                """, Map.of("id", id)));

        response.put("categories", jdbc.queryForList("""
                SELECT c.name AS name
                FROM scholarship_categories sc
                JOIN categories c ON c.id = sc.category_id
                WHERE sc.scholarship_id = :id
                ORDER BY c.name
                """, Map.of("id", id)));

        response.put("admissionRoutes", jdbc.queryForList("""
                SELECT ar.code AS code, ar.name AS name
                FROM scholarship_admission_routes sar
                JOIN admission_routes ar ON ar.id = sar.admission_route_id
                WHERE sar.scholarship_id = :id
                ORDER BY ar.id
                """, Map.of("id", id)));

        if (s.getSourceCode() != null) {
            List<Map<String, Object>> sources = jdbc.queryForList("""
                    SELECT source_code, title, url, verify_note, scope, caution
                    FROM official_sources WHERE source_code = :code
                    """, Map.of("code", s.getSourceCode()));
            response.put("officialSource", sources.isEmpty() ? null : sources.get(0));
        } else {
            response.put("officialSource", null);
        }

        return response;
    }

    private Map<String, Object> toSummary(Map<String, Object> row) {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("id", row.get("id"));
        item.put("name", row.get("name"));
        item.put("providerName", row.get("provider_name"));
        item.put("providerType", row.get("provider_type"));
        item.put("governmentCategory", row.get("government_category"));
        item.put("scholarshipType", row.get("scholarship_type"));
        item.put("applicationStatus", row.get("application_status"));
        item.put("applicationDeadline", isoDate(row.get("application_deadline")));
        item.put("verificationStatus", row.get("verification_status"));
        item.put("lastVerifiedDate", isoDate(row.get("last_verified_date")));
        item.put("eligibleClassText", row.get("eligible_class_text"));
        item.put("eligibleStage", row.get("eligible_stage"));
        item.put("amountText", row.get("amount_text"));
        item.put("incomeLimitText", row.get("income_limit_text"));
        item.put("logoUrl", row.get("logo_url"));
        item.put("recordOrigin", row.get("record_origin"));
        item.put("applicationUrl", row.get("application_url"));
        item.put("notificationUrl", row.get("notification_url"));
        item.put("levels", row.get("levels"));
        item.put("categories", row.get("categories"));
        return item;
    }

    private Object isoDate(Object value) {
        if (value instanceof java.sql.Date date) {
            return date.toLocalDate().toString();
        }
        if (value instanceof java.sql.Timestamp timestamp) {
            return timestamp.toLocalDateTime().toLocalDate().toString();
        }
        if (value instanceof java.util.Date date) {
            return new java.sql.Date(date.getTime()).toLocalDate().toString();
        }
        return value;
    }
}
