#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

COMPOSE_FILE="$REPO_ROOT/remote-access/compose.remote-access.yml"
DEV_FILE="$REPO_ROOT/remote-access/compose.dev.yml"
ENV_EXAMPLE="$REPO_ROOT/remote-access/.env.example"

[ -f "$COMPOSE_FILE" ] || { echo "FAIL: missing $COMPOSE_FILE" >&2; exit 1; }
[ -f "$DEV_FILE" ] || { echo "FAIL: missing $DEV_FILE" >&2; exit 1; }
[ -f "$ENV_EXAMPLE" ] || { echo "FAIL: missing $ENV_EXAMPLE" >&2; exit 1; }

if grep -qE 'image:.*:latest' "$COMPOSE_FILE"; then
  echo "FAIL: :latest tag is forbidden" >&2
  exit 1
fi
if grep -qE '^[[:space:]]*ports:' "$COMPOSE_FILE"; then
  echo "FAIL: host ports are forbidden in $COMPOSE_FILE" >&2
  exit 1
fi
if grep -qE '^[[:space:]]*privileged:[[:space:]]*true' "$COMPOSE_FILE"; then
  echo "FAIL: privileged containers are forbidden" >&2
  exit 1
fi
if grep -qE 'insecure_skip_verify|ssl_insecure_skip_verify|curl[[:space:]]+-k' "$COMPOSE_FILE" "$ENV_EXAMPLE"; then
  echo "FAIL: TLS verification bypass is forbidden" >&2
  exit 1
fi
if grep -qE '^NETBIRD_.*_TAG=(latest)?$' "$ENV_EXAMPLE"; then
  echo "FAIL: empty or latest NetBird image tag in $ENV_EXAMPLE" >&2
  exit 1
fi
if ! grep -qE 'SSL_CERT_FILE' "$COMPOSE_FILE"; then
  echo "FAIL: netbird-management must trust internal Root CA via SSL_CERT_FILE" >&2
  exit 1
fi

if command -v docker >/dev/null 2>&1; then
  docker compose -f "$COMPOSE_FILE" -f "$DEV_FILE" --env-file "$ENV_EXAMPLE" config --quiet
  echo "PASS: compose config valid (docker compose) and secure"
else
  echo "SKIP: docker CLI not installed — ran static compose security checks only"
fi
