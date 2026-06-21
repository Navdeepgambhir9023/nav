# loop-smoke-multi-task contract

## Goal

**goal_id:** loop-smoke-multi-task
**title:** Multi-task parallel smoke test fixture
**taxonomy:** engineering
**execution_mode:** standard
**completion_mode:** prototype
**confidence_threshold:** 0.5

## Business outcome

Drive /loop end-to-end on a 2-task goal with disjoint scope_paths and a consumes edge, in real worktrees, via real subagent dispatch. Goal is the test fixture, not the deliverable.

## Budgets

- **tokens:** 30000
- **loops:** 5
- **retries_per_task:** 1
- **wall_clock_minutes:** 15

## Acceptance criteria

- **C1** (mandatory): tools/loop-smoke-multi-task.sh exists, is executable, and exits 0 when run.
  - **verification_method:** command
  - **verification_target:** tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/journal.nav
  - **expected:** exit_code 0, stdout_contains "PASS: 3 invariants satisfied"

## Verification commands

- **V1:** tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/journal.nav
  - **captures_to:** evidence/tests/invariants.txt