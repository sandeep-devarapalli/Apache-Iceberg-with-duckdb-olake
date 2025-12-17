-- Basic validation queries once tables exist in the catalog namespace.
-- Replace namespace/schema names as needed (depends on ingestion).

-- Example: list schemas / tables
SHOW ALL TABLES;

-- If OLake creates a namespace like iceberg_job_demo_db, you might do:
-- SHOW TABLES FROM iceberg_demo.iceberg_job_demo_db;
-- SELECT COUNT(*) FROM iceberg_demo.iceberg_job_demo_db.orders;


