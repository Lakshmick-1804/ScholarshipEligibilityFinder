# Scholarship Eligibility Finder

## A DBMS Micro-Project Report

| Field | Details |
| --- | --- |
| **Project title** | Scholarship Eligibility Finder |
| **Course** | Database Management Systems (DBMS) |
| **Student name** | ______________________________ |
| **USN / Roll number** | ______________________________ |
| **Institution** | ______________________________ |
| **Project guide** | ______________________________ |
| **Academic year** | 2026–27 |
| **Report date** | 13 December 2026 |
| **Technology** | MySQL 8.0, Spring Boot 4.1.2, Java 27, HTML/CSS/JavaScript |
| **Database name** | `scholarship_db` |

---

## Abstract

Students often search for scholarships across many websites, but the information
is scattered, duplicated and sometimes out of date. A student may also see a
scholarship that does not match their exact class, admission route or income
limit. The **Scholarship Eligibility Finder** is a college DBMS micro-project that
brings the catalogue into one relational database and gives each student a short,
honest eligibility report.

The system stores providers, official sources, education levels, categories,
admission routes, scholarships, many-to-many links and matching rules in MySQL.
Imported workbook data is kept separate from the three carefully curated records,
and every imported row is marked **To be re-verified** rather than **Verified**.
The Spring Boot API reads the stored rules and compares them with a small student
profile. Each result is labelled **Potentially eligible**, **Needs more
information** or **Not eligible**, with reasons and official links. The frontend
also provides a public catalogue, SQL-based analytics and a DBMS Concepts page
that explains the real ER diagram, schema, normalization, joins, subqueries and
views.

The project demonstrates practical database concepts: primary and foreign keys,
many-to-many relationships through junction tables, 1NF/2NF/3NF design, SQL
aggregation, views, transactions, data provenance and privacy-aware logging. It
does **not** claim that a student has been officially selected. The final decision
always belongs to the scholarship provider.

---

## Table of Contents

1. Introduction
2. Objectives
3. Scope
4. System Analysis
5. System Design
6. Database Design
7. Eligibility Matching Algorithm
8. Verification and Data Quality
9. Implementation
10. Testing and Results
11. Security, Privacy and Ethics
12. Limitations
13. Future Scope
14. Conclusion
15. Appendices
16. References

---

## 1. Introduction

### 1.1 Background

Scholarships are offered by central government departments, state governments,
private trusts, companies and non-governmental organisations. Each scheme has its
own eligibility conditions: education level, course, category, family income,
marks, gender, state, institution type, admission route and whether the student is
a fresh entrant or a renewal applicant.

Students usually discover these schemes through notices, senior students, social
media or separate provider websites. This creates three problems:

1. **Scattered information:** the same scheme may appear on several pages with
   different amounts or deadlines.
2. **Poor matching:** a student may spend time applying for a scheme that is not
   open to their class, route or category.
3. **False confidence:** an old “applications open” page may still be online even
   after the deadline has passed.

### 1.2 Problem Statement

There is a need for a single, searchable scholarship catalogue that:

- uses an exact education level and a separate admission route;
- applies stored eligibility rules instead of hard-coded names;
- explains why a scheme is a possible match, needs more information or is not
  eligible;
- shows official links, required documents, verification status and last-verified
  date;
- never invents missing data and never presents imported information as verified.

### 1.3 Motivation

The project is both a useful student tool and a demonstration of DBMS concepts.
Instead of a flat spreadsheet, the scholarship data is normalised into relational
tables. The matching rules are stored as data, so the application can grow without
rewriting the matching code for every new scheme.

---

## 2. Objectives

The main objectives are:

1. Design a relational MySQL database for scholarships, providers, education
   levels, categories, admission routes, rules, users and anonymous searches.
2. Import the supplied Excel workbook without inventing names, amounts,
   deadlines, eligibility conditions or URLs.
3. Preserve data provenance through `record_origin` and verification labels.
4. Support Class 1–5, 6–8, 9–10, 11–12, Diploma, ITI, UG, PG and Other as
   **exact** levels.
5. Keep **KCET**, **DCET**, **Other** and **Not applicable** separate from
   education level.
6. Evaluate stored rules and return one of three outcomes:
   **Potentially eligible**, **Needs more information** or **Not eligible**.
7. Show human-readable reasons, pending checks, required documents, official
   application/notification links, verification status and last-verified date.
8. Provide a public catalogue with filters, SQL-based analytics and a DBMS
   Concepts page.
9. Demonstrate primary keys, foreign keys, many-to-many relationships,
   normalization, joins, subqueries, aggregate queries, views and transactions.
10. Protect student privacy by collecting only necessary information and never
    asking for Aadhaar, bank details, passwords or private documents.

---

## 3. Scope

### 3.1 In Scope

- A MySQL 8.0 database named `scholarship_db`.
- A Spring Boot REST API on port `8080`.
- A vanilla HTML/CSS/JavaScript frontend on port `5500`.
- Exact class/level selection from Class 1 to PG and Other.
- Separate admission-route selection.
- Student registration and local login.
- A public catalogue, analytics dashboard and DBMS Concepts page.
- A workbook import generator with transaction-safe SQL.
- A documented SQL query file, ER diagram and test evidence.

### 3.2 Out of Scope

- Acting as an official scholarship application portal.
- Automatically submitting applications to providers.
- Verifying a student's documents or family income with a government database.
- Storing Aadhaar numbers, bank account details, passwords for other sites or
  private documents.
- A production-grade authentication system.
- Automatic re-verification of every scheme after the report date.
- A native Android or iOS application.

---

## 4. System Analysis

### 4.1 Existing System and Its Limitations

A spreadsheet or a general web search has no reliable way to:

- enforce exact class and route matching;
- keep many-to-many relationships for categories and levels;
- store rule-level reasons;
- distinguish curated data from imported data;
- show a verification date;
- calculate live catalogue statistics with SQL.

### 4.2 Proposed System

The proposed system has four parts:

1. **MySQL database** — the single source of truth.
2. **Spring Boot API** — reads the database and applies the matching rules.
3. **Frontend** — collects the profile, displays grouped results and provides
   catalogue, analytics and DBMS pages.
4. **ETL script** — converts the workbook into a reviewed SQL file.

### 4.3 Functional Requirements

