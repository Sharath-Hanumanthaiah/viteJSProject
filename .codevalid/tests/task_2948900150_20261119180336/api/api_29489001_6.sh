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
cv_step Given "a signed-up user, an event starting today and an event ending today" $LINENO
signup_user
create_event "CV Starts Today ${SUFFIX}" "$TODAY" "$(day_offset 3)"; START_ID="$EVENT_ID"
create_event "CV Ends Today ${SUFFIX}" "$(day_offset -3)" "$TODAY"; END_ID="$EVENT_ID"

# When
cv_step When "the user registers an attendee for each boundary event" $LINENO
R1=$(jq -n --arg id "$START_ID" --arg e "start_${SUFFIX}@example.com" '{eventId:$id, name:"Start Attendee", email:$e, phone:"+1 555 0104"}')
cv_http POST /api/registrations "$R1" -H "Authorization: Bearer $TOKEN"
S1="$CV_HTTP_STATUS"; ID1=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty' 2>/dev/null || true)
R2=$(jq -n --arg id "$END_ID" --arg e "end_${SUFFIX}@example.com" '{eventId:$id, name:"End Attendee", email:$e, phone:"+1 555 0105"}')
cv_http POST /api/registrations "$R2" -H "Authorization: Bearer $TOKEN"
S2="$CV_HTTP_STATUS"; ID2=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty' 2>/dev/null || true)

# Then
cv_step Then "both registrations are accepted and listed" $LINENO
[ "$S1" = "201" ] || cv_fail "expected HTTP 201 registering on the start date got $S1" $LINENO
[ "$S2" = "201" ] || cv_fail "expected HTTP 201 registering on the end date got $S2" $LINENO
cv_http GET "/api/registrations/${START_ID}" 200 -H "Authorization: Bearer $TOKEN"
m1=$(printf '%s' "$CV_HTTP_BODY" | jq --arg id "$ID1" '[.[] | select(.id==$id)] | length')
[ "$m1" = "1" ] || cv_fail "expected start-date registration $ID1 in list got $m1" $LINENO
cv_http GET "/api/registrations/${END_ID}" 200 -H "Authorization: Bearer $TOKEN"
m2=$(printf '%s' "$CV_HTTP_BODY" | jq --arg id "$ID2" '[.[] | select(.id==$id)] | length')
[ "$m2" = "1" ] || cv_fail "expected end-date registration $ID2 in list got $m2" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_6"
