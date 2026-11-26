-- Q1 (BEFORE): last order date and lifetime spend for a batch of 100 customers.
-- Problem: two correlated subqueries per customer, and orders has no index on customer_id,
-- so each one is a full scan of the orders table: 100 customers x 2 scans.
SELECT c.customer_id,
       c.name,
       (SELECT MAX(o.order_date)   FROM orders o WHERE o.customer_id = c.customer_id) AS last_order_date,
       (SELECT SUM(o.total_amount) FROM orders o WHERE o.customer_id = c.customer_id) AS lifetime_spend
FROM customers c
WHERE c.customer_id BETWEEN 1 AND 100
ORDER BY c.customer_id;
