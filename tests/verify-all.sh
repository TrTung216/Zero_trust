#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

# Required static verification scripts currently in the repository
REQUIRED_SCRIPTS=(
  "identity/tests/verify-compose.sh"
  "identity/tests/verify-realm-template.sh"
  "apps/tests/verify-apps.sh"
  "remote-access/tests/verify-remote-access.sh"
  "tests/verify-tests.sh"
)

# Optional static verification scripts for upcoming Week 2-3 modules
OPTIONAL_SCRIPTS=(
  "infra/tests/verify-infra.sh"
  "proxy/tests/verify-proxy.sh"
  "logging/tests/verify-logging.sh"
)

ran_count=0

for script in "${REQUIRED_SCRIPTS[@]}"; do
  if [ ! -f "$script" ]; then
    echo "FAIL: missing required verification script: $script" >&2
    exit 1
  fi
  echo "=== Running $script ==="
  bash "$script"
  ran_count=$((ran_count + 1))
done

for script in "${OPTIONAL_SCRIPTS[@]}"; do
  if [ -f "$script" ]; then
    echo "=== Running $script ==="
    bash "$script"
    ran_count=$((ran_count + 1))
  else
    echo "=== Skipping $script (not implemented yet) ==="
  fi
done

if [ -f "compose.yml" ] && [ -f ".env.example" ]; then
  if command -v docker >/dev/null 2>&1; then
    echo "=== Checking root compose.yml ==="
    docker compose -f compose.yml --env-file .env.example config --quiet
  else
    echo "SKIP: docker not installed; skipped root compose.yml validation"
  fi
fi

echo "PASS: all Zero Trust static checks passed (${ran_count} scripts)"
