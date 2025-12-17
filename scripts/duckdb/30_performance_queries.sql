-- Performance-oriented queries (work best after ingesting the 100k+ order dataset into Iceberg).

-- Aggregation + window function
SELECT
  user_id,
  COUNT(*) AS order_count,
  SUM(total_amount) AS total_spent,
  AVG(total_amount) AS avg_order_value,
  RANK() OVER (ORDER BY SUM(total_amount) DESC) AS customer_rank
FROM iceberg_demo.demo_raw.orders
GROUP BY user_id
ORDER BY total_spent DESC
LIMIT 10;

-- Join performance
SELECT
  u.id,
  u.name,
  u.email,
  COUNT(o.id) AS total_orders,
  SUM(o.total_amount) AS lifetime_value,
  AVG(o.total_amount) AS avg_order_value
FROM iceberg_demo.demo_raw.users u
JOIN iceberg_demo.demo_raw.orders o ON u.id = o.user_id
GROUP BY u.id, u.name, u.email
HAVING COUNT(o.id) > 5
ORDER BY lifetime_value DESC
LIMIT 20;


