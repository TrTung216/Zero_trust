#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash "$SCRIPT_DIR/verify-compose.sh"
bash "$SCRIPT_DIR/verify-management-template.sh"
bash "$SCRIPT_DIR/verify-acl.sh"
bash "$SCRIPT_DIR/verify-target-scripts.sh"

echo "PASS: all remote-access automated checks passed"
