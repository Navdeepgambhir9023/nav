---
name: plan
description: Use after /goal has produced an ACTIVE contract and before /loop dispatches work. Decomposes the contract into a DAG of tasks with produces/consumes/scope_paths, runs the architecture approval policy if required, and writes plan.md for /loop to consume.
---

## Before You Start — Read Memory

Before decomposing the contract:

1. **Read `.loop/memory/rules.md`** in full. Mandatory constraints distilled from prior mistakes.
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`). Note any `kind` or `tags` that match the work you're about to do.
3. **Read `.loop/memory/patterns.md`** for any pattern that bears on the current goal (e.g. P-001 — wave-analyzer does not check transitive require targets).

If any rule or recent mistake matches the task at hand, surface it to the founder before writing the plan. Memory is not advisory.

# Plan — From Contract to Workable DAG

The `/plan` skill decomposes an ACTIVE contract into a DAG of tasks that `/loop` can dispatch — one task per executor, scheduled into waves by `wave-analyzer.md`. The plan is the *only* input the engine reads to know what work exists, in what order, with what dependencies.

`/goal` writes the contract. `/plan` writes the work. **`/loop` reads the work. `/verify` proves the work is done.**

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT dispatch any executor. `/plan` is read-only on source and write-only on `plan.md` + `state.json.plan_status`. Work begins only after `/plan` exits.
- Do NOT modify the contract. If the contract is missing criteria, ambiguous, or unreachable as written, return to `/goal` for RECONTRACT — do not silently narrow scope.
- Every task in the plan must declare `produces[]`, `consumes[]`, `scope_paths[]`, `acceptance`, and `covers_criteria[]`. A task with empty `produces/consumes` is allowed (terminal task) but `acceptance` and `covers_criteria` are always required.
- Every `mandatory` criterion in `contract.json` must be `covered` by at least one task. Uncovered criteria → plan invalid; return to intake.
</HARD-GATE>

## Anti-Pattern: "Just Ship the Plan"

The plan looks authoritative the moment it exists, but a plan that doesn't match the contract will produce work that passes the engine and fails the gate. Three things go wrong in practice:

- **Uncovered criteria** — the contract says "p95 < 2s @ 50k" but no task produces a benchmark. The verifier sees a green plan and a missing artifact and emits `UNVERIFIED`.
- **Phantom dependencies** — a task says `consumes: [Foo]` but Foo is never produced. The wave analyzer can't schedule. The executor hits a missing artifact and returns `BLOCKED:DEP`.
- **Vague acceptance** — "make it better" is not acceptance. The executor returns DONE; the reviewer has no rubric; the verifier has no evidence.

`/plan` is the last place to catch these before they cascade into wasted waves.

## Process Summary

1. **Scope + global rules check** — verify the contract is single-subsystem; verify `CLAUDE.md` exists
2. **Load contract + memory** — read `contract.json`, profile, resources, learning memory, similar prior plans
3. **Decompose** — group work into task-sized units; declare produces/consumes/scope_paths
4. **Map criteria** — every mandatory criterion covered by ≥1 task
5. **Apply architecture approval policy** — if profile requires architecture decision point, present the plan to the founder for sign-off
6. **Write `plan.md`** — atomic write; founder reviews; status moves `PROPOSED → APPROVED`
7. **Hand off** — invoke `/loop`

## Checklist

You MUST create a task for each of these items and complete them in order.

### 1. Scope + Global Rules Check
1. **Verify the active goal's status** — read `.loop/active` and `contract.json.status`; refuse if not ACTIVE
2. **Scope check** — read the contract's `in_scope`/`out_of_scope`; if the contract covers multiple independent subsystems, stop and return to `/goal` for decomposition. One contract = one plan.
3. **Global rules check** — verify `CLAUDE.md` exists; if not, halt and tell the founder to run the rules-generation skill first (or hand-write the relevant invariants). Do not produce a plan without project-level guardrails in place.
4. **Profile load** — read `.loop/profiles/<active>.md`; note defaults, especially `confidence_threshold`, completion mode, and the approval policy

### 2. Load Contract + Memory
5. **Read `contract.json`** — enumerate `acceptance_criteria[]` (mandatory vs. non-mandatory), `verification_commands[]`, `budgets`, `business_outcome`
6. **Read `contract.md`** — for context on intent and the founder's framing
7. **Read resources** (if `.loop/resources.json` exists) — note `hours`, `token_budget`, `focus_capacity`; flag in the plan if the work would breach them
8. **Read learning memory** (if present) — scan `memory/patterns/` for reusable approaches; surface them as suggested-task approaches, not silent dependencies
9. **Read similar prior plans** (if `registry.json` has goals for the same product) — what worked, what was too big, what needed re-decomposition

### 3. Decompose
10. **Brainstorm tasks** — group work into bite-sized units (one logical change per task, sized to fit a single executor context). Use the contract's criteria as the spine; add infrastructure tasks (setup, types, builds) where needed but tag them with `covers_criteria` if they contribute.
11. **Declare metadata per task:**
    - `id`, `title`
    - `scope_paths[]` — concrete files/directories the task may edit
    - `produces[]` — interface/artifact ids this task emits (interface names, component types, exported APIs)
    - `consumes[]` — interface/artifact ids this task depends on (must exist before dispatch)
    - `depends_on[]` — explicit task-id dependencies (use sparingly; `consumes` is preferred because it's topological, not just ordered)
    - `parallelizable` — bool; default true if `scope_paths` is disjoint from siblings
    - `acceptance` — one short paragraph: what success looks like, what evidence shows it
    - `approach` — short paragraph for the executor: which pattern to use, what files to read first, what NOT to touch
    - `risk` — known failure modes, blockers, or external dependencies (e.g., "depends on PR #123 landing")
    - `covers_criteria[]` — which `contract.json` criteria this task contributes to
12. **Verify cycle-free** — every task's `consumes` must resolve to a `produces` in the same plan or to an external input. No cycles (this is the same check `wave-analyzer.md` does; doing it here catches it earlier).
13. **Verify scope-disjoint within parallel candidates** — for any two tasks you'd want in the same wave, check that `scope_paths` are pairwise disjoint

### 4. Map Criteria
14. **Build the criterion-coverage table** — for each `mandatory` criterion in `contract.json`, list the task(s) that `covers_criteria` includes it
15. **Verify full coverage** — every mandatory criterion is covered; non-mandatory criteria may or may not be covered (they're nice-to-have)
16. **Verify criterion-to-evidence** — every task that covers a criterion must produce, or contribute to, the evidence that `/verify` will check (a benchmark, a test, a review file)

### 5. Architecture Approval (if required)
17. **Check the profile's approval policy** — if `architecture` is in the policy's `required: true` list, route the plan through the founder for review
18. **Present plan summary** — task count, wave count (estimated from analyzer preview), criteria coverage, resources impact, key risks
19. **Apply approval** — if approved, mark plan status `APPROVED`; if rejected, return to step 10 with the founder's notes

### 6. Write `plan.md`
20. **Write `plan.md`** to `.loop/goals/<goal-id>/` with YAML frontmatter (the task DAG the engine parses) plus prose sections (founder-facing narrative)
21. **Atomic commit** — `plan.md` + state update in one commit
22. **Self-review** — placeholder scan, internal consistency, scope check, ambiguity check (mirror the discipline `/goal` uses for contracts)

### 7. Hand Off
23. **Update `state.json`** — `plan_status: APPROVED`, `stage: PLAN_COMPLETE`
24. **Hand off to `/loop`** — do NOT auto-start; `/loop` is invoked by the founder or by the engine's next-tick logic

## Process Flow

```dot
digraph plan_skill {
    "Active goal + ACTIVE contract?" [shape=diamond];
    "HALT: run /goal or RECONTRACT first" [shape=box];
    "Scope + global rules check" [shape=box];
    "Load contract + memory + resources" [shape=box];
    "Decompose into tasks with metadata" [shape=box];
    "All mandatory criteria covered?" [shape=diamond];
    "Uncovered → refine tasks (back to decompose)" [shape=box];
    "Cycle-free? Scope-disjoint for parallel?" [shape=diamond];
    "Structural defect → refine" [shape=box];
    "Architecture approval required by profile?" [shape=diamond];
    "Present plan → founder approval" [shape=box];
    "Rejected → refine" [shape=box];
    "Write plan.md + state.json update + commit" [shape=box];
    "Self-review (placeholders, consistency)" [shape=box];
    "Hand off to /loop" [shape=doublecircle];

    "Active goal + ACTIVE contract?" -> "HALT: run /goal or RECONTRACT first" [label="no"];
    "Active goal + ACTIVE contract?" -> "Scope + global rules check" [label="yes"];
    "Scope + global rules check" -> "Load contract + memory + resources";
    "Load contract + memory + resources" -> "Decompose into tasks with metadata";
    "Decompose into tasks with metadata" -> "All mandatory criteria covered?";
    "All mandatory criteria covered?" -> "Uncovered → refine tasks (back to decompose)" [label="no"];
    "All mandatory criteria covered?" -> "Cycle-free? Scope-disjoint for parallel?" [label="yes"];
    "Cycle-free? Scope-disjoint for parallel?" -> "Structural defect → refine" [label="no"];
    "Cycle-free? Scope-disjoint for parallel?" -> "Architecture approval required by profile?" [label="yes"];
    "Architecture approval required by profile?" -> "Present plan → founder approval" [label="yes"];
    "Architecture approval required by profile?" -> "Write plan.md + state.json update + commit" [label="no"];
    "Present plan → founder approval" -> "Rejected → refine" [label="rejected"];
    "Present plan → founder approval" -> "Write plan.md + state.json update + commit" [label="approved"];
    "Rejected → refine" -> "Decompose into tasks with metadata";
    "Structural defect → refine" -> "Decompose into tasks with metadata";
    "Uncovered → refine tasks (back to decompose)" -> "Decompose into tasks with metadata";
    "Write plan.md + state.json update + commit" -> "Self-review (placeholders, consistency)";
    "Self-review (placeholders, consistency)" -> "Hand off to /loop";
}
```

**The terminal state is handing off to `/loop`.** Do NOT invoke any executor or begin work. The plan is a deliverable; the engine is `/loop`.

## Plan File Structure

`plan.md` has two parts: a YAML frontmatter block that `/loop` and `wave-analyzer.md` parse, and a prose body the founder reads.

### Frontmatter (machine-readable)

```yaml
---
goal_id: <id>
schema: 1
status: PROPOSED | APPROVED
version: 1
created: <date>
estimated_waves: <int>          # produced by wave-analyzer preview; updated after approval
resources_impact:
  hours: <int>
  tokens: <int>
