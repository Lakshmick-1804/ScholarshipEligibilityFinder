# Setup and Run Guide

This guide is written for a beginner. Each command is explained before it is
shown. You do **not** need to understand Spring Boot or MySQL deeply to get the
project running.

---

## 1. What you need

| Software | Why it is needed | Check it with |
| --- | --- | --- |
| MySQL 8.0 | stores the scholarships, users and search history | `mysql --version` |
| Java 27 | runs the Spring Boot backend | `java -version` |
| Python 3.10+ | serves the frontend files during development | `python --version` |
| A modern browser | opens the user interface | Chrome, Edge or Firefox |
| Python `openpyxl` (optional) | only needed to regenerate SQL from the Excel workbook | `python -c "import openpyxl; print(openpyxl.__version__)"` |

If `mysql` or `java` is not recognised, install the software and add its `bin`
folder to the Windows PATH. The default MySQL client location is usually:

```text
C:\Program Files\MySQL\MySQL Server 8.0\bin
```

The project uses the Maven Wrapper, so you do **not** need to install Maven
separately.

---

## 2. Understand the three parts

```text
Browser (frontend, port 5500)
        |
        |  HTTP / JSON
        v
Spring Boot REST API (backend, port 8080)
        |
        |  JDBC
        v
MySQL 8.0 (scholarship_db)
```

1. **Frontend** — plain HTML, CSS and JavaScript.
2. **Backend** — receives requests, applies matching rules, reads MySQL and
   returns JSON.
3. **Database** — the single source of truth for scholarships, rules, users and
   anonymous search counts.

The frontend and backend are separate processes. Both must be running.

---

## 3. Load the database

### 3.1 Open a terminal in the project folder

```powershell
cd C:\Projects\ScholarshipEligibilityFinder
```

### 3.2 Create the database

```powershell
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS scholarship_db CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
```

What this does:

- `mysql -u root -p` starts the MySQL client as user `root` and asks for the
  password.
- `-e "..."` runs one SQL statement.
- `CHARACTER SET utf8mb4` allows Indian-language names and the ₹ symbol.
- `IF NOT EXISTS` makes the command safe to run twice.

### 3.3 Load the snapshot

```powershell
cmd /c "mysql -u root -p scholarship_db < database\schema.sql"
```

What this does:

- selects the `scholarship_db` database;
- feeds `database\schema.sql` to the MySQL client through standard input;
- the file creates the tables, views, lookup rows and the current 30
  scholarships.

Use `cmd /c` rather than `mysql -e "source ..."`: the `source` command is
handled by the interactive MySQL client and is not reliable inside `-e` on
Windows.

`schema.sql` is a **full snapshot**. You do not need the Excel workbook to get a
working demo. If you want an empty structure instead, use
`database/backup/schema_v2_structure_only.sql`.

### 3.4 Check that it worked

```powershell
mysql -u root -p scholarship_db -e "SELECT COUNT(*) AS scholarships FROM scholarships; SELECT COUNT(*) AS rules FROM scholarship_rules;"
```

Expected:

```text
scholarships 30
rules        88
```

If your counts differ, the snapshot may not have loaded completely. Read the
error message and check the troubleshooting section at the end.

---

## 4. Configure the backend

The real `application.properties` is intentionally **not committed** because it
contains the MySQL password. Create your local copy from the example:

```powershell
Copy-Item backend/src/main/resources/application.properties.example backend/src/main/resources/application.properties
```

Open `backend/src/main/resources/application.properties` in a text editor and
find:

```properties
spring.datasource.username=root
spring.datasource.password=YOUR_MYSQL_PASSWORD
```

Replace `YOUR_MYSQL_PASSWORD` with **your own** MySQL password. Keep the file
private; `.gitignore` already excludes it.

Important settings already in the file:

- `spring.datasource.url` points to `localhost:3306/scholarship_db`.
- `spring.jpa.hibernate.ddl-auto=validate` means Spring Boot checks the tables
  but does **not** create or change them. That is why you loaded the schema
  first.
- `server.port=8080` is the API port.
- `google.client-id` is the **public** OAuth Web client ID. It can be overridden
  with the `GOOGLE_CLIENT_ID` environment variable.
