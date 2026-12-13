#!/usr/bin/env python3
"""
Excel -> MySQL import generator for the Scholarship Eligibility Finder.

Reads the "Unified Scholarship Master" worksheet and writes a SQL file that
inserts every record into the expanded scholarship_db schema.

Rules respected:
  * never invent a name, amount, deadline, income limit or URL
  * unknown values stay NULL
  * imported records are NEVER marked Verified
  * the 3 already-curated records (Reliance, NSP CSSS, FFE) are updated,
    not duplicated
  * record_origin distinguishes CURATED / LEGACY_IMPORT / SCHOOL_IMPORT

Usage:
  python database/import_workbook.py "path/to/workbook.xlsx"
  mysql ... scholarship_db -e "source database/import_workbook_generated.sql"
"""

import re
import sys
from datetime import date, datetime
from pathlib import Path

import openpyxl

# ---------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------
PROJECT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_WORKBOOK = (
    PROJECT_ROOT / "database" / "Scholarship_Eligibility_Finder_Structured_Database.xlsx"
)
OUT_SQL = PROJECT_ROOT / "database" / "import_workbook_generated.sql"
TODAY = date(2026, 12, 11)

SHEET = "Unified Scholarship Master"

# Education-level codes (the database resolves them to ids)
CLASS_1_5 = [f"CLASS_{i}" for i in range(1, 6)]
CLASS_1_10 = [f"CLASS_{i}" for i in range(1, 11)]
CLASS_9_12 = [f"CLASS_{i}" for i in range(9, 13)]
CLASS_11_12 = ["CLASS_11", "CLASS_12"]
POST_MATRIC = CLASS_11_12 + ["DIPLOMA", "ITI", "UG", "PG"]

ALL_CATEGORIES = ["General", "OBC", "SC", "ST", "EWS", "Minority", "EBC", "DNT"]


def blank(v):
    return v is None or str(v).strip() == ""


def text(v):
    return "" if v is None else str(v).strip()


def sql_str(v):
    """Quote a Python value for MySQL, or return NULL."""
    if v is None:
        return "NULL"
    s = str(v)
    if s.strip() == "":
        return "NULL"
    s = s.replace("\\", "\\\\").replace("'", "''")
    return "'" + s + "'"


def sql_num(v):
    return "NULL" if v is None else str(int(v))


def trunc(v, n):
    s = text(v)
    return s if len(s) <= n else s[: n - 1].rstrip() + "…"


# ---------------------------------------------------------------------
# Parsing helpers
# ---------------------------------------------------------------------
def parse_date(v):
    """Return 'YYYY-MM-DD' or None. Dates come as 01-Jun-2026 / ISO."""
    s = text(v)
    if not s:
        return None
    s = s.split(" ")[0]
    for fmt in ("%d-%b-%Y", "%d-%B-%Y", "%Y-%m-%d", "%d/%m/%Y"):
        try:
            return datetime.strptime(s, fmt).date().isoformat()
        except ValueError:
            pass
    return None


def extract_date(s):
    """Find the first date inside free text (used for status sentences)."""
    if not s:
        return None
    m = re.search(r"(\d{1,2}-[A-Za-z]{3}-\d{4})", s)
    if m:
        return parse_date(m.group(1))
    m = re.search(r"(\d{4}-\d{2}-\d{2})", s)
    if m:
        return parse_date(m.group(1))
    return None


def _rupee_values(s):
    """All rupee amounts in text, with lakh/crore converted."""
    if not s:
        return []
    t = s.replace(",", "")
    values = []
    pattern = r"(?:₹|Rs\.?|INR)\s*([0-9]+(?:\.[0-9]+)?)\s*(lakh|lac|crore)?"
    for m in re.finditer(pattern, t, re.IGNORECASE):
        num = float(m.group(1))
        unit = (m.group(2) or "").lower()
        if unit in ("lakh", "lac"):
            num *= 100_000
        elif unit == "crore":
            num *= 10_000_000
        values.append(int(round(num)))
    return values


def parse_amounts(s):
    vals = _rupee_values(s)
    if not vals:
        return None, None
    return min(vals), max(vals)


def parse_income(s):
    vals = _rupee_values(s)
    return vals[0] if vals else None


def parse_gender(s):
    t = text(s).lower()
    if "female only" in t or "girls only" in t or "women only" in t:
        return "Female only"
    return "All"


