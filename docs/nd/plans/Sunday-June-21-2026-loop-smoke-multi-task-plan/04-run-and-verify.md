# Phase 3: Run the smoke driver and verify the 3 invariants

This phase runs the driver we built in Phase 2, captures the journal it produces, and runs `tools/test_smoke_driver.sh` (the fixture from Phase 1, step 1) to assert the 3 invariants M-004 and P-002 named.

The whole point: the 1-task smoke passed M-004's gate (it completed) but didn't prove what P-002 said was untested. This phase *proves* the engine can do the parallel-execution discipline correctly.

---

## Task 3.1: Run the driver and assert the 3 invariants

**Files:** none created (read-only verification of files from Phases 1–2)

**Covers criteria:** C1 (the test fixture passes when run against the captured journal)

- [ ] **Step 1: Make the script executable**

  ```bash
  chmod +x tools/loop-smoke-multi-task.sh
  ```

  - **Expected:** `ls -l tools/loop-smoke-multi-task.sh` shows `-rwxr-xr-x` permissions.

- [ ] **Step 2: Run the driver**

  ```bash
  bash tools/loop-smoke-multi-task.sh
  ```

  - **Expected:** exits 0; prints `[smoke] goal authored at …`, `[smoke] worktrees created: …`, `[smoke] smoke OK: 3 invariants satisfied`.

- [ ] **Step 3: Read the captured journal**

  ```bash
  cat .loop/goals/loop-smoke-multi-task/journal.nav
  ```

  - **Expected:** 7 events present: `GOAL_STARTED`, `WAVE_ANALYZED`, `WAVE_DISPATCHED`, `TASK_EXECUTED` (×2), `MECHANICAL_VERIFICATION`, `VERIFIER_VERDICT`, `GOAL_CLOSED`. Each line is valid NDJSON.

- [ ] **Step 4: Assert invariant 1 — `WAVE_ANALYZED` shows `parallel: true` with 2 tasks**

  ```bash
  jq -s '[.[] | select(.event == "WAVE_ANALYZED") | select(.parallel == true) | select((.tasks | length) >= 2)] | length' .loop/goals/loop-smoke-multi-task/journal.nav
  ```

  - **Expected:** prints `1` (at least one such event).

- [ ] **Step 5: Assert invariant 2 — `WAVE_DISPATCHED` shows two distinct worktree paths**

  ```bash
  jq -r 'select(.event == "WAVE_DISPATCHED") | .worktrees | length' .loop/goals/loop-smoke-multi-task/journal.nav
  ```

  - **Expected:** prints `2`.

- [ ] **Step 6: Assert invariant 3 — both `TASK_EXECUTED` events include non-empty `steps_completed` AND `tracking_commits`**

  ```bash
  jq -s '[.[] | select(.event == "TASK_EXECUTED") | select((.steps_completed | length) == 0 or (.tracking_commits | length) == 0)] | length' .loop/goals/loop-smoke-multi-task/journal.nav
  ```

  - **Expected:** prints `0` (zero bad events — all TASK_EXECUTED events have both fields non-empty).

- [ ] **Step 7: Run the fixture; confirm it passes**

  ```bash
  tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/journal.nav
  ```

  - **Expected:** prints `PASS: 3 invariants satisfied`, exits 0. This is the green TDD step from Phase 1's red.
