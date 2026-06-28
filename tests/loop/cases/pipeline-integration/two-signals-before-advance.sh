#!/usr/bin/env bash
# Pipeline Integration Test: Two signals before advance
# Verifies executor + reviewer + verifier are all required

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing two-signals-before-advance pattern..."

SKILL_FILE="$SCRIPT_DIR/../../../../skills/loop/SKILL.md"

# Verify the anti-pattern warning
grep -q "trusting a single signal" "$SKILL_FILE" || { echo "Single-signal warning missing"; exit 1; }

# Verify executor success is not enough
grep -q "Executor success alone is not enough" "$SKILL_FILE" || { echo "Executor success warning missing"; exit 1; }

# Verify the three signals
grep -q "reviewer" "$SKILL_FILE" || { echo "Reviewer not documented"; exit 1; }
grep -q "verifier" "$SKILL_FILE" || { echo "Verifier not documented"; exit 1; }
grep -q "/verify" "$SKILL_FILE" || { echo "/verify not documented"; exit 1; }

# Verify the exact wording from the pattern
grep -q "Two independent signals" "$SKILL_FILE" || { echo "Two-signals pattern not documented"; exit 1; }

echo "PASS: Two-signals-before-advance pattern documented"
echo "  Executor success AND reviewer PASS AND verifier COMPLETE = advance"
exit 0