| ID | Requirement |
| --- | --- |
| FR1 | The student shall choose an exact education level. |
| FR2 | The student shall select an admission route separately from the level. |
| FR3 | The form shall ask only for information needed by the stored rules. |
| FR4 | The system shall return potentially eligible, needs-more-information and not-eligible groups. |
| FR5 | Each result shall include reasons and pending checks. |
| FR6 | The system shall show official website, notification and application links only when stored. |
| FR7 | **Apply Now** shall appear only for an OPEN record with a valid `http://` or `https://` URL. |
| FR8 | The catalogue shall support filters, pagination and a details view. |
| FR9 | Analytics shall be calculated from SQL aggregates, not hard-coded numbers. |
| FR10 | The DBMS page shall show the real ER diagram, schema, normalization and SQL. |
| FR11 | Imported records shall never be automatically marked verified. |
| FR12 | The system shall not collect Aadhaar numbers, bank details or private documents; passwords are stored only as salted hashes. |
| FR13 | The system shall show an honest empty state when no record matches. |
| FR14 | Student registration and login shall be available before the search flow. |
| FR15 | A student who forgets a password shall be able to request a one-time reset link. |

### 4.4 Non-Functional Requirements

| Area | Requirement |
| --- | --- |
| Correctness | A hard-rule failure must never be shown as potentially eligible. |
| Honesty | Missing data must produce “needs more information”, not a guess. |
| Usability | The form must explain why fields are hidden or optional. |
| Maintainability | Matching rules must be stored as data, not hard-coded per scheme. |
| Performance | The catalogue must paginate and use SQL filtering. |
| Portability | The system must run on a normal Windows laptop with MySQL, Java and Python. |
| Accessibility | Labels, focus states, readable contrast and responsive layout. |
| Privacy | Data minimisation and anonymous search logging. |

### 4.5 Data Source and Provenance

The primary source is the supplied workbook:

```text
Scholarship_Eligibility_Finder_Structured_Database.xlsx
```

The relevant worksheet is **Unified Scholarship Master**. The import script
preserves workbook values and leaves unknown cells as `NULL`. Three records were
curated before the import and are updated rather than duplicated:

| ID | Curated record | Verification | Application status |
| ---: | --- | --- | --- |
| 1 | Reliance Foundation Undergraduate Scholarships | VERIFIED | CLOSED |
| 2 | NSP Central Sector Scheme of Scholarship | VERIFIED | UNKNOWN |
| 3 | Foundation For Excellence (FFE) Scholarships | VERIFIED | UNKNOWN |

After the import, the live snapshot contains:

| Measure | Count |
| --- | ---: |
| Active scholarships | 30 |
| Matching rules | 88 |
| Providers | 26 |
| Categories | 9 |
| Official sources | 7 |
| Education levels | 17 |
| Curated records | 3 |
| Legacy workbook imports | 22 |
| School workbook imports | 5 |

Application status distribution:

| Status | Count |
| --- | ---: |
| OPEN | 3 |
| CLOSED | 8 |
| UNKNOWN | 19 |

The only records confirmed OPEN for the current snapshot are:

- HDFC Bank Parivartan ECSS (deadline 15 December 2026);
- SDEF India Scholarship Programme (open round the year, no dated deadline);
- Beedi/Cine/IOMC/LSDM Post-Matric (deadline 31 December 2026).

Reliance is stored as **CLOSED**. NSP CSSS and FFE are stored as **UNKNOWN** with
stale dates cleared. This is deliberate: an old deadline must not be displayed as
if it were still open.

---

## 5. System Design

### 5.1 Three-Tier Architecture

```text
+-------------------------------------------------------+
| Browser (frontend)                                    |
| index.html, auth.html, browse.html, analytics.html,   |
| dbms.html, style.css, JavaScript                      |
| http://localhost:5500                                 |
+---------------------------+---------------------------+
                            |
                            | HTTP / JSON
                            v
+-------------------------------------------------------+
| Spring Boot REST API                                  |
| controllers -> services -> repositories / JDBC        |
| http://localhost:8080                                 |
+---------------------------+---------------------------+
                            |
                            | JDBC / SQL
                            v
+-------------------------------------------------------+
| MySQL 8.0                                             |
| scholarship_db                                        |
| 16 base tables + 2 views                              |
+-------------------------------------------------------+
```

### 5.2 Frontend Design

The frontend keeps the original visual theme, colours, typography and card layout.
It was extended rather than rebuilt.

| Page | Purpose |
| --- | --- |
| `auth.html` | Register and login, with a forgot-password link |
| `forgot-password.html` | Request a one-time password-reset link |
| `reset-password.html` | Validate the link and choose a new password |
| `index.html` | Three-step search flow |
| `browse.html` | Public catalogue with filters and details modal |
| `analytics.html` | Live SQL aggregates and charts |
| `dbms.html` | Database concepts documentation |
| `style.css` | Shared responsive styling |
| `serve.py` | No-cache development server |

The search flow is:

```text
Level -> Details -> Results
```

The results page groups cards into:

1. Potentially eligible
2. Needs more information
3. Not eligible

Each card can show the provider, amount, verification tag, application status,
deadline, reasons, pending checks and official links.

### 5.3 Backend Design

The backend follows a simple layered structure:

```text
controller  -> HTTP endpoints
service     -> matching and authentication logic
repository  -> JPA data access
dto         -> request/response shapes
model       -> JPA entities
```

Important controllers:

| Controller | Responsibility |
| --- | --- |
| `LevelController` | Education levels and states |
| `MetaController` | Reference data and live counts |
| `SearchController` | Personal eligibility search and anonymous logging |
| `BrowseController` | Paginated catalogue and one-record details |
| `AnalyticsController` | SQL aggregates for charts and tables |
| `AuthController` | Register, login, Google verification, session check, logout and password change |

### 5.4 Database Design Choice

A relational database is appropriate because the data has clear entities and
relationships:

- one provider offers many scholarships;
- one scholarship covers many levels;
- one scholarship accepts many categories;
- one scholarship may accept many admission routes;
- one scholarship has many rules;
- one student makes many searches.

A document database could store a whole scholarship as one JSON object, but it
would make many-to-many filtering, foreign-key integrity and aggregate reporting
harder. MySQL with junction tables is a better fit for this DBMS project.

### 5.5 Development Deployment

| Component | Command | Port |
| --- | --- | --- |
| MySQL | MySQL Server service | 3306 |
| Backend | `.\mvnw.cmd -o spring-boot:run` | 8080 |
| Frontend | `python serve.py` | 5500 |

The frontend chooses the API host dynamically:

```javascript
const API_BASE = window.location.hostname === "localhost" ||
                 window.location.hostname === "127.0.0.1"
  ? "http://localhost:8080/api"
  : `http://${window.location.hostname}:8080/api`;
