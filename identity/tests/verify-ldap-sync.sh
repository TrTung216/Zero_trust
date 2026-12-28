#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

KC_USER="${KC_BOOTSTRAP_ADMIN_USERNAME:-kc-admin}"
KC_PASS="${KC_BOOTSTRAP_ADMIN_PASSWORD:-changeme-kc-admin}"
KCADM="docker exec keycloak /opt/keycloak/bin/kcadm.sh"

$KCADM config credentials --server http://localhost:8080 --realm master --user "$KC_USER" --password "$KC_PASS" >/dev/null

users_csv=$($KCADM get users -r corp-internal --fields username,federationLink --format csv --noquotes)
for u in admin01 dev01 ops01 office01 intern01; do
  if ! grep -qE "^${u},.+" <<<"$users_csv"; then
    echo "FAIL: user $u not synced from OpenLDAP" >&2
    exit 1
  fi
done

# Verify each user's effective realm role matches docs/phan-quyen.md
check_role() {
  local user="$1" expected_role="$2"
  local uid roles
  uid=$($KCADM get users -r corp-internal -q "username=${user}" --fields id --format csv --noquotes | head -n1)
  roles=$($KCADM get-roles -r corp-internal --uid "$uid" --effective --fields name --format csv --noquotes)
  if ! grep -qx "$expected_role" <<<"$roles"; then
    echo "FAIL: $user missing role $expected_role (got: $roles)" >&2
    exit 1
  fi
}

check_role admin01 it-admin
check_role dev01 developer
check_role ops01 operator
check_role office01 office-staff
check_role intern01 intern

echo "PASS: all 5 LDAP users synced and mapped to expected Keycloak roles"
