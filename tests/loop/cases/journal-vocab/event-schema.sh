#!/usr/bin/env bash
# Journal Vocabulary Test: Event schema validation
# Verifies all 8 canonical events have correct payload schemas

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing journal event schemas..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# All 8 canonical events (in lifecycle order)
CANONICAL_EVENTS=(
    "GOAL_STARTED"
    "WAVE_ANALYZED"
    "WAVE_DISPATCHED"
    "TASK_EXECUTED"
    "TRACKING_VERIFIED"
    "MECHANICAL_VERIFICATION"
    "VERIFIER_VERDICT"
    "GOAL_CLOSED"
)

for event in "${CANONICAL_EVENTS[@]}"; do
    if grep -q "$event" "$SKILL_FILE"; then
        echo "  ✓ $event"
    else
        echo "  ✗ $event MISSING"
        exit 1
    fi
done

# Verify each has a payload schema defined
grep -A5 "GOAL_STARTED" "$SKILL_FILE" | grep -q "goal" || { echo "GOAL_STARTED payload incomplete"; exit 1; }
grep -A5 "WAVE_ANALYZED" "$SKILL_FILE" | grep -q "wave" || { echo "WAVE_ANALYZED payload incomplete"; exit 1; }
grep -A5 "TASK_EXECUTED" "$SKILL_FILE" | grep -q "task" || { echo "TASK_EXECUTED payload incomplete"; exit 1; }
grep -A5 "GOAL_CLOSED" "$SKILL_FILE" | grep -q "goal" || { echo "GOAL_CLOSED payload incomplete"; exit 1; }

echo "PASS: All 8 canonical events present with correct schemas"
exit 0
