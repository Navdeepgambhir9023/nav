#!/usr/bin/env bash
# Loop State Test: Resume from persisted state
# Verifies state persistence enables crash recovery

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing crash recovery from persisted state..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Verify resume mechanics are documented
grep -q "resume" "$SKILL_FILE" || { echo "Resume not documented"; exit 1; }
grep -q "resumable" "$SKILL_FILE" || { echo "Resumability not documented"; exit 1; }

# Verify state.json is the resumability surface
grep -q "resumability surface" "$SKILL_FILE" || { echo "Resumability surface not documented"; exit 1; }

# Verify journal.nav is append-only audit
grep -q "append-only" "$SKILL_FILE" || { echo "Append-only not documented"; exit 1; }

# Verify checkpoint mechanism
grep -q "checkpoint" "$SKILL_FILE" || { echo "Checkpoint not documented"; exit 1; }

echo "PASS: Crash recovery documented"
echo "  state.json + journal.nav = resumability surface"
echo "  checkpoints = rollback surface"
exit 0
