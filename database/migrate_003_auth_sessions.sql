-- =====================================================================
-- Migration 003: authentication methods and server-side sessions
-- Database: scholarship_db
--
-- Run once against an existing copy of the project database:
--   mysql --defaults-extra-file=mysql.cnf scholarship_db < migrate_003_auth_sessions.sql
--
-- What this changes
--   1. provider may be LOCAL, GOOGLE or BOTH.
--      BOTH means the account has a password and a linked Google identity.
--   2. google_id is unique, so one Google account cannot be linked to two users.
--   3. Adds user_sessions. Only a SHA-256 hash of the random session token is
--      stored, never the token itself. Deleting a user deletes their sessions.
-- =====================================================================

USE scholarship_db;

-- 1) An account can support both sign-in methods at the same time.
ALTER TABLE users
    MODIFY COLUMN provider ENUM('LOCAL','GOOGLE','BOTH') NOT NULL DEFAULT 'LOCAL';

-- 2) One Google identity belongs to at most one local account.
--    MySQL permits multiple NULL values in a UNIQUE index.
ALTER TABLE users
    ADD UNIQUE KEY uq_users_google_id (google_id);

-- 3) Server-side sessions. The browser receives a random opaque token; the
--    database stores only its SHA-256 hash. Expired/revoked rows can be removed
--    safely at any time.
CREATE TABLE IF NOT EXISTS user_sessions (
    id            BIGINT       NOT NULL AUTO_INCREMENT,
    user_id       INT          NOT NULL,
    token_hash    CHAR(64)     NOT NULL,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at    DATETIME     NOT NULL,
    last_used_at  DATETIME     NULL,
    revoked_at    DATETIME     NULL,
    user_agent    VARCHAR(255) NULL,
    ip_address    VARCHAR(45)  NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_sessions_token_hash (token_hash),
    KEY idx_sessions_user (user_id),
    KEY idx_sessions_expiry (expires_at),
    CONSTRAINT fk_sessions_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Optional housekeeping (can be run periodically):
-- DELETE FROM user_sessions
--  WHERE expires_at < (UTC_TIMESTAMP() - INTERVAL 1 DAY)
--     OR revoked_at < (UTC_TIMESTAMP() - INTERVAL 1 DAY);
