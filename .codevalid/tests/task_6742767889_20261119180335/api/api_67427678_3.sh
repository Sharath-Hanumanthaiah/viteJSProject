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
cv_step Given "Sign in and prepare an event payload without location" $LINENO
signin
TITLE="CV NoLoc $SUFFIX"
BODY=$(jq -nc --arg t "$TITLE" --arg s "$(day '+1 day')" --arg e "$(day '+2 day')" '{title:$t,description:"no location",startDate:$s,endDate:$e}')

# When
cv_step When "Submit the event without a location" $LINENO
cv_http POST /api/events "$BODY" -H "Authorization: Bearer $TOKEN"

# Then
cv_step Then "Event is refused and not among saved events" $LINENO
[ "$CV_HTTP_STATUS" -ge 400 ] && [ "$CV_HTTP_STATUS" -lt 500 ] || cv_fail "expected 4xx refusal got $CV_HTTP_STATUS" $LINENO
cv_http GET /api/events "" 200
N=$(printf '%s' "$CV_HTTP_BODY" | jq --arg t "$TITLE" '[.[] | select(.title==$t)] | length')
[ "$N" = "0" ] || cv_fail "expected no saved event titled $TITLE got $N" $LINENO

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_3"