tasks:
  - id: T1
    title: Add shared TypeScript types for Button and Form
    scope_paths:
      - src/types/button.d.ts
      - src/types/forms.d.ts
    produces:
      - Types.Button.v1
      - Types.Forms.v1
    consumes: []
    depends_on: []
    parallelizable: true
    acceptance: |
      Type definitions exist for Button and Form props. Both compile under
      `tsc --noEmit`. Foundation for component migrations.
    approach: |
      Create one .d.ts file per component. Export interfaces named after the
      component's exported prop type. Don't run codemods in this task.
    risk: |
      None significant. Pure type addition; no runtime code changes.
    covers_criteria:
      - C1
  - id: T2
    title: Migrate Button.jsx → Button.tsx
    scope_paths:
      - src/legacy/Button.jsx
      - src/legacy/Button.tsx
    produces:
      - Comp.Button.typed.v1
    consumes:
      - Types.Button.v1
    depends_on: []
    parallelizable: true
    acceptance: |
      src/legacy/Button.tsx exists with the same exports as Button.jsx.
      `tsc --noEmit` is clean. Original Button.jsx removed.
    approach: |
      Rename file; add `import type { ButtonProps } from '../../types/button'`;
      replace `PropTypes.any` annotations with explicit types from ButtonProps.
    risk: |
      Some legacy defaultProps may need explicit handling; check the existing
      PropTypes shape before removing.
    covers_criteria:
      - C1
