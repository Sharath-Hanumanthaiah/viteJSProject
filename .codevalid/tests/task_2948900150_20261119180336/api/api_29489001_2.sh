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
cv_step Given "a signed-up user creates an active event with no registrations" $LINENO
signup_user
create_event "CV Anon Write ${SUFFIX}" "$(day_offset -1)" "$(day_offset 1)"
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
BEFORE=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')

# When
cv_step When "an anonymous client submits an attendee registration with no session" $LINENO
REG=$(jq -n --arg id "$EVENT_ID" --arg e "anon_write_${SUFFIX}@example.com" '{eventId:$id, name:"Anon Attendee", email:$e, phone:"+1 555 0101"}')
cv_http POST /api/registrations "$REG"
POST_STATUS="$CV_HTTP_STATUS"

# Then
cv_step Then "the registration is refused and the list is unchanged" $LINENO
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
AFTER=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')
if printf '%s' "$CV_HTTP_BODY" | grep -q "anon_write_${SUFFIX}@example.com"; then
  cv_fail "expected anonymous registration to be refused, but it was saved (POST returned HTTP $POST_STATUS; list grew from $BEFORE to $AFTER)" $LINENO
fi
if [ "$POST_STATUS" -ge 200 ] && [ "$POST_STATUS" -lt 300 ]; then
  cv_fail "expected anonymous POST /api/registrations to be refused got HTTP $POST_STATUS" $LINENO
fi
[ "$AFTER" = "$BEFORE" ] || cv_fail "expected registrations count $BEFORE got $AFTER" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_2"
