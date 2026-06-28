#!/usr/bin/env bash
# Wave Analyzer Test: Cycle detection
# Verifies cycles are detected and BLOCKED:CYCLE is reported

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing cycle detection..."

WAVE_ANALYZER="$SCRIPT_DIR/../../../../skills/loop/wave-analyzer.md"

# Verify cycle handling is documented
grep -q "BLOCKED:CYCLE" "$WAVE_ANALYZER" || { echo "BLOCKED:CYCLE not documented"; exit 1; }
grep -q "cycle" "$WAVE_ANALYZER" || { echo "Cycle handling not documented"; exit 1; }

# Verify the return-to-planner requirement
grep -q "Return to the planner" "$WAVE_ANALYZER" || { echo "Return-to-planner not documented"; exit 1; }
grep -q "halt" "$WAVE_ANALYZER" || { echo "Halt on cycle not documented"; exit 1; }

echo "PASS: Cycle detection documented with BLOCKED:CYCLE"
echo "  Detected cycles halt and return to planner"
exit 0
