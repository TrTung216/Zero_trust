#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

USERNAME="${1:?Usage: revoke-user.sh <username>}"
KC_USER="${KC_BOOTSTRAP_ADMIN_USERNAME:-kc-admin}"
KC_PASS="${KC_BOOTSTRAP_ADMIN_PASSWORD:-changeme-kc-admin}"
KCADM="docker exec keycloak /opt/keycloak/bin/kcadm.sh"

$KCADM config credentials --server http://localhost:8080 --realm master --user "$KC_USER" --password "$KC_PASS" >/dev/null
UID_KC=$($KCADM get users -r corp-internal -q "username=${USERNAME}" --fields id --format csv --noquotes | head -n1)
[ -n "$UID_KC" ] || { echo "User not found: $USERNAME" >&2; exit 1; }

$KCADM update "users/${UID_KC}" -r corp-internal -s enabled=false
$KCADM create "users/${UID_KC}/logout" -r corp-internal
echo "Revoked user $USERNAME ($UID_KC): disabled and logged out all sessions"
