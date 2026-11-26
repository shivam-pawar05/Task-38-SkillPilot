-- STEP 2: Create indexes based on how the columns are used.
--
-- Column usage in the three queries:
--   Q1  orders.customer_id  (equality filter in a correlated subquery)  + order_date / total_amount (read)
--   Q2  orders.order_date   (range filter)    order_items.order_id (join key)  + columns read from items
--   Q3  orders.order_date   (range filter)    order_items.order_id (join key)  + product_id (anti-join key)

-- Q1: equality column first, then the column used by MAX(); INCLUDE makes it an index-only scan
CREATE INDEX idx_orders_customer_date
    ON orders (customer_id, order_date) INCLUDE (total_amount);

-- Q2 + Q3: range filter on order_date; INCLUDE the other columns the queries read from orders
CREATE INDEX idx_orders_order_date
    ON orders (order_date) INCLUDE (order_id, status);

-- Q2 + Q3: join key; INCLUDE everything read from order_items so no table access is needed
CREATE INDEX idx_order_items_order_id
    ON order_items (order_id) INCLUDE (product_id, quantity, unit_price);

-- Q3: supports the per-product anti-join probe if the planner prefers it
CREATE INDEX idx_order_items_product_id
    ON order_items (product_id) INCLUDE (order_id);

-- index-only scans need a current visibility map and fresh statistics
VACUUM (ANALYZE) orders;
VACUUM (ANALYZE) order_items;

SELECT indexrelname AS index_name, pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE indexrelname LIKE 'idx\_%'
ORDER BY indexrelname;
