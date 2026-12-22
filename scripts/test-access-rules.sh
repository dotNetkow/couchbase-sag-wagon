#!/usr/bin/env bash
# M3: proves the section 8 rules against the live App Endpoint over its public
# REST API. Exits non-zero on the first rule that does not hold.
# Needs appservices/.env (see appservices/.env.example).
set -uo pipefail
cd "$(dirname "$0")/.."
set -a; source appservices/.env; set +a
BASE="${APP_ENDPOINT_URL%/}"
REQ="$BASE.sag.requests"
DIS="$BASE.sag.dispatches"
GUI="$BASE.sag.guides"
ID="test-$(date +%s)"
FAILS=0

call() { # user pass method url [body] -> prints HTTP status
  local user=$1 pass=$2 method=$3 url=$4 body=${5:-}
  if [ -n "$body" ]; then
    curl -s -o /tmp/sag-body -w "%{http_code}" -u "$user:$pass" -X "$method" -H 'Content-Type: application/json' --data "$body" "$url"
  else
    curl -s -o /tmp/sag-body -w "%{http_code}" -u "$user:$pass" -X "$method" "$url"
  fi
}
expect() { # description expected-regex actual
  if [[ "$3" =~ ^($2)$ ]]; then echo "PASS  $1 ($3)"; else echo "FAIL  $1 (got $3, wanted $2)"; FAILS=$((FAILS+1)); fi
}
# Reads return the revision as "_rev"; writes return it as "rev".
rev() { python3 -c "import json;b=json.load(open('/tmp/sag-body'));print(b.get('_rev') or b.get('rev',''))" 2>/dev/null; }

NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
R1="{\"riderId\":\"rider1\",\"riderName\":\"Test\",\"bib\":\"1\",\"intent\":\"needs_help\",\"note\":\"access test\",\"createdAt\":\"$NOW\",\"updatedAt\":\"$NOW\"}"

expect "rider1 creates own request"            "201"     "$(call rider1 "$RIDER1_PASSWORD" PUT "$REQ/request::$ID" "$R1")"
REV1=$(rev)
expect "rider2 cannot read rider1's request"   "403|404" "$(call rider2 "$RIDER2_PASSWORD" GET "$REQ/request::$ID")"
expect "rider2 cannot update rider1's request" "403|404" "$(call rider2 "$RIDER2_PASSWORD" PUT "$REQ/request::$ID?rev=$REV1" "${R1/access test/hijack}")"
expect "rider2 cannot create a request as rider1" "403"  "$(call rider2 "$RIDER2_PASSWORD" PUT "$REQ/request::$ID-x" "$R1")"
R1MOVED="${R1/\"riderId\":\"rider1\"/\"riderId\":\"rider2\"}"
expect "rider1 cannot change riderId"          "403"     "$(call rider1 "$RIDER1_PASSWORD" PUT "$REQ/request::$ID?rev=$REV1" "$R1MOVED")"
expect "rider1 cannot delete own request"      "403"     "$(call rider1 "$RIDER1_PASSWORD" DELETE "$REQ/request::$ID?rev=$REV1")"
expect "sag1 can read rider1's request"        "200"     "$(call sag1 "$SAG1_PASSWORD" GET "$REQ/request::$ID")"
call rider2 "$RIDER2_PASSWORD" GET "$REQ/_changes?since=0" >/dev/null
if grep -q "request::$ID" /tmp/sag-body; then expect "rider2 changes feed hides rider1" "hidden" "visible"; else expect "rider2 changes feed hides rider1" "hidden" "hidden"; fi

D1="{\"requestId\":\"request::$ID\",\"riderId\":\"rider1\",\"state\":\"received\",\"updatedAt\":\"$NOW\"}"
expect "rider1 cannot write a dispatch"        "403"     "$(call rider1 "$RIDER1_PASSWORD" PUT "$DIS/dispatch::$ID" "$D1")"
expect "sag1 writes a dispatch"                "201"     "$(call sag1 "$SAG1_PASSWORD" PUT "$DIS/dispatch::$ID" "$D1")"
DREV=$(rev)
expect "rider1 reads own dispatch"             "200"     "$(call rider1 "$RIDER1_PASSWORD" GET "$DIS/dispatch::$ID")"
expect "rider2 cannot read rider1's dispatch"  "403|404" "$(call rider2 "$RIDER2_PASSWORD" GET "$DIS/dispatch::$ID")"
expect "rider1 cannot write a guide"           "403"     "$(call rider1 "$RIDER1_PASSWORD" PUT "$GUI/guide::test-$ID" '{"title":"x","steps":[]}')"
expect "rider1 can read guides"                "200"     "$(call rider1 "$RIDER1_PASSWORD" GET "$GUI/guide::chain-drop-inner")"

# Clean up: sag role may delete both.
expect "sag1 deletes the dispatch"             "200"     "$(call sag1 "$SAG1_PASSWORD" DELETE "$DIS/dispatch::$ID?rev=$DREV")"
call sag1 "$SAG1_PASSWORD" GET "$REQ/request::$ID" >/dev/null; RREV=$(rev)
expect "sag1 deletes the request"              "200"     "$(call sag1 "$SAG1_PASSWORD" DELETE "$REQ/request::$ID?rev=$RREV")"

echo; if [ $FAILS -eq 0 ]; then echo "All access rules hold."; else echo "$FAILS rule(s) failed."; exit 1; fi