- `google.jwks-uri` defaults to Google's public certificate endpoint. Override
  `GOOGLE_JWKS_URI` only for an offline verification test.
- `app.session.days=7` controls the server-side session lifetime.
- `app.cors.allowed-origins` defaults to `*` for local development. Set
  `APP_CORS_ALLOWED_ORIGINS` to the deployed frontend origin in production.

Do not change `ddl-auto` to `update` just to make an error disappear. It can
silently modify the database.

### 4.1 Google Cloud Console setup

Google Sign-In will refuse an origin that is not registered for the OAuth
client. In **Google Cloud Console → APIs & Services → Credentials**, edit the
Web application OAuth client and add these under **Authorized JavaScript
origins**:

```text
http://localhost:5500
http://127.0.0.1:5500
http://192.168.0.109:5500
```

Add the real deployed origin when there is one. You do **not** put a client
secret in this project; only the public client ID is used, and the ID token is
verified on the server.

### 4.2 Authenticated request format

After login or Google sign-in, the backend returns a random session token:

```http
Authorization: Bearer <session-token>
```

The database stores only a SHA-256 hash of that token. Sessions expire after 7
days, logout revokes the current session, and changing a password revokes the
other sessions.

### 4.3 Password-reset email (optional)

The login page has a **Forgot password?** link. Its behaviour depends on SMTP:

- **No SMTP configured:** a localhost request gets a one-time link shown on the
  page. This is a demo fallback, not a production email substitute.
- **SMTP configured:** the one-time link is emailed. The API does not return the
  link to the browser.

To enable real email, set these before starting the backend:

```powershell
$env:MAIL_HOST="smtp.example.com"
$env:MAIL_PORT="587"
$env:MAIL_USERNAME="your-smtp-user"
$env:MAIL_PASSWORD="your-smtp-password"
$env:MAIL_FROM="no-reply@example.com"
$env:APP_PASSWORD_RESET_DEV_LINK="false"
```

If your provider uses implicit TLS on port 465, set:

```powershell
$env:MAIL_PORT="465"
$env:MAIL_STARTTLS="false"
```

The SMTP password is read from the environment and is never committed. The reset
link points at `APP_FRONTEND_URL` (default `http://localhost:5500`), so set that
to the deployed frontend origin in production.

The migration that creates `password_reset_tokens` is
`database/migrate_004_password_resets.sql`. It is already included in the
current `database/schema.sql`; use the migration only when upgrading an older
database.

---

## 5. Start the backend

```powershell
cd backend
.\mvnw.cmd -o spring-boot:run
```

What this does:

- `.\mvnw.cmd` runs the Maven Wrapper included in the project;
- `-o` asks Maven to work offline using cached dependencies;
- `spring-boot:run` starts the Spring Boot application.

If Maven says a dependency is missing, run it without `-o`:

```powershell
.\mvnw.cmd spring-boot:run
```

Wait until you see a line like:

```text
Tomcat started on port 8080 (http)
Started FinderApplication
```

Keep this terminal open. Press `Ctrl+C` to stop the backend.

### Quick backend test

Open a browser or run:

```powershell
Invoke-RestMethod "http://localhost:8080/api/meta"
```

You should see live counts such as 30 scholarships and 88 rules.

---

## 6. Start the frontend

Open a **second** terminal:

```powershell
cd C:\Projects\ScholarshipEligibilityFinder\frontend
python serve.py
```

What `serve.py` does:

- serves the current folder on port `5500`;
- sends `Cache-Control: no-store`, so the browser always gets the newest
  `script.js` and `style.css`;
- listens on `0.0.0.0`, which also allows a phone on the same Wi-Fi to connect.

You should see:

```text
Frontend running at http://localhost:5500/index.html
```

Open that address in your browser.

> Do not open `index.html` by double-clicking it. The page must be served over
> HTTP so that `fetch()` and the login flow work.

---

## 7. Use the app

1. **Register** with email/password (at least 8 characters), **or** choose
   **Continue with Google**. If both methods use the same verified email, they
   open the same account and keep the same search history.
2. Choose the exact class or level.
3. Fill in the profile. Only the fields needed for that level are shown.
4. Read the result groups:
   - **Potentially eligible**
   - **Needs more information**
   - **Not eligible**
