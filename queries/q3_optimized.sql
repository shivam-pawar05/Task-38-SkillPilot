/*+ Set(work_mem "128MB")
    IndexScan(o idx_orders_order_date) */
-- Q3 (AFTER): NOT IN rewritten as NOT EXISTS (same result because product_id is never NULL),
-- which PostgreSQL executes as a fast anti-join, plus indexes and hints.
-- Hints: use the order_date index for the recent orders, and give this query more work_mem
-- (Set hint) so the hash anti-join does not spill to disk.
SELECT p.product_id, p.sku, p.name
FROM products p
WHERE NOT EXISTS (
        SELECT 1
        FROM order_items oi
        JOIN orders o ON o.order_id = oi.order_id
        WHERE oi.product_id = p.product_id
          AND o.order_date >= DATE '2026-10-01')
ORDER BY p.product_id;
