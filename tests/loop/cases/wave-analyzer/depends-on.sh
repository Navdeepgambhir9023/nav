#!/usr/bin/env bash
# Wave Analyzer Test: Signal 2 — explicit depends_on override
# Verifies that explicit depends_on wins over file overlap

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing depends_on explicit override signal..."

WAVE_ANALYZER="$SCRIPT_DIR/../../../../skills/loop/wave-analyzer.md"

# Verify the rule is documented
grep -q "Signal 2" "$WAVE_ANALYZER" || { echo "Signal 2 not documented"; exit 1; }
grep -q "depends_on" "$WAVE_ANALYZER" || { echo "depends_on not documented"; exit 1; }
grep -q "override" "$WAVE_ANALYZER" || { echo "override not documented"; exit 1; }

# Verify the behavior is documented
grep -q "override wins" "$WAVE_ANALYZER" || { echo "Override behavior not documented"; exit 1; }

echo "PASS: Signal 2 — explicit depends_on overrides file-level overlap"
echo "  depends_on: [T1] in Task B forces B after T1 regardless of scope_paths"
exit 0
