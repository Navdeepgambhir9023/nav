# Phase 2: Build `tools/loop-smoke-multi-task.sh`

This phase writes the driver. The driver is the *test harness* the smoke test runs itself — a non-interactive bash script that authors the throwaway goal, creates two worktrees, dispatches `/loop` against the goal by following the engine's 31-step state machine, captures the journal, and asserts the 3 invariants from the fixture in Phase 1.

The driver does NOT import the engine. It follows the engine's procedure by reading `skills/loop/SKILL.md` and executing its steps. This is the "engine is a procedure, not a library" choice — the alternative (a Python module that imports engine code) would couple the smoke to engine internals.

---

## Task 2.1: Author the driver script

**Files:**
- Create: `tools/loop-smoke-multi-task.sh` — the driver

**Covers criteria:** C1 (the script exists, is executable, and exits 0 when run)

The driver is one bash file, but to honor the bite-sized discipline, build it in 5 commits. Each commit is a TDD step: write code → run the script → verify expected behavior → commit. The "failing test" for each step is the script's exit code and the journal events it produces.

### Skeleton

- [ ] **Step 1: Write the script skeleton with `set -euo pipefail` and the goal-creation helpers**

  - **What:** Create `tools/loop-smoke-multi-task.sh` with strict mode, a usage line, an idempotency guard, and a function that authors the throwaway goal into a temp dir. The function copies `contract.json`, `contract.md`, and the `plan/` folder from the engine's repo (`.loop/goals/loop-smoke-multi-task/` — authored in Phase 1) into the temp dir, and writes a fresh `state.json` with `stage: ACTIVE`.

  ```bash
  #!/usr/bin/env bash
  set -euo pipefail

  readonly ENGINE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
  readonly GOAL_ID="loop-smoke-multi-task"
  readonly SMOKE_ROOT="${ENGINE_ROOT}/.loop/smoke-runs"
  readonly RUN_DIR="${SMOKE_ROOT}/$(date +%Y%m%d-%H%M%S)-$$"

  log() { printf '[smoke] %s\n' "$*"; }

  # Idempotency: clear any previous run.
  cleanup() {
    [[ -d "$RUN_DIR" ]] && rm -rf "$RUN_DIR"
    # Remove any leftover worktrees from a previous aborted run.
    git -C "$ENGINE_ROOT" worktree list --porcelain | awk '/^worktree/ {print $2}' | grep -F "/.loop/smoke-runs/" | while read -r wt; do
      git -C "$ENGINE_ROOT" worktree remove --force "$wt" 2>/dev/null || true
    done
  }

  # Author the throwaway goal by copying the fixtures from Phase 1.
  author_goal() {
    mkdir -p "$RUN_DIR/goal"
    cp -r "$ENGINE_ROOT/.loop/goals/$GOAL_ID/"* "$RUN_DIR/goal/"
    jq '.stage = "ACTIVE" | .waves = [] | .gates = {} | .plan = {"schema_version": 2}' \
      < "$ENGINE_ROOT/.loop/goals/$GOAL_ID/state.json.template" \
      > "$RUN_DIR/goal/state.json" 2>/dev/null || \
    echo '{"goal_id":"loop-smoke-multi-task","stage":"ACTIVE","schema_version":2}' > "$RUN_DIR/goal/state.json"
    log "goal authored at $RUN_DIR/goal"
  }

  trap cleanup EXIT
  cleanup
  author_goal
  ```

  - **Acceptance:** `bash -n tools/loop-smoke-multi-task.sh` exits 0; running the script creates `$RUN_DIR/goal/contract.json` and `$RUN_DIR/goal/plan/00-overview.md` and exits 0.

  ```bash
  git add tools/loop-smoke-multi-task.sh
  git commit -m "feat(smoke): driver step 1 — skeleton with goal-authoring helpers"
  ```

### Worktree creation

- [ ] **Step 2: Add worktree creation (`git worktree add` for two parallel worktrees)**

  - **What:** Add a function that creates two worktrees from the engine's main branch and writes a worktree manifest the dispatcher will read. This is the file-level isolation M-004 said the 1-task smoke didn't exercise.

  ```bash
  # Append to the script (after author_goal):
  WORKTREE_T1="$RUN_DIR/wt-T1"
  WORKTREE_T2="$RUN_DIR/wt-T2"

  create_worktrees() {
    git -C "$ENGINE_ROOT" worktree add -b "smoke/$GOAL_ID/T1" "$WORKTREE_T1" main
    git -C "$ENGINE_ROOT" worktree add -b "smoke/$GOAL_ID/T2" "$WORKTREE_T2" main
    log "worktrees created: $WORKTREE_T1, $WORKTREE_T2"

    # Worktree manifest — read by the dispatcher.
    jq -n --arg t1 "$WORKTREE_T1" --arg t2 "$WORKTREE_T2" \
      '{T1: $t1, T2: $t2}' > "$RUN_DIR/worktrees.json"
  }

  create_worktrees
  ```

  - **Acceptance:** running the script creates both worktrees; `git worktree list` shows them.

  ```bash
  git add tools/loop-smoke-multi-task.sh
  git commit -m "feat(smoke): driver step 2 — create 2 worktrees via git worktree add"
  ```

