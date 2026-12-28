#!/usr/bin/env bash
set -euo pipefail

# Idempotently apply NetBird groups and least-privilege ACL policies from acl-policies.json.
# Uses strict TLS verification (never passes curl -k).
# Usage:
#   bash remote-access/scripts/apply-acl.sh [--dry-run] [env_file]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REMOTE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
POLICY_FILE="$REMOTE_DIR/policies/acl-policies.json"

DRY_RUN="false"
ENV_FILE="$REMOTE_DIR/.env"

for arg in "$@"; do
  if [ "$arg" = "--dry-run" ]; then
    DRY_RUN="true"
  else
    ENV_FILE="$arg"
  fi
done

if [ ! -f "$POLICY_FILE" ]; then
  echo "FAIL: missing policy file $POLICY_FILE" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "FAIL: jq is required" >&2
  exit 1
fi

if [ "$DRY_RUN" = "true" ]; then
  echo "=== DRY RUN: NetBird ACL plan from $POLICY_FILE ==="
  jq -r '.groups[] | "GROUP  \(.kind)\t\(.name)"' "$POLICY_FILE"
  jq -r '.policies[] | .name as $p | .rules[] | "POLICY \($p): \(.sources | join(",")) -> \(.destinations | join(",")) (\(.protocol) \(.ports | join(",")))"' "$POLICY_FILE"
  exit 0
fi

if [ ! -f "$ENV_FILE" ]; then
  echo "FAIL: missing env file $ENV_FILE" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

: "${NETBIRD_MGMT_API_ENDPOINT:?NETBIRD_MGMT_API_ENDPOINT is required}"
: "${NETBIRD_ADMIN_API_TOKEN:?NETBIRD_ADMIN_API_TOKEN is required}"

if [[ "$NETBIRD_ADMIN_API_TOKEN" == changeme-* ]]; then
  echo "FAIL: NETBIRD_ADMIN_API_TOKEN still uses placeholder value" >&2
  exit 1
fi

API_BASE="${NETBIRD_MGMT_API_ENDPOINT%/}/api"
AUTH_HEADER="Authorization: Token ${NETBIRD_ADMIN_API_TOKEN}"

api_get() {
  local path="$1"
  curl -fsS -H "$AUTH_HEADER" -H "Accept: application/json" "${API_BASE}${path}"
}

api_post() {
  local path="$1"
  local body="$2"
  curl -fsS -X POST -H "$AUTH_HEADER" -H "Content-Type: application/json" -d "$body" "${API_BASE}${path}"
}

api_put() {
  local path="$1"
  local body="$2"
  curl -fsS -X PUT -H "$AUTH_HEADER" -H "Content-Type: application/json" -d "$body" "${API_BASE}${path}"
}

ensure_groups() {
  local existing_json
  existing_json="$(api_get "/groups")"

  while IFS= read -r group_name; do
    local group_id
    group_id="$(echo "$existing_json" | jq -r --arg name "$group_name" '.[] | select(.name == $name) | .id' | head -n1)"
    if [ -z "$group_id" ]; then
      echo "Creating group: $group_name"
      api_post "/groups" "$(jq -n --arg name "$group_name" '{name: $name, peers: []}')" >/dev/null
    else
      echo "Group exists: $group_name ($group_id)"
    fi
  done < <(jq -r '.groups[].name' "$POLICY_FILE")
}

disable_default_policy() {
  local policies_json
  policies_json="$(api_get "/policies")"
  local default_id
  default_id="$(echo "$policies_json" | jq -r '.[] | select(.name == "Default") | .id' | head -n1)"

  if [ -n "$default_id" ]; then
    local is_enabled
    is_enabled="$(echo "$policies_json" | jq -r --arg id "$default_id" '.[] | select(.id == $id) | .enabled')"
    if [ "$is_enabled" = "true" ]; then
      echo "Disabling built-in Default (All -> All) policy: $default_id"
      local updated_body
      updated_body="$(echo "$policies_json" | jq --arg id "$default_id" '.[] | select(.id == $id) | .enabled = false | (.rules[]?.enabled = false)')"
      api_put "/policies/${default_id}" "$updated_body" >/dev/null
    fi
  fi
}

apply_policies() {
  local groups_json
  groups_json="$(api_get "/groups")"
  local existing_policies
  existing_policies="$(api_get "/policies")"

  local group_map
  group_map="$(echo "$groups_json" | jq 'reduce .[] as $g ({}; .[$g.name] = $g.id)')"

  while IFS= read -r policy_json; do
    local policy_name
    policy_name="$(echo "$policy_json" | jq -r '.name')"

    local payload
    payload="$(echo "$policy_json" | jq --argjson gm "$group_map" '
      .rules |= map(
        .sources |= map($gm[.] // error("Missing source group ID for " + .)) |
        .destinations |= map($gm[.] // error("Missing destination group ID for " + .))
      )
    ')"

    local existing_id
    existing_id="$(echo "$existing_policies" | jq -r --arg name "$policy_name" '.[] | select(.name == $name) | .id' | head -n1)"

    if [ -z "$existing_id" ]; then
      echo "Creating policy: $policy_name"
      api_post "/policies" "$payload" >/dev/null
    else
      echo "Updating policy: $policy_name ($existing_id)"
      api_put "/policies/${existing_id}" "$payload" >/dev/null
    fi
  done < <(jq -c '.policies[]' "$POLICY_FILE")
}

ensure_groups
disable_default_policy
apply_policies

echo "PASS: NetBird groups and least-privilege ACL policies applied"
