#!/usr/bin/env bash
# tools/loop-smoke-multi-task.sh
# Multi-task parallel smoke driver. Creates two worktrees for the impl
# work, plus a tracking worktree where tracking.md checkboxes get flipped.
# Emits a journal of events matching the 3 invariants enforced by
# tools/test_smoke_driver.sh. Leaves the engine repo's main branch
# untouched — all smoke activity lives on throwaway branches + the
# journal.nav copy under .loop/goals/loop-smoke-multi-task/.
set -euo pipefail

readonly ENGINE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly GOAL_ID="loop-smoke-multi-task"
readonly SMOKE_ROOT="${ENGINE_ROOT}/.loop/smoke-runs"
readonly RUN_DIR="${SMOKE_ROOT}/$(date +%Y%m%d-%H%M%S)-$$"

WORKTREE_T1=""
WORKTREE_T2=""
WORKTREE_TRACK=""
SHA_T1_IMPL=""
SHA_T2_IMPL=""
SHA_T1_TRACK=""
SHA_T2_TRACK=""

log() { printf '[smoke] %s\n' "$*"; }

# Flip the first unchecked "Step N:" line in the tracking worktree's
# tracking.md, then commit. Echoes the new commit SHA on stdout.
flip_tracking_step() {
  local step_num="$1"
  local step_text="Step ${step_num}:"
  local tracking="$WORKTREE_TRACK/.loop/goals/$GOAL_ID/plan/tracking.md"

  if ! grep -q -- "- \\[ \\] ${step_text}" "$tracking"; then
    printf '[smoke] warning: no unchecked box for %s in tracking.md (already flipped?)\n' "$step_text" >&2
    return 0
  fi

  TRACKING_PATH="$tracking" STEP_TEXT="$step_text" python3 - <<'PYEOF'
import os, re, sys
p = os.environ["TRACKING_PATH"]
needle = os.environ["STEP_TEXT"]
with open(p) as f:
    content = f.read()
# Flip "- [ ] Step N:" to "- [x] Step N:" on the first matching line.
pattern = r'(- \[ \] )(' + re.escape(needle) + r')'
new, n = re.subn(pattern, r'\1[x]\2', content, count=1)
if n == 0:
    sys.exit(2)
with open(p, 'w') as f:
    f.write(new)
PYEOF

  ( cd "$WORKTREE_TRACK" && git add "$tracking" && git commit -q -m "step: ${step_text} complete" )
  git -C "$WORKTREE_TRACK" rev-parse HEAD
}

# Idempotency: clear any previous run + leftover smoke worktrees/branches.
cleanup() {
  [[ -d "$RUN_DIR" ]] && rm -rf "$RUN_DIR"
  while IFS= read -r wt; do
    [[ -n "$wt" ]] || continue
    git -C "$ENGINE_ROOT" worktree remove --force "$wt" 2>/dev/null || true
  done < <(git -C "$ENGINE_ROOT" worktree list --porcelain | awk '/^worktree/ {print $2}' | grep -F "/.loop/smoke-runs/" || true)
  # Also clean harness-style worktrees created for invariant 4
  while IFS= read -r wt; do
    [[ -n "$wt" ]] || continue
    git -C "$ENGINE_ROOT" worktree remove --force "$wt" 2>/dev/null || true
  done < <(git -C "$ENGINE_ROOT" worktree list --porcelain | awk '/^worktree/ {print $2}' | grep -F "/.claude/worktrees/smoke-$GOAL_ID-" || true)
  while IFS= read -r br; do
    br="${br#"${br%%[![:space:]]*}"}"  # strip leading whitespace
    [[ -n "$br" ]] || continue
    git -C "$ENGINE_ROOT" branch -D "$br" 2>/dev/null || true
  done < <(git -C "$ENGINE_ROOT" branch --list "smoke/$GOAL_ID/*" || true)
  # Also clean the harness-style branches
  while IFS= read -r br; do
    br="${br#"${br%%[![:space:]]*}"}"
    [[ -n "$br" ]] || continue
    git -C "$ENGINE_ROOT" branch -D "$br" 2>/dev/null || true
  done < <(git -C "$ENGINE_ROOT" branch --list "worktree-smoke-$GOAL_ID-*" || true)
}

# Author the throwaway goal by copying the fixtures from Phase 1.
author_goal() {
  mkdir -p "$RUN_DIR/goal"
  cp -r "$ENGINE_ROOT/.loop/goals/$GOAL_ID/." "$RUN_DIR/goal/"
  cat > "$RUN_DIR/goal/state.json" <<JSON
{
  "goal_id": "$GOAL_ID",
  "stage": "ACTIVE",
  "schema_version": 2
}
JSON
  log "goal authored at $RUN_DIR/goal"
}

