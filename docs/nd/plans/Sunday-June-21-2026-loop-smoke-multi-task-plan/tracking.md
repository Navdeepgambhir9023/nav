# Tracking: Multi-Task Parallel Smoke Test

> **Owner:** executing agent. **Update cadence:** after every step. **Commit:** every update.

- [x] **Phase 1: Author test fixture and contract** — see [01-author-test-fixture-and-contract.md](./01-author-test-fixture-and-contract.md)
  - [x] Task 1.1: Write `contract.json` for `loop-smoke-multi-task` goal
    - [x] Step 1: Write the failing fixture (test_smoke_driver.sh that asserts 3 invariants)
    - [x] Step 2: Run fixture to verify it fails (no driver yet)
    - [x] Step 3: Write `contract.json` and `contract.md` for the smoke goal
    - [x] Step 4: Commit contract artifacts
    - [x] Step 5: Update tracking.md

- [x] **Phase 2: Author plan folder** — see [02-author-plan-folder.md](./02-author-plan-folder.md)
  - [x] Task 1.2: Write the schema 2 plan folder for the smoke goal
    - [x] Step 1: Write `plan/00-overview.md` (frontmatter + body, 2 tasks, disjoint scope_paths, consumes edge)
    - [x] Step 2: Write `plan/01-task-A-add-types-helper.md` (TDD steps for the dependency-producing task)
    - [x] Step 3: Write `plan/02-task-B-add-scripts-helper.md` (TDD steps for the dependency-consuming task)
    - [x] Step 4: Write `plan/tracking.md` (empty checkboxes for every step)
    - [x] Step 5: Commit plan folder
    - [x] Step 6: Update tracking.md

- [x] **Phase 3: Build `tools/loop-smoke-multi-task.sh`** — see [03-build-smoke-driver.md](./03-build-smoke-driver.md)
  - [x] Task 2.1: Author the driver script
    - [x] Step 1: Write the script skeleton with `set -euo pipefail` and the goal-creation helpers
    - [x] Step 2: Add worktree creation (`git worktree add` for two parallel worktrees)
    - [x] Step 3: Add the /loop state machine walker (read SKILL.md, follow steps 1–31)
    - [x] Step 4: Add the journal capture and invariant assertions
    - [x] Step 5: Make the script idempotent (cleanup on re-run, fresh goal on each run)
    - [x] Step 6: Commit the driver

- [x] **Phase 4: Run the smoke driver and verify the 3 invariants** — see [04-run-and-verify.md](./04-run-and-verify.md)
  - [x] Task 3.1: Run the driver
    - [x] Step 1: Make the script executable
    - [x] Step 2: Run it
    - [x] Step 3: Read the captured journal
    - [x] Step 4: Assert invariant 1 — `WAVE_ANALYZED` shows `parallel: true` with 2 tasks
    - [x] Step 5: Assert invariant 2 — `WAVE_DISPATCHED` shows two distinct worktree paths
    - [x] Step 6: Assert invariant 3 — both `TASK_EXECUTED` events include non-empty `steps_completed` AND `tracking_commits`
    - [x] Step 7: Run the fixture from task 1.1 step 1; confirm it now passes

- [x] **Phase 5: Cleanup, commit, update memory** — see [05-cleanup-and-finalize.md](./05-cleanup-and-finalize.md)
  - [x] Task 4.1: Cleanup throwaway goal and worktrees
  - [x] Task 4.2: Update `.loop/memory/mistakes.nav` (close M-004 with the new driver's evidence)
  - [x] Task 4.3: Update `.loop/memory/patterns.md` (close P-002 with the same)
  - [x] Task 4.4: Final atomic commit
