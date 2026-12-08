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
cv_step Given "signed-in user and an event closed" $LINENO
signup_user
create_event closed -10 -5
EV_ID="$EVENT_ID"
ATT_EMAIL="att_${SUFFIX}@example.com"
cv_http GET "/api/registrations/$EV_ID" "" 200 "${AUTH[@]}"
BEFORE="$(printf "%s" "$CV_HTTP_BODY" | jq length)"

# When
cv_step When "send registration directly via API for a closed event, bypassing the dropdown" $LINENO
cv_http POST /api/registrations "{\"eventId\":\"$EV_ID\",\"name\":\"Attendee $SUFFIX\",\"email\":\"$ATT_EMAIL\",\"phone\":\"555-0100\"}" "${AUTH[@]}"
POST_STATUS="$CV_HTTP_STATUS"

# Then
cv_step Then "registration refused and nothing saved" $LINENO
case "$POST_STATUS" in 2??) cv_fail "expected registration refused (4xx) got $POST_STATUS" $LINENO ;; esac
case "$POST_STATUS" in 4??) ;; *) cv_fail "expected 4xx refusal got $POST_STATUS" $LINENO ;; esac
cv_http GET "/api/registrations/$EV_ID" "" 200 "${AUTH[@]}"
AFTER="$(printf "%s" "$CV_HTTP_BODY" | jq length)"
[ "$AFTER" = "$BEFORE" ] || cv_fail "expected $BEFORE registrations after refusal got $AFTER" $LINENO
printf "%s" "$CV_HTTP_BODY" | jq -e --arg em "$ATT_EMAIL" "any(.[]; .email==\$em)" >/dev/null && cv_fail "expected $ATT_EMAIL not saved but it is listed" $LINENO
true

# Cleanup
cv_step Cleanup "in-memory store has no delete endpoint; data is uniquely suffixed and reset with the stack" $LINENO
echo "no delete routes exist for users/events/registrations; leaving suffixed rows ${SUFFIX}"

echo "CODEVALID_TEST_ASSERTION_OK:api_29489001_9"
