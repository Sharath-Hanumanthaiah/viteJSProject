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
cv_step Given "owner signs in and creates an active event with a registration" $LINENO
signup_user
create_event active -1 2; EV_ID="$EVENT_ID"
ATT_EMAIL="att_${SUFFIX}@example.com"
cv_http POST /api/registrations "{\"eventId\":\"$EV_ID\",\"name\":\"Secret Attendee\",\"email\":\"$ATT_EMAIL\",\"phone\":\"555-0100\"}" "${AUTH[@]}"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 seeding registration got $CV_HTTP_STATUS" $LINENO

# When
cv_step When "anonymous visitor fetches events and registrations without a token" $LINENO
cv_http GET /api/events
EV_STATUS="$CV_HTTP_STATUS"; EV_BODY="$CV_HTTP_BODY"
cv_http GET "/api/registrations/$EV_ID"
REG_STATUS="$CV_HTTP_STATUS"; REG_BODY="$CV_HTTP_BODY"

# Then
cv_step Then "no event or registration data is exposed to the anonymous visitor" $LINENO
if printf "%s" "$EV_BODY" | jq -e --arg id "$EV_ID" "type==\"array\" and any(.[]; .id==\$id)" >/dev/null 2>&1; then
  cv_fail "expected no event data for anonymous visitor, got status $EV_STATUS exposing event $EV_ID" $LINENO
fi
if printf "%s" "$REG_BODY" | jq -e --arg em "$ATT_EMAIL" "type==\"array\" and any(.[]; .email==\$em)" >/dev/null 2>&1; then
  cv_fail "expected no registration data for anonymous visitor, got status $REG_STATUS exposing $ATT_EMAIL" $LINENO
fi

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoint; data is uniquely suffixed and reset with the stack" $LINENO
echo "no delete routes exist for users/events/registrations; leaving suffixed rows ${SUFFIX}"

echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_7"