def routes_from_text(s):
    t = text(s).lower()
    if "both" in t:
        return ["KCET", "DCET", "OTHER"]
    if "kcet" in t:
        return ["KCET", "OTHER"]
    if "dcet" in t:
        return ["DCET"]
    return []


def app_status(status_text, start_text, deadline):
    t = (text(status_text) + " " + text(start_text)).lower()
    if deadline and date.fromisoformat(deadline) < TODAY:
        return "CLOSED"
    if "closed" in t:
        return "CLOSED"
    if "open" in t:
        return "OPEN"
    return "UNKNOWN"


# ---------------------------------------------------------------------
# Per-record configuration (only where the workbook itself is explicit)
# ---------------------------------------------------------------------
# index -> levels / categories / extra rule gates
CFG = {
    0:  dict(levels=["DIPLOMA", "UG"], cats=ALL_CATEGORIES),
    1:  dict(levels=["DIPLOMA", "UG"], cats=ALL_CATEGORIES),
    2:  dict(levels=["DIPLOMA", "UG"], cats=ALL_CATEGORIES),
    3:  dict(levels=POST_MATRIC, cats=["SC", "ST", "OBC", "EBC", "Minority"], state="Karnataka"),
    5:  dict(levels=POST_MATRIC, cats=["OBC", "EBC", "DNT"]),
    6:  dict(levels=POST_MATRIC, cats=["SC", "ST"], state="Karnataka"),
    7:  dict(levels=POST_MATRIC, cats=ALL_CATEGORIES),
    8:  dict(levels=["UG", "PG"], cats=["ST"]),
    9:  dict(levels=POST_MATRIC, cats=["Minority"]),
    10: dict(levels=["UG"], cats=ALL_CATEGORIES),
    11: dict(levels=["UG"], cats=["ST"], state="Karnataka"),
    12: dict(levels=["DIPLOMA", "UG"], cats=ALL_CATEGORIES),
    13: dict(levels=["UG"], cats=ALL_CATEGORIES, marks=55),
    15: dict(levels=["UG"], cats=ALL_CATEGORIES, fresh=True),
    16: dict(levels=["UG"], cats=ALL_CATEGORIES),
    17: dict(levels=["DIPLOMA", "UG"], cats=ALL_CATEGORIES),
    18: dict(levels=["UG"], cats=ALL_CATEGORIES),
    19: dict(levels=["UG"], cats=ALL_CATEGORIES),
    20: dict(levels=["DIPLOMA", "UG"], cats=ALL_CATEGORIES),
    21: dict(levels=["UG"], cats=ALL_CATEGORIES),
    22: dict(levels=["UG"], cats=ALL_CATEGORIES),
    24: dict(levels=["UG"], cats=ALL_CATEGORIES),
    25: dict(levels=CLASS_1_10, cats=ALL_CATEGORIES, institute="Government,Government-aided"),
    26: dict(levels=CLASS_11_12 + ["DIPLOMA", "ITI", "UG"], cats=ALL_CATEGORIES),
    27: dict(levels=CLASS_9_12, cats=ALL_CATEGORIES, institute="Government,Government-aided"),
    28: dict(levels=CLASS_9_12, cats=["OBC", "EBC", "DNT"]),
    29: dict(levels=["CLASS_9", "CLASS_10"], cats=["OBC", "EBC", "DNT"], institute="Government,Government-aided"),
}

# Workbook source-register codes
SOURCE_BY_INDEX = {25: "S07", 26: "S07", 27: "S04", 28: "S05", 29: "S05"}

# Rows already curated in the live database -> update instead of insert
CURATED_SKIP = {4: 2, 14: 1, 23: 3}  # workbook index -> database id


def stage_of(levels):
    has_school = any(l.startswith("CLASS_") for l in levels)
    has_higher = any(l in ("DIPLOMA", "ITI", "UG", "PG") for l in levels)
    if has_school and has_higher:
        return "SCHOOL_AND_HIGHER"
    if has_school:
        return "SCHOOL"
    if has_higher:
        return "HIGHER_EDUCATION"
    return "OTHER"


def provider_type_for(provider):
    p = provider.lower()
    if "karnataka" in p and "government" in p or "karnataka state" in p:
        return "STATE"
    if "karnataka social welfare" in p or "karnataka government" in p:
        return "STATE"
    return "CENTRAL"


