#!/usr/bin/env bash
set -euo pipefail

COMPOSE_FILE="apps/compose.apps.yml"
DEV_FILE="apps/compose.dev.yml"
ENV_EXAMPLE="apps/.env.example"

[ -f "$COMPOSE_FILE" ]
[ -f "$DEV_FILE" ]
[ -f "$ENV_EXAMPLE" ]

if command -v docker >/dev/null 2>&1; then
  docker compose -f "$COMPOSE_FILE" -f "$DEV_FILE" --env-file "$ENV_EXAMPLE" config --quiet
else
  echo "SKIP: docker not installed; skipped 'docker compose config --quiet'"
fi

if grep -qE 'image:.*:latest([[:space:]]|$)' "$COMPOSE_FILE"; then
  echo "FAIL: :latest tag is forbidden" >&2
  exit 1
fi

if grep -qE '^[[:space:]]*ports:' "$COMPOSE_FILE"; then
  echo "FAIL: host ports are forbidden" >&2
  exit 1
fi

if grep -qE 'privileged:[[:space:]]*true' "$COMPOSE_FILE"; then
  echo "FAIL: privileged mode is forbidden" >&2
  exit 1
fi

if grep -qE 'docker\.sock' "$COMPOSE_FILE"; then
  echo "FAIL: mounting docker.sock is forbidden" >&2
  exit 1
fi

if grep -qE 'curl[[:space:]]+-k|insecure_skip_verify|ssl_insecure_skip_verify' "$COMPOSE_FILE"; then
  echo "FAIL: disabling TLS verification is forbidden" >&2
  exit 1
fi

for service in grafana gitea-db gitea nextcloud-db nextcloud; do
  if ! grep -qE "^[[:space:]]{2}${service}:" "$COMPOSE_FILE"; then
    echo "FAIL: missing service $service" >&2
    exit 1
  fi
done

# Ensure every referenced ${VAR} exists in .env.example
while IFS= read -r var_name; do
  if ! grep -qE "^${var_name}=" "$ENV_EXAMPLE"; then
    echo "FAIL: missing env var $var_name in $ENV_EXAMPLE" >&2
    exit 1
  fi
done < <(grep -oE '\$\{[A-Z0-9_]+\}' "$COMPOSE_FILE" | tr -d '${}' | sort -u)

echo "PASS: apps compose static checks valid and secure"
