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
TITLE="CV Dash $SUFFIX"
BODY=$(jq -nc --arg t "$TITLE" --arg s "$(day '-1 day')" --arg e "$(day '+3 day')" '{title:$t,description:"dashboard",location:"Hall A",startDate:$s,endDate:$e}')
cv_http POST /api/events "$BODY" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 creating event got $CV_HTTP_STATUS" $LINENO
ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
[ -n "$ID" ] || cv_fail "expected created event id got none" $LINENO

# When
cv_step When "Fetch the events the dashboard offers for registration" $LINENO
cv_http GET /api/events "" -H "Authorization: Bearer $TOKEN"

# Then
cv_step Then "Dashboard event list includes the new event" $LINENO
[ "$CV_HTTP_STATUS" = "200" ] || cv_fail "expected 200 got $CV_HTTP_STATUS" $LINENO
GOT=$(printf '%s' "$CV_HTTP_BODY" | jq -r --arg id "$ID" '.[] | select(.id==$id) | .title')
[ "$GOT" = "$TITLE" ] || cv_fail "expected event $ID titled $TITLE in dashboard list got '$GOT'" $LINENO

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_6"
