# Scholarship Eligibility Finder

A college **DBMS micro-project** that helps students find scholarships they may be
eligible for. It combines a real MySQL database, a Spring Boot REST API and a
vanilla HTML/CSS/JavaScript frontend.

The project is deliberately honest about data quality:

- every scholarship is tagged **Verified**, **To be re-verified**, **Not confirmed**
  or **Archived**;
- imported workbook rows are **never** marked verified automatically;
- a result is shown as **Potentially eligible**, **Needs more information** or
  **Not eligible** — the app never claims that a student has been officially
  selected;
- if no catalogue record matches an exact class or level, the app says so
  instead of showing an unrelated scholarship.

> **Academic project notice:** scholarship rules, amounts and dates can change.
> Always confirm details on the official provider page before applying.

---

## 1. What the project does

| Area | What the student can do |
| --- | --- |
| Find Scholarships | Pick an exact class/level, fill in a short profile, and see grouped results with reasons |
| Browse | Search the full catalogue and filter by level, category, admission route, application status, provider type and verification status |
| Analytics | See live counts calculated by SQL: levels, providers, open schemes, deadlines, verification state |
| DBMS Concepts | Read the real ER diagram, relational schema, normalization notes, views, joins, subqueries and SQL used by the project |
| Student account | Register or log in before the personal search flow, and reset a forgotten password with a one-time link; Browse, Analytics and DBMS Concepts are public |
| Trust and privacy | See required documents, official links, last-verified dates and verification warnings; no Aadhaar, bank details or private documents are collected, and passwords are stored only as salted hashes |

### Supported levels

The catalogue uses exact education levels, not a single “school/college” bucket:

- Class 1, 2, 3, 4, 5
- Class 6, 7, 8
- Class 9, 10
- Class 11, 12
- Diploma
- ITI
- Undergraduate (UG)
- Postgraduate (PG)
- Other eligible courses

Admission route is a **separate** field: **KCET**, **DCET**, **Other** or
**Not applicable**. KCET and DCET are never treated as interchangeable.

### Current catalogue snapshot

| Measure | Count |
| --- | ---: |
| Active scholarships | 30 |
| Providers | 26 |
| Categories | 9 |
| Official sources | 7 |
| Matching rules | 88 |
| Education levels | 17 |
| Curated records (ids 1–3) | 3 |
| Workbook legacy imports | 22 |
| Workbook school imports | 5 |
| Application status OPEN | 3 |
| Application status CLOSED | 8 |
| Application status UNKNOWN | 19 |
| Verification VERIFIED | 3 |
| Verification TO_BE_REVERIFIED | 27 |
| Government / private | 18 / 12 |

The three curated records are Reliance Foundation Undergraduate Scholarships,
NSP Central Sector Scheme and Foundation For Excellence (FFE). Reliance is shown
first in UG results. The FFE record carries the FFE logo URL and falls back to a
text avatar if the remote image cannot load.

---

## 2. Technology stack

| Layer | Technology |
| --- | --- |
| Frontend | HTML5, CSS3, vanilla JavaScript, responsive layout |
| Backend | Java 27, Spring Boot 4.1.2, Spring Web MVC, Spring Data JPA, JDBC |
| Database | MySQL 8.0 (`scholarship_db`) |
| Build | Maven Wrapper (`mvnw.cmd`) |
| Excel ETL | Python 3.10 + `openpyxl` 3.1.5 |
| Development servers | Spring Boot on `8080`, Python no-cache server on `5500` |

---

## 3. Quick start

### Before you begin

Install these on the computer:

