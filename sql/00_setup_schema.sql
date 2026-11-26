-- Performance lab schema. Only PRIMARY KEYS exist on purpose: the indexes that fix the
-- slow queries are created later (sql/03_create_indexes.sql).
DROP TABLE IF EXISTS order_items, orders, products, customers CASCADE;

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    name        TEXT NOT NULL,
    email       TEXT NOT NULL,
    country     TEXT NOT NULL,
    city        TEXT NOT NULL,
    signup_date DATE NOT NULL
);
CREATE TABLE products (
    product_id  INTEGER PRIMARY KEY,
    sku         TEXT NOT NULL,
    name        TEXT NOT NULL,
    category_id INTEGER NOT NULL,
    unit_price  NUMERIC(10,2) NOT NULL
);
CREATE TABLE orders (
    order_id     INTEGER PRIMARY KEY,
    customer_id  INTEGER NOT NULL,          -- no index yet
    order_date   TIMESTAMP NOT NULL,        -- no index yet
    status       TEXT NOT NULL,
    total_amount NUMERIC(12,2) NOT NULL
);
CREATE TABLE order_items (
    order_item_id BIGSERIAL PRIMARY KEY,
    order_id      INTEGER NOT NULL,         -- no index yet
    product_id    INTEGER NOT NULL,         -- no index yet
    quantity      INTEGER NOT NULL,
    unit_price    NUMERIC(10,2) NOT NULL
);
