-- =============================================================
-- GENERATED FILE - do not edit by hand.
-- Produced by database/import_workbook.py from the workbook
--   Unified Scholarship Master
-- Imported rows are marked To be re-verified, never Verified.
-- =============================================================
USE scholarship_db;

-- One transaction: either the whole import succeeds or nothing changes.
START TRANSACTION;

-- Rows curated before the import keep their CURATED origin, so the
-- DELETE below only removes rows created by this import script.
UPDATE scholarships SET record_origin = 'CURATED' WHERE id IN (1,2,3);

-- Remove only previously imported rows; curated rows are kept.
DELETE FROM scholarships
WHERE record_origin IN ('LEGACY_IMPORT','SCHOOL_IMPORT');

-- Provider master
INSERT IGNORE INTO providers (name, provider_type) VALUES ('AICTE', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('AICTE / Ministry of Education', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Department of Empowerment of Persons with Disabilities / NSP', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Department of Higher Education, Ministry of Education', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Department of School Education & Literacy, Ministry of Education', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Department of Social Justice & Empowerment, Government of India', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Department of Social Justice & Empowerment; implemented by State/UT', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('DevOn / BMSCE-listed programme', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Foundation for Excellence', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('HDFC Bank CSR / Buddy4Study', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Huawei / BMSCE-listed programme', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('IDFC FIRST Bank', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('IEEE India Philanthropy / Quest Global', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('J. T. Viswanathan Educational Trust / BMSCE', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Karnataka Government / relevant welfare or defence department', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Karnataka Social Welfare Department / SSP', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Karnataka State Scholarship Portal / concerned department', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Kendriya Sainik Board / Ministry of Defence', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Ministry of Labour & Employment, Government of India', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Ministry of Minority Affairs / State department', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Ministry of Social Justice and Empowerment / State department', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Ministry of Tribal Affairs', 'GOVERNMENT');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Reliance Foundation', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Sitaram Jindal Foundation', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Swami Dayanand Education Foundation', 'PRIVATE');
INSERT IGNORE INTO providers (name, provider_type) VALUES ('Trust / BMSCE-listed scholarship', 'PRIVATE');

-- -------------------------------------------------------------
-- Curated rows: keep the live data, correct stale statuses.
-- -------------------------------------------------------------
UPDATE scholarships SET
  provider_id = (SELECT id FROM providers WHERE name = 'Reliance Foundation'),
  government_category = 'PRIVATE',
  scholarship_type = 'Merit-cum-means',
  admission_type_text = 'KCET first-year',
  eligible_category_text = 'Indian citizens; merit-cum-means',
  gender_criteria = 'All (encourages girls and specially-abled students)',
  income_limit_value = 1500000,
  marks_min = 60,
  amount_text = 'Up to ₹2 lakh over degree duration',
  eligible_class_text = 'UG first year (regular full-time course)',
  fresh_entry_class = 'First year UG',
  eligible_stage = 'UNDERGRADUATE',
  verification_status = 'VERIFIED',
  verification_note = 'Verified against the official Reliance Foundation UG scholarship page (2026-27 cycle).',
  source_notes = 'Workbook duplicate not re-inserted. Curated record retained.',
  renewal_available = 'Multi-year award subject to conditions',
  notification_url = 'https://scholarships.reliancefoundation.org/UG_Scholarship.aspx',
  application_status = 'CLOSED',
  application_deadline = '2026-10-05',
  requires_verification_note = 'Applications for 2026-27 are closed. Check the official page for the next cycle.',
  record_origin = 'CURATED',
  updated_at = CURRENT_TIMESTAMP
WHERE id = 1;

UPDATE scholarships SET
  provider_id = (SELECT id FROM providers WHERE name = 'Department of Higher Education, Ministry of Education'),
  government_category = 'GOVERNMENT',
  scholarship_type = 'Merit-cum-means',
  admission_type_text = 'KCET first-year',
  eligible_category_text = 'Students meeting Class 12 board merit and income conditions',
  gender_criteria = 'All',
  income_limit_value = 450000,
  marks_min = 80,
  amount_text = 'Generally ₹12,000/year for the first three UG years; verify current rules.',
  eligible_class_text = 'UG (regular course)',
  fresh_entry_class = 'First year UG',
  eligible_stage = 'UNDERGRADUATE',
  verification_status = 'VERIFIED',
  verification_note = 'Verified against the National Scholarship Portal scheme page.',
  source_code = 'S01',
  source_notes = 'Workbook duplicate not re-inserted. Curated record retained.',
  renewal_available = 'Yes, as per scheme rules',
  notification_url = 'https://scholarships.gov.in/All-Scholarships',
  application_status = 'UNKNOWN',
  application_open_date = NULL,
  application_deadline = NULL,
  requires_verification_note = 'Current 2026-27 application dates are not confirmed. Check the NSP portal before applying.',
  record_origin = 'CURATED',
  updated_at = CURRENT_TIMESTAMP
WHERE id = 2;

UPDATE scholarships SET
  provider_id = (SELECT id FROM providers WHERE name = 'Foundation for Excellence'),
  government_category = 'PRIVATE',
  scholarship_type = 'Merit-cum-means professional education support',
  admission_type_text = 'KCET first-year',
  eligible_category_text = 'Financially disadvantaged, academically meritorious students',
  gender_criteria = 'All',
  income_limit_value = 400000,
  marks_min = NULL,
  amount_text = 'Financial assistance as per selection and current programme rules.',
  eligible_class_text = 'First-year B.E./B.Tech/MBBS/LLB students',
  fresh_entry_class = 'First year',
  eligible_stage = 'UNDERGRADUATE',
  verification_status = 'VERIFIED',
  verification_note = 'Verified against the official FFE scholarships page.',
  source_notes = 'Workbook duplicate not re-inserted. Curated record retained.',
  renewal_available = 'As per FFE rules',
  notification_url = 'https://ffe.org/scholarships/',
  application_status = 'UNKNOWN',
  application_open_date = NULL,
  application_deadline = NULL,
  requires_verification_note = 'Current cycle dates are not confirmed. Check the FFE portal before applying.',
  record_origin = 'CURATED',
  updated_at = CURRENT_TIMESTAMP
WHERE id = 3;

DELETE FROM scholarship_categories WHERE scholarship_id IN (1,2,3);
DELETE FROM scholarship_admission_routes WHERE scholarship_id IN (1,2,3);
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT 1, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT 1, id FROM admission_routes WHERE code IN ('KCET','OTHER');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT 2, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT 2, id FROM admission_routes WHERE code IN ('KCET','OTHER');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT 3, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT 3, id FROM admission_routes WHERE code IN ('KCET','OTHER');

DELETE FROM scholarship_rules
WHERE scholarship_id IN (1,2,3)
  AND rule_type IN ('GENDER','ADMISSION_ROUTE','INSTITUTE_TYPE','FRESH_ENTRY','COURSE');
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES (1, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE,
        'First-year route only; DCET/lateral entry is not covered by this scheme.');
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES (2, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE,
        'First-year route only; DCET/lateral entry is not covered by this scheme.');
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES (3, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE,
        'First-year route only; DCET/lateral entry is not covered by this scheme.');
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES (1, 'FRESH_ENTRY', 'EQUALS', 'FRESH', NULL, TRUE,
        'This scheme is for fresh/first-year applicants; confirm renewal rules.');
INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES (3, 'FRESH_ENTRY', 'EQUALS', 'FRESH', NULL, TRUE,
        'This scheme is for fresh/first-year applicants; confirm renewal rules.');

-- -------------------------------------------------------------
-- Workbook records (all To be re-verified)
-- -------------------------------------------------------------

-- [0] AICTE Pragati Scholarship – Technical Degree
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'AICTE Pragati Scholarship – Technical Degree',
  'AICTE / Ministry of Education',
  (SELECT id FROM providers WHERE name = 'AICTE / Ministry of Education'),
  'CENTRAL',
  'GOVERNMENT',
  'Merit-based, technical degree',
  'BOTH –',
  'Girl students; maximum two girl children per family',
  'Female only',
  'Admission to 1st-year degree or 2nd-year degree through lateral entry in AICTE-approved institution; income limit applies.',
  'Admission to 1st-year degree or 2nd-year degree through lateral entry in AICTE-approved institution; income limit applies.',
  'See scheme-specific criteria',
  '₹50,000/year under published AICTE degree guidelines; verify current cycle rules.',
  '₹50,000/year under published AICTE degree guidelines; verify current cycle rules.',
  50000, 50000,
  'Up to ₹8 lakh/year',
  800000,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/public/schemeGuidelines/AICTE/AICTE_2010_G.pdf',
  'https://scholarships.gov.in/public/schemeGuidelines/AICTE/AICTE_2010_G.pdf',
  'CLOSED',
  '2026-06-01',
  '2026-11-30',
  'Existing workbook draft; academic year varies',
  NULL,
  'Aadhaar/OTR, income certificate, admission proof, qualifying marksheet, bank details, photograph/signature and institute verification; confirm current checklist.',
  'Yes',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('DIPLOMA','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 800000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'GENDER', 'EQUALS', 'Female', NULL, TRUE, 'This scheme is restricted to girl students.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [1] AICTE Saksham Scholarship – Technical Degree
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'AICTE Saksham Scholarship – Technical Degree',
  'AICTE / Ministry of Education',
  (SELECT id FROM providers WHERE name = 'AICTE / Ministry of Education'),
  'CENTRAL',
  'GOVERNMENT',
  'Welfare-based, technical degree',
  'BOTH –',
  'Students with benchmark disability (generally 40% or above)',
  'All',
  'Student must meet disability and admission conditions in current AICTE guidelines.',
  'Student must meet disability and admission conditions in current AICTE guidelines.',
  'See scheme-specific criteria',
  'As per current AICTE scheme notification; verify before publishing.',
  'As per current AICTE scheme notification; verify before publishing.',
  NULL, NULL,
  'Up to ₹8 lakh/year (verify current rules)',
  800000,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'CLOSED',
  '2026-06-01',
  '2026-11-30',
  'Existing workbook draft; academic year varies',
  NULL,
  'Disability certificate, income certificate, Aadhaar/OTR, admission proof, qualifying marksheet, bank details, photograph/signature.',
  'Yes, subject to scheme rules',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('DIPLOMA','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 800000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [2] AICTE Swanath Scholarship – Technical Degree
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'AICTE Swanath Scholarship – Technical Degree',
  'AICTE / Ministry of Education',
  (SELECT id FROM providers WHERE name = 'AICTE / Ministry of Education'),
  'CENTRAL',
  'GOVERNMENT',
  'Welfare-based, technical degree',
  'Check current degree guidelines',
  'Specified eligible groups: orphans; wards of parents who died due to COVID-19; wards of armed forces/CAPF personnel martyred in action, subject to rules',
  'All',
  'Must fall within one of the notified welfare categories and meet admission/course conditions.',
  'Must fall within one of the notified welfare categories and meet admission/course conditions.',
  'See scheme-specific criteria',
  'As per current AICTE notification; verify current amount.',
  'As per current AICTE notification; verify current amount.',
  NULL, NULL,
  'Check current scheme guidelines',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'CLOSED',
  '2026-06-01',
  '2026-11-30',
  'Existing workbook draft; academic year varies',
  NULL,
  'Relevant death/service certificate, income proof if required, Aadhaar/OTR, admission proof, marksheet, bank details and photograph.',
  'As per scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('DIPLOMA','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL);

-- [3] Karnataka SSP Post-Matric Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Karnataka SSP Post-Matric Scholarship',
  'Karnataka State Scholarship Portal / concerned department',
  (SELECT id FROM providers WHERE name = 'Karnataka State Scholarship Portal / concerned department'),
  'STATE',
  'GOVERNMENT',
  'Post-matric / fee support',
  'BOTH –',
  'Eligible SC/ST/OBC/Backward Classes/minority/other notified groups depending on department',
  'All',
  'Karnataka domicile and relevant caste/category, income, course and admission conditions.',
  'Karnataka domicile and relevant caste/category, income, course and admission conditions.',
  'See scheme-specific criteria',
  'Fee reimbursement and/or maintenance allowance as per department and category.',
  'Fee reimbursement and/or maintenance allowance as per department and category.',
  NULL, NULL,
  'Department/category-specific',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'SCHOOL_AND_HIGHER',
  'https://ssp.postmatric.karnataka.gov.in/',
  'https://ssp.postmatric.karnataka.gov.in/',
  'https://ssp.postmatric.karnataka.gov.in/',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Aadhaar, caste/category certificate, income certificate, previous marksheet, admission/college details, fee receipt, bank details, hostel certificate if applicable.',
  'Varies by scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_11','CLASS_12','DIPLOMA','ITI','UG','PG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('SC','ST','OBC','EBC','Minority');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'SC,ST,OBC,EBC,Minority', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'STATE', 'IN', 'Karnataka', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [4] PM-USP Central Sector Scheme of Scholarship for College and University Students (CSSS)
-- SKIPPED: already curated as database id 2

-- [5] Post-Matric Scholarship for OBC / EBC / DNT Students (PM YASASVI-related schemes)
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Post-Matric Scholarship for OBC / EBC / DNT Students (PM YASASVI-related schemes)',
  'Ministry of Social Justice and Empowerment / State department',
  (SELECT id FROM providers WHERE name = 'Ministry of Social Justice and Empowerment / State department'),
  'CENTRAL',
  'GOVERNMENT',
  'Post-matric welfare',
  'BOTH –',
  'Notified OBC, EBC or DNT categories',
  'All',
  'Must hold valid category certificate and satisfy family income, course and state rules.',
  'Must hold valid category certificate and satisfy family income, course and state rules.',
  'See scheme-specific criteria',
  'Varies by category, course group and state implementation.',
  'Varies by category, course group and state implementation.',
  NULL, NULL,
  'Category/scheme-specific',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'SCHOOL_AND_HIGHER',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Caste/community certificate, income certificate, Aadhaar, marksheets, admission proof, fee receipt, bank details.',
  'Usually subject to renewal rules',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_11','CLASS_12','DIPLOMA','ITI','UG','PG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('OBC','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'OBC,EBC,DNT', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [6] Karnataka Social Welfare Department SC/ST Fee Reimbursement / Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Karnataka Social Welfare Department SC/ST Fee Reimbursement / Scholarship',
  'Karnataka Social Welfare Department / SSP',
  (SELECT id FROM providers WHERE name = 'Karnataka Social Welfare Department / SSP'),
  'STATE',
  'GOVERNMENT',
  'Fee reimbursement / post-matric support',
  'BOTH –',
  'SC/ST students meeting state conditions',
  'All',
  'Karnataka domicile, valid caste and income certificates, eligible admission and fee structure.',
  'Karnataka domicile, valid caste and income certificates, eligible admission and fee structure.',
  'See scheme-specific criteria',
  'Eligible tuition/other fee reimbursement and maintenance support as per rules.',
  'Eligible tuition/other fee reimbursement and maintenance support as per rules.',
  NULL, NULL,
  'Department-specific',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'SCHOOL_AND_HIGHER',
  'https://ssp.postmatric.karnataka.gov.in/',
  'https://ssp.postmatric.karnataka.gov.in/',
  'https://ssp.postmatric.karnataka.gov.in/',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Caste certificate, income certificate, Aadhaar, admission order, fee receipt, previous marksheets, bank details, hostel proof if applicable.',
  'Yes, subject to renewal',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_11','CLASS_12','DIPLOMA','ITI','UG','PG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('SC','ST');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'SC,ST', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'STATE', 'IN', 'Karnataka', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [7] Post-Matric Scholarship for Students with Disabilities
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Post-Matric Scholarship for Students with Disabilities',
  'Department of Empowerment of Persons with Disabilities / NSP',
  (SELECT id FROM providers WHERE name = 'Department of Empowerment of Persons with Disabilities / NSP'),
  'CENTRAL',
  'GOVERNMENT',
  'Post-matric welfare',
  'BOTH –',
  'Students with benchmark disability meeting scheme conditions',
  'All',
  'Disability percentage, income, course and institution conditions apply.',
  'Disability percentage, income, course and institution conditions apply.',
  'See scheme-specific criteria',
  'As per current government notification.',
  'As per current government notification.',
  NULL, NULL,
  'As per current notification',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'SCHOOL_AND_HIGHER',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Disability certificate, income certificate, Aadhaar, marksheets, admission proof, bank details and fee receipt.',
  'As per scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_11','CLASS_12','DIPLOMA','ITI','UG','PG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [8] Top Class Education Scheme for ST Students
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Top Class Education Scheme for ST Students',
  'Ministry of Tribal Affairs',
  (SELECT id FROM providers WHERE name = 'Ministry of Tribal Affairs'),
  'CENTRAL',
  'GOVERNMENT',
  'Merit / welfare-based higher education',
  'BOTH –',
  'ST students meeting income and merit conditions',
  'All',
  'Institution must be included in notified list; family income and admission criteria apply.',
  'Institution must be included in notified list; family income and admission criteria apply.',
  'See scheme-specific criteria',
  'Tuition/academic support and allowances as per scheme.',
  'Tuition/academic support and allowances as per scheme.',
  NULL, NULL,
  'As per current notification',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://scholarships.gov.in/All-Scholarships',
  'https://tribal.nic.in/',
  'https://tribal.nic.in/',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'ST certificate, income certificate, admission proof, marksheets, fee details, Aadhaar and bank details.',
  'As per scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG','PG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('ST');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'ST', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [9] Post-Matric Scholarship for Minority Students
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Post-Matric Scholarship for Minority Students',
  'Ministry of Minority Affairs / State department',
  (SELECT id FROM providers WHERE name = 'Ministry of Minority Affairs / State department'),
  'CENTRAL',
  'GOVERNMENT',
  'Post-matric welfare',
  'BOTH –',
  'Students from notified minority communities',
  'All',
  'Community, income, marks, course and current-year scheme availability conditions apply.',
  'Community, income, marks, course and current-year scheme availability conditions apply.',
  'See scheme-specific criteria',
  'As per current notification; verify whether scheme is active for 2026-27.',
  'As per current notification; verify whether scheme is active for 2026-27.',
  NULL, NULL,
  'As per current notification',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'SCHOOL_AND_HIGHER',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Minority/community proof if required, income certificate, marksheets, admission proof, Aadhaar, bank details.',
  'As per scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_11','CLASS_12','DIPLOMA','ITI','UG','PG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('Minority');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'Minority', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [10] Prime Minister's Scholarship Scheme (PMSS) – Wards/Widows of Ex-Servicemen
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Prime Minister''s Scholarship Scheme (PMSS) – Wards/Widows of Ex-Servicemen',
  'Kendriya Sainik Board / Ministry of Defence',
  (SELECT id FROM providers WHERE name = 'Kendriya Sainik Board / Ministry of Defence'),
  'CENTRAL',
  'GOVERNMENT',
  'Welfare / merit-based',
  'BOTH –',
  'Eligible wards/widows of ex-servicemen and specified personnel',
  'All',
  'Parent/service category, course, minimum marks and other KSB conditions apply.',
  'Parent/service category, course, minimum marks and other KSB conditions apply.',
  'See scheme-specific criteria',
  'As per current KSB notification.',
  'As per current KSB notification.',
  NULL, NULL,
  'As per current scheme',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://ksb.gov.in/',
  'https://scholarships.gov.in/All-Scholarships',
  'https://scholarships.gov.in/All-Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Service/discharge certificate, dependent certificate, marksheets, admission proof, bank details, Aadhaar and other KSB forms.',
  'As per scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [11] Karnataka ST and Defence Scholarship (BMSCE-listed)
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Karnataka ST and Defence Scholarship (BMSCE-listed)',
  'Karnataka Government / relevant welfare or defence department',
  (SELECT id FROM providers WHERE name = 'Karnataka Government / relevant welfare or defence department'),
  'STATE',
  'GOVERNMENT',
  'State welfare scholarship',
  'BOTH –',
  'ST students and/or eligible defence-dependent students, depending on notice',
  'All',
  'The exact scheme name and criteria must be checked against the BMSCE-linked notice.',
  'The exact scheme name and criteria must be checked against the BMSCE-linked notice.',
  'See scheme-specific criteria',
  'As per official notification.',
  'As per official notification.',
  NULL, NULL,
  'As per notice',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Relevant category/service certificate, income proof if required, marksheets, admission proof, fee receipt, bank details.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('ST');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'ST', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'STATE', 'IN', 'Karnataka', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [12] AICTE YASHASVI Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'AICTE YASHASVI Scholarship',
  'AICTE',
  (SELECT id FROM providers WHERE name = 'AICTE'),
  'CENTRAL',
  'GOVERNMENT',
  'Technical education scholarship',
  'KCET first-year',
  'Students meeting notified category/course conditions',
  'All',
  'Course/branch, institution, admission and category conditions must be checked in current guidelines.',
  'Course/branch, institution, admission and category conditions must be checked in current guidelines.',
  'See scheme-specific criteria',
  'As per current AICTE notification.',
  'As per current AICTE notification.',
  NULL, NULL,
  'As per current notification',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://www.aicte-india.org/',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Aadhaar, marksheets, admission proof, income/category certificate if required, bank details and institute verification.',
  'As per scheme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('DIPLOMA','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [13] HDFC Bank Parivartan ECSS – Undergraduate (Professional Courses)
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'HDFC Bank Parivartan ECSS – Undergraduate (Professional Courses)',
  'HDFC Bank CSR / Buddy4Study',
  (SELECT id FROM providers WHERE name = 'HDFC Bank CSR / Buddy4Study'),
  'CENTRAL',
  'PRIVATE',
  'Merit-cum-need / educational crisis support',
  'BOTH –',
  'Indian students meeting academic, income and need criteria',
  'All',
  'Preference to students facing personal/family crisis in past three years; recognized institution and current admission proof required.',
  'Preference to students facing personal/family crisis in past three years; recognized institution and current admission proof required.',
  'See scheme-specific criteria',
  '₹50,000 for professional UG courses under 2026-27 programme.',
  '₹50,000 for professional UG courses under 2026-27 programme.',
  50000, 50000,
  'Up to ₹2.5 lakh/year',
  250000,
  'Minimum 55%',
  55,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://www.parivartanecss.com/',
  'https://www.parivartanecss.com/',
  'https://www.parivartanecss.com/',
  'OPEN',
  NULL,
  '2026-12-15',
  'Existing workbook draft; academic year varies',
  NULL,
  'Photo, previous marksheet, identity proof, current admission proof/fee receipt/bonafide, bank passbook/cancelled cheque, income proof and crisis proof if applicable.',
  'Multi-year support described; verify renewal terms',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 250000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'MARKS', 'GTE', NULL, 55, TRUE, 'Minimum academic marks stated in the scheme criteria.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [14] Reliance Foundation Undergraduate Scholarship
-- SKIPPED: already curated as database id 1

-- [15] IDFC FIRST Bank Engineering Scholarship Programme 2026–30
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'IDFC FIRST Bank Engineering Scholarship Programme 2026–30',
  'IDFC FIRST Bank',
  (SELECT id FROM providers WHERE name = 'IDFC FIRST Bank'),
  'CENTRAL',
  'PRIVATE',
  'Need-based engineering scholarship',
  'KCET first-year',
  'Indian citizens meeting income and empanelled-college conditions',
  'All',
  'Must be first-year BE/BTech student at an empanelled college; Aadhaar-linked mobile; exclusions apply.',
  'Must be first-year BE/BTech student at an empanelled college; Aadhaar-linked mobile; exclusions apply.',
  'See scheme-specific criteria',
  'Up to ₹1 lakh/year for up to four years, subject to actual fee and renewal rules.',
  'Up to ₹1 lakh/year for up to four years, subject to actual fee and renewal rules.',
  100000, 100000,
  'Up to ₹6 lakh/year',
  600000,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://www.idfcfirst.bank.in/csr-activities/educational-initiatives/engineering-scholarship-program',
  'https://www.buddy4study.com/',
  'https://www.buddy4study.com/',
  'CLOSED',
  '2026-08-20',
  '2026-09-20',
  'Existing workbook draft; academic year varies',
  NULL,
  'Income proof, Class 10/12 marksheets, admission proof, fee details, Aadhaar-linked mobile and other portal-requested documents.',
  'Yes, up to programme duration',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 600000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).'),
  (@sid, 'FRESH_ENTRY', 'EQUALS', 'FRESH', NULL, TRUE, 'First-year / fresh applicants only.');

-- [16] WIE India Scholarship / IEEE India Philanthropy – Quest Global support
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'WIE India Scholarship / IEEE India Philanthropy – Quest Global support',
  'IEEE India Philanthropy / Quest Global',
  (SELECT id FROM providers WHERE name = 'IEEE India Philanthropy / Quest Global'),
  'CENTRAL',
  'PRIVATE',
  'Women-in-engineering financial and mentoring support',
  'BOTH –',
  'Women engineering students meeting financial/background criteria',
  'Female only',
  'Programme has supported women engineering students; exact current cohort, income and entry-year criteria must be verified.',
  'Programme has supported women engineering students; exact current cohort, income and entry-year criteria must be verified.',
  'See scheme-specific criteria',
  'Past BMSCE award reported at ₹50,000 plus learning platform and mentoring; current award may differ.',
  'Past BMSCE award reported at ₹50,000 plus learning platform and mentoring; current award may differ.',
  50000, 50000,
  'As per current call',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://india.ieee.org/wie-india-scholarship/',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Academic records, income proof, admission proof, identity proof and any family-background documents requested.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'GENDER', 'EQUALS', 'Female', NULL, TRUE, 'This scheme is restricted to girl students.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [17] Sitaram Jindal Foundation Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Sitaram Jindal Foundation Scholarship',
  'Sitaram Jindal Foundation',
  (SELECT id FROM providers WHERE name = 'Sitaram Jindal Foundation'),
  'CENTRAL',
  'PRIVATE',
  'Merit-cum-means',
  'BOTH –',
  'Students from economically weaker backgrounds',
  'All',
  'Eligibility varies by course, marks, income, institution and other scholarship support.',
  'Eligibility varies by course, marks, income, institution and other scholarship support.',
  'See scheme-specific criteria',
  'Monthly assistance varies by course/category; verify current schedule.',
  'Monthly assistance varies by course/category; verify current schedule.',
  NULL, NULL,
  'As per foundation category rules',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://www.sitaramjindalfoundation.org/',
  'https://www.sitaramjindalfoundation.org/',
  'https://www.sitaramjindalfoundation.org/',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Marksheets, income certificate, admission/bonafide certificate, fee details, identity proof, bank details and required foundation forms.',
  'As per foundation rules',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('DIPLOMA','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [18] Sri S. Nijalingappa Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Sri S. Nijalingappa Scholarship',
  'Trust / BMSCE-listed scholarship',
  (SELECT id FROM providers WHERE name = 'Trust / BMSCE-listed scholarship'),
  'CENTRAL',
  'PRIVATE',
  'Trust scholarship',
  'BOTH –',
  'As specified by trust',
  'As per notice',
  'Current criteria are not fully confirmed from public summary; obtain official notice from BMSCE.',
  'Current criteria are not fully confirmed from public summary; obtain official notice from BMSCE.',
  'See scheme-specific criteria',
  'As per annual notification.',
  'As per annual notification.',
  NULL, NULL,
  'As per notice',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Previous marksheets, income proof if required, admission proof, fee receipt, identity proof and bank details.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [19] Shri S. Nijlingappa Nidhi Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Shri S. Nijlingappa Nidhi Scholarship',
  'Trust / BMSCE-listed scholarship',
  (SELECT id FROM providers WHERE name = 'Trust / BMSCE-listed scholarship'),
  'CENTRAL',
  'PRIVATE',
  'Trust scholarship',
  'BOTH –',
  'As specified by trust',
  'As per notice',
  'Obtain exact eligibility and award details from current official notice.',
  'Obtain exact eligibility and award details from current official notice.',
  'See scheme-specific criteria',
  'As per annual notification.',
  'As per annual notification.',
  NULL, NULL,
  'As per notice',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Marksheets, income proof if required, admission proof, fee receipt, identity proof and bank details.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [20] J. T. Viswanathan Educational Trust Scholarship
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'J. T. Viswanathan Educational Trust Scholarship',
  'J. T. Viswanathan Educational Trust / BMSCE',
  (SELECT id FROM providers WHERE name = 'J. T. Viswanathan Educational Trust / BMSCE'),
  'CENTRAL',
  'PRIVATE',
  'Educational trust support',
  'BOTH –',
  'As specified by trust',
  'As per notice',
  'Annual eligibility criteria and selection process need confirmation from official notice.',
  'Annual eligibility criteria and selection process need confirmation from official notice.',
  'See scheme-specific criteria',
  'As per trust notification.',
  'As per trust notification.',
  NULL, NULL,
  'As per notice',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Academic records, income proof if required, admission proof, fee receipt, identity proof and bank details.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('DIPLOMA','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [21] DevOn – PANKH Scholarship Programme
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'DevOn – PANKH Scholarship Programme',
  'DevOn / BMSCE-listed programme',
  (SELECT id FROM providers WHERE name = 'DevOn / BMSCE-listed programme'),
  'CENTRAL',
  'PRIVATE',
  'Corporate / private scholarship',
  'BOTH –',
  'As specified by programme',
  'As per notice',
  'Current programme criteria, income limit and eligible entry year need verification.',
  'Current programme criteria, income limit and eligible entry year need verification.',
  'See scheme-specific criteria',
  'As per current programme notice.',
  'As per current programme notice.',
  NULL, NULL,
  'As per notice',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Marksheets, income proof if required, admission proof, fee receipt, identity proof and bank details.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [22] Huawei Scholarship for Excellence
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Huawei Scholarship for Excellence',
  'Huawei / BMSCE-listed programme',
  (SELECT id FROM providers WHERE name = 'Huawei / BMSCE-listed programme'),
  'CENTRAL',
  'PRIVATE',
  'Corporate scholarship',
  'BOTH –',
  'As specified by programme',
  'As per notice',
  'Current eligible courses, institutions, academic and income criteria require confirmation.',
  'Current eligible courses, institutions, academic and income criteria require confirmation.',
  'See scheme-specific criteria',
  'As per current call.',
  'As per current call.',
  NULL, NULL,
  'As per notice',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'https://bmsce.ac.in/home/Scholarships',
  'UNKNOWN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Academic records, admission proof, identity proof and any documents listed in current call.',
  'To be verified',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','DCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,DCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [23] Foundation for Excellence (FFE) Scholarship
-- SKIPPED: already curated as database id 3

-- [24] SDEF India Scholarship Programme 2026–27
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'SDEF India Scholarship Programme 2026–27',
  'Swami Dayanand Education Foundation',
  (SELECT id FROM providers WHERE name = 'Swami Dayanand Education Foundation'),
  'CENTRAL',
  'PRIVATE',
  'Merit-cum-means',
  'KCET first-year',
  'Talented students from underprivileged/low-income backgrounds',
  'All; 30% of total scholarships reserved for women per foundation page',
  'Admission to eligible professional course/institution; current income and academic criteria apply.',
  'Admission to eligible professional course/institution; current income and academic criteria apply.',
  'See scheme-specific criteria',
  'Up to ₹50,000 (India scholarship page; confirm current award category).',
  'Up to ₹50,000 (India scholarship page; confirm current award category).',
  50000, 50000,
  'As per current call',
  NULL,
  NULL,
  NULL,
  'See scheme-specific criteria',
  'Not separately confirmed',
  'HIGHER_EDUCATION',
  'https://www.swamidayanand.org/',
  'https://www.swamidayanand.org/',
  'https://www.swamidayanand.org/',
  'OPEN',
  NULL,
  NULL,
  'Existing workbook draft; academic year varies',
  NULL,
  'Academic marksheets, income proof, admission proof, identity proof, bank details and documents requested in application.',
  'As per current programme',
  'TO_BE_REVERIFIED',
  'To be re-verified',
  NULL,
  'Imported from original ''Filled Scholarship Data'' sheet without changing its 17 source columns.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'LEGACY_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)
SELECT @sid, id FROM admission_routes WHERE code IN ('KCET','OTHER');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE, 'Admission route must match the scheme wording (KCET and DCET are separate).');

-- [25] Financial Assistance for Education to the Wards of Beedi/Cine/IOMC/LSDM Workers – Pre-Matric
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Financial Assistance for Education to the Wards of Beedi/Cine/IOMC/LSDM Workers – Pre-Matric',
  'Ministry of Labour & Employment, Government of India',
  (SELECT id FROM providers WHERE name = 'Ministry of Labour & Employment, Government of India'),
  'CENTRAL',
  'GOVERNMENT',
  'Welfare-based; pre-matric',
  'Not applicable',
  'Dependent child of an eligible Beedi/Cine/IOMC/LSDM/Mica worker; parent/guardian generally needs at least 6 months'' service',
  'All genders (confirm portal rules)',
  'Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.',
  'Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.',
  'Classes I–X',
  'Class I–IV: ₹1,000/year; Class V–VIII: ₹1,500/year; Class IX–X: ₹2,000/year. Amounts subject to scheme rules and budget.',
  'Class I–IV: ₹1,000/year; Class V–VIII: ₹1,500/year; Class IX–X: ₹2,000/year. Amounts subject to scheme rules and budget.',
  1000, 2000,
  '₹2,52,000 per year',
  252000,
  NULL,
  NULL,
  'Classes I–X',
  'Class I (class-specific benefit; check current portal)',
  'SCHOOL',
  'https://scholarships.gov.in/',
  'https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf',
  'https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf',
  'CLOSED',
  NULL,
  '2026-10-31',
  'AY 2026-27; confirm each cycle',
  '2026-12-11',
  'See current official scheme guidelines / portal',
  'Renewal / continuation as per scheme',
  'TO_BE_REVERIFIED',
  'Official source located; verify current-year rules before eligibility decision',
  'S07',
  'Official labour ministry guideline gives worker conditions, income ceiling and class-wise amounts. The NSP listing labels a separate Pre-Matric scheme. Do not treat this as a general scholarship for all students.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'SCHOOL_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_1','CLASS_2','CLASS_3','CLASS_4','CLASS_5','CLASS_6','CLASS_7','CLASS_8','CLASS_9','CLASS_10');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 252000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'INSTITUTE_TYPE', 'IN', 'Government,Government-aided', NULL, TRUE, 'The scheme requires a Government or Government-aided institution.');

-- [26] Financial Assistance for Education to the Wards of Beedi/Cine/IOMC/LSDM Workers – Post-Matric
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Financial Assistance for Education to the Wards of Beedi/Cine/IOMC/LSDM Workers – Post-Matric',
  'Ministry of Labour & Employment, Government of India',
  (SELECT id FROM providers WHERE name = 'Ministry of Labour & Employment, Government of India'),
  'CENTRAL',
  'GOVERNMENT',
  'Welfare-based; post-matric',
  'Not applicable',
  'Dependent child of an eligible Beedi/Cine/IOMC/LSDM/Mica worker; parent/guardian generally needs at least 6 months'' service',
  'All genders (confirm portal rules)',
  'Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.',
  'Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.',
  'Class XI–XII and eligible post-secondary courses',
  'Class XI–XII: ₹3,000/year; ITI/Polytechnic/Degree: amounts differ by course; professional courses may have higher assistance. Confirm exact course amount in current guideline.',
  'Class XI–XII: ₹3,000/year; ITI/Polytechnic/Degree: amounts differ by course; professional courses may have higher assistance. Confirm exact course amount in current guideline.',
  3000, 3000,
  '₹2,52,000 per year',
  252000,
  NULL,
  NULL,
  'Class XI–XII and eligible post-secondary courses',
  'Class XI / first eligible post-matric course',
  'SCHOOL_AND_HIGHER',
  'https://scholarships.gov.in/',
  'https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf',
  'https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf',
  'OPEN',
  NULL,
  '2026-12-31',
  'AY 2026-27; confirm each cycle',
  '2026-12-11',
  'See current official scheme guidelines / portal',
  'Renewal / continuation as per scheme',
  'TO_BE_REVERIFIED',
  'Official source located; verify current-year rules before eligibility decision',
  'S07',
  'Official guideline lists ₹3,000/year for Classes XI–XII and separate amounts for ITI, Polytechnic, degree and professional courses. Not available to all students; worker-family condition applies.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'SCHOOL_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_11','CLASS_12','DIPLOMA','ITI','UG');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 252000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL);

-- [27] National Means-cum-Merit Scholarship Scheme (NMMSS / NMMS)
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'National Means-cum-Merit Scholarship Scheme (NMMSS / NMMS)',
  'Department of School Education & Literacy, Ministry of Education',
  (SELECT id FROM providers WHERE name = 'Department of School Education & Literacy, Ministry of Education'),
  'CENTRAL',
  'GOVERNMENT',
  'Merit-cum-means',
  'Not applicable',
  'Meritorious students from economically weaker families; state quota and reservation rules apply',
  'All genders',
  'Fresh selection at Class VIII stage for scholarship from Class IX; regular students in Government/Government-aided/Local Body schools; selection test (MAT and SAT). Renewal/continuation conditions apply. Older guideline documents show different income/amount values, so use the current-year notification.',
  'Fresh selection at Class VIII stage for scholarship from Class IX; regular students in Government/Government-aided/Local Body schools; selection test (MAT and SAT). Renewal/continuation conditions apply. Older guideline documents show different income/amount values, so use the current-year notification.',
  'Fresh award from Class IX; continuation through Classes IX–XII',
  '₹12,000/year as stated in MoE Annual Report 2024-25; confirm current sanction and rules',
  '₹12,000/year as stated in MoE Annual Report 2024-25; confirm current sanction and rules',
  12000, 12000,
  '₹3,50,000 per year (MoE Annual Report 2024-25; confirm AY 2026-27 notification)',
  350000,
  NULL,
  NULL,
  'Fresh award from Class IX; continuation through Classes IX–XII',
  'Class IX (selection test at Class VIII stage)',
  'SCHOOL',
  'https://scholarships.gov.in/',
  'https://www.education.gov.in/sites/upload_files/mhrd/files/document-reports/MoE_AR_En.pdf',
  'https://www.education.gov.in/sites/upload_files/mhrd/files/document-reports/MoE_AR_En.pdf',
  'CLOSED',
  NULL,
  '2026-11-15',
  'AY 2026-27; confirm each cycle',
  '2026-12-11',
  'See current official scheme guidelines / portal',
  'Renewal / continuation as per scheme',
  'TO_BE_REVERIFIED',
  'Official source located; verify current-year rules before eligibility decision',
  'S04',
  'Use the latest available MoE Annual Report for the ₹3.5 lakh and ₹12,000 figures; older scheme PDF contains earlier figures (₹1.5 lakh / ₹6,000). This record is deliberately flagged for current-year verification.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'SCHOOL_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_9','CLASS_10','CLASS_11','CLASS_12');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('General','OBC','SC','ST','EWS','Minority','EBC','DNT');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'INCOME', 'LTE', NULL, 350000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'INSTITUTE_TYPE', 'IN', 'Government,Government-aided', NULL, TRUE, 'The scheme requires a Government or Government-aided institution.');

-- [28] PM YASASVI – Top Class School Education for OBC, EBC and DNT Students
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'PM YASASVI – Top Class School Education for OBC, EBC and DNT Students',
  'Department of Social Justice & Empowerment, Government of India',
  (SELECT id FROM providers WHERE name = 'Department of Social Justice & Empowerment, Government of India'),
  'CENTRAL',
  'GOVERNMENT',
  'Merit-based; top-class school',
  'Not applicable',
  'OBC, EBC and DNT students studying in schools identified/shortlisted under the scheme',
  'All genders; scheme guidelines reserve at least 30% of slots for girls',
  'Only students in identified Top Class Schools; selection by merit using previous-class marks and state/class-wise slots. Scheme supports education from Class IX through Class XII. Confirm current entry classes and Karnataka-specific availability from AY notification.',
  'Only students in identified Top Class Schools; selection by merit using previous-class marks and state/class-wise slots. Scheme supports education from Class IX through Class XII. Confirm current entry classes and Karnataka-specific availability from AY notification.',
  'Classes IX–XII',
  'Financial support as per current scheme guidelines and approved school fee limits; verify current-year amount',
  'Financial support as per current scheme guidelines and approved school fee limits; verify current-year amount',
  NULL, NULL,
  'Less than ₹2,50,000 per year',
  250000,
  NULL,
  NULL,
  'Classes IX–XII',
  'Fresh entry / selection points may be Class IX and XI; verify current slot notice',
  'SCHOOL',
  'https://scholarships.gov.in/',
  'https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf',
  'https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf',
  'CLOSED',
  NULL,
  '2026-11-30',
  'AY 2026-27; confirm each cycle',
  '2026-12-11',
  'See current official scheme guidelines / portal',
  'Renewal / continuation as per scheme',
  'TO_BE_REVERIFIED',
  'Official source located; verify current-year rules before eligibility decision',
  'S05',
  'Do not show as universally available to all OBC/EBC/DNT students: school must be on the approved Top Class School list. Check NSP and Ministry notices for Karnataka.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'SCHOOL_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_9','CLASS_10','CLASS_11','CLASS_12');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('OBC','EBC','DNT');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'OBC,EBC,DNT', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'INCOME', 'LTE', NULL, 250000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL);

-- [29] Pre-Matric Scholarship for OBC, EBC and DNT Students
INSERT INTO scholarships (
  name, provider_name, provider_id, provider_type, government_category,
  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,
  description, eligibility_text, course_eligibility, benefit_text, amount_text,
  amount_min, amount_max, income_limit_text, income_limit_value,
  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,
  application_url, info_url, notification_url, application_status,
  application_open_date, application_deadline, academic_year,
  last_verified_date, required_documents, renewal_available,
  verification_status, verification_note, source_code, source_notes,
  requires_verification_note, status, record_origin, logo_url
) VALUES (
  'Pre-Matric Scholarship for OBC, EBC and DNT Students',
  'Department of Social Justice & Empowerment; implemented by State/UT',
  (SELECT id FROM providers WHERE name = 'Department of Social Justice & Empowerment; implemented by State/UT'),
  'CENTRAL',
  'GOVERNMENT',
  'Centrally sponsored; pre-matric',
  'Not applicable',
  'OBC, EBC and DNT students (as defined in scheme; categories not covered under SC/ST/OBC as specified in guideline)',
  'All genders',
  'Guideline describes students in Classes IX and X studying full-time in Government schools; domicile/state implementation and valid category certificate required. Confirm Karnataka implementation and current portal route.',
  'Guideline describes students in Classes IX and X studying full-time in Government schools; domicile/state implementation and valid category certificate required. Confirm Karnataka implementation and current portal route.',
  'Classes IX–X',
  'Not entered here; verify current State/UT rate and notification',
  'Not entered here; verify current State/UT rate and notification',
  NULL, NULL,
  '₹2,50,000 per year',
  250000,
  NULL,
  NULL,
  'Classes IX–X',
  'Class IX',
  'SCHOOL',
  'https://scholarships.gov.in/',
  'https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf',
  'https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf',
  'UNKNOWN',
  NULL,
  NULL,
  'AY 2026-27; confirm each cycle',
  '2026-12-11',
  'See current official scheme guidelines / portal',
  'Renewal / continuation as per scheme',
  'TO_BE_REVERIFIED',
  'Official source located; verify current-year rules before eligibility decision',
  'S05',
  'The Ministry guideline is the source for Classes IX-X, government-school condition and income ceiling. State implementation details and current availability must be checked.',
  'Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.',
  'ACTIVE',
  'SCHOOL_IMPORT',
  NULL
);
SET @sid = LAST_INSERT_ID();
INSERT INTO scholarship_levels (scholarship_id, education_level_id)
SELECT @sid, id FROM education_levels WHERE code IN ('CLASS_9','CLASS_10');
INSERT INTO scholarship_categories (scholarship_id, category_id)
SELECT @sid, id FROM categories WHERE name IN ('OBC','EBC','DNT');
INSERT INTO scholarship_rules
  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)
VALUES
  (@sid, 'CATEGORY', 'IN', 'OBC,EBC,DNT', NULL, TRUE, 'Open only to the categories listed in the workbook.'),
  (@sid, 'INCOME', 'LTE', NULL, 250000, TRUE, 'Family income must be within the limit stated on the official page.'),
  (@sid, 'STATE', 'IN', 'All India', NULL, TRUE, NULL),
  (@sid, 'INSTITUTE_TYPE', 'IN', 'Government,Government-aided', NULL, TRUE, 'The scheme requires a Government or Government-aided institution.');

-- Verification summary
SELECT record_origin, verification_status, COUNT(*) AS records
FROM scholarships GROUP BY record_origin, verification_status
ORDER BY record_origin;

COMMIT;
