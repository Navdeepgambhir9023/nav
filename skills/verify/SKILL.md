---
name: verify
description: Use when about to claim a goal complete, before CLOSE, or when independently re-checking whether a contract is satisfied. Runs the verifier subagent against contract.json, judges each criterion against its declared verification method and confidence threshold, and blocks closure if mandatory criteria are unmet or unverified.
license: Proprietary
compatibility: claude-code (primary), agentskills.io-compliant harnesses (e.g. codex). Requires git, jq, python3.
metadata:
  version: 1
  author: nav
  tags:
    - verify
    - gate
    - proof
  entrypoints:
    - verify_goal
allowed-tools: Read Write Edit Bash Grep Glob Agent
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

Before adjudicating any criterion:

1. **Read `.loop/memory/rules.md`** in full. Mandatory constraints (e.g. R-002: evidence capture is /verify's job, not the executor's — pre-staged evidence must be flagged).
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`). Any prior freshness/scope/contamination failures set the bar.
3. **Read `.loop/memory/patterns.md`** for any pattern that bears on the current goal.

**Cold start.** If `.loop/` does not exist, the project has not been initialized: run `bin/nav-init` once, then continue here. If `.loop/` exists but an individual memory file is absent or empty, treat it as empty and proceed — a missing ledger means a project with no recorded mistakes yet, not an error. Never halt on it, and never invent its contents. A missing memory file never relaxes the verification bar.

If a rule or recent mistake is *about to* fire (e.g. evidence file exists but its mtime predates the source it claims to verify), call it out in your per-criterion note and downgrade confidence accordingly. If a freshness or scope rule fires and you did not anticipate it, append a mistake entry to `.loop/memory/mistakes.nav` so the next run sees it.

# Verify — The Whole-Contract Gate

The `/verify` skill is the impartial gate that decides whether a goal is actually done. It is the second half of Nav's central thesis: **`/goal` defines done, `/verify` proves it.**

`/verify` does not build, does not plan, does not decide scope. It reads the contract, runs the verifier subagent against its criteria, and emits a verdict: `COMPLETE` (all mandatory satisfied, confidence ≥ threshold), `INCOMPLETE` (one or more unmet), or `UNVERIFIED` (no evidence, or confidence below threshold).

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT modify the contract, the plan, or any source file during verification. Verification is **read-only** on code and **write-only** on `.loop/goals/<id>/evidence/verification.md`.
- Do NOT claim COMPLETE without fresh evidence. Evidence that is older than the most recent edit to its target file is stale — re-run.
- Do NOT relax the bar after the fact. The `completion_mode` declared in the contract sets the bar at intake; `/verify` judges against it. Strict stays strict; shippable stays shippable.
</HARD-GATE>

## Anti-Pattern: "The Tests Pass, We're Done"

The mechanical commands can pass while the goal is unfinished. A passing test suite proves only that the test suite passes — not that the *acceptance criteria* are met, that the *business outcome* moved, or that the *strategic intent* is served. `/verify` is the only place those four questions get adjudicated independently.

Conversely: `/verify` must not invent evidence. A criterion is `UNVERIFIED` until the evidence is real, current, and attributable.

## Process Summary

1. **Load contract + evidence** — read `contract.json` (sidecar), inventory existing evidence under `.loop/goals/<id>/evidence/`
2. **Run mechanical checks** — execute every `verification_commands[]` entry; capture raw output to `evidence/tests/`
3. **Dispatch verifier subagent** — one isolated context; receive per-criterion verdict + confidence + score
4. **Adjudicate + emit verdict** — combine mechanical results + verifier judgment; write `verification.md`; emit binary verdict + 0–100 score + overall confidence
5. **Route** — `COMPLETE` → hand off to CLOSE; `INCOMPLETE` → block CLOSE, return remediation; `UNVERIFIED` → block CLOSE, request evidence or human sign-off on the unprovable criterion

## Checklist

You MUST create a task for each of these items and complete them in order:

### 1. Load Contract + Evidence
1. **Locate the active goal** — read `.loop/active`; load the goal id
2. **Read `contract.json`** — this is the source of truth for the verifier; do not rely on the markdown alone
3. **Read `contract.md`** — for context on intent, business outcome, and declared `completion_mode`
4. **Inventory existing evidence** — list files under `.loop/goals/<id>/evidence/{tests,reviews,}/` and check each evidence_ref against its target (re-run if stale)
4b. **Check declared evidence artifacts** — run `python3 "${CLAUDE_PLUGIN_ROOT}/tools/drift_check.py" --phase=verify <goal_dir>` (read-only, so it does not violate the hard gate above). Exit 2 here means a mandatory criterion declares an `evidence_artifacts[]` path that does not exist: mark those criteria `UNVERIFIED` and carry that into adjudication. Exit 1 or 64 is a tool problem, not a verdict — note it and continue. Criteria that declare no `evidence_artifacts[]` are unaffected; `evidence_required` is prose and is judged by the verifier subagent, not by this check.

### 2. Run Mechanical Checks
5. **Execute every `verification_commands[]` entry** — each one in full, captured to `.loop/goals/<id>/evidence/tests/<command-slug>.txt` with exit code and tail of output
6. **Mark each command** — `PASS` (exit 0, expected output), `FAIL` (exit ≠ 0 or unexpected output), or `SKIP` (command explicitly disabled for this goal's `completion_mode`, with reason)
7. **If any mechanical check FAILs → INCOMPLETE** — emit remediation scope to the executor; do NOT proceed to verifier subagent dispatch with red checks (the verifier judges *criteria*, not commands; red commands are a separate, cheaper, deterministic failure mode)

### 3. Dispatch Verifier Subagent
8. **Load the verifier subagent** — from `skills/verify/verifier.md`; one isolated context per `/verify` invocation
9. **Pass the verifier only what it needs** — the contract (criteria list with weights, mandatory flags, confidence threshold, completion_mode), the evidence bundle paths, and pointer to the active goal's `.loop/goals/<id>/`
10. **Receive per-criterion results** — each criterion as `{ satisfied: yes/no, weight, contribution, confidence (0–1), evidence_ref, note }` plus an overall confidence
11. **Reject if the verifier tries to widen scope** — the verifier may not add new criteria, lower the threshold, or rewrite the contract. If it tries, return to step 9 with a narrower prompt.

### 4. Adjudicate + Emit Verdict
12. **Compute the binary verdict** using the **declared** bar (NOT a fixed bar):

    | Verdict | Rule |
    |---|---|
    | `COMPLETE` | Every `mandatory` criterion: `satisfied: yes` **AND** `confidence ≥ confidence_threshold` |
    | `INCOMPLETE` | One or more `mandatory` criteria: `satisfied: no` (criterion not met) |
    | `UNVERIFIED` | One or more `mandatory` criteria: `satisfied: yes` but `confidence < threshold` OR no `evidence_ref` exists |

13. **Compute the score** — `score = Σ (satisfied ? weight : 0)` capped at 100. The score is informational; the binary verdict is authoritative for CLOSE.
14. **Write `evidence/verification.md`** — per-criterion table + overall verdict + score + overall confidence + recompute `state.json.score` and `state.json.gates.verify`
15. **Write a short human summary** — what passed, what didn't, what's needed before CLOSE

### 5. Route
16. **`COMPLETE`** → return control to `/loop` so it can take the checkpoint → CLOSE path (deployment/closure approvals per `completion_mode`)
17. **`INCOMPLETE`** → block CLOSE; emit a remediation task scoped to the unmet criteria; do NOT auto-resolve
18. **`UNVERIFIED`** → block CLOSE; either (a) request an evidence-producing task (re-run a flaky command, capture a missing artifact) or (b) route the single unprovable criterion to human sign-off; do NOT mark COMPLETE by lowering confidence or omitting evidence

## Process Flow

```dot
digraph verify {
    "Load contract.json + inventory evidence" [shape=box];
    "Run verification_commands[]" [shape=box];
    "All mechanical PASS?" [shape=diamond];
    "INCOMPLETE: mechanical failure → remediation" [shape=box];
    "Dispatch verifier subagent (isolated)" [shape=box];
    "Receive per-criterion verdicts + confidences" [shape=box];
    "All mandatory satisfied ∧ confidence ≥ threshold?" [shape=diamond];
    "Verdict: COMPLETE → /loop continues to CLOSE" [shape=doublecircle];
    "Verdict: INCOMPLETE → remediation task" [shape=box];
    "Verdict: UNVERIFIED → evidence task OR human sign-off" [shape=box];

    "Load contract.json + inventory evidence" -> "Run verification_commands[]";
    "Run verification_commands[]" -> "All mechanical PASS?";
    "All mechanical PASS?" -> "INCOMPLETE: mechanical failure → remediation" [label="no"];
    "All mechanical PASS?" -> "Dispatch verifier subagent (isolated)" [label="yes"];
    "Dispatch verifier subagent (isolated)" -> "Receive per-criterion verdicts + confidences";
    "Receive per-criterion verdicts + confidences" -> "All mandatory satisfied ∧ confidence ≥ threshold?";
    "All mandatory satisfied ∧ confidence ≥ threshold?" -> "Verdict: COMPLETE → /loop continues to CLOSE" [label="yes"];
    "All mandatory satisfied ∧ confidence ≥ threshold?" -> "Verdict: INCOMPLETE → remediation task" [label="no — criterion unmet"];
    "All mandatory satisfied ∧ confidence ≥ threshold?" -> "Verdict: UNVERIFIED → evidence task OR human sign-off" [label="no — low conf / no evidence"];
}
```

**The terminal states are three:** `COMPLETE` (green), `INCOMPLETE` (red — remediation), `UNVERIFIED` (yellow — needs evidence or human). The framework never auto-collapses UNVERIFIED into COMPLETE; that is the entire reason this skill exists.

## Reading the Verifier's Output

The verifier subagent returns:

```json
{
  "criteria": [
    {
      "id": "C1",
      "statement": "p95 < 2s @ 50k rows",
      "satisfied": true,
      "weight": 40,
      "contribution": 40,
      "confidence": 0.92,
      "evidence_ref": "evidence/tests/bench.txt",
      "note": "3 runs, p95=1.6s"
    }
  ],
  "overall_confidence": 0.93
}
```

Adjudication rules:

- **Binary verdict wins.** A criterion with `satisfied: true` and `confidence: 0.4` against a `confidence_threshold: 0.8` is `UNVERIFIED`, not `COMPLETE`. The score still includes it; the verdict still fails.
- **Evidence is mandatory.** A criterion with `satisfied: true` but `evidence_ref: null` is `UNVERIFIED`. The verifier may not "agree" without pointing at something.
- **Stale evidence is not evidence.** If `evidence_ref` points to a file whose mtime is older than the most recent edit to its target source, re-run the command. Stale evidence → re-evaluate; do not credit.

## Confidence Threshold Resolution

The threshold is declared in `contract.json`. Completion is layered and resolved **once**, at intake (invariant I5). Resolution order:

1. Per-criterion override (rare; only when a single criterion genuinely needs a different bar)
2. Per-completion-mode default: `strict → 0.8`, `shippable → 0.6`, `prototype → best-effort (recorded)`

Never lower the threshold at verify time to make a result pass. The threshold was set so that *if* a criterion meets it, you can ship; *if* it doesn't, you can't. This is the load-bearing rule of the gate.

## What `/verify` Does NOT Do

- Does not write or modify source code.
- Does not modify the contract, plan, or budget.
- Does not dispatch the executor (that's `/loop`).
- Does not invent evidence to make a failing criterion pass.
- Does not invoke CHALLENGE, PLAN, or RECONTRACT (those live in `/goal` and `/plan`).
- Does not silently flip UNVERIFIED to COMPLETE because "it's basically done."

## Relationship to `/loop`

The **harness** — not `/loop` — runs `.claude/hooks/stop-gate.sh` on every session end, registered under `hooks.Stop` in `.claude/settings.json`. The hook reads the active goal's `state.json` and refuses the stop (exit 2) when `gates.verify != COMPLETE`, when a `COMPLETE` verdict has no `evidence/verification.md`, or when source has been edited since that report was written. It allows the stop for `CLOSED`, `CANCELLED` and `blocked` goals, and for projects with no active goal.

That the hook lives outside the skill is the entire point: an agent can talk itself out of a paragraph, but it cannot talk itself out of a non-zero exit code. This is what makes "the agent claimed done but it wasn't" structurally hard rather than merely discouraged.

**Loop safety:** the hook honours `stop_hook_active` and allows a second consecutive stop, so a {OWNER} is never trapped. It surfaces the problem once; it does not hold the session hostage.

`/loop` calls `/verify` at the VERIFY stage. `/verify` may also be called standalone by a human who wants to re-check on demand — that's the repeatability guarantee — anyone can re-derive the verdict from the contract and the evidence, without rerunning the build.

## Evidence Layout

```
.loop/goals/<goal-id>/evidence/
  tests/
    <command-slug>.txt     # raw output of every verification_commands entry
  reviews/
    <task-id>.md           # per-task reviewer verdicts (verifier reads these too)
  verification.md          # written by /verify on each invocation (latest wins)
