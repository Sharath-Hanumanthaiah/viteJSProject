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
cv_step Given "a signed-up user and an event that has not started" $LINENO
signup_user
create_event "CV upcoming ${SUFFIX}" "$(day_offset 5)" "$(day_offset 8)"
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
BEFORE=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')
REG_EMAIL="upcoming_${SUFFIX}@example.com"

# When
cv_step When "the user submits a registration outside the event's date window" $LINENO
REG=$(jq -n --arg id "$EVENT_ID" --arg e "$REG_EMAIL" '{eventId:$id, name:"Blocked Attendee", email:$e, phone:"+1 555 0106"}')
cv_http POST /api/registrations "$REG" -H "Authorization: Bearer $TOKEN"
POST_STATUS="$CV_HTTP_STATUS"

# Then
cv_step Then "the registration is blocked and nothing is saved" $LINENO
if [ "$POST_STATUS" -ge 200 ] && [ "$POST_STATUS" -lt 300 ]; then
  cv_fail "expected registration for event that has not started to be blocked got HTTP $POST_STATUS" $LINENO
fi
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
AFTER=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')
[ "$AFTER" = "$BEFORE" ] || cv_fail "expected registrations count $BEFORE got $AFTER" $LINENO
if printf '%s' "$CV_HTTP_BODY" | grep -q "$REG_EMAIL"; then
  cv_fail "expected no saved registration for $REG_EMAIL got it listed" $LINENO
fi

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_7"
