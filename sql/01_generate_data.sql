-- Generates deterministic test data (no randomness, so every run gives the same data).
-- scale 1 = 2,000,000 orders, ~5,000,000 order items, 50,000 customers, 20,000 products.
-- Use a smaller scale on a weak machine:  psql -v scale=0.25 -f sql/01_generate_data.sql
-- (at small scales the baseline queries may no longer exceed 5 seconds)
\if :{?scale}
\else
  \set scale 1
\endif

SELECT (2000000 * :scale)::int AS n_orders,
       (50000   * :scale)::int AS n_cust,
       (20000   * :scale)::int AS n_prod \gset

TRUNCATE order_items, orders, products, customers RESTART IDENTITY;

INSERT INTO customers
SELECT g, 'Customer ' || g, 'user' || g || '@example.com',
       (ARRAY['IN','US','UK','DE','JP','BR','FR','AU'])[1 + g % 8],
       'City ' || (g % 200),
       DATE '2024-01-01' + (g % 700)
FROM generate_series(1, :n_cust) AS g;

INSERT INTO products
SELECT g, 'SKU-' || lpad(g::text, 6, '0'), 'Product ' || g, 1 + g % 20,
       round((5 + (g % 500) * 0.9)::numeric, 2)
FROM generate_series(1, :n_prod) AS g;

-- Orders spread over 2025-01-01 .. 2026-12-31
INSERT INTO orders
SELECT g,
       1 + ((g::bigint * 7919) % :n_cust),
       TIMESTAMP '2025-01-01' + ((g::bigint * 104729) % 63072000) * INTERVAL '1 second',
       (ARRAY['paid','shipped','delivered','delivered','cancelled','pending'])[1 + g % 6],
       round((10 + (g % 49000) / 100.0)::numeric, 2)
FROM generate_series(1, :n_orders) AS g;

-- 1-4 items per order; only the first 90% of products are ever sold (so Q3 has results)
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o,
       1 + ((o::bigint * 31 + k * 977) % (:n_prod * 9 / 10)),
       1 + (o + k) % 5,
       round((5 + ((o + k * 13) % 5000) / 10.0)::numeric, 2)
FROM generate_series(1, :n_orders) AS o
CROSS JOIN LATERAL generate_series(1, 1 + o % 4) AS k;

-- fresh statistics + visibility map (needed for index-only scans later)
VACUUM (ANALYZE) customers;
VACUUM (ANALYZE) products;
VACUUM (ANALYZE) orders;
VACUUM (ANALYZE) order_items;

SELECT 'customers' AS tbl, count(*) AS row_count, pg_size_pretty(pg_total_relation_size('customers')) AS size FROM customers
UNION ALL SELECT 'products',    count(*), pg_size_pretty(pg_total_relation_size('products'))    FROM products
UNION ALL SELECT 'orders',      count(*), pg_size_pretty(pg_total_relation_size('orders'))      FROM orders
UNION ALL SELECT 'order_items', count(*), pg_size_pretty(pg_total_relation_size('order_items')) FROM order_items;
