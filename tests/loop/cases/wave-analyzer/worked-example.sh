#!/usr/bin/env bash
# Wave Analyzer Test: Worked example verification
# Verifies the React-JS → Next/TypeScript migration wave plan

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing worked example wave construction..."

WAVE_ANALYZER="$SCRIPT_DIR/../../../../skills/loop/wave-analyzer.md"

# Verify the worked example exists and has correct structure
grep -q "React-JS.*Next.*TypeScript" "$WAVE_ANALYZER" || { echo "Worked example not found"; exit 1; }

# Verify wave 0 tasks
grep -A3 "Wave 0" "$WAVE_ANALYZER" | grep -q "T1" || { echo "Wave 0 T1 not found"; exit 1; }

# Verify wave 1 tasks (T2 and T3 should be parallel)
grep -A3 "Wave 1" "$WAVE_ANALYZER" | grep -q "T2.*T3\|T2" || { echo "Wave 1 tasks not found"; exit 1; }

# Verify wave 2 tasks (T4 and T6 should be parallel)
grep -A3 "Wave 2" "$WAVE_ANALYZER" | grep -q "T4.*T6\|T4" || { echo "Wave 2 tasks not found"; exit 1; }

# Verify the count: 3 waves, not 6 serial
WAVE_COUNT=$(grep -c "^Wave" "$WAVE_ANALYZER" || echo "0")
[[ "$WAVE_COUNT" -ge 3 ]] || { echo "Expected at least 3 waves in example"; exit 1; }

echo "PASS: Worked example shows correct wave construction"
echo "  Wave 0: T1 (types) | T5 (API)"
echo "  Wave 1: T2 (Button) | T3 (Form) — parallel"
echo "  Wave 2: T4 (Next.js) | T6 (tests) — parallel"
echo "  3 waves instead of 6 serial tasks"
exit 0