```

This allows the same page to work on a laptop and on a phone connected to the
same Wi-Fi.

---

## 6. Database Design

### 6.1 ER Diagram

The complete ER diagram is stored at:

```text
docs/er_diagram.svg
frontend/images/er_diagram.svg
```

It is also displayed on the **DBMS Concepts** page. The main entities are:

```text
PROVIDER, OFFICIAL_SOURCE, EDUCATION_LEVEL, STATE, CATEGORY,
ADMISSION_ROUTE, INSTITUTION_TYPE, SCHOLARSHIP, SCHOLARSHIP_RULE,
USER, USER_SESSION, PASSWORD_RESET_TOKEN, STUDENT_SEARCH
```

Main relationships:

- A **provider** offers one or more **scholarships** (1:N).
- An **official source** publishes zero or more **scholarships** (1:N).
- A **scholarship** covers many **education levels** (M:N through
  `scholarship_levels`).
- A **scholarship** accepts many **categories** (M:N through
  `scholarship_categories`).
- A **scholarship** accepts many **admission routes** (M:N through
  `scholarship_admission_routes`).
- A **scholarship** has many **rules** (1:N).
- A **user** makes many **searches** (1:N, nullable for anonymous use).
- A **user** has many server-side **sessions** and **password-reset tokens** (1:N).
  Both tables store only SHA-256 hashes of the random values sent to the browser.

### 6.2 Relational Schema

The database has **16 base tables** and **2 views**.

#### Reference tables

```text
providers(
  id PK, name UNIQUE, provider_type,
  website, created_at
)

official_sources(
  source_code PK, title, url, verify_note, scope, caution
)

education_levels(
  id PK, code UNIQUE, display_name, category,
  sort_order, active, stage
)

states(
  id PK, name UNIQUE, type
)

categories(
  id PK, name UNIQUE, description
)

admission_routes(
  id PK, code UNIQUE, name
)

institution_types(
  id PK, code UNIQUE, name
)
```

#### Main scholarship table

```text
scholarships(
  id PK,
  provider_id FK -> providers.id,
  source_code FK -> official_sources.source_code,
  name,
  description,
  eligibility_text,
  course_eligibility,
  amount_min, amount_max, amount_text,
  income_limit_text, income_limit_amount,
  marks_limit_text, marks_limit_percentage,
  government_category, scholarship_type,
  admission_type_text, eligible_category_text,
  gender_criteria, eligible_class_text, eligible_stage,
  fresh_entry_class, renewal_available,
  required_documents,
  application_status, application_url,
  info_url, notification_url,
  application_open_date, application_deadline,
  academic_year,
  verification_status, verification_note,
  last_verified_date, source_notes,
  record_origin,
  status,
  logo_url,
  created_at, updated_at
)
```

#### Many-to-many junction tables

```text
scholarship_levels(
  scholarship_id FK,
  education_level_id FK,
  PRIMARY KEY (scholarship_id, education_level_id)
)

scholarship_categories(
  scholarship_id FK,
  category_id FK,
  PRIMARY KEY (scholarship_id, category_id)
)

scholarship_admission_routes(
  scholarship_id FK,
  admission_route_id FK,
  PRIMARY KEY (scholarship_id, admission_route_id)
)
```

#### Rules, users and anonymous searches

```text
scholarship_rules(
  id PK,
  scholarship_id FK -> scholarships.id,
  rule_type ENUM(CATEGORY, INCOME, STATE, MARKS, QUESTION,
                 GENDER, ADMISSION_ROUTE, INSTITUTE_TYPE,
                 FRESH_ENTRY, COURSE),
  operator ENUM(IN, LTE, GTE, EQUALS),
  value_text,
  value_num,
  mandatory,
  question_text,
  help_text
)

users(
  id PK,
  full_name,
  email UNIQUE,
  password_hash NULL,
  provider ENUM(LOCAL, GOOGLE, BOTH),
  google_id UNIQUE NULL,
  created_at,
  updated_at
)

user_sessions(
  id PK,
  user_id FK -> users.id ON DELETE CASCADE,
  token_hash CHAR(64) UNIQUE,
  created_at,
  expires_at,
  last_used_at NULL,
  revoked_at NULL,
  user_agent NULL,
  ip_address NULL
)

password_reset_tokens(
  id PK,
  user_id FK -> users.id ON DELETE CASCADE,
  token_hash CHAR(64) UNIQUE,
  expires_at,
  used_at NULL,
  created_at,
  request_ip NULL
)

