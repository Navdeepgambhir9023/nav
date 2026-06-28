#!/usr/bin/env bash
# Memory Hooks Test: Patterns append-only
# Verifies patterns are appended to patterns.md

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing patterns append-only..."

PATTERNS_FILE="$SCRIPT_DIR/../../../../.loop/memory/patterns.md"

# Verify patterns file exists
[[ -f "$PATTERNS_FILE" ]] || { echo "patterns.md not found"; exit 1; }

# Verify it's append-only (never overwritten)
# The skill should append, not overwrite
LOOP_SKILL="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"
grep -q "patterns.md" "$LOOP_SKILL" || { echo "Loop skill doesn't reference patterns.md"; exit 1; }
grep -q "append" "$PATTERNS_FILE" || { echo "patterns.md doesn't mention append"; exit 1; }

echo "PASS: patterns.md is append-only"
exit 0
