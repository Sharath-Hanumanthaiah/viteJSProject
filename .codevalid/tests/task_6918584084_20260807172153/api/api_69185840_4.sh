#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

# Given
cv_step Given "seeded user john@example.com exists in the in-memory store" $LINENO
EMAIL="john@example.com"; PASSWORD="password123"
# When
cv_step When "john signs in with correct credentials" $LINENO
cv_http POST /api/auth/signin "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" 200
TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
# Then
cv_step Then "session is for john and dashboard is reachable" $LINENO
[ -n "$TOKEN" ] || cv_fail "expected a session token got none" $LINENO
[ "$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.email')" = "$EMAIL" ] || cv_fail "expected user.email $EMAIL got $CV_HTTP_BODY" $LINENO
printf '%s' "$CV_HTTP_BODY" | jq -e '.user | has("password") | not' >/dev/null || cv_fail "expected password not returned" $LINENO
cv_http GET /api/events 200 -H "Authorization: Bearer $TOKEN"
printf '%s' "$CV_HTTP_BODY" | jq -e 'type=="array"' >/dev/null || cv_fail "expected events array got $CV_HTTP_BODY" $LINENO
# Cleanup
cv_step Cleanup "nothing created" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_4"
