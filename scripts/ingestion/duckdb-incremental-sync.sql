-- DuckDB-driven incremental sync from MySQL -> Iceberg tables.
-- This is a polling approach based on watermarks (updated_at + id).
--
-- Notes:
-- - We keep a per-table watermark in /workspace/state/table_watermarks.json
-- - For simplicity, this script demonstrates the core query shape.
-- - The wrapper script (duckdb-sync.sh) updates the watermark file between runs.

-- Prereqs:
--   - Run scripts/duckdb/00_extensions.sql
--   - Run scripts/duckdb/01_minio_settings.sql
--   - Attach a catalog: scripts/duckdb/10_attach_rest_catalog.sql OR scripts/duckdb/11_attach_lakekeeper.sql
--   - Ensure tables exist in iceberg_demo.demo_raw (run initial load at least once)

INSTALL mysql;
LOAD mysql;

ATTACH 'host=mysql port=3306 user=olake password=olake_pass database=demo_db' AS mysql_src (TYPE MYSQL);

-- Example incremental append for orders based on an external watermark.
-- The wrapper should replace the placeholders below before executing:
--   {{LAST_UPDATED_AT}} and {{LAST_ID}}
--
-- In practice you can run per-table.

-- ORDERS
INSERT INTO iceberg_demo.demo_raw.orders
SELECT *
FROM mysql_src.orders
WHERE
  (updated_at > TIMESTAMP '{{LAST_UPDATED_AT}}')
  OR (updated_at = TIMESTAMP '{{LAST_UPDATED_AT}}' AND id > {{LAST_ID}});


