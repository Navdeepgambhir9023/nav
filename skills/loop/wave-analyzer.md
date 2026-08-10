# Wave Analyzer

When `/loop` has remaining tasks to dispatch, it uses this algorithm to group them into **waves**: a wave is a batch of tasks that can run in parallel (each in its own worktree), ordered sequentially by wave.

## Plan Location (schema versions)

The wave-analyzer reads the task DAG from the plan. The plan location depends on the schema version:

1. **Schema 2 (current).** The plan is a folder at `.loop/goals/<id>/plan/`. The DAG lives in the frontmatter of `00-overview.md`. The `tasks[].phase_file` field tells executors where to find their TDD steps. This is what `/plan` writes today.

2. **Schema 1 (legacy).** The plan is a single file at `.loop/goals/<id>/plan.md` with the same frontmatter fields (minus `phase_file`). The wave-analyzer reads it as a degenerate single-phase plan and emits a `PLAN_LEGACY_FORMAT_DETECTED` journal event. No halt — the goal continues, but the {OWNER} is expected to run `skills/plan/migrate-single-file-plan.sh <id>` to upgrade.

Both shapes produce the same `tasks[]` array the algorithm below consumes. The algorithm itself does not care which shape it came from; only the read path differs. `/loop`'s plan-load step (step 3) handles the read.

## Overview

A wave has two properties:

1. **Topological order** — every wave's tasks depend only on artifacts produced by earlier waves (no forward edges)
2. **File-level disjointness** — within a wave, every task's `scope_paths` is disjoint from every other task's `scope_paths` (so they can share a working tree without conflicts, or sit in separate worktrees without merge pain)

If either property is violated, the wave is split into smaller waves until both hold.

## The Three Dependency Signals

When two tasks have a dependency, **all three signals are checked**. The strongest signal wins. If any signal indicates a dependency, the tasks are in different waves (the dependent task in the later wave).

### Signal 1: Topological (`produces` / `consumes`) — PRIMARY

The plan's `produces[]` and `consumes[]` lists are the *primary* signal because they encode the actual logical ordering the plan was authored to express.

```
Task A: produces = [Iface.ButtonProps.v2]
Task B: consumes = [Iface.ButtonProps.v2]

⇒ B depends on A. B is in a later wave than A.
```

If Task A and Task B both consume each other (cycle), the plan is invalid — return to the planner for resolution. Never infer a wave order across a cycle; that's a plan defect.

### Signal 2: Explicit (`depends_on`) — OVERRIDE

The plan's `depends_on[]` field is the explicit override signal. If Task B says `depends_on: [T1]`, that dependency holds regardless of file paths or produces/consumes.

```
Task B: depends_on = [T1]
Task B: scope_paths = ["src/api/"]
Task T1: scope_paths = ["src/api/"]

⇒ B is later than T1 (explicit). If both also have disjoint scope_paths,
  they could be parallel, but the explicit override wins. B waits.
```

### Signal 3: File-level (`scope_paths`) — SAFETY NET

When two tasks touch overlapping file paths but neither has a `produces`/`consumes` or `depends_on` relationship, the file-level signal is the safety net.

```
Task A: scope_paths = ["src/legacy/Button.jsx", "src/legacy/Button.tsx"]
Task B: scope_paths = ["src/legacy/Button.tsx", "src/types/button.d.ts"]

⇒ Overlap on "src/legacy/Button.tsx". B depends on A (or A depends on B).
   Without other info, the *later-numbered* task waits for the *earlier-numbered* one.
```

The default ordering is by task id (lexicographic). The plan should make this unnecessary by being explicit, but the safety net prevents silent conflicts.

## Wave Construction Algorithm

Input: the set of remaining plan tasks (not yet `EXECUTED`).

```
1. Initialize wave 0 as empty.
2. For each task not yet EXECUTED, in plan order:
   a. Check all three signals against tasks already in the current wave.
   b. If any signal says "this task depends on a task in this wave":
      - Move this task to the NEXT wave (do not add to current wave).
      - Continue.
   c. Otherwise (no dependency on any current-wave task):
      - Add this task to the current wave.
3. After all tasks have been considered for the current wave:
   - If the current wave is non-empty: commit it; start a new wave; goto 2.
   - If the current wave is empty AND no tasks were added in this pass:
     - This indicates a cycle or unresolvable dep; halt and surface to the planner.
   - If no tasks remain: stop; we have the wave plan.
4. For each wave, verify topological order:
   - All of Wave N's tasks' produces/consumes must be satisfied by tasks in
     waves 0..N-1 (or by external inputs not under this goal's scope).
   - If any forward edge exists, move the dependent task to a later wave.
5. For each wave, verify disjointness:
   - scope_paths of all tasks in the wave must be pairwise disjoint.
   - If overlap, move the later-numbered task to the next wave; restart step 4.
```

Output: a list of waves, each containing a list of tasks with their assigned worktrees.

## Worked Example: React-JS → Next/TypeScript Migration

A 5-year-old React-JS codebase being migrated to Next.js + TypeScript is the canonical wave-eligible workload. Imagine the plan produced these task metadata excerpts:

