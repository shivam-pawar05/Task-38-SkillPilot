-- Q3 (BEFORE): products that have not been sold since 2026-10-01.
-- Problem: NOT IN (subquery) returning several hundred thousand rows. The list is too big for a
-- hashed subplan (work_mem), so PostgreSQL re-scans the list for every product that was never sold.
SELECT p.product_id, p.sku, p.name
FROM products p
WHERE p.product_id NOT IN (
        SELECT oi.product_id
        FROM order_items oi
        JOIN orders o ON o.order_id = oi.order_id
        WHERE o.order_date >= DATE '2026-10-01')
ORDER BY p.product_id;
