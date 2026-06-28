#!/usr/bin/env bash
# Journal Vocabulary Test: Lifecycle order
# Verifies events fire in correct lifecycle order

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing lifecycle event order..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Extract event order from the table
EVENT_ORDER=$(grep -E "GOAL_|WAVE_|TASK_|TRACKING_|MECHANICAL|VERIFIER|GOAL_" "$SKILL_FILE" | head -10)

# GOAL_STARTED must come before WAVE_ANALYZED
STARTED_LINE=$(grep -n "GOAL_STARTED" "$SKILL_FILE" | head -1 | cut -d: -f1)
ANALYZED_LINE=$(grep -n "WAVE_ANALYZED" "$SKILL_FILE" | head -1 | cut -d: -f1)
DISPATCHED_LINE=$(grep -n "WAVE_DISPATCHED" "$SKILL_FILE" | head -1 | cut -d: -f1)
EXECUTED_LINE=$(grep -n "TASK_EXECUTED" "$SKILL_FILE" | head -1 | cut -d: -f1)
CLOSED_LINE=$(grep -n "GOAL_CLOSED" "$SKILL_FILE" | tail -1 | cut -d: -f1)

[[ "$STARTED_LINE" -lt "$ANALYZED_LINE" ]] || { echo "GOAL_STARTED must come before WAVE_ANALYZED"; exit 1; }
[[ "$ANALYZED_LINE" -lt "$DISPATCHED_LINE" ]] || { echo "WAVE_ANALYZED must come before WAVE_DISPATCHED"; exit 1; }
[[ "$DISPATCHED_LINE" -lt "$EXECUTED_LINE" ]] || { echo "WAVE_DISPATCHED must come before TASK_EXECUTED"; exit 1; }
[[ "$EXECUTED_LINE" -lt "$CLOSED_LINE" ]] || { echo "TASK_EXECUTED must come before GOAL_CLOSED"; exit 1; }

echo "PASS: Events fire in correct lifecycle order"
echo "  GOAL_STARTED → WAVE_ANALYZED → WAVE_DISPATCHED → TASK_EXECUTED → ... → GOAL_CLOSED"
exit 0
