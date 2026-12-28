#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

TEMPLATE_FILE="$REPO_ROOT/remote-access/netbird/management-template.json"
ENV_EXAMPLE="$REPO_ROOT/remote-access/.env.example"
RENDER_SCRIPT="$REPO_ROOT/remote-access/scripts/render-management.sh"

[ -f "$TEMPLATE_FILE" ] || { echo "FAIL: missing $TEMPLATE_FILE" >&2; exit 1; }
[ -f "$ENV_EXAMPLE" ] || { echo "FAIL: missing $ENV_EXAMPLE" >&2; exit 1; }
[ -f "$RENDER_SCRIPT" ] || { echo "FAIL: missing $RENDER_SCRIPT" >&2; exit 1; }

TMP_OUT="$(mktemp)"
trap 'rm -f "$TMP_OUT"' EXIT

bash "$RENDER_SCRIPT" "$ENV_EXAMPLE" "$TMP_OUT" --allow-example >/dev/null

if command -v python3 >/dev/null 2>&1 && python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif command -v python >/dev/null 2>&1 && python -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "FAIL: working python3 or python is required" >&2
  exit 1
fi

"$PY_BIN" - "$TEMPLATE_FILE" "$TMP_OUT" <<'PYEOF'
import json
import sys

template_path, rendered_path = sys.argv[1], sys.argv[2]

with open(template_path, "r", encoding="utf-8") as fh:
    raw_tpl = fh.read()
    tpl = json.loads(raw_tpl)

with open(rendered_path, "r", encoding="utf-8") as fh:
    cfg = json.load(fh)

# 1. Template must not contain hardcoded secrets
assert tpl["DataStoreEncryptionKey"] == "${NETBIRD_DATASTORE_ENC_KEY}", "DataStoreEncryptionKey must be placeholder"
assert tpl["Relay"]["Secret"] == "${NETBIRD_RELAY_AUTH_SECRET}", "Relay.Secret must be placeholder"
assert tpl["IdpManagerConfig"]["ClientConfig"]["ClientSecret"] == "${NETBIRD_AUTH_CLIENT_SECRET}", "IdpManagerConfig ClientSecret must be placeholder"
assert tpl["PKCEAuthorizationFlow"]["ProviderConfig"]["ClientSecret"] == "${NETBIRD_AUTH_CLIENT_SECRET}", "PKCE ClientSecret must be placeholder"

# 2. Zero Trust default-deny
assert cfg["DisableDefaultPolicy"] is True, "DisableDefaultPolicy must be true"

# 3. Exact OIDC contract matching identity/keycloak/clients-contract.md
http_cfg = cfg["HttpConfig"]
assert http_cfg["AuthIssuer"] == "https://auth.corp.internal/realms/corp-internal", f"Unexpected AuthIssuer: {http_cfg['AuthIssuer']}"
assert http_cfg["AuthAudience"] == "netbird", f"Unexpected AuthAudience: {http_cfg['AuthAudience']}"
assert http_cfg["OIDCConfigEndpoint"] == "https://auth.corp.internal/realms/corp-internal/.well-known/openid-configuration"
assert http_cfg["AuthKeysLocation"] == "https://auth.corp.internal/realms/corp-internal/protocol/openid-connect/certs"
assert http_cfg["IdpSignKeyRefreshEnabled"] is True

pkce = cfg["PKCEAuthorizationFlow"]["ProviderConfig"]
assert pkce["ClientID"] == "netbird"
assert pkce["Audience"] == "netbird"
assert pkce["UseIDToken"] is True, "UseIDToken must be true so Keycloak groups claim is parsed"
assert "groups" in pkce["Scope"].split(), "groups scope must be requested"
assert pkce["RedirectURLs"] == ["http://localhost:53000"], f"Unexpected PKCE redirect URLs: {pkce['RedirectURLs']}"
for uri in pkce["RedirectURLs"]:
    assert "*" not in uri, f"Wildcard redirect URI forbidden: {uri}"

# 4. No unresolved placeholders in rendered config
rendered_text = json.dumps(cfg)
assert "${" not in rendered_text, "Unresolved placeholder left in rendered management.json"

print("PASS: management-template.json matches Zero Trust and OIDC contract")
PYEOF
