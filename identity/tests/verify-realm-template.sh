#!/usr/bin/env bash
set -euo pipefail

TEMPLATE="identity/keycloak/realm-template.json"
[ -f "$TEMPLATE" ]

PY=""
for cand in python3 python /c/Python314/python; do
  if command -v "$cand" >/dev/null 2>&1 && "$cand" -c "import json" >/dev/null 2>&1; then
    PY="$cand"
    break
  fi
done
[ -n "$PY" ] || { echo "FAIL: python not found" >&2; exit 1; }
"$PY" - "$TEMPLATE" <<'PY'
import json, sys

with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)

def walk(obj):
    if isinstance(obj, dict):
        for k, v in obj.items():
            if k in ("secret", "bindCredential"):
                vals = v if isinstance(v, list) else [v]
                for item in vals:
                    if isinstance(item, str) and not item.startswith("${"):
                        sys.exit(f"FAIL: hardcoded {k} found")
            yield from walk(v)
    elif isinstance(obj, list):
        for item in obj:
            yield from walk(item)

list(walk(data))

for c in data.get("clients", []):
    for uri in c.get("redirectUris", []):
        if "*" in uri:
            sys.exit(f"FAIL: wildcard redirectUri in {c.get('clientId')}: {uri}")

client_ids = {c["clientId"] for c in data.get("clients", [])}
for req in ("oauth2-proxy", "grafana", "gitea", "nextcloud", "netbird"):
    if req not in client_ids:
        sys.exit(f"FAIL: missing client {req}")

role_names = {r["name"] for r in data.get("roles", {}).get("realm", [])}
for req in ("it-admin", "developer", "operator", "office-staff", "intern"):
    if req not in role_names:
        sys.exit(f"FAIL: missing role {req}")
PY

echo "PASS: realm-template.json valid, secret-free, no wildcards, 5 clients & 5 roles present"
