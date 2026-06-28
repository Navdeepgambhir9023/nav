#!/usr/bin/env bash
# Pipeline Integration Test: Mechanical verification gate
# Verifies verification_commands must pass before /verify

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing mechanical verification gate..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Verify mechanical verification step
grep -q "verification_commands" "$SKILL_FILE" || { echo "verification_commands not documented"; exit 1; }

# Verify the gate: FAIL → INCOMPLETE
grep -q "Any command FAIL" "$SKILL_FILE" || { echo "Command FAIL not handled"; exit 1; }

# Verify commands must run on every wave
grep -q "verification_commands\[\]" "$SKILL_FILE" || { echo "verification_commands array not documented"; exit 1; }

# Verify evidence capture
grep -q "evidence/tests/" "$SKILL_FILE" || { echo "Evidence capture path not documented"; exit 1; }

echo "PASS: Mechanical verification gate documented"
echo "  verification_commands[] must pass before /verify is called"
exit 0
