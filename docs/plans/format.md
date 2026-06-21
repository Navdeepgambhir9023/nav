# Plan format (foldered)

This document is a founder-facing reference for the plan shape the engine
produces. It is descriptive — the load-bearing rules live in
`skills/plan/SKILL.md`. Read this once, then trust the SKILL.

## What a plan is

A plan is a **folder**, not a file. It lives at
`.loop/goals/<goal-id>/plan/` and contains three kinds of files:

| File | Role | Edited by |
|---|---|---|
| `00-overview.md` | The plan's index, frontmatter, and human-readable summary. Holds the task DAG the wave-analyzer parses. | `/plan` writes it once on creation. |
| `01-<phase>.md`, `02-<phase>.md`, ... | Static spec for each phase. Holds the TDD step shape. | `/plan` writes it once on creation. **Executors read it, never write it.** |
| `tracking.md` | Live ledger of which steps are done. | **Executors write it** as they work. `/loop` reads it to resume after a restart. |

Maximum 10 phase files per plan. If the work needs more, the plan author
should split the goal (return to `/goal` for a sub-goal) before planning.

## What the engine does on plan creation

1. Reads `contract.json` to enumerate `mandatory` criteria, `in_scope`,
   `out_of_scope`, and `business_outcome`.
2. Reads `.loop/memory/rules.md` and the last 5 entries of
   `.loop/memory/mistakes.nav` to surface any rule or recent mistake
   that bears on the work.
3. Decomposes the contract into tasks (one logical change per task).
4. Groups tasks into phases (1–N tasks per phase, ordered by
   `produces`/`consumes` edges so a phase can be read as a self-contained
   unit).
5. For each task, writes a TDD step shape (write failing test → run →
   implement → run → commit → update tracking) or a non-TDD step shape
   (apply → verify → commit → update tracking) for non-code tasks like
   KB updates or config changes.
6. Writes the YAML frontmatter on `00-overview.md` with the full task
   DAG (the wave-analyzer reads this).
7. Writes the `tracking.md` with one `- [ ]` per step, no `- [x]`s.
8. Runs the self-review checklist. If any box is unchecked, fixes
   the plan inline or escalates to the founder.

## How tasks map to waves

The wave-analyzer reads `00-overview.md` frontmatter — the task list,
not the phase files. The phase files are *only* for the executor that
gets dispatched. The wave-analyzer's three signals (topological →
`depends_on` → `scope_paths`) determine parallel eligibility and wave
membership, exactly as before. The only new field on a task is
`phase_file`, which tells the executor where to find its TDD steps.

## What the executor does at dispatch time

When `/loop` dispatches a task, the executor subagent receives:

- The task's metadata (id, scope_paths, produces, consumes, etc.) —
  same as before.
- **The path to the task's phase file** (new). The executor reads this
  for the exact steps, commands, and expected output.
- **The path to `tracking.md`** (new). After each step, the executor
  edits `tracking.md` to flip the matching `- [ ]` to `- [x]`, then
  commits.

The executor must:

- Follow the steps in the order written. Skipping or reordering is a
  discipline violation.
- Verify the expected output at every step. If it doesn't match, halt
  and append a `BLOCKED` event to `journal.nav` — do not improvise.
- Commit after every step. The `git log` is the durable backup if
  `tracking.md` ever drifts.
- Never edit a phase file. Phase files are spec. `tracking.md` is state.

## What `/loop` does on restart

If the engine restarts mid-execution, `/loop` reads `tracking.md`:

- A task with all `- [x]` is **done** — skip it.
- A task with the first step `- [x]` and later steps `- [ ]` is
  **partially done** — re-dispatch with the next unchecked step
  highlighted in the executor's brief.
- A task with all `- [ ]` is **untouched** — dispatch fresh.

The journal emits `RESUMED_AFTER_RESTART` with the id of the first
partially-done or untouched task.

## When TDD doesn't apply

KB updates, config changes, doc rewrites, debt-ledger appends — none
of these have a failing test to write. For these, the phase file uses
a non-TDD step shape (apply → verify → commit → update tracking) that
keeps the same discipline. The rule is **every step has a verification
step**, not "every step has a failing test."

## When the engine is given a goal that has a legacy `plan.md`

A goal with a `plan.md` (old single-file format) is recognized on
`/loop` start. The wave-analyzer reads `plan.md` as a degenerate
single-phase plan and emits `PLAN_LEGACY_FORMAT_DETECTED` to the
journal — a warning, not a halt. To upgrade: run
`skills/plan/migrate-single-file-plan.sh <goal-id>` (or
`migrate-all-single-file-plans.sh` for bulk). The migration preserves
the original `plan.md` as `plan.md.legacy` so it can be reverted.

## Quick shape

```
.loop/goals/<goal-id>/plan/
├── 00-overview.md           # Goal, Architecture, Tech Stack, Phases Index, task DAG
├── tracking.md              # Live checklist, executors edit
├── 01-<phase-slug>.md       # Phase 1: TDD steps
├── 02-<phase-slug>.md       # Phase 2: TDD steps
└── ...
```

For an example, see the migrated `mini-migration-goal/plan/` folder
after the bulk migration has been run.
