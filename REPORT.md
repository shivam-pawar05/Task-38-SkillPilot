# Query Tuning Report

**Database:** PostgreSQL ____   **Hardware:** ______   **Data scale:** ____ (orders: ______)   **Date:** ______
**pg_hint_plan used:** yes / no

## 1. Slow queries identified (> 5 s)
| Query | Baseline time (s) | Why it is slow (from `plan_baseline_qN.txt`) |
|---|---|---|
| Q1 | | e.g. Seq Scan on orders executed 200 times (loops=...) |
| Q2 | | e.g. Seq Scan on orders + order_items, Hash Join, non-sargable filter |
| Q3 | | e.g. SubPlan re-scanned for every product |

## 2. Indexes created
| Index | Columns | Used by | Size |
|---|---|---|---|
| idx_orders_customer_date | (customer_id, order_date) INCLUDE (total_amount) | Q1 | |
| idx_orders_order_date | (order_date) INCLUDE (order_id, status) | Q2, Q3 | |
| idx_order_items_order_id | (order_id) INCLUDE (product_id, quantity, unit_price) | Q2, Q3 | |
| idx_order_items_product_id | (product_id) INCLUDE (order_id) | Q3 | |

## 3. Rewrites and hints
| Query | Rewrite | Hint(s) | Hint used? (see plan_optimized_qN.txt) |
|---|---|---|---|
| Q1 | none | none | n/a |
| Q2 | date_trunc() -> date range | IndexScan, NestLoop, IndexOnlyScan, HashJoin | |
| Q3 | NOT IN -> NOT EXISTS | Set(work_mem), IndexScan | |

## 4. Before / after execution times
Paste `results/summary.md` here:

| Query | Before (median s) | After (median s) | Speed-up | Same result? |
|---|---|---|---|---|
| | | | | |

## 5. Plan highlights (before -> after)
- Q1: Seq Scan on orders (loops=200) -> Index Only Scan using idx_orders_customer_date
- Q2: ...
- Q3: ...

## 6. Conclusions
(2-4 sentences: which change gave the biggest gain, what each hint contributed - compare a run with and without
the hint - and the cost of the indexes in disk space and write speed.)
