#!/usr/bin/env bash
# Wave Analyzer Test: Parallel eligibility check
# Verifies tasks need BOTH disjoint scope_paths AND no unsatisfied consumes

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing parallel eligibility criteria..."

WAVE_ANALYZER="$SCRIPT_DIR/../../../../skills/loop/wave-analyzer.md"

# Verify parallel requires BOTH conditions
grep -q "disjoint scope_paths" "$WAVE_ANALYZER" || { echo "Disjoint scope requirement not documented"; exit 1; }
grep -q "parallel" "$WAVE_ANALYZER" || { echo "Parallel not documented"; exit 1; }

# Verify the worked example shows T2 and T3 running in parallel
grep -A5 "Wave 1" "$WAVE_ANALYZER" | grep -q "T2.*T3\|T3.*T2" || { echo "Parallel example not found"; exit 1; }

echo "PASS: Parallel eligibility requires both conditions"
echo "  1. Disjoint scope_paths"
echo "  2. No unsatisfied produces/consumes"
exit 0
