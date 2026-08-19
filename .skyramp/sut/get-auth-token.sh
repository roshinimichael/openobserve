#!/usr/bin/env bash
# Outputs the Authorization header value for OpenObserve API calls.
# Called by Testbot before each test run — must be idempotent.
set -euo pipefail

BASE_URL="${ZO_BASE_URL:-http://localhost:5080}"
EMAIL="${ZO_ROOT_USER_EMAIL:-root@example.com}"
PASSWORD="${ZO_ROOT_USER_PASSWORD:-Complexpass#123}"

# Wait for the service to be healthy (up to 5 minutes)
timeout=300
elapsed=0
echo "Waiting for OpenObserve at ${BASE_URL}/healthz ..." >&2
while ! curl -sf "${BASE_URL}/healthz" >/dev/null 2>&1; do
  if [ "${elapsed}" -ge "${timeout}" ]; then
    echo "ERROR: service not healthy after ${timeout}s" >&2
    exit 1
  fi
  sleep 5
  elapsed=$((elapsed + 5))
done
echo "Service healthy." >&2

# Seed test data (best-effort — does not block token output on failure)
SEED_SCRIPT="tests/test-data/test-assist-ci/seed/seed-common.sh"
if [ -f "${SEED_SCRIPT}" ]; then
  echo "Running seed script ..." >&2
  ZO_BASE_URL="${BASE_URL}" \
  ZO_ROOT_USER_EMAIL="${EMAIL}" \
  ZO_ROOT_USER_PASSWORD="${PASSWORD}" \
  bash "${SEED_SCRIPT}" >&2 || echo "Seed failed (continuing)" >&2
fi

# Print Basic auth credential to stdout (this is what Testbot captures)
printf 'Basic %s' "$(printf '%s:%s' "${EMAIL}" "${PASSWORD}" | base64 -w 0)"
