#!/usr/bin/env bash
# Loop State Test: Checkpoint snapshot and restore
# Verifies checkpoints are taken before irreversible transitions

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing checkpoint mechanism..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Checkpoints must be taken before these transitions
TRANSITIONS=(
    "reconcile"
    "deployment"
    "close"
    "RECONTRACT"
)

for transition in "${TRANSITIONS[@]}"; do
    # Verify each transition mentions checkpoint
    if grep -B2 -A2 "$transition" "$SKILL_FILE" | grep -q "checkpoint"; then
        echo "  ✓ $transition has checkpoint"
    else
        echo "  ✗ $transition missing checkpoint"
        exit 1
    fi
done

# Verify checkpoint format
grep -q "checkpoints/" "$SKILL_FILE" || { echo "Checkpoint path not documented"; exit 1; }
grep -q "snapshot" "$SKILL_FILE" || { echo "Snapshot not documented"; exit 1; }

echo "PASS: Checkpoints documented for all irreversible transitions"
exit 0
