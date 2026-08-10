---
name: plan
description: Use after /goal has produced an ACTIVE contract and before /loop dispatches work. Decomposes the contract into a foldered plan of phases, each containing tasks broken into bite-sized TDD steps, with a live tracking ledger the executor fills as it works.
metadata:
  version: 1
  author: nav
  tags: [decompose, dag, plan]
  entrypoints: [plan_decompose]
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

## Before You Start — Read Memory

Before decomposing the contract:

1. **Read `.loop/memory/rules.md`** in full. Mandatory constraints distilled from prior mistakes.
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`) AND `.loop/memory/patterns.md` for any pattern or prior mistake that bears on the current goal (e.g. P-001 — wave-analyzer does not check transitive require targets). Note any `kind` or `tags` that match the work you're about to do.
3. **Read `kb/rules.md`** if it exists. These are the *{OWNER}'s* project rules, numbered `R-00x` in their own namespace. They are additive constraints on the plan — they never replace the framework's own quality rules (`NAV-R-001`–`NAV-R-004`, defined in step 12 below).

**Cold start.** If `.loop/` does not exist, the project has not been initialized: run `bin/nav-init` once, then continue here. If `.loop/` exists but an individual memory file is absent or empty, treat it as empty and proceed — a missing ledger means a project with no recorded mistakes yet, not an error. `kb/rules.md` is likewise optional: absent means the {OWNER} has declared no project rules, so only `NAV-R-00x` apply. Never halt on a missing memory or KB file, and never invent its contents.

If any rule or recent mistake matches the task at hand, surface it to the {OWNER} before writing the plan. Memory is not advisory.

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
2. **Load contract + memory + KB rules** — read `contract.json` (including `research.md` if `/goal` produced one), resources, learning memory, similar prior plans, `kb/rules.md`
3. **Decompose** — group work into task-sized units; declare produces/consumes/scope_paths
4. **Map criteria** — every mandatory criterion covered by ≥1 task
5. **Group into phases** — 1–N tasks per phase, ordered by `produces`/`consumes` so each phase is a self-contained read
6. **Write phase files** — bite-sized TDD steps (or non-TDD shape for KB / config / doc tasks)
7. **Write `00-overview.md`** — frontmatter (task DAG) + body (Goal, Architecture, Tech Stack, Phases Index, self-review checklist)
8. **Write `tracking.md`** — one `- [ ]` per step, no `- [x]`s
9. **Apply architecture approval policy** — if the goal is non-trivial (unclear approach, or `research.md` exists with a `technical` trigger), present the plan folder to the {OWNER} for sign-off before hand-off
10. **Self-review (the checklist, mechanically)** — every box must be checkable; if not, fix inline or escalate
11. **Hand off** — atomic commit; update `state.json`; invoke `/loop`

## Checklist

You MUST create a task for each of these items and complete them in order.

### 1. Scope + Global Rules Check

1. **Verify the active goal's status** — read `.loop/active` and `contract.json.status`; refuse if not ACTIVE
2. **Scope check** — read the contract's `in_scope`/`out_of_scope`; if the contract covers multiple independent subsystems, stop and return to `/goal` for decomposition. One contract = one plan folder.
3. **Global rules check** — verify a `CLAUDE.md` exists **at the {OWNER}'s project root** (the directory that owns `.loop/`). If not, halt and tell the {OWNER} to run `/nav:kb-init` (or hand-write the relevant invariants). Do not produce a plan without project-level guardrails in place. **Never** satisfy this check with the `CLAUDE.md` shipped inside the Nav plugin directory — that file describes the Nav framework, not the {OWNER}'s product, and treating it as project context is how an agent ends up building Nav inside someone else's repo.
4. **Research check** — read `.loop/goals/<id>/research.md` if it exists (written by `/goal --research`); its findings inform decomposition and, for a `technical` trigger, the architecture-approval decision at step 9
5. **Legacy plan check** — read `.loop/goals/<id>/plan.md` (if it exists); if found, run `skills/plan/migrate-single-file-plan.sh <goal-id>` to convert it to the new folder shape, then return to `/goal` for re-planning (do not auto-proceed with the migrated folder as if it were a fresh plan — the migration is a shape upgrade, not a re-plan)

### 2. Load Contract + Memory + KB Rules

6. **Read `contract.json`** — enumerate `acceptance_criteria[]` (mandatory vs. non-mandatory), `verification_commands[]`, `budgets`, `business_outcome`
7. **Read `contract.md`** — for context on intent and the {OWNER}'s framing
8. **Read resources** (if `.loop/resources.json` exists) — note `hours`, `token_budget`, `focus_capacity`; flag in the plan if the work would breach them
9. **Read `.loop/memory/rules.md`** — engine-level mandatory rules
10. **Read last 5 entries of `.loop/memory/mistakes.nav`** — surface any `kind` or `tags` matching the work
11. **Read `.loop/memory/patterns.md`** — surface any pattern that bears on the goal
11a. **Read `.loop/memory/debt.nav`** — check whether any entry's `file` falls under this goal's likely `scope_paths`. If so, note it during Decompose (step 14) so the plan can decide, per task, whether to fix it in passing or explicitly leave it — see the self-review checklist item in "Group into Phases."
12. **Apply the framework's code-quality rules** — these are framework-authored and travel with the plugin, so they hold in every project whether or not the {OWNER} has written any rules of their own:
    - **`NAV-R-001`** — no file exceeds 300 LOC
    - **`NAV-R-002`** — no function exceeds 50 LOC
    - **`NAV-R-003`** — no dead code (no commented-out blocks, no unused exports)
    - **`NAV-R-004`** — ≥ 80% test coverage on modified files

    They are encoded into the self-review checklist below. **Three rule namespaces exist and must not be conflated:** `NAV-R-00x` are these framework rules; `R-00x` in `.loop/memory/rules.md` are engine rules written by META-REVIEW from real mistakes; `R-00x` in `kb/rules.md` are the {OWNER}'s project rules. The last two share a prefix but live in different files and are never merged — when citing a rule, name its file.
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
    - `acceptance` — one short paragraph: what success looks like, what evidence shows it. **Backtick every identifier** you name here (`AdaptiveVAD`, `BUFFER_WINDOW_MS`); the drift check requires each one to appear in the matching phase file's step text (step lines and their indented sub-bullets). An unbackticked name is only treated as an identifier if it carries a second signal — another capital, a digit, or `_ . / -` — so plain sentence words like "Tests" or "Docs" are ignored, but a single-capital name like `Redis` needs its backticks.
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

36. **Check whether architecture approval applies** — required if the goal's approach was non-obvious (unclear root cause/design at intake, or `research.md` carries a `technical` trigger); route the plan folder through the {OWNER} for review if so
37. **Present plan summary** — task count, phase count, wave count (estimated from analyzer preview), criteria coverage, resources impact, key risks. Point the {OWNER} at the plan folder.
38. **Apply approval** — if approved, mark plan status `APPROVED`; if rejected, return to step 14 with the {OWNER}'s notes

### 10. Self-Review (mechanically, against the checklist)

Run the checklist in `00-overview.md` now. Every box must be checkable. If any box is unchecked, fix the plan inline. If a fix isn't possible, escalate to the {OWNER} with the specific gap.

- [ ] All `mandatory` criteria covered
- [ ] DAG cycle-free
- [ ] Parallel candidates have disjoint `scope_paths`
- [ ] Every task has a `phase_file` that exists in the folder
- [ ] **NAV-R-001:** No file in any task's `scope_paths` currently exceeds 300 LOC, or the task is split
- [ ] **NAV-R-002:** No task in the plan implies a function > 50 LOC (estimate from `approach`; if the executor's implementation could plausibly exceed the cap, split or add a sub-task)
- [ ] **NAV-R-003:** No commented-out code blocks in any `scope_paths`; no unused exports (`/debt`'s static analysis will catch these post-close, but don't plan them in deliberately)
- [ ] **NAV-R-004:** Every `produces` artifact has a corresponding test in the phase file's "Test:" line (or the task is a non-code task with a non-TDD verification step)
- [ ] **{OWNER} rules:** every rule in `kb/rules.md` (if the file exists) is respected by every task
- [ ] No placeholders: scan for "TBD", "TODO", "implement later", "fill in", "similar to Task N"
- [ ] Type / method / identifier names consistent across phase files
- [ ] Each task's `acceptance` is verifiable
- [ ] Each task's `approach` is concrete enough that an executor with zero codebase context can find the entry points
- [ ] `tracking.md` has exactly one `- [ ]` per step, no `- [x]`s, max 3 levels of nesting

### 10b. Drift Check
Run the planning-boundary drift check before handing off to `/loop`. A drift between the contract and the plan folder — or a scope-path edit the plan does not anticipate — must be caught here, not by `/loop`'s executor.

1. **Run** `python3 "${CLAUDE_PLUGIN_ROOT}/tools/drift_check.py" <goal_dir>`, where `<goal_dir>` is `.loop/goals/<id>` relative to *your project root*. `${CLAUDE_PLUGIN_ROOT}` is substituted by the plugin runtime; when working inside the Nav framework repo itself, use `python3 tools/drift_check.py <goal_dir>`. Exit codes: `0` clean, `1` check error (a bug in the tool — not drift), `2` drift detected, `64` usage error. `PASS`/`FAIL` lines and the summary go to **stdout**; `ERROR` lines go to **stderr**. A `FAIL` line names the `check`, `criterion=<id>` and `file=<path>` — there is no line number.
2. **Exit 0** → proceed to "11. Hand Off".
3. **Exit 2** → HALT. Surface the drift to the {OWNER}, naming the `check`, the `criterion`/`task_id` and the `file`. Then choose one of four outcomes:
   - **`RECONTRACT`** — return to `/goal`
   - **plan amend** — fix in place and re-run
   - **upstream rollback** — revert the offending change and re-run
   - **tool defect** — the contract and the plan are both correct and the *check* is wrong. Do **not** contort a correct contract or plan to turn a red check green. Record `DRIFT_CHECK_TOOL_DEFECT` in `journal.nav` with the failing check, the offending field, and why the check is wrong; surface it to the {OWNER}; proceed to Hand Off **only** on explicit {OWNER} approval, journalled as `DRIFT_CHECK_OVERRIDE_APPROVED`.

   Under the first three outcomes, do not hand off a drifting plan.
4. **Exit 1 or 64** → the tool is broken or was called wrongly; fix the invocation or the script and re-run. Neither is drift, and neither is a reason to edit the plan.
5. **Prototype skip** — if the contract's `execution_mode` is `prototype` AND the contract has ≤3 acceptance criteria AND the {OWNER} approved inline-execution at intake, the drift check may be skipped. Log the skip to `journal.nav` with reason `prototype_skip`.
6. **Journal event** — append `DRIFT_CHECK_PASSED`, `DRIFT_CHECK_FAILED`, or (per outcome 3) `DRIFT_CHECK_TOOL_DEFECT` / `DRIFT_CHECK_OVERRIDE_APPROVED` to `<goal_dir>/journal.nav` (NDJSON: `{"ts": ..., "goal": "<id>", "event": ..., "detail": "<exit_code or skip_reason>"}`) before the handoff commit.
### 11. Hand Off

39. **Atomic commit** — the entire plan folder + state update in one commit. Commit message includes the goal id and the task count.
40. **Update `state.json`** — `plan_status: APPROVED`, `stage: PLAN_COMPLETE`, `plan.path = ".loop/goals/<id>/plan"`, `plan.schema = 2`
41. **Hand off to `/loop`** — do NOT auto-start; `/loop` is invoked by the {OWNER} or by the engine's next-tick logic

## Populate architecture_intent

After decomposing the contract into tasks (step 14) but before grouping into phases and emitting the DAG (steps 21–30), wire each task to the **Architecture Taste Layer** if a pack exists for the contract's `framework`:

1. **Read the framework field.** The contract's `framework` string (set in `DATA_CONTRACT.md` during `/goal`) names the architecture pack family (e.g. `nextjs`, `react`, `python`, `langchain`).
2. **Load the pack.** Read `kb/architecture-packs/<framework>.md`. If the file does not exist, append a `debt.nav` entry directly (`source: "manual:plan"`, `category: "missing-architecture-pack"`, `description: "framework=<framework> pack missing"`, matching the schema in `skills/debt/SKILL.md`) and continue — emit plans without `architecture_intent` for this goal.
3. **Emit `architecture_intent` per task.** For every task, decide `applies` by matching the task's `scope_paths[]` against the pack's `applies_to` globs. Copy the pack's `Allowed patterns` and `Forbidden patterns` summaries into the YAML shape below and include it in the task's frontmatter entry in `00-overview.md`:

```yaml
- id: <task-id>
  architecture_intent:
    framework: <framework-name>
    pack_path: kb/architecture-packs/<framework>.md
    applies: <true|false>
    patterns_to_follow: [<list of allowed-pattern names from the pack>]
    patterns_to_avoid: [<list of forbidden-pattern names from the pack>]
