#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"

BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"
day_offset() { date -u -d "$1 days" +%F; }

# Sign up a fresh dashboard user; sets TOKEN
signup_user() {
  local body
  body=$(jq -n --arg u "cvuser10_${SUFFIX}" --arg e "cvuser10_${SUFFIX}@example.com" \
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
cv_step Given "a signed-up user, an expired event, and a spoofed date inside its window" $LINENO
signup_user
START_DATE="$(day_offset -10)"
END_DATE="$(day_offset -5)"
SPOOF_DATE="$(day_offset -7)"
create_event "CV expired spoof ${SUFFIX}" "$START_DATE" "$END_DATE"
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
BEFORE=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')
REG_EMAIL="spoof_${SUFFIX}@example.com"
SPOOF_TS="${SPOOF_DATE}T12:00:00.000Z"
REG=$(jq -n --arg id "$EVENT_ID" --arg e "$REG_EMAIL" --arg d "$SPOOF_DATE" --arg ts "$SPOOF_TS" \
  '{eventId:$id, name:"Spoofing Attendee", email:$e, phone:"+1 555 0110",
    date:$d, currentDate:$d, today:$d, now:$ts, registrationDate:$d, registeredAt:$ts}')

# When
cv_step When "the user registers for the expired event supplying their own in-window date" $LINENO
cv_http POST /api/registrations "$REG" -H "Authorization: Bearer $TOKEN" -H "Date: $(date -u -d "$SPOOF_DATE 12:00" '+%a, %d %b %Y %H:%M:%S GMT')"
POST_STATUS="$CV_HTTP_STATUS"
POST_BODY="$CV_HTTP_BODY"

# Then
cv_step Then "the registration is blocked by the server's date and nothing is saved" $LINENO
if [ "$POST_STATUS" -ge 200 ] && [ "$POST_STATUS" -lt 300 ]; then
  cv_fail "expected registration with client-supplied date $SPOOF_DATE for event ended $END_DATE to be blocked got HTTP $POST_STATUS body $POST_BODY" $LINENO
fi
cv_http GET "/api/registrations/${EVENT_ID}" 200 -H "Authorization: Bearer $TOKEN"
AFTER=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')
[ "$AFTER" = "$BEFORE" ] || cv_fail "expected registrations count $BEFORE got $AFTER" $LINENO
if printf '%s' "$CV_HTTP_BODY" | grep -q "$REG_EMAIL"; then
  cv_fail "expected no saved registration for $REG_EMAIL got it listed" $LINENO
fi
cv_http GET /api/events 200 -H "Authorization: Bearer $TOKEN"
COUNT=$(printf '%s' "$CV_HTTP_BODY" | jq --arg id "$EVENT_ID" '[.[] | select(.id==$id)][0].registrationCount')
[ "$COUNT" = "0" ] || cv_fail "expected registrationCount 0 for expired event got $COUNT" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoints; data is unique per run" $LINENO
echo "nothing to remove via API"
echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_10"
