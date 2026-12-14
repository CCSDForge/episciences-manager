-- ============================================================================
-- Migration: Drop legacy JSON visibility columns
-- Date: 2026-12-13
-- Description: Final cleanup of 20260603_visibility_json_to_enum_set.sql.
--              The application now uses only:
--                - news.visibility_enum  (ENUM)
--                - pages.visibility_set  (SET)
--              The new columns KEEP their names (no rename to "visibility").
--
-- PREREQUISITES:
--   1. Backup:  mysqldump episciences news pages > backup_visibility.sql
--   2. No other project reads news.visibility / pages.visibility (JSON) anymore.
--   3. Run during the same maintenance window as the deployment of the code
--      that no longer maps the JSON column (old code writes "visibility",
--      new code does not → each one breaks with the other schema).
-- ============================================================================

-- ============================================================================
-- STEP 1: Drop legacy JSON columns
-- ============================================================================

-- (MySQL 8 has no "DROP COLUMN IF EXISTS": skip this step if already done)
ALTER TABLE news  DROP COLUMN visibility;
ALTER TABLE pages DROP COLUMN visibility;

-- ============================================================================
-- STEP 2: Backfill NULL / empty values before enforcing NOT NULL
-- ============================================================================

UPDATE news  SET visibility_enum = 'public' WHERE visibility_enum IS NULL OR visibility_enum = '';
UPDATE pages SET visibility_set  = 'public' WHERE visibility_set  IS NULL OR visibility_set  = '';

-- ============================================================================
-- STEP 3: Enforce NOT NULL (matches Doctrine mapping: nullable: false)
-- ============================================================================

ALTER TABLE news
    MODIFY visibility_enum ENUM('public', 'private') NOT NULL DEFAULT 'public';

ALTER TABLE pages
    MODIFY visibility_set SET(
        'public',
        'member',
        'editor',
        'chief_editor',
        'administrator',
        'secretary',
        'webmaster',
        'guest_editor'
    ) NOT NULL DEFAULT 'public';

-- ============================================================================
-- STEP 4: Verification
-- ============================================================================

SHOW COLUMNS FROM news  LIKE 'visibility%';   -- expect only visibility_enum
SHOW COLUMNS FROM pages LIKE 'visibility%';   -- expect only visibility_set

SELECT COUNT(*) AS news_null  FROM news  WHERE visibility_enum IS NULL;  -- expect 0
SELECT COUNT(*) AS pages_null FROM pages WHERE visibility_set  IS NULL;  -- expect 0