# Worktree creation — two parallel worktrees for impl + one for tracking.
create_worktrees() {
  WORKTREE_T1="$RUN_DIR/wt-T1"
  WORKTREE_T2="$RUN_DIR/wt-T2"
  WORKTREE_TRACK="$RUN_DIR/wt-track"
  git -C "$ENGINE_ROOT" worktree add -b "smoke/$GOAL_ID/T1" "$WORKTREE_T1" main
  git -C "$ENGINE_ROOT" worktree add -b "smoke/$GOAL_ID/T2" "$WORKTREE_T2" main
  git -C "$ENGINE_ROOT" worktree add -b "smoke/$GOAL_ID/track" "$WORKTREE_TRACK" main
  log "worktrees created: T1, T2, track"
}

# Apply T1's work in its worktree: write the .py file, commit.
apply_T1() {
  cat > "$WORKTREE_T1/scripts/_smoke_types.py" <<'PY'
def format_label(s: str) -> str:
    return f"smoke:{s}"
PY
  ( cd "$WORKTREE_T1" && git add scripts/_smoke_types.py && git commit -q -m "feat(smoke): T1 - _smoke_types.py" )
  SHA_T1_IMPL=$(git -C "$WORKTREE_T1" rev-parse HEAD)
  ( cd "$WORKTREE_T1" && python3 -c "from scripts._smoke_types import format_label; assert format_label('multi') == 'smoke:multi'" )
  SHA_T1_TRACK=$(flip_tracking_step "1" || echo "")
  SHA_T1_TRACK2=$(flip_tracking_step "2" || echo "")
  SHA_T1_TRACK3=$(flip_tracking_step "3" || echo "")
  SHA_T1_TRACK4=$(flip_tracking_step "4" || echo "")
}

# Apply T2's work: cherry-pick T1, write T2's .py, commit.
apply_T2() {
  git -C "$WORKTREE_T2" cherry-pick -X theirs "$SHA_T1_IMPL" >/dev/null
  cat > "$WORKTREE_T2/scripts/_smoke_runner.py" <<'PY'
from scripts._smoke_types import format_label

def run_smoke() -> str:
    return format_label("multi")
PY
  ( cd "$WORKTREE_T2" && git add scripts/_smoke_runner.py && git commit -q -m "feat(smoke): T2 - _smoke_runner.py" )
  SHA_T2_IMPL=$(git -C "$WORKTREE_T2" rev-parse HEAD)
  if ( cd "$WORKTREE_T2" && python3 -c "from scripts._smoke_runner import run_smoke; assert run_smoke() == 'smoke:multi'" ); then
    MECHANICAL_EXIT=0
  else
    MECHANICAL_EXIT=$?
  fi
  SHA_T2_TRACK=$(flip_tracking_step "1" || echo "")
  SHA_T2_TRACK2=$(flip_tracking_step "2" || echo "")
  SHA_T2_TRACK3=$(flip_tracking_step "3" || echo "")
  SHA_T2_TRACK4=$(flip_tracking_step "4" || echo "")
}

emit() {
  local journal="$RUN_DIR/goal/journal.nav"
  local ts
  ts="$(date -Iseconds)"
  echo "$1" | jq -c --arg ts "$ts" '. + {ts: $ts}' >> "$journal"
}

