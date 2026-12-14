-- =====================================================================
-- Scholarship Eligibility Finder — SQL query collection
-- Database: scholarship_db (MySQL 8.0)
--
-- Every query below runs against the real project schema. They are
-- grouped by the DBMS concept they demonstrate (joins, aggregates,
-- subqueries, views, data-quality checks, transactions).
--
-- How to run:
--   mysql --defaults-extra-file=<creds.cnf> scholarship_db
--   mysql> source database/queries.sql;
-- =====================================================================

USE scholarship_db;


-- =====================================================================
-- 1. BASIC SELECT + FILTER + ORDER BY
-- =====================================================================

-- Q1. The whole active catalogue, newest-friendly order.
--     Reliance Foundation is pinned first for the demo.
SELECT id,
       name,
       provider_name,
       government_category,
       scholarship_type,
       application_status,
       application_deadline,
       verification_status
FROM scholarships
WHERE status = 'ACTIVE'
ORDER BY (provider_name = 'Reliance Foundation') DESC,
         (application_status = 'OPEN') DESC,
         id;


-- Q2. How many records are in each verification state?
--     This is why the project never claims every imported row is verified.
SELECT verification_status,
       COUNT(*) AS total
FROM scholarships
WHERE status = 'ACTIVE'
GROUP BY verification_status
ORDER BY total DESC;


-- =====================================================================
-- 2. JOINS (INNER JOIN, LEFT JOIN, many-to-many)
-- =====================================================================

-- Q3. Each scholarship with its provider master row and official source.
--     LEFT JOIN keeps scholarships that have no provider/source yet.
SELECT s.id,
       s.name,
       s.provider_name        AS provider_display_text,
       p.name                 AS provider_master_name,
       src.title              AS official_source_title,
       src.url                AS official_source_url
FROM scholarships s
LEFT JOIN providers       p   ON p.id = s.provider_id
LEFT JOIN official_sources src ON src.source_code = s.source_code
WHERE s.status = 'ACTIVE'
ORDER BY s.id;


-- Q4. Many-to-many: every scholarship with all of its education levels.
--     GROUP_CONCAT folds many rows into one readable cell.
SELECT s.id,
       s.name,
       GROUP_CONCAT(el.display_name ORDER BY el.sort_order SEPARATOR ', ') AS levels
FROM scholarships s
JOIN scholarship_levels sl ON sl.scholarship_id = s.id
JOIN education_levels   el ON el.id = sl.education_level_id
WHERE s.status = 'ACTIVE'
GROUP BY s.id, s.name
ORDER BY s.id;


-- Q5. Many-to-many: categories allowed by each scholarship.
SELECT s.id,
       s.name,
       GROUP_CONCAT(c.name ORDER BY c.name SEPARATOR ', ') AS categories
FROM scholarships s
JOIN scholarship_categories sc ON sc.scholarship_id = s.id
JOIN categories             c  ON c.id = sc.category_id
WHERE s.status = 'ACTIVE'
GROUP BY s.id, s.name
ORDER BY s.id;


-- Q6. Many-to-many: admission routes linked to each scholarship.
--     This is the table that keeps KCET and DCET separate.
SELECT s.id,
       s.name,
       GROUP_CONCAT(ar.code ORDER BY ar.id SEPARATOR ', ') AS routes
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes            ar  ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE'
GROUP BY s.id, s.name
ORDER BY s.id;


-- Q7. Full matching metadata for one scholarship (id = 1, Reliance).
--     One-to-many: a scholarship has many rule rows.
SELECT s.id,
       s.name,
       r.rule_type,
       r.operator,
       r.value_text,
       r.value_num,
       r.mandatory,
       r.help_text
FROM scholarships s
JOIN scholarship_rules r ON r.scholarship_id = s.id
WHERE s.id = 1
ORDER BY r.rule_type, r.id;


-- =====================================================================
-- 3. EXISTS / NOT EXISTS SUBQUERIES
-- =====================================================================

-- Q8. Class 9 scholarships that are open to OBC students.
--     The subquery checks the many-to-many category link without
--     multiplying the result rows.
SELECT DISTINCT s.id,
       s.name,
       s.application_status,
       s.verification_status
