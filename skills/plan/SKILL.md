---
name: plan
description: Use after /goal has produced an ACTIVE contract and before /loop dispatches work. Decomposes the contract into a foldered plan of phases, each containing tasks broken into bite-sized TDD steps, with a live tracking ledger the executor fills as it works.
metadata:
  version: 1
  author: nav
  tags: [decompose, dag, plan]
  entrypoints: [plan_decompose]
---

## Before You Start — Read Memory

Before decomposing the contract:

1. **Read `.loop/memory/rules.md`** in full. Mandatory constraints distilled from prior mistakes.
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`) AND `.loop/memory/patterns.md` for any pattern or prior mistake that bears on the current goal (e.g. P-001 — wave-analyzer does not check transitive require targets). Note any `kind` or `tags` that match the work you're about to do.
3. **Read `kb/rules.md`** in full. R-001–R-004 are the project's mandatory codebase-quality rules. Every task in the plan must respect them; the self-review will refuse to write a plan that violates them.
If any rule or recent mistake matches the task at hand, surface it to the founder before writing the plan. Memory is not advisory.

# Plan — From Contract to Workable Plan Folder

The `/plan` skill decomposes an ACTIVE contract into a **plan folder** that `/loop` can dispatch — one task per executor, broken into bite-sized TDD steps, with a live tracking ledger the executor fills as it works. The plan folder is the *only* input the engine reads to know what work exists, in what order, with what dependencies, and what discipline the executor must follow.

`/goal` writes the contract. `/plan` writes the plan folder. **`/loop` reads `00-overview.md`, dispatches from phase files, and watches `tracking.md` for progress.**

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT dispatch any executor. `/plan` is read-only on source and write-only on the plan folder + `state.json.plan_status`. Work begins only after `/plan` exits.
- Do NOT modify the contract. If the contract is missing criteria, ambiguous, or unreachable as written, return to `/goal` for RECONTRACT — do not silently narrow scope.
- Every task in the plan must declare `produces[]`, `consumes[]`, `scope_paths[]`, `phase_file`, `acceptance`, and `covers_criteria[]`. A task with empty `produces/consumes` is allowed (terminal task) but `acceptance` and `covers_criteria` are always required.
- Every `mandatory` criterion in `contract.json` must be `covered` by at least one task. Uncovered criteria → plan invalid; return to intake.
- The plan is a **folder** at `.loop/goals/<goal-id>/plan/`, not a single file. Wave-analyzer reads `00-overview.md`; executors read their assigned phase file; `/loop` reads `tracking.md` for resume.
- Maximum 10 phase files per plan. More phases than that = the goal is too big; return to `/goal` for decomposition.
</HARD-GATE>

## Anti-Pattern: "Just Ship the Plan"

The plan looks authoritative the moment the folder exists, but a plan that doesn't match the contract — or that doesn't enforce discipline on the executor — produces work that passes the engine and fails the gate. Four things go wrong in practice:

- **Uncovered criteria** — the contract says "p95 < 2s @ 50k" but no task produces a benchmark. The verifier sees a green plan and a missing artifact and emits `UNVERIFIED`.
- **Phantom dependencies** — a task says `consumes: [Foo]` but Foo is never produced. The wave-analyzer can't schedule. The executor hits a missing artifact and returns `BLOCKED:DEP`.
- **Vague acceptance** — "make it better" is not acceptance. The executor returns DONE; the reviewer has no rubric; the verifier has no evidence.
- **Undisciplined steps** — the phase file is a wish list, not a procedure. The executor skips the test, combines three steps into one commit, never updates `tracking.md`. `/loop` has no way to know what got done. Restart-resume is impossible.
`/plan` is the last place to catch these before they cascade into wasted waves.

## Process Summary

1. **Scope + global rules check** — verify the contract is single-subsystem; verify `CLAUDE.md` exists; check for legacy `plan.md` and offer migration
2. **Load contract + memory + KB rules** — read `contract.json`, profile, resources, learning memory, similar prior plans, `kb/rules.md`
3. **Decompose** — group work into task-sized units; declare produces/consumes/scope_paths
4. **Map criteria** — every mandatory criterion covered by ≥1 task
5. **Group into phases** — 1–N tasks per phase, ordered by `produces`/`consumes` so each phase is a self-contained read
6. **Write phase files** — bite-sized TDD steps (or non-TDD shape for KB / config / doc tasks)
7. **Write `00-overview.md`** — frontmatter (task DAG) + body (Goal, Architecture, Tech Stack, Phases Index, self-review checklist)
8. **Write `tracking.md`** — one `- [ ]` per step, no `- [x]`s
9. **Apply architecture approval policy** — if profile requires architecture decision point, present the plan folder to the founder for sign-off
10. **Self-review (the checklist, mechanically)** — every box must be checkable; if not, fix inline or escalate
11. **Hand off** — atomic commit; update `state.json`; invoke `/loop`

## Checklist

You MUST create a task for each of these items and complete them in order.

### 1. Scope + Global Rules Check

1. **Verify the active goal's status** — read `.loop/active` and `contract.json.status`; refuse if not ACTIVE
2. **Scope check** — read the contract's `in_scope`/`out_of_scope`; if the contract covers multiple independent subsystems, stop and return to `/goal` for decomposition. One contract = one plan folder.
3. **Global rules check** — verify `CLAUDE.md` exists; if not, halt and tell the founder to run the rules-generation skill first (or hand-write the relevant invariants). Do not produce a plan without project-level guardrails in place.
4. **Profile load** — read `.loop/profiles/<active>.md`; note defaults, especially `confidence_threshold`, completion mode, and the approval policy
5. **Legacy plan check** — read `.loop/goals/<id>/plan.md` (if it exists); if found, run `skills/plan/migrate-single-file-plan.sh <goal-id>` to convert it to the new folder shape, then return to `/goal` for re-planning (do not auto-proceed with the migrated folder as if it were a fresh plan — the migration is a shape upgrade, not a re-plan)

### 2. Load Contract + Memory + KB Rules

6. **Read `contract.json`** — enumerate `acceptance_criteria[]` (mandatory vs. non-mandatory), `verification_commands[]`, `budgets`, `business_outcome`
7. **Read `contract.md`** — for context on intent and the founder's framing
8. **Read resources** (if `.loop/resources.json` exists) — note `hours`, `token_budget`, `focus_capacity`; flag in the plan if the work would breach them
9. **Read `.loop/memory/rules.md`** — engine-level mandatory rules
10. **Read last 5 entries of `.loop/memory/mistakes.nav`** — surface any `kind` or `tags` matching the work
11. **Read `.loop/memory/patterns.md`** — surface any pattern that bears on the goal
12. **Read `kb/rules.md`** — R-001 (≤ 300 LOC/file), R-002 (≤ 50 LOC/function), R-003 (no dead code), R-004 (≥ 80% coverage on modified files). These are encoded into the self-review checklist below.
13. **Read similar prior plans** (if `registry.json` has goals for the same product) — what worked, what was too big, what needed re-decomposition

### 3. Decompose

14. **Brainstorm tasks** — group work into bite-sized units (one logical change per task, sized to fit a single executor context). Use the contract's criteria as the spine; add infrastructure tasks (setup, types, builds) where needed but tag them with `covers_criteria` if they contribute.
15. **Declare metadata per task:**
    - `id`, `title`
    - `phase_file` — relative path inside the plan folder (e.g. `01-types.md`); assigned during step 5
    - `scope_paths[]` — concrete files/directories the task may edit
    - `produces[]` — interface/artifact ids this task emits (interface names, component types, exported APIs)
    - `consumes[]` — interface/artifact ids this task depends on (must exist before dispatch)
    - `depends_on[]` — explicit task-id dependencies (use sparingly; `consumes` is preferred because it's topological, not just ordered)
    - `parallelizable` — bool; default true if `scope_paths` is disjoint from siblings
    - `acceptance` — one short paragraph: what success looks like, what evidence shows it
    - `approach` — short paragraph for the executor: which pattern to use, what files to read first, what NOT to touch
    - `risk` — known failure modes, blockers, or external dependencies (e.g., "depends on PR #123 landing")
    - `covers_criteria[]` — which `contract.json` criteria this task contributes to
16. **Verify cycle-free** — every task's `consumes` must resolve to a `produces` in the same plan or to an external input. No cycles (this is the same check `wave-analyzer.md` does; doing it here catches it earlier).
17. **Verify scope-disjoint within parallel candidates** — for any two tasks you'd want in the same wave, check that `scope_paths` are pairwise disjoint

### 4. Map Criteria

18. **Build the criterion-coverage table** — for each `mandatory` criterion in `contract.json`, list the task(s) that `covers_criteria` includes it
19. **Verify full coverage** — every mandatory criterion is covered; non-mandatory criteria may or may not be covered (they're nice-to-have)
20. **Verify criterion-to-evidence** — every task that covers a criterion must produce, or contribute to, the evidence that `/verify` will check (a benchmark, a test, a review file)

### 5. Group into Phases

21. **Order tasks topologically** — for each task, its `consumes` must be satisfied by a task in an earlier phase
22. **Group 1–N tasks per phase** — a phase is a self-contained read: "set up types", "migrate Button", "migrate Form". A phase with one task is fine (foundational work); a phase with N tasks is fine when they share a goal and have no intra-phase dependencies.
23. **Maximum 10 phases** — if you need more, the goal is too big. Stop, return to `/goal` for decomposition.
24. **Assign `phase_file` per task** — write the relative path (`01-types.md`, `02-button-migration.md`, etc.). One phase file per phase, not per task.

### 6. Write Phase Files

25. **For each phase, write `NN-<phase-slug>.md`** using `skills/plan/templates/phase-file.md` as the scaffold:
    - **Code tasks:** use the TDD step shape — Steps 1–7 (failing test → run-fail → implement → run-pass → full suite → commit → update tracking).
    - **Non-code tasks** (KB updates, config changes, doc rewrites, debt-ledger appends): use the non-TDD step shape — apply → verify → commit → update tracking.
    - **Mixed phase:** if a phase has both code and non-code tasks, use the appropriate step shape per task within the same phase file. The tracking file lists each task's steps in order.
26. **Every step has a verification** — even non-TDD steps need a `Command` + `Expected` to prove the step worked. The discipline is the same as TDD: lock the contract, then satisfy it.
27. **Exact file paths, exact commands, exact expected output** — never "appropriate" or "similar to". An executor with zero codebase context reads this file and knows what to do.
28. **No placeholders** — no "TBD", no "TODO", no "similar to Task N", no "implement validation". The phase file is the spec; vagueness here produces executor drift.

### 7. Write `00-overview.md`

29. **Copy `skills/plan/templates/00-overview.md`** to `.loop/goals/<id>/plan/00-overview.md`
30. **Fill in the frontmatter** — every task's `id`, `title`, `phase_file`, `scope_paths`, `produces`, `consumes`, `depends_on`, `parallelizable`, `acceptance`, `approach`, `risk`, `covers_criteria`. **Schema is `2`** (the new frontmatter version with `phase_file` per task).
31. **Fill in the body** — Goal (from `contract.business_outcome`), Architecture (2–3 sentences), Tech Stack (key tech), Phases Index (links to every phase file + `tracking.md`)
32. **Don't drop the self-review checklist** — it's the load-bearing gate. Run it now in step 10 and tick every box.

### 8. Write `tracking.md`

33. **Copy `skills/plan/templates/tracking.md`** to `.loop/goals/<id>/plan/tracking.md`
34. **One `- [ ]` per step** — for every task, in every phase, in order. No `- [x]`s (the plan is brand new; nothing is done yet).
35. **Maximum 3 levels of nesting** — Phase > Task > Step. Deeper nesting breaks the wave-analyzer's resume walk.

### 9. Architecture Approval (if required)

36. **Check the profile's approval policy** — if `architecture` is in the policy's `required: true` list, route the plan folder through the founder for review
37. **Present plan summary** — task count, phase count, wave count (estimated from analyzer preview), criteria coverage, resources impact, key risks. Point the founder at the plan folder.
38. **Apply approval** — if approved, mark plan status `APPROVED`; if rejected, return to step 14 with the founder's notes

### 10. Self-Review (mechanically, against the checklist)

Run the checklist in `00-overview.md` now. Every box must be checkable. If any box is unchecked, fix the plan inline. If a fix isn't possible, escalate to the founder with the specific gap.

- [ ] All `mandatory` criteria covered
- [ ] DAG cycle-free
- [ ] Parallel candidates have disjoint `scope_paths`
- [ ] Every task has a `phase_file` that exists in the folder
- [ ] **R-001:** No file in any task's `scope_paths` currently exceeds 300 LOC, or the task is split
- [ ] **R-002:** No task in the plan implies a function > 50 LOC (estimate from `approach`; if the executor's implementation could plausibly exceed the cap, split or add a sub-task)
- [ ] **R-003:** No commented-out code blocks in any `scope_paths`; no unused exports (or they're explicitly marked with `nav:`)
- [ ] **R-004:** Every `produces` artifact has a corresponding test in the phase file's "Test:" line (or the task is a non-code task with a non-TDD verification step)
- [ ] No placeholders: scan for "TBD", "TODO", "implement later", "fill in", "similar to Task N"
- [ ] Type / method / identifier names consistent across phase files
- [ ] Each task's `acceptance` is verifiable
- [ ] Each task's `approach` is concrete enough that an executor with zero codebase context can find the entry points
- [ ] `tracking.md` has exactly one `- [ ]` per step, no `- [x]`s, max 3 levels of nesting

### 10b. Drift Check
Run the planning-boundary drift check before handing off to `/loop`. A drift between the contract and the plan folder — or a scope-path edit the plan does not anticipate — must be caught here, not by `/loop`'s executor.

1. **Run** `python3 tools/drift_check.py <goal_dir>` (where `<goal_dir>` is `.loop/goals/<id>`). Exit codes: `0` clean, `1` script error, `2` drift detected (stderr names the offending `file:line`).
2. **Exit 0** → proceed to "11. Hand Off".
3. **Exit 2** → HALT. Surface the drift to the founder with the `file:line`, and propose `RECONTRACT` (return to `/goal`), plan amend (fix in place and re-run), or upstream rollback (revert the offending change and re-run). Do not hand off a drifting plan.
4. **Exit 1** → fix the script error and re-run.
5. **Prototype skip** — if the active profile is `prototype` AND the contract has ≤3 acceptance criteria AND the founder approved inline-execution at intake, the drift check may be skipped. Log the skip to `journal.nav` with reason `prototype_skip`.
6. **Journal event** — append `DRIFT_CHECK_PASSED` or `DRIFT_CHECK_FAILED` to `<goal_dir>/journal.nav` (NDJSON: `{"ts": ..., "goal": "<id>", "event": ..., "detail": "<exit_code or skip_reason>"}`) before the handoff commit.
### 11. Hand Off

39. **Atomic commit** — the entire plan folder + state update in one commit. Commit message includes the goal id and the task count.
40. **Update `state.json`** — `plan_status: APPROVED`, `stage: PLAN_COMPLETE`, `plan.path = ".loop/goals/<id>/plan"`, `plan.schema = 2`
41. **Hand off to `/loop`** — do NOT auto-start; `/loop` is invoked by the founder or by the engine's next-tick logic

## Process Flow
```dot
digraph plan_skill {
    "Active goal + ACTIVE contract?" [shape=diamond];
    "HALT: run /goal or RECONTRACT first" [shape=box];
    "Legacy plan.md present?" [shape=diamond];
    "Run migrate-single-file-plan.sh" [shape=box];
    "Scope + global rules check" [shape=box];
    "Load contract + memory + KB rules" [shape=box];
    "Decompose into tasks with metadata" [shape=box];
    "All mandatory criteria covered?" [shape=diamond];
    "Uncovered → refine tasks (back to decompose)" [shape=box];
    "Cycle-free? Scope-disjoint for parallel?" [shape=diamond];
    "Structural defect → refine" [shape=box];
    "Group tasks into phases (max 10)" [shape=box];
    "Write phase files (TDD / non-TDD steps)" [shape=box];
    "Write 00-overview.md + tracking.md" [shape=box];
    "Self-review (R-001..R-004, no placeholders)" [shape=box];
    "All checks pass?" [shape=diamond];
    "Architecture approval required by profile?" [shape=diamond];
    "Present plan → founder approval" [shape=box];
    "Rejected → refine" [shape=box];
    "Atomic commit + state.json update" [shape=box];
    "Hand off to /loop" [shape=doublecircle];

    "Active goal + ACTIVE contract?" -> "HALT: run /goal or RECONTRACT first" [label="no"];
    "Active goal + ACTIVE contract?" -> "Legacy plan.md present?" [label="yes"];
    "Legacy plan.md present?" -> "Run migrate-single-file-plan.sh" [label="yes"];
    "Legacy plan.md present?" -> "Scope + global rules check" [label="no"];
    "Run migrate-single-file-plan.sh" -> "Scope + global rules check";
    "Scope + global rules check" -> "Load contract + memory + KB rules";
    "Load contract + memory + KB rules" -> "Decompose into tasks with metadata";
    "Decompose into tasks with metadata" -> "All mandatory criteria covered?";
    "All mandatory criteria covered?" -> "Uncovered → refine tasks (back to decompose)" [label="no"];
    "All mandatory criteria covered?" -> "Cycle-free? Scope-disjoint for parallel?" [label="yes"];
    "Cycle-free? Scope-disjoint for parallel?" -> "Structural defect → refine" [label="no"];
    "Cycle-free? Scope-disjoint for parallel?" -> "Group tasks into phases (max 10)" [label="yes"];
    "Group tasks into phases (max 10)" -> "Write phase files (TDD / non-TDD steps)";
    "Write phase files (TDD / non-TDD steps)" -> "Write 00-overview.md + tracking.md";
    "Write 00-overview.md + tracking.md" -> "Self-review (R-001..R-004, no placeholders)";
    "Self-review (R-001..R-004, no placeholders)" -> "All checks pass?" [label="no → refine"];
    "All checks pass?" -> "Self-review (R-001..R-004, no placeholders)" [label="no"];
    "All checks pass?" -> "Architecture approval required by profile?" [label="yes"];
    "Architecture approval required by profile?" -> "Present plan → founder approval" [label="yes"];
    "Architecture approval required by profile?" -> "Atomic commit + state.json update" [label="no"];
    "Present plan → founder approval" -> "Rejected → refine" [label="rejected"];
    "Present plan → founder approval" -> "Atomic commit + state.json update" [label="approved"];
    "Rejected → refine" -> "Decompose into tasks with metadata";
    "Atomic commit + state.json update" -> "Hand off to /loop";
}
```

**The terminal state is handing off to `/loop`.** Do NOT invoke any executor or begin work. The plan folder is a deliverable; the engine is `/loop`.

## Plan Folder Structure

```
.loop/goals/<goal-id>/plan/
├── 00-overview.md           # Frontmatter (task DAG, schema v2) + body (Goal, Arch, Tech Stack, Phases Index, self-review)
├── tracking.md              # Live checklist, one - [ ] per step, max 3 levels of nesting
├── 01-<phase-slug>.md       # Phase 1: bite-sized TDD (or non-TDD) steps for one or more tasks
├── 02-<phase-slug>.md       # Phase 2: ...
└── ...
└── NN-<phase-slug>.md       # Maximum NN = 10
```

Templates at `skills/plan/templates/{00-overview,phase-file,tracking}.md`. The engine writes them; the templates are the canonical shape.

## When TDD Doesn't Apply (the honest exception)

KB updates, config changes, doc rewrites, debt-ledger appends — none of these have a failing test. For these, the phase file uses the **non-TDD step shape** (apply → verify → commit → update tracking). The discipline is identical: every step has a verification, every step ends in a commit, and `tracking.md` reflects reality. The "TDD" rule is a *subset* of the discipline; the discipline itself is "every step is a real step, every step is verified, every step is tracked."

When the goal mixes code and non-code work (e.g., a refactor that needs a KB entry), put each kind in its own task within the same phase. The phase file uses the appropriate step shape per task. The `tracking.md` checklist is uniform across both kinds.

## Task Size Heuristics

A task is sized correctly when:

- **One task fits in one executor context** — the executor should not need to read the entire repo. A typical cap: ≤300 LOC change, ≤10 files touched, ≤2 produces.
- **One task covers a coherent logical unit** — adding a type, migrating one component, wiring one page. Not "do everything related to auth."
- **One task produces 0–2 `produces` artifacts** — more than that means the task is doing too much; split it.
- **One task's acceptance is verifiable** — the executor can produce evidence or the verifier can run a command.
- **One task's phase file is 1–3 pages** — the step list is short enough to read in one screen, long enough to be specific.
If a task feels too big, split it. If a task feels too small (one-line change), merge it with its sibling unless it's a foundational `produces` that gates others.

## When to Skip the Plan

For very small goals (≤3 tasks, no wave analysis needed, prototype mode), `/plan` adds ceremony without value. `/loop` may skip `/plan` and inline a minimal plan folder at `.loop/goals/<id>/plan/00-overview.md` (with a single phase file `01-inline.md` and an empty `tracking.md`) if:

- The active goal's `contract.json.classification.execution_mode` is `prototype` AND
- The contract has ≤3 acceptance criteria AND
- The founder explicitly approved inline-execution at intake (or the profile default permits it)

In all other cases, run `/plan`. The plan folder is the artifact a founder hands to a collaborator when they need help — having one is a forcing function for clarity.

## Relationship to Other Skills

| Skill | When it runs | Inputs from `/plan` |
|-------|--------------|---------------------|
| `/goal` | Before `/plan`; RECONTRACT during | ACTIVE contract |
| `/loop` | After `/plan` | `<plan>/00-overview.md` (task DAG) + phase files (steps) + `tracking.md` (live ledger) |
| `/verify` | Whole-contract check; on demand | criteria coverage from `00-overview.md` + `contract.json` |
| `wave-analyzer.md` (in `/loop`) | Every tick | tasks from `00-overview.md` frontmatter |
| `executor.md` (in `/loop`) | Each dispatched task | one phase file + `tracking.md` + task metadata |

## Red Flags — STOP

- About to write a plan without `produces`/`consumes` for any task
- About to leave a mandatory criterion uncovered
- About to skip architecture approval when the profile requires it
- About to merge two tasks because "they're related" (split instead — related ≠ coupled)
- About to split one task into three because "it's complex" (complex ≠ large — keep coherent units whole)
- About to write the plan to `.loop/goals/<id>/plan.md` (the old single-file shape — the engine no longer reads this)
- About to use a `phase_file` that doesn't exist in the folder
- About to exceed 10 phase files (return to `/goal` for decomposition)
- About to leave a `nav:` shortcut comment in `scope_paths` unmapped to a `debt.nav` entry
- About to write a phase file with placeholder steps ("TBD", "similar to Task N", "implement later")

## The Bottom Line

**A plan is the founder's understanding of the work, made executable and self-disciplined. If it's vague, the engine will be vague. If it's honest, the engine will be honest.**
Every `mandatory` criterion must have a path from a task to a phase file to evidence to verification. If that path doesn't exist in the plan folder, it doesn't exist anywhere — and the gate will catch it, but only after wasted waves. The plan's job is to catch it *first*.

The plan folder is also the executor's *teacher*. The phase files are the lessons, `tracking.md` is the homework, and `/loop`'s reviewer subagent is the grader. When the discipline is encoded into the shape, the agent doesn't need willpower to follow it — the shape enforces it.
