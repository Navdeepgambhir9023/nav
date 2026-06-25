# Phase 1: Wire `/loop` onto worktree + headless + drift check

Slice 1 from the spec. Three coordinated changes:
1. The planning-boundary drift check (spec §1.3 / AC-11) — three pairwise consistency checks
2. Replace `/loop`'s custom worktree plumbing with the harness's `isolation: worktree` (AC-1)
3. Headless `claude -p` invocation for batch mode (AC-2)

## Task 1.1: Author the planning-boundary drift check (`tools/drift_check.py`)

**Files:**
- Create: `tools/drift_check.py`

- [ ] **Step 1: Write the failing test**
  - Create: `tests/tools/test_drift_check.py`
  - What: three test functions, one per check. Each takes a fixture directory and asserts the check returns the expected `(passed: bool, drift: Optional[Drift])` tuple. Fixtures live under `tests/tools/fixtures/drift/` and will be authored in Task 1.2.
  - Run: `python3 -m pytest tests/tools/test_drift_check.py -v`
  - Expected: FAIL with "module 'tools.drift_check' has no attribute 'check_spec_contract'"
- [ ] **Step 2: Implement `check_spec_contract`**
  - What: a function that takes `(goal_dir, contract_path, kb_root)` and returns `(passed, drift)`. For each `mandatory` criterion in `contract.json`, verify the criterion's `verification_method.command` (if any) exists and the criterion's `evidence_required` files (if any) still exist. If `kb/rules.md` was edited after `contract.json.created_at`, verify the criterion that references it still traces to a live paragraph.
  - Pure function of file contents and mtimes — no LLM.
- [ ] **Step 3: Implement `check_plan_contract`**
  - What: takes `(plan_overview_path, contract_path)`. Reads `00-overview.md` frontmatter's `tasks[].covers_criteria[]` and verifies every entry matches a `mandatory` criterion in `contract.json`. Verifies every `mandatory` criterion is covered by ≥1 task.
- [ ] **Step 4: Implement `check_phase_file_task`**
  - What: takes `(plan_dir)`. For each task in `00-overview.md` frontmatter, reads its `phase_file` and asserts the phase file's steps (the `- [ ]` items) collectively cover the keywords in the task's `acceptance` paragraph. Heuristic match (≥1 step mentions each accept-noun), not semantic — drift detection is for *missing* coverage, not *wrong* coverage.
- [ ] **Step 5: Implement the CLI entry point**
  - What: `python3 tools/drift_check.py <goal_dir>` — runs all three checks, prints results, exits 0 on pass / 2 on drift detected.
  - Run: `python3 tools/drift_check.py tests/tools/fixtures/drift/clean-goal`
  - Expected: "3/3 checks passed", exit 0
- [ ] **Step 6: Run the test to verify it passes**
  - Run: `python3 -m pytest tests/tools/test_drift_check.py -v`
  - Expected: 3 tests pass
- [ ] **Step 7: Commit**
```bash
git add tools/drift_check.py tests/tools/test_drift_check.py
git commit -m "feat(plan): add planning-boundary drift check (spec §1.3, AC-11)"
```

## Task 1.2: Author the drift-check smoke (`tools/test_drift_check.sh`) with three fixture scenarios (AC-11)

**Files:**
- Create: `tools/test_drift_check.sh`
- Create: `tests/tools/fixtures/drift/clean-goal/` (control fixture)
- Create: `tests/tools/fixtures/drift/spec-contract-drift/` (fixture 1)
- Create: `tests/tools/fixtures/drift/plan-contract-drift/` (fixture 2)
- Create: `tests/tools/fixtures/drift/phase-file-task-drift/` (fixture 3)

- [ ] **Step 1: Author the clean-goal fixture**
  - What: a goal with `contract.json` containing 2 `mandatory` criteria (one with a verification_command pointing to `kb/rules.md`, one referencing `Tools.Linter.v1` as an `evidence_required` artifact), a plan `00-overview.md` with both criteria in `covers_criteria[]`, and matching phase files.
  - Run: `python3 tools/drift_check.py tests/tools/fixtures/drift/clean-goal`
  - Expected: exit 0
- [ ] **Step 2: Author the spec-contract-drift fixture**
  - What: clone clean-goal, then `touch -d "1 hour ago" kb/rules.md` *before* `contract.json.created_at` (i.e., `kb/rules.md` is older than the contract, simulating a stale upstream). Wait — that's the wrong direction. The actual drift case: a `mandatory` criterion references a file that no longer exists. Delete the `verification_command`'s target file. Or: edit `kb/rules.md` such that the paragraph the criterion references is gone (replace the anchor text).
  - Run: `python3 tools/drift_check.py tests/tools/fixtures/drift/spec-contract-drift`
  - Expected: exit 2, drift reported on the spec↔contract check, with file:line of the changed upstream
