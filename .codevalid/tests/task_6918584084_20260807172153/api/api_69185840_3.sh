#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

BADEMAIL="not-an-email-${SUFFIX}"; MISSEMAIL="missing_${SUFFIX}@example.com"; PASSWORD="Passw0rd!"
# Given
cv_step Given "visitor prepares sign-up payloads with missing and malformed inputs" $LINENO
MISSING="{\"username\":\"\",\"email\":\"$MISSEMAIL\",\"password\":\"$PASSWORD\",\"fullName\":\"\"}"
MALFORMED="{\"username\":\"bad_${SUFFIX}\",\"email\":\"$BADEMAIL\",\"password\":\"$PASSWORD\",\"fullName\":\"Bad Email\"}"
# When
cv_step When "visitor submits the invalid sign up forms" $LINENO
cv_http POST /api/auth/signup "$MISSING"
S1=$CV_HTTP_STATUS; B1=$CV_HTTP_BODY
cv_http POST /api/auth/signup "$MALFORMED"
S2=$CV_HTTP_STATUS; B2=$CV_HTTP_BODY
# Then
cv_step Then "both refused with validation message, no token, no account created" $LINENO
[ "$S1" = "400" ] || cv_fail "expected 400 for missing fields got $S1" $LINENO
printf '%s' "$B1" | jq -e '(.message // "") | length > 0' >/dev/null || cv_fail "expected validation message for missing fields got $B1" $LINENO
printf '%s' "$B1" | jq -e 'has("token") | not' >/dev/null || cv_fail "expected no token for missing fields got $B1" $LINENO
[ "$S2" = "400" ] || cv_fail "expected 400 for malformed email '$BADEMAIL' got $S2: $B2" $LINENO
printf '%s' "$B2" | jq -e 'has("token") | not' >/dev/null || cv_fail "expected no token for malformed email got $B2" $LINENO
cv_http POST /api/auth/signin "{\"email\":\"$MISSEMAIL\",\"password\":\"$PASSWORD\"}"
[ "$CV_HTTP_STATUS" = "401" ] || cv_fail "expected no account for $MISSEMAIL (401) got $CV_HTTP_STATUS" $LINENO
cv_http POST /api/auth/signin "{\"email\":\"$BADEMAIL\",\"password\":\"$PASSWORD\"}"
[ "$CV_HTTP_STATUS" = "401" ] || cv_fail "expected no account for malformed email (401) got $CV_HTTP_STATUS" $LINENO
# Cleanup
cv_step Cleanup "nothing should have been created" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_3"
