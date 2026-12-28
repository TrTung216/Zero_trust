#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="${1:-identity/.env.example}"
TEMPLATE="identity/keycloak/realm-template.json"
OUT_DIR="identity/data/import"
OUT_FILE="$OUT_DIR/realm-corp-internal.json"

if [ ! -f "$ENV_FILE" ]; then
  echo "Missing env file: $ENV_FILE" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
set -a
# shellcheck disable=SC1090
source <(tr -d '\r' < "$ENV_FILE")
set +a

VARS='${LDAP_READONLY_USER_PASSWORD} ${OAUTH2_PROXY_CLIENT_SECRET} ${GRAFANA_CLIENT_SECRET} ${GITEA_CLIENT_SECRET} ${NEXTCLOUD_CLIENT_SECRET} ${NETBIRD_CLIENT_SECRET}'
envsubst "$VARS" < "$TEMPLATE" > "$OUT_FILE"
echo "Rendered $OUT_FILE"
