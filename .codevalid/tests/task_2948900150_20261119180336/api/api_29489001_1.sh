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
cv_step Given "a signed-up user creates an active event with one registration" $LINENO
signup_user
create_event "CV Anon Read ${SUFFIX}" "$(day_offset -1)" "$(day_offset 1)"
REG=$(jq -n --arg id "$EVENT_ID" --arg e "anon_read_${SUFFIX}@example.com" '{eventId:$id, name:"Owner Attendee", email:$e, phone:"+1 555 0100"}')
cv_http POST /api/registrations "$REG" 201 -H "Authorization: Bearer $TOKEN"

# When
cv_step When "an anonymous client fetches the dashboard events and registrations with no session" $LINENO
cv_http GET /api/events
EV_STATUS="$CV_HTTP_STATUS"; EV_BODY="$CV_HTTP_BODY"
cv_http GET "/api/registrations/${EVENT_ID}"
RG_STATUS="$CV_HTTP_STATUS"; RG_BODY="$CV_HTTP_BODY"

# Then
cv_step Then "no events or registrations are returned to the anonymous client" $LINENO
if [ "$EV_STATUS" -ge 200 ] && [ "$EV_STATUS" -lt 300 ]; then
  n=$(printf '%s' "$EV_BODY" | jq 'if type=="array" then length else 0 end' 2>/dev/null || echo 0)
  [ "$n" = "0" ] || cv_fail "expected anonymous GET /api/events to be refused or empty, got HTTP $EV_STATUS with $n events exposed" $LINENO
fi
if [ "$RG_STATUS" -ge 200 ] && [ "$RG_STATUS" -lt 300 ]; then
  if printf '%s' "$RG_BODY" | grep -q "anon_read_${SUFFIX}@example.com"; then
    cv_fail "expected anonymous GET /api/registrations/${EVENT_ID} to be refused, got HTTP $RG_STATUS exposing the attendee registration" $LINENO
  fi
fi

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_1"