FROM scholarships s
JOIN scholarship_levels sl ON sl.scholarship_id = s.id
JOIN education_levels   el ON el.id = sl.education_level_id
WHERE s.status = 'ACTIVE'
  AND el.code = 'CLASS_9'
  AND (
        NOT EXISTS (
            SELECT 1 FROM scholarship_categories sc
            WHERE sc.scholarship_id = s.id
        )
        OR EXISTS (
            SELECT 1
            FROM scholarship_categories sc
            JOIN categories c ON c.id = sc.category_id
            WHERE sc.scholarship_id = s.id AND c.name = 'OBC'
        )
      )
ORDER BY s.id;


-- Q9. Which scholarships explicitly accept the KCET route?
SELECT DISTINCT s.id, s.name, s.application_status
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes            ar  ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE'
  AND ar.code = 'KCET'
ORDER BY s.id;


-- Q10. Same, for DCET. Compare with Q9 — the lists must not be assumed equal.
SELECT DISTINCT s.id, s.name, s.application_status
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes            ar  ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE'
  AND ar.code = 'DCET'
ORDER BY s.id;


-- Q11. Data-quality check: active scholarships with no education level.
--      NOT EXISTS is used so the result is empty when the data is healthy.
SELECT s.id, s.name
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND NOT EXISTS (
      SELECT 1 FROM scholarship_levels sl
      WHERE sl.scholarship_id = s.id
  )
ORDER BY s.id;


-- Q12. Scholarships with an income ceiling at or below ₹2,50,000.
SELECT s.id, s.name, s.income_limit_value, s.income_limit_text
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND EXISTS (
      SELECT 1 FROM scholarship_rules r
      WHERE r.scholarship_id = s.id
        AND r.rule_type = 'INCOME'
        AND r.value_num <= 250000
  )
ORDER BY s.income_limit_value, s.id;


-- =====================================================================
-- 4. AGGREGATES + GROUP BY + CASE
-- =====================================================================

-- Q13. Scholarships per education level (LEFT JOIN keeps levels with zero).
SELECT el.display_name,
       el.stage,
       COUNT(DISTINCT sl.scholarship_id) AS scholarship_count
FROM education_levels el
LEFT JOIN scholarship_levels sl ON sl.education_level_id = el.id
LEFT JOIN scholarships s
       ON s.id = sl.scholarship_id AND s.status = 'ACTIVE'
WHERE el.active = 1
GROUP BY el.id, el.display_name, el.stage, el.sort_order
ORDER BY el.sort_order;


-- Q14. Government vs private count.
SELECT government_category, COUNT(*) AS total
FROM scholarships
WHERE status = 'ACTIVE'
GROUP BY government_category
ORDER BY total DESC;


-- Q15. Provider types.
SELECT provider_type, COUNT(*) AS total
FROM scholarships
WHERE status = 'ACTIVE'
GROUP BY provider_type
ORDER BY total DESC;


-- Q16. Top providers with more than one scheme.
SELECT provider_name, COUNT(*) AS schemes
FROM scholarships
WHERE status = 'ACTIVE'
GROUP BY provider_name
HAVING COUNT(*) > 1
ORDER BY schemes DESC, provider_name;


-- Q17. Income-limit buckets with CASE.
SELECT CASE
         WHEN income_limit_value IS NULL THEN 'Not stated'
         WHEN income_limit_value <= 250000 THEN 'Up to 2.5 lakh'
         WHEN income_limit_value <= 450000 THEN '2.5 - 4.5 lakh'
         WHEN income_limit_value <= 800000 THEN '4.5 - 8 lakh'
         WHEN income_limit_value <= 1500000 THEN '8 - 15 lakh'
         ELSE 'Above 15 lakh'
       END AS income_bucket,
       COUNT(*) AS schemes
FROM scholarships
WHERE status = 'ACTIVE'
GROUP BY income_bucket
ORDER BY MIN(income_limit_value);


-- Q18. Rule counts by type (useful to audit the matching engine).
SELECT rule_type,
       COUNT(*) AS rules,
       SUM(mandatory) AS mandatory_rules
FROM scholarship_rules
GROUP BY rule_type
ORDER BY rules DESC;


-- Q19. Open schemes with a real future deadline.
SELECT id, name, application_deadline, verification_status
FROM scholarships
WHERE status = 'ACTIVE'
  AND application_status = 'OPEN'
  AND application_deadline IS NOT NULL
  AND application_deadline >= CURDATE()
ORDER BY application_deadline;


-- Q20. Import provenance: curated vs workbook imports.
SELECT record_origin, verification_status, COUNT(*) AS records
FROM scholarships
GROUP BY record_origin, verification_status
ORDER BY record_origin, verification_status;


