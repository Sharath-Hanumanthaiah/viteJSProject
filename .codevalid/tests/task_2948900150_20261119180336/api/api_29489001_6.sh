#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"

BASE_URL="${BASE_URL:-http://app:6713}"
export BASE_URL
SUFFIX="$(date +%s%N)"
day_offset() { date -u -d "@$(( $(date -u +%s) + ($1) * 86400 ))" +%Y-%m-%d; }
TODAY="$(date -u +%Y-%m-%d)"

signup_user() {
  cv_prereq "sign up a dashboard user" $LINENO
  cv_http POST /api/auth/signup "{\"username\":\"cvuser_${SUFFIX}\",\"email\":\"cvuser_${SUFFIX}@example.com\",\"password\":\"Passw0rd!\",\"fullName\":\"CV User ${SUFFIX}\"}"
  [ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 on signup got $CV_HTTP_STATUS" $LINENO
  TOKEN="$(printf "%s" "$CV_HTTP_BODY" | jq -r ".token // empty")"
  [ -n "$TOKEN" ] || cv_fail "expected token in signup response got none" $LINENO
  AUTH=(-H "Authorization: Bearer ${TOKEN}")
}

# create_event <label> <startOffsetDays> <endOffsetDays> -> sets EVENT_ID
create_event() {
  local s e
  s="$(day_offset "$2")"; e="$(day_offset "$3")"
  cv_prereq "create event $1 ($s..$e)" $LINENO
  cv_http POST /api/events "{\"title\":\"CV $1 ${SUFFIX}\",\"description\":\"cv test\",\"location\":\"Test Hall\",\"startDate\":\"$s\",\"endDate\":\"$e\"}" "${AUTH[@]}"
  [ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 creating event $1 got $CV_HTTP_STATUS" $LINENO
  EVENT_ID="$(printf "%s" "$CV_HTTP_BODY" | jq -r ".id // empty")"
  [ -n "$EVENT_ID" ] || cv_fail "expected event id for $1 got none" $LINENO
}

# Given
cv_step Given "signed-in user, an event starting today and one ending today" $LINENO
signup_user
create_event starts_today 0 3; START_ID="$EVENT_ID"
create_event ends_today -3 0;  END_ID="$EVENT_ID"
EM1="att1_${SUFFIX}@example.com"; EM2="att2_${SUFFIX}@example.com"

# When
cv_step When "register an attendee for each boundary-day event" $LINENO
cv_http POST /api/registrations "{\"eventId\":\"$START_ID\",\"name\":\"Attendee One\",\"email\":\"$EM1\",\"phone\":\"555-0101\"}" "${AUTH[@]}"
S1="$CV_HTTP_STATUS"
cv_http POST /api/registrations "{\"eventId\":\"$END_ID\",\"name\":\"Attendee Two\",\"email\":\"$EM2\",\"phone\":\"555-0102\"}" "${AUTH[@]}"
S2="$CV_HTTP_STATUS"

# Then
cv_step Then "both registrations accepted and listed" $LINENO
[ "$S1" = "201" ] || cv_fail "expected 201 for event starting today got $S1" $LINENO
[ "$S2" = "201" ] || cv_fail "expected 201 for event ending today got $S2" $LINENO
cv_http GET "/api/registrations/$START_ID" "" 200 "${AUTH[@]}"
printf "%s" "$CV_HTTP_BODY" | jq -e --arg em "$EM1" "any(.[]; .email==\$em)" >/dev/null || cv_fail "expected $EM1 listed for start-today event" $LINENO
cv_http GET "/api/registrations/$END_ID" "" 200 "${AUTH[@]}"
printf "%s" "$CV_HTTP_BODY" | jq -e --arg em "$EM2" "any(.[]; .email==\$em)" >/dev/null || cv_fail "expected $EM2 listed for end-today event" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoint; data is uniquely suffixed and reset with the stack" $LINENO
echo "no delete routes exist for users/events/registrations; leaving suffixed rows ${SUFFIX}"

echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_6"
