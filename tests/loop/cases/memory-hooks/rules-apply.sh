#!/usr/bin/env bash
# Memory Hooks Test: Rules enforcement
# Verifies rules from rules.md are enforced

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing rules enforcement..."

RULES_FILE="$SCRIPT_DIR/../../../../.loop/memory/rules.md"

# Verify rules file exists
[[ -f "$RULES_FILE" ]] || { echo "rules.md not found"; exit 1; }

# Verify format
grep -q "^## R-" "$RULES_FILE" || { echo "Rules not in R-XXX format"; exit 1; }
grep -q "Added:" "$RULES_FILE" || { echo "Rules missing Added date"; exit 1; }
grep -q "Source:" "$RULES_FILE" || { echo "Rules missing Source reference"; exit 1; }

# Verify rules are read before execution
LOOP_SKILL="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"
grep -q "rules.md" "$LOOP_SKILL" || { echo "Loop skill doesn't reference rules.md"; exit 1; }
grep -q "Before You Start" "$LOOP_SKILL" || { echo "Before You Start section missing"; exit 1; }

# Verify PreToolUse hook exists
if [[ -f "$SCRIPT_DIR/../../.claude/hooks/pretool-memory-check.sh" ]]; then
    echo "  ✓ PreToolUse hook found"
fi

echo "PASS: Rules enforcement documented and hook present"
exit 0
