#!/usr/bin/env bash
set -euo pipefail

# Provision Ubuntu Desktop 24.04 LTS target host: office-desktop (RDP TCP 3389 via NetBird wt0 only).
# Usage:
#   sudo bash remote-access/targets/setup-office-desktop.sh [--enable-ufw]
# Optional environment variables:
#   NETBIRD_MANAGEMENT_URL  (default: https://netbird.corp.internal)
#   NETBIRD_VERSION         (default: 0.61.2)
#   NETBIRD_SETUP_KEY       (if set, enrolls peer automatically)
#   CORP_ROOT_CA_FILE       (path to step-ca root_ca.crt to trust)

ENABLE_UFW="false"
for arg in "$@"; do
  if [ "$arg" = "--enable-ufw" ]; then
    ENABLE_UFW="true"
  fi
done

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo "FAIL: run this script with sudo/root" >&2
  exit 1
fi

NETBIRD_MANAGEMENT_URL="${NETBIRD_MANAGEMENT_URL:-https://netbird.corp.internal}"
NETBIRD_VERSION="${NETBIRD_VERSION:-0.61.2}"
NETBIRD_SETUP_KEY="${NETBIRD_SETUP_KEY:-}"
CORP_ROOT_CA_FILE="${CORP_ROOT_CA_FILE:-}"
TARGET_HOSTNAME="office-desktop"
NETBIRD_IFACE="wt0"
RDP_PORT="3389"

install_root_ca() {
  if [ -n "$CORP_ROOT_CA_FILE" ]; then
    if [ ! -f "$CORP_ROOT_CA_FILE" ]; then
      echo "FAIL: Root CA file not found: $CORP_ROOT_CA_FILE" >&2
      exit 1
    fi
    install -m 0644 "$CORP_ROOT_CA_FILE" /usr/local/share/ca-certificates/corp-internal-root-ca.crt
    update-ca-certificates
  else
    echo "NOTE: CORP_ROOT_CA_FILE not set; ensure step-ca Root CA is trusted before netbird up."
  fi
}

install_packages() {
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y --no-install-recommends ca-certificates curl gnupg xrdp ufw
}

configure_xrdp() {
  adduser xrdp ssl-cert >/dev/null 2>&1 || true
  systemctl enable --now xrdp
}

install_netbird() {
  if ! command -v netbird >/dev/null 2>&1; then
    install -d -m 0755 /etc/apt/keyrings
    curl -fsSL https://pkgs.netbird.io/debian/public.key | gpg --dearmor --yes -o /etc/apt/keyrings/netbird.gpg
    echo "deb [signed-by=/etc/apt/keyrings/netbird.gpg] https://pkgs.netbird.io/debian stable main" \
      >/etc/apt/sources.list.d/netbird.list
    apt-get update
    apt-get install -y "netbird=${NETBIRD_VERSION}*"
  fi
  systemctl enable --now netbird
}

configure_firewall() {
  ufw --force reset
  ufw default deny incoming
  ufw default allow outgoing
  # Allow RDP strictly over NetBird WireGuard interface (wt0)
  ufw allow in on "$NETBIRD_IFACE" to any port "$RDP_PORT" proto tcp comment "Zero Trust RDP via NetBird"

  if [ "$ENABLE_UFW" = "true" ]; then
    ufw --force enable
    ufw status verbose
  else
    echo "NOTE: UFW rules prepared for ${NETBIRD_IFACE} TCP ${RDP_PORT} but not enabled yet."
    echo "      Enroll NetBird first, verify wt0 is up, then run: sudo ufw enable"
  fi
}

enroll_netbird() {
  if [ -n "$NETBIRD_SETUP_KEY" ]; then
    netbird up --management-url "$NETBIRD_MANAGEMENT_URL" --setup-key "$NETBIRD_SETUP_KEY" --hostname "$TARGET_HOSTNAME"
  else
    echo "NOTE: NETBIRD_SETUP_KEY not provided. Run manually with setup key assigned to group 'target-office-desktop':"
    echo "      sudo netbird up --management-url ${NETBIRD_MANAGEMENT_URL} --setup-key <SETUP_KEY> --hostname ${TARGET_HOSTNAME}"
  fi
}

install_root_ca
install_packages
configure_xrdp
install_netbird
configure_firewall
enroll_netbird

echo "PASS: ${TARGET_HOSTNAME} setup completed"
