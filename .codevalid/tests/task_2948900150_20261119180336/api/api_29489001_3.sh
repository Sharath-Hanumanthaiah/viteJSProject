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
cv_step Given "a signed-up user, an active event and a saved registration" $LINENO
signup_user
create_event "CV Dashboard ${SUFFIX}" "$(day_offset -2)" "$(day_offset 2)"
REG_EMAIL="dash_${SUFFIX}@example.com"
REG=$(jq -n --arg id "$EVENT_ID" --arg e "$REG_EMAIL" '{eventId:$id, name:"Dash Attendee", email:$e, phone:"+1 555 0102"}')
cv_http POST /api/registrations "$REG" 201 -H "Authorization: Bearer $TOKEN"
REG_ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id')

# When
cv_step When "the signed-in user loads the dashboard events and registrations list" $LINENO
cv_http GET /api/events 200 -H "Authorization: Bearer $TOKEN"
EV_BODY="$CV_HTTP_BODY"
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
RG_BODY="$CV_HTTP_BODY"

# Then
cv_step Then "the active event and the saved registration are returned" $LINENO
found=$(printf '%s' "$EV_BODY" | jq --arg id "$EVENT_ID" '[.[] | select(.id==$id)] | length')
[ "$found" = "1" ] || cv_fail "expected active event $EVENT_ID in GET /api/events got $found matches" $LINENO
cnt=$(printf '%s' "$EV_BODY" | jq -r --arg id "$EVENT_ID" '.[] | select(.id==$id) | .registrationCount')
[ "$cnt" = "1" ] || cv_fail "expected registrationCount 1 for event got $cnt" $LINENO
match=$(printf '%s' "$RG_BODY" | jq --arg id "$REG_ID" --arg e "$REG_EMAIL" '[.[] | select(.id==$id and .email==$e and .name=="Dash Attendee")] | length')
[ "$match" = "1" ] || cv_fail "expected registration $REG_ID in registrations list got $match matches" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_3"
