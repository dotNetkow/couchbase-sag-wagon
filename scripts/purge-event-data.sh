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
  # _all_docs is closed to app users on Capella App Endpoints; the changes feed
  # lists the same documents with their current revision.
  curl -fsS -u "sag1:$SAG1_PASSWORD" "$URL/_changes?since=0" > /tmp/sag-all.json
  python3 - <<'PY' > /tmp/sag-bulk.json
import json
rows = json.load(open('/tmp/sag-all.json')).get('results', [])
docs = [{"_id": r["id"], "_rev": r["changes"][0]["rev"], "_deleted": True}
        for r in rows
        if not r.get("deleted") and not r["id"].startswith("_user/") and r.get("changes")]
print(json.dumps({"docs": docs}))
PY
  N=$(python3 -c "import json;print(len(json.load(open('/tmp/sag-bulk.json'))['docs']))")
  if [ "$N" -gt 0 ]; then
    curl -fsS -u "sag1:$SAG1_PASSWORD" -H 'Content-Type: application/json' -X POST --data @/tmp/sag-bulk.json "$URL/_bulk_docs" > /tmp/sag-result.json
    # _bulk_docs answers 201 even when single documents fail, so check each one.
    python3 -c "import json,sys;bad=[r for r in json.load(open('/tmp/sag-result.json')) if 'error' in r];[print('FAILED',r.get('id'),r.get('error'),r.get('reason'),file=sys.stderr) for r in bad];sys.exit(1 if bad else 0)"
  fi
  echo "Deleted $N $coll"
done
