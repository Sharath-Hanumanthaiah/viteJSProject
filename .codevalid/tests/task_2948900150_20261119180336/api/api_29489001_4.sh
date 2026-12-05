#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"

BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"
TODAY="$(date -u +%F)"
day_offset() { date -u -d "$1 days" +%F; }

# Sign up a fresh dashboard user; sets TOKEN
signup_user() {
  local body
  body=$(jq -n --arg u "cvuser_${SUFFIX}" --arg e "cvuser_${SUFFIX}@example.com" \
    '{username:$u, email:$e, password:"password123", fullName:"CV Test User"}')
  cv_http POST /api/auth/signup "$body" 201
  TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
  [ -n "$TOKEN" ] || cv_fail "expected token from signup got none" $LINENO
}

# Create an event; sets EVENT_ID
create_event() {
  local title="$1" start="$2" end="$3" body
  body=$(jq -n --arg t "$title" --arg s "$start" --arg e "$end" \
    '{title:$t, description:"CodeValid test event", location:"Test Hall", startDate:$s, endDate:$e}')
  cv_http POST /api/events "$body" 201 -H "Authorization: Bearer $TOKEN"
  EVENT_ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
  [ -n "$EVENT_ID" ] || cv_fail "expected event id from POST /api/events got none" $LINENO
}

# Given
cv_step Given "a signed-up user with one active, one upcoming and one ended event" $LINENO
signup_user
create_event "CV Active ${SUFFIX}" "$(day_offset -1)" "$(day_offset 3)"; ACTIVE_ID="$EVENT_ID"
create_event "CV Upcoming ${SUFFIX}" "$(day_offset 5)" "$(day_offset 8)"; FUTURE_ID="$EVENT_ID"
create_event "CV Ended ${SUFFIX}" "$(day_offset -8)" "$(day_offset -5)"; PAST_ID="$EVENT_ID"

# When
cv_step When "the signed-in user loads the events that feed the registration dropdown" $LINENO
cv_http GET /api/events 200 -H "Authorization: Bearer $TOKEN"
EV_BODY="$CV_HTTP_BODY"

# Then
cv_step Then "only currently active events are offered" $LINENO
has() { printf '%s' "$EV_BODY" | jq --arg id "$1" '[.[] | select(.id==$id)] | length'; }
[ "$(has "$ACTIVE_ID")" = "1" ] || cv_fail "expected active event $ACTIVE_ID in dropdown events got it missing" $LINENO
[ "$(has "$FUTURE_ID")" = "0" ] || cv_fail "expected upcoming event $FUTURE_ID excluded from dropdown events got it listed" $LINENO
[ "$(has "$PAST_ID")" = "0" ] || cv_fail "expected ended event $PAST_ID excluded from dropdown events got it listed" $LINENO
inactive=$(printf '%s' "$EV_BODY" | jq --arg t "$TODAY" '[.[] | select(.startDate > $t or .endDate < $t)] | length')
[ "$inactive" = "0" ] || cv_fail "expected only active events got $inactive inactive events" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_4"
