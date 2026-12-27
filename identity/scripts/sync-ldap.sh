#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

KC_USER="${KC_BOOTSTRAP_ADMIN_USERNAME:-kc-admin}"
KC_PASS="${KC_BOOTSTRAP_ADMIN_PASSWORD:-changeme-kc-admin}"
KCADM="docker exec keycloak /opt/keycloak/bin/kcadm.sh"

$KCADM config credentials --server http://localhost:8080 --realm master --user "$KC_USER" --password "$KC_PASS" >/dev/null
PROVIDER_ID=$($KCADM get components -r corp-internal -q name=openldap --fields id --format csv --noquotes | head -n1)
[ -n "$PROVIDER_ID" ] || { echo "FAIL: openldap UserStorageProvider not found" >&2; exit 1; }

$KCADM create "user-storage/${PROVIDER_ID}/sync?action=triggerFullSync" -r corp-internal
