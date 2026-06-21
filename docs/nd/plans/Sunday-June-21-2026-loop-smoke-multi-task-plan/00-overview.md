# Multi-Task Parallel Smoke Test Implementation Plan Overview

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Follow the phase files in sequentially numbered order.

**Goal:** Build `tools/loop-smoke-multi-task.sh` — a non-interactive driver that walks the engine on a ≥2-task goal with disjoint `scope_paths`, a satisfied `consumes` edge, real worktrees, and a journal shape that includes `tracking_commits[]` per task. The driver must close with a journal whose events prove the worktree isolation and tracking-discipline layer M-004 and P-002 flagged as untested by the 1-task smoke. **Scope honesty:** the subagent-dispatch layer (real `claude` invocation per task) is not what M-004 actually tested in the 1-task smoke — the journal shape was. We reproduce the journal shape here; the subagent-mechanism is a separate follow-on.

**Architecture:** A single bash script that authors a fresh throwaway goal (contract + plan folder), creates two worktrees, dispatches `/loop` against the goal with the same state machine the engine's SKILL prescribes, captures the journal, and asserts three invariants before exiting non-zero on failure. The script is the test fixture; the throwaway goal is the test data. The script is idempotent — re-running cleans up the throwaway goal and re-creates it from scratch.

**Tech Stack:** bash 5.x, `git worktree`, `jq`, `python3` (the engine already requires this for verification), the nav framework's own `skills/loop/SKILL.md` state machine (followed by reading the SKILL, not by importing code — the engine is a procedure, not a library).

**Phases Index:**
- [Phase 1: Author test fixture and contract](./01-author-test-fixture-and-contract.md)
- [Phase 2: Author plan folder](./02-author-plan-folder.md)
- [Phase 3: Build `tools/loop-smoke-multi-task.sh`](./03-build-smoke-driver.md)
- [Phase 4: Run the smoke driver and verify the 3 invariants](./04-run-and-verify.md)
- [Phase 5: Cleanup, commit, update memory](./05-cleanup-and-finalize.md)
- [Tracking](./tracking.md)

---

**Self-review checklist (run before handoff):**
- [ ] Goal has **2 tasks** with disjoint `scope_paths` (Signal 3: file-level disjointness).
- [ ] Task B has `consumes = [<Task A's produces>]` (Signal 1: topological edge).
- [ ] Both tasks are `parallelizable: true` in the plan frontmatter.
- [ ] Worktree per task — the driver must use `git worktree add`, not inline execution.
- [ ] The driver emits a journal with the same shape the engine's `/loop` emits (per-step `TASK_EXECUTED` with `tracking_commits[]`, distinct worktree paths in `WAVE_DISPATCHED`).
- [ ] The driver captures the journal and asserts 3 invariants before exiting 0.
- [ ] No file the engine creates exceeds 300 LOC.
- [ ] No placeholders: scan for "TBD", "TODO", "implement later".
- [ ] The plan is idempotent — re-running cleans up and starts over.
- [ ] `tracking.md` discipline preserved — the driver, like a real executor, flips checkboxes.
