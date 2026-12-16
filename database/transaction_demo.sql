-- =====================================================================
-- Scholarship Eligibility Finder
-- Transaction, concurrency and recovery demonstration
-- File: database/transaction_demo.sql
-- ---------------------------------------------------------------------
-- HOW TO RUN
--   mysql --table -u root scholarship_db < database/transaction_demo.sql
--
-- Every data-changing statement is followed by ROLLBACK or by a ROLLBACK
-- TO SAVEPOINT, so the live catalogue is not modified. The file is safe
-- to run repeatedly.
--
-- Syllabus coverage: transaction processing, ACID, recoverability,
-- serializability, two-phase locking, NO-UNDO/REDO and recovery concepts.
-- MySQL/InnoDB uses write-ahead redo logging plus undo logs. It does NOT
-- implement shadow paging; that limitation is explained at the end.
-- =====================================================================

USE scholarship_db;
SET NAMES utf8mb4;


-- =====================================================================
-- 1. TRANSACTION SETTINGS
-- =====================================================================

SELECT @@transaction_isolation AS isolation_level,
       @@autocommit AS autocommit,
       @@innodb_lock_wait_timeout AS lock_wait_timeout,
       @@innodb_flush_log_at_trx_commit AS flush_log_at_commit;


-- =====================================================================
-- 2. ATOMICITY / ROLLBACK
--    The update and its audit trigger row are both rolled back.
-- =====================================================================

SELECT '2. Before the failed transaction' AS demo_section;
SELECT id, verification_status, last_verified_date
FROM scholarships
WHERE id = 1;

START TRANSACTION;
UPDATE scholarships
SET verification_status = 'VERIFIED',
    last_verified_date = NULL
WHERE id = 1;

SELECT '2. Inside the transaction (trigger filled the date)' AS demo_section;
SELECT id, verification_status, last_verified_date
FROM scholarships
WHERE id = 1;

SELECT '2. Audit row written inside the same transaction' AS demo_section;
SELECT action, old_verification_status, new_verification_status, changed_by
FROM scholarship_audit_log
WHERE scholarship_id = 1
ORDER BY id DESC
LIMIT 1;

ROLLBACK;

SELECT '2. After ROLLBACK (both the row and the audit entry are gone)' AS demo_section;
SELECT id, verification_status, last_verified_date
FROM scholarships
WHERE id = 1;


-- =====================================================================
-- 3. SAVEPOINT / PARTIAL ROLLBACK
--    The note update is undone; the transaction still commits cleanly.
-- =====================================================================

START TRANSACTION;
SAVEPOINT before_note;

UPDATE scholarships
SET verification_note = 'transaction demo - should be rolled back'
WHERE id = 1;

SELECT '3. Inside the savepoint' AS demo_section;
SELECT id, verification_note FROM scholarships WHERE id = 1;

ROLLBACK TO SAVEPOINT before_note;
COMMIT;

SELECT '3. After ROLLBACK TO SAVEPOINT' AS demo_section;
SELECT id, verification_note FROM scholarships WHERE id = 1;


-- =====================================================================
-- 4. ISOLATION LEVELS
--    REPEATABLE READ is the MySQL default. READ COMMITTED is shown here
--    as a comparison; the session setting is restored afterwards.
-- =====================================================================

SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT '4. READ COMMITTED read' AS demo_section;
SELECT COUNT(*) AS active_scholarships
FROM scholarships
WHERE status = 'ACTIVE';
COMMIT;
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT @@transaction_isolation AS restored_isolation_level;


-- =====================================================================
-- 5. TWO-PHASE LOCKING / ROW-LEVEL LOCKING
--    InnoDB acquires locks and holds them until COMMIT or ROLLBACK.
--    To observe blocking, run the block below in session A, then run the
--    UPDATE in session B before session A rolls back.
-- =====================================================================

-- Session A:
START TRANSACTION;
SELECT id, name, application_status
FROM scholarships
WHERE id = 1
FOR UPDATE;

-- Session B (run in a second mysql window while A is still open):
--   START TRANSACTION;
--   UPDATE scholarships SET application_status = 'CLOSED' WHERE id = 1;
--   -- This waits for session A to release the lock.
--   ROLLBACK;

-- Session A releases the lock:
ROLLBACK;

-- Current lock information (may be empty when no transaction is active).
SELECT ENGINE_TRANSACTION_ID,
       OBJECT_NAME,
       INDEX_NAME,
       LOCK_TYPE,
       LOCK_MODE,
       LOCK_STATUS
FROM performance_schema.data_locks;


-- =====================================================================
-- 6. RECOVERY CONCEPTS
--    InnoDB is a write-ahead-logging engine:
--      * redo log  -> committed changes can be replayed after a crash
--      * undo log  -> uncommitted changes can be rolled back after a crash
--      * binary log -> point-in-time recovery and replication
--    The project takes logical backups with mysqldump; see database/backup/.
-- =====================================================================

SELECT '6. InnoDB recovery settings' AS demo_section;
SHOW VARIABLES LIKE 'innodb_flush_log_at_trx_commit';
SHOW VARIABLES LIKE 'innodb_redo_log_capacity';
SHOW VARIABLES LIKE 'innodb_undo_tablespaces';
SHOW VARIABLES LIKE 'log_bin';
SHOW VARIABLES LIKE 'binlog_format';

-- Optional: inspect the live engine status. This row is verbose.
-- SHOW ENGINE INNODB STATUS;

-- =====================================================================
-- 7. LIMITATIONS
-- ---------------------------------------------------------------------
-- * MySQL has no CREATE ASSERTION; CHECK constraints + triggers + the
--   v_assertion_violations view are the closest SQL alternatives.
-- * InnoDB does not implement shadow paging. It uses WAL + redo/undo.
-- * Two-phase locking is automatic inside InnoDB; SELECT ... FOR UPDATE
--   is the explicit way to request an exclusive row lock in application
--   code. Deadlock detection is automatic; the victim transaction is
--   rolled back by the server.
-- * REPEATABLE READ is the default isolation level. READ COMMITTED is
--   available but changes the visibility of committed rows.
-- =====================================================================