-- =====================================================================
-- 5. VIEWS
-- =====================================================================

-- Q21. Use the overview view (already created by migrate_002).
SELECT id, name, provider_name, government_category,
       application_status, verification_status, levels, categories
FROM v_scholarship_overview
ORDER BY id
LIMIT 10;


-- Q22. Use the active-applications view.
SELECT id, name, application_open_date, application_deadline,
       verification_status, last_verified_date
FROM v_active_applications
ORDER BY application_deadline;


-- Q23. Re-create the views (idempotent documentation).
CREATE OR REPLACE VIEW v_scholarship_overview AS
SELECT s.id,
       s.name,
       s.provider_name,
       p.name AS provider_master_name,
       s.government_category,
       s.scholarship_type,
       s.application_status,
       s.application_deadline,
       s.verification_status,
       s.last_verified_date,
       s.income_limit_value,
       s.amount_max,
       s.record_origin,
       GROUP_CONCAT(DISTINCT el.display_name ORDER BY el.sort_order SEPARATOR ', ') AS levels,
       GROUP_CONCAT(DISTINCT c.name ORDER BY c.name SEPARATOR ', ') AS categories
FROM scholarships s
LEFT JOIN providers p              ON p.id = s.provider_id
LEFT JOIN scholarship_levels sl    ON sl.scholarship_id = s.id
LEFT JOIN education_levels el      ON el.id = sl.education_level_id
LEFT JOIN scholarship_categories sc ON sc.scholarship_id = s.id
LEFT JOIN categories c             ON c.id = sc.category_id
GROUP BY s.id, s.name, s.provider_name, p.name, s.government_category,
         s.scholarship_type, s.application_status, s.application_deadline,
         s.verification_status, s.last_verified_date, s.income_limit_value,
         s.amount_max, s.record_origin;

CREATE OR REPLACE VIEW v_active_applications AS
SELECT id, name, provider_name, application_open_date,
       application_deadline, verification_status, last_verified_date
FROM scholarships
WHERE status = 'ACTIVE'
  AND application_status = 'OPEN';


-- =====================================================================
-- 6. SEARCH HISTORY (PRIVACY-SAFE AGGREGATES)
-- =====================================================================

-- Q24. Aggregate search demand by education level.
--      No name, email, Aadhaar, bank detail or document is stored here.
SELECT el.display_name,
       COUNT(*)                    AS searches,
       ROUND(AVG(ss.result_count), 1) AS avg_results
FROM student_searches ss
JOIN education_levels el ON el.id = ss.education_level_id
GROUP BY el.id, el.display_name, el.sort_order
ORDER BY searches DESC, el.sort_order;


-- Q25. How often each admission route is searched.
SELECT admission_route, COUNT(*) AS searches
FROM student_searches
GROUP BY admission_route
ORDER BY searches DESC;


-- Q26. Searches that returned zero records (catalogue gaps to investigate).
SELECT education_level_id, class_or_year, state_name, category,
       COUNT(*) AS zero_result_searches
FROM student_searches
WHERE result_count = 0
GROUP BY education_level_id, class_or_year, state_name, category
ORDER BY zero_result_searches DESC;


-- =====================================================================
-- 7. TRANSACTION + WRITE EXAMPLES (read-only collection)
-- =====================================================================
--
-- This file is safe to execute against the live demo database. The write
-- examples below are intentionally commented out, because running a query
-- collection must never change a scholarship's verification state.
--
-- Q27. Example only: after a human checks an imported record, a maintainer
--      could mark it re-verified. Change the id, run inside a transaction,
--      inspect the row, then COMMIT or ROLLBACK.
--
-- START TRANSACTION;
-- UPDATE scholarships
-- SET verification_status = 'VERIFIED',
--     last_verified_date  = CURDATE(),
--     verification_note   = 'Checked against the official page by project maintainer.'
-- WHERE id = 80
--   AND record_origin <> 'CURATED';
--
-- SELECT id, name, verification_status, last_verified_date
-- FROM scholarships
-- WHERE id = 80;
--
-- ROLLBACK;   -- use COMMIT only after a real human check
--
-- Q28. Example only: set each row's last_verified_date to the latest date
--      for its provider. MySQL does not allow updating the same table that
--      appears directly in a subquery, so a derived table is used.
--
-- START TRANSACTION;
-- UPDATE scholarships s
-- JOIN (
--     SELECT provider_name, MAX(last_verified_date) AS max_date
--     FROM scholarships
--     GROUP BY provider_name
-- ) latest ON latest.provider_name = s.provider_name
-- SET s.last_verified_date = latest.max_date;
--
-- ROLLBACK;   -- demonstration only; do not commit unless intended

