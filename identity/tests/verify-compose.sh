#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

compose_file="identity/compose.identity.yml"
dev_file="identity/compose.dev.yml"
env_file="identity/.env.example"

docker compose -f "$compose_file" -f "$dev_file" --env-file "$env_file" config --quiet

if grep -qE ':latest([[:space:]]|$|")' "$compose_file"; then
  echo "FAIL: found :latest tag in $compose_file" >&2
  exit 1
fi

if grep -qE '^[[:space:]]*ports:' "$compose_file"; then
  echo "FAIL: found ports: publishing in $compose_file" >&2
  exit 1
fi

echo "PASS: compose config valid, no :latest tags, no ports: published"
