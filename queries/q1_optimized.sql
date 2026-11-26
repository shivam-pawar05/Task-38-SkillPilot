-- Q1 (AFTER): the SQL is unchanged - the fix is the index idx_orders_customer_date
-- (customer_id, order_date) INCLUDE (total_amount), which turns every subquery into a tiny
-- index-only lookup. No optimizer hint is needed: the planner already picks that index.
SELECT c.customer_id,
       c.name,
       (SELECT MAX(o.order_date)   FROM orders o WHERE o.customer_id = c.customer_id) AS last_order_date,
       (SELECT SUM(o.total_amount) FROM orders o WHERE o.customer_id = c.customer_id) AS lifetime_spend
FROM customers c
WHERE c.customer_id BETWEEN 1 AND 100
ORDER BY c.customer_id;