5. Open **View Details** for reasons, required documents, official links,
   verification status and last-verified date.
6. Use **Browse** to see the catalogue without logging in.
7. Use **Analytics** and **DBMS Concepts** for the live SQL evidence.

### Why some fields are hidden

- Class 1–8 do not ask for marks in the same way as higher classes.
- Admission route is shown for courses where it matters.
- Course, branch and year are shown for higher education.
- The form never asks for Aadhaar, bank details, exact income or private
  documents.

### Why “Apply Now” is sometimes missing

The button appears only when the record is `OPEN` **and** has a complete
`http://` or `https://` application URL. Otherwise the app shows **Official
Website**, **Official Notification**, or a warning that the application window
is closed or unconfirmed.

---

## 8. Access the app from a phone on the same Wi-Fi

### 8.1 Find the computer's IPv4 address

```powershell
ipconfig
```

Look for the Wi-Fi adapter's `IPv4 Address`, for example:

```text
IPv4 Address. . . . . . . . . . . : 192.168.0.109
```

### 8.2 Open the frontend on the phone

```text
http://192.168.0.109:5500/index.html
```

The frontend automatically uses the same hostname for the API:
`http://192.168.0.109:8080/api`.

### 8.3 Allow the ports through Windows Firewall

If the phone cannot connect, Windows Firewall may be blocking the ports. These
commands require an **Administrator** PowerShell window:

```powershell
New-NetFirewallRule -DisplayName "Scholarship Finder Frontend 5500" -Direction Inbound -Protocol TCP -LocalPort 5500 -Action Allow -Profile Private
New-NetFirewallRule -DisplayName "Scholarship Finder Backend 8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow -Profile Private
```

`-Profile Private` is appropriate for a trusted home Wi-Fi. Do not open ports on
a public network.

### 8.4 If it still does not work

Check these in order:

1. The phone and computer are on the **same Wi-Fi**.
2. The frontend terminal still shows it is running on port 5500.
3. The backend terminal still shows `Tomcat started on port 8080`.
4. The IPv4 address did not change. Re-run `ipconfig`.
5. The Wi-Fi access point does not have **client isolation / AP isolation**
   enabled. Some college and guest networks block device-to-device traffic.
6. The firewall rules above exist and are enabled.
7. Try `http://<ip>:5500/browse.html` first. It is public. If that works but
   login fails, confirm the backend was restarted after the latest code change.

> The current test machine was reachable at `192.168.0.109:5500` and
> `192.168.0.109:8080` on 11 December 2026. The address can change when the
> network changes.

---

## 9. Refresh the catalogue from the Excel workbook (optional)

The workbook is not needed to run the demo. Use this workflow only when the
workbook changes.

### 9.1 Put the workbook in the project

Either place it at:

```text
database/Scholarship_Eligibility_Finder_Structured_Database.xlsx
```

or pass any path to the script.

### 9.2 Generate the SQL

```powershell
python database/import_workbook.py "C:\path\to\Scholarship_Eligibility_Finder_Structured_Database.xlsx"
```

This reads the `Unified Scholarship Master` sheet and writes:

```text
database/import_workbook_generated.sql
```

The generator never invents values. Missing cells become `NULL`. Imported rows
are marked `TO_BE_REVERIFIED`.

### 9.3 Review before applying

Open the generated SQL and check:

- `START TRANSACTION` and `COMMIT` are present;
- the three curated ids (1, 2, 3) are not deleted;
- imported rows are not marked `VERIFIED`;
- your new workbook rows look correct.

### 9.4 Apply it

```powershell
cmd /c "mysql -u root -p scholarship_db < database\import_workbook_generated.sql"
```

The script deletes only rows whose `record_origin` is `LEGACY_IMPORT` or
`SCHOOL_IMPORT`, then inserts the workbook rows again. Curated rows survive.

---

## 10. Stop the servers

In each terminal, press:

```text
Ctrl+C
```

If a port is stuck, find the process:

```powershell
Get-NetTCPConnection -LocalPort 8080 -State Listen
```

Then stop that process from Task Manager or with `Stop-Process -Id <pid>`.
Only stop the Java or Python process that belongs to this project.

---

## 11. Clean rebuild test (optional, advanced)

You can prove that `schema.sql` rebuilds the database without touching the live
one. Use a **temporary** database name.

