#!/usr/bin/env bash
set -euo pipefail

# Provision Ubuntu Server 24.04 LTS target host: prod-server (SSH TCP 22 via NetBird wt0 only).
# Usage:
#   sudo bash remote-access/targets/setup-prod-server.sh [--enable-ufw]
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
TARGET_HOSTNAME="prod-server"
NETBIRD_IFACE="wt0"
SSH_PORT="22"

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
  apt-get install -y --no-install-recommends ca-certificates curl gnupg openssh-server ufw
}

configure_ssh() {
  install -d -m 0755 /etc/ssh/sshd_config.d
  cat >/etc/ssh/sshd_config.d/90-zero-trust.conf <<'EOF'
# Zero Trust SSH hardening for prod-server
PermitRootLogin no
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 20
X11Forwarding no
AllowTcpForwarding no
AllowAgentForwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
LogLevel VERBOSE
EOF

  sshd -t
  systemctl enable --now ssh
  systemctl reload ssh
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
  # Allow SSH strictly over NetBird WireGuard interface (wt0)
  ufw allow in on "$NETBIRD_IFACE" to any port "$SSH_PORT" proto tcp comment "Zero Trust SSH via NetBird"

  if [ "$ENABLE_UFW" = "true" ]; then
    ufw --force enable
    ufw status verbose
  else
    echo "NOTE: UFW rules prepared for ${NETBIRD_IFACE} TCP ${SSH_PORT} but not enabled yet."
    echo "      Enroll NetBird first, verify wt0 is up, then run: sudo ufw enable"
  fi
}

enroll_netbird() {
  if [ -n "$NETBIRD_SETUP_KEY" ]; then
    netbird up --management-url "$NETBIRD_MANAGEMENT_URL" --setup-key "$NETBIRD_SETUP_KEY" --hostname "$TARGET_HOSTNAME"
  else
    echo "NOTE: NETBIRD_SETUP_KEY not provided. Run manually with setup key assigned to group 'target-prod-server':"
    echo "      sudo netbird up --management-url ${NETBIRD_MANAGEMENT_URL} --setup-key <SETUP_KEY> --hostname ${TARGET_HOSTNAME}"
  fi
}

install_root_ca
install_packages
configure_ssh
install_netbird
configure_firewall
enroll_netbird

echo "PASS: ${TARGET_HOSTNAME} setup completed"