student_searches(
  search_id PK,
  user_id FK -> users.id NULL,
  education_level_id FK -> education_levels.id,
  class_or_year,
  state_name,
  category,
  gender,
  income_min,
  income_max,
  marks_percentage,
  admission_route,
  institute_type,
  course_name,
  branch_name,
  year_of_study,
  fresh_or_renewal,
  result_count,
  created_at
)
```

### 6.3 Keys and Constraints

| Constraint type | Examples |
| --- | --- |
| Primary key | `scholarships.id`, `providers.id` |
| Composite primary key | `scholarship_levels(scholarship_id, education_level_id)` |
| Unique key | `providers.name`, `education_levels.code`, `users.email`, `users.google_id`, `user_sessions.token_hash`, `password_reset_tokens.token_hash` |
| Foreign key | `scholarships.provider_id -> providers.id` |
| Foreign key with cascade | `scholarship_levels.scholarship_id -> scholarships.id ON DELETE CASCADE` |
| Nullable foreign key | `scholarships.provider_id` uses `ON DELETE SET NULL` |
| Domain constraint | `verification_status ENUM(...)`, `application_status ENUM(...)` |
| Default value | `application_status DEFAULT 'UNKNOWN'` |
| Non-null constraint | Primary keys, names, rule types, required dates |

The schema deliberately uses `ON DELETE CASCADE` for dependent rows such as rules
and junction rows, and `ON DELETE SET NULL` for optional provider/source links.

### 6.4 Normalization

#### First Normal Form (1NF)

Every column stores one atomic value. There are no repeating groups such as
“level 1, level 2, level 3” in a single scholarship row. Workbook lists such as
“OBC, SC, ST” are split into separate rows in `scholarship_categories`. Education
levels and admission routes use the same junction-table approach.

#### Second Normal Form (2NF)

The junction tables use composite primary keys. They contain no non-key attribute
that depends on only one part of the key:

```text
scholarship_levels(scholarship_id, education_level_id)
scholarship_categories(scholarship_id, category_id)
scholarship_admission_routes(scholarship_id, admission_route_id)
```

The dependent data belongs in `scholarships`, not in the junction tables.

#### Third Normal Form (3NF)

Reference data is separated into lookup tables:

- provider details in `providers`;
- source details in `official_sources`;
- level details in `education_levels`;
- category details in `categories`;
- route details in `admission_routes`;
- institution details in `institution_types`.

`scholarships` stores foreign keys rather than repeating full lookup
descriptions. There is no transitive dependency such as
`scholarship -> provider_id -> provider description` inside the main table.

#### Documented Controlled Duplication

A few display-only text fields are intentionally retained for provenance and
source fidelity:

- `scholarships.provider_name` preserves the exact workbook/provider wording;
- `scholarships.amount_text` preserves the source's amount sentence;
- `scholarships.eligibility_text` and `source_notes` preserve the original
  criteria text.

These fields are used for display and audit. The normalized foreign keys and
numeric fields are used for filtering and matching. This is a documented choice,
not an accidental violation. In a larger production system, the display text
could be moved into a separate `scholarship_source_text` table.

### 6.5 Views

Two views are provided:

#### `v_scholarship_overview`

A denormalized read model that joins scholarships, providers, sources and
aggregate counts. It is useful for the catalogue and for teaching joins.

#### `v_active_applications`

A focused view of records whose application status is OPEN or whose deadline is
still relevant. The exact definition is in `database/schema.sql` and is shown on
the DBMS Concepts page.

Views are used to keep complex read queries reusable and to demonstrate how a
database can expose a stable reporting layer without duplicating logic in the
frontend.

### 6.6 Indexes and Performance

The schema relies on:

- primary-key indexes;
- unique indexes on codes, names and email;
- foreign-key indexes created by MySQL for the relationships;
- paginated catalogue queries with `LIMIT` and `OFFSET`.

The dataset is small (30 scholarships and 88 rules), so the project does not add
extra performance indexes. For a larger catalogue, indexes on
`application_status`, `education_level_id`, `category_id` and
`application_deadline` would be the next step.

### 6.7 Transaction and ETL Integrity

The generated import SQL uses:

```sql
START TRANSACTION;
-- update curated rows, delete previous imports, insert new rows, rules and links
COMMIT;
```

If any statement fails, the transaction can be rolled back. This prevents a
half-imported catalogue. The import script also uses `INSERT ... ON DUPLICATE KEY
UPDATE` for lookup rows so that re-running it does not create duplicate
categories, providers or levels.

---

## 7. Eligibility Matching Algorithm

### 7.1 Input Profile

The student profile contains only what the rules need:

```text
educationLevelId, currentClass, stateName, category,
incomeRangeMin, incomeRangeMax, marksPercentage, gender,
admissionRoute, instituteType, courseName, branchName,
yearOfStudy, freshOrRenewal, answers
```

The income is a **range**, not an exact amount. “Prefer not to say” is stored as
`NULL`, which produces a pending check rather than a guess.

### 7.2 Candidate Selection

The backend first finds the selected education level, then asks the repository
for active scholarships linked to that exact level:

```text
EducationLevel -> ScholarshipRepository.findByLevelAndStatus(levelId, "ACTIVE")
```

A scholarship for Class 9 is not considered for a Class 10 student unless the
database explicitly links it to Class 10. This is why exact class selection is
honest.

### 7.3 Rule Evaluation

Each stored rule produces one of three internal outcomes:

| Internal outcome | Meaning |
| --- | --- |
| `PASS` | The student's answer satisfies the rule |
| `FAIL` | The answer clearly does not satisfy the rule |
| `UNKNOWN` | The needed answer is missing, or the rule cannot be checked |

Supported rule types:

| Rule type | Behaviour |
| --- | --- |
| `CATEGORY` | Comma-separated accepted categories |
| `STATE` | State list, or `All India` |
| `INCOME` | Numeric limit with `LTE` or `GTE` |
| `MARKS` | Minimum or maximum marks |
| `GENDER` | Accepted gender or `All` |
| `ADMISSION_ROUTE` | `KCET`, `DCET`, `OTHER`, etc. |
| `INSTITUTE_TYPE` | Government, aided, private |
| `FRESH_ENTRY` | Fresh/first-year only |
| `COURSE` | Course-name condition |
| `QUESTION` | Extra yes/no or text question |

#### Income-range logic

The student gives a range, so the matcher is conservative:

```text
max <= limit        -> PASS   (the whole range is inside)
min >  limit        -> FAIL   (the whole range is outside)
otherwise           -> UNKNOWN (the range crosses the limit)
```

This avoids telling a student they are eligible when their family income might
be above the limit.

#### Admission-route logic

`NA` or “Not applicable” produces `UNKNOWN`, not `FAIL`. This is important for
school students who do not have a KCET/DCET route. A missing route must not be
treated as a wrong route.

#### Fresh/renewal logic

A `FRESH_ENTRY` rule passes only when the student selects `FRESH`. A renewal
student fails a first-year-only rule. This is how the DCET + renewal test makes
Reliance not eligible instead of treating it as a KCET first-year case.

### 7.4 Final Outcome Decision

The algorithm uses this precedence:

```text
1. If any mandatory rule FAILS        -> NOT_ELIGIBLE
2. Else if any rule is UNKNOWN        -> NEEDS_VERIFICATION
3. Else if the record is not VERIFIED -> NEEDS_VERIFICATION
4. Else                               -> POTENTIALLY_ELIGIBLE
```

A hard failure always wins. A missing answer or an unverified record can never
produce “Potentially eligible”. This is the most important safety property of the
project.

### 7.5 Result Ordering

Results are sorted by:

1. Reliance Foundation first (provider name match);
2. OPEN application status;
3. Potentially eligible, then needs more information, then not eligible;
4. scholarship id.

The Reliance-first rule is a project presentation requirement. It does not change
the eligibility outcome; Reliance can still be shown as not eligible when the
profile does not match.

### 7.6 Worked Example: UG, KCET, General, 85%

**Profile:** Karnataka, General, ₹1–2.5 L, 85%, male, private institute, KCET,
B.E. Computer Science, fresh, 1st year.

**Candidate count:** 26 scholarships linked to the UG level.

**Outcome:** 3 potentially eligible, 15 need more information, 8 not eligible.

Why the groups differ:

- A scheme with a category/income/route rule that clearly fails becomes
  **Not eligible**.
- A scheme with a missing course list, unverified data or unclear income rule
  becomes **Needs more information**.
- A scheme whose stored rules all pass and whose verification status is VERIFIED
  becomes **Potentially eligible**.

Reliance appears first. Its stored route rule accepts KCET/Other and its
fresh-entry rule accepts a first-year student, so the profile is a potential
match. The card still reminds the student that the provider makes the final
decision.

### 7.7 Worked Example: UG, DCET, Renewal, 70%

**Profile:** Karnataka, OBC, ₹2.5–5 L, 70%, female, aided institute, DCET,
B.E. Mechanical Engineering, renewal, 2nd year.

**Outcome:** 0 potentially eligible, 15 need more information, 11 not eligible.

Reliance is still first in the list, but its status is **Not eligible** because
the profile is a renewal/DCET case. The app does not treat DCET as KCET and does
not treat a renewal student as a fresh first-year student.

### 7.8 Honest Empty State

If the selected level has no linked scholarship, the API returns an empty array.
The frontend shows:

```text
No matching scholarships yet
The catalogue does not contain a scholarship for this exact class or level.
This is not a judgement about your eligibility.
```

It never fills the page with an unrelated scheme. This was tested with the
**Other eligible courses** level.

---

## 8. Verification and Data Quality

### 8.1 Verification Labels

| Stored value | Display | Meaning |
| --- | --- | --- |
| `VERIFIED` | Verified | Checked against the official source by the project |
| `TO_BE_REVERIFIED` | To be re-verified | Imported or older data that a human must check again |
| `NOT_CONFIRMED` | Not confirmed | Source unclear or incomplete |
| `ARCHIVED` | Archived | Historical record, not an active option |

### 8.2 Import Policy

The import script enforces these rules:

1. Never invent a name, amount, deadline, income limit or URL.
2. Unknown values remain `NULL`.
3. Imported rows are marked `TO_BE_REVERIFIED`.
4. The three curated records are updated, not duplicated.
5. `record_origin` records `CURATED`, `LEGACY_IMPORT` or `SCHOOL_IMPORT`.
6. The whole import is one transaction.

The live distribution after import:

| Origin | Verification | Records |
| --- | --- | ---: |
| CURATED | VERIFIED | 3 |
| LEGACY_IMPORT | TO_BE_REVERIFIED | 22 |
| SCHOOL_IMPORT | TO_BE_REVERIFIED | 5 |

### 8.3 Correcting Stale Statuses

The workbook contains old “open” values that are no longer true. The project
corrects them honestly:

- Reliance Foundation: **CLOSED**, because the current cycle is closed.
- NSP CSSS: **UNKNOWN**, with stale dates cleared.
- FFE: **UNKNOWN**, with stale dates cleared.
- Only the workbook-confirmed open schemes remain **OPEN**.

This is better than showing an old deadline as if it were current. The UI also
shows a warning when the stored deadline has passed.

### 8.4 Official Links

The database stores three separate link fields:

- `application_url` — official application page;
- `info_url` — official scheme information page;
- `notification_url` — official PDF/notification.

The frontend does not invent a URL. If a link is missing, it says so. **Apply Now**
requires both `application_status = 'OPEN'` and a complete `http://` or `https://`
application URL.

