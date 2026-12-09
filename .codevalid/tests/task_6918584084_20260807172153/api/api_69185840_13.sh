#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

# Given
cv_step Given "an attacker signs up as themselves and forges john's client auth token" $LINENO
cv_http POST /api/auth/signup "{\"username\":\"atk_${SUFFIX}\",\"email\":\"atk_${SUFFIX}@example.com\",\"password\":\"Passw0rd!\",\"fullName\":\"Attacker\"}"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected attacker sign-up 201 got $CV_HTTP_STATUS" $LINENO
FORGED="simulated-jwt-token-for-user_1"
# When
cv_step When "client sends a forged token claiming to be john (user_1)" $LINENO
cv_http GET /api/registrations/event_1 -H "Authorization: Bearer $FORGED"; S1=$CV_HTTP_STATUS; B1=$CV_HTTP_BODY
# Then
cv_step Then "backend does not accept the forged identity or return protected data" $LINENO
if [ "$S1" = "200" ] && printf '%s' "$B1" | jq -e 'type=="array" and length>0' >/dev/null 2>&1; then
  cv_fail "expected forged token for john to be rejected got 200 with protected registration data" $LINENO
fi
# Cleanup
cv_step Cleanup "no delete endpoint; unique in-memory attacker account left" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_13"
