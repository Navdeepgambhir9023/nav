#!/usr/bin/env bash
# Loop State Test: state.json schema validation
# Verifies state.json has required fields

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing state.json schema..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Required fields according to the skill (inline references, not JSON)
REQUIRED_FIELDS=(
    "stage"
    "active_task"
    "gates"
    "score"
    "budget"
    "plan"
)

for field in "${REQUIRED_FIELDS[@]}"; do
    if grep -q "$field" "$SKILL_FILE"; then
        echo "  ✓ $field"
    else
        echo "  ✗ $field MISSING"
        exit 1
    fi
done

# Verify plan block includes schema_version
grep -q "schema_version" "$SKILL_FILE" || { echo "schema_version not documented"; exit 1; }

# Verify tracking_commits field
grep -q "tracking_commits" "$SKILL_FILE" || { echo "tracking_commits not documented"; exit 1; }

echo "PASS: state.json schema documented with required fields"
exit 0
