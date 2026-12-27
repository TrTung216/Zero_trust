#!/usr/bin/env bash
set -euo pipefail

LDAP_PASS="${LDAP_ADMIN_PASSWORD:-changeme-ldap-admin}"
EXPECTED_USERS=(admin01 dev01 ops01 office01 intern01)
EXPECTED_GROUPS=(it-admins developers operations office interns)

users_out=$(docker exec openldap ldapsearch -x -H ldap://localhost:389 \
  -D "cn=admin,dc=corp,dc=internal" -w "$LDAP_PASS" \
  -b "ou=users,dc=corp,dc=internal" "(objectClass=inetOrgPerson)" uid)

for u in "${EXPECTED_USERS[@]}"; do
  if ! grep -qE "^uid: ${u}$" <<<"$users_out"; then
    echo "FAIL: missing LDAP user $u" >&2
    exit 1
  fi
done

groups_out=$(docker exec openldap ldapsearch -x -H ldap://localhost:389 \
  -D "cn=admin,dc=corp,dc=internal" -w "$LDAP_PASS" \
  -b "ou=groups,dc=corp,dc=internal" "(objectClass=groupOfNames)" cn member)

for g in "${EXPECTED_GROUPS[@]}"; do
  if ! grep -qE "^cn: ${g}$" <<<"$groups_out"; then
    echo "FAIL: missing LDAP groupOfNames $g" >&2
    exit 1
  fi
done
if ! grep -qE "^member: uid=.*,ou=users,dc=corp,dc=internal$" <<<"$groups_out"; then
  echo "FAIL: groupOfNames missing member attribute" >&2
  exit 1
fi

echo "PASS: OpenLDAP has all 5 users and 5 groupOfNames"
