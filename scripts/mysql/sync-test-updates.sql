-- Run manually AFTER the initial DuckDB -> Iceberg load to generate new/updated rows.
-- This is used to demonstrate DuckDB polling/incremental sync.

USE demo_db;

-- New user + product + order (distinct IDs from seed data)
INSERT INTO users (id, name, email, country)
VALUES (30001, 'user_30001', 'user_30001@example.com', 'USA');

INSERT INTO products (id, sku, name, category, price)
VALUES (3001, 'SKU-003001', 'product_3001', 'Electronics', 199.99);

INSERT INTO orders (id, user_id, product_id, status, total_amount, order_date)
VALUES (300001, 30001, 3001, 'paid', 199.99, CURRENT_DATE());

-- Update a few existing rows (bumps updated_at automatically)
UPDATE users SET country = 'Canada' WHERE id IN (1, 2, 3);
UPDATE orders SET status = 'shipped' WHERE id IN (10, 11, 12);