---
```

### Body (founder-facing)

```markdown
# Plan: <Goal Title>

## Goal
<One paragraph: what we're building and why. Pulled from contract.business_outcome.>

## Approach
<2–3 paragraphs: how the work decomposes, why this shape, what alternatives were considered.>

## Waves (preview)
<The wave plan from wave-analyzer.md previewed here, so the founder sees the shape.>
<Wave 0: T1 (types) — single, foundational.>
<Wave 1: T2 (Button), T3 (Form) — parallel; disjoint scope, both consume T1's types.>
<Wave 2: T4 (Next.js pages), T6 (tests) — parallel; consume T2/T3.>
<Wave 3: T5 (API route) — independent; could run in Wave 0 but its verifier was added late.>

## Resource Impact
<Hours, tokens, focus-capacity impact. Flag if any budget is tight.>

## Risks
<Cross-task risks: shared config files, large migrations that may surface unrelated bugs, etc.>

## What This Plan Does Not Cover
<Explicit out-of-scope items, so the founder can confirm.>

## Approval
<Per profile's approval policy. If `architecture` decision point is required, this section is the approval record.>
```

## Task Size Heuristics

A task is sized correctly when:

- **One task fits in one executor context** — the executor should not need to read the entire repo. A typical cap: ≤300 LOC change, ≤10 files touched, ≤2 produces.
- **One task covers a coherent logical unit** — adding a type, migrating one component, wiring one page. Not "do everything related to auth."
- **One task produces 0–2 `produces` artifacts** — more than that means the task is doing too much; split it.
- **One task's acceptance is verifiable** — the executor can produce evidence or the verifier can run a command.

If a task feels too big, split it. If a task feels too small (one-line change), merge it with its sibling unless it's a foundational produces that gates others.

## When to Skip the Plan

For very small goals (≤3 tasks, no wave analysis needed, prototype mode), `/plan` adds ceremony without value. `/loop` may skip `/plan` and inline a minimal DAG in `state.json` only if:

- The active goal's `contract.json.classification.execution_mode` is `prototype` AND
- The contract has ≤3 acceptance criteria AND
- The founder explicitly approved inline-execution at intake (or the profile default permits it)

In all other cases, run `/plan`. The plan is the artifact a founder hands to a collaborator when they need help — having one is a forcing function for clarity.

## Relationship to Other Skills

| Skill | When it runs | Inputs from `/plan` |
|-------|--------------|---------------------|
| `/goal` | Before `/plan`; RECONTRACT during | ACTIVE contract |
| `/loop` | After `/plan` | APPROVED `plan.md` |
| `/verify` | Whole-contract check; on demand | criteria coverage from `plan.md` + contract.json |
| `wave-analyzer.md` (in `/loop`) | Every tick | tasks from `plan.md` frontmatter |

## Self-Review Checklist

After writing `plan.md` and before handing off to `/loop`:

1. **Placeholder scan** — any "TBD", "TODO", "fixme"? Resolve inline.
2. **Internal consistency** — does each `consumes` have a matching `produces` (in this plan or as a known external)? Does each `covers_criteria` reference a real criterion id?
3. **Scope check** — is this one plan (not several)? If multiple subsystems, decompose before writing.
4. **Ambiguity check** — could any task's `acceptance` be interpreted two ways? If so, pick one and make it explicit.
5. **Verifiability check** — for each task, can the executor produce evidence that links to a contract criterion? If not, the criterion has no path to evidence — return to the contract.

## Red Flags — STOP

- About to write a plan without `produces`/`consumes` for any task
- About to leave a mandatory criterion uncovered
- About to skip architecture approval when the profile requires it
- About to merge two tasks because "they're related" (split instead — related ≠ coupled)
- About to split one task into three because "it's complex" (complex ≠ large — keep coherent units whole)
- About to write the plan to a different location than `.loop/goals/<goal-id>/plan.md` (the engine looks there)

## The Bottom Line

**A plan is the founder's understanding of the work, made executable. If it's vague, the engine will be vague. If it's honest, the engine will be honest.**

Every `mandatory` criterion must have a path from a task to evidence to verification. If that path doesn't exist in `plan.md`, it doesn't exist anywhere — and the gate will catch it, but only after wasted waves. The plan's job is to catch it *first*.
```