- [ ] **Step 3: Author the plan-contract-drift fixture**
  - What: clone clean-goal, then add a `covers_criteria: ["C-NONEXISTENT"]` entry to one of the tasks in `00-overview.md` frontmatter.
  - Run: `python3 tools/drift_check.py tests/tools/fixtures/drift/plan-contract-drift`
  - Expected: exit 2, drift reported on the plan↔contract check
- [ ] **Step 4: Author the phase-file-task-drift fixture**
  - What: clone clean-goal, then in one task's phase file, replace the step that implements the `acceptance` noun with a step that does something unrelated (e.g., the acceptance says "implement Button.tsx with `variant: 'primary' | 'secondary'`" but the phase file only has steps for setting up tsconfig).
  - Run: `python3 tools/drift_check.py tests/tools/fixtures/drift/phase-file-task-drift`
  - Expected: exit 2, drift reported on the phase-file↔task check
- [ ] **Step 5: Wrap all four runs in `tools/test_drift_check.sh`**
  - What: bash script that runs the clean fixture (expects pass) and the three drift fixtures (each expects fail with the specific check name), prints a summary, exits non-zero on any unexpected result.
  - Run: `bash tools/test_drift_check.sh`
  - Expected: "1 passed, 3 drifted (each detected correctly)", exit 0
- [ ] **Step 6: Re-run after fixing each drift to assert recovery**
  - What: extend the script with a second pass — for each drift fixture, apply the obvious fix (re-add the deleted criterion, remove the orphan `covers_criteria`, restore the phase file step), re-run the check, assert it now passes.
  - Run: `bash tools/test_drift_check.sh`
  - Expected: "1 passed, 3 drifted, 3 recovered", exit 0
- [ ] **Step 7: Commit**
```bash
git add tools/test_drift_check.sh tests/tools/fixtures/drift/
git commit -m "test(plan): drift-check smoke with 3 fixtures + recovery (AC-11)"
```

## Task 1.3: Add the drift-check step to `/plan` SKILL.md (after self-review, before handoff)

**Files:**
- Modify: `skills/plan/SKILL.md` — add a new section "### 10b. Drift Check" between "10. Self-Review" and "11. Hand Off"

- [ ] **Step 1: Add the step text**
  - What: a 12-line section that says: (1) run `python3 tools/drift_check.py <goal_dir>`, (2) on exit 0 proceed to handoff, (3) on exit 2 halt and surface the drift to the founder with the specific file:line and proposed fix (RECONTRACT / plan amend / upstream rollback), (4) profile-level exception: prototype mode may skip for trivial goals, (5) append a `DRIFT_CHECK_PASSED` or `DRIFT_CHECK_FAILED` event to `journal.nav`.
- [ ] **Step 2: Verify the SKILL is still parseable**
  - Run: `head -3 skills/plan/SKILL.md`
  - Expected: frontmatter intact
- [ ] **Step 3: Commit**
```bash
git add skills/plan/SKILL.md
git commit -m "feat(plan): add drift-check step after self-review (spec §1.3)"
```

## Task 1.4: Add the drift-check re-run to `/loop` SKILL.md state-load (every restart)

**Files:**
- Modify: `skills/loop/SKILL.md` — add a new step 6 between the current "5. Check budgets" and "6. Check interrupt signal"

- [ ] **Step 1: Add the step text**
  - What: a 6-line step that says: at every `/loop` restart, run `python3 tools/drift_check.py <goal_dir>`. On exit 2, halt with `BLOCKED:DRIFT` (new class), notify founder. On exit 0, proceed. Append `DRIFT_CHECK_RERUN_PASSED` or `DRIFT_CHECK_RERUN_FAILED` to `journal.nav`.
- [ ] **Step 2: Verify the SKILL is still parseable**
  - Run: `head -3 skills/loop/SKILL.md`
  - Expected: frontmatter intact
- [ ] **Step 3: Commit**
```bash
git add skills/loop/SKILL.md
git commit -m "feat(loop): re-run drift-check on every state-load (spec §1.3)"
```

## Task 1.5: Rewrite `skills/loop/SKILL.md` — replace custom worktree plumbing with `isolation: worktree` declaration

**Files:**
- Modify: `skills/loop/SKILL.md` — rewrite step 11 (Dispatch Wave) and step 12 (Serial task)

- [ ] **Step 1: Update step 11**
  - What: change the language from "create a worktree (`git worktree add`), dispatch executor subagent" to "declare each parallel-eligible task as a Claude Code subagent with `isolation: worktree` (the harness creates the worktree at `<repo-root>/.claude/worktrees/<task-id>/` on a `worktree-<task-id>` branch; Nav declares the intent, the harness does the plumbing). Founder runs `git worktree list` (or `ls .claude/worktrees/`) to inspect."
