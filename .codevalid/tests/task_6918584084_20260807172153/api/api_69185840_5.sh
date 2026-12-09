#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
SUFFIX="$(date +%s%N)"

# Given
cv_step Given "visitor prepares sign-in payloads with empty/malformed email and empty password" $LINENO
P_EMPTY_EMAIL='{"email":"","password":"password123"}'
P_EMPTY_PASS='{"email":"john@example.com","password":""}'
P_BAD_EMAIL='{"email":"john-at-example","password":"password123"}'
# When
cv_step When "visitor submits the invalid sign in forms" $LINENO
cv_http POST /api/auth/signin "$P_EMPTY_EMAIL"; S1=$CV_HTTP_STATUS; B1=$CV_HTTP_BODY
cv_http POST /api/auth/signin "$P_EMPTY_PASS"; S2=$CV_HTTP_STATUS; B2=$CV_HTTP_BODY
cv_http POST /api/auth/signin "$P_BAD_EMAIL"; S3=$CV_HTTP_STATUS; B3=$CV_HTTP_BODY
# Then
cv_step Then "each refused with a message and no session token" $LINENO
for pair in "empty-email|$S1|$B1" "empty-password|$S2|$B2" "malformed-email|$S3|$B3"; do
  name=${pair%%|*}; rest=${pair#*|}; st=${rest%%|*}; body=${rest#*|}
  case "$st" in 4??) ;; *) cv_fail "expected 4xx refusal for $name got $st" $LINENO ;; esac
  printf '%s' "$body" | jq -e '(.message // "") | length > 0' >/dev/null || cv_fail "expected validation message for $name got $body" $LINENO
  printf '%s' "$body" | jq -e 'has("token") | not' >/dev/null || cv_fail "expected no token for $name got $body" $LINENO
done
[ "$S1" = "400" ] || cv_fail "expected 400 for empty email got $S1" $LINENO
[ "$S2" = "400" ] || cv_fail "expected 400 for empty password got $S2" $LINENO
# Cleanup
cv_step Cleanup "nothing created" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:api_69185840_5"
