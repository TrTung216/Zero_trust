#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
REMOTE_DIR="$REPO_ROOT/remote-access"

sh_files=()
while IFS= read -r file; do
  sh_files+=("$file")
done < <(find "$REMOTE_DIR" -type f -name '*.sh' | sort)

[ "${#sh_files[@]}" -gt 0 ] || { echo "FAIL: no shell scripts found" >&2; exit 1; }

for f in "${sh_files[@]}"; do
  bash -n "$f"
  case "$f" in
    */tests/verify-*.sh) continue ;;
  esac
  if grep -vE '^[[:space:]]*#' "$f" | grep -qE 'curl[[:space:]]+-[a-zA-Z]*k|insecure_skip_verify|ssl_insecure_skip_verify'; then
    echo "FAIL: TLS verification bypass found in $f" >&2
    exit 1
  fi
done

for target in setup-dev-server.sh setup-prod-server.sh; do
  path="$REMOTE_DIR/targets/$target"
  grep -q 'PermitRootLogin no' "$path" || { echo "FAIL: $target missing PermitRootLogin no" >&2; exit 1; }
  grep -q 'ufw allow in on "\$NETBIRD_IFACE" to any port "\$SSH_PORT" proto tcp' "$path" || {
    echo "FAIL: $target does not restrict SSH to NetBird wt0 interface" >&2
    exit 1
  }
done

rdp_path="$REMOTE_DIR/targets/setup-office-desktop.sh"
grep -q 'ufw allow in on "\$NETBIRD_IFACE" to any port "\$RDP_PORT" proto tcp' "$rdp_path" || {
  echo "FAIL: setup-office-desktop.sh does not restrict RDP to NetBird wt0 interface" >&2
  exit 1
}

echo "PASS: ${#sh_files[@]} shell scripts syntax-checked and target hardening verified"
