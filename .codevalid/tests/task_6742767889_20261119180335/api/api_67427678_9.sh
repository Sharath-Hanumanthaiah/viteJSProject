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
cv_step Given "An anonymous visitor (no token) prepares an event payload" $LINENO
TITLE="CV Anon $SUFFIX"
BODY=$(jq -nc --arg t "$TITLE" --arg s "$(day '-1 day')" --arg e "$(day '+2 day')" '{title:$t,description:"anon",location:"Anywhere",startDate:$s,endDate:$e}')
cv_http GET /api/events "" 200
BEFORE=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')

# When
cv_step When "Send an event creation request without signing in" $LINENO
cv_http POST /api/events "$BODY"
echo "anonymous create returned $CV_HTTP_STATUS"

# Then
cv_step Then "No event is saved or shown on the dashboard list" $LINENO
cv_http GET /api/events "" 200
N=$(printf '%s' "$CV_HTTP_BODY" | jq --arg t "$TITLE" '[.[] | select(.title==$t)] | length')
[ "$N" = "0" ] || cv_fail "expected anonymous event not saved, but '$TITLE' appears in events list ($N) - unauthenticated creation allowed" $LINENO

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_9"
