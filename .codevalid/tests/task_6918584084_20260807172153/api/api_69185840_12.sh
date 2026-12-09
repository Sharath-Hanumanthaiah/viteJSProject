#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

# Given
cv_step Given "protected dashboard data exists (seeded event with registrations)" $LINENO
cv_http POST /api/auth/signin '{"email":"john@example.com","password":"password123"}'
TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
[ -n "$TOKEN" ] || cv_fail "expected john to sign in for setup" $LINENO
cv_http GET /api/registrations/event_1 -H "Authorization: Bearer $TOKEN"
[ "$CV_HTTP_STATUS" = "200" ] || cv_fail "expected seeded event_1 registrations reachable when signed in got $CV_HTTP_STATUS" $LINENO
# When
cv_step When "client with no session calls backend for dashboard data" $LINENO
cv_http GET /api/events; S1=$CV_HTTP_STATUS; B1=$CV_HTTP_BODY
cv_http GET /api/registrations/event_1; S2=$CV_HTTP_STATUS; B2=$CV_HTTP_BODY
# Then
cv_step Then "no protected data is returned" $LINENO
if [ "$S1" = "200" ] && printf '%s' "$B1" | jq -e 'type=="array" and length>0' >/dev/null 2>&1; then
  cv_fail "expected no events without a session got 200 with $(printf '%s' "$B1" | jq 'length') events" $LINENO
fi
if [ "$S2" = "200" ] && printf '%s' "$B2" | jq -e 'type=="array" and length>0' >/dev/null 2>&1; then
  cv_fail "expected no registrations without a session got 200 with attendee data (names/emails)" $LINENO
fi
# Cleanup
cv_step Cleanup "nothing created" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_12"