```

`/verify` writes `verification.md` on every invocation. History is preserved by date-stamping prior files into `evidence/history/` if multiple runs matter (optional; only when the {OWNER} requests diffs across runs).

## Common Failures

| Claim by `/loop` | What `/verify` actually does |
|---|---|
| "All tests pass" | Runs every `verification_commands[]` entry, including non-test commands (lint, bench, security); cites raw output |
| "The reviewer approved it" | Reads `evidence/reviews/*.md` and *re-evaluates* against the contract, not the reviewer |
| "The contract is satisfied" | For each criterion, asks: satisfied? evidenced? confidence ≥ threshold? — three independent checks |
| "It's basically done, close it" | Emits `UNVERIFIED` with the specific missing evidence; refuses to emit `COMPLETE` |

## Key Patterns

**Mechanical + judgment are not the same thing.**

```
PASS: every verification_commands[] entry → exit 0 AND expected output shape
PASS: every mandatory criterion → satisfied AND confidence ≥ threshold AND evidence_ref present
```

One without the other is not completion.

**Stale evidence is not evidence.**

If `evidence_ref`'s mtime < mtime of its target file → re-run → re-evaluate. Never carry forward a passing number from before a code change.

**Low confidence is honest.**

A flaky benchmark that gave one passing run does not produce confidence 0.9. It produces low confidence. The verifier reports what it sees, not what we want.

## Red Flags — STOP

- About to emit `COMPLETE` without fresh evidence
- A criterion's `evidence_ref` is missing or points to a deleted file
- The verifier's confidence is below the threshold but you're tempted to round up
- The mechanical checks passed but no per-criterion review has been done
- The contract was modified (RECONTRACT) after `/verify` last ran — you must re-run
- A non-mandatory criterion is failing and you're tempted to remove it from the contract to make the verdict green

## The Bottom Line

**No completion claim without fresh verification.**

Run the commands. Read the verifier's output. Adjudicate against the declared bar. Emit the verdict with evidence. Then — and only then — hand off to CLOSE.

This is non-negotiable.
```