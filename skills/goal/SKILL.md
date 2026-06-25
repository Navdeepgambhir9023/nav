---
name: goal
description: "You MUST use this skill when a user starts a new goal — clarifying intent, classifying the work, writing a verifiable contract, and registering it in the active goal registry. Runs before /plan and /loop. Never start building on a vague request."
metadata:
  version: "1"
  tags: "intake,clarify,contract"
  entrypoints: "/goal"
  author: "nav"
---

## Before You Start — Read Memory

Before doing anything else in this skill:

1. **Read `.loop/memory/rules.md`** in full. These are mandatory constraints distilled from prior mistakes.
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`). Note any `kind` or `tags` that match the work you're about to do.
3. **Read `.loop/memory/patterns.md`** for any pattern that bears on the current goal.

If any rule or recent mistake matches the task at hand, surface it to the founder in your first response *before* asking CLARIFY questions. The memory layer exists to prevent repeating the same mistake; it is not advisory.

# Goal Intake — Turning Vague Requests Into Verifiable Contracts

The `/goal` skill owns the intake half of Nav: turn a vague ask into a **contract** that is verified to the bar it declares. Nothing else runs until the contract is ACTIVE and approved.

This skill is the single trust boundary between the human and the engine. Subagents cannot converse with the user; they cannot improvise a contract; they cannot start work without one. `/goal` is where "done" is defined in writing.

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT invoke /plan, /loop, /verify, or any implementation skill until the contract is APPROVED and the registry entry points at it.
- Do NOT write code, scaffold a project, modify source, or take any irreversible action during intake.
- The contract is the single source of truth for "done." It must be **complete, approved, and verified-as-verifiable** before the engine may run.
</HARD-GATE>

## Anti-Pattern: "This Is Too Simple To Need A Contract"

Every goal goes through this skill. A one-line tweak, a config change, a single-criterion bugfix — all of them. Simple goals are where undeclared scope and unverified work cause the most silent damage.

A short contract (one or two criteria, prototype bar) is still a contract. The rigor scales; the discipline does not.

## Process Summary

1. **Context & Discovery** — understand current state, load profile, find similar prior goals
2. **Clarify** — ask one question at a time until no blocking ambiguity remains
3. **Classify** — propose the five-tuple, confirm with user if confidence < threshold
4. **Contract** — write `contract.md` + `contract.json` (sidecar) for verifier, commit, request approval
5. **Register** — write the goal entry, set `.loop/active`, hand off to `/plan` or `/loop`

## Checklist

You MUST create a task for each of these items and complete them in order:

### 1. Context & Discovery
1. **Load Nav policy** — read `CLAUDE.md` (if present) and the active profile from `.loop/profiles/` (default: `founder`)
2. **Check the registry** — read `.loop/registry.json`; do not start a new goal while one is `ACTIVE`
3. **Look up similar prior goals** — if memory products or patterns are present, scan for analogous goals to seed estimates and acceptance phrasing
4. **Confirm product context** — if the goal mentions a product, read its entry under `.loop/memory/products/<product>/` (lifecycle, metrics, recent goals)

### 2. Clarify
5. **Ask clarifying questions one at a time** — prefer `AskUserQuestion` (multi-choice) over open-ended. Focus on: business outcome, scope, success criteria, non-negotiables
6. **Stop asking when there is no blocking ambiguity** — record residual assumptions in the contract rather than asking

### 3. Classify
7. **Propose the five-tuple** — `{taxonomy, execution_mode, completion_mode, template, confidence}` plus the lifecycle-aware mode defaults from `§0.3` of FRAMEWORK_SPEC.md
8. **Confirm with the user if confidence < threshold (profile default 0.7)** — never silently proceed on an uncertain classification
9. **Check resource capacity** — read `.loop/resources.json` (if present); flag in the contract if committing would exceed `hours`/`token_budget`/`focus_capacity`

### 4. Contract
10. **Write `contract.md`** to `.loop/goals/<goal-id>/` with frontmatter + every section required by FRAMEWORK_SPEC.md §6.1 (including `business_outcome`, weighted criteria with `mandatory` flags, `verification_commands[]`, `confidence_threshold`, `budgets`, `completion_mode`)
11. **Write the sidecar `contract.json`** — same goal, machine-readable. Must contain every criterion's `verification_method` and `evidence_required` so the verifier can read it without parsing markdown
12. **Commit the contract files** — atomic commit; status moves to `PROPOSED` (registry) → `ACTIVE` (registry) only on human approval
13. **Self-review** — placeholders, contradictions, ambiguity, scope; fix inline (mirror brainstorming's self-review loop)
14. **User reviews the contract** — ask user to read `.loop/goals/<goal-id>/contract.md` and approve, revise, or reject

### 5. Register
15. **Update `.loop/registry.json`** — append the goal entry with `taxonomy, mode, classification_confidence, depends_on, status:ACTIVE`, set `outcome_status:n/a` and the four success fields to `pending`
16. **Set `.loop/active`** to this goal id (enforces I1 — one active goal)
17. **Hand off** — invoke `/plan` for execution modes that need a plan, or `/loop` for prototype/maintenance; do not start either until this skill has exited

## Process Flow

```dot
digraph goal_intake {
    "Load policy + profile"    [shape=box];
    "Goal already ACTIVE?"     [shape=diamond];
    "Block: complete/close existing goal first" [shape=box];
    "Clarify (one Q at a time)" [shape=box];
    "Blocking ambiguity remains?" [shape=diamond];
    "Propose classification 5-tuple + confidence" [shape=box];
    "Confidence < threshold?"  [shape=diamond];
    "Confirm with user"        [shape=box];
    "Write contract.md + contract.json (PROPOSED)" [shape=box];
    "Self-review (fix inline)" [shape=box];
    "User approves contract?"  [shape=diamond];
    "Approve: ACTIVE + register + set active pointer" [shape=doublecircle];
    "Reject: revise (back to Clarify)" [shape=box];

    "Load policy + profile" -> "Goal already ACTIVE?";
    "Goal already ACTIVE?" -> "Block: complete/close existing goal first" [label="yes"];
    "Goal already ACTIVE?" -> "Clarify (one Q at a time)" [label="no"];
    "Clarify (one Q at a time)" -> "Blocking ambiguity remains?";
    "Blocking ambiguity remains?" -> "Clarify (one Q at a time)" [label="yes"];
    "Blocking ambiguity remains?" -> "Propose classification 5-tuple + confidence" [label="no"];
    "Propose classification 5-tuple + confidence" -> "Confidence < threshold?";
    "Confidence < threshold?" -> "Confirm with user" [label="yes"];
    "Confidence < threshold?" -> "Write contract.md + contract.json (PROPOSED)" [label="no"];
    "Confirm with user" -> "Write contract.md + contract.json (PROPOSED)";
    "Write contract.md + contract.json (PROPOSED)" -> "Self-review (fix inline)";
    "Self-review (fix inline)" -> "User approves contract?";
    "User approves contract?" -> "Approve: ACTIVE + register + set active pointer" [label="yes"];
    "User approves contract?" -> "Reject: revise (back to Clarify)" [label="no"];
}
```

**The terminal state is a registered ACTIVE goal.** Do NOT invoke /plan or /loop before that. The workflow is:

```
/goal → /plan (or directly /loop for prototype/maintenance) → /loop → /verify → META-REVIEW
```

After /goal exits, the active contract is the source of truth. Nothing else may redefine "done" until the next RECONTRACT.

## The Process

**Loading policy and context:**

- Read `CLAUDE.md` for project-level rules (per FRAMEWORK_SPEC.md I5 — project CLAUDE.md is a completion layer resolved into the contract).
- Read the active profile from `.loop/profiles/<active>.md`. Default to `founder` if none is set. The profile sets default `execution_mode`, `completion_mode`, `confidence_threshold`, and the approval policy.
- If `.loop/resources.json` exists, note `hours`, `token_budget`, `focus_capacity` — you will need them at hand-off (I21).
- If `.loop/registry.json` has prior goals for the same product, glance at their four success verdicts (`technical_success`, `business_success`, `learning_success`, `strategic_success`) — they inform estimates and prior-similar scoring.

**Clarifying:**

- One question at a time. Prefer `AskUserQuestion` multi-choice. Avoid asking things you can answer from context (existing code, prior goals, the profile, the product's lifecycle).
- The minimum information needed before you can write a contract:
  1. **Business outcome** (what user-visible change in the world is this for?)
  2. **Scope** (in/out)
  3. **Success criteria** (what would you measure to know it worked?)
- For each unknown, if you can make a reasonable assumption and label it as such in the contract's `assumptions[]`, prefer that to another round-trip.
- If the request is precise (clear domain, clear metric, clear scope), skip clarifying questions and propose the full contract for review — both modes are allowed.

**Classifying:**

- The five-tuple:
  - `taxonomy` ∈ {product, engineering, research, operations}
  - `execution_mode` ∈ {prototype, feature, production, research, maintenance} — apply lifecycle-aware defaults (FRAMEWORK_SPEC.md §0.3)
  - `completion_mode` ∈ {strict, shippable, prototype} — tied to `execution_mode` by profile defaults
  - `template` ∈ {crud-feature, bugfix, landing-page, refactor, data-migration, api-integration, new-product-scaffold, ...} — pick from `.loop/templates/`; null is acceptable for novel shapes
  - `confidence` ∈ [0, 1] — your honest read; below profile threshold triggers user confirmation
- Confirm only the fields you're uncertain about. Don't make the user re-approve fields you're confident in.

**Writing the contract:**

The contract is two files: a markdown document for humans and a sidecar JSON for the verifier. Both are written atomically. Schema details live in FRAMEWORK_SPEC.md §6.1 — the most load-bearing sections:

```yaml
---
id: <goal-id>
title: <short>
status: PROPOSED | ACTIVE | CLOSED
schema: 1          # FRAMEWORK_SPEC version
profile: founder   # which profile was active
classification:
  taxonomy: ...
  execution_mode: ...
  completion_mode: ...
  template: ...
  confidence: ...
