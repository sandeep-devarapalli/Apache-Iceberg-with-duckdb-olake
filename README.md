# DuckDB + Iceberg Lakehouse Demo (MinIO + Catalog + Ingestion)

This repo accompanies the blog post:
`Building-a-Data-Lakehouse-with-Apache-Iceberg-DuckDB-and-OLake.md`

It gives you a **local-first** lakehouse playground with:
- **MySQL** seeded with realistic data + watermarks (`created_at`, `updated_at`)
- **MinIO** (S3-compatible) with a `warehouse` bucket
- **Catalog (choose one)**:
  - Iceberg REST Catalog (PostgreSQL-backed)
  - Lakekeeper
- **DuckDB** container for querying/writing
- **Ingestion (choose one)**:
  - OLake (CDC) (run OLake UI separately)
  - DuckDB polling/incremental sync (scripts included)

## Prerequisites
- Docker + Docker Compose

## Start the base stack

```bash
docker compose up -d
```

Services:
- MySQL: `localhost:3307` (db `demo_db`, user `olake`, pass `olake_pass`)
- MinIO API: `http://localhost:9090` (admin/password)
- MinIO Console: `http://localhost:9091` (admin/password)
- DuckDB container: `docker exec -it duckdb duckdb`

## Choose a catalog

### Option A: Iceberg REST Catalog (PostgreSQL-backed)

```bash
docker compose -f docker-compose.yml -f docker-compose.catalog-rest.yml up -d
```

### Option B: Lakekeeper

```bash
docker compose -f docker-compose.yml -f docker-compose.catalog-lakekeeper.yml up -d
```

## Ingestion option 1: OLake (CDC)

OLake UI is run from its repo:
`https://github.com/datazip-inc/olake-ui`

Configure:
- **Source (MySQL)**: host `host.docker.internal`, port `3307`, db `demo_db`, user `olake`, pass `olake_pass`
- **Destination (MinIO + catalog)**:
  - S3 endpoint: `http://host.docker.internal:9090`
  - Warehouse: `s3://warehouse/`
  - Access key: `admin`, Secret: `password`
  - Catalog endpoint:
    - REST catalog: `http://host.docker.internal:8181`
    - Lakekeeper: `http://host.docker.internal:8181/catalog/`

## Ingestion option 2: DuckDB polling / incremental sync (not CDC)

### Initial load

1) Start one catalog option (above)\n
2) Run inside DuckDB container:

```bash
docker exec -it duckdb duckdb
```

Then:

```sql
.read /workspace/scripts/duckdb/00_extensions.sql
.read /workspace/scripts/duckdb/01_minio_settings.sql
-- Pick ONE:
.read /workspace/scripts/duckdb/10_attach_rest_catalog.sql
-- or:
-- .read /workspace/scripts/duckdb/11_attach_lakekeeper.sql

.read /workspace/scripts/ingestion/duckdb-initial-load.sql
```

### Create “new data” for incremental sync demo

```bash
docker exec -it mysql sh -lc "mysql -uroot -proot demo_db < /workspace/scripts/mysql/sync-test-updates.sql"
```

### Run incremental sync

First, initialize the watermark so the first sync doesn’t re-copy the entire table:

```bash
docker exec -it duckdb sh -lc "sh /workspace/scripts/ingestion/init-watermarks.sh"
```

```bash
docker exec -it duckdb sh -lc "sh /workspace/scripts/ingestion/duckdb-sync.sh rest"
# or:
# docker exec -it duckdb sh -lc "sh /workspace/scripts/ingestion/duckdb-sync.sh lakekeeper"
```

## Run DuckDB queries

```sql
.read /workspace/scripts/duckdb/20_smoke_queries.sql
```

## Cleanup

```bash
docker compose down -v
```


