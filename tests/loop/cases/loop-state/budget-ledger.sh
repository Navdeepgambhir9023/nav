#!/usr/bin/env bash
# Loop State Test: Budget ledger tracking
# Verifies token/loop/retry budget tracking

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing budget ledger..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Budget types
BUDGET_TYPES=(
    "tokens"
    "loops"
    "retries_per_task"
)

for budget in "${BUDGET_TYPES[@]}"; do
    if grep -q "$budget" "$SKILL_FILE"; then
        echo "  ✓ $budget"
    else
        echo "  ✗ $budget not documented"
        exit 1
    fi
done

# Verify exhaustion handling
grep -q "exhaust" "$SKILL_FILE" || { echo "Exhaustion not documented"; exit 1; }
grep -q "ESCALATED" "$SKILL_FILE" || { echo "ESCALATED not documented"; exit 1; }
grep -q "never auto-complete" "$SKILL_FILE" || { echo "Never auto-complete not documented"; exit 1; }

echo "PASS: Budget ledger documented with exhaustion handling"
echo "  Budget exhaustion → ESCALATED (never auto-complete)"
exit 0
