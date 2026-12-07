#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"

BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"
EMAIL="john@example.com"
PASSWORD="password123"
day() { date -u -d "$1" +%Y-%m-%d; }
signin() {
  cv_http POST /api/auth/signin "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" 200
  TOKEN=$(printf "%s" "$CV_HTTP_BODY" | jq -r ".token // empty")
  [ -n "$TOKEN" ] || cv_fail "expected token from signin got none" $LINENO
}

# Given
cv_step Given "Sign in and create an event whose window is open (started yesterday, ends tomorrow)" $LINENO
signin
BODY=$(jq -nc --arg t "CV Open $SUFFIX" --arg s "$(day '-1 day')" --arg e "$(day '+1 day')" '{title:$t,description:"open",location:"Hall B",startDate:$s,endDate:$e}')
cv_http POST /api/events "$BODY" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 creating event got $CV_HTTP_STATUS" $LINENO
ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
[ -n "$ID" ] || cv_fail "expected created event id got none" $LINENO
ATT_EMAIL="att_$SUFFIX@example.com"

# When
cv_step When "Register an attendee for the open event" $LINENO
REG=$(jq -nc --arg id "$ID" --arg em "$ATT_EMAIL" '{eventId:$id,name:"Att Ender",email:$em,phone:"+1 555 000 1111"}')
cv_http POST /api/registrations "$REG" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 registration got $CV_HTTP_STATUS" $LINENO

# Then
cv_step Then "Registration is stored against the event" $LINENO
cv_http GET "/api/registrations/$ID" "" 200 -H "Authorization: Bearer $TOKEN"
N=$(printf '%s' "$CV_HTTP_BODY" | jq --arg em "$ATT_EMAIL" --arg id "$ID" '[.[] | select(.email==$em and .eventId==$id)] | length')
[ "$N" = "1" ] || cv_fail "expected 1 registration for $ATT_EMAIL got $N" $LINENO

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_7"
