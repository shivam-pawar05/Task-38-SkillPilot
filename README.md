# Rewrite Three Slow Queries with Indexes and Hints (PostgreSQL)

Goal: find three queries that run longer than 5 seconds, speed them up with indexes, rewrites and
optimizer hints, and document the before/after execution times.

## Quick start
    pip install -r requirements.txt
    ./run_all.sh perf_lab 1        # create DB, load data, measure before, add indexes, measure after, report

Needs PostgreSQL 14+ (psql and createdb on PATH). Optimizer hints need the **pg_hint_plan**
extension (see "About hints"); everything else works without it. The "before" run can take several
minutes (that is the point of the exercise); each query is stopped after 600 s.

## Steps mapped to files
| Step | What | Where |
|---|---|---|
| 1 | Identify three queries > 5 s | `queries/q*_baseline.sql`, measured by `benchmark.py baseline`; how to find them on a real system: `sql/02_find_slow_queries.sql` |
| 2 | Create indexes from column usage | `sql/03_create_indexes.sql` (reasoning in the comments and below) |
| 3 | Apply hints and retest | `queries/q*_optimized.sql`, `benchmark.py optimized`, `benchmark.py explain optimized` |
| 4 | Document before/after times | `results/summary.md` (generated) + `REPORT.md` (write-up template) |

## The three queries
| | Slow because | Fix | Hint |
|---|---|---|---|
| Q1 last order and lifetime spend for 100 customers | 2 correlated subqueries per customer, each a full scan of `orders` (no index on `customer_id`) | `idx_orders_customer_date (customer_id, order_date) INCLUDE (total_amount)` -> index-only lookups | none needed |
| Q2 March sales per category (3-table join) | `date_trunc()` on `order_date` is non-sargable; no index on `order_items.order_id`; both big tables scanned | rewrite to a date range; `idx_orders_order_date`, `idx_order_items_order_id` | `IndexScan`, `NestLoop`, `IndexOnlyScan`, `HashJoin` |
| Q3 products not sold since 1 Oct | `NOT IN (subquery)` with a huge list cannot be hashed, so the list is rescanned per product | rewrite to `NOT EXISTS` (anti-join); same indexes | `Set(work_mem)`, `IndexScan` |

Data (scale 1): 2,000,000 orders, ~5,000,000 order items, 50,000 customers, 20,000 products;
deterministic, so everyone gets identical data. A smaller scale (`./run_all.sh perf_lab 0.25`) loads
faster, but the baselines may then drop below 5 s.

## About hints
PostgreSQL has no built-in hints. `pg_hint_plan` adds them as a comment at the very start of the
statement: `/*+ IndexScan(o idx_orders_order_date) */ SELECT ...`.
- Install: `sudo apt install postgresql-16-pg-hint-plan`, then `sql/05_install_pg_hint_plan.sql`.
- `benchmark.py` runs `LOAD 'pg_hint_plan'` itself; if it is missing it says so and continues (hints are then plain comments).
- `benchmark.py explain optimized` saves the plans plus pg_hint_plan's "used hint / not used hint" messages in `results/`.
- Hints are advisory: a hint that does not apply is reported, not an error. Always confirm in the plan.
- No extension (e.g. Windows)? The indexes and rewrites still do most of the work. Native knobs for testing:
  `SET work_mem = '128MB'`, `SET LOCAL enable_seqscan = off`, `SET LOCAL enable_hashjoin = off`.

Same idea in other databases: Oracle `SELECT /*+ INDEX(o idx_orders_order_date) */ ...`;
MySQL `SELECT /*+ INDEX(o idx_orders_order_date) */ ...` or `FROM orders o USE INDEX (idx_...)`.

## Verifying correctness
`benchmark.py` stores a checksum of each result set. `results/summary.md` shows "Same result? yes" only if
the optimized query returns exactly the same rows as the original (important for the Q2 and Q3 rewrites).

## Repeat the experiment
    psql -d perf_lab -f sql/04_drop_indexes.sql      # back to "before"
    python3 benchmark.py baseline

## Caveats
- Timings depend on your hardware, cache and PostgreSQL settings. The first run of a query is cold, later runs
  are cached, which is why the median of 3 runs is reported.
- Indexes cost disk space and slow down INSERT/UPDATE; `sql/03_create_indexes.sql` prints their sizes.
