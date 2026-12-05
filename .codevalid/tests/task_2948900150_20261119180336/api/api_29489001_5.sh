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
cv_step Given "a signed-up user and an event that started yesterday and ends tomorrow" $LINENO
signup_user
create_event "CV Window ${SUFFIX}" "$(day_offset -1)" "$(day_offset 1)"
REG_EMAIL="window_${SUFFIX}@example.com"

# When
cv_step When "the user registers an attendee for the selected active event" $LINENO
REG=$(jq -n --arg id "$EVENT_ID" --arg e "$REG_EMAIL" '{eventId:$id, name:"Window Attendee", email:$e, phone:"+1 555 0103"}')
cv_http POST /api/registrations "$REG" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected HTTP 201 for in-window registration got $CV_HTTP_STATUS" $LINENO
REG_ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')

# Then
cv_step Then "the registration is saved and listed for the event" $LINENO
[ -n "$REG_ID" ] || cv_fail "expected registration id in response got none" $LINENO
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
match=$(printf '%s' "$CV_HTTP_BODY" | jq --arg id "$REG_ID" --arg e "$REG_EMAIL" --arg ev "$EVENT_ID" '[.[] | select(.id==$id and .email==$e and .eventId==$ev)] | length')
[ "$match" = "1" ] || cv_fail "expected registration $REG_ID in list got $match matches" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_5"
