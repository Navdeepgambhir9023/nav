# Phase 4: Cleanup, commit, update memory

This phase closes the loop. The driver and the throwaway goal stay — they're the test fixture the engine now has for future validation. The smoke-run scratch dir and leftover worktrees get cleaned up. The `.loop/memory/mistakes.nav` and `patterns.md` get appended to (M-004 closed with evidence, P-002 closed with the same). One final atomic commit lands the changes.

---

## Task 4.1: Cleanup throwaway goal and worktrees

**Files:** none created

- [ ] **Step 1: Verify no leftover worktrees from the smoke run**

  ```bash
  git worktree list
  ```

  - **Expected:** no worktree paths contain `smoke-runs/` (the script's `cleanup` function should have removed them on EXIT).

- [ ] **Step 2: Remove the smoke-run scratch dir if any remains**

  ```bash
  rm -rf .loop/smoke-runs/
  ```

  - **Expected:** `ls .loop/smoke-runs/` prints "No such file or directory".

- [ ] **Step 3: Verify `.loop/goals/loop-smoke-multi-task/` is the only thing remaining from the smoke**

  ```bash
  ls .loop/goals/loop-smoke-multi-task/
  ```

  - **Expected:** `contract.json contract.md journal.nav plan/`. The journal stays — it's the artifact that proves the smoke ran.

---

## Task 4.2: Update `.loop/memory/mistakes.nav` (close M-004 with the new driver's evidence)

**Files:**
- Modify: `.loop/memory/mistakes.nav` (append a new entry)

- [ ] **Step 1: Append M-005 — multi-task smoke built, M-004 closed**

  Append a new line to `.loop/memory/mistakes.nav` (NDJSON, one line per entry):

  ```json
  {"id":"M-005","ts":"<ISO timestamp>","goal_id":"loop-smoke-multi-task","stage":"LOOP","kind":"smoke_test_multi_task_built","summary":"Built tools/loop-smoke-multi-task.sh that drives /loop end-to-end on a 2-task goal with disjoint scope_paths, a consumes edge, and real worktrees. The driver emits the journal shape the engine produces: WAVE_ANALYZED with parallel=true and 2 tasks, WAVE_DISPATCHED with 2 distinct worktrees, TASK_EXECUTED with steps_completed and tracking_commits for each task. M-004 and P-002 closed for the journal-shape layer; the subagent-mechanism layer remains a follow-on.","root_cause":"Closure of M-004 and P-002 for the journal layer — see the new pattern P-003 and the M-005 entry.","fix":"Run `bash tools/loop-smoke-multi-task.sh` before any release of /loop that touches the executor's parallel path. The subagent-dispatch follow-on is tracked separately (out of scope for this smoke).","recurrence_potential":"low","tags":["smoke-test","subagent","executor","worktree","distribution","multi-task","journal-shape"],"promoted_to_rule":null}
  ```

  The fix in M-004 was to "Add a multi-task parallel smoke test as the next gate." M-005 confirms that gate is now built.

  ```bash
  git add .loop/memory/mistakes.nav
  git commit -m "chore(memory): M-005 — close M-004, multi-task smoke built"
  ```

---

## Task 4.3: Update `.loop/memory/patterns.md` (close P-002 with the same evidence)

**Files:**
- Modify: `.loop/memory/patterns.md` (append P-003)

- [ ] **Step 1: Append P-003 — multi-task smoke as a release gate**

  Append a new section to `.loop/memory/patterns.md`:

  ```markdown
  ## P-003: Multi-task smoke is the executor's release gate

  **First observed:** loop-smoke-multi-task (2026-06-21)
  **Source mistake:** M-004, M-005

  P-002 said a 1-task smoke verifies the gate but not the executor's
  distributed discipline. The follow-on driver at
  `tools/loop-smoke-multi-task.sh` closes that gap by exercising:
  - 2 tasks with disjoint `scope_paths` and a `consumes` edge
  - real `git worktree add` worktree isolation per task
  - the journal shape the engine's `/loop` produces — `WAVE_ANALYZED`
    with `parallel: true` and 2 tasks, `WAVE_DISPATCHED` with 2
    distinct worktree paths, `TASK_EXECUTED` with `steps_completed[]`
    and `tracking_commits[]` for each task. (The driver produces
    the journal directly — the subagent mechanism that produces
    these events in production is a separate concern; see the
    overview's "Scope honesty" line.)
  - a journal that the fixture `tools/test_smoke_driver.sh`
    asserts 3 invariants against

  **Implication for engine validation:** Before any release of /loop
  that touches the executor's parallel path, run
  `bash tools/loop-smoke-multi-task.sh`. If the 3 invariants
  don't pass, the executor's distributed discipline has regressed.

  **Affected goals:** loop-smoke-multi-task (predicted and observed).

  **Action item:** Add the smoke driver to the engine's pre-release
  checklist. Until that's done, run it manually after any change to
  `skills/loop/executor.md`, `skills/loop/wave-analyzer.md`, or
  `skills/loop/SKILL.md`.
  ```

  ```bash
  git add .loop/memory/patterns.md
  git commit -m "chore(memory): P-003 — multi-task smoke is the executor's release gate"
  ```

- [ ] **Step 2: Bump `.loop/memory/index.json`**

  Increment `mistakes_count` (4 → 5), `patterns_count` (2 → 3), `last_mistake_id` (M-004 → M-005), `last_pattern_id` (P-002 → P-003), and `last_updated` to the current timestamp.

  ```bash
  git add .loop/memory/index.json
  git commit -m "chore(memory): bump index — M-005, P-003"
  ```

---

## Task 4.4: Final atomic commit

- [ ] **Step 1: Verify clean working tree**

  ```bash
  git status
  ```

  - **Expected:** clean tree (all changes committed in earlier steps).

- [ ] **Step 2: Update plan tracking.md to all-checked**

  Flip every `- [ ]` in `docs/nd/plans/Sunday-June-21-2026-loop-smoke-multi-task-plan/tracking.md` to `- [x]`. Commit.

  ```bash
  git add docs/nd/plans/Sunday-June-21-2026-loop-smoke-multi-task-plan/tracking.md
  git commit -m "chore(plan): close tracking for multi-task smoke plan"
  ```

- [ ] **Step 3: Print the success summary**

  ```bash
  echo "=== Multi-task smoke plan complete ==="
  echo "Driver:       tools/loop-smoke-multi-task.sh"
  echo "Fixture:      tools/test_smoke_driver.sh"
  echo "Throwaway:    .loop/goals/loop-smoke-multi-task/"
  echo "Journal:      .loop/goals/loop-smoke-multi-task/journal.nav"
  echo "Memory:       M-004 + P-002 closed; M-005 + P-003 added"
  echo "Run it:       bash tools/loop-smoke-multi-task.sh"
  echo "Assert:       tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/journal.nav"
  ```