- [ ] **Step 2: Update step 12**
  - What: same treatment for serial tasks — they run in the main checkout unless the contract explicitly says otherwise.
- [ ] **Step 3: Verify the SKILL is still parseable**
  - Run: `head -3 skills/loop/SKILL.md`
  - Expected: frontmatter intact
- [ ] **Step 4: Commit**
```bash
git add skills/loop/SKILL.md
git commit -m "refactor(loop): declare isolation:worktree; remove custom worktree plumbing (AC-1)"
```

## Task 1.6: Extend `tools/loop-smoke-multi-task.sh` to assert harness worktree creation via `git worktree list` (AC-1)

**Files:**
- Modify: `tools/loop-smoke-multi-task.sh`

- [ ] **Step 1: Add the worktree assertion**
  - What: after the existing 3-invariant assertions, add a 4th: `git worktree list | grep -c ".claude/worktrees/"` must be ≥ 2 after dispatching 2 parallel tasks.
- [ ] **Step 2: Run the smoke**
  - Run: `bash tools/loop-smoke-multi-task.sh`
  - Expected: 4/4 invariants asserted, exit 0
- [ ] **Step 3: Commit**
```bash
git add tools/loop-smoke-multi-task.sh
git commit -m "test(loop): assert harness worktree creation in multi-task smoke (AC-1)"
```

## Task 1.7: Author `tools/loop-smoke-headless.sh` — runs `/loop` headlessly via `claude -p` and parses JSONL (AC-2)

**Files:**
- Create: `tools/loop-smoke-headless.sh`

- [ ] **Step 1: Author the smoke**
  - What: bash script that picks an existing closed goal (use `mini-migration-goal`), invokes `claude -p --bare --output-format stream-json --json-schema <schema> /loop <goal-id>`, captures stdout, parses line-by-line as JSONL, asserts: (a) every line is valid JSON, (b) the schema matches the expected shape (task dispatch events, tracking events, verdict events), (c) the journal event count is non-zero, (d) no line contains a parse error.
- [ ] **Step 2: Run the smoke**
  - Run: `bash tools/loop-smoke-headless.sh`
  - Expected: "JSONL parsed cleanly, N events", exit 0
- [ ] **Step 3: Commit**
```bash
git add tools/loop-smoke-headless.sh
git commit -m "test(loop): headless smoke via claude -p with JSONL parse (AC-2)"
```

## Task 1.8: Update `scripts/loop_smoke.py` for the new headless invocation

**Files:**
- Modify: `scripts/loop_smoke.py`

- [ ] **Step 1: Update the invocation**
  - What: change the `claude` invocation from the legacy form to the headless form (matching Task 1.7's bash script). Same JSONL parse, same exit codes.
- [ ] **Step 2: Run the smoke**
  - Run: `python3 scripts/loop_smoke.py --goal mini-migration-goal`
  - Expected: "headless invocation parsed cleanly", exit 0
- [ ] **Step 3: Commit**
```bash
git add scripts/loop_smoke.py
git commit -m "refactor(loop): update loop_smoke.py for headless claude -p invocation"
```

## Task 1.9: Regression — re-run all eight closed goals through the new dispatcher; assert each still closes

**Files:**
- Create: `tools/test_loop_regression.sh`

- [ ] **Step 1: Author the regression script**
  - What: bash script that iterates over the eight closed goal ids (`mini-migration-goal`, `smoke-test-loop`, `throwaway-test-goal`, `case-a-incomplete`, `case-b-blocked-dep`, `case-c-blocked-scope`, `case-d-stale-evidence`, `loop-smoke-multi-task`), runs `tools/loop-smoke-multi-task.sh` against each in a fixture mode (re-using the existing per-goal fixtures), asserts each closes with the same `verifier_verdict` as registered in `.loop/registry.json`.
- [ ] **Step 2: Run the regression**
  - Run: `bash tools/test_loop_regression.sh`
  - Expected: "8/8 closed goals still close with new dispatcher", exit 0
- [ ] **Step 3: Commit**
```bash
git add tools/test_loop_regression.sh
git commit -m "test(loop): regression for 8 closed goals against new dispatcher (AC-7)"
```

## Task 1.10: Update `.gitignore` — add `.claude/worktrees/`

**Files:**
- Modify: `.gitignore` — add `.claude/worktrees/` (the harness default worktree location; Nav does not override it per spec §4.3 Slice 1)

- [ ] **Step 1: Add the line**
  - Run: append `.claude/worktrees/` to `.gitignore` (one line, comment above explaining why: "Harness worktrees at default location; founder uses `git worktree list` to inspect")
  - Verify: `tail -5 .gitignore`
  - Expected: the new line is at the bottom
- [ ] **Step 2: Commit**
```bash
git add .gitignore
git commit -m "chore(loop): gitignore harness worktree default location"
```