### 8.5 Last-Verified Date

`last_verified_date` records when a human last checked the record. The result card
shows the verification status and the date when available. Imported rows without a
reliable date show a warning instead of a false date.

---

## 9. Implementation

### 9.1 Backend Modules

| File / module | Role |
| --- | --- |
| `FinderApplication.java` | Spring Boot entry point |
| `LevelController.java` | `/api/education-levels`, `/api/states` |
| `MetaController.java` | `/api/meta` reference data and counts |
| `SearchController.java` | `/api/scholarships/search` |
| `BrowseController.java` | `/api/scholarships`, `/api/scholarships/{id}` |
| `AnalyticsController.java` | `/api/analytics` |
| `AuthController.java` | `/api/auth/config`, `/register`, `/login`, `/google`, `/me`, `/logout`, `/password`, `/password-reset/*` |
| `MatchingService.java` | Rule evaluation and result ordering |
| `AuthService.java` | Registration, login, Google linking and password lifecycle |
| `PasswordResetService.java` | Forgot-password token lifecycle, cooldown and session revocation |
| `EmailService.java` | SMTP detection and password-reset email delivery |
| `PasswordService.java` | Salted PBKDF2-HMAC-SHA256 hashing and legacy upgrade |
| `GoogleTokenVerifier.java` | Server-side Google ID token signature/claims verification |
| `SessionService.java` | Opaque session creation, validation and revocation |
| `ScholarshipRepository.java` | Candidate selection by level/status |
| `EducationLevelRepository.java` | Level lookup |
| `UserRepository.java` | User lookup by email |
| `PasswordResetTokenRepository.java` | Reset-token lookup, invalidation and cleanup |
| `Scholarship.java`, `ScholarshipRule.java`, `UserSession.java`, `PasswordResetToken.java` | JPA entities |
| `ScholarshipResult.java`, `StudentProfile.java`, `PasswordResetResponse.java` | DTOs |

