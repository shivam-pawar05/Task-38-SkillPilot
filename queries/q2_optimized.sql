/*+ IndexScan(o idx_orders_order_date)
    NestLoop(o oi)
    IndexOnlyScan(oi idx_order_items_order_id)
    HashJoin(o oi p) */
-- Q2 (AFTER): sargable date range + indexes + optimizer hint (pg_hint_plan).
-- NOTE: pg_hint_plan only reads a hint comment at the very START of the statement, so the
-- explanation is written below the hint, not above it.
--   idx_orders_order_date    (order_date) INCLUDE (order_id, status)
--   idx_order_items_order_id (order_id)   INCLUDE (product_id, quantity, unit_price)
-- Hint meaning: read only March's orders through the date index, nested-loop into order_items
-- with index-only scans, then hash-join the small products table.
-- Without the extension the hint is just a comment; the indexes alone usually give the same plan.
-- Native alternative without the extension (testing only):  SET LOCAL enable_seqscan = off;
SELECT p.category_id,
       COUNT(DISTINCT o.order_id)        AS orders,
       SUM(oi.quantity * oi.unit_price)  AS revenue
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.order_date >= DATE '2026-03-01'
  AND o.order_date <  DATE '2026-04-01'
  AND o.status <> 'cancelled'
GROUP BY p.category_id
ORDER BY revenue DESC;
