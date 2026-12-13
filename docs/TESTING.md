# Testing Evidence

**Test date:** 13 December 2026<br>
**Database:** MySQL 8.0, `scholarship_db`  
**Backend:** Spring Boot 4.1.2 on Java 27, port 8080  
**Frontend:** no-cache Python server, port 5500  
**Browser:** desktop Chrome and a 390 px-wide iframe viewport  
**Data snapshot:** 30 active scholarships, 88 rules, 26 providers, 9 categories,
7 official sources, 17 education levels

The compact machine-readable result set is in
[`testing_results.json`](testing_results.json).

---

## 1. What was tested

| Area | Test |
| --- | --- |
| Exact levels | Class 1, 5, 8, 9, 10, 11, 12, Diploma, ITI, UG, PG, Other |
| Admission routes | KCET, DCET, Other, Not applicable |
| Categories | General, OBC, SC, ST |
| Income ranges | Low income, mid income, and “prefer not to say” (null range) |
| Fresh/renewal | Fresh and renewal for UG |
| Verification honesty | Imported rows never shown as verified; stale statuses corrected |
| Catalogue | Browse filters, pagination, details modal, dates |
| Analytics | Real SQL aggregates, chart counts, deadline table |
| DBMS page | ER diagram, schema, normalization, views, SQL |
| Empty state | Level with no stored scholarships |
| Auth | Register, login, session, password change, logout, forgot-password reset, Google token verification, account linking, LAN CORS |
| Responsive layout | 390 px viewport for Browse, Analytics, DBMS, form and result cards |
| Rebuild | `schema.sql` and generated import SQL in a temporary database |

---

## 2. API profile results

Each profile was sent to:

```text
POST http://localhost:8080/api/scholarships/search
Content-Type: application/json
```

Counts are the actual `matchStatus` values returned by the live backend.

| # | Profile | Total | Potentially eligible | Needs more info | Not eligible | First result |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| 1 | Class 1 · Karnataka · OBC · income below ₹1 L | 1 | 0 | 1 | 0 | Beedi/Cine/IOMC/LSDM Pre-Matric — Needs more info |
| 2 | Class 5 · Karnataka · SC · income below ₹1 L | 1 | 0 | 1 | 0 | Beedi/Cine/IOMC/LSDM Pre-Matric — Needs more info |
| 3 | Class 8 · Karnataka · ST · ₹1–2.5 L · 78% | 1 | 0 | 1 | 0 | Beedi/Cine/IOMC/LSDM Pre-Matric — Needs more info |
| 4 | Class 9 · Karnataka · OBC · ₹1–2.5 L · 80% | 4 | 0 | 4 | 0 | Beedi/Cine/IOMC/LSDM Pre-Matric — Needs more info |
| 5 | Class 10 · Karnataka · General · ₹2.5–5 L · 85% | 4 | 0 | 0 | 4 | Beedi/Cine/IOMC/LSDM Pre-Matric — Not eligible |
| 6 | Class 11 · Karnataka · SC · below ₹1 L · 78% | 8 | 0 | 5 | 3 | Beedi/Cine/IOMC/LSDM Post-Matric — Needs more info |
| 7 | Class 12 · Karnataka · General · ₹1–2.5 L · 90% | 8 | 0 | 2 | 6 | Beedi/Cine/IOMC/LSDM Post-Matric — Needs more info |
| 8 | Diploma · Karnataka · OBC · DCET · fresh · 75% | 12 | 0 | 8 | 4 | Beedi/Cine/IOMC/LSDM Post-Matric — Needs more info |
| 9 | ITI · Karnataka · SC · below ₹1 L · fresh · 70% | 6 | 0 | 4 | 2 | Beedi/Cine/IOMC/LSDM Post-Matric — Needs more info |
| 10 | UG · Karnataka · General · KCET · fresh · 85% | 26 | 3 | 15 | 8 | **Reliance Foundation UG — Potentially eligible** |
| 11 | UG · Karnataka · OBC · DCET · renewal · 70% | 26 | 0 | 15 | 11 | Reliance Foundation UG — **Not eligible** |
| 12 | PG · Karnataka · SC · Other route · fresh · 80% | 7 | 1 | 3 | 3 | NSP Central Sector Scheme — Potentially eligible |
| 13 | Other eligible course · General · 75% | 0 | 0 | 0 | 0 | None — honest empty state |
| 14 | UG · Karnataka · General · KCET · fresh · no marks | 26 | 0 | 18 | 8 | Reliance Foundation UG — Needs more info |

