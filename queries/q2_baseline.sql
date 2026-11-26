-- Q2 (BEFORE): revenue and order count per product category for March 2026.
-- Problems: date_trunc() on order_date is non-sargable (an index on order_date cannot be used),
-- and order_items has no index on order_id, so both big tables are scanned and hash-joined.
SELECT p.category_id,
       COUNT(DISTINCT o.order_id)        AS orders,
       SUM(oi.quantity * oi.unit_price)  AS revenue
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE date_trunc('month', o.order_date) = DATE '2026-03-01'
  AND o.status <> 'cancelled'
GROUP BY p.category_id
ORDER BY revenue DESC;
