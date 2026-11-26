-- STEP 1: Identify queries that take more than 5 seconds.
--
-- Option A - pg_stat_statements (best for a real system).
--   postgresql.conf:   shared_preload_libraries = 'pg_stat_statements'   (restart needed)
--   once per database: CREATE EXTENSION pg_stat_statements;
--   then run the three baseline queries (queries/q*_baseline.sql) and look at this list:
SELECT round((mean_exec_time / 1000)::numeric, 2) AS mean_seconds,
       calls,
       round((total_exec_time / 1000)::numeric, 1) AS total_seconds,
       left(regexp_replace(query, '\s+', ' ', 'g'), 110) AS query_start
FROM pg_stat_statements
WHERE mean_exec_time > 5000            -- milliseconds -> > 5 seconds
ORDER BY mean_exec_time DESC
LIMIT 10;

-- Option B - slow query log (no extension needed):
--   ALTER SYSTEM SET log_min_duration_statement = 5000;   -- log anything slower than 5 s
--   SELECT pg_reload_conf();
--   then read the PostgreSQL log file.
--
-- Option C - measure one query by hand:   \timing on     and run the query in psql.
-- (python benchmark.py baseline does this for all three queries and stores the timings.)
