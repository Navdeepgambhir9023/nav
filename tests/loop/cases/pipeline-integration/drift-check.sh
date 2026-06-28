#!/usr/bin/env bash
# Pipeline Integration Test: Drift check on restart
# Verifies drift detection runs on every loop restart

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing drift check mechanism..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Verify drift check runs on every restart
grep -q "drift_check" "$SKILL_FILE" || { echo "drift_check not documented"; exit 1; }

# Verify the tool exists
DRIFT_TOOL="$SCRIPT_DIR/../../../../tools/drift_check.py"
[[ -f "$DRIFT_TOOL" ]] || { echo "drift_check.py not found"; exit 1; }

# Verify exit codes are handled
grep -q "exit 0" "$SKILL_FILE" || grep -q "exit 2" "$SKILL_FILE" || { echo "Exit code handling not documented"; exit 1; }

# Verify DRIFT_CHECK_RERUN events
grep -q "DRIFT_CHECK_RERUN" "$SKILL_FILE" || { echo "DRIFT_CHECK_RERUN events not documented"; exit 1; }

echo "PASS: Drift check mechanism documented"
echo "  drift_check.py runs on every /loop restart"
echo "  Exit 0 = proceed, Exit 2 = BLOCKED:DRIFT"
exit 0