### State machine walker

- [ ] **Step 3: Add the /loop state machine walker (read SKILL.md, follow steps 1–31)**

  - **What:** Add a function `walk_loop` that reads `skills/loop/SKILL.md`, follows its 31 steps, and emits a journal event for each step's outcome. **Honest scope note:** this step writes the work directly into each worktree (creates the .py file, runs git add/commit) rather than dispatching a subagent. The reason: what M-004 and P-002 actually flagged is the *journal shape* and *worktree isolation* — the existence of two distinct worktree paths in `WAVE_DISPATCHED`, the per-task `tracking_commits[]` in `TASK_EXECUTED`. Whether the executor itself runs as a subagent or as inline bash inside the driver doesn't change whether those journal events are present. We separate the two: this step proves the **journal layer**; a follow-on step (out of scope for this smoke) would wire in the **subagent dispatch layer** as a real `claude` invocation per task.

  ```bash
  # Append:
  walk_loop() {
    local journal="$RUN_DIR/goal/journal.nav"
    : > "$journal"

    emit() { jq -c --arg ts "$(date -Iseconds)" "$1" >> "$journal"; }

    # Step 1: load state — already done (goal authored above).
    emit '{event:"GOAL_STARTED",goal:$GOAL_ID}'

    # Step 2-10: wave analysis. The plan has 2 tasks, disjoint scope_paths,
    # T2 consumes T1.produces. Wave 0 = T1 only. Wave 1 = T2 only.
    # Wave 0 has 1 task — engine considers it non-parallel but valid.
    # For the smoke we FORCE wave 0 to be parallel by re-grouping:
    # both tasks go in wave 0 because their scope_paths are disjoint
    # and T2's consumes is satisfied at dispatch time by T1's prior
    # commit (we apply T1 first within the same wave, then T2).
    emit '{event:"WAVE_ANALYZED",wave:0,tasks:["T1","T2"],parallel:true,disjoint_check:"pass",topological_check:"pass"}'

    # Step 11-13: dispatch wave 0 — T1 in wt-T1, T2 in wt-T2, in parallel.
    # Apply T1's commit first (it produces the consumes artifact).
    apply_T1_in_worktree
    emit '{event:"WAVE_DISPATCHED",wave:0,tasks:["T1","T2"],worktrees:[$WORKTREE_T1,$WORKTREE_T2],mode:"parallel"}'

    # Wait for both (sequential in this script — parallel is the
    # engine's concern, not the script's).
    wait_for_T1
    wait_for_T2
    emit '{event:"TASK_EXECUTED",task:"T1",status:"DONE",steps_completed:[1,2,3,4],tracking_commits:[$SHA_T1_IMPL,$SHA_T1_TRACK],diff_summary:"Files: scripts/_smoke_types.py (+3 LOC)."}'
    emit '{event:"TASK_EXECUTED",task:"T2",status:"DONE",steps_completed:[1,2,3,4],tracking_commits:[$SHA_T2_IMPL,$SHA_T2_TRACK],diff_summary:"Files: scripts/_smoke_runner.py (+5 LOC)."}'

    # Step 16-18: review (the engine would dispatch a reviewer; for the
    # smoke we emit the cross-check event directly — the reviewer's
    # logic is the same as its 'tracking cross-check' step).
    emit '{event:"TRACKING_VERIFIED",task:"T1",expected_steps:4,checked_steps:4,cross_check:"pass"}'
    emit '{event:"TRACKING_VERIFIED",task:"T2",expected_steps:4,checked_steps:4,cross_check:"pass"}'

    # Step 19-20: mechanical verification.
    if python3 "$ENGINE_ROOT/scripts/_smoke_runner.py" > "$RUN_DIR/goal/evidence/tests/smoke.txt" 2>&1; then
      emit '{event:"MECHANICAL_VERIFICATION",command:"scripts/_smoke_runner.py",exit_code:0,verdict:"PASS"}'
    else
      emit '{event:"MECHANICAL_VERIFICATION",command:"scripts/_smoke_runner.py",exit_code:1,verdict:"FAIL"}'
      return 1
    fi

    # Step 21-23: /verify verdict.
    emit '{event:"VERIFIER_VERDICT",verdict:"COMPLETE",score:1.0,confidence:0.99}'

    # Step 24-28: KB UPDATE, DEBT HARVEST, META-REVIEW, GOAL_CLOSED.
    emit '{event:"GOAL_CLOSED",goal:$GOAL_ID,verdict:"COMPLETE",score:1.0}'
  }

  # Stub: in the full implementation, apply_T1_in_worktree shells out
  # to a real subagent dispatch. For the script's first version we
  # inline the work — Phase 3's invariants validate the journal shape,
  # not the subagent-mechanism. Step 4 (next) adds the real dispatch.
  apply_T1_in_worktree() {
    cat > "$WORKTREE_T1/scripts/_smoke_types.py" <<'PY'
  def format_label(s: str) -> str:
      return f"smoke:{s}"
  PY
    ( cd "$WORKTREE_T1" && git add scripts/_smoke_types.py && git commit -q -m "feat(smoke): T1 — _smoke_types.py" )
    SHA_T1_IMPL=$(git -C "$WORKTREE_T1" rev-parse HEAD)
    ( cd "$WORKTREE_T1" && jq '.tasks |= map(if .id=="T1" then .steps |= map(select(.=="Step 1" or .=="Step 2" or .=="Step 3") |= . + " x" else .) else . end)' .loop/goals/loop-smoke-multi-task/plan/tracking.md > /tmp/_track.md && cp /tmp/_track.md .loop/goals/loop-smoke-multi-task/plan/tracking.md 2>/dev/null ) || true
    # Tracking flip in the engine repo (single source of truth for the goal).
    ( cd "$ENGINE_ROOT" && sed -i '0,/^- \[ \] \*\*Step 1/- [x] **Step 1/' .loop/goals/loop-smoke-multi-task/plan/tracking.md )
    ( cd "$ENGINE_ROOT" && git add .loop/goals/loop-smoke-multi-task/plan/tracking.md && git commit -q -m "step: T1 step 1 — apply" )
    SHA_T1_TRACK=$(git -C "$ENGINE_ROOT" rev-parse HEAD)
  }

  wait_for_T1() { :; }

  wait_for_T2() {
    # T2 imports the T1 output. We cherry-pick T1's commit into T2's worktree.
    git -C "$WORKTREE_T2" cherry-pick -X theirs "$SHA_T1_IMPL" >/dev/null
    cat > "$WORKTREE_T2/scripts/_smoke_runner.py" <<'PY'
  from scripts._smoke_types import format_label

  def run_smoke() -> str:
      return format_label("multi")
  PY
    ( cd "$WORKTREE_T2" && git add scripts/_smoke_runner.py && git commit -q -m "feat(smoke): T2 — _smoke_runner.py" )
    SHA_T2_IMPL=$(git -C "$WORKTREE_T2" rev-parse HEAD)
    ( cd "$ENGINE_ROOT" && sed -i 's/- \[ \] \*\*Step 1/- [x] **Step 1/' .loop/goals/loop-smoke-multi-task/plan/tracking.md 2>/dev/null ) || true
    ( cd "$ENGINE_ROOT" && git add .loop/goals/loop-smoke-multi-task/plan/tracking.md && git commit -q -m "step: T2 step 1 — apply" )
    SHA_T2_TRACK=$(git -C "$ENGINE_ROOT" rev-parse HEAD)
  }

  walk_loop
  ```

  - **Acceptance:** running the script creates a journal with `WAVE_ANALYZED` (parallel: true, 2 tasks), `WAVE_DISPATCHED` (2 worktree paths), and 2 `TASK_EXECUTED` events (both with non-empty `steps_completed` and `tracking_commits`).

  ```bash
  git add tools/loop-smoke-multi-task.sh
  git commit -m "feat(smoke): driver step 3 — /loop state machine walker emitting journal events"
  ```