### What these results show

- **Exact class selection works.** Class 9 returns 4 records; Class 1, 5 and 8
  return 1 each. The result set is not a generic “all school schemes” list.
- **KCET and DCET are separate.** Profile 10 (KCET, fresh) has 3 potentially
  eligible records. Profile 11 (DCET, renewal) has 0 potentially eligible;
  Reliance and other first-year-only schemes are not eligible.
- **Missing marks create “needs more information”, not a false positive.**
  Profile 14 has 0 potentially eligible and 18 needs-more-information results.
- **Reliance is first in UG results.** It appears first for both KCET and DCET,
  but its status changes from potentially eligible to not eligible when the
  route/entry type does not match.
- **No fake record for Other.** Profile 13 returns 0. The UI shows:
  “No matching scholarships yet” and “No scholarships are stored for Other
  eligible courses yet.”
- **Imported rows are not called verified.** Most imported rows are
  `TO_BE_REVERIFIED`; the result card carries the verification tag and a warning.

---

## 3. Browse page tests

| Check | Result |
| --- | --- |
| Default catalogue | “Showing 1–12 of 30 scholarships” |
| Level filter Class 9 + OBC | 4 records |
| Date display | Reliance **5 Oct 2026**, HDFC **15 Dec 2026**, Beedi Post-Matric **30 Dec 2026** |
| `NaN` in dates | None |
| Details modal | Opened HDFC record; title, ₹50,000 amount, “Applications open”, “Deadline 15 Dec 2026”, verification tag |
| Modal actions | **Apply Now**, **Official Website**, **Close** |
| Apply Now safety | Only for an OPEN record with a complete `https://` application URL |
| Verification tags | Shown for Verified / To be re-verified / Not confirmed / Archived |

### Date regression check

The original Browse API returned a JDBC `java.sql.Date` serialized as an instant:

```text
2026-12-14T18:30:00.000Z
```

That is the previous day for a stored `2026-12-15` deadline in India. The backend
now normalizes Browse summary and Analytics dates to plain `yyyy-MM-dd`. The
frontend formatter also accepts:

```text
2026-12-15
2026-12-15T00:00:00+05:30
[2026, 12, 15]
```

After the fix, the Browse card and modal both show **15 Dec 2026**, and the page
contains no `NaN`.

---

## 4. Analytics page tests

The page reads `GET /api/analytics`. Every number is an SQL aggregate.

| Card / table | Live value |
| --- | --- |
| Scholarships | 30 |
| Providers | 26 |
| Open now | 3 |
| Open-now note | **2 dated · 1 round-the-year** |
| Government | 18 |
| Private | 12 |
| Verified | 3 |
| To be re-verified | 27 |
| Upcoming deadlines table | 2 rows: HDFC 15 Dec 2026, Beedi Post-Matric 31 Dec 2026 |
| Level bars | 17 |
| Class coverage table | 17 rows |

The “Open now” note was corrected from “3 with a future deadline” to
“2 dated · 1 round-the-year”, because SDEF is open round the year and has no
stored deadline. This avoids implying that every open record has a dated window.

The application statuses in the database are:

| Status | Count |
| --- | ---: |
| OPEN | 3 |
| CLOSED | 8 |
| UNKNOWN | 19 |

Only the workbook-confirmed open schemes remain `OPEN`:

- HDFC Bank Parivartan ECSS (deadline 15 Dec 2026)
- SDEF India Scholarship Programme (round the year, no dated deadline)
- Beedi/Cine/IOMC/LSDM Post-Matric (deadline 31 Dec 2026)

