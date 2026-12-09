#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

EMAIL="later_${SUFFIX}@example.com"; PASSWORD="S3cret-${SUFFIX}"
# Given
cv_step Given "a user creates an account via sign up" $LINENO
cv_http POST /api/auth/signup "{\"username\":\"later_${SUFFIX}\",\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\",\"fullName\":\"Later User\"}"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected sign-up 201 got $CV_HTTP_STATUS" $LINENO
USER_ID=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.id')
# When
cv_step When "user signs in with the same credentials" $LINENO
cv_http POST /api/auth/signin "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" 200
# Then
cv_step Then "session is established for that account" $LINENO
TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
[ -n "$TOKEN" ] || cv_fail "expected token got none" $LINENO
[ "$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.id')" = "$USER_ID" ] || cv_fail "expected user.id $USER_ID got $CV_HTTP_BODY" $LINENO
[ "$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.email')" = "$EMAIL" ] || cv_fail "expected email $EMAIL" $LINENO
# Cleanup
cv_step Cleanup "no delete endpoint; unique in-memory account left" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_2"
