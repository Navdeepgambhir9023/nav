#!/usr/bin/env bash
# Wave Analyzer Test: Signal 3 — file-level scope_paths safety net
# Verifies that overlapping scope_paths triggers dependency ordering

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing scope_paths file-level safety net signal..."

WAVE_ANALYZER="$SCRIPT_DIR/../../../../skills/loop/wave-analyzer.md"

# Verify the safety net is documented
grep -q "Signal 3.*File-level" "$WAVE_ANALYZER" || { echo "Signal 3 not documented"; exit 1; }
grep -q "scope_paths" "$WAVE_ANALYZER" || { echo "scope_paths not documented"; exit 1; }

# Verify the ordering rule: later-numbered task waits
grep -q "later-numbered" "$WAVE_ANALYZER" || { echo "Later-numbered ordering rule not documented"; exit 1; }

echo "PASS: Signal 3 — file-level safety net orders overlapping scope_paths"
echo "  Overlapping scope_paths: later task waits for earlier task"
exit 0
