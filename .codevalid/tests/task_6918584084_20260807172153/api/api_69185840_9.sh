#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

UNKNOWN="nobody_${SUFFIX}@example.com"
# Given
cv_step Given "john@example.com exists and an unknown email has no account" $LINENO
cv_http POST /api/auth/signin '{"email":"john@example.com","password":"password123"}'
[ "$CV_HTTP_STATUS" = "200" ] || cv_fail "expected john's account to exist (200) got $CV_HTTP_STATUS" $LINENO
# When
cv_step When "visitor tries wrong password for john and then an unknown email" $LINENO
cv_http POST /api/auth/signin "{\"email\":\"john@example.com\",\"password\":\"wrong-${SUFFIX}\"}"; S1=$CV_HTTP_STATUS; B1=$CV_HTTP_BODY
cv_http POST /api/auth/signin "{\"email\":\"$UNKNOWN\",\"password\":\"password123\"}"; S2=$CV_HTTP_STATUS; B2=$CV_HTTP_BODY
# Then
cv_step Then "both refused with no session token or user data" $LINENO
case "$S1" in 4??) ;; *) cv_fail "expected refusal for wrong password got $S1" $LINENO ;; esac
case "$S2" in 4??) ;; *) cv_fail "expected refusal for unknown email got $S2" $LINENO ;; esac
printf '%s' "$B1" | jq -e '(has("token")|not) and (has("user")|not)' >/dev/null || cv_fail "expected no token/user for wrong password got $B1" $LINENO
printf '%s' "$B2" | jq -e '(has("token")|not) and (has("user")|not)' >/dev/null || cv_fail "expected no token/user for unknown email got $B2" $LINENO
# Cleanup
cv_step Cleanup "nothing created" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_9"