| Task | scope_paths | produces | consumes | depends_on |
|------|-------------|----------|----------|------------|
| T1: shared types | `src/types/button.d.ts`, `src/types/forms.d.ts` | `Types.Button.v1`, `Types.Forms.v1` | — | — |
| T2: Button.tsx | `src/legacy/Button.jsx`, `src/legacy/Button.tsx` | `Comp.Button.typed.v1` | `Types.Button.v1` | — |
| T3: Form.tsx | `src/legacy/Form.jsx`, `src/legacy/Form.tsx` | `Comp.Form.typed.v1` | `Types.Forms.v1` | — |
| T4: Next.js page wrapper | `src/pages/button.tsx`, `src/pages/form.tsx` | `Pages.Button.v1`, `Pages.Form.v1` | `Comp.Button.typed.v1`, `Comp.Form.typed.v1` | — |
| T5: API route migration | `src/api/legacy/route.js`, `src/api/route.ts` | `Api.LegacyRoute.v1` | — | — |
| T6: tests | `tests/button.test.tsx`, `tests/form.test.tsx` | `Tests.Button.v1`, `Tests.Form.v1` | `Comp.Button.typed.v1`, `Comp.Form.typed.v1` | — |

**Wave construction:**

- **Wave 0:** Tasks with no consumers and no depends_on. T1 produces shared types — needed by others, but T1 itself consumes nothing → goes in wave 0. T5 (API route) is independent of types — goes in wave 0.
- **Wave 1:** Tasks that consume what wave 0 produced. T2 and T3 both consume wave-0 produces — but they have *disjoint* scope_paths (Button files vs. Form files). They run in parallel. T4 and T6 both consume T2/T3 outputs — wait for wave 2.
- **Wave 2:** T4 (Next.js page wrapper) consumes T2 + T3 produces. T6 (tests) also consumes T2 + T3. T4 scope_paths are pages/, T6 scope_paths are tests/ — disjoint, run in parallel.

```
Wave 0 (parallel): T1 (types)  |  T5 (API route)
Wave 1 (parallel): T2 (Button.tsx)  |  T3 (Form.tsx)
Wave 2 (parallel): T4 (Next.js page)  |  T6 (tests)
```

3 waves instead of 6 serial tasks. For a migration with 200 files, that's the difference between days and weeks.

## Edge Cases

### Cycles

If `T_A` produces X and `T_B` consumes X, but `T_B` also produces Y and `T_A` consumes Y, the plan has a cycle. The wave-analyzer cannot resolve this. Return to the planner with the specific cycle reported.

```
BLOCKED:CYCLE
cycle: T_A → T_B → T_A
via: T_A.produces=X → T_B.consumes=X; T_B.produces=Y → T_A.consumes=Y
fix: planner must remove one of the produces/consumes edges or merge the tasks.
```

### Same worktree, different tasks

Two tasks with disjoint `scope_paths` can run in the *same* worktree as long as their commits don't interleave. By default, parallel tasks run in **separate worktrees** (I11). The {OWNER} can opt into shared-worktree parallel only by setting `execution.shared_worktree: true` on the goal — and even then, the analyzer still requires disjoint scope.

### Discoveries that change the wave plan

When an executor returns `discoveries: [...]`, the wave plan may need adjustment on the next loop tick. For example, if T3 discovers that T2's Button type has a missing field, T6 (tests) may now depend on T3 in a way it didn't before. The wave-analyzer reruns on the next tick; this is cheap.

### `BLOCKED` mid-wave

If one task in a wave returns `BLOCKED:<class>`, the wave halts. Other tasks in the wave complete (or are aborted, depending on the class). The wave does not advance until the BLOCKED is resolved by the {OWNER}.

## When to Skip Wave Analysis

For very small goals (≤3 tasks, all serial by design), the wave analyzer adds overhead without value. `/loop` may skip wave analysis when:

- The plan has ≤3 remaining tasks AND
- All tasks have `parallelizable: false` AND
- No task has a `consumes` edge to another task in the plan

In that case, `/loop` dispatches one task at a time, in plan order, with the standard executor + reviewer + verifier flow. The wave-analyzer is invoked on the next tick if conditions change.

## Diagnostic Output

For debugging or for a {OWNER} who wants to see the wave plan before execution, write `state.json.waves[]`:

```json
{
  "waves": [
    {
      "wave": 0,
      "tasks": ["T1", "T5"],
      "parallel": true,
      "disjoint_check": "pass",
      "topological_check": "pass"
    },
    {
      "wave": 1,
      "tasks": ["T2", "T3"],
      "parallel": true,
      "disjoint_check": "pass",
      "topological_check": "pass"
    },
    {
      "wave": 2,
      "tasks": ["T4", "T6"],
      "parallel": true,
      "disjoint_check": "pass",
      "topological_check": "pass"
    }
  ]
}
```

If any check is `fail`, the diagnostic shows which task was moved and why.

## Termination

Returns a wave plan. `/loop` dispatches wave 0's tasks (in parallel worktrees), waits for completion, then wave 1, etc. Until terminal: all waves complete, all mechanical checks pass, `/verify` returns `COMPLETE`, checkpoint + CLOSE.
```