1. **MySQL 8.0** (MySQL Server and MySQL client).
2. **Java 27** (the project's `pom.xml` targets Java 27).
3. **Python 3.10+** (only for the small frontend server; `openpyxl` is needed only
   if you want to regenerate the import SQL from the Excel workbook).

Open a terminal in the project folder:

```text
C:\Projects\ScholarshipEligibilityFinder
```

### Step 1 — Create the database and load the snapshot

`schema.sql` is a **full snapshot**: it contains the table definitions, the current
30 scholarships, lookup rows and the two views. Loading it gives you a working
database immediately.

```powershell
# Create an empty database. The command asks for your MySQL password.
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS scholarship_db CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"

# Load the snapshot into that database.
cmd /c "mysql -u root -p scholarship_db < database\schema.sql"
```

You can also open `database/schema.sql` in MySQL Workbench and run it against
`scholarship_db`.

If you only want the empty structure (no rows), use
`database/backup/schema_v2_structure_only.sql` instead.

### Step 2 — Create your local backend configuration

The real `application.properties` is intentionally **not committed** because it
contains the MySQL password. Copy the safe example first:

```powershell
Copy-Item backend/src/main/resources/application.properties.example backend/src/main/resources/application.properties
```

Then edit the new file and set **your own** MySQL password:

```properties
spring.datasource.username=root
spring.datasource.password=YOUR_MYSQL_PASSWORD
```

Keep `application.properties` private; `.gitignore` already excludes it.
`ddl-auto=validate` means the backend will check the tables but will **not**
create or modify them. Load the schema first.

### Step 3 — Start the backend

```powershell
cd backend
.\mvnw.cmd -o spring-boot:run
```

- `-o` means “offline”. It works if the Maven dependencies are already cached.
  If it fails, remove `-o` and let Maven download them.
- The API starts at `http://localhost:8080`.
- Leave this terminal window open. Stop it with `Ctrl+C`.

### Step 4 — Start the frontend

Open a **second** terminal:

```powershell
cd frontend
python serve.py
```

`serve.py` sends `Cache-Control: no-store`, so you always see the latest
JavaScript and CSS. It listens on the network so a phone on the same Wi-Fi can
connect.

Open:

```text
http://localhost:5500/index.html
```

### Step 5 — Create an account and search

1. Register with a name, email and password (at least 8 characters), **or** use
   **Continue with Google**. Google and password sign-in work on the same account
   when the verified email matches.
2. Choose the exact class/level.
3. Fill in the short profile form.
4. Read the grouped results: **Potentially eligible**, **Needs more information**
   and **Not eligible**.
5. Use **Browse** to inspect the whole catalogue without logging in.
6. Use **Analytics** and **DBMS Concepts** for the live project evidence.
7. If you forget the password, use **Forgot password?** on the login page. With
   SMTP configured the one-time link is emailed; on localhost without SMTP the
   page shows the demo link instead.

### Optional — enable Google Sign-In

The repository already contains the project's public Google client ID. To use a
different OAuth client:

1. In Google Cloud Console, open **APIs & Services → Credentials → OAuth 2.0
   Client ID** for a **Web application**.
2. Under **Authorized JavaScript origins**, add every origin that serves the
   frontend, for example:

   ```text
   http://localhost:5500
   http://127.0.0.1:5500
   http://192.168.0.109:5500
   https://your-deployed-site.example
   ```

3. Set the client ID for the backend when needed:

   ```powershell
   $env:GOOGLE_CLIENT_ID="YOUR_CLIENT_ID.apps.googleusercontent.com"
   ```

The frontend reads the public client ID from `GET /api/auth/config`, so no
secret is placed in JavaScript. Google ID tokens are verified server-side. If
the current origin is not authorized, the page explains the problem and
email/password login remains available.

For an offline test only, `GOOGLE_JWKS_URI` can point at a local JWKS endpoint.
Do not use that override in normal development or deployment.

### Optional — enable password-reset email

Without SMTP, the forgot-password flow still works on the local machine: a
loopback request receives a one-time reset link directly on the page. This is
controlled by `APP_PASSWORD_RESET_DEV_LINK` and is intended for demos only.

To send real email, set these environment variables before starting the backend:

```powershell
$env:MAIL_HOST="smtp.example.com"
$env:MAIL_PORT="587"
$env:MAIL_USERNAME="your-smtp-user"
$env:MAIL_PASSWORD="your-smtp-password"
$env:MAIL_FROM="no-reply@example.com"
$env:APP_PASSWORD_RESET_DEV_LINK="false"
```

`MAIL_FROM` must be an address the mail provider allows you to send from. The
backend logs a warning, without the reset URL, if sending fails. In production,
set `APP_FRONTEND_URL` to the deployed frontend origin so the link points to the
right site. Never commit SMTP passwords.

---

## 4. Optional: refresh the catalogue from the Excel workbook

The workbook is the source of truth for imported records. It is not required to
run the app because `schema.sql` already contains the imported snapshot.

1. Place the workbook here:

   ```text
   database/Scholarship_Eligibility_Finder_Structured_Database.xlsx
   ```

   Or pass any path as an argument.

2. Generate the SQL:

   ```powershell
   python database/import_workbook.py "C:\path\to\Scholarship_Eligibility_Finder_Structured_Database.xlsx"
   ```

   This writes:

   ```text
   database/import_workbook_generated.sql
   ```

3. Review the generated file. It is wrapped in `START TRANSACTION` / `COMMIT` and
   keeps the three curated records instead of duplicating them.

4. Apply it:

   ```powershell
   cmd /c "mysql -u root -p scholarship_db < database\import_workbook_generated.sql"
   ```

### Import rules enforced by the script

- Never invent a name, amount, deadline, income limit or URL.
- Unknown values stay `NULL` instead of being guessed.
- Imported records are marked `TO_BE_REVERIFIED`, never `VERIFIED`.
- The curated records (Reliance, NSP CSSS, FFE) are updated, not duplicated.
- `record_origin` records whether a row is `CURATED`, `LEGACY_IMPORT` or
  `SCHOOL_IMPORT`.
- Stale “open” values from the workbook are corrected honestly. For example,
  Reliance is stored as `CLOSED`; NSP CSSS and FFE are `UNKNOWN` with their old
  dates cleared.

---

## 5. Verification and result labels

### Verification status (data quality)

| Stored value | Displayed as | Meaning |
| --- | --- | --- |
| `VERIFIED` | Verified | Checked by the project against the official source |
| `TO_BE_REVERIFIED` | To be re-verified | Imported or older data that a human must check again |
| `NOT_CONFIRMED` | Not confirmed | The source is unclear or incomplete |
| `ARCHIVED` | Archived | Preserved for history, not shown as an active option |

### Match outcome (personal result)

| Stored value | Displayed as | Meaning |
| --- | --- | --- |
| `POTENTIALLY_ELIGIBLE` | Potentially eligible | The stored rules match the profile, but the provider makes the final decision |
| `NEEDS_VERIFICATION` | Needs more information | A required answer or rule is missing; the student should check the official page |
| `NOT_ELIGIBLE` | Not eligible | At least one hard rule is not met; the reason is shown |

The app never says “you are selected”. It only compares the profile with the
stored rules and explains the result.

### Apply Now rules

The **Apply Now** button appears only when:

1. `application_status = 'OPEN'`, and
2. `application_url` is a complete `http://` or `https://` URL.

**Official Website** and **Official Notification** are shown separately. A past
deadline is not displayed as open. If the stored deadline has passed, the result
warns that the data may be stale.

---

## 6. Database design at a glance

- 16 base tables and 2 views.
- Primary keys, foreign keys, unique keys and enum-style domain constraints.
- Many-to-many links for levels, categories and admission routes.
- A `scholarship_rules` table stores the actual matching rules, so the matcher
  reads data instead of hard-coding scholarship names.
- `student_searches` stores a privacy-safe profile summary and result count; it
  never stores a name, email, Aadhaar number, bank detail or document.

Key tables:

```text
providers, official_sources, education_levels, states, categories,
admission_routes, institution_types, scholarships, scholarship_levels,
scholarship_categories, scholarship_admission_routes, scholarship_rules,
users, user_sessions, password_reset_tokens, student_searches
```

Views:

```text
v_scholarship_overview, v_active_applications
```

The complete ER diagram is at `docs/er_diagram.svg`. The same diagram is embedded
in the **DBMS Concepts** page.

### Normalization summary

- **1NF:** columns hold atomic values. Workbook lists such as “OBC, SC, ST” are
  split into rows in junction tables.
- **2NF:** junction tables use composite primary keys and have no non-key
  attribute that depends on only one part of the key.
- **3NF:** providers, categories, levels, routes, institution types and official
  sources are separate lookup tables; `scholarships` references them by foreign
  key instead of repeating their full descriptions.

A few display-only text fields (for example `provider_name` and `amount_text`)
are retained to preserve the exact workbook wording. They are used for display
and audit, while the normalized foreign keys and numeric fields are used for
filtering and matching. This is a documented, controlled duplication rather than
a hidden dependency.

---

## 7. API endpoints

| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/api/education-levels` | Exact class/level list |
| `GET` | `/api/states` | State and union-territory list |
| `GET` | `/api/meta` | Providers, categories, routes, statuses, sources and live counts |
| `POST` | `/api/scholarships/search` | Personal eligibility search |
| `GET` | `/api/scholarships` | Paginated catalogue with optional filters |
| `GET` | `/api/scholarships/{id}` | Full details for one scholarship |
| `GET` | `/api/analytics` | SQL aggregate counts and charts |
| `GET` | `/api/auth/config` | Public Google client ID and password policy |
| `POST` | `/api/auth/register` | Email/password registration |
| `POST` | `/api/auth/login` | Email/password login |
| `POST` | `/api/auth/google` | Google ID token verified on the server |
| `GET` | `/api/auth/me` | Validate the bearer session and return the profile |
| `POST` | `/api/auth/logout` | Revoke the current session |
| `POST` | `/api/auth/password` | Set a first password or change an existing one |
| `POST` | `/api/auth/password-reset/request` | Request a one-time password-reset link |
| `GET` | `/api/auth/password-reset/check` | Validate a reset token before showing the form |
| `POST` | `/api/auth/password-reset/confirm` | Set a new password with a valid reset token |

Authenticated calls send `Authorization: Bearer <session-token>`. The token is
random and opaque; only its SHA-256 hash is stored in `user_sessions`.

Useful catalogue filters:

```text
q, levelId, governmentCategory, providerType, category, admissionRoute,
applicationStatus, verificationStatus, stage, page, size
```

Example:

```text
GET http://localhost:8080/api/scholarships?levelId=9&category=OBC
```

---

## 8. Project structure

```text
ScholarshipEligibilityFinder/
├── backend/                     Spring Boot API
│   ├── src/main/java/com/scholarship/finder/
│   │   ├── controller/          REST controllers
│   │   ├── dto/                 Request and response objects
│   │   ├── model/               JPA entities
│   │   ├── repository/          Spring Data repositories
│   │   └── service/             Auth and matching services
│   └── src/main/resources/application.properties.example
├── database/
│   ├── schema.sql               Public MySQL snapshot (schema + data + views)
│   ├── queries.sql              33 documented DBMS queries
│   ├── import_workbook.py       Excel → SQL generator
│   ├── import_workbook_generated.sql
│   ├── migrate_001_add_columns_and_rf_ug.sql
│   ├── migrate_002_expand_schema.sql
│   ├── migrate_003_auth_sessions.sql
│   ├── migrate_004_password_resets.sql
│   └── backup/
├── frontend/
│   ├── index.html / script.js  Search flow
│   ├── auth.html / auth.js     Register and login
│   ├── forgot-password.html / forgot-password.js
│   ├── reset-password.html / reset-password.js
│   ├── browse.html / browse.js Catalogue
│   ├── analytics.html / analytics.js
│   ├── dbms.html / dbms.js     DBMS Concepts page
│   ├── style.css
│   └── serve.py                No-cache development server
├── docs/
│   ├── er_diagram.svg
│   ├── SETUP.md
│   ├── TESTING.md
│   ├── PROJECT_REPORT.md
│   ├── testing_results.json
│   └── screenshots/
├── logs/
└── README.md
```

---

## 9. Testing summary

Detailed evidence is in [`docs/TESTING.md`](docs/TESTING.md). Highlights:

- 14 API profiles covering Class 1–12, Diploma, ITI, UG, PG and Other.
- UG + KCET + General + 85% → 26 assessed: 3 potentially eligible,
  15 need more information, 8 not eligible; Reliance Foundation is first.
- UG + DCET + renewal → Reliance and other first-year-only schemes are
  `NOT_ELIGIBLE`; the app does not treat DCET as KCET.
- Class 9 + OBC → 4 matching records; exact class selection works.
- Other course → 0 records and an honest “No matching scholarships yet” message.
- Browse shows 30 records, real dates (for example HDFC **15 Dec 2026**), and no
  `NaN` dates.
- Analytics shows 30 scholarships, 26 providers, 3 open schemes
  (2 dated deadlines + 1 round-the-year), 18 government / 12 private,
  3 verified / 27 to be re-verified.
- The DBMS Concepts page loads the real ER diagram and live counts.
- At 390 px width, Browse, Analytics, the search form and result cards have no
  page-level horizontal overflow.
- A temporary database was rebuilt from `schema.sql`, then the generated import
  SQL was applied; all counts matched and the live database was unchanged.
- Register → login → `/me` → password change → old-password rejection →
  new-password login → logout works locally. An invalid or revoked token returns
  `401`. The auth CORS preflight accepts a LAN origin.
- Forgot password was tested through the API and browser: unknown email returned
  a generic response, a localhost fallback link appeared when SMTP was absent,
  valid token accepted, invalid/used/expired tokens rejected, old password
  rejected, new password accepted, and old sessions revoked. Temporary users and
  reset tokens were removed afterwards.
- Google ID tokens were verified against a local test JWKS: a valid token was
  accepted, an existing email/password account was linked as `BOTH` with the same
  user id and search history, email login still worked afterwards, and an
  invalid signature returned `401`.
- A Google-only test account set a password from Account settings and then signed
  in with email/password. The existing `lakshmick1804@gmail.com` account kept its
  Google identity and all 6 search records while gaining password support.

### Manual phone/LAN note

The frontend server listens on `0.0.0.0:5500` and the backend on port `8080`.
On the test machine the current Wi-Fi address was `192.168.0.109`, so a phone on
the same Wi-Fi could open:

```text
http://192.168.0.109:5500/index.html
```

The IP can change. Run `ipconfig` to find the current IPv4 address. If the phone
cannot connect, allow TCP ports **5500** and **8080** through Windows Firewall
for the active network profile. Full instructions are in
[`docs/SETUP.md`](docs/SETUP.md).

---

## 10. Privacy and security

- The form collects only what the matching rules need: level, state, category,
  income range (not an exact income), marks, gender, institute type, admission
  route, course/branch/year and fresh/renewal status.
- It does **not** collect Aadhaar, bank details, passwords for other sites,
  private documents, or exact family income.
- `student_searches` stores an anonymous profile summary and result count, not a
  name or email.
- Passwords use salted **PBKDF2-HMAC-SHA256** (210,000 iterations). Legacy
  SHA-256 hashes still verify and are upgraded to PBKDF2 on the next login.
- Sign-in creates a random 256-bit session token. The database stores only its
  SHA-256 hash, with a 7-day expiry, revocation on logout, a maximum of 10 active
  sessions per user and revocation of other sessions after a password change.
- Password-reset tokens are also random 256-bit values stored only as SHA-256
  hashes. They expire after 30 minutes, are single-use, survive only for the
  account that requested them, and all sessions are revoked after a reset. The
  request endpoint has a 60-second cooldown and returns the same message for
  unknown emails.
- When SMTP is absent, a reset link is returned only for loopback requests and
  only while `APP_PASSWORD_RESET_DEV_LINK=true`. Set it to `false` in production;
  real email requires the SMTP environment variables.
- Google ID tokens are verified **on the server** against Google's JWKS:
  signature, issuer, audience, expiry and verified email are checked. The browser
  is never trusted to assert an identity.
- A verified Google email links to the existing account with that email instead
  of creating a duplicate. `provider` is `LOCAL`, `GOOGLE` or `BOTH`.
- Local development uses HTTP. A real deployment must use HTTPS and set
  `APP_CORS_ALLOWED_ORIGINS` to the deployed frontend origin.
- Google Sign-In also requires the frontend origin (for example
  `http://localhost:5500`) to be listed under **Authorized JavaScript origins**
  for the OAuth client in Google Cloud Console. If it is not listed, the page
  shows a clear fallback message and email/password login still works.
- The database password lives in your local `application.properties`, which is
  excluded by `.gitignore`. The repository ships `application.properties.example`
  with a placeholder instead.
- The committed `schema.sql` is a public snapshot with account password hashes
  blanked. The live database keeps the real hashes; use
  `database/reset_password.py` if you need to reset a local password after
  rebuilding from the public snapshot.

---

## 11. Limitations

- The catalogue is only as current as the workbook and the official sources
  checked on 11 December 2026. “To be re-verified” means exactly that.
- The app is a rule-based matching aid, not an official application portal.
- Some imported rows contain `UNKNOWN` application status or no confirmed
  deadline. The UI does not pretend those are open.
- Exact course-name matching is conservative. A student may need to read the
  scheme's course eligibility text.
- Real Google Sign-In on localhost is blocked until the Google Cloud OAuth
  client lists the local origins. Server-side token verification and account
  linking were tested with a local JWKS.
- Real password-reset email delivery needs SMTP credentials. The localhost
  fallback was tested end to end, but the SMTP send path was not tested against a
  live mail server.
- Real-phone browser testing, load testing and a production security review are
  outside the current test scope.

---

## 12. Future scope

- **Verified scholarship recipients and success stories:** a future version could
  let students voluntarily share verified outcomes, with consent and moderation.
  This is not implemented now.
- Add a human verification workflow with an audit log for every status change.
- Add scheduled re-verification reminders and source-change monitoring.
- Add HTTPS deployment, rate limiting, email verification and a production
  secret manager for OAuth/database credentials.
- Add saved searches, email reminders and a mobile app wrapper.
- Add more regional-language labels and accessibility testing with screen
  readers.

---

## 13. Documentation map

| Document | Contents |
| --- | --- |
| [`docs/SETUP.md`](docs/SETUP.md) | Beginner-friendly installation, MySQL, run, LAN and troubleshooting |
| [`docs/TESTING.md`](docs/TESTING.md) | Test environment, 14 profiles, API/UI/layout/rebuild evidence |
| [`docs/PROJECT_REPORT.md`](docs/PROJECT_REPORT.md) | Formal micro-project report |
| [`docs/er_diagram.svg`](docs/er_diagram.svg) | ER diagram |
| [`database/queries.sql`](database/queries.sql) | 33 documented DBMS queries |
| [`database/schema.sql`](database/schema.sql) | Full database snapshot |

---

## 14. Attribution

Scholarship names, provider names and official URLs belong to their respective
providers. The workbook supplied for the college project was used as the import
source. Always use the official provider page for the final decision.