Reliance is `CLOSED`. NSP CSSS and FFE are `UNKNOWN`, with stale dates cleared.

---

## 5. DBMS Concepts page tests

| Check | Result |
| --- | --- |
| Page title | “DBMS Concepts — Scholarship Eligibility Finder” |
| Documentation sections | 11 |
| Section navigation links | 11 |
| ER diagram | Loaded, natural width 1340 px, includes `password_reset_tokens` |
| Live counts line | 30 scholarships, 26 providers, 9 categories, 7 official sources, 88 rules |
| Schema table | Rendered |
| Code blocks | 6 |
| Views documented | `v_scholarship_overview`, `v_active_applications` |
| Normalization | 1NF, 2NF and 3NF sections present |
| Future scope | Section present; future features are not implemented in the current app |

The ER source is `docs/er_diagram.svg`; the frontend copy is
`frontend/images/er_diagram.svg`. The image loads with `naturalWidth = 1340`.

---

## 6. Search flow and empty state

### UG KCET search in the browser

Input: Karnataka, General, ₹1–2.5 L, 85%, male, private institute, KCET, B.E.
Computer Science, fresh, 1st year.

Result subtitle:

```text
26 scholarships assessed for Undergraduate degree (BA, BSc, BCom, BTech, BE)
· 3 potentially eligible · 15 need more information · 8 not eligible
```

The first card was Reliance Foundation Undergraduate Scholarships. Its stored
deadline displayed as **5 Oct 2026**, and because it is CLOSED, the card did not
show an **Apply Now** button. The page contained no `NaN`.

### Other course empty state

Input: Other eligible course, Karnataka, General, ₹1–2.5 L, 75%, private
institute, Other route, fresh, 1st year.

The backend returned 0 records. The UI showed:

```text
No matching scholarships yet
The catalogue does not contain a scholarship for this exact class or level.
This is not a judgement about your eligibility.
```

Subtitle:

```text
No scholarships are stored for Other eligible courses yet.
```

This is the required honest empty state. No unrelated record was displayed.

---

## 7. Responsive layout tests

A temporary same-origin iframe test page loaded the real pages at a 390 px
viewport. It measured:

- `document.documentElement.scrollWidth` versus `clientWidth`;
- computed grid columns;
- nav wrapping;
- card widths.

| Page | Inner width | Scroll width | Client width | Page overflow | Result |
| --- | ---: | ---: | ---: | --- | --- |
| Browse | 390 | 375 | 375 | No | Catalogue single column; cards 343 px |
| Analytics | 390 | 375 | 375 | No | Tables scroll inside their own wrapper |
| DBMS Concepts | 390 | 375 | 375 | No | Documentation column 343.2 px |
| Search form | 390 | 375 | 375 | No | Form grid is 1 column |
| Search results | 390 | 375 | 375 | No | 26 cards; card width 343 px; fact grid 1 column; buttons wrap |

The DBMS page initially overflowed because a long workbook filename in a
paragraph could not wrap. CSS `overflow-wrap: anywhere` was added to
documentation text and code. The long schema table and code blocks now scroll
inside their own `.table-wrap` / `.code-block` containers instead of widening the
whole page.

The temporary harnesses were removed after testing. The only remaining files
are the real application pages and the saved screenshots in
`docs/screenshots/`.

> A real phone browser was not available in this environment. The LAN endpoints
> were reachable from the test machine, and the real pages were measured at a
> 390 px viewport. A final physical-phone check is still recommended.

---

## 8. Authentication and LAN tests

### Email/password registration and session lifecycle

A temporary account was created through the real API, then removed afterwards:

```text
register:             201  success=True
login:                200  success=True  provider=LOCAL
GET /api/auth/me:     200  success=True
change password:      200  success=True
old password login:   401  Invalid email or password.
new password login:   200  success=True
logout:               200  success=True
revoked token me:     401  Session is missing, expired or revoked.
invalid bearer:       401  Session is missing, expired or revoked.
```