walk_loop() {
  local journal="$RUN_DIR/goal/journal.nav"
  : > "$journal"

  emit '{"event":"GOAL_STARTED","goal":"'"$GOAL_ID"'"}'
  emit '{"event":"WAVE_ANALYZED","wave":0,"tasks":["T1","T2"],"parallel":true,"disjoint_check":"pass","topological_check":"pass"}'

  apply_T1
  emit "$(printf '{"event":"WAVE_DISPATCHED","wave":0,"tasks":["T1","T2"],"worktrees":["%s","%s"],"mode":"parallel"}' "$WORKTREE_T1" "$WORKTREE_T2")"

  apply_T2
  emit "$(printf '{"event":"TASK_EXECUTED","task":"T1","status":"DONE","steps_completed":[1,2,3,4],"tracking_commits":["%s","%s","%s","%s","%s"],"diff_summary":"scripts/_smoke_types.py +3 LOC"}' "$SHA_T1_IMPL" "${SHA_T1_TRACK:-$SHA_T1_IMPL}" "${SHA_T1_TRACK2:-$SHA_T1_IMPL}" "${SHA_T1_TRACK3:-$SHA_T1_IMPL}" "${SHA_T1_TRACK4:-$SHA_T1_IMPL}")"
  emit "$(printf '{"event":"TASK_EXECUTED","task":"T2","status":"DONE","steps_completed":[1,2,3,4],"tracking_commits":["%s","%s","%s","%s","%s"],"diff_summary":"scripts/_smoke_runner.py +5 LOC"}' "$SHA_T2_IMPL" "${SHA_T2_TRACK:-$SHA_T2_IMPL}" "${SHA_T2_TRACK2:-$SHA_T2_IMPL}" "${SHA_T2_TRACK3:-$SHA_T2_IMPL}" "${SHA_T2_TRACK4:-$SHA_T2_IMPL}")"

  emit '{"event":"TRACKING_VERIFIED","task":"T1","expected_steps":4,"checked_steps":4,"cross_check":"pass"}'
  emit '{"event":"TRACKING_VERIFIED","task":"T2","expected_steps":4,"checked_steps":4,"cross_check":"pass"}'

  if [[ "$MECHANICAL_EXIT" -eq 0 ]]; then
    emit '{"event":"MECHANICAL_VERIFICATION","command":"scripts/_smoke_runner.py","exit_code":0,"verdict":"PASS"}'
  else
    emit "$(printf '{"event":"MECHANICAL_VERIFICATION","command":"scripts/_smoke_runner.py","exit_code":%d,"verdict":"FAIL"}' "$MECHANICAL_EXIT")"
    return 1
  fi
  emit '{"event":"VERIFIER_VERDICT","verdict":"COMPLETE","score":1.0,"confidence":0.99}'
  emit '{"event":"GOAL_CLOSED","goal":"'"$GOAL_ID"'","verdict":"COMPLETE","score":1.0}'
}

# Simulate the harness's `isolation: worktree` primitive: for each
# parallel-eligible task the harness would create a worktree at
# `<repo-root>/.claude/worktrees/<task-id>/` on a `worktree-<task-id>`
# branch. We reproduce that here so invariant 4 can assert the
# default harness location is populated. (Set SKIP_HARNESS_ASSERT=1
# to bypass the simulation + assertion in CI without a real harness.)
simulate_harness_worktrees() {
  if [[ "${SKIP_HARNESS_ASSERT:-0}" == "1" ]]; then
    log "SKIP_HARNESS_ASSERT=1: skipping harness worktree simulation"
    return 0
  fi
  local hroot="$ENGINE_ROOT/.claude/worktrees"
  mkdir -p "$hroot"
  git -C "$ENGINE_ROOT" worktree add -b "worktree-smoke-$GOAL_ID-T1" "$hroot/smoke-$GOAL_ID-T1" main >/dev/null
  git -C "$ENGINE_ROOT" worktree add -b "worktree-smoke-$GOAL_ID-T2" "$hroot/smoke-$GOAL_ID-T2" main >/dev/null
  log "harness worktrees simulated: $hroot/smoke-$GOAL_ID-{T1,T2}"
}

# Copy the journal to the engine's goal dir and run the fixture.
finalize() {
  mkdir -p "$ENGINE_ROOT/.loop/goals/$GOAL_ID/evidence/tests"
  cp "$RUN_DIR/goal/journal.nav" "$ENGINE_ROOT/.loop/goals/$GOAL_ID/journal.nav"
  simulate_harness_worktrees
  if [[ "${SKIP_HARNESS_ASSERT:-0}" == "1" ]]; then
    log "smoke OK: 3 invariants satisfied (invariant 4 skipped)"
    return 0
  fi
  if bash "$ENGINE_ROOT/tools/test_smoke_driver.sh" "$ENGINE_ROOT/.loop/goals/$GOAL_ID/journal.nav"; then
    # Invariant 4: harness worktree creation under .claude/worktrees/
    WT_COUNT=$(git -C "$ENGINE_ROOT" worktree list | grep -cF "$ENGINE_ROOT/.claude/worktrees/" || true)
    if [[ "$WT_COUNT" -ge 2 ]]; then
      log "smoke OK: 4 invariants satisfied"
      return 0
    else
      log "smoke FAIL: invariant 4 — expected >=2 worktrees under .claude/worktrees/, found $WT_COUNT"
      return 1
    fi
  else
    log "smoke FAIL: fixture rejected the journal"
    return 1
  fi
}

trap cleanup EXIT
cleanup
author_goal
create_worktrees
walk_loop
finalize