-- =====================================================================
-- 8. INDEX + EXPLAIN EVIDENCE
-- =====================================================================

-- Q29. Show the indexes created by the schema.
SHOW INDEX FROM scholarships;

-- Q30. Check how MySQL executes the level filter used by the Browse API.
EXPLAIN ANALYZE
SELECT DISTINCT s.id, s.name
FROM scholarships s
JOIN scholarship_levels sl ON sl.scholarship_id = s.id
WHERE s.status = 'ACTIVE'
  AND sl.education_level_id = 14;


-- =====================================================================
-- 9. SCHEMA / CONSTRAINT INVENTORY (for the report appendix)
-- =====================================================================

-- Q31. Tables in the database.
SELECT TABLE_NAME, TABLE_TYPE
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'scholarship_db'
ORDER BY TABLE_TYPE, TABLE_NAME;

-- Q32. All declared foreign keys.
SELECT TABLE_NAME,
       CONSTRAINT_NAME,
       COLUMN_NAME,
       REFERENCED_TABLE_NAME,
       REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'scholarship_db'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Q33. ENUM + CHECK-style constraints live in COLUMN_TYPE.
SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'scholarship_db'
  AND DATA_TYPE = 'enum'
ORDER BY TABLE_NAME, COLUMN_NAME;


-- =====================================================================
-- 10. RELATIONAL ALGEBRA SET OPERATIONS (Unit 3: UNION, INTERSECT, EXCEPT)
-- =====================================================================
-- Note: MySQL 8.0.31+ supports UNION, INTERSECT, and EXCEPT natively.

-- Q34. UNION (∪): Active scholarships accepting EITHER KCET OR DCET.
--      UNION removes duplicates automatically.
SELECT s.id, s.name, s.application_status
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes ar ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE' AND ar.code = 'KCET'
UNION
SELECT s.id, s.name, s.application_status
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes ar ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE' AND ar.code = 'DCET'
ORDER BY id;

-- Q35. INTERSECT (∩): Active scholarships that BOTH support UG level
--      AND belong to the GOVERNMENT category.
SELECT s.id, s.name
FROM scholarships s
JOIN scholarship_levels sl ON sl.scholarship_id = s.id
JOIN education_levels el ON el.id = sl.education_level_id
WHERE s.status = 'ACTIVE' AND el.code = 'UG'
INTERSECT
SELECT s.id, s.name
FROM scholarships s
WHERE s.status = 'ACTIVE' AND s.government_category = 'GOVERNMENT'
ORDER BY id;

-- Q36. EXCEPT (−): Active scholarships accepting KCET EXCEPT those
--      that also accept DCET (keeps KCET-only degree schemes).
SELECT s.id, s.name
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes ar ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE' AND ar.code = 'KCET'
EXCEPT
SELECT s.id, s.name
FROM scholarships s
JOIN scholarship_admission_routes sar ON sar.scholarship_id = s.id
JOIN admission_routes ar ON ar.id = sar.admission_route_id
WHERE s.status = 'ACTIVE' AND ar.code = 'DCET'
ORDER BY id;


-- =====================================================================
-- 11. ASSERTIONS (CHECK CONSTRAINTS) & TRIGGERS INVENTORY (Unit 2)
-- =====================================================================

-- Q37. Inspect all enforced CHECK constraints (row-level SQL assertions).
SELECT CONSTRAINT_NAME, CHECK_CLAUSE
FROM information_schema.CHECK_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = DATABASE()
ORDER BY CONSTRAINT_NAME;

-- Q38. Inspect all active triggers in the current database.
SELECT TRIGGER_NAME,
       EVENT_MANIPULATION,
       EVENT_OBJECT_TABLE,
       ACTION_TIMING
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = DATABASE()
ORDER BY EVENT_OBJECT_TABLE, ACTION_TIMING, EVENT_MANIPULATION;

