-- =====================================================================
-- Migration 007: Deadline Notifications, Push Subscriptions & Indexes
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- =====================================================================

-- 1. Notification preferences on users
ALTER TABLE users
    ADD COLUMN notifications_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER state_name,
    ADD COLUMN remind_7_days TINYINT(1) NOT NULL DEFAULT 1 AFTER notifications_enabled,
    ADD COLUMN remind_3_days TINYINT(1) NOT NULL DEFAULT 1 AFTER remind_7_days,
    ADD COLUMN remind_1_day TINYINT(1) NOT NULL DEFAULT 1 AFTER remind_3_days;

-- 2. Browser / mobile Web Push subscriptions (VAPID)
CREATE TABLE IF NOT EXISTS push_subscriptions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    endpoint VARCHAR(500) NOT NULL,
    p256dh VARCHAR(255) NOT NULL,
    auth_key VARCHAR(255) NOT NULL,
    user_agent VARCHAR(255) DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_push_endpoint (endpoint),
    KEY idx_push_user (user_id),
    CONSTRAINT fk_push_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3. Notification history & deduplication table
CREATE TABLE IF NOT EXISTS notifications (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    reminder_interval INT NOT NULL,
    title VARCHAR(180) NOT NULL,
    message VARCHAR(500) NOT NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    push_sent TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_notif_dedup (user_id, scholarship_id, reminder_interval),
    KEY idx_notif_user_read (user_id, is_read, created_at),
    CONSTRAINT fk_notif_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4. Performance indexes for frequent queries
CREATE INDEX idx_scholarships_status_deadline ON scholarships (status, application_deadline);
CREATE INDEX idx_scholarships_status_gov ON scholarships (status, government_category);
