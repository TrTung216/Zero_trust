#!/usr/bin/env bash
set -euo pipefail

# Render remote-access/data/management.json from management-template.json and a local .env file.
# Usage:
#   bash remote-access/scripts/render-management.sh [env_file] [output_file] [--allow-example]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REMOTE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATE_FILE="$REMOTE_DIR/netbird/management-template.json"

ENV_FILE="$REMOTE_DIR/.env"
OUTPUT_FILE="$REMOTE_DIR/data/management.json"
ALLOW_EXAMPLE="false"
positional=()

for arg in "$@"; do
  if [ "$arg" = "--allow-example" ]; then
    ALLOW_EXAMPLE="true"
  else
    positional+=("$arg")
  fi
done

if [ "${#positional[@]}" -ge 1 ]; then
  ENV_FILE="${positional[0]}"
fi
if [ "${#positional[@]}" -ge 2 ]; then
  OUTPUT_FILE="${positional[1]}"
fi

if [ ! -f "$TEMPLATE_FILE" ]; then
  echo "FAIL: missing template $TEMPLATE_FILE" >&2
  exit 1
fi

if [ ! -f "$ENV_FILE" ]; then
  echo "FAIL: missing env file $ENV_FILE (copy remote-access/.env.example to remote-access/.env)" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

required_vars=(
  NETBIRD_DOMAIN
  NETBIRD_RELAY_ENDPOINT
  NETBIRD_RELAY_AUTH_SECRET
  NETBIRD_SIGNAL_PROTOCOL
  NETBIRD_DATASTORE_ENC_KEY
  NETBIRD_STORE_CONFIG_ENGINE
  NETBIRD_MGMT_API_PORT
  NETBIRD_AUTH_AUTHORITY
  NETBIRD_AUTH_AUDIENCE
  NETBIRD_AUTH_JWT_CERTS
  NETBIRD_AUTH_USER_ID_CLAIM
  NETBIRD_AUTH_OIDC_CONFIGURATION_ENDPOINT
  NETBIRD_AUTH_TOKEN_ENDPOINT
  NETBIRD_AUTH_AUTHORIZATION_ENDPOINT
  NETBIRD_AUTH_CLIENT_ID
  NETBIRD_AUTH_SUPPORTED_SCOPES
  NETBIRD_AUTH_PKCE_REDIRECT_URL
)

for var_name in "${required_vars[@]}"; do
  if [ -z "${!var_name:-}" ]; then
    echo "FAIL: required variable $var_name is empty in $ENV_FILE" >&2
    exit 1
  fi
done

# Optional secret defaults to empty string when Keycloak netbird client is publicClient: true
: "${NETBIRD_AUTH_CLIENT_SECRET:=}"

if [ "$ALLOW_EXAMPLE" != "true" ]; then
  for secret_var in NETBIRD_DATASTORE_ENC_KEY NETBIRD_RELAY_AUTH_SECRET; do
    if [[ "${!secret_var}" == changeme-* ]]; then
      echo "FAIL: $secret_var still uses placeholder value; generate real secret in $ENV_FILE" >&2
      exit 1
    fi
  done
fi

mkdir -p "$(dirname "$OUTPUT_FILE")"

# Render using Python (safe escaping for JSON strings and no dependency on gettext/envsubst).
# Fallback to envsubst if python3/python is unavailable.
PY_BIN=""
if command -v python3 >/dev/null 2>&1 && python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif command -v python >/dev/null 2>&1 && python -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python"
fi

if [ -n "$PY_BIN" ]; then
  "$PY_BIN" - "$TEMPLATE_FILE" "$OUTPUT_FILE" <<'PYEOF'
import json
import os
import re
import sys

template_path, output_path = sys.argv[1], sys.argv[2]
with open(template_path, "r", encoding="utf-8") as fh:
    content = fh.read()

pattern = re.compile(r"\$\{([A-Z0-9_]+)\}")

def replace_var(match):
    key = match.group(1)
    if key not in os.environ:
        raise KeyError(f"Missing environment variable: {key}")
    # Strip surrounding quotes when JSON template already wraps placeholder in quotes
    val = os.environ[key]
    return json.dumps(val)[1:-1]

rendered = pattern.sub(replace_var, content)
parsed = json.loads(rendered)

with open(output_path, "w", encoding="utf-8", newline="\n") as fh:
    json.dump(parsed, fh, indent=2)
    fh.write("\n")
PYEOF
elif command -v envsubst >/dev/null 2>&1; then
  envsubst < "$TEMPLATE_FILE" > "$OUTPUT_FILE"
else
  echo "FAIL: neither python3/python nor envsubst is installed" >&2
  exit 1
fi

chmod 600 "$OUTPUT_FILE" 2>/dev/null || true
echo "PASS: rendered $OUTPUT_FILE"
