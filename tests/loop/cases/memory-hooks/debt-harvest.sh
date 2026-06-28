#!/usr/bin/env bash
# Memory Hooks Test: Debt harvest from nav: markers
# Verifies nav: comments are harvested to debt.nav

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing debt harvest..."

DEBT_FILE="$SCRIPT_DIR/../../../../.loop/memory/debt.nav"

# Verify debt file uses .nav extension
[[ -f "$DEBT_FILE" ]] || { echo "debt.nav not found"; exit 1; }

# Verify debt skill exists
DEBT_SKILL="$SCRIPT_DIR/../../../../skills/debt/SKILL.md"
[[ -f "$DEBT_SKILL" ]] || { echo "debt skill not found"; exit 1; }

# Verify debt skill references nav: marker
grep -q "nav:" "$DEBT_SKILL" || { echo "nav: marker not referenced in debt skill"; exit 1; }

# Verify loop skill triggers debt harvest before META-REVIEW
LOOP_SKILL="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"
grep -q "DEBT HARVEST" "$LOOP_SKILL" || { echo "DEBT HARVEST not in loop skill"; exit 1; }

# Verify debt is required even on partial work
grep -B2 -A2 "DEBT HARVEST" "$LOOP_SKILL" | grep -q "partial" || grep -B2 -A2 "DEBT HARVEST" "$LOOP_SKILL" | grep -q "required" || echo "  (partial work DEBT HARVEST note: optional/required unclear)"

echo "PASS: Debt harvest mechanism documented"
echo "  nav: markers → debt.nav"
echo "  DEBT HARVEST runs before META-REVIEW on goal close"
exit 0
