#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
POLICY_FILE="$REPO_ROOT/remote-access/policies/acl-policies.json"

[ -f "$POLICY_FILE" ] || { echo "FAIL: missing $POLICY_FILE" >&2; exit 1; }

if command -v python3 >/dev/null 2>&1 && python3 -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python3"
elif command -v python >/dev/null 2>&1 && python -c "import sys" >/dev/null 2>&1; then
  PY_BIN="python"
else
  echo "FAIL: working python3 or python is required" >&2
  exit 1
fi

"$PY_BIN" - "$POLICY_FILE" <<'PYEOF'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    data = json.load(fh)

assert data["metadata"]["default_policy"] == "deny", "Default policy must be deny"
assert data["metadata"]["jwt_group_claim"] == "groups", "JWT group claim must be 'groups'"

groups = {g["name"]: g["kind"] for g in data["groups"]}
expected_user_groups = {"it-admins", "developers", "operations", "office", "interns"}
expected_target_groups = {"target-dev-server", "target-prod-server", "target-office-desktop"}

assert {k for k, v in groups.items() if v == "user"} == expected_user_groups, "User groups mismatch"
assert {k for k, v in groups.items() if v == "target"} == expected_target_groups, "Target groups mismatch"
assert "All" not in groups, "Group 'All' is forbidden"

# Expected matrix from docs/phan-quyen.md
expected_allowed = {
    ("it-admins", "target-dev-server", "tcp", "22"),
    ("it-admins", "target-prod-server", "tcp", "22"),
    ("it-admins", "target-office-desktop", "tcp", "3389"),
    ("developers", "target-dev-server", "tcp", "22"),
    ("operations", "target-prod-server", "tcp", "22"),
    ("office", "target-office-desktop", "tcp", "3389"),
}

actual_allowed = set()

for policy in data["policies"]:
    assert policy["enabled"] is True, f"Policy {policy['name']} must be enabled"
    for rule in policy["rules"]:
        assert rule["enabled"] is True
        assert rule["action"] == "accept"
        assert rule["bidirectional"] is False, f"Rule {rule['name']} must be unidirectional"
        assert "port_ranges" not in rule, f"Rule {rule['name']} should not mix ports and port_ranges"
        assert rule["protocol"] == "tcp", f"Rule {rule['name']} must restrict protocol to tcp"
        assert rule["ports"], f"Rule {rule['name']} must explicitly list allowed ports"

        for src in rule["sources"]:
            assert src in expected_user_groups, f"Forbidden/unknown source group: {src}"
            assert src != "interns", "interns must have NO SSH/RDP access"
            assert "All" not in src and "/" not in src, f"Broad source forbidden: {src}"

        for dst in rule["destinations"]:
            assert dst in expected_target_groups, f"Forbidden/unknown destination group: {dst}"
            assert "All" not in dst and "/" not in dst, f"Broad destination/CIDR forbidden: {dst}"

        for src in rule["sources"]:
            for dst in rule["destinations"]:
                for port in rule["ports"]:
                    actual_allowed.add((src, dst, rule["protocol"], str(port)))

missing = expected_allowed - actual_allowed
extra = actual_allowed - expected_allowed
assert not missing, f"Missing required ACL entries: {sorted(missing)}"
assert not extra, f"Unauthorized extra ACL entries: {sorted(extra)}"

print(f"PASS: ACL matrix verified ({len(actual_allowed)} allowed rules, default-deny enforced, interns blocked)")
PYEOF
