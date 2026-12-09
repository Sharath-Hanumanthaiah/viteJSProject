#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

EMAIL="signup_${SUFFIX}@example.com"
# Given
cv_step Given "a visitor with no account prepares valid sign-up details" $LINENO
cv_http POST /api/auth/signin "{\"email\":\"$EMAIL\",\"password\":\"Passw0rd!\"}"
[ "$CV_HTTP_STATUS" = "401" ] || cv_fail "expected no existing account for $EMAIL (401) got $CV_HTTP_STATUS" $LINENO
# When
cv_step When "visitor submits the sign up form" $LINENO
cv_http POST /api/auth/signup "{\"username\":\"user_${SUFFIX}\",\"email\":\"$EMAIL\",\"password\":\"Passw0rd!\",\"fullName\":\"New User\"}" 201
TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
[ -n "$TOKEN" ] || cv_fail "expected a token in sign-up response got none" $LINENO
[ "$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.email')" = "$EMAIL" ] || cv_fail "expected user.email $EMAIL in sign-up response" $LINENO
printf '%s' "$CV_HTTP_BODY" | jq -e '.user | has("password") | not' >/dev/null || cv_fail "expected password not returned in sign-up response" $LINENO
# Then
cv_step Then "new user can load the dashboard data with the token" $LINENO
cv_http GET /api/events 200 -H "Authorization: Bearer $TOKEN"
printf '%s' "$CV_HTTP_BODY" | jq -e 'type=="array"' >/dev/null || cv_fail "expected dashboard events array got $CV_HTTP_BODY" $LINENO
# Cleanup
cv_step Cleanup "no delete endpoint; in-memory account is unique and harmless" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_1"
