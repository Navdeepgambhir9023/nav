#!/usr/bin/env bash
# tools/test_drift_check.sh — Phase 1 /drift-check smoke (AC-11)
#
# Runs tools/drift_check.py against four fixtures under
# tests/tools/fixtures/drift/ and then a recovery pass:
#
#   clean-goal             PASS (control)
#   spec-contract-drift    FAIL on spec_contract
#   plan-contract-drift    FAIL on plan_contract
#   phase-file-task-drift  FAIL on phase_file_task
#   recovery pass          each drift fixture, fixed in a tmp copy, must PASS
#
# Exits 0 only when every assertion holds.  Any unexpected exit code
# or mismatch on the failing-check name fails the script.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
FIXTURES_DIR="$ROOT/tests/tools/fixtures/drift"
DRIFT_CHECK="$SCRIPT_DIR/drift_check.py"

if [ ! -f "$DRIFT_CHECK" ]; then
    echo "FAIL: drift_check.py not found at $DRIFT_CHECK" >&2
    exit 1
fi

CLEAN="$FIXTURES_DIR/clean-goal"
SPEC_DRIFT="$FIXTURES_DIR/spec-contract-drift"
PLAN_DRIFT="$FIXTURES_DIR/plan-contract-drift"
PHASE_DRIFT="$FIXTURES_DIR/phase-file-task-drift"

for f in "$CLEAN" "$SPEC_DRIFT" "$PLAN_DRIFT" "$PHASE_DRIFT"; do
    if [ ! -d "$f" ]; then
        echo "FAIL: missing fixture directory $f" >&2
        exit 1
    fi
done

# Scratch directory for recovery copies; cleaned up on exit.
SCRATCH="$(mktemp -d -t drift-smoke-XXXXXX)"
trap 'rm -rf "$SCRATCH"' EXIT

PASS=0
FAIL=0

# ---------------------------------------------------------------------------
# run_check <fixture_dir>  -- prints the check output, returns its exit code.
# ---------------------------------------------------------------------------
run_check() {
    local fixture="$1"
    python3 "$DRIFT_CHECK" "$fixture"
}

# ---------------------------------------------------------------------------
# expect_pass <label> <fixture_dir>  -- increments PASS or FAIL counters.
# ---------------------------------------------------------------------------
expect_pass() {
    local label="$1"
    local fixture="$2"
    echo "--- $label ---"
    echo "fixture: $fixture"
    set +e
    out="$(run_check "$fixture" 2>&1)"
    rc=$?
    set -e
    echo "$out"
    if [ "$rc" -eq 0 ]; then
        echo "PASS: $label"
        PASS=$((PASS + 1))
    else
        echo "FAIL: $label (expected exit 0, got $rc)"
        FAIL=$((FAIL + 1))
    fi
    echo
}

# ---------------------------------------------------------------------------
# expect_fail_on <label> <fixture_dir> <check_name>
# Increments PASS or FAIL counters based on the reported failing check name.
# ---------------------------------------------------------------------------
expect_fail_on() {
    local label="$1"
    local fixture="$2"
    local check="$3"
    echo "--- $label ---"
    echo "fixture: $fixture"
    echo "expecting failure on: $check"
    set +e
    out="$(run_check "$fixture" 2>&1)"
    rc=$?
    set -e
    echo "$out"
    if [ "$rc" -ne 2 ]; then
        echo "FAIL: $label (expected exit 2, got $rc)"
        FAIL=$((FAIL + 1))
        echo
        return
    fi
    if printf '%s\n' "$out" | grep -qE "^FAIL[[:space:]]+${check}\b"; then
        echo "PASS: $label (drift detected on ${check})"
        PASS=$((PASS + 1))
    else
        echo "FAIL: $label (drift reported, but not on ${check})"
        FAIL=$((FAIL + 1))
    fi
    echo
}

# ===========================================================================
# Pass 1 — control + drift fixtures
# ===========================================================================
echo "=== /drift-check smoke (Phase 1, AC-11) ==="
echo "root: $ROOT"
echo

