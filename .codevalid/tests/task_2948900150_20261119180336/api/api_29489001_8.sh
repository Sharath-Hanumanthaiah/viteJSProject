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
cv_step Given "owner signs in and creates an active event" $LINENO
signup_user
create_event active -1 2; EV_ID="$EVENT_ID"
ATT_EMAIL="anon_${SUFFIX}@example.com"

# When
cv_step When "anonymous client posts a registration without a token" $LINENO
cv_http POST /api/registrations "{\"eventId\":\"$EV_ID\",\"name\":\"Anon $SUFFIX\",\"email\":\"$ATT_EMAIL\",\"phone\":\"555-0100\"}"
POST_STATUS="$CV_HTTP_STATUS"

# Then
cv_step Then "registration not saved, as read back by the signed-in owner" $LINENO
cv_http GET "/api/registrations/$EV_ID" "" 200 "${AUTH[@]}"
if printf "%s" "$CV_HTTP_BODY" | jq -e --arg em "$ATT_EMAIL" "any(.[]; .email==\$em)" >/dev/null; then
  cv_fail "expected anonymous registration refused, but it was saved (POST status $POST_STATUS) and listed" $LINENO
fi
case "$POST_STATUS" in 2??) cv_fail "expected anonymous registration refused got $POST_STATUS" $LINENO ;; esac

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoint; data is uniquely suffixed and reset with the stack" $LINENO
echo "no delete routes exist for users/events/registrations; leaving suffixed rows ${SUFFIX}"

echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_8"