### 9.2 API Summary

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/api/education-levels` | Exact level list |
| GET | `/api/states` | State/UT list |
| GET | `/api/meta` | Providers, categories, routes, statuses, sources, counts |
| POST | `/api/scholarships/search` | Personal eligibility search |
| GET | `/api/scholarships` | Filtered, paginated catalogue |
| GET | `/api/scholarships/{id}` | Full record details |
| GET | `/api/analytics` | SQL aggregate dashboard |
| GET | `/api/auth/config` | Public Google client ID and password policy |
| POST | `/api/auth/register` | Email/password registration |
| POST | `/api/auth/login` | Email/password login |
| POST | `/api/auth/google` | Google ID token verified on the server |
| GET | `/api/auth/me` | Validate the bearer session and return the profile |
| POST | `/api/auth/logout` | Revoke the current session |
| POST | `/api/auth/password` | Set a first password or change an existing one |
| POST | `/api/auth/password-reset/request` | Request a one-time password-reset link |
| GET | `/api/auth/password-reset/check?token=…` | Validate a reset token before showing the form |
| POST | `/api/auth/password-reset/confirm` | Set a new password with a valid reset token |

Catalogue filters include:

```text
q, levelId, governmentCategory, providerType, category,
admissionRoute, applicationStatus, verificationStatus, stage,
page, size
```

### 9.3 Search Request Example

```json
{
  "educationLevelId": 14,
  "currentClass": "Undergraduate degree (BA, BSc, BCom, BTech, BE)",
  "stateName": "Karnataka",
  "category": "General",
  "incomeRangeMin": 100000,
  "incomeRangeMax": 250000,
  "marksPercentage": 85,
  "gender": "Male",
  "admissionRoute": "KCET",
  "instituteType": "PRIVATE",
  "freshOrRenewal": "FRESH",
  "courseName": "B.E. Computer Science",
  "branchName": "Computer Science",
  "yearOfStudy": "1st year"
}
```

### 9.4 Result Shape

A result includes:

```text
id, name, providerName, providerType, logoUrl, description,
benefitText, amountText, eligibilityText, courseEligibility,
incomeLimitText, marksLimitText, governmentCategory,
scholarshipType, admissionTypeText, eligibleCategoryText,
genderCriteria, eligibleClassText, eligibleStage,
freshEntryClass, renewalAvailable, verificationStatus,
verificationNote, sourceCode, recordOrigin,
matchStatus, reasons, pendingChecks,
applicationStatus, applicationUrl, infoUrl,
notificationUrl, linkNotice, applicationOpenDate,
applicationDeadline, lastVerifiedDate, academicYear,
requiredDocuments
```

This is enough for the card and the details modal without extra requests.

### 9.5 Frontend Pages

#### Search flow (`index.html` + `script.js`)

- Loads exact education levels from the API.
- Shows only relevant fields for the selected level.
- Validates state, category, income, marks and route.
- Submits JSON to the search API.
- Groups results and renders verification tags, reasons and links.
- Shows an honest empty state.

#### Login (`auth.html` + `auth.js`)

- Email/password registration and login.
- **Continue with Google** on both tabs; the Google ID token is verified by the
  backend, never trusted from the browser.
- A verified Google email that matches an existing account links the two methods
  into one `BOTH` account instead of creating a duplicate.
- Stores the opaque session token and user object in `localStorage`.
- If the Google origin is not registered, the page shows a fallback note and
  email/password login remains available.
- A **Forgot password?** link opens `forgot-password.html`. When SMTP is absent
  on localhost, that page shows the one-time link so the reset flow can be
  demonstrated without a mailbox.
- `reset-password.html` validates the token with the backend before showing the
  new-password form, then removes the used token from the address bar.
- `index.html` validates the session with `/api/auth/me` and redirects to
  `auth.html` if it is missing or expired.
- `account.html` shows password/Google status and supports setting or changing a
  password and logging out.

#### Browse (`browse.html` + `browse.js`)

- Public catalogue.
- Filters from `/api/meta`.
- Pagination from `/api/scholarships`.
- Details modal from `/api/scholarships/{id}`.
- Safe date formatting and Apply Now rules.

#### Analytics (`analytics.html` + `analytics.js`)

- Cards, bar charts and tables from `/api/analytics`.
- “Open now” note distinguishes dated deadlines from round-the-year schemes.
- Upcoming-deadline table.

#### DBMS Concepts (`dbms.html` + `dbms.js`)

- 11 documentation sections.
- Real ER diagram.
- Schema table.
- 1NF/2NF/3NF explanation.
- Keys, joins, subqueries, views, transactions, security, ETL.
- Live counts from `/api/meta`.

### 9.6 SQL Artifacts

| File | Purpose |
| --- | --- |
| `database/schema.sql` | Full UTF-8 snapshot: schema, data and views |
| `database/backup/schema_v2_structure_only.sql` | Structure only |
| `database/queries.sql` | 33 documented DBMS queries |
| `database/migrate_001_add_columns_and_rf_ug.sql` | First migration |
| `database/migrate_002_expand_schema.sql` | Schema expansion |
| `database/migrate_003_auth_sessions.sql` | Authentication and session table |
| `database/migrate_004_password_resets.sql` | Password-reset token table |
| `database/import_workbook.py` | Workbook → SQL generator |
| `database/import_workbook_generated.sql` | Generated transactional import |

The query file is grouped by concept:

- basic SELECT/filter/order;
- joins and many-to-many;
- aggregates and GROUP BY;
- subqueries and NOT EXISTS;
- views;
- data-quality and integrity checks;
- transactions and maintenance.

The collection is intentionally **read-only**: the write examples are commented
out, so executing the file cannot accidentally mark an imported record as
verified.

### 9.7 Date Handling

A JDBC `java.sql.Date` can be serialized as a timestamp such as
`2026-12-14T18:30:00.000Z` for a stored `2026-12-15` deadline. In India, that can
display as the previous day. The project fixes this in two places:

1. Browse and Analytics return plain `yyyy-MM-dd` strings.
2. The frontend formatter accepts plain dates, time-suffixed dates and
   array-form dates.

This was verified with HDFC (15 Dec 2026) and Reliance (5 Oct 2026).

---

## 10. Testing and Results

Detailed evidence is in `docs/TESTING.md`. The machine-readable result set is in
`docs/testing_results.json`.

### 10.1 Test Environment

| Item | Value |
| --- | --- |
| Date | 13 December 2026 |
| OS | Windows |
| Database | MySQL 8.0, `scholarship_db` |
| Backend | Spring Boot 4.1.2, Java 27, port 8080 |
| Frontend | Python server, port 5500 |
| Browser | Desktop Chrome + 390 px iframe viewport |
| Live data | 30 scholarships, 88 rules, 26 providers, 9 categories, 7 sources, 17 levels |

### 10.2 Test Profiles

Fourteen API profiles covered every level group and the important route cases.

| Profile | Total | Potentially eligible | Needs information | Not eligible |
| --- | ---: | ---: | ---: | ---: |
| Class 1 · OBC · low income | 1 | 0 | 1 | 0 |
| Class 5 · SC · low income | 1 | 0 | 1 | 0 |
| Class 8 · ST · ₹1–2.5 L · 78% | 1 | 0 | 1 | 0 |
| Class 9 · OBC · 80% | 4 | 0 | 4 | 0 |
| Class 10 · General · 85% | 4 | 0 | 0 | 4 |
| Class 11 · SC · 78% | 8 | 0 | 5 | 3 |
| Class 12 · General · 90% | 8 | 0 | 2 | 6 |
| Diploma · DCET · fresh · 75% | 12 | 0 | 8 | 4 |
| ITI · SC · fresh · 70% | 6 | 0 | 4 | 2 |
| UG · KCET · fresh · 85% | 26 | 3 | 15 | 8 |
| UG · DCET · renewal · 70% | 26 | 0 | 15 | 11 |
| PG · Other route · 80% | 7 | 1 | 3 | 3 |
| Other course · General · 75% | 0 | 0 | 0 | 0 |
| UG · KCET · no marks | 26 | 0 | 18 | 8 |

### 10.3 Key Results

- **Exact levels work.** Class 9 + OBC returns 4 records, while Class 1, 5 and 8
  return 1 each.
- **KCET and DCET are separate.** UG KCET fresh has 3 potentially eligible;
  UG DCET renewal has 0. Reliance is first in both lists but is not eligible in the
  DCET renewal case.
- **Missing marks are honest.** The no-marks UG profile produces 0 potentially
  eligible and 18 needs-more-information results.
- **Other course is honest.** It returns 0 and the UI shows “No matching
  scholarships yet”.
- **Reliance is first.** This is true for UG results, whether eligible or not.

### 10.4 Catalogue and Date Tests

- Browse shows 30 scholarships.
- Class 9 + OBC filter returns 4 records.
- Reliance deadline displays as **5 Oct 2026**.
- HDFC deadline displays as **15 Dec 2026**.
- No `NaN` appears in dates.
- HDFC details modal shows Apply Now, Official Website and Deadline 15 Dec 2026.

### 10.5 Analytics Tests

| Metric | Value |
| --- | ---: |
| Scholarships | 30 |
| Providers | 26 |
| Open now | 3 |
| Open-now note | 2 dated · 1 round-the-year |
| Government / private | 18 / 12 |
| Verified / re-verified | 3 / 27 |
| Upcoming deadlines | 2 |
| Level bars | 17 |

### 10.6 DBMS Page Tests

- 11 sections and 11 navigation links.
- ER image loads with natural width 1340 px.
- Live counts show 30 / 26 / 9 / 7 / 88.
- Schema table and six code blocks render.
- Both views are documented.

### 10.7 Responsive Tests

A 390 px viewport was used for the real pages.

| Page | Scroll width | Client width | Page overflow |
| --- | ---: | ---: | --- |
| Browse | 375 | 375 | No |
| Analytics | 375 | 375 | No |
| DBMS Concepts | 375 | 375 | No |
| Search form | 375 | 375 | No |
| Search results | 375 | 375 | No |

Result cards were 343 px wide, the fact grid became one column and buttons wrapped.
Long tables and code blocks scroll inside their own containers. A long workbook
filename in the DBMS page required `overflow-wrap: anywhere`; after the fix the
page no longer overflows.

### 10.8 Authentication and LAN Tests

Email/password lifecycle:

- Register, login, `/me`, password change, old-password rejection, new-password
  login and logout all returned the expected statuses.
- A revoked or invalid token returned `401`.
- The session token was random and 96 characters; only its SHA-256 hash was
  stored in `user_sessions`.
- Temporary test users and their reset tokens were deleted afterwards.

Forgot password:

- Unknown emails returned the same generic response and no reset link, avoiding
  account enumeration.
- A loopback request received a local one-time link when SMTP was not configured;
  the browser page displayed that link and the masked account email.
- The reset token was accepted once, then rejected after use. An invalid token
  and a token expired in the database were both rejected.
- A successful reset replaced the password, rejected the old password, accepted
  the new password and revoked the user's previous session.
- An immediate second request for the same account was throttled, and a second
  token invalidated the first token.
- `password_reset_tokens` contained no rows after cleanup.

Google verification and linking:

- Valid RS256 token accepted; invalid signature rejected with `401`.
- Audience, issuer, expiry and verified-email checks are enforced server-side.
- A verified Google email linked to an existing email/password account as
  `provider=BOTH` with the same user id and search history.
- A Google-only account set a password and then logged in with email/password.
- Temporary local JWKS, keys and scripts were removed after the test.

Existing data:

- `lakshmick1804@gmail.com` (user id 1) kept its Google identity and all 6 search
  rows while gaining password support.

LAN:

- CORS preflight from `http://192.168.0.109:5500` returned
  `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: POST`.
