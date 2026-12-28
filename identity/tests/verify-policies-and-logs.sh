#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

KC_USER="${KC_BOOTSTRAP_ADMIN_USERNAME:-kc-admin}"
KC_PASS="${KC_BOOTSTRAP_ADMIN_PASSWORD:-changeme-kc-admin}"
KCADM="docker exec keycloak /opt/keycloak/bin/kcadm.sh"

$KCADM config credentials --server http://localhost:8080 --realm master --user "$KC_USER" --password "$KC_PASS" >/dev/null

realm_pol=$($KCADM get realms/corp-internal --fields ssoSessionIdleTimeout,ssoSessionMaxLifespan,accessTokenLifespan,bruteForceProtected,failureFactor,maxFailureWaitSeconds,eventsEnabled,adminEventsEnabled --format csv --noquotes)
echo "$realm_pol" | grep -q "1800,28800,300,true,5,900,true,true" || {
  echo "FAIL: realm policies mismatch: $realm_pol" >&2
  exit 1
}

# Verify JSON logging on stdout
docker logs --tail 20 keycloak | grep -q '"loggerName"' || {
  echo "FAIL: keycloak logs are not JSON formatted" >&2
  exit 1
}

# Verify revoke-user.sh disables intern01 and leaves 0 sessions, then restore for clean state
bash identity/scripts/revoke-user.sh intern01 >/dev/null
UID_INTERN=$($KCADM get users -r corp-internal -q "username=intern01" --fields id --format csv --noquotes | head -n1)
enabled_val=$($KCADM get "users/${UID_INTERN}" -r corp-internal --fields enabled --format csv --noquotes)
[ "$enabled_val" = "false" ] || { echo "FAIL: intern01 not disabled" >&2; exit 1; }
sessions=$($KCADM get "users/${UID_INTERN}/sessions" -r corp-internal)
[ "$sessions" = "[ ]" ] || [ "$sessions" = "[]" ] || { echo "FAIL: intern01 still has sessions: $sessions" >&2; exit 1; }
$KCADM update "users/${UID_INTERN}" -r corp-internal -s enabled=true

echo "PASS: session/brute-force policies, JSON logs, and revoke-user.sh verified"