```powershell
mysql -u root -p -e "DROP DATABASE IF EXISTS scholarship_db_rebuild_test; CREATE DATABASE scholarship_db_rebuild_test CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
cmd /c "mysql -u root -p scholarship_db_rebuild_test < database\schema.sql"
```

Check it:

```powershell
mysql -u root -p scholarship_db_rebuild_test -e "SELECT COUNT(*) FROM scholarships; SELECT COUNT(*) FROM scholarship_rules;"
```

Expected: 30 and 88. Then remove the temporary database:

```powershell
mysql -u root -p -e "DROP DATABASE scholarship_db_rebuild_test;"
```

This is exactly how the project's rebuild test was performed. It does not modify
`scholarship_db`.

If you also want to test the generated import SQL, copy it to a temporary file,
change its first `USE scholarship_db;` line to
`USE scholarship_db_rebuild_test;`, run it against the temporary database, and
drop the temporary database afterwards.

---

## 12. Troubleshooting

### `mysql` is not recognised

Add the MySQL `bin` folder to PATH, or call the full path:

```powershell
& "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" --version
```

### `Access denied for user 'root'`

The password in the command or in `application.properties` is wrong. Fix it in
both places if necessary. Do not post the password in a public issue.

### `Unknown database 'scholarship_db'`

Run the `CREATE DATABASE` command from Section 3.2.

### Hibernate says a table or column is missing

The schema was not loaded, or an old schema is present. Load
`database/schema.sql` into `scholarship_db`. Do not switch `ddl-auto` to `update`
unless you understand the change.

### `Port 8080 was already in use`

Another Java process is still running. Find and stop it:

```powershell
Get-NetTCPConnection -LocalPort 8080 -State Listen
```

Then start the backend again.

### `mvnw.cmd` is not recognised

You are probably in the wrong folder. Run it from `backend`:

```powershell
cd C:\Projects\ScholarshipEligibilityFinder\backend
.\mvnw.cmd -o spring-boot:run
```

### Maven offline mode fails

Remove `-o` so Maven can download missing dependencies:

```powershell
.\mvnw.cmd spring-boot:run
```

### MySQL reports `ASCII '\0' appeared in the statement`

The SQL file was saved as UTF-16, usually because PowerShell `>` was used. The
project's `schema.sql` is UTF-8. Re-save the file as UTF-8 (without a BOM), or
use the included file directly.

### The frontend looks old after an edit

Use `python serve.py` instead of `python -m http.server`, then hard-refresh with
`Ctrl+F5`. The version numbers at the end of `style.css?v=...` and
`script.js?v=...` also help bust the cache.

### Login works on the computer but not on the phone

- Confirm the backend was restarted after the CORS change in `AuthController`.
- Confirm the frontend is opened using the same IP as the API host.
- Check the firewall rules in Section 8.3.
- Google Sign-In may refuse an arbitrary LAN origin until that exact origin is
  added to the OAuth client. The login page will show a fallback note; use
  email/password for phone testing.
- If email/password login says the account uses Google Sign-In, sign in with
  Google once and set a password from **Account**, or use
  `database/reset_password.py` offline.

### Forgot password shows “email delivery is not configured”

That is the expected localhost fallback when SMTP is absent. Open the one-time
link shown on the page, or set the `MAIL_*` environment variables and
`APP_PASSWORD_RESET_DEV_LINK=false` as described in Section 4.3. If the link is
not shown on a LAN/phone origin, this is deliberate: the fallback is loopback
only.

### Dates look one day earlier

The backend normalizes JDBC `DATE` values to plain `yyyy-MM-dd` strings. If you
see a one-day shift after changing backend code, make sure the date is not being
serialized as a timestamp. The frontend also slices the first ten characters of
a date string and handles array-form dates.

---

## 13. What not to commit

- Your real MySQL password.
- A populated `logs/backend.log` if it contains anything private.
- Personal student data.
- A downloaded copy of the workbook if it is not meant to be redistributed.

The project is for a college demonstration. For a real deployment, use HTTPS,
environment variables or a secrets manager for database and OAuth credentials,
a restricted CORS origin list, rate limiting and regular session cleanup. Never
commit a temporary password file or a real `.env` file.