- LAN frontend `http://192.168.0.109:5500/browse.html` returned HTTP 200.
- LAN API returned 30 scholarships and 88 rules.
- TCP ports 5500 and 8080 were open.
- The old `10.50.92.79` address was no longer current; `ipconfig` must be checked
  before sharing a phone URL.

### 10.9 Database Rebuild Test

A temporary database `scholarship_db_rebuild_test` was created and dropped. The
live database was not modified.

| Stage | Scholarships | Rules | Providers | Categories | Sources | Levels |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Live before | 30 | 88 | 26 | 9 | 7 | 17 |
| After `schema.sql` | 30 | 88 | 26 | 9 | 7 | 17 |
| After import SQL | 30 | 88 | 26 | 9 | 7 | 17 |
| Live after | 30 | 88 | 26 | 9 | 7 | 17 |

Both views were present. Curated rows 1–3 remained VERIFIED/CURATED. Imported rows
remained TO_BE_REVERIFIED. This test also found and fixed a UTF-16 encoding
problem in an earlier `schema.sql`; the delivered file is UTF-8 without NUL bytes.

### 10.10 Test Gaps

- No physical phone browser was available. LAN endpoints and 390 px layouts were
  tested instead.
- Google sign-in on a LAN origin was not tested.
- No load test or penetration test was performed.
- Imported rows were not independently re-verified beyond the workbook.
- Some schemes have an unknown application status by design.
- Real password-reset email delivery requires SMTP credentials. The reset flow
  was exercised end to end through the localhost fallback; the SMTP send path is
  implemented but was not tested against a live mail server.

---

## 11. Security, Privacy and Ethics

### 11.1 Data Minimisation

The project collects only:

- education level and current class;
- state;
- social category;
- income **range**;
- marks;
- gender;
- institute type;
- admission route;
- course, branch and year;
- fresh/renewal status.

It does **not** collect:

- Aadhaar number;
- bank account or IFSC details;
- private documents;
- passwords for other websites;
- exact family income;
- home address or phone number.

### 11.2 Anonymous Search Logging

`student_searches` stores a profile summary and result count, not a name or email.
The `user_id` is nullable. If logging fails, the search still succeeds. This
supports catalogue improvement without storing sensitive identity data.

### 11.3 Password Storage

New and upgraded passwords use **PBKDF2-HMAC-SHA256** with a random per-user salt
and 210,000 iterations. Legacy SHA-256 hashes still verify and are upgraded to
PBKDF2 on the next successful login. Plain-text passwords are never stored.

### 11.4 Sessions and Google Verification

Login returns a random opaque 256-bit session token. The browser sends it as
`Authorization: Bearer <token>`; the backend stores only its SHA-256 hash in
`user_sessions`, validates expiry/revocation on every protected request, and
supports logout and password-change revocation. Sessions last 7 days and each
user may have at most 10 active sessions.

Google Sign-In is never trusted from the browser. The backend verifies the ID
token's RS256 signature against Google's JWKS and checks the issuer, audience,
expiry and `email_verified` claim. A verified Google email links to the existing
account with that email instead of creating a duplicate.

### 11.5 Password Reset

A reset request creates a random 256-bit token. The database stores only its
SHA-256 hash in `password_reset_tokens`. Tokens expire after 30 minutes, are
single-use, and all older tokens for the account are deleted when a new one is
created. Requests have a 60-second cooldown. A successful reset revokes every
active session for that account.

When SMTP is configured, the link is emailed and is never returned in the API
response. On a loopback request, if email is unavailable and
`APP_PASSWORD_RESET_DEV_LINK=true`, the link is returned to the page for local
demonstration. The production setting is `false`. An unknown email receives the
generic response and no link; a known account that has requested a link in the
last 60 seconds receives a throttling message.

### 11.6 CORS

CORS is configured globally and defaults to `*` for local development so the
same frontend can be opened from `localhost` or a phone on the LAN. Set
`APP_CORS_ALLOWED_ORIGINS` to the deployed frontend origin in production.

### 11.7 Ethical Claims

