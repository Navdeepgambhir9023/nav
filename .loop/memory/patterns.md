# Patterns

Pattern-level learnings distilled by META-REVIEW (stage S16). Each entry
documents a behavior that recurred across multiple goals or that the
framework's design only made visible through dogfooding.

Skills should read this file at the start of a goal and surface
relevant patterns to the founder or planner.

## P-001: Wave-analyzer and transitive require
**First observed:** mini-migration-goal (2026-06-20)
**Source mistake:** M-003

The wave-analyzer only checks direct `scope_paths` overlap between
parallel-eligible tasks. It does NOT follow transitive `require()` or
`import` targets. Two tasks with disjoint `scope_paths` can still share
a non-scope_path target file, and the analyzer will place them in the
same wave regardless.

**Implication for planners:** When authoring tasks, if two parallel
candidates both depend on a file outside either task's `scope_paths`,
the plan's Risks section must call this out. The wave-analyzer is
correct (per spec) but planners must not rely on it to catch transitive
coupling. If the shared file is edited by an earlier task, the later
parallel tasks may be running against a version that does not exist
yet — a stale-read race.

**Affected goals:** mini-migration-goal (predicted, did not occur in
practice because T2 and T3 both required the *same* unedited
`legacy/Button.js`).

## P-002: 1-task smoke tests verify the gate but not the executor's distributed discipline
**First observed:** smoke-test-loop (2026-06-21)
**Source mistake:** M-004

A single-task smoke test of `/loop` can hit `COMPLETE` cleanly, exercise
`/verify`, write `evidence/`, run KB UPDATE / DEBT HARVEST / META-REVIEW
in order — and still leave the most failure-prone parts of the engine
completely unexercised: worktree isolation, parallel dispatch, prompt
template substitution, the executor's `steps_completed[]` /
`tracking_commits[]` return shape, the reviewer's cross-check against
git log.

**Implication for engine validation:** A 1-task smoke test is the
*minimum* signal — it tells you the gate fires, the journal is
append-only, and the KB/debt/meta passes don't crash. It does NOT
tell you `/loop` actually does the hard part (parallel execution). To
validate the full engine, the smoke test must:

1. Have ≥2 tasks with disjoint `scope_paths` and a `consumes` edge
   between them, so the wave-analyzer's topological signal actually
   does work.
2. Be dispatched via real subagent calls (Agent tool), not inline,
   so the executor prompt template is actually substituted and the
   return contract actually surfaces.
3. Use real worktrees (or a stand-in: a fresh clone at a different
   path), so isolation guarantees are exercised.

**Affected goals:** smoke-test-loop (predicted and observed).

**Action item:** Add a `tools/loop-smoke-multi-task.sh` that walks
this 2-task pattern non-interactively. Until that exists, treat the
1-task smoke as "gate path verified, executor path unverified."

## P-003: Multi-task smoke is the executor's release gate

**First observed:** loop-smoke-multi-task (2026-06-21)
**Source mistake:** M-004, M-005

P-002 said a 1-task smoke verifies the gate but not the executor's
distributed discipline. The follow-on driver at
`tools/loop-smoke-multi-task.sh` closes that gap by exercising:

- 2 tasks with disjoint `scope_paths` and a `consumes` edge
- real `git worktree add` worktree isolation per task (one
  worktree per task, plus a tracking worktree so the engine
  repo's main branch stays pristine)
- the journal shape the engine's `/loop` produces — `WAVE_ANALYZED`
  with `parallel: true` and 2 tasks, `WAVE_DISPATCHED` with 2
  distinct worktree paths, `TASK_EXECUTED` with `steps_completed[]`
  and `tracking_commits[]` for each task. (The driver produces
  the journal directly — the subagent mechanism that produces
  these events in production is a separate concern; see M-005's
  "Scope honesty" note.)
- a journal that the fixture `tools/test_smoke_driver.sh`
  asserts 3 invariants against, and the script re-runs cleanly
  twice in a row (idempotent — second run produces the same
  green journal, no leftover worktrees or branches).

**Implication for engine validation:** Before any release of /loop
that touches the executor's parallel path, run
`bash tools/loop-smoke-multi-task.sh`. If the 3 invariants
don't pass, the executor's distributed discipline has regressed.

**Affected goals:** loop-smoke-multi-task (predicted and observed).

**Action item:** Add the smoke driver to the engine's pre-release
checklist. Until that's done, run it manually after any change to
`skills/loop/executor.md`, `skills/loop/wave-analyzer.md`, or
`skills/loop/SKILL.md`. The subagent-mechanism follow-on (a real
`claude` invocation per task) is a separate concern tracked in
M-005's fix section.
