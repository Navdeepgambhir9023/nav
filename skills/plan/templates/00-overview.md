---
goal_id: <id>
schema: 2
status: PROPOSED
version: 1
created: <YYYY-MM-DD>
estimated_waves: <int>
resources_impact:
  hours: <int>
  tokens: <int>
tasks:
  - id: T1
    title: <Task title>
    phase_file: 01-<phase-slug>.md
    scope_paths:
      - <relative/path/to/file>
    produces:
      - <ArtifactId.vN>
    consumes: []
    depends_on: []
    parallelizable: true
    acceptance: |
      <One short paragraph: what success looks like, what evidence shows it.
      Backtick every identifier — the drift check requires each one to appear
      in the phase file's step lines or their indented sub-bullets.>
    approach: |
      <One short paragraph for the executor: which pattern, which files to
      read first, what NOT to touch.>
    risk: |
      <Known failure modes, blockers, or external dependencies.>
    covers_criteria:
      - <C1>
  - id: T2
    title: <Next task>
    phase_file: 01-<phase-slug>.md
    ...
---

# <Goal Title> Implementation Plan Overview

> **For agentic workers:** REQUIRED SUB-SKILL: Use `executing-plans` (inline) or `subagent-driven-development` to implement this plan task-by-task. Follow the phase files in sequentially numbered order. Check steps off in [tracking.md](./tracking.md) as you complete them.

**Goal:** <One sentence. Pulled from `contract.json.business_outcome`.>

**Architecture:** <2–3 sentences about the approach and how the work decomposes.>

**Tech Stack:** <Key technologies and libraries this goal touches.>

**Phases Index:**

- [Phase 1: <Phase Name>](./01-<phase-slug>.md)
- [Phase 2: <Phase Name>](./02-<phase-slug>.md)
- [Phase 3: <Phase Name>](./03-<phase-slug>.md)
- [Tracking](./tracking.md)

**Coverage check (machine):** every `mandatory` criterion in `contract.json` is `covers_criteria` on ≥1 task. Every task has a `phase_file` that exists in this folder. Every `consumes` resolves to a `produces` in this plan or to an external input. The DAG is cycle-free.

## Self-Review Checklist (run before handoff to /loop)

Run this list before writing `state.json.plan_status: APPROVED`:

- [ ] All `mandatory` criteria from `contract.json` are `covers_criteria` on ≥1 task
- [ ] DAG is cycle-free (every `consumes` resolves; no `T1 → T2 → T1` paths)
- [ ] Parallel candidates have pairwise-disjoint `scope_paths`
- [ ] Every task has a `phase_file` and that file exists in this folder
- [ ] No file in any task's `scope_paths` currently exceeds 300 LOC, or the task is split to keep the resulting change under the cap
- [ ] If `scope_paths` overlap a file with an open `debt.nav` entry, the plan notes whether this task addresses it or knowingly leaves it open
- [ ] No placeholders: scan for "TBD", "TODO", "implement later", "fill in", "similar to Task N" — all must be resolved inline
- [ ] Type, method, and identifier names are consistent across phase files (no `clearLayers()` in one task and `clearFullLayers()` in another)
- [ ] Each task's `acceptance` is verifiable: a verifier can run a command or read a file and judge pass/fail
- [ ] Each task's `approach` is concrete enough that an executor with zero codebase context can find the entry points

If any box is unchecked, fix the plan before handoff. If a fix isn't possible, escalate to the project owner with the specific gap.

## Relationship to Other Skills

| Skill | When it runs | Inputs from this plan |
|-------|--------------|----------------------|
| `/loop` | After `/plan` | `00-overview.md` (task DAG) + phase files (steps) + `tracking.md` (live ledger) |
| `/verify` | Whole-contract check | `covers_criteria` map from `00-overview.md` |
| `wave-analyzer.md` (in `/loop`) | Every wave construction | Tasks from `00-overview.md` frontmatter |
| `executor.md` (in `/loop`) | Each dispatched task | One phase file + `tracking.md` + task metadata from this file |
| `meta-review` (in `/loop`) | Goal close | This plan's `covers_criteria` map + the evidence it produced |