The app never says:

- “You are selected.”
- “You will receive this scholarship.”
- “This scheme is definitely open.”

It says what the stored rules suggest and points the student to the official
source. The provider makes the final decision.

### 11.8 Human Verification

Imported records are not automatically trusted. A human must re-check the
official page and update the verification status and last-verified date. This is
the main safeguard against stale data.

---

## 12. Limitations

1. **Not an official portal.** The project is a matching aid, not a replacement
   for the provider's application system.
2. **Workbook-dependent.** The catalogue is only as current as the workbook and
   the official pages checked on 11 December 2026.
3. **Unverified imports.** 27 of 30 records are marked `TO_BE_REVERIFIED`.
4. **Unknown statuses.** 19 records have `UNKNOWN` application status. The UI does
   not pretend they are open.
5. **Conservative course matching.** A course-name rule may need a human to read
   the full scheme text.
6. **Real Google origin setup.** Real Google Sign-In from localhost/LAN remains
   blocked until the exact origins are registered in Google Cloud Console. The
   server verification and fallback UI were tested.
7. **No rate limiting.** Login, registration and Google exchange do not yet have
   production rate limiting or email verification.
8. **No physical phone test.** The LAN endpoints and responsive layout were tested,
   but a real phone/browser was not available.
9. **No load or penetration test.** Performance and security were not stress-tested.
10. **Demonstration search history.** The `student_searches` table contains
    anonymous rows created during testing.

---

## 13. Future Scope

- **Verified scholarship recipients and success stories:** a future version could
  let students voluntarily share verified outcomes, with consent, moderation and
  privacy controls. This feature is **not** implemented in the current project.
- Add a human verification workflow with an audit log for every status change.
- Add scheduled re-verification reminders and official-source change monitoring.
- Add registration/login rate limiting, email verification and a production
  secret manager.
- Add HTTPS deployment and restrict CORS to the real frontend origin.
- Add saved searches, email reminders and a calendar export.
- Add regional-language labels and screen-reader testing.
- Add indexes and query tuning if the catalogue grows beyond a few hundred rows.
- Add a mobile app wrapper or a PWA install flow.

---

## 14. Conclusion

The Scholarship Eligibility Finder shows how a DBMS project can be more than a
CRUD application. The database is normalised into providers, sources, levels,
categories, routes, scholarships, rules, users and anonymous searches. The
matching engine reads rules from the database, treats KCET and DCET separately,
distinguishes fresh and renewal applicants, and produces honest outcomes with
reasons.

The project also demonstrates data provenance. Curated records are separate from
imported records, imported rows are never auto-verified, stale “open” values are
corrected, and the UI shows verification status and last-verified dates. The
catalogue, analytics and DBMS Concepts pages make the SQL visible instead of
hiding it.

The authentication layer supports both email/password and Google Sign-In on one
account, with PBKDF2 password hashing, server-verified Google tokens and opaque
server-side sessions. Real Google Sign-In still needs the exact browser origins
registered in Google Cloud Console, and the project has no physical-phone or
load/penetration test. These are documented rather than hidden. Within its scope,
the project meets its main goal: help a student understand which scholarships may
fit, which need more information, and which are not eligible — without inventing
data or promising an official selection.

---

## 15. Appendices

### Appendix A — Run Commands

```powershell
# 1. Create the database
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS scholarship_db CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"

# 2. Load the full snapshot
cmd /c "mysql -u root -p scholarship_db < database\schema.sql"

# 3. Start the backend
cd backend
.\mvnw.cmd -o spring-boot:run

# 4. Start the frontend (second terminal)
cd ..\frontend
python serve.py
```

Open:

```text
http://localhost:5500/index.html
http://localhost:5500/browse.html
http://localhost:5500/analytics.html
http://localhost:5500/dbms.html
```

### Appendix B — Selected SQL

#### Verification counts

```sql
SELECT verification_status, COUNT(*) AS records
FROM scholarships
GROUP BY verification_status
ORDER BY records DESC;
```

#### Provider join

```sql
SELECT s.name, p.name AS provider, s.application_status
FROM scholarships s
JOIN providers p ON p.id = s.provider_id
ORDER BY s.name;
```

#### Many-to-many level filter

```sql
SELECT DISTINCT s.name
FROM scholarships s
JOIN scholarship_levels sl ON sl.scholarship_id = s.id
JOIN education_levels el ON el.id = sl.education_level_id
WHERE el.code = 'CLASS_9';
```

#### Category filter

```sql
SELECT DISTINCT s.name
FROM scholarships s
JOIN scholarship_categories sc ON sc.scholarship_id = s.id
JOIN categories c ON c.id = sc.category_id
WHERE c.name = 'OBC';
```

#### Aggregate by application status

```sql
SELECT application_status, COUNT(*) AS total
FROM scholarships
GROUP BY application_status;
```

#### View usage

```sql
SELECT * FROM v_scholarship_overview
ORDER BY name
LIMIT 10;
```

### Appendix C — Deliverables Checklist

| Deliverable | Location |
| --- | --- |
| Source code | `backend/`, `frontend/` |
| MySQL scripts | `database/schema.sql`, `database/migrate_*.sql` |
| Excel import script | `database/import_workbook.py` |
| Generated import SQL | `database/import_workbook_generated.sql` |
| SQL query file | `database/queries.sql` |
| ER diagram | `docs/er_diagram.svg` |
| README | `README.md` |
| Setup instructions | `docs/SETUP.md` |
| Testing evidence | `docs/TESTING.md`, `docs/testing_results.json` |
| Project report | `docs/PROJECT_REPORT.md` |
| Screenshots | `docs/screenshots/` |

---

## 16. References

1. MySQL 8.0 Reference Manual. Oracle Corporation.
   <https://dev.mysql.com/doc/refman/8.0/en/>
2. Spring Boot Reference Documentation. Broadcom / Spring.
   <https://docs.spring.io/spring-boot/docs/current/reference/html/>
3. MDN Web Docs. “Fetch API” and “Cross-Origin Resource Sharing (CORS).”
   <https://developer.mozilla.org/en-US/docs/Web/API/Fetch_API>
   <https://developer.mozilla.org/en-US/docs/Web/HTTP/CORS>
4. Oracle Java Documentation.
   <https://docs.oracle.com/en/java/>
5. Project workbook:
   `Scholarship_Eligibility_Finder_Structured_Database.xlsx`,
   worksheet **Unified Scholarship Master**.
6. Official provider pages recorded in the `official_sources` table and in each
   scholarship's `info_url`, `application_url` and `notification_url` fields.
7. Project SQL collection: `database/queries.sql`.
8. Project test evidence: `docs/TESTING.md` and `docs/testing_results.json`.
