#!/usr/bin/env bash
set -euo pipefail

COMPOSE_FILE="identity/compose.identity.yml"
DEV_FILE="identity/compose.dev.yml"

[ -f "$COMPOSE_FILE" ]
[ -f "$DEV_FILE" ]
[ -f "identity/.env.example" ]

docker compose -f "$COMPOSE_FILE" -f "$DEV_FILE" --env-file identity/.env.example config --quiet

if grep -qE 'image:.*:latest' "$COMPOSE_FILE"; then
  echo "FAIL: :latest tag is forbidden" >&2
  exit 1
fi
if grep -qE '^[[:space:]]*ports:' "$COMPOSE_FILE"; then
  echo "FAIL: host ports are forbidden" >&2
  exit 1
fi

echo "PASS: compose config valid and secure"