def read_records(path):
    wb = openpyxl.load_workbook(path, data_only=True)
    ws = wb[SHEET]
    rows = list(ws.iter_rows(min_row=2, values_only=True))
    records = []
    for row in rows:
        if not row or all(blank(c) for c in row):
            continue
        records.append({
            "name": text(row[1]),
            "government_category": text(row[2]).upper(),
            "provider": text(row[3]),
            "scholarship_type": text(row[4]),
            "admission_type_text": text(row[5]),
            "eligible_category_text": text(row[6]),
            "gender_criteria": text(row[7]),
            "income_limit_text": text(row[8]),
            "other_eligibility": text(row[9]),
            "amount_text": text(row[10]),
            "start_date": text(row[11]),
            "deadline_text": text(row[12]),
            "required_documents": text(row[13]),
            "application_url": text(row[14]),
            "notification_url": text(row[15]),
            "renewal_available": text(row[16]),
            "education_level": text(row[17]),
            "eligible_class_text": text(row[18]),
            "fresh_entry_class": text(row[19]),
            "academic_year": text(row[20]),
            "status_text": text(row[21]),
            "verification_status_text": text(row[22]),
            "last_verified_text": text(row[23]),
            "source_notes": text(row[24]),
        })
    return records


def build_sql(records):
    lines = []
    add = lines.append

    add("-- =============================================================")
    add("-- GENERATED FILE - do not edit by hand.")
    add("-- Produced by database/import_workbook.py from the workbook")
    add("--   " + SHEET)
    add("-- Imported rows are marked To be re-verified, never Verified.")
    add("-- =============================================================")
    add("USE scholarship_db;")
    add("")
    add("-- One transaction: either the whole import succeeds or nothing changes.")
    add("START TRANSACTION;")
    add("")
    add("-- Rows curated before the import keep their CURATED origin, so the")
    add("-- DELETE below only removes rows created by this import script.")
    add("UPDATE scholarships SET record_origin = 'CURATED' WHERE id IN (1,2,3);")
    add("")
    add("-- Remove only previously imported rows; curated rows are kept.")
    add("DELETE FROM scholarships")
    add("WHERE record_origin IN ('LEGACY_IMPORT','SCHOOL_IMPORT');")
    add("")

    # ---- providers -----------------------------------------------------
    providers = {}
    for i, r in enumerate(records):
        if r["provider"]:
            gov = r["government_category"] == "GOVERNMENT"
            providers[r["provider"]] = "GOVERNMENT" if gov else "PRIVATE"
    add("-- Provider master")
    for name, ptype in sorted(providers.items()):
        add(f"INSERT IGNORE INTO providers (name, provider_type) VALUES ({sql_str(name)}, {sql_str(ptype)});")
    add("")

    # ---- curated updates ----------------------------------------------
    add("-- -------------------------------------------------------------")
    add("-- Curated rows: keep the live data, correct stale statuses.")
    add("-- -------------------------------------------------------------")
    add("UPDATE scholarships SET")
    add("  provider_id = (SELECT id FROM providers WHERE name = 'Reliance Foundation'),")
    add("  government_category = 'PRIVATE',")
    add("  scholarship_type = 'Merit-cum-means',")
    add("  admission_type_text = 'KCET first-year',")
    add("  eligible_category_text = 'Indian citizens; merit-cum-means',")
    add("  gender_criteria = 'All (encourages girls and specially-abled students)',")
    add("  income_limit_value = 1500000,")
    add("  marks_min = 60,")
    add("  amount_text = 'Up to ₹2 lakh over degree duration',")
    add("  eligible_class_text = 'UG first year (regular full-time course)',")
    add("  fresh_entry_class = 'First year UG',")
    add("  eligible_stage = 'UNDERGRADUATE',")
    add("  verification_status = 'VERIFIED',")
    add("  verification_note = 'Verified against the official Reliance Foundation UG scholarship page (2026-27 cycle).',")
    add("  source_notes = 'Workbook duplicate not re-inserted. Curated record retained.',")
    add("  renewal_available = 'Multi-year award subject to conditions',")
    add("  notification_url = 'https://scholarships.reliancefoundation.org/UG_Scholarship.aspx',")
    add("  application_status = 'CLOSED',")
    add("  application_deadline = '2026-10-05',")
    add("  requires_verification_note = 'Applications for 2026-27 are closed. Check the official page for the next cycle.',")
    add("  record_origin = 'CURATED',")
    add("  updated_at = CURRENT_TIMESTAMP")
    add("WHERE id = 1;")
    add("")
    add("UPDATE scholarships SET")
    add("  provider_id = (SELECT id FROM providers WHERE name = 'Department of Higher Education, Ministry of Education'),")
    add("  government_category = 'GOVERNMENT',")
    add("  scholarship_type = 'Merit-cum-means',")
    add("  admission_type_text = 'KCET first-year',")
    add("  eligible_category_text = 'Students meeting Class 12 board merit and income conditions',")
    add("  gender_criteria = 'All',")
    add("  income_limit_value = 450000,")
    add("  marks_min = 80,")
    add("  amount_text = 'Generally ₹12,000/year for the first three UG years; verify current rules.',")
    add("  eligible_class_text = 'UG (regular course)',")
    add("  fresh_entry_class = 'First year UG',")
    add("  eligible_stage = 'UNDERGRADUATE',")
    add("  verification_status = 'VERIFIED',")
    add("  verification_note = 'Verified against the National Scholarship Portal scheme page.',")
    add("  source_code = 'S01',")
    add("  source_notes = 'Workbook duplicate not re-inserted. Curated record retained.',")
    add("  renewal_available = 'Yes, as per scheme rules',")
    add("  notification_url = 'https://scholarships.gov.in/All-Scholarships',")
    add("  application_status = 'UNKNOWN',")
    add("  application_open_date = NULL,")
    add("  application_deadline = NULL,")
    add("  requires_verification_note = 'Current 2026-27 application dates are not confirmed. Check the NSP portal before applying.',")
    add("  record_origin = 'CURATED',")
    add("  updated_at = CURRENT_TIMESTAMP")
    add("WHERE id = 2;")
    add("")
    add("UPDATE scholarships SET")
    add("  provider_id = (SELECT id FROM providers WHERE name = 'Foundation for Excellence'),")
    add("  government_category = 'PRIVATE',")
    add("  scholarship_type = 'Merit-cum-means professional education support',")
    add("  admission_type_text = 'KCET first-year',")
    add("  eligible_category_text = 'Financially disadvantaged, academically meritorious students',")
    add("  gender_criteria = 'All',")
    add("  income_limit_value = 400000,")
    add("  marks_min = NULL,")
    add("  amount_text = 'Financial assistance as per selection and current programme rules.',")
    add("  eligible_class_text = 'First-year B.E./B.Tech/MBBS/LLB students',")
    add("  fresh_entry_class = 'First year',")
    add("  eligible_stage = 'UNDERGRADUATE',")
    add("  verification_status = 'VERIFIED',")
    add("  verification_note = 'Verified against the official FFE scholarships page.',")
    add("  source_notes = 'Workbook duplicate not re-inserted. Curated record retained.',")
    add("  renewal_available = 'As per FFE rules',")
    add("  notification_url = 'https://ffe.org/scholarships/',")
    add("  application_status = 'UNKNOWN',")
    add("  application_open_date = NULL,")
    add("  application_deadline = NULL,")
    add("  requires_verification_note = 'Current cycle dates are not confirmed. Check the FFE portal before applying.',")
    add("  record_origin = 'CURATED',")
    add("  updated_at = CURRENT_TIMESTAMP")
    add("WHERE id = 3;")
    add("")

    # curated categories/routes (replace to stay idempotent)
    add("DELETE FROM scholarship_categories WHERE scholarship_id IN (1,2,3);")
    add("DELETE FROM scholarship_admission_routes WHERE scholarship_id IN (1,2,3);")
    for sid in (1, 2, 3):
        add("INSERT INTO scholarship_categories (scholarship_id, category_id)")
        add(f"SELECT {sid}, id FROM categories WHERE name IN "
            "('General','OBC','SC','ST','EWS','Minority','EBC','DNT');")
        add("INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)")
        add(f"SELECT {sid}, id FROM admission_routes WHERE code IN ('KCET','OTHER');")
    add("")
    add("DELETE FROM scholarship_rules")
    add("WHERE scholarship_id IN (1,2,3)")
    add("  AND rule_type IN ('GENDER','ADMISSION_ROUTE','INSTITUTE_TYPE','FRESH_ENTRY','COURSE');")
    for sid in (1, 2, 3):
        add(f"INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)")
        add(f"VALUES ({sid}, 'ADMISSION_ROUTE', 'IN', 'KCET,OTHER', NULL, TRUE,")
        add("        'First-year route only; DCET/lateral entry is not covered by this scheme.');")
    for sid in (1, 3):
        add(f"INSERT INTO scholarship_rules (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)")
        add(f"VALUES ({sid}, 'FRESH_ENTRY', 'EQUALS', 'FRESH', NULL, TRUE,")
        add("        'This scheme is for fresh/first-year applicants; confirm renewal rules.');")
    add("")

    # ---- imported records ---------------------------------------------
    add("-- -------------------------------------------------------------")
    add("-- Workbook records (all To be re-verified)")
    add("-- -------------------------------------------------------------")
    for i, r in enumerate(records):
        add("")
        add(f"-- [{i}] {r['name']}")
        if i in CURATED_SKIP:
            add(f"-- SKIPPED: already curated as database id {CURATED_SKIP[i]}")
            continue

        cfg = CFG.get(i, dict(levels=["UG"], cats=ALL_CATEGORIES))
        levels = cfg["levels"]
        cats = cfg.get("cats", ALL_CATEGORIES)
        routes = routes_from_text(r["admission_type_text"])
        income = parse_income(r["income_limit_text"])
        marks = cfg.get("marks")
        gender = parse_gender(r["gender_criteria"] or r["eligible_category_text"])
        amount_min, amount_max = parse_amounts(r["amount_text"])
        open_date = parse_date(r["start_date"])
        deadline = parse_date(r["deadline_text"]) or extract_date(r["status_text"])
        status = app_status(r["status_text"], r["start_date"], deadline)
        origin = "SCHOOL_IMPORT" if i >= 25 else "LEGACY_IMPORT"

        provider = r["provider"] or "Provider not confirmed"
        ptype = provider_type_for(provider)

        info_url = r["notification_url"] or r["application_url"] or None
        notification_url = r["notification_url"] or None

        description = trunc(r["other_eligibility"] or r["scholarship_type"] or "Eligibility details to be confirmed", 1000)
        requires_note = (
            "Imported from the project workbook. Verification status: To be re-verified. "
            "Confirm current-year details on the official page before applying."
        )

        add("INSERT INTO scholarships (")
        add("  name, provider_name, provider_id, provider_type, government_category,")
        add("  scholarship_type, admission_type_text, eligible_category_text, gender_criteria,")
        add("  description, eligibility_text, course_eligibility, benefit_text, amount_text,")
        add("  amount_min, amount_max, income_limit_text, income_limit_value,")
        add("  marks_limit_text, marks_min, eligible_class_text, fresh_entry_class, eligible_stage,")
        add("  application_url, info_url, notification_url, application_status,")
        add("  application_open_date, application_deadline, academic_year,")
        add("  last_verified_date, required_documents, renewal_available,")
        add("  verification_status, verification_note, source_code, source_notes,")
        add("  requires_verification_note, status, record_origin, logo_url")
        add(") VALUES (")
        add(f"  {sql_str(trunc(r['name'], 200))},")
        add(f"  {sql_str(trunc(provider, 150))},")
        add(f"  (SELECT id FROM providers WHERE name = {sql_str(provider)}),")
        add(f"  {sql_str(ptype)},")
        add(f"  {sql_str(r['government_category'] or None)},")
        add(f"  {sql_str(trunc(r['scholarship_type'], 150))},")
        add(f"  {sql_str(trunc(r['admission_type_text'], 100))},")
        add(f"  {sql_str(trunc(r['eligible_category_text'], 500))},")
        add(f"  {sql_str(trunc(r['gender_criteria'], 100))},")
        add(f"  {sql_str(description)},")
        add(f"  {sql_str(trunc(r['other_eligibility'], 2000))},")
        add(f"  {sql_str(trunc(r['eligible_class_text'], 500))},")
        add(f"  {sql_str(trunc(r['amount_text'], 500))},")
        add(f"  {sql_str(trunc(r['amount_text'], 500))},")
        add(f"  {sql_num(amount_min)}, {sql_num(amount_max)},")
        add(f"  {sql_str(trunc(r['income_limit_text'], 200))},")
        add(f"  {sql_num(income)},")
        add(f"  {sql_str(f'Minimum {marks}%' if marks else None)},")
        add(f"  {sql_num(marks)},")
        add(f"  {sql_str(trunc(r['eligible_class_text'], 250))},")
        add(f"  {sql_str(trunc(r['fresh_entry_class'], 150))},")
        add(f"  {sql_str(stage_of(levels))},")
        add(f"  {sql_str(r['application_url'] or None)},")
        add(f"  {sql_str(info_url)},")
        add(f"  {sql_str(notification_url)},")
        add(f"  {sql_str(status)},")
        add(f"  {sql_str(open_date)},")
        add(f"  {sql_str(deadline)},")
        add(f"  {sql_str(trunc(r['academic_year'], 250))},")
        add(f"  {sql_str(parse_date(r['last_verified_text']))},")
        add(f"  {sql_str(trunc(r['required_documents'], 1000))},")
        add(f"  {sql_str(trunc(r['renewal_available'], 200))},")
        add("  'TO_BE_REVERIFIED',")
        add(f"  {sql_str(trunc(r['verification_status_text'], 1000))},")
        add(f"  {sql_str(SOURCE_BY_INDEX.get(i))},")
        add(f"  {sql_str(trunc(r['source_notes'], 1000))},")
        add(f"  {sql_str(requires_note)},")
        add("  'ACTIVE',")
        add(f"  {sql_str(origin)},")
        add("  NULL")
        add(");")
        add("SET @sid = LAST_INSERT_ID();")

        add("INSERT INTO scholarship_levels (scholarship_id, education_level_id)")
        add("SELECT @sid, id FROM education_levels WHERE code IN ("
            + ",".join(sql_str(l) for l in levels) + ");")

        if cats:
            add("INSERT INTO scholarship_categories (scholarship_id, category_id)")
            add("SELECT @sid, id FROM categories WHERE name IN ("
                + ",".join(sql_str(c) for c in cats) + ");")

        if routes:
            add("INSERT INTO scholarship_admission_routes (scholarship_id, admission_route_id)")
            add("SELECT @sid, id FROM admission_routes WHERE code IN ("
                + ",".join(sql_str(c) for c in routes) + ");")

        rules = []
        if set(cats) != set(ALL_CATEGORIES):
            rules.append(("CATEGORY", "IN", ",".join(cats), None, 1,
                          "Open only to the categories listed in the workbook."))
        if income:
            rules.append(("INCOME", "LTE", None, income, 1,
                          "Family income must be within the limit stated on the official page."))
        if marks:
            rules.append(("MARKS", "GTE", None, marks, 1,
                          "Minimum academic marks stated in the scheme criteria."))
        if gender == "Female only":
            rules.append(("GENDER", "EQUALS", "Female", None, 1,
                          "This scheme is restricted to girl students."))
        state = cfg.get("state", "All India")
        rules.append(("STATE", "IN", state, None, 1, None))
        if routes:
            rules.append(("ADMISSION_ROUTE", "IN", ",".join(routes), None, 1,
                          "Admission route must match the scheme wording (KCET and DCET are separate)."))
        if cfg.get("institute"):
            rules.append(("INSTITUTE_TYPE", "IN", cfg["institute"], None, 1,
                          "The scheme requires a Government or Government-aided institution."))
        if cfg.get("fresh"):
            rules.append(("FRESH_ENTRY", "EQUALS", "FRESH", None, 1,
                          "First-year / fresh applicants only."))

        if rules:
            add("INSERT INTO scholarship_rules")
            add("  (scholarship_id, rule_type, operator, value_text, value_num, mandatory, help_text)")
            add("VALUES")
            vals = []
            for (rtype, op, vtext, vnum, mand, help_text) in rules:
                vals.append(
                    "  (@sid, " + sql_str(rtype) + ", " + sql_str(op) + ", "
                    + sql_str(vtext) + ", " + sql_num(vnum) + ", "
                    + ("TRUE" if mand else "FALSE") + ", " + sql_str(help_text) + ")"
                )
            add(",\n".join(vals) + ";")

    # ---- verification ------------------------------------------------
    add("")
    add("-- Verification summary")
    add("SELECT record_origin, verification_status, COUNT(*) AS records")
    add("FROM scholarships GROUP BY record_origin, verification_status")
    add("ORDER BY record_origin;")
    add("")
    add("COMMIT;")

    return "\n".join(lines) + "\n"


def main():
    wb_path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_WORKBOOK
    records = read_records(wb_path)
    sql = build_sql(records)
    OUT_SQL.write_text(sql, encoding="utf-8")
    print(f"Read {len(records)} workbook records")
    print(f"Wrote {OUT_SQL}")
    print(f"Curated duplicates skipped: {sorted(CURATED_SKIP)}")
    print(f"Rows to insert: {len(records) - len(CURATED_SKIP)}")


if __name__ == "__main__":
    main()
