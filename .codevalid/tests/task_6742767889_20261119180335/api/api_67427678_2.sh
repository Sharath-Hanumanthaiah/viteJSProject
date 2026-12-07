#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"

BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"
EMAIL="john@example.com"
PASSWORD="password123"
day() { date -u -d "$1" +%Y-%m-%d; }
signin() {
  cv_http POST /api/auth/signin "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" 200
  TOKEN=$(printf "%s" "$CV_HTTP_BODY" | jq -r ".token // empty")
  [ -n "$TOKEN" ] || cv_fail "expected token from signin got none" $LINENO
}

# Given
cv_step Given "Sign in and create an event" $LINENO
signin
TITLE="CV Persist $SUFFIX"; DESC="Persist desc $SUFFIX"; LOC="Persist loc $SUFFIX"
START=$(day "+2 day"); END=$(day "+4 day")
BODY=$(jq -nc --arg t "$TITLE" --arg d "$DESC" --arg l "$LOC" --arg s "$START" --arg e "$END" '{title:$t,description:$d,location:$l,startDate:$s,endDate:$e}')
cv_http POST /api/events "$BODY" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 creating event got $CV_HTTP_STATUS" $LINENO
ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
[ -n "$ID" ] || cv_fail "expected created event id got none" $LINENO

# When
cv_step When "Request the list of events later" $LINENO
sleep 1
cv_http GET /api/events "" -H "Authorization: Bearer $TOKEN"

# Then
cv_step Then "List includes the event with the same field values" $LINENO
[ "$CV_HTTP_STATUS" = "200" ] || cv_fail "expected 200 got $CV_HTTP_STATUS" $LINENO
EV=$(printf '%s' "$CV_HTTP_BODY" | jq -c --arg id "$ID" '.[] | select(.id==$id)')
[ -n "$EV" ] || cv_fail "expected event $ID in list got none" $LINENO
for pair in "title:$TITLE" "description:$DESC" "location:$LOC" "startDate:$START" "endDate:$END"; do
  k="${pair%%:*}"; v="${pair#*:}"
  got=$(printf '%s' "$EV" | jq -r --arg k "$k" '.[$k]')
  [ "$got" = "$v" ] || cv_fail "expected $k=$v got $got" $LINENO
done

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_2"