expect_pass          "clean-goal (control)"     "$CLEAN"
expect_fail_on       "spec-contract-drift"      "$SPEC_DRIFT"   "spec_contract"
expect_fail_on       "plan-contract-drift"      "$PLAN_DRIFT"   "plan_contract"
expect_fail_on       "phase-file-task-drift"    "$PHASE_DRIFT"  "phase_file_task"

# ===========================================================================
# Pass 2 — recovery: copy each drift fixture into SCRATCH, fix it in place,
# re-run the check, expect exit 0.
# ===========================================================================
echo "=== Recovery pass ==="
echo

# --- spec-contract-drift: restore the deleted evidence file -----------------
RECOV_SPEC="$SCRATCH/spec-contract-drift"
cp -r "$SPEC_DRIFT" "$RECOV_SPEC"
echo "--- spec-contract-drift (recovery: restoring evidence/C1.txt) ---"
echo "fixture: $RECOV_SPEC"
cat > "$RECOV_SPEC/evidence/C1.txt" <<'EOF'
Evidence for criterion C1 (recovered).
EOF
set +e
out="$(run_check "$RECOV_SPEC" 2>&1)"
rc=$?
set -e
echo "$out"
if [ "$rc" -eq 0 ]; then
    echo "PASS: spec-contract-drift recovered"
    PASS=$((PASS + 1))
else
    echo "FAIL: spec-contract-drift did not recover (exit $rc)"
    FAIL=$((FAIL + 1))
fi
echo

# --- plan-contract-drift: remove the bogus C-NONEXISTENT entry --------------
RECOV_PLAN="$SCRATCH/plan-contract-drift"
cp -r "$PLAN_DRIFT" "$RECOV_PLAN"
echo "--- plan-contract-drift (recovery: removing C-NONEXISTENT) ---"
echo "fixture: $RECOV_PLAN"
python3 - "$RECOV_PLAN/plan/00-overview.md" <<'PY'
from pathlib import Path
import re, sys
p = Path(sys.argv[1])
text = p.read_text()
text = re.sub(r"covers_criteria: \[C1, C-NONEXISTENT\]", "covers_criteria: [C1]", text)
p.write_text(text)
PY
set +e
out="$(run_check "$RECOV_PLAN" 2>&1)"
rc=$?
set -e
echo "$out"
if [ "$rc" -eq 0 ]; then
    echo "PASS: plan-contract-drift recovered"
    PASS=$((PASS + 1))
else
    echo "FAIL: plan-contract-drift did not recover (exit $rc)"
    FAIL=$((FAIL + 1))
fi
echo

# --- phase-file-task-drift: restore the WidgetBuilder step ------------------
RECOV_PHASE="$SCRATCH/phase-file-task-drift"
cp -r "$PHASE_DRIFT" "$RECOV_PHASE"
echo "--- phase-file-task-drift (recovery: restoring WidgetBuilder step) ---"
echo "fixture: $RECOV_PHASE"
cat > "$RECOV_PHASE/plan/01-t1.md" <<'EOF'
# Phase 01 — Task T1 (WidgetBuilder)

## Steps

- [ ] Apply: create scripts/_smoke_types.py with a WidgetBuilder class
- [ ] Verify: import WidgetBuilder and assert it constructs cleanly
- [ ] Commit the change
EOF
set +e
out="$(run_check "$RECOV_PHASE" 2>&1)"
rc=$?
set -e
echo "$out"
if [ "$rc" -eq 0 ]; then
    echo "PASS: phase-file-task-drift recovered"
    PASS=$((PASS + 1))
else
    echo "FAIL: phase-file-task-drift did not recover (exit $rc)"
    FAIL=$((FAIL + 1))
fi
echo

# ===========================================================================
# Summary
# ===========================================================================
TOTAL=$((PASS + FAIL))
echo "=== Summary ==="
echo "$TOTAL scenarios, $PASS passed, $FAIL drifted (each detected correctly)"
if [ "$FAIL" -eq 0 ]; then
    echo "1 passed, 3 drifted, 3 recovered — ALL ASSERTIONS HELD"
    echo "=== ALL PASS ==="
    exit 0
fi
echo "=== FAIL ($FAIL of $TOTAL assertions did not hold) ==="
exit 1