```

Tasks whose `scope_paths` fall outside the pack's `applies_to` globs (e.g. doc rewrites, config changes, KB updates) get `applies: false` with empty `patterns_to_follow` / `patterns_to_avoid` lists — the field is still emitted so executors and `/verify` know the planner considered the pack. The Phase 4 rubric (`skills/verify/rubric.md`) reads these lists at gate-time.

## Process Flow (summary)

The full dot graph (50+ lines) is omitted here — it mirrors the "Process Summary" steps 1–11 above and the numbered checklist (steps 1–41). The shape is:

```
load contract → load memory+KB → decompose → map criteria → group phases
  → write phase files → write 00-overview.md + tracking.md
  → self-review (NAV-R-001..NAV-R-004) → drift check → architecture approval (if required)
  → atomic commit + state.json → hand off to /loop
```

Decision diamonds (halls/refines): active contract, legacy plan, criteria coverage, cycle/scope-disjoint, all-checks-pass, approval-required. Any "no" loops back to the previous step.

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
- The {OWNER} explicitly approved inline-execution at intake

In all other cases, run `/plan`. The plan folder is the artifact a {OWNER} hands to a collaborator when they need help — having one is a forcing function for clarity.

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
- About to skip architecture approval when the goal's approach was non-obvious at intake
- About to merge two tasks because "they're related" (split instead — related ≠ coupled)
- About to split one task into three because "it's complex" (complex ≠ large — keep coherent units whole)
- About to write the plan to `.loop/goals/<id>/plan.md` (the old single-file shape — the engine no longer reads this)
- About to use a `phase_file` that doesn't exist in the folder
- About to exceed 10 phase files (return to `/goal` for decomposition)
- About to write `scope_paths` that overlap an open `debt.nav` finding without noting whether this task addresses it
- About to write a phase file with placeholder steps ("TBD", "similar to Task N", "implement later")

## The Bottom Line

**A plan is the {OWNER}'s understanding of the work, made executable and self-disciplined. If it's vague, the engine will be vague. If it's honest, the engine will be honest.**
Every `mandatory` criterion must have a path from a task to a phase file to evidence to verification. If that path doesn't exist in the plan folder, it doesn't exist anywhere — and the gate will catch it, but only after wasted waves. The plan's job is to catch it *first*.

The plan folder is also the executor's *teacher*. The phase files are the lessons, `tracking.md` is the homework, and `/loop`'s reviewer subagent is the grader. When the discipline is encoded into the shape, the agent doesn't need willpower to follow it — the shape enforces it.
