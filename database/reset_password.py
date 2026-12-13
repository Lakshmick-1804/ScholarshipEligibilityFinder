#!/usr/bin/env python3
"""
Reset a local account password for Scholarship Eligibility Finder.

This is an administrator/offline utility. It is not an HTTP endpoint, so a
website visitor cannot call it. Run it on the computer that hosts the project:

    python database/reset_password.py --email student@example.com

The script prompts for the new password without echoing it, creates a
PBKDF2-HMAC-SHA256 hash in the same format as the Spring Boot backend, and
updates the users table. If the account is linked to Google, its provider
becomes BOTH so email/password and Google Sign-In keep working.

The database password is never printed and is not passed on the command line.
"""

from __future__ import annotations

import argparse
import base64
import getpass
import hashlib
import os
import re
import secrets
import shutil
import subprocess
import sys
from pathlib import Path

PREFIX = "pbkdf2_sha256"
ITERATIONS = 210_000
SALT_BYTES = 16
KEY_BYTES = 32
EMAIL_PATTERN = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")

ROOT = Path(__file__).resolve().parent.parent
PROPERTIES = ROOT / "backend" / "src" / "main" / "resources" / "application.properties"


def parse_properties(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.exists():
        return values
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip()
    return values


def database_name(url: str) -> str:
    match = re.search(r"/([^/?;]+)(?:\?|$)", url)
    return match.group(1) if match else "scholarship_db"


def find_mysql(explicit: str | None) -> str:
    if explicit:
        return explicit
    found = shutil.which("mysql")
    if found:
        return found
    windows_default = Path(r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe")
    if windows_default.exists():
        return str(windows_default)
    return "mysql"


def make_hash(password: str) -> str:
    salt = os.urandom(SALT_BYTES)
    derived = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, ITERATIONS, KEY_BYTES)
    encoder = base64.b64encode
    return "$".join(
        (
            PREFIX,
            str(ITERATIONS),
            encoder(salt).decode("ascii").rstrip("="),
            encoder(derived).decode("ascii").rstrip("="),
        )
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Reset a local account password.")
    parser.add_argument("--email", required=True, help="Account email address")
    parser.add_argument("--mysql", help="Path to the mysql executable")
    parser.add_argument(
        "--defaults-extra-file",
        help="Optional MySQL option file, e.g. C:\\path\\mysql.cnf (keeps the password out of the command line)",
    )
    parser.add_argument(
        "--generate",
        action="store_true",
        help="Generate a temporary password and write it to a local file instead of prompting",
    )
    parser.add_argument(
        "--output",
        default=str(ROOT / "logs" / "temporary_password.txt"),
        help="Where --generate writes the temporary password",
    )
    args = parser.parse_args()

    email = args.email.strip().lower()
    if not EMAIL_PATTERN.match(email):
        print("ERROR: enter a valid email address.", file=sys.stderr)
        return 2

    if args.generate:
        password = "Tmp-" + secrets.token_urlsafe(12) + "!"
    else:
        password = getpass.getpass("New password: ")
        confirm = getpass.getpass("Confirm new password: ")
        if password != confirm:
            print("ERROR: passwords do not match.", file=sys.stderr)
            return 2

    if len(password) < 8:
        print("ERROR: password must be at least 8 characters.", file=sys.stderr)
        return 2
    if len(password) > 128:
        print("ERROR: password must be at most 128 characters.", file=sys.stderr)
        return 2

    properties = parse_properties(PROPERTIES)
    mysql = find_mysql(args.mysql)
    database = database_name(properties.get("spring.datasource.url", ""))

    command = [mysql]
    environment = os.environ.copy()

    if args.defaults_extra_file:
        command.append(f"--defaults-extra-file={args.defaults_extra_file}")
    else:
        username = properties.get("spring.datasource.username", "root")
        db_password = properties.get("spring.datasource.password", "")
        command.extend(["-u", username])
        environment["MYSQL_PWD"] = db_password

    password_hash = make_hash(password)
    # The hash is base64 and contains no single quotes. The email is checked
    # above; doubling quotes keeps this safe even for unusual valid addresses.
    safe_email = email.replace("'", "''")
    sql = (
        f"USE `{database}`; "
        f"UPDATE users SET password_hash = '{password_hash}', "
        f"provider = IF(google_id IS NULL, 'LOCAL', 'BOTH') "
        f"WHERE email = '{safe_email}'; "
        "SELECT ROW_COUNT() AS updated_rows;"
    )
    command.extend(["-N", "-B", "-e", sql])

    try:
        result = subprocess.run(
            command,
            env=environment,
            capture_output=True,
            text=True,
            check=False,
        )
    except FileNotFoundError:
        print("ERROR: mysql client not found. Pass --mysql with its full path.", file=sys.stderr)
        return 3

    if result.returncode != 0:
        print("ERROR: the database update failed.", file=sys.stderr)
        print(result.stderr.strip(), file=sys.stderr)
        return 4

    rows = result.stdout.strip().splitlines()
    updated = rows[-1] if rows else "0"
    if updated == "0":
        print(f"ERROR: no account found with email {email}.", file=sys.stderr)
        return 5

    if args.generate:
        output = Path(args.output)
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(
            "Scholarship Eligibility Finder - temporary password\n"
            f"Email: {email}\n"
            f"Temporary password: {password}\n"
            "Sign in, open Account, change this password, then delete this file.\n",
            encoding="utf-8",
        )
        print(f"Temporary password saved to {output}")
        print("Do not commit or share that file.")
    else:
        print("Password updated. Keep the new password private.")

    print("If this account was Google-only, it now supports both sign-in methods.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