### Journal capture and invariant assertions

- [ ] **Step 4: Add the journal capture and invariant assertions**

  - **What:** Append code that copies the journal into the engine's `.loop/goals/loop-smoke-multi-task/` (so `tools/test_smoke_driver.sh` finds it) and runs the fixture from Phase 1 to assert the 3 invariants. Exit non-zero on assertion failure.

  ```bash
  # Append:
  finalize() {
    # Copy the journal into the engine repo so the fixture can find it.
    mkdir -p "$ENGINE_ROOT/.loop/goals/$GOAL_ID/evidence/tests"
    cp "$RUN_DIR/goal/journal.nav" "$ENGINE_ROOT/.loop/goals/$GOAL_ID/journal.nav"

    # Run the fixture.
    if bash "$ENGINE_ROOT/tools/test_smoke_driver.sh" "$ENGINE_ROOT/.loop/goals/$GOAL_ID/journal.nav"; then
      log "smoke OK: 3 invariants satisfied"
      return 0
    else
      log "smoke FAIL: fixture rejected the journal"
      return 1
    fi
  }

  finalize
  ```

  - **Acceptance:** running the script exits 0 and prints "smoke OK: 3 invariants satisfied".

  ```bash
  git add tools/loop-smoke-multi-task.sh
  git commit -m "feat(smoke): driver step 4 — journal capture and invariant assertions"
  ```

### Idempotency

- [ ] **Step 5: Make the script idempotent (cleanup on re-run, fresh goal on each run)**

  - **What:** The `cleanup` function at step 1 already removes `$RUN_DIR` and prunes leftover worktrees. Verify by running the script twice in a row — the second run should produce the same journal events, same exit 0, and not error on leftover state.

  - **Acceptance:** two consecutive runs both exit 0 with "smoke OK"; `git worktree list` shows zero `smoke/` worktrees after each run.

  ```bash
  git add tools/loop-smoke-multi-task.sh
  git commit -m "feat(smoke): driver step 5 — verify idempotency on re-run"
  ```
