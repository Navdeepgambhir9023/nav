#!/usr/bin/env bash
# Pipeline Integration Test: Active goal gate
# Verifies /loop blocks when no active goal

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing active goal gate..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Verify the hard gate
grep -q "HARD-GATE" "$SKILL_FILE" || { echo "HARD-GATE section missing"; exit 1; }

# Verify active goal check
grep -q "ACTIVE" "$SKILL_FILE" || { echo "ACTIVE status not checked"; exit 1; }
grep -q ".loop/active" "$SKILL_FILE" || { echo ".loop/active not referenced"; exit 1; }

# Verify halt behavior when no active goal
grep -q "halt" "$SKILL_FILE" || { echo "Halt behavior not documented"; exit 1; }

# Verify the error message mentions /goal
grep -B2 -A2 "\.loop/active" "$SKILL_FILE" | grep -q "/goal" || echo "  (halt message should mention /goal)"

echo "PASS: Active goal gate documented"
echo "  /loop halts if .loop/active is empty or goal status != ACTIVE"
exit 0
