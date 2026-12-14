#!/usr/bin/env bash
# Proof that the call bridge's two requests land on the live server.
#
# Sends one call as the app does: a create at the ring, then an update with the
# same call_id when it ends, and prints both server replies. The second reply
# must carry the same id as the first with created:false.
#
# Usage (the token never leaves the machine that runs this):
#   ICODET_TOKEN='...' ./tool/calls_bridge_smoke.sh
# Optional:
#   ICODET_BASE=https://pos.icodet.net/api/application-integration
#   ICODET_NUMBER=01000000001     (a clearly fake number by default)
#
# This writes one test row to the account's own server. Nothing else is touched.

set -u

BASE="${ICODET_BASE:-https://pos.icodet.net/api/application-integration}"
TOKEN="${ICODET_TOKEN:-}"
NUMBER="${ICODET_NUMBER:-01000000001}"

[ -n "$TOKEN" ] || { echo "محتاج ICODET_TOKEN"; exit 2; }
command -v curl >/dev/null || { echo "curl مطلوب"; exit 2; }
command -v jq >/dev/null || { echo "jq مطلوب"; exit 2; }

STAMP="$(date +%s)"
CALL_ID="smoke-$STAMP-$(printf '%04d' $((RANDOM % 10000)))"
STARTED="$(date -u +%Y-%m-%dT%H:%M:%S+00:00)"
ENDED="$(date -u -d '+73 seconds' +%Y-%m-%dT%H:%M:%S+00:00 2>/dev/null || date -u -v+73S +%Y-%m-%dT%H:%M:%S+00:00)"

post() {
  curl -sS -w '\nHTTP %{http_code}\n' \
    -X POST "$BASE/pos/calls" \
    -H 'Accept: application/json' \
    -H 'Content-Type: application/json' \
    -H "Authorization: Bearer $TOKEN" \
    --data "$1"
}

echo "== call_id: $CALL_ID"
echo
echo "== 1) create (the ring)"
CREATE_BODY="$(jq -nc --arg id "$CALL_ID" --arg n "$NUMBER" --arg at "$STARTED" \
  '{call_id:$id, number:$n, direction:"in", started_at:$at}')"
CREATE_REPLY="$(post "$CREATE_BODY")"
echo "$CREATE_REPLY"
echo

echo "== 2) update (the hang-up, same call_id)"
UPDATE_BODY="$(jq -nc --arg id "$CALL_ID" --arg at "$ENDED" \
  '{call_id:$id, answered:true, duration:73, ended_at:$at}')"
UPDATE_REPLY="$(post "$UPDATE_BODY")"
echo "$UPDATE_REPLY"
echo

first_id="$(printf '%s' "$CREATE_REPLY" | head -1 | jq -r '.data.id // empty' 2>/dev/null)"
second_id="$(printf '%s' "$UPDATE_REPLY" | head -1 | jq -r '.data.id // empty' 2>/dev/null)"
# jq's `//` treats false as empty, so read the field plainly.
second_new="$(printf '%s' "$UPDATE_REPLY" | head -1 | jq -r '.data.created' 2>/dev/null)"

if [ -n "$first_id" ] && [ "$first_id" = "$second_id" ] && [ "$second_new" = "false" ]; then
  echo "PASS: صف واحد — id=$first_id، والتحديث created=false"
  exit 0
fi
echo "FAIL: الردين مش على نفس الصف (create id=${first_id:-?} / update id=${second_id:-?} created=${second_new:-?})"
exit 1
