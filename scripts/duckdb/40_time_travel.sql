-- Time travel / snapshot inspection examples.

-- List snapshots for a table
-- SELECT * FROM iceberg_snapshots('iceberg_demo.demo_silver.orders_curated');

-- Query a previous snapshot (example syntax; snapshot ids vary)
-- SELECT COUNT(*) FROM iceberg_demo.demo_silver.orders_curated AT (VERSION => 1);