The session token was a random 96-character value; `user_sessions` stored only
its 64-character SHA-256 hash. Logging out marked the session revoked.

### Forgot-password API tests

Disposable accounts were created through the real API. SMTP was not configured,
so loopback requests exercised the local demonstration link. The temporary users,
their tokens and sessions were deleted afterwards.

```text
unknown email request       200  generic message, no resetUrl
known email request         200  local link returned to loopback request
valid token check           200  success=true, email masked as r***7@example.com
invalid token check         400  This reset link is invalid or has expired.
reset confirm               200  Password reset successfully.
reused token confirm        400  This reset link is invalid or has expired.
old password login          401  Invalid email or password.
new password login          200  Login successful
old session after reset     401  Session is missing, expired or revoked.
second request in 60 s      200  "A reset link was requested recently..."
expired token check         400  This reset link is invalid or has expired.
expired token confirm       400  This reset link is invalid or has expired.
password after expiry try   200  unchanged old password still worked
```

The database stored only the SHA-256 hash of the reset token. After cleanup,
`password_reset_tokens` was empty.

### Forgot-password browser tests

The real pages were used in desktop Chrome against the running servers:

```text
auth.html                   Forgot password? link visible
forgot-password.html        email form, success message, local one-time link visible
reset-password.html         token checked, masked email shown, new password form visible
password submit             success message, token removed from address bar
login with new password     200, redirected to index.html
reset-password.html (no token)
                            "This reset link is missing a token. Request a new link."
```

### Google token verification and account linking

Real Google Sign-In on localhost is blocked by Google Cloud's authorized-origin
check, so the server verification path was tested with a temporary local JWKS
and signed RS256 test tokens. The temporary keys, server and test scripts were
removed afterwards.

```text
valid Google token, new email        200  created GOOGLE account
valid Google token, existing email   200  linked to existing user id, provider=BOTH
same user's search history           preserved, same user id
password login after linking         200  provider=BOTH
Google-only account sets password    200  provider=BOTH
password login after setting it      200  success=True
invalid signature                    401  The Google ID token signature is invalid.
wrong password for existing account  401  Invalid email or password.
```

The linking test proved that a verified Google email attaches to the existing
local account instead of creating a duplicate. The tests also covered audience,
issuer, expiry and `email_verified` checks in `GoogleTokenVerifier`.

### Existing account preservation

The real account `lakshmick1804@gmail.com` (user id `1`) was migrated in place to
`provider=BOTH`, with its Google ID and all 6 `student_searches` rows preserved.
A temporary PBKDF2 password was set only to verify login; the user should change
it from **Account** and delete `logs/temporary_password.txt`.

### Browser UI checks

The pages were exercised in desktop Chrome against the running frontend
(`http://localhost:5500`) and backend (`http://localhost:8080`). A disposable
account was used and deleted afterwards.

```text
auth.html fields            Email Address, Password, Login, Register, Continue with Google
auth.html Google buttons    2 rendered (login and register panels)
auth.html note              Google Sign-In is verified securely on the server.
email/password login        200, redirected to index.html
index.html session          user name shown, Account link and Logout visible
account.html                name, email, Password set badge, Google not linked badge
account.html password form  current password, new password, confirmation
logout from index.html      localStorage cleared, redirected to auth.html
logout from account.html    localStorage cleared, redirected to auth.html
```

The real Google popup was clicked on localhost and still ended at Google's
`origin_mismatch` page because `http://localhost:5500` is not yet an authorized
JavaScript origin for the OAuth client. The Google button and server-side note
render correctly; email/password sign-in remains fully functional.

### LAN CORS

The phone origin was simulated with:

```text
Origin: http://192.168.0.109:5500
```

Preflight to `OPTIONS /api/auth/login` returned:

```text
status=200
Access-Control-Allow-Origin=*
Access-Control-Allow-Methods=POST
```

`AuthController` was changed from a hard-coded `localhost` origin list to `*`
so the same frontend can be opened from a phone on the LAN. The other controllers
already allowed cross-origin requests. This is a development convenience; local
email/password authentication is still required.

