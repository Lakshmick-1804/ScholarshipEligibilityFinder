package com.scholarship.finder.controller;

import org.springframework.cache.annotation.Cacheable;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * ANALYTICS API.
 *
 * GET /api/analytics
 *
 * Every number on the Analytics page comes from a real SQL aggregate over
 * the live database. Nothing is hard-coded in the frontend.
 */
@RestController
@RequestMapping("/api/analytics")
@CrossOrigin(origins = "*")
public class AnalyticsController {

    private final JdbcTemplate jdbc;

    public AnalyticsController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Cacheable("analytics")
    @GetMapping
    public Map<String, Object> analytics() {
        Map<String, Object> response = new LinkedHashMap<>();

        Map<String, Object> summaryRow = jdbc.queryForMap("""
                SELECT COUNT(*)                                        AS scholarships,
                       COUNT(DISTINCT provider_name)                   AS providers,
                       COALESCE(SUM(government_category = 'GOVERNMENT'), 0) AS government,
                       COALESCE(SUM(government_category = 'PRIVATE'), 0)    AS private,
                       COALESCE(SUM(application_status = 'OPEN'), 0)        AS openNow,
                       COALESCE(SUM(verification_status = 'VERIFIED'), 0)   AS verified,
                       COALESCE(SUM(verification_status = 'TO_BE_REVERIFIED'), 0) AS toBeReverified,
                       COUNT(DISTINCT source_code)                     AS officialSources,
                       COALESCE(SUM(application_status = 'OPEN' AND (application_deadline IS NULL OR application_deadline >= CURDATE())), 0) AS openWithLiveDeadline,
                       COALESCE(SUM(application_status = 'OPEN' AND application_deadline IS NOT NULL AND application_deadline >= CURDATE()), 0) AS openWithDatedDeadline,
                       COUNT(amount_max)                               AS numericCount,
                       MIN(COALESCE(amount_min, amount_max))           AS minAmount,
                       MAX(amount_max)                                 AS maxAmount,
                       ROUND(AVG(amount_max), 0)                       AS avgMaxAmount
                FROM scholarships
                WHERE status = 'ACTIVE'
                """);

        Map<String, Object> totals = new LinkedHashMap<>();
        totals.put("scholarships", summaryRow.get("scholarships"));
        totals.put("providers", summaryRow.get("providers"));
        totals.put("government", summaryRow.get("government"));
        totals.put("private", summaryRow.get("private"));
        totals.put("openNow", summaryRow.get("openNow"));
        totals.put("verified", summaryRow.get("verified"));
        totals.put("toBeReverified", summaryRow.get("toBeReverified"));
        totals.put("officialSources", summaryRow.get("officialSources"));
        response.put("totals", totals);

        response.put("openWithLiveDeadline", summaryRow.get("openWithLiveDeadline"));
        response.put("openWithDatedDeadline", summaryRow.get("openWithDatedDeadline"));

        Map<String, Object> benefitStats = new LinkedHashMap<>();
        benefitStats.put("numericCount", summaryRow.get("numericCount"));
        benefitStats.put("minAmount", summaryRow.get("minAmount"));
        benefitStats.put("maxAmount", summaryRow.get("maxAmount"));
        benefitStats.put("avgMaxAmount", summaryRow.get("avgMaxAmount"));

        response.put("byLevel", jdbc.queryForList("""
                SELECT el.display_name AS levelName, el.stage AS stage,
                       COUNT(DISTINCT sl.scholarship_id) AS scholarshipCount
                FROM education_levels el
                LEFT JOIN scholarship_levels sl ON sl.education_level_id = el.id
                LEFT JOIN scholarships s ON s.id = sl.scholarship_id AND s.status = 'ACTIVE'
                WHERE el.active = 1
                GROUP BY el.id, el.display_name, el.stage, el.sort_order
                ORDER BY el.sort_order
                """));

        response.put("byStage", jdbc.queryForList("""
                SELECT COALESCE(eligible_stage, 'OTHER') AS stage,
                       COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY eligible_stage
                ORDER BY scholarshipCount DESC
                """));

        response.put("byProviderType", jdbc.queryForList("""
                SELECT provider_type AS providerType, COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY provider_type
                ORDER BY scholarshipCount DESC
                """));

        response.put("byGovernmentCategory", jdbc.queryForList("""
                SELECT COALESCE(government_category, 'NOT_CLASSIFIED') AS governmentCategory,
                       COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY government_category
                ORDER BY scholarshipCount DESC
                """));

        response.put("byApplicationStatus", jdbc.queryForList("""
                SELECT application_status AS applicationStatus, COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY application_status
                ORDER BY scholarshipCount DESC
                """));

        response.put("byVerificationStatus", jdbc.queryForList("""
                SELECT verification_status AS verificationStatus, COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY verification_status
                ORDER BY scholarshipCount DESC
                """));

        response.put("byScholarshipType", jdbc.queryForList("""
                SELECT COALESCE(scholarship_type, 'Not stated') AS scholarshipType,
                       COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY scholarship_type
                ORDER BY scholarshipCount DESC, scholarshipType
                LIMIT 12
                """));

        response.put("topProviders", jdbc.queryForList("""
                SELECT provider_name AS providerName, COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY provider_name
                HAVING COUNT(*) >= 1
                ORDER BY scholarshipCount DESC, provider_name
                LIMIT 10
                """));

        response.put("incomeBuckets", jdbc.queryForList("""
                SELECT CASE
                         WHEN income_limit_value IS NULL THEN 'Not stated'
                         WHEN income_limit_value <= 250000 THEN 'Up to 2.5 lakh'
                         WHEN income_limit_value <= 450000 THEN '2.5 - 4.5 lakh'
                         WHEN income_limit_value <= 800000 THEN '4.5 - 8 lakh'
                         WHEN income_limit_value <= 1500000 THEN '8 - 15 lakh'
                         ELSE 'Above 15 lakh'
                       END AS incomeBucket,
                       COUNT(*) AS scholarshipCount
                FROM scholarships
                WHERE status = 'ACTIVE'
                GROUP BY incomeBucket
                ORDER BY MIN(income_limit_value)
                """));

        List<Map<String, Object>> upcomingDeadlines = jdbc.queryForList("""
                SELECT id, name, provider_name AS providerName,
                       application_deadline AS applicationDeadline,
                       verification_status AS verificationStatus
                FROM scholarships
                WHERE status = 'ACTIVE'
                  AND application_status = 'OPEN'
                  AND application_deadline IS NOT NULL
                  AND application_deadline >= CURDATE()
                ORDER BY application_deadline
                LIMIT 8
                """);
        upcomingDeadlines.forEach(row ->
                row.put("applicationDeadline",
                        isoDate(row.get("applicationDeadline"))));
        response.put("upcomingDeadlines", upcomingDeadlines);

        List<Map<String, Object>> mostRecentVerification = jdbc.queryForList("""
                SELECT id, name, last_verified_date AS lastVerifiedDate,
                       verification_status AS verificationStatus
                FROM scholarships
                WHERE last_verified_date IS NOT NULL
                ORDER BY last_verified_date DESC
                LIMIT 8
                """);
        mostRecentVerification.forEach(row ->
                row.put("lastVerifiedDate",
                        isoDate(row.get("lastVerifiedDate"))));
        response.put("mostRecentVerification", mostRecentVerification);

        List<Map<String, Object>> coverage = jdbc.queryForList("""
                SELECT el.display_name AS levelName,
                       GROUP_CONCAT(DISTINCT s.name ORDER BY s.name SEPARATOR ' | ') AS scholarshipNames,
                       COUNT(DISTINCT s.id) AS scholarshipCount
                FROM education_levels el
                LEFT JOIN scholarship_levels sl ON sl.education_level_id = el.id
                LEFT JOIN scholarships s ON s.id = sl.scholarship_id AND s.status = 'ACTIVE'
                GROUP BY el.id, el.display_name, el.sort_order
                ORDER BY el.sort_order
                """);
        response.put("classCoverage", coverage);

        response.put("byCategory", jdbc.queryForList("""
                SELECT category_name AS categoryName,
                       scholarship_count AS scholarshipCount
                FROM v_category_scholarship_counts
                """));

        response.put("benefitStats", benefitStats);

        return response;
    }

    /** Return DATE values as plain yyyy-mm-dd so time zones cannot shift a day. */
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
