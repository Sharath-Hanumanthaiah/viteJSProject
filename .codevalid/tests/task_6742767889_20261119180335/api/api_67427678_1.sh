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
cv_step Given "Sign in as the mock user and prepare event values" $LINENO
signin
TITLE="CV Event $SUFFIX"; DESC="Desc $SUFFIX"; LOC="Loc $SUFFIX"
START=$(day "+1 day"); END=$(day "+3 day")
BODY=$(jq -nc --arg t "$TITLE" --arg d "$DESC" --arg l "$LOC" --arg s "$START" --arg e "$END" '{title:$t,description:$d,location:$l,startDate:$s,endDate:$e}')

# When
cv_step When "Create the event with all five fields" $LINENO
cv_http POST /api/events "$BODY" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 got $CV_HTTP_STATUS" $LINENO
ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
[ -n "$ID" ] || cv_fail "expected created event id got none" $LINENO

# Then
cv_step Then "Stored event holds exactly the entered values" $LINENO
cv_http GET /api/events "" 200 -H "Authorization: Bearer $TOKEN"
EV=$(printf '%s' "$CV_HTTP_BODY" | jq -c --arg id "$ID" '.[] | select(.id==$id)')
[ -n "$EV" ] || cv_fail "expected event $ID in saved events got none" $LINENO
for pair in "title:$TITLE" "description:$DESC" "location:$LOC" "startDate:$START" "endDate:$END"; do
  k="${pair%%:*}"; v="${pair#*:}"
  got=$(printf '%s' "$EV" | jq -r --arg k "$k" '.[$k]')
  [ "$got" = "$v" ] || cv_fail "expected $k=$v got $got" $LINENO
done

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_1"
