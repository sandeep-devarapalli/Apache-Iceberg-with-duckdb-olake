-- Seed data for demo_db with realistic volumes and watermarks.
-- Targets:
--   users:        10,000
--   products:      1,000
--   orders:      100,000
--   user_sessions: 50,000
--
-- Watermarks:
--   created_at spread across ~365 days
--   updated_at >= created_at
--   A subset of rows have very recent updated_at values to demonstrate incremental sync.

USE demo_db;

-- Populate numbers 0..99999 using cross joins (fast, no recursion limits).
INSERT INTO numbers(n)
SELECT ones.n
     + tens.n * 10
     + hundreds.n * 100
     + thousands.n * 1000
     + ten_thousands.n * 10000 AS n
FROM (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) ones
CROSS JOIN (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) tens
CROSS JOIN (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) hundreds
CROSS JOIN (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) thousands
CROSS JOIN (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) ten_thousands
ORDER BY n;

-- Users (10k)
INSERT INTO users (id, name, email, country, created_at, updated_at)
SELECT
  n + 1 AS id,
  CONCAT('user_', LPAD(n + 1, 5, '0')) AS name,
  CONCAT('user_', LPAD(n + 1, 5, '0'), '@example.com') AS email,
  ELT((n % 10) + 1, 'USA','Canada','UK','Germany','France','Spain','Japan','India','Australia','Brazil') AS country,
  (NOW() - INTERVAL (n % 365) DAY - INTERVAL (n % 24) HOUR - INTERVAL (n % 60) MINUTE) AS created_at,
  CASE
    WHEN (n % 20) = 0 THEN (NOW() - INTERVAL (n % 120) MINUTE) -- recent updates
    ELSE (NOW() - INTERVAL (n % 365) DAY - INTERVAL (n % 24) HOUR)
  END AS updated_at
FROM numbers
WHERE n < 10000;

-- Products (1k)
INSERT INTO products (id, sku, name, category, price, created_at, updated_at)
SELECT
  n + 1 AS id,
  CONCAT('SKU-', LPAD(n + 1, 6, '0')) AS sku,
  CONCAT('product_', LPAD(n + 1, 4, '0')) AS name,
  ELT((n % 9) + 1, 'Electronics','Gaming','Software','Home','Health','Books','Education','Accessories','Furniture') AS category,
  ROUND(5 + ((n * 37) % 5000) / 10, 2) AS price,
  (NOW() - INTERVAL (n % 365) DAY) AS created_at,
  CASE
    WHEN (n % 25) = 0 THEN (NOW() - INTERVAL (n % 300) MINUTE)
    ELSE (NOW() - INTERVAL (n % 365) DAY)
  END AS updated_at
FROM numbers
WHERE n < 1000;

-- Orders (100k)
INSERT INTO orders (id, user_id, product_id, status, total_amount, order_date, created_at, updated_at)
SELECT
  n + 1 AS id,
  (n % 10000) + 1 AS user_id,
  (n % 1000) + 1 AS product_id,
  ELT((n % 5) + 1, 'created','paid','shipped','delivered','cancelled') AS status,
  ROUND(10 + ((n * 91) % 25000) / 100, 2) AS total_amount,
  DATE(NOW() - INTERVAL (n % 365) DAY) AS order_date,
  (NOW() - INTERVAL (n % 365) DAY - INTERVAL (n % 24) HOUR) AS created_at,
  CASE
    WHEN (n % 50) = 0 THEN (NOW() - INTERVAL (n % 60) MINUTE) -- recent updates for incremental sync demo
    ELSE (NOW() - INTERVAL (n % 365) DAY - INTERVAL (n % 24) HOUR)
  END AS updated_at
FROM numbers
WHERE n < 100000;

-- User sessions (50k)
INSERT INTO user_sessions (id, user_id, login_time, logout_time, device, created_at, updated_at)
SELECT
  n + 1 AS id,
  (n % 10000) + 1 AS user_id,
  (NOW() - INTERVAL (n % 180) DAY - INTERVAL (n % 24) HOUR - INTERVAL (n % 60) MINUTE) AS login_time,
  (NOW() - INTERVAL (n % 180) DAY - INTERVAL (n % 24) HOUR - INTERVAL ((n % 60) - 30) MINUTE) AS logout_time,
  ELT((n % 5) + 1, 'web','ios','android','tablet','api') AS device,
  (NOW() - INTERVAL (n % 180) DAY - INTERVAL (n % 24) HOUR) AS created_at,
  CASE
    WHEN (n % 40) = 0 THEN (NOW() - INTERVAL (n % 180) MINUTE)
    ELSE (NOW() - INTERVAL (n % 180) DAY - INTERVAL (n % 24) HOUR)
  END AS updated_at
FROM numbers
WHERE n < 50000;


