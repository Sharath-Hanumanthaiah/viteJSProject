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
cv_step Given "Sign in and create a future event and a past event" $LINENO
signin
B1=$(jq -nc --arg t "CV Future $SUFFIX" --arg s "$(day '+5 day')" --arg e "$(day '+7 day')" '{title:$t,description:"future",location:"Hall C",startDate:$s,endDate:$e}')
cv_http POST /api/events "$B1" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 creating future event got $CV_HTTP_STATUS" $LINENO
FID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
B2=$(jq -nc --arg t "CV Past $SUFFIX" --arg s "$(day '-7 day')" --arg e "$(day '-5 day')" '{title:$t,description:"past",location:"Hall D",startDate:$s,endDate:$e}')
cv_http POST /api/events "$B2" -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 creating past event got $CV_HTTP_STATUS" $LINENO
PID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.id // empty')
[ -n "$FID" ] && [ -n "$PID" ] || cv_fail "expected both event ids got '$FID' '$PID'" $LINENO

# When
cv_step When "Attempt to register attendees for both events outside their windows" $LINENO
cv_http POST /api/registrations "$(jq -nc --arg id "$FID" --arg em "fut_$SUFFIX@example.com" '{eventId:$id,name:"Early Bird",email:$em,phone:"555"}')" -H "Authorization: Bearer $TOKEN"
S1=$CV_HTTP_STATUS
cv_http POST /api/registrations "$(jq -nc --arg id "$PID" --arg em "past_$SUFFIX@example.com" '{eventId:$id,name:"Late Comer",email:$em,phone:"555"}')" -H "Authorization: Bearer $TOKEN"
S2=$CV_HTTP_STATUS

# Then
cv_step Then "Both are refused and no registration is stored for either event" $LINENO
[ "$S1" -ge 400 ] && [ "$S1" -lt 500 ] || cv_fail "expected refusal for future event got $S1" $LINENO
[ "$S2" -ge 400 ] && [ "$S2" -lt 500 ] || cv_fail "expected refusal for past event got $S2" $LINENO
for id in "$FID" "$PID"; do
  cv_http GET "/api/registrations/$id" "" 200
  N=$(printf '%s' "$CV_HTTP_BODY" | jq 'length')
  [ "$N" = "0" ] || cv_fail "expected 0 registrations for $id got $N" $LINENO
done

# Cleanup
cv_step Cleanup "No delete endpoint exists; events live in the in-memory store and are reset on restart" $LINENO
echo "nothing to remove via API (in-memory store)"

echo "CODEVALID_TEST_ASSERTION_OK:api_67427678_8"
