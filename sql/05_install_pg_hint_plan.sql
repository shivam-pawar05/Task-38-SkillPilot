-- PostgreSQL has no built-in optimizer hints. The pg_hint_plan extension adds them
-- as special comments  /*+ ... */  placed before the statement.
--
-- Install the package first (Ubuntu/Debian, PGDG repo; replace 16 with your version):
--     sudo apt install postgresql-16-pg-hint-plan
-- (RHEL: pg_hint_plan_16 from PGDG.  Windows: no official binary - see README for the fallback.)
--
-- Per database:
CREATE EXTENSION IF NOT EXISTS pg_hint_plan;
-- Per session (benchmark.py does this automatically):
LOAD 'pg_hint_plan';
-- To see whether a hint was used:
SET pg_hint_plan.debug_print = on;
SET client_min_messages = log;
-- Permanently for all sessions (postgresql.conf):  session_preload_libraries = 'pg_hint_plan'
