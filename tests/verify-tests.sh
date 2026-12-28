#!/usr/bin/env bash
set -euo pipefail

TEST_PLAN="tests/test-plan.md"
RESULTS_README="tests/results/README.md"
VPN_COMPOSE="tests/vpn-baseline/compose.vpn.yml"
VPN_ENV_EXAMPLE="tests/vpn-baseline/.env.example"
VPN_README="tests/vpn-baseline/README.md"

DOC_FILE="docs/kiem-thu-va-so-sanh-vpn.md"

for required_file in "$TEST_PLAN" "$RESULTS_README" "$VPN_COMPOSE" "$VPN_ENV_EXAMPLE" "$VPN_README" "$DOC_FILE"; do
  if [ ! -f "$required_file" ]; then
    echo "FAIL: missing required file $required_file" >&2
    exit 1
  fi
done

if command -v docker >/dev/null 2>&1; then
  docker compose -f "$VPN_COMPOSE" --env-file "$VPN_ENV_EXAMPLE" config --quiet
else
  echo "SKIP: docker not installed; skipped 'docker compose config --quiet'"
fi

if grep -qE 'image:.*:latest([[:space:]]|$)' "$VPN_COMPOSE"; then
  echo "FAIL: :latest tag is forbidden in $VPN_COMPOSE" >&2
  exit 1
fi

if grep -qE 'privileged:[[:space:]]*true' "$VPN_COMPOSE"; then
  echo "FAIL: privileged mode is forbidden in $VPN_COMPOSE" >&2
  exit 1
fi

if grep -qE 'docker\.sock' "$VPN_COMPOSE"; then
  echo "FAIL: mounting docker.sock is forbidden in $VPN_COMPOSE" >&2
  exit 1
fi

if grep -qE 'curl[[:space:]]+-k|insecure_skip_verify|ssl_insecure_skip_verify' "$VPN_COMPOSE"; then
  echo "FAIL: disabling TLS verification is forbidden in $VPN_COMPOSE" >&2
  exit 1
fi

# Ensure VPN baseline stays isolated from Zero Trust networks
if grep -qE '^[[:space:]]*-[[:space:]]*(edge|identity|apps|data)[[:space:]]*$' "$VPN_COMPOSE"; then
  echo "FAIL: vpn-baseline must not attach to Zero Trust networks (edge/identity/apps/data)" >&2
  exit 1
fi

# Ensure every referenced ${VAR} exists in .env.example
while IFS= read -r var_name; do
  if ! grep -qE "^${var_name}=" "$VPN_ENV_EXAMPLE"; then
    echo "FAIL: missing env var $var_name in $VPN_ENV_EXAMPLE" >&2
    exit 1
  fi
done < <(grep -oE '\$\{[A-Z0-9_]+\}' "$VPN_COMPOSE" | tr -d '${}' | sort -u)

echo "PASS: TV5 tests and VPN baseline static checks valid"
