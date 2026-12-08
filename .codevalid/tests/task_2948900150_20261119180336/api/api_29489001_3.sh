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
cv_step Given "signed-in user, one active, one upcoming and one ended event" $LINENO
signup_user
create_event active -1 2;   ACTIVE_ID="$EVENT_ID"
create_event upcoming 5 8;  UPCOMING_ID="$EVENT_ID"
create_event ended -9 -6;   ENDED_ID="$EVENT_ID"

# When
cv_step When "fetch the events offered in the dashboard dropdown" $LINENO
cv_http GET /api/events "" "${AUTH[@]}"
[ "$CV_HTTP_STATUS" = "200" ] || cv_fail "expected 200 got $CV_HTTP_STATUS" $LINENO

# Then
cv_step Then "only active events are offered" $LINENO
printf "%s" "$CV_HTTP_BODY" | jq -e --arg id "$ACTIVE_ID" "any(.[]; .id==\$id)" >/dev/null || cv_fail "expected active event $ACTIVE_ID offered, not found" $LINENO
printf "%s" "$CV_HTTP_BODY" | jq -e --arg id "$UPCOMING_ID" "any(.[]; .id==\$id)" >/dev/null && cv_fail "expected upcoming (non-active) event $UPCOMING_ID not offered, but it is in the dropdown list" $LINENO
printf "%s" "$CV_HTTP_BODY" | jq -e --arg id "$ENDED_ID" "any(.[]; .id==\$id)" >/dev/null && cv_fail "expected ended (non-active) event $ENDED_ID not offered, but it is in the dropdown list" $LINENO
NONACTIVE="$(printf "%s" "$CV_HTTP_BODY" | jq --arg t "$TODAY" "[.[] | select(.startDate > \$t or .endDate < \$t)] | length")"
[ "$NONACTIVE" = "0" ] || cv_fail "expected 0 non-active events offered got $NONACTIVE" $LINENO

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoint; data is uniquely suffixed and reset with the stack" $LINENO
echo "no delete routes exist for users/events/registrations; leaving suffixed rows ${SUFFIX}"

echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_3"
