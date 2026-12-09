#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

# Given
cv_step Given "user signs up and gets a session" $LINENO
cv_http POST /api/auth/signup "{\"username\":\"nav_${SUFFIX}\",\"email\":\"nav_${SUFFIX}@example.com\",\"password\":\"Passw0rd!\",\"fullName\":\"Nav User\"}"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected sign-up 201 got $CV_HTTP_STATUS" $LINENO
TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
[ -n "$TOKEN" ] || cv_fail "expected token from sign-up" $LINENO
# When
cv_step When "user loads dashboard events and then registrations for an event" $LINENO
cv_http GET /api/events -H "Authorization: Bearer $TOKEN"; S1=$CV_HTTP_STATUS; B1=$CV_HTTP_BODY
EVENT_ID=$(printf '%s' "$B1" | jq -r '.[0].id // empty' 2>/dev/null || true)
cv_http GET "/api/registrations/${EVENT_ID:-event_1}" -H "Authorization: Bearer $TOKEN"; S2=$CV_HTTP_STATUS; B2=$CV_HTTP_BODY
# Then
cv_step Then "each protected area loads without re-authentication" $LINENO
[ "$S1" = "200" ] || cv_fail "expected 200 for events got $S1" $LINENO
[ -n "$EVENT_ID" ] || cv_fail "expected at least one event in dashboard got $B1" $LINENO
[ "$S2" = "200" ] || cv_fail "expected 200 for registrations got $S2" $LINENO
printf '%s' "$B2" | jq -e 'type=="array"' >/dev/null || cv_fail "expected registrations array got $B2" $LINENO
# Cleanup
cv_step Cleanup "no delete endpoint; unique in-memory account left" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_8"
