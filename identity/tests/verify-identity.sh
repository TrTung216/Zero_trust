#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash "$DIR/verify-compose.sh"
bash "$DIR/verify-ldap.sh"
bash "$DIR/verify-realm-template.sh"
bash "$DIR/verify-ldap-sync.sh"
bash "$DIR/verify-mfa-config.sh"
bash "$DIR/verify-policies-and-logs.sh"

echo "ALL IDENTITY CHECKS PASSED"