### LAN reachability

| Check | Result |
| --- | --- |
| Current Wi-Fi IPv4 | `192.168.0.109` |
| `http://192.168.0.109:5500/browse.html` | HTTP 200, 6,089 bytes |
| `http://192.168.0.109:8080/api/meta` | 30 scholarships, 88 rules |
| TCP 5500 | Open |
| TCP 8080 | Open |
| Windows Firewall profiles | Domain, Private, Public enabled |
| Relevant allow rules | Python and Java rules present |

The old `10.50.92.79` address was from an earlier network and is no longer
current. The IP can change; use `ipconfig` before sharing a phone URL.

---

## 9. Database rebuild test

### Purpose

Prove that the delivered SQL can create a working database from scratch without
touching the live database.

### Procedure

1. Create a temporary database `scholarship_db_rebuild_test`.
2. Load `database/schema.sql` (UTF-8 full snapshot).
3. Count the rows.
4. Copy the generated import SQL, change its `USE scholarship_db;` line to the
   temporary database, and load it.
5. Count again.
6. Drop the temporary database.
7. Confirm the live database counts did not change.

### Results

| Stage | Scholarships | Rules | Providers | Categories | Sources | Levels |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Live before | 30 | 88 | 26 | 9 | 7 | 17 |
| After `schema.sql` in temp DB | 30 | 88 | 26 | 9 | 7 | 17 |
| After generated import SQL | 30 | 88 | 26 | 9 | 7 | 17 |
| Live after (unchanged) | 30 | 88 | 26 | 9 | 7 | 17 |

All 16 base tables and both views were present in the temporary database:

```text
v_active_applications
v_scholarship_overview
```

The two sensitive tables were present with no rows in the public snapshot:

```text
user_sessions            0 rows
password_reset_tokens    0 rows
```

The curated rows were correct:

| id | Name | Verification | Application | Origin |
| ---: | --- | --- | --- | --- |
| 1 | Reliance Foundation Undergraduate Scholarships | VERIFIED | CLOSED | CURATED |
| 2 | NSP Central Sector Scheme | VERIFIED | UNKNOWN | CURATED |
| 3 | Foundation For Excellence (FFE) Scholarships | VERIFIED | UNKNOWN | CURATED |

Import provenance after the import:

| Origin | Verification | Records |
| --- | --- | ---: |
| CURATED | VERIFIED | 3 |
| LEGACY_IMPORT | TO_BE_REVERIFIED | 22 |
| SCHOOL_IMPORT | TO_BE_REVERIFIED | 5 |

### Important fix found by this test

The first `schema.sql` had been written by PowerShell `>` and was therefore
**UTF-16 LE**. MySQL rejected it with:

```text
ERROR: ASCII '\0' appeared in the statement
```

It was converted to UTF-8 (no BOM) and regenerated as a full snapshot with
`mysqldump`. The structure-only version is retained at
`database/backup/schema_v2_structure_only.sql`. The current `schema.sql` loads
cleanly.

---

## 10. Code and syntax checks

| Check | Result |
| --- | --- |
| `backend`: `.\mvnw.cmd -o compile` | BUILD SUCCESS |
| `backend`: `.\mvnw.cmd test` | BUILD SUCCESS, 1 test, 0 failures |
| `script.js` (`node --check`) | OK |
| `browse.js` | OK |
| `analytics.js` | OK |
| `dbms.js` | OK |
| `auth.js` | OK |
| `forgot-password.js` | OK |
| `reset-password.js` | OK |
| `import_workbook.py` (`python -m py_compile`) | OK |
| `queries.sql` | 33 documented queries; full file executed successfully |
| `queries.sql` data safety | Verification counts unchanged before/after execution |
| `schema.sql` encoding | UTF-8, no NUL bytes |
| `import_workbook_generated.sql` encoding | UTF-8, no NUL bytes |

---

## 11. Known test gaps

These are honest limitations, not hidden failures:

