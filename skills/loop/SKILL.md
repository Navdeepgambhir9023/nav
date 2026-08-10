---
name: loop
description: Use when an ACTIVE goal exists and work is ready to be executed. Drives the engine through waves of parallel tasks, runs mechanical verification, calls /verify at the gate, and blocks CLOSE until the contract is satisfied. The orchestrator between /goal's intent and /verify's proof.
license: Apache-2.0
compatibility: "claude-code (primary); agentskills.io-compliant harnesses (Codex, etc.). System deps: git, python3, jq, bash."
metadata:
  version: 1
  author: nav
  tags:
    - execute
    - engine
    - waves
  entrypoints:
    - loop_run
allowed-tools: Read Write Edit Bash Grep Glob Agent CronCreate CronDelete CronList NotebookEdit WebFetch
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

Before dispatching any wave:

1. **Read `.loop/memory/rules.md`** in full. Mandatory constraints distilled from prior mistakes.
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`). Note any `kind` or `tags` that match the work you're about to dispatch.
3. **Read `.loop/memory/patterns.md`** for any pattern that bears on the current goal.

**Cold start.** If `.loop/` does not exist, the project has not been initialized: run `bin/nav-init` once, then continue here. If `.loop/` exists but an individual memory file is absent or empty, treat it as empty and proceed — a missing ledger means a project with no recorded mistakes yet, not an error. Never halt on it, and never invent its contents.

If any rule or recent mistake matches a task you're about to dispatch, surface it to the executor subagent's prompt as an additional constraint. Memory is not advisory.

# Loop — The Engine

The `/loop` skill is the engine that turns an ACTIVE contract into a CLOSED goal. It owns the orchestration state machine, dispatches work through subagents, runs the mechanical and verifier gates, and is the only place where scope can actually be built.

`/goal` defines done. `/verify` proves done. **`/loop` makes done happen.**

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT start work unless `.loop/active` points to a goal with `status: ACTIVE` and a valid `contract.json`. If not, return control to the user — the goal intake (or RECONTRACT) is incomplete.
- Do NOT modify the contract, plan, registry, or any state.json field that isn't `state.json`'s own. Plan changes require a RECONTRACT.
- Do NOT skip the verification gate. Every claim of task completion runs `/verify` before advancing.
- Do NOT execute more than one wave concurrently without worktree isolation (I11). Parallel tasks must have disjoint `scope_paths` and a satisfied `consumes` edge.
</HARD-GATE>

## Anti-Pattern: "Just One More Iteration"

Two ways the engine lies about progress: it keeps iterating after the bar is met (gold-plating), and it accepts an executor's self-report without independent verification. Both are the same trap — trusting a single signal. `/loop` is structured to require *two* independent signals before advancing: executor success **and** reviewer/verifier judgment **and** mechanical verification.

## Process Summary

1. **Load state** — read active goal + contract + plan + state.json; resume from current stage
2. **Analyze waves** — read `wave-analyzer.md`; group remaining plan tasks into parallel-eligible waves
3. **Dispatch wave** — fan out to one executor subagent per task in a worktree; wait for all
4. **Review each task** — dispatch reviewer subagent per task; collect PASS/CHANGES
5. **Mechanical verification** — run `verification_commands[]` from the contract; capture raw output
6. **Whole-contract verification** — call `/verify` (dispatch verifier subagent + adjudicate verdict)
7. **Gate** — `COMPLETE` → checkpoint → approvals → CLOSE; `INCOMPLETE`/`UNVERIFIED` → remediation bounded by `retries_per_task`; bounded budget exhaustion → ESCALATED
8. **Persist state** — update `state.json`, append `journal.nav`, advance wave/task pointers

## Journal event vocabulary

This is the **AUTHORITATIVE enum** for all `journal.nav` emitters. Any emitter using a different vocabulary must be updated to match. The 8 canonical events in lifecycle order:

| Event | Payload Schema |
|-------|----------------|
| `GOAL_STARTED` | `{event, goal, ts, note?}` |
| `WAVE_ANALYZED` | `{event, wave, tasks[], parallel, disjoint_check, topological_check, ts}` |
| `WAVE_DISPATCHED` | `{event, wave, tasks[], worktrees[], mode, ts}` |
| `TASK_EXECUTED` | `{event, task, status, steps_completed[], tracking_commits[], diff_summary, ts}` |
| `TRACKING_VERIFIED` | `{event, task, expected_steps, checked_steps, cross_check, ts}` |
| `MECHANICAL_VERIFICATION` | `{event, command, exit_code, verdict, ts}` |
| `VERIFIER_VERDICT` | `{event, verdict, score, confidence, ts}` |
| `GOAL_CLOSED` | `{event, goal, verdict, score?, ts}` |

## Checklist

You MUST create a task for each of these items and complete them in order. On every restart, resume from the last persisted state.

### 1. Load State
1. **Locate the active goal** — read `.loop/active`; if empty or the goal's status ≠ ACTIVE, halt and tell the user to run `/goal` (or `/goal`'s RECONTRACT path)
2. **Load the contract** — read `contract.json` (sidecar); remember `completion_mode`, `confidence_threshold`, `budgets`
3. **Load the plan** — schema-aware:
   - **Schema 2 (current):** read `.loop/goals/<id>/plan/00-overview.md`. Frontmatter carries the same `tasks[]` fields as legacy `plan.md` plus `phase_file`. `tracking.md` is the live ledger for resume.
   - **Schema 1 (legacy):** read `.loop/goals/<id>/plan.md` if no `plan/` folder exists. Emit a `PLAN_LEGACY_FORMAT_DETECTED` journal event (do **not** halt). The {OWNER} is expected to run `skills/plan/migrate-single-file-plan.sh <id>` to upgrade; until then, `{PHASE_FILE}` and `{TRACKING_FILE}` are empty in dispatch prompts.
   - Enumerate tasks with their `status`, `scope_paths`, `produces`, `consumes`, `depends_on` (and `phase_file` if schema 2).
4. **Load state.json** — read `state.json`; resume from `stage` + `active_task` + last wave cursor; check `state.plan.schema_version` (1 or 2) to confirm the read path matched
5. **Check budgets** — compute remaining `tokens`, `loops`, `retries_per_task`; if any exhausted, jump to step 8 with verdict `ESCALATED` (recovery path: *budget exhausted or underwater* — surface score + value/effort, let the {OWNER} raise budget, rescope, or stop; never auto-complete)
6. **Re-run drift check** — at every restart, run `python3 "${CLAUDE_PLUGIN_ROOT}/tools/drift_check.py" <goal_dir>` (inside the Nav framework repo itself, `python3 tools/drift_check.py <goal_dir>`). On exit 0, proceed. On exit 2, write `state.blocked{class:DRIFT,reason}`, halt, and notify the {OWNER}. Exit 1 (check error) or 64 (usage error) is a tool problem, not drift: do **not** block the goal — journal it and proceed. Append `DRIFT_CHECK_RERUN_PASSED` (exit 0) or `DRIFT_CHECK_RERUN_FAILED` (exit 2) to `journal.nav`.
7. **Check interrupt signal** — read `state.control` (PAUSE/REDIRECT/CANCEL); honor at the next safe point

### 2. Analyze Waves
7. **Read `wave-analyzer.md`** — the three dependency signals and the wave-construction algorithm
8. **Group remaining tasks into waves** — topological-first (`produces/consumes`), then `depends_on`, then `scope_paths` conflict detection
9. **Identify parallel-eligible tasks** — disjoint `scope_paths` AND no unsatisfied `consumes` edge; mark the rest as serial in this wave
10. **Persist wave plan** — append to `state.json.waves[]` so a crash mid-wave can resume

### 3. Dispatch Wave
11. **For each parallel-eligible task** — declare each parallel-eligible task as a Claude Code subagent with `isolation: worktree`. The harness creates the worktree at `<repo-root>/.claude/worktrees/<task-id>/` on a `worktree-<task-id>` branch; Nav declares the intent, the harness does the plumbing. {OWNER} runs `git worktree list` (or `ls .claude/worktrees/`) to inspect. Dispatch the executor subagent with the `executor.md` template. Fill placeholders per the plan schema:
    - **Schema 2 (folder):** `{PHASE_FILE}` = `plan/<phase_file>` from the task's frontmatter; `{TRACKING_FILE}` = `plan/tracking.md`. Include both in the prompt — the executor reads the phase file for steps and writes to `tracking.md` after each step.
    - **Schema 1 (legacy):** `{PHASE_FILE}` = ""; `{TRACKING_FILE}` = "". The executor prompt omits the "Your Phase File" and "Discipline Reminder" sections and replaces the closing line with the legacy-mode reminder (see `executor.md` Schema 1 fallback).
    - In both cases, also pass: contract excerpt (relevant criteria), task `scope_paths`, `produces`/`consumes` contracts, in-scope markers, `{WORKTREE_PATH}`.
12. **For each serial task** — by default serial tasks run in the main checkout (no worktree isolation); dispatch the executor in the main worktree after parallel tasks complete (or first, if the wave is mostly serial). Only isolate a serial task into a worktree when the contract explicitly says otherwise. Same placeholder rules as step 11.
13. **Wait for all dispatches in the wave** — collect `BLOCKED:<class>` returns, executor reports (with new `steps_completed[]` and `tracking_commits[]` fields), and any unhandled exceptions
14. **On `BLOCKED`** — write `state.blocked{class,reason}`, halt, notify the {OWNER} (recovery path: *blocked / reconcile*). Do not invent a path forward.
15. **On executor success** — proceed to step 4 for each task. Schema 2 returns must include `tracking_commits[]`; cross-check those commits against `git log` to confirm the agent actually flipped `tracking.md` and not just claimed it did.

### 4. Review Each Task
16. **Dispatch reviewer subagent per task** — read `evidence/reviews/<task-id>.md` for verdict; PASS/CHANGES. **Schema 2 additional check:** the reviewer must cross-check the executor's `steps_completed[]` against `tracking.md`'s checked items for this task (and against the SHAs in `tracking_commits[]` via `git log`). A mismatch is `CHANGES` with a diff in the review.
17. **On CHANGES** — increment `task.attempts`; if `attempts < retries_per_task`, return to step 11 for that task with the reviewer's diff; if exhausted, escalate (recovery path: *failed review / INCOMPLETE*)
18. **On PASS for all tasks in wave** — proceed to step 5

### 5. Mechanical Verification
19. **Run every entry in `contract.verification_commands[]`** — capture stdout+stderr+exit to `evidence/tests/<command-slug>.txt` (overwrite prior; freshness is required)
20. **Mark each command** — PASS / FAIL / SKIP (with reason); if any FAIL, jump to step 7 with verdict `INCOMPLETE` (recovery path: *failed test / INCOMPLETE*)

### 6. Whole-Contract Verification
21. **Call `/verify`** — it dispatches the verifier subagent and adjudicates; you provide contract, evidence bundle, plan state
22. **Receive verdict** — `COMPLETE` / `INCOMPLETE` / `UNVERIFIED`; `/verify` writes `evidence/verification.md` and updates `state.gates.verify`
23. **Persist state** — update `state.json.score`, `state.json.gates`, journal the verdict

### 7. Gate
24. **`COMPLETE`** → checkpoint: snapshot `state.json` + git ref to `checkpoints/<label>.json`; then move to deployment/closure approvals per `completion_mode`
24a-pre. **DEBT HARVEST** — before META-REVIEW, dispatch the `/debt` skill (`skills/debt/SKILL.md`). For TypeScript/JavaScript, it runs `npx fallow audit` scoped to the just-closed goal's changes and appends new findings (dead code, duplication, complexity, circular dependencies, boundary violations) to `.loop/memory/debt.nav` (idempotent — already-tracked findings are skipped by fingerprint). Other languages are reported as not-yet-supported rather than approximated. The skill returns a summary (findings by category, new count) which the engine logs to `journal.nav` as `DEBT_HARVEST_COMPLETED`.
24a. **META-REVIEW dispatch** — before flipping the registry status, invoke the memory skill (`skills/meta-review/SKILL.md`, stage S16) inline. Pass `goal_id`, `journal.nav`, `evidence/verification.md`, and the final `state.json`. The memory skill reads mistakes.nav, decides whether to append new entries, distill patterns, or promote recurrences to rules.md. It returns a summary of what was written.
24b. **KB UPDATE** — after META-REVIEW, before flipping the registry status, run a KB update pass. Read `kb/product.md`, `kb/architecture.md`, `kb/principles.md`, `kb/rules.md`, `kb/glossary.md`, `kb/decisions.md`. **If `kb/` does not exist at all**, the {OWNER} has not run `/nav:kb-init` — log `KB_ABSENT` to the journal, recommend `/nav:kb-init` in the close summary, and continue. Do **not** halt CLOSE on it: a project that has opted out of the KB must still be able to close a goal. Individual missing files are treated the same way — skip them, note them, continue. The `KB_GAP` halt below applies only when `kb/` exists and a *specific* file needs {OWNER}-curated content the engine cannot write. For the just-closed goal, identify what changed: new modules/components → `architecture.md`; new product capabilities or scope boundaries → `product.md`; new principle patterns observed (e.g., a recurring ceiling category) → `kb/principles.md`; new project-level rules observed → `kb/rules.md`; new terminology introduced → `kb/glossary.md`; non-obvious choices made during execution → `kb/decisions.md` (as a new ADR). Append (never overwrite {OWNER} content); cite the goal_id as the source. If nothing changed, log `KB_UPDATE_NOOP` to the journal and continue. If {OWNER}-curated content is needed (e.g., "what is the product?"), surface the gap as a `KB_GAP` journal event and **halt CLOSE** — the {OWNER} must either fill the gap or explicitly defer it via the registry entry.
25. **`INCOMPLETE`** → blocked criterion list returned by `/verify`; create remediation task(s) targeting the unmet criteria; loop back to step 7 of the wave analyzer if remediation is non-trivial, or step 11 if trivial; **then dispatch DEBT HARVEST** (capture shortcuts even if the goal didn't finish); **then dispatch META-REVIEW** (the gap that produced INCOMPLETE is itself a candidate mistake); **then KB UPDATE** (note the gap as a `KB_GAP` if it surfaced new product truth the KB didn't have)
26. **`UNVERIFIED`** → either generate an evidence-producing task, or route the single unprovable criterion to {OWNER} sign-off via the contract's `verification_method: human` path; **then dispatch DEBT HARVEST**; **then dispatch META-REVIEW** (the freshness/contamination failure is the load-bearing case for memory); **then KB UPDATE**
27. **Budget exhausted (token/loop/retry)** → write `state.blocked{class:BUDGET_EXHAUSTED,reason}`, notify {OWNER} with current score + value/effort; never auto-complete (recovery path: *budget exhausted*); dispatch META-REVIEW with a note that budget exhaustion is the cause; KB UPDATE is optional here (only if the partial work produced KB-relevant changes); DEBT HARVEST is **required** even on partial work — shortcuts taken under pressure are exactly the ones most likely to rot
28. **`CANCEL` signal received** → checkpoint; flush partial work + discoveries to `backlog.json`; mark goal `CANCELLED` in registry; META-REVIEW is optional for CANCELLED goals — skip if no evidence was produced; KB UPDATE is also optional — skip for pure CANCELLED with no KB-relevant discoveries; DEBT HARVEST is **optional** — only run if source files were written before the CANCEL

### 8. Persist State
29. **Update `state.json`** — stage, active_task, gates, score, budget ledger, blocked, checkpoints, **and `plan` block**:
    ```json
    "plan": {
      "schema_version": 2,
      "path": ".loop/goals/<id>/plan/",
      "tracking_commits": ["<sha>", "..."],
      "phase_file_skipped_reason": null
    }
    ```
    - `schema_version` is 2 for folder plans, 1 for legacy `plan.md`. Written once at plan-load (step 3) and read on restart to confirm the read path.
    - `tracking_commits[]` accumulates the SHAs the executor returned in `tracking_commits[]`. On restart, `/loop` re-validates them against `git log` and against `tracking.md`'s checked items — a missing commit is `BLOCKED:TRACKING` and halts the wave.
    - `phase_file_skipped_reason` is `null` for schema 2 and `"legacy_schema"` for schema 1 (executor prompts dropped the phase-file + tracking discipline sections).
30. **Append to `journal.nav`** — one line per dispatch/verdict/checkpoint/budget event
31. **Advance** — to next wave, or to terminal state (CLOSED / BLOCKED / CANCELLED)

## Process Flow

```dot
digraph nav_engine {
    "Load state + budgets + control" [shape=box];
    "Budget exhausted?" [shape=diamond];
    "ESCALATED → notify {OWNER}" [shape=box];
    "CANCEL signal?" [shape=diamond];
    "CANCEL: checkpoint + flush backlog + mark CANCELLED" [shape=box];
    "Analyze waves (wave-analyzer.md)" [shape=box];
    "Tasks remaining?" [shape=diamond];
    "All done: jump to mechanical verification" [shape=box];
    "Dispatch wave (executor.md + worktrees)" [shape=box];
    "BLOCKED returned?" [shape=diamond];
    "BLOCKED: write state, halt, notify" [shape=box];
    "Dispatch reviewer per task" [shape=box];
    "Any CHANGES?" [shape=diamond];
    "Bounded retry: back to dispatch" [shape=box];
    "All PASS: run verification_commands" [shape=box];
    "Any command FAIL?" [shape=diamond];
    "INCOMPLETE: remediation task" [shape=box];
    "Call /verify for whole contract" [shape=box];
    "Verdict?" [shape=diamond];
    "COMPLETE: checkpoint + approvals + CLOSE" [shape=doublecircle];
    "INCOMPLETE: remediation (back to wave analysis)" [shape=box];
    "UNVERIFIED: evidence task OR human sign-off" [shape=box];
    "Persist state.json + journal.nav" [shape=box];

    "Load state + budgets + control" -> "Budget exhausted?";
    "Budget exhausted?" -> "ESCALATED → notify {OWNER}" [label="yes"];
    "Budget exhausted?" -> "CANCEL signal?" [label="no"];
    "CANCEL signal?" -> "CANCEL: checkpoint + flush backlog + mark CANCELLED" [label="yes"];
    "CANCEL signal?" -> "Analyze waves (wave-analyzer.md)" [label="no"];
    "Analyze waves (wave-analyzer.md)" -> "Tasks remaining?";
    "Tasks remaining?" -> "All done: jump to mechanical verification" [label="no"];
    "Tasks remaining?" -> "Dispatch wave (executor.md + worktrees)" [label="yes"];
    "Dispatch wave (executor.md + worktrees)" -> "BLOCKED returned?";
    "BLOCKED returned?" -> "BLOCKED: write state, halt, notify" [label="yes"];
    "BLOCKED returned?" -> "Dispatch reviewer per task" [label="no"];
    "Dispatch reviewer per task" -> "Any CHANGES?";
    "Any CHANGES?" -> "Bounded retry: back to dispatch" [label="yes, attempts < cap"];
    "Any CHANGES?" -> "All PASS: run verification_commands" [label="no"];
    "All PASS: run verification_commands" -> "Any command FAIL?";
    "Any command FAIL?" -> "INCOMPLETE: remediation task" [label="yes"];
    "Any command FAIL?" -> "Call /verify for whole contract" [label="no"];
    "Call /verify for whole contract" -> "Verdict?";
    "Verdict?" -> "COMPLETE: checkpoint + approvals + CLOSE" [label="COMPLETE"];
    "Verdict?" -> "INCOMPLETE: remediation (back to wave analysis)" [label="INCOMPLETE"];
    "Verdict?" -> "UNVERIFIED: evidence task OR human sign-off" [label="UNVERIFIED"];
    "UNVERIFIED: evidence task OR human sign-off" -> "Persist state.json + journal.nav";
    "INCOMPLETE: remediation (back to wave analysis)" -> "Persist state.json + journal.nav";
    "COMPLETE: checkpoint + approvals + CLOSE" -> "Persist state.json + journal.nav";
    "INCOMPLETE: remediation task" -> "Persist state.json + journal.nav";
    "Bounded retry: back to dispatch" -> "Persist state.json + journal.nav";
    "BLOCKED: write state, halt, notify" -> "Persist state.json + journal.nav";
    "All done: jump to mechanical verification" -> "All PASS: run verification_commands";
}
```

**The terminal state is `CLOSED`.** Other terminal-but-not-closed states: `BLOCKED` ({OWNER} must resolve), `ESCALATED` ({OWNER} must raise budget or rescope), `CANCELLED` ({OWNER}-initiated).

## Serial Opt-Out

Most goals run in waves. To force serial execution for a small prototype-mode goal where strict ordering matters (and parallel speedup is wasted complexity), set in `contract.json`:

```json
{ "execution": { "style": "serial" } }
```

Default is `wave`. Serial is the explicit exception, never the default — because for migrations like "React-JS → Next/TypeScript" the default *must* be parallel.

## State Persistence Contract

Every `/loop` tick writes:

- `state.json` — full file rewrite (small, deterministic; resumable from here alone)
- `journal.nav` — append-only audit (one event per dispatch, verdict, budget delta, checkpoint)
- `checkpoints/<label>.json` — snapshot before reconcile, deployment, close, RECONTRACT

These three files are the resumability surface (I4). A crash mid-tick is recoverable by reading the last persisted `state.json` and replaying from the journal forward.

## Continuous Execution

Once a goal is ACTIVE and the engine has started, advance wave→wave→task→task without prompting. The only reasons to stop and surface to the {OWNER} are:

- `BLOCKED` with a class the engine cannot resolve (missing dependency, ambiguous intent, {OWNER} decision required)
- Budget exhaustion (token / loop / retry) — `ESCALATED`
- Verdict `UNVERIFIED` requiring human sign-off on a single criterion
- `CANCEL` signal received

Everything else advances automatically. The interruption protocol (PAUSE/REDIRECT/CANCEL) is how the {OWNER} enters the loop; that is the *only* intended human-in-loop point during execution.

## Key Patterns

**Wave execution, not single-task loop.** A 5-year React-JS → Next/TypeScript migration has hundreds of files. Serial dispatch is the wrong shape — the plan's produces/consumes graph already encodes the order, and waves let independent slices advance in parallel. See `wave-analyzer.md` for the algorithm.

**Two independent signals before advancing.** Executor success alone is not enough. Every wave passes through reviewer (per-task) and verifier (whole-contract) before the engine considers work done. If either is missing, advance is blocked.

**Checkpoint before irreversible transitions.** Reconcile, deployment, close, RECONTRACT — all take a `checkpoints/<label>.json` snapshot first. The checkpoint is the rollback surface (invariant I15: checkpoint before major transitions).

**Budgets are recommendations, not completions.** When token or loop budget exhausts, the engine surfaces the gap with current score and value/effort. The {OWNER} decides: raise budget, rescope, or stop. The engine never silently closes.

**Discoveries go to the backlog.** Executor returns a `discoveries: [...]` field? Write to `.loop/backlog.json` (I19). Do not expand the active scope. Scope grows only via RECONTRACT.

## Red Flags — STOP

- About to advance without reviewer PASS for every task in the wave
- About to skip `/verify` because "the commands all passed"
- About to modify the contract to make a failing criterion pass
- About to mark a goal CLOSED while `state.gates.verify` is not `COMPLETE`
- About to run two parallel tasks in the same worktree
- About to dispatch a wave with unsatisfied `consumes` edges

## Relationship to Other Skills

| Skill | When it runs | Inputs from `/loop` |
|-------|--------------|---------------------|
| `/goal` | Before `/loop`; RECONTRACT during | ACTIVE contract |
| `/plan` | Between `/goal` and `/loop` (unless execution.style = serial-prototype-skip) | ACTIVE contract → DAG |
| `/verify` | Every whole-contract check; on demand | ACTIVE contract, evidence bundle |
| `executor.md` | Each dispatched task | task spec, scope_paths, produces/consumes, contract excerpt, **phase_file + tracking_file (schema 2)** |
| `wave-analyzer.md` | Every wave construction | plan tasks with metadata |
| META-REVIEW (in `/loop`) | After gate verdict (step 24a) | ACTIVE contract, OUTCOME evidence, four feedback loops |
| DEBT HARVEST (in `/loop`) | Before META-REVIEW (step 24a-pre) | Static-analysis findings over the goal's changed source files |
| KB UPDATE (in `/loop`) | After META-REVIEW (step 24b) | `kb/*.md` files; goal_id; changes produced this goal |

## The Bottom Line

**Advance waves. Verify before claiming done. Honor the gate. Never auto-complete.**

A goal without waves is a serial slog. A wave without verification is theater. A verification without the gate is a trust-me. `/loop` is the engine that holds all three together — and stops when the {OWNER} says stop, the budget runs out, or the contract is satisfied.

**The KB must be current before CLOSE.** Step 24b runs after META-REVIEW and blocks CLOSE if a `KB_GAP` surfaces {OWNER}-curated content the engine cannot fill on its own. The product truth lives in `kb/`; the engine scar tissue lives in `.loop/memory/`. Both layers are required, and both are kept current by `/loop` at goal close.