-- Q39. Demonstration of Trigger + Assertion enforcement (commented out
--      so running queries.sql never fails or alters live rows):
--
--   (a) Trigger assertion test — expected to FAIL with SQLSTATE '45000':
--       UPDATE scholarships
--       SET verification_status = 'VERIFIED'
--       WHERE id = 58;
--       -- Fails: "Assertion failed: Imported scholarships require a meaningful verification_note before marking VERIFIED."
--
--   (b) CHECK constraint test — expected to FAIL with Error 3819:
--       INSERT INTO student_searches (education_level_id, marks_percentage, result_count)
--       VALUES (14, 120.00, 0);
--       -- Fails: Check constraint 'chk_searches_marks_range' is violated.
--
--   (c) Automatic trigger action test (safe inside a rolled-back transaction):
--       START TRANSACTION;
--       INSERT INTO student_searches (education_level_id, category, result_count)
--       VALUES (14, '', 3);
--       SELECT LAST_INSERT_ID() AS search_id, category
--       FROM student_searches WHERE search_id = LAST_INSERT_ID();
--       -- Trigger trg_student_searches_before_insert automatically sets category = 'General'.
--       ROLLBACK;


-- =====================================================================
-- 12. TRANSACTION PROCESSING, ISOLATION & TWO-PHASE LOCKING (Unit 4)
-- =====================================================================

-- Q40. Demonstrate Isolation Level, SAVEPOINT, and Strict Two-Phase Locking
--      (SELECT ... FOR UPDATE acquires an exclusive write lock held until
--      COMMIT or ROLLBACK, guaranteeing serializable conflict-free updates).
--
-- SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- START TRANSACTION;
--
-- -- Growing phase (2PL): acquire exclusive lock on row id = 58
-- SELECT id, name, verification_status, last_verified_date
-- FROM scholarships
-- WHERE id = 58
-- FOR UPDATE;
--
-- SAVEPOINT before_verify;
--
-- UPDATE scholarships
-- SET verification_status = 'VERIFIED',
--     verification_note   = 'Verified against official AICTE portal.'
-- WHERE id = 58;
--
-- -- Undo only back to savepoint if needed:
-- ROLLBACK TO SAVEPOINT before_verify;
--
-- -- Shrinking phase (2PL): release locks cleanly
-- ROLLBACK;


-- =====================================================================
-- 13. AUTHENTICATION, SESSIONS & PASSWORD RESET TABLES
-- =====================================================================

-- Q41. View registered user accounts (never select password_hash).
SELECT id,
       full_name,
       email,
       provider,
       created_at,
       updated_at
FROM users
ORDER BY id;

-- Q42. Active login sessions joined with user details.
SELECT s.id AS session_id,
       u.id AS user_id,
       u.full_name,
       u.email,
       s.created_at,
       s.expires_at
FROM user_sessions s
JOIN users u ON u.id = s.user_id
ORDER BY s.created_at DESC;

-- Q43. Password-reset requests joined with user details.
SELECT pr.id AS reset_id,
       u.email,
       pr.created_at,
       pr.expires_at,
       pr.used_at
FROM password_reset_tokens pr
JOIN users u ON u.id = pr.user_id
ORDER BY pr.created_at DESC;


-- =====================================================================
-- 14. DASHBOARD, SAVED SCHOLARSHIPS, DOCUMENTS, REMINDERS & PROCEDURES
-- =====================================================================

-- Q44. Stored Procedure: live student dashboard summary counts.
CALL sp_get_student_dashboard_summary(1);

-- Q45. Stored Function + View: upcoming deadlines with days remaining.
SELECT id, name, provider_name, application_deadline,
       fn_days_until_deadline(application_deadline) AS days_left
FROM v_upcoming_deadlines;

-- Q46. Category distribution via View (v_category_scholarship_counts).
SELECT category_name, scholarship_count
FROM v_category_scholarship_counts;

-- Q47. Many-to-Many: Required documents per scholarship (first 10).
SELECT s.id,
       s.name,
       GROUP_CONCAT(rd.document_name ORDER BY rd.document_name SEPARATOR ', ') AS required_docs
FROM scholarships s
JOIN scholarship_documents sd ON sd.scholarship_id = s.id
JOIN required_documents rd ON rd.id = sd.document_id
GROUP BY s.id, s.name
ORDER BY s.id
LIMIT 10;

-- Q48. Numeric benefit statistics (only schemes with numeric amount_max).
SELECT COUNT(amount_max) AS numeric_schemes,
       MIN(COALESCE(amount_min, amount_max)) AS min_amount,
       MAX(amount_max) AS max_amount,
       ROUND(AVG(amount_max), 0) AS avg_max_amount
FROM scholarships
WHERE status = 'ACTIVE'
  AND amount_max IS NOT NULL;
