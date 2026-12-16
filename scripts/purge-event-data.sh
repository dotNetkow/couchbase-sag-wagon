#!/usr/bin/env bash
# After the event: delete every request and dispatch (section 8, privacy).
# Uses sag1, which can see the "sag" channel and is allowed to delete.
# Deletions sync to phones as tombstones, so riders' copies go too.
# For a full purge of tombstones as well, also run in Capella > Data Tools > Query:
#   DELETE FROM `sag-wagon`.sag.requests; DELETE FROM `sag-wagon`.sag.dispatches;
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source appservices/.env; set +a
BASE="${APP_ENDPOINT_URL%/}"
for coll in dispatches requests; do
  URL="$BASE.sag.$coll"
  curl -fsS -u "sag1:$SAG1_PASSWORD" "$URL/_all_docs" > /tmp/sag-all.json
  python3 - "$URL" <<'PY' > /tmp/sag-bulk.json
import json, sys
rows = json.load(open('/tmp/sag-all.json')).get('rows', [])
print(json.dumps({"docs": [{"_id": r["id"], "_rev": r["value"]["rev"], "_deleted": True} for r in rows]}))
PY
  N=$(python3 -c "import json;print(len(json.load(open('/tmp/sag-bulk.json'))['docs']))")
  if [ "$N" -gt 0 ]; then
    curl -fsS -u "sag1:$SAG1_PASSWORD" -H 'Content-Type: application/json' -X POST --data @/tmp/sag-bulk.json "$URL/_bulk_docs" >/dev/null
  fi
  echo "Deleted $N $coll"
done