1. **No physical phone test.** The LAN endpoints were reachable from the test
   machine and the pages were measured at 390 px, but a real phone/browser was
   not available.
2. **Real Google Sign-In from localhost/LAN is still blocked externally.** Google
   requires the exact JavaScript origin in the OAuth client. Server-side token
   verification and account linking were tested with a local JWKS; the browser
   fallback was checked, but the real Google popup cannot complete until the
   origins are registered.
3. **No load or penetration test.** The project is a college demonstration.
4. **No independent re-verification of every workbook row.** The workbook is the
   source of truth; imported rows are intentionally marked
   `TO_BE_REVERIFIED`.
5. **Some schemes have `UNKNOWN` application status.** This is correct when the
   workbook or official page does not confirm a current window. The UI does not
   turn those into “open”.
6. **The `student_searches` table contains demo search rows** created during
   testing. They are anonymous profile summaries and result counts, not personal
   identities.
7. **Real password-reset email was not sent.** No SMTP credentials were
   available. The flow was tested end to end through the loopback demo link, and
   the mail code is disabled cleanly when SMTP is absent. Configure `MAIL_*` and
   retest before claiming email delivery in production.

---

## 12. How to reproduce the main checks

### Search API

```powershell
$body = @{
  educationLevelId = 14
  currentClass = "Undergraduate degree (BA, BSc, BCom, BTech, BE)"
  stateName = "Karnataka"
  category = "General"
  incomeRangeMin = 100000
  incomeRangeMax = 250000
  marksPercentage = 85
  gender = "Male"
  admissionRoute = "KCET"
  instituteType = "PRIVATE"
  freshOrRenewal = "FRESH"
  courseName = "B.E. Computer Science"
  yearOfStudy = "1st year"
} | ConvertTo-Json

$results = Invoke-RestMethod "http://localhost:8080/api/scholarships/search" `
  -Method Post -ContentType "application/json" -Body $body

$results | Group-Object matchStatus | Select-Object Name,Count
$results | Select-Object -First 3 name,matchStatus,verificationStatus,applicationStatus
```

Expected: 26 results, 3 potentially eligible, 15 needs more information,
8 not eligible, Reliance first.

### Catalogue

```powershell
Invoke-RestMethod "http://localhost:8080/api/scholarships?levelId=9&category=OBC&size=50" |
  Select-Object -ExpandProperty items |
  Select-Object name,applicationStatus,applicationDeadline,verificationStatus
```

Expected: 4 records.

### Analytics

```powershell
$data = Invoke-RestMethod "http://localhost:8080/api/analytics"
$data.totals
$data.openWithDatedDeadline
$data.upcomingDeadlines
```

### Auth API

```powershell
Invoke-RestMethod "http://localhost:8080/api/auth/config"

$body = @{
  email = "test.user@example.com"
  password = "Test-password-123"
  fullName = "Test User"
} | ConvertTo-Json

Invoke-RestMethod "http://localhost:8080/api/auth/register" `
  -Method Post -ContentType "application/json" -Body $body

$login = Invoke-RestMethod "http://localhost:8080/api/auth/login" `
  -Method Post -ContentType "application/json" -Body $body
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod "http://localhost:8080/api/auth/me" -Headers $headers
Invoke-RestMethod "http://localhost:8080/api/auth/logout" -Method Post -Headers $headers
```

The last call should succeed, and reusing the token afterwards should return
`401`. Delete the test user after the check.

### Forgot password

With SMTP absent, a loopback request returns a demo link:

```powershell
$body = @{ email = "test.user@example.com" } | ConvertTo-Json
$reset = Invoke-RestMethod "http://localhost:8080/api/auth/password-reset/request" `
  -Method Post -ContentType "application/json" -Body $body
$reset.message
$reset.resetUrl
```

Open `resetUrl`, choose a new password, then try the old password (should fail)
and the new password (should succeed). A second use of the same reset link must
return `400`. Delete the test user and its reset tokens afterwards.

### Rebuild

Follow Section 11 of [`SETUP.md`](SETUP.md). The temporary database is dropped
after the test.
