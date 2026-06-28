#!/usr/bin/env bash
# Pipeline Integration Test: Full goal lifecycle
# Verifies the complete ACTIVE → CLOSED cycle is documented

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing full goal lifecycle..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Verify terminal state is CLOSED
grep -q "CLOSED" "$SKILL_FILE" || { echo "CLOSED not documented"; exit 1; }
grep -q "The terminal state is.*CLOSED" "$SKILL_FILE" || { echo "CLOSED as terminal not documented"; exit 1; }

# Verify non-terminal states
grep -q "BLOCKED" "$SKILL_FILE" || { echo "BLOCKED not documented"; exit 1; }
grep -q "ESCALATED" "$SKILL_FILE" || { echo "ESCALATED not documented"; exit 1; }
grep -q "CANCELLED" "$SKILL_FILE" || { echo "CANCELLED not documented"; exit 1; }

# Verify the flow diagram exists
grep -q "digraph nav_engine" "$SKILL_FILE" || { echo "Flow diagram not found"; exit 1; }

# Verify all pipeline steps are in the diagram
DIAGRAM_STEPS=(
    "Load state"
    "Analyze waves"
    "Dispatch wave"
    "Review each task"
    "Mechanical Verification"
    "Call.*verify"
    "Persist state"
)

for step in "${DIAGRAM_STEPS[@]}"; do
    if grep -q "$step" "$SKILL_FILE"; then
        echo "  ✓ $step"
    else
        echo "  ✗ $step MISSING"
        exit 1
    fi
done

echo "PASS: Full goal lifecycle documented"
echo "  ACTIVE → waves → mechanical → /verify → CLOSED"
exit 0
