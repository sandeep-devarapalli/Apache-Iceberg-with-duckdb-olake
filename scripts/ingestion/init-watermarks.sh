#!/usr/bin/env sh
set -eu

# Initialize watermark state from the CURRENT MySQL source.
# This prevents the first incremental sync from re-copying the entire table.
#
# Usage (inside container):
#   sh /workspace/scripts/ingestion/init-watermarks.sh

STATE_FILE="/workspace/state/table_watermarks.json"

NEW_WATERMARK="$(duckdb -csv -noheader <<'SQL'
INSTALL mysql; LOAD mysql;
ATTACH 'host=mysql port=3306 user=olake password=olake_pass database=demo_db' AS mysql_src (TYPE MYSQL);
WITH mx AS (
  SELECT MAX(updated_at) AS max_updated_at
  FROM mysql_src.orders
)
SELECT
  COALESCE(CAST(mx.max_updated_at AS VARCHAR), '1970-01-01 00:00:00') AS max_updated_at,
  COALESCE(CAST(MAX(o.id) AS BIGINT), 0) AS max_id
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
print("Initialized watermark demo_db.orders ->", state["demo_db.orders"])
PY


