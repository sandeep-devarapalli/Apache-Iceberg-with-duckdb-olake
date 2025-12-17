#!/usr/bin/env sh
set -eu

# DuckDB polling/incremental sync wrapper.
# - Reads watermark state from /workspace/state/table_watermarks.json
# - Runs incremental SQL with placeholders replaced
# - Updates watermark state (best-effort) after success
#
# Usage (inside container):
#   /workspace/scripts/ingestion/duckdb-sync.sh lakekeeper
#   /workspace/scripts/ingestion/duckdb-sync.sh rest
#
# Note: This script keeps things simple and demonstrates the idea.

CATALOG_MODE="${1:-lakekeeper}" # lakekeeper|rest
STATE_FILE="/workspace/state/table_watermarks.json"
TMP_SQL="/tmp/duckdb_incremental.sql"

if [ ! -f "$STATE_FILE" ]; then
  echo "Missing state file: $STATE_FILE"
  exit 1
fi

# Extract last watermark for orders (updated_at + id) using python (available in base images sometimes).
# If python isn't available in your duckdb image, replace this with jq or keep static.
LAST_UPDATED_AT="$(python3 -c "import json;print(json.load(open('$STATE_FILE'))['demo_db.orders']['updated_at'])")"
LAST_ID="$(python3 -c "import json;print(json.load(open('$STATE_FILE'))['demo_db.orders']['id'])")"

cp /workspace/scripts/ingestion/duckdb-incremental-sync.sql "$TMP_SQL"
sed -i.bak "s/{{LAST_UPDATED_AT}}/${LAST_UPDATED_AT}/g" "$TMP_SQL"
sed -i.bak "s/{{LAST_ID}}/${LAST_ID}/g" "$TMP_SQL"

if [ "$CATALOG_MODE" = "rest" ]; then
  ATTACH_SQL="/workspace/scripts/duckdb/10_attach_rest_catalog.sql"
else
  ATTACH_SQL="/workspace/scripts/duckdb/11_attach_lakekeeper.sql"
fi

duckdb <<SQL
.read /workspace/scripts/duckdb/00_extensions.sql
.read /workspace/scripts/duckdb/01_minio_settings.sql
.read ${ATTACH_SQL}
.read ${TMP_SQL}
SQL

# Update watermark from MySQL source after successful sync.
# This ensures next run only pulls newer rows.
NEW_WATERMARK="$(duckdb -csv -noheader <<SQL
INSTALL mysql; LOAD mysql;
ATTACH 'host=mysql port=3306 user=olake password=olake_pass database=demo_db' AS mysql_src (TYPE MYSQL);
WITH mx AS (
  SELECT MAX(updated_at) AS max_updated_at
  FROM mysql_src.orders
)
SELECT
  COALESCE(CAST(mx.max_updated_at AS VARCHAR), '${LAST_UPDATED_AT}') AS max_updated_at,
  COALESCE(CAST(MAX(o.id) AS BIGINT), ${LAST_ID}) AS max_id
FROM mysql_src.orders o
CROSS JOIN mx
WHERE o.updated_at = mx.max_updated_at;
SQL
)"

NEW_UPDATED_AT="$(echo "$NEW_WATERMARK" | cut -d',' -f1)"
NEW_ID="$(echo "$NEW_WATERMARK" | cut -d',' -f2)"

python3 - <<PY
import json
path="${STATE_FILE}"
state=json.load(open(path))
state["demo_db.orders"]["updated_at"]=str("${NEW_UPDATED_AT}")
state["demo_db.orders"]["id"]=int("${NEW_ID}")
json.dump(state, open(path,"w"), indent=2, sort_keys=True)
print("Updated watermark demo_db.orders ->", state["demo_db.orders"])
PY


