# Building a data lakehouse with Apache Iceberg, DuckDB, Lakekeeper and OLake

This is a practical, local-first guide to building (and understanding) a modern lakehouse stack centered around **Apache Iceberg** tables and **DuckDB** SQL—without Spark, Kafka, or a managed warehouse.

You’ll get both:

- A **complete hands-on demo** (MySQL → Iceberg on MinIO → DuckDB queries)
- A **complete practical guide** to DuckDB + Iceberg (read paths, catalogs, S3/MinIO config, writes, time travel, troubleshooting, and “is it enough?” decisions)

### What you’ll build

- **Object storage**: MinIO (S3-compatible)
- **Table format**: Apache Iceberg (ACID, snapshots, schema evolution)
- **Catalog (choose one)**:
  - **Iceberg REST Catalog** (PostgreSQL-backed)
  - **Lakekeeper** (REST catalog implementation)
- **Query / transform engine**: DuckDB
- **Ingestion (choose one)**:
  - **OLake** (CDC into Iceberg)
  - **DuckDB incremental sync** (polling/watermark-based, not binlog CDC)

## Table of contents

1. [What DuckDB’s Iceberg integration is (and what it isn’t)](#what-duckdbs-iceberg-integration-is-and-what-it-isnt)
2. [Quickstart: install/load + first `iceberg_scan`](#quickstart-installload--first-iceberg_scan)
3. [Two ways to query Iceberg in DuckDB](#two-ways-to-query-iceberg-in-duckdb)
4. [S3/MinIO access model: `httpfs` + Secrets Manager](#s3minio-access-model-httpfs--secrets-manager)
5. [Catalog options for this demo (REST catalog vs Lakekeeper)](#catalog-options-for-this-demo-rest-catalog-vs-lakekeeper)
6. [Hands-on: run the local lakehouse with Docker Compose](#hands-on-run-the-local-lakehouse-with-docker-compose)
7. [Ingestion option 1 (recommended): OLake CDC into Iceberg](#ingestion-option-1-recommended-olake-cdc-into-iceberg)
8. [Ingestion option 2 (alternative): DuckDB sync from MySQL/PostgreSQL to Iceberg](#ingestion-option-2-alternative-duckdb-sync-from-mysqlpostgresql-to-iceberg)
9. [Querying Iceberg from DuckDB (analytics + validation)](#querying-iceberg-from-duckdb-analytics--validation)
10. [Writes: CREATE/INSERT/UPDATE/DELETE + constraints](#writes-createinsertupdatedelete--constraints)
11. [Time travel & snapshot auditing](#time-travel--snapshot-auditing)
12. [Troubleshooting checklist](#troubleshooting-checklist)
13. [When is DuckDB + Iceberg enough? (decision framework)](#when-is-duckdb--iceberg-enough-decision-framework)
14. [Where to go next](#where-to-go-next)

## What DuckDB’s Iceberg integration is (and what it isn’t)

DuckDB can read Iceberg tables and (in modern versions) write Iceberg tables—making it a great fit for local analytics, validation, and curated-layer generation.

- **It is**: a fast local SQL engine that can query Iceberg tables directly, including via REST catalogs.
- **It isn’t**: a distributed compute engine (Spark/Flink) for large-scale ETL, compaction, or heavy concurrency.

References:

- DuckDB Iceberg extension overview: `https://duckdb.org/docs/stable/core_extensions/iceberg/overview.html`
- DuckDB-Iceberg GitHub repo: `https://github.com/duckdb/duckdb-iceberg`

## Quickstart: install/load + first `iceberg_scan`

DuckDB’s Iceberg support comes via the **Iceberg extension**.

In DuckDB:

```sql
INSTALL iceberg;
LOAD iceberg;
```

### First query with `iceberg_scan`

For a first success, you can scan an Iceberg table by path (local or object storage) using `iceberg_scan(...)`.

Reference: `https://duckdb.org/docs/stable/core_extensions/iceberg/overview.html`

## Two ways to query Iceberg in DuckDB

### 1) Filesystem / path-based (great for debugging)

- Point DuckDB at a table path or metadata file.
- Useful when catalogs aren’t set up yet.

### 2) Catalog-based (REST catalogs; best for “real lakehouse” experience)

- Attach a REST catalog and query tables by name: `catalog.namespace.table`.

Reference: `https://duckdb.org/docs/stable/core_extensions/iceberg/iceberg_rest_catalogs.html`

## S3/MinIO access model: `httpfs` + Secrets Manager

To read Iceberg tables in S3/MinIO, DuckDB typically needs:

- `httpfs` (S3 connectivity)
- `iceberg` (Iceberg table support)

```sql
INSTALL httpfs;
LOAD httpfs;
INSTALL iceberg;
LOAD iceberg;
```

DuckDB also supports storing credentials in its secrets manager.

References:

- S3 Iceberg import guide: `https://duckdb.org/docs/stable/guides/network_cloud_storage/s3_iceberg_import.html`
- Secrets manager: `https://duckdb.org/docs/stable/configuration/secrets_manager.html`

## Catalog options for this demo (REST catalog vs Lakekeeper)

This guide supports **two catalog implementations**.

### Option A: Iceberg REST Catalog (PostgreSQL-backed)

This is the “classic” setup:

- REST catalog service
- PostgreSQL backend for catalog metadata

**How you’ll run it in this repo**

```bash
docker compose -f docker-compose.yml -f docker-compose.catalog-rest.yml up -d
```

**DuckDB attach (inside the DuckDB container)**

```sql
INSTALL iceberg;
LOAD iceberg;

INSTALL httpfs;
LOAD httpfs;

-- MinIO S3 settings (inside Docker network)
SET s3_region='us-east-1';
SET s3_endpoint='minio:9000';
SET s3_access_key_id='admin';
SET s3_secret_access_key='password';
SET s3_url_style='path';
SET s3_use_ssl=false;

-- Attach REST catalog
ATTACH 'demo' AS iceberg_demo (
  TYPE ICEBERG,
  ENDPOINT 'http://rest-catalog:8181',
  AUTHORIZATION_TYPE 'none'
);
```

Reference: `https://duckdb.org/docs/stable/core_extensions/iceberg/iceberg_rest_catalogs.html`

### Option B: Lakekeeper (Iceberg REST Catalog implementation)

Lakekeeper is a REST catalog implementation you can run locally.

**How you’ll run it in this repo**

```bash
docker compose -f docker-compose.yml -f docker-compose.catalog-lakekeeper.yml up -d
```

**DuckDB attach (inside the DuckDB container)**

```sql
INSTALL iceberg;
LOAD iceberg;

INSTALL httpfs;
LOAD httpfs;

-- MinIO S3 settings (inside Docker network)
SET s3_region='us-east-1';
SET s3_endpoint='minio:9000';
SET s3_access_key_id='admin';
SET s3_secret_access_key='password';
SET s3_url_style='path';
SET s3_use_ssl=false;

-- Attach Lakekeeper (REST catalog)
ATTACH 'warehouse' AS iceberg_demo (
  TYPE ICEBERG,
  ENDPOINT 'http://lakekeeper:8181/catalog/',
  AUTHORIZATION_TYPE 'none'
);
```

Reference: `https://docs.lakekeeper.io/`

## Hands-on: run the local lakehouse with Docker Compose

This repo will include:

- Base `docker-compose.yml` (MySQL + MinIO + DuckDB)
- A compose override for **Iceberg REST Catalog + PostgreSQL**
- A compose override for **Lakekeeper**

You’ll pick one catalog option, then one ingestion option.

## Ingestion option 1 (recommended): OLake CDC into Iceberg

OLake is a CDC-first ingestion system that can stream changes from MySQL into Iceberg.

Reference UI repo: `https://github.com/datazip-inc/olake-ui`

**Why OLake (when you want CDC)**

- Reads MySQL binlog changes (true CDC)
- Handles retries and exactly-once semantics at the table layer
- Writes Iceberg-native commits

**High-level steps (in this repo)**

1. Start the stack (base + your chosen catalog)
2. Open OLake UI
3. Configure MySQL as source and your catalog + MinIO as destination
4. Start a job for `users`, `products`, `orders`, `user_sessions`

Note: the demo compose includes **MySQL seed data** with realistic volumes and timestamps (including `created_at` and `updated_at`).

## Ingestion option 2 (alternative): DuckDB sync from MySQL/PostgreSQL to Iceberg

This is an **incremental sync / polling** approach (not binlog CDC).

How it works:
- Initial load writes Iceberg from a `SELECT` against MySQL/PostgreSQL.
- Incremental runs select rows where `updated_at` (and/or `id`) is newer than the last recorded watermark.
- A small state file tracks the last watermark per table.

Important: for this to work, the source tables must include and maintain `created_at` and `updated_at` (or an equivalent watermark). This demo’s MySQL seed data will include these fields.

### What “incremental sync” means (and the trade-offs)

- **Pros**: simple, easy to reason about, great for periodic refreshes, CI validations, and small teams.
- **Cons**: not real CDC; if `updated_at` isn’t reliable you can miss changes; latency is tied to your schedule.

### Recommended watermark pattern

Use a composite watermark:

- Primary: `updated_at`
- Tie-breaker: `id`

This repo will include:

- `scripts/ingestion/duckdb-initial-load.sql`
- `scripts/ingestion/duckdb-incremental-sync.sql`
- `scripts/ingestion/duckdb-sync.sh` (runs on a schedule)
- `state/table_watermarks.json` (per-table last watermark)

## Querying Iceberg from DuckDB (analytics + validation)

Once tables exist in the catalog, you can:
- List tables
- Run aggregations and joins
- Build curated “silver” tables

## Writes: CREATE/INSERT/UPDATE/DELETE + constraints

DuckDB v1.4.2 supports **INSERT, UPDATE, and DELETE** on Iceberg tables via REST catalogs.

### Supported operations

- **CREATE TABLE**: Create new Iceberg tables
- **INSERT**: Insert rows (from VALUES or SELECT)
- **UPDATE**: Update rows (v1.4.2+)
- **DELETE**: Delete rows (v1.4.2+)

### Current limitations (as of v1.4.2)

1. **No writes on partitioned or sorted tables**
   - UPDATE/INSERT/DELETE will fail on partitioned or sorted tables
   - Only unpartitioned, unsorted tables support writes currently

2. **Deletes are positional only**
   - DuckDB-Iceberg writes **positional deletes** (not copy-on-write)
   - Table properties must allow `merge-on-read` mode

3. **Table properties**
   - DuckDB respects `write.update.mode` and `write.delete.mode`
   - These must be set to `merge-on-read` (or unset) for writes to succeed

### Example writes

```sql
-- Create and insert
CREATE TABLE iceberg_demo.demo_raw.simple_table (
    id INTEGER,
    name VARCHAR
);

INSERT INTO iceberg_demo.demo_raw.simple_table
VALUES (1, 'Alice'), (2, 'Bob');

-- Update
UPDATE iceberg_demo.demo_raw.simple_table
SET name = 'Charlie'
WHERE id = 1;

-- Delete
DELETE FROM iceberg_demo.demo_raw.simple_table
WHERE id = 2;
```

### Table property functions

```sql
-- Set properties
CALL set_iceberg_table_properties(
    iceberg_demo.demo_raw.simple_table,
    {
        'write.update.mode': 'merge-on-read',
        'write.file.size': '100000kb'
    }
);

-- View properties
SELECT * FROM iceberg_table_properties(iceberg_demo.demo_raw.simple_table);
```

Reference: [Writes in DuckDB-Iceberg](https://duckdb.org/2025/11/28/iceberg-writes-in-duckdb.html)

## Time travel & snapshot auditing

Iceberg snapshots allow you to query older versions.

Reference REST catalogs doc (includes time travel patterns): `https://duckdb.org/docs/stable/core_extensions/iceberg/iceberg_rest_catalogs.html`

## Troubleshooting checklist

Common issues:
- Extension versions out of date
- S3/MinIO credentials or endpoint mismatches
- REST catalog auth/token URL formatting

Reference: `https://duckdb.org/docs/stable/core_extensions/iceberg/troubleshooting.html`

## When is DuckDB + Iceberg enough? (decision framework)

DuckDB + Iceberg can be “enough” when:
- You’re doing local/CI analytics and validation
- You have low concurrency
- Your transformations fit on a single machine

You likely want Spark/Trino/Flink when:

- You need distributed compute
- You need many concurrent writers
- You need large-scale maintenance/compaction pipelines

Reference framing: `https://motherduck.com/blog/open-lakehouse-stack-duckdb-table-formats/`

## Where to go next

- Add a Postgres source
- Add validation queries in CI
- Query the same Iceberg tables with Spark or Trino
- Add compaction and snapshot retention policies

## Architecture at a Glance

### Core components

| Component | Purpose |
|-----------|---------|
| **MySQL** | Operational source emitting binlog changes |
| **OLake** | CDC-native ingestion engine writing directly to Iceberg |
| **Iceberg REST Catalog** | Stores metadata (schemas, snapshots, manifests) |
| **MinIO** | Object storage for Iceberg data + metadata files |
| **DuckDB** | SQL engine for querying and writing Iceberg tables |

### Why this works

- **OLake** guarantees exactly-once ingestion
- **Iceberg** guarantees transactional correctness
- **DuckDB** provides fast, local analytics and transformations

## Setting Up OLake UI

OLake UI is a no-code control plane for CDC pipelines. It handles:

- Source configuration
- Destination configuration
- Job orchestration
- Monitoring and retries

### Clone and Run OLake UI

```bash
mkdir olake-setup && cd olake-setup
mkdir olake-data
git clone https://github.com/datazip-inc/olake-ui.git
cd olake-ui
export PWD=$(pwd)
docker compose up -d
```

Access the UI:

- **URL**: http://localhost:8000
- **Username**: admin
- **Password**: password

Leave this running.

## Bring Up Core Services

In a new directory, clone the infrastructure repo:

```bash
git clone https://github.com/datazip-inc/iceberg-duckdb-olake-demo.git
cd iceberg-duckdb-olake-demo
docker compose up -d
```

This starts:

| Service | Purpose |
|---------|---------|
| MySQL | Source database |
| MinIO | S3-compatible storage |
| PostgreSQL | Iceberg catalog backend |
| Iceberg REST | Metadata API |

Verify REST catalog:

```bash
curl http://localhost:8181/v1/config
```

## Seed MySQL with Demo Data

The MySQL container auto-loads demo data with volumes optimized for performance testing:

- **users** (~10k) - for better join performance analysis
- **products** (~1k) - for more realistic product catalog
- **orders** (~100k+) - for meaningful aggregation and time-series queries
- **user_sessions** (~50k+) - for better analytics benchmarking

These larger datasets better demonstrate DuckDB's analytical performance and Iceberg's scalability. The increased volume allows us to:

- Test join performance with realistic data sizes
- Benchmark aggregation queries on meaningful datasets
- Analyze time-series patterns with sufficient historical data
- Validate query optimization and execution speed

This gives us realistic CDC volume and meaningful performance benchmarks.

## Configure OLake: MySQL → Iceberg

### 1. Create MySQL Source

- **Host**: `host.docker.internal`
- **Port**: `3307`
- **DB**: `demo_db`
- **User**: `olake`
- **Password**: `olake_pass`
- **Mode**: Full load + CDC
- **Ingestion**: Upsert

### 2. Create Iceberg Destination

- **Catalog**: REST
- **REST URI**: `http://host.docker.internal:8181`
- **S3 Endpoint**: `http://host.docker.internal:9090`
- **Warehouse**: `s3://warehouse/`
- **Access Key**: `admin`
- **Secret Key**: `password`

### 3. Create Job

- **Job name**: `iceberg_job`
- **Tables**: `users`, `products`, `orders`, `user_sessions`
- **Partition examples**:
  - `orders`: `/{order_date, month}/{status, identity}`

Start the job.

OLake now:

- Snapshots MySQL
- Writes Iceberg tables
- Continues streaming CDC

## Inspect Iceberg Tables in MinIO

Open:

- **URL**: http://localhost:9091
- **Username**: `admin`
- **Password**: `password`

Navigate:

```
warehouse/
└── iceberg_job_demo_db/
    ├── orders/
    ├── users/
    ├── products/
    └── user_sessions/
```

Each table contains:

- `metadata/` → snapshots, manifests
- `data/` → partitioned Parquet files

## Query Iceberg Tables from DuckDB

DuckDB (v1.4+) supports native Iceberg reads and writes.

### Start DuckDB

```bash
docker exec -it duckdb duckdb
```

### Install Extensions

```sql
INSTALL iceberg;
INSTALL httpfs;
INSTALL parquet;
LOAD iceberg;
LOAD httpfs;
```

### Attach the Iceberg Catalog

```sql
ATTACH 's3://warehouse' AS iceberg_lake (
  TYPE ICEBERG,
  ENDPOINT 'http://minio:9090',
  ACCESS_KEY_ID 'admin',
  SECRET_ACCESS_KEY 'password',
  REGION 'us-east-1'
);
```

### Query Raw Tables

```sql
SHOW TABLES FROM iceberg_lake.iceberg_job_demo_db;
```

```sql
SELECT COUNT(*) FROM iceberg_lake.iceberg_job_demo_db.orders;
```

```sql
SELECT status, COUNT(*) 
FROM iceberg_lake.iceberg_job_demo_db.orders 
GROUP BY status;
```

You are now querying transactional Iceberg tables directly.

## Create Silver Iceberg Tables with DuckDB

DuckDB can write Iceberg tables — perfect for curated layers.

```sql
CREATE TABLE iceberg_lake.demo_silver.orders_curated AS
SELECT
  id,
  user_id,
  status,
  total_amount,
  DATE_TRUNC('month', order_date) AS order_month
FROM iceberg_lake.iceberg_job_demo_db.orders;
```

This:

- Writes Parquet files
- Creates new Iceberg snapshots
- Stores everything in MinIO

## Performance Benchmarking with DuckDB

With our larger dataset (100k+ orders, 10k+ users), we can now demonstrate DuckDB's analytical performance. Here are some benchmark queries:

### Aggregation Performance

```sql
-- Complex aggregations with window functions
SELECT 
  user_id,
  COUNT(*) as order_count,
  SUM(total_amount) as total_spent,
  AVG(total_amount) as avg_order_value,
  RANK() OVER (ORDER BY SUM(total_amount) DESC) as customer_rank
FROM iceberg_lake.iceberg_job_demo_db.orders
GROUP BY user_id
ORDER BY total_spent DESC
LIMIT 10;
```

### Join Performance

```sql
-- Join users with orders for customer analytics
SELECT 
  u.id,
  u.name,
  u.email,
  COUNT(o.id) as total_orders,
  SUM(o.total_amount) as lifetime_value,
  AVG(o.total_amount) as avg_order_value
FROM iceberg_lake.iceberg_job_demo_db.users u
JOIN iceberg_lake.iceberg_job_demo_db.orders o ON u.id = o.user_id
GROUP BY u.id, u.name, u.email
HAVING COUNT(o.id) > 5
ORDER BY lifetime_value DESC
LIMIT 20;
```

### Time-Series Analysis

```sql
-- Monthly order trends with year-over-year comparison
SELECT 
  DATE_TRUNC('month', order_date) as month,
  COUNT(*) as order_count,
  SUM(total_amount) as monthly_revenue,
  AVG(total_amount) as avg_order_value,
  LAG(SUM(total_amount)) OVER (ORDER BY DATE_TRUNC('month', order_date)) as prev_month_revenue
FROM iceberg_lake.iceberg_job_demo_db.orders
WHERE order_date >= DATE_SUB(CURRENT_DATE, INTERVAL 12 MONTH)
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month DESC;
```

### Multi-Table Analytics

```sql
-- Customer behavior analysis across multiple tables
SELECT 
  u.id as user_id,
  u.name,
  COUNT(DISTINCT o.id) as order_count,
  COUNT(DISTINCT s.id) as session_count,
  SUM(o.total_amount) as total_spent,
  AVG(TIMESTAMPDIFF(HOUR, s.login_time, s.logout_time)) as avg_session_duration
FROM iceberg_lake.iceberg_job_demo_db.users u
LEFT JOIN iceberg_lake.iceberg_job_demo_db.orders o ON u.id = o.user_id
LEFT JOIN iceberg_lake.iceberg_job_demo_db.user_sessions s ON u.id = s.user_id
GROUP BY u.id, u.name
HAVING order_count > 0
ORDER BY total_spent DESC
LIMIT 50;
```

These queries demonstrate DuckDB's ability to:

- Process large aggregations efficiently
- Perform fast joins across Iceberg tables
- Execute complex window functions
- Analyze time-series data with temporal functions

The larger dataset ensures these queries have meaningful execution times and showcase DuckDB's performance characteristics.

## Time Travel & Snapshots

List snapshots:

```sql
SELECT * FROM iceberg_snapshots('iceberg_lake.demo_silver.orders_curated');
```

Query older version:

```sql
SELECT COUNT(*) 
FROM iceberg_lake.demo_silver.orders_curated
AT VERSION 1;
```

You now have warehouse-grade time travel without Spark.

## Why DuckDB + OLake Works So Well

### OLake handles ingestion complexity

- CDC
- Schema evolution
- Exactly-once commits
- Iceberg-native writes

### DuckDB excels at:

- Fast local analytics
- Bootstrap migrations
- Writing curated Iceberg tables
- Developer-friendly SQL workflows

Together they form a lean lakehouse stack:

- **OLake** = ingestion control plane
- **Iceberg** = open storage layer
- **DuckDB** = execution engine

No heavyweight clusters required.

## Cleaning Up

```bash
docker compose down -v
```

(Optional) Remove OLake UI containers as well.

## Where to Go Next

- Add Postgres or MongoDB CDC sources
- Run DuckDB in CI for Iceberg validation
- Query the same tables with Spark or Trino
- Move MinIO → real S3 for production
- Add compaction & snapshot retention policies