---
original_request       # verbatim — never paraphrase
business_outcome       # why this goal exists
in_scope / out_of_scope
assumptions[] / constraints[]
acceptance_criteria[]:
   id · statement · verification_method{command|review|human}
   · evidence_required · weight · mandatory
verification_commands[]
budgets: { tokens, loops, retries_per_task }
confidence_threshold
definition_of_done
open_questions[]        # empty ⇒ can move to ACTIVE
```

The `contract.json` sidecar is the same data in machine form, validated by `/loop` and `/verify` before each stage. Keep them in lockstep — every change to one is a RECONTRACT (`version++`).

**Self-review checklist (before asking the user):**

1. **Placeholder scan** — any "TBD", "TODO", vague phrases? Fix inline.
2. **Internal consistency** — do `execution_mode` and `completion_mode` agree? Do the criteria cover the scope?
3. **Scope check** — is this one goal, or several? (If several, return to Clarify and decompose.)
4. **Ambiguity check** — could any criterion mean two different things? Pick one and make it explicit.
5. **Verifiability check** — every mandatory criterion has a `verification_method` and an `evidence_required`? If not, this contract cannot reach ACTIVE.

**Registering:**

- The registry entry is what `/loop` reads to know what to work on. Status field transitions: `PROPOSED → ACTIVE → CLOSED` (or `BLOCKED` / `ESCALATED` mid-execution; `CANCELLED` on interrupt).
- The `.loop/active` file holds a single goal id and enforces I1 (one active goal at a time). If a different goal is already active, this skill halts at step 2.
- On approval, the four success fields in the registry entry default to `pending`; they get populated by META-REVIEW after CLOSE.

## Key Principles

- **One question at a time** — don't overwhelm the founder
- **Multi-choice preferred** — easier to answer than open-ended
- **Profile-first** — the profile carries the founder's defaults; don't re-ask what the profile already says
- **Classify before contract** — the classification sets the bar; the contract must align with it
- **Sidecar JSON is the gate's contract** — `/verify` reads `contract.json`, not the markdown. The markdown is for the founder; the JSON is for the verifier.
- **Version-bound approvals** — once ACTIVE, change = `version++` + RECONTRACT. The verifier will re-check the version on every gate.

## Resource Allocation Hand-off

At step 9, if `resources.json` is present and committing this goal would exceed `hours`, `token_budget`, or `focus_capacity`:

- Flag the capacity conflict in the contract's `constraints[]` (with the resource name and the deficit).
- Recommend the founder either raise resources (RECONTRACT after close) or drop a lower-priority active commitment.
- Do **not** silently shrink scope to fit — that violates I21.

## Relationship to Other Skills

| Skill | When it runs | Inputs from `/goal` |
|-------|--------------|----------------------|
| `/plan` | After `/goal` (unless prototype/maintenance) | ACTIVE contract |
| `/loop` | After `/plan` (or directly) | ACTIVE contract, plan |
| `/verify` | At every claim of completion, and standalone on demand | ACTIVE contract (reads `contract.json`) |
| META-REVIEW (in `/loop`) | After CLOSE | ACTIVE contract, OUTCOME evidence, four feedback loops |

## The Bottom Line

**No engine start until the contract is ACTIVE, approved, and registered.**

A goal without a contract is a wish. A contract without verification is theater. This skill is where the difference gets made.
```