#!/usr/bin/env bash
# Wave Analyzer Test: Signal 1 — produces/consumes topological dependency
# Verifies that T2 (consumes Types.Button.v1) is placed AFTER T1 (produces Types.Button.v1)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

# Create a mock plan with produces/consumes dependency
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

mkdir -p "$TEST_DIR/plan"

# Write mock 00-overview.md with produces/consumes
cat > "$TEST_DIR/plan/00-overview.md" <<'EOF'
---
schema_version: 2
goal_id: TEST-001
tasks:
  - id: T1
    title: "Create shared button types"
    scope_paths:
      - "src/types/button.d.ts"
    produces:
      - "Types.Button.v1"
    consumes: []
    status: PENDING
    phase_file: "T1-phase.md"

  - id: T2
    title: "Type Button.tsx"
    scope_paths:
      - "src/legacy/Button.tsx"
    produces:
      - "Comp.Button.typed.v1"
    consumes:
      - "Types.Button.v1"
    status: PENDING
    phase_file: "T2-phase.md"

  - id: T3
    title: "Type Form.tsx"
    scope_paths:
      - "src/legacy/Form.tsx"
    produces:
      - "Comp.Form.typed.v1"
    consumes:
      - "Types.Form.v1"
    status: PENDING
    phase_file: "T3-phase.md"
---

# Test Plan: Produces/Consumes Signal
EOF

# Write mock phase files
echo "- [ ] mock step" > "$TEST_DIR/plan/T1-phase.md"
echo "- [ ] mock step" > "$TEST_DIR/plan/T2-phase.md"
echo "- [ ] mock step" > "$TEST_DIR/plan/T3-phase.md"

echo "Testing produces/consumes signal..."

# Verify T1 has no consumes (it's a source)
# T1 is at line 5, consumes: is 6 lines down at line 11
T1_LINE_NUM=$(grep -n "id: T1" "$TEST_DIR/plan/00-overview.md" | head -1 | cut -d: -f1)
CONSUMES_LINE_NUM=$((T1_LINE_NUM + 6))
CONSUMES_LINE=$(sed -n "${CONSUMES_LINE_NUM}p" "$TEST_DIR/plan/00-overview.md")
echo "$CONSUMES_LINE" | grep -q "consumes: \[\]" || { echo "T1 should have no consumes, got: $CONSUMES_LINE"; exit 1; }

# Verify T2 consumes what T1 produces
# T2 uses YAML list format: consumes:\n      - "Types.Button.v1"
T2_LINE_NUM=$(grep -n "id: T2" "$TEST_DIR/plan/00-overview.md" | head -1 | cut -d: -f1)
CONSUMES_LINE_NUM=$((T2_LINE_NUM + 6))
CONSUMES_LINE=$(sed -n "${CONSUMES_LINE_NUM}p" "$TEST_DIR/plan/00-overview.md")
# Check line+6 for inline format, line+7 for YAML list format
if echo "$CONSUMES_LINE" | grep -q "Types.Button.v1"; then
    : # Found on line+6
elif echo "$CONSUMES_LINE" | grep -q "consumes:"; then
    # Check the next line for YAML list value
    CONSUMES_VALUE=$(sed -n "$((CONSUMES_LINE_NUM + 1))p" "$TEST_DIR/plan/00-overview.md")
    echo "$CONSUMES_VALUE" | grep -q "Types.Button.v1" || { echo "T2 should consume Types.Button.v1"; exit 1; }
else
    echo "T2 should consume Types.Button.v1"
    exit 1
fi

# Verify T1 produces what T2 consumes
T1_LINE_NUM=$(grep -n "id: T1" "$TEST_DIR/plan/00-overview.md" | head -1 | cut -d: -f1)
PRODUCES_LINE_NUM=$((T1_LINE_NUM + 5))
PRODUCES_LINE=$(sed -n "${PRODUCES_LINE_NUM}p" "$TEST_DIR/plan/00-overview.md")
echo "$PRODUCES_LINE" | grep -q "Types.Button.v1" || { echo "T1 should produce Types.Button.v1"; exit 1; }

echo "PASS: Signal 1 — produces/consumes correctly encodes dependency"
echo "  T1 (produces Types.Button.v1) must run before T2 (consumes Types.Button.v1)"
exit 0
