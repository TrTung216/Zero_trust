#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

KC_USER="${KC_BOOTSTRAP_ADMIN_USERNAME:-kc-admin}"
KC_PASS="${KC_BOOTSTRAP_ADMIN_PASSWORD:-changeme-kc-admin}"
KCADM="docker exec keycloak /opt/keycloak/bin/kcadm.sh"

$KCADM config credentials --server http://localhost:8080 --realm master --user "$KC_USER" --password "$KC_PASS" >/dev/null

realm_cfg=$($KCADM get realms/corp-internal --fields browserFlow,webAuthnPolicyRpId,webAuthnPolicyRpEntityName --format csv --noquotes)
grep -q "browser-zero-trust-mfa" <<<"$realm_cfg"
grep -q "corp.internal" <<<"$realm_cfg"

execs=$($KCADM get authentication/flows/browser-zero-trust-mfa/executions -r corp-internal --fields providerId,displayName,requirement --format csv --noquotes)
grep -q "webauthn-authenticator,.*,REQUIRED" <<<"$execs"
grep -q "auth-otp-form,.*,REQUIRED" <<<"$execs"

echo "PASS: MFA flow browser-zero-trust-mfa enforces WebAuthn (it-admin) and TOTP"
