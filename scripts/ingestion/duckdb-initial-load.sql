-- DuckDB-driven initial load from MySQL -> Iceberg tables.
-- This is NOT CDC. It's a full snapshot load.
--
-- Prereqs:
--   - Run scripts/duckdb/00_extensions.sql
--   - Run scripts/duckdb/01_minio_settings.sql
--   - Attach a catalog: scripts/duckdb/10_attach_rest_catalog.sql OR scripts/duckdb/11_attach_lakekeeper.sql

-- Connect to MySQL source via DuckDB's mysql extension.
INSTALL mysql;
LOAD mysql;

ATTACH 'host=mysql port=3306 user=olake password=olake_pass database=demo_db' AS mysql_src (TYPE MYSQL);

-- Create a raw namespace in the catalog for the demo.
-- (Namespace naming is up to you; we use demo_raw.)
CREATE SCHEMA IF NOT EXISTS iceberg_demo.demo_raw;

-- Full loads (overwrite by dropping tables if they already exist)
DROP TABLE IF EXISTS iceberg_demo.demo_raw.users;
CREATE TABLE iceberg_demo.demo_raw.users
AS
SELECT * FROM mysql_src.users;

DROP TABLE IF EXISTS iceberg_demo.demo_raw.products;
CREATE TABLE iceberg_demo.demo_raw.products
AS
SELECT * FROM mysql_src.products;

DROP TABLE IF EXISTS iceberg_demo.demo_raw.orders;
CREATE TABLE iceberg_demo.demo_raw.orders
AS
SELECT * FROM mysql_src.orders;

DROP TABLE IF EXISTS iceberg_demo.demo_raw.user_sessions;
CREATE TABLE iceberg_demo.demo_raw.user_sessions
AS
SELECT * FROM mysql_src.user_sessions;


