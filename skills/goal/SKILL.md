---
name: goal
description: "You MUST use this skill when a user starts a new goal — clarifying intent, classifying the work, writing a verifiable contract, and registering it in the active goal registry. Runs before /plan and /loop. Never start building on a vague request. Pass --research to have Nav validate a new-capability idea against the market, or research a non-trivial technical problem, before the contract is written."
metadata:
  version: "1"
  tags: "intake,clarify,contract,research"
  entrypoints: "/goal"
  author: "nav"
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

Before doing anything else in this skill:

1. **Read `.loop/memory/rules.md`** in full. These are mandatory constraints distilled from prior mistakes.
2. **Read the last 5 entries of `.loop/memory/mistakes.nav`** (use `tail -5`). Note any `kind` or `tags` that match the work you're about to do.
3. **Read `.loop/memory/patterns.md`** for any pattern that bears on the current goal.

**Cold start.** If `.loop/` does not exist, the project has not been initialized: run `bin/nav-init` once, then continue here. If `.loop/` exists but an individual memory file is absent or empty, treat it as empty and proceed — a missing ledger means a project with no recorded mistakes yet, not an error. Never halt on it, and never invent its contents.

If any rule or recent mistake matches the task at hand, surface it to the {OWNER} in your first response *before* asking CLARIFY questions. The memory layer exists to prevent repeating the same mistake; it is not advisory.

# Goal Intake — Turning Vague Requests Into Verifiable Contracts

The `/goal` skill owns the intake half of Nav: turn a vague ask into a **contract** that is verified to the bar it declares. Nothing else runs until the contract is ACTIVE and approved.

This skill is the single trust boundary between the human and the engine. Subagents cannot converse with the user; they cannot improvise a contract; they cannot start work without one. `/goal` is where "done" is defined in writing.

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT invoke /plan, /loop, /verify, or any implementation skill until the contract is APPROVED and the registry entry points at it.
- Do NOT write code, scaffold a project, modify source, or take any irreversible action during intake.
- The contract is the single source of truth for "done." It must be **complete, approved, and verified-as-verifiable** before the engine may run.
- If `--research` produced a market-validation trigger, do NOT proceed past the `PENDING_VALIDATION` gate without an explicit {OWNER} go/no-go/modify response.
</HARD-GATE>

## Anti-Pattern: "This Is Too Simple To Need A Contract"

Every goal goes through this skill. A one-line tweak, a config change, a single-criterion bugfix — all of them. Simple goals are where undeclared scope and unverified work cause the most silent damage.

A short contract (one or two criteria, prototype bar) is still a contract. The rigor scales; the discipline does not.

## `--research` flag

`/goal` behaves exactly as documented below with no research step, unless invoked as `/goal --research <description>`. The flag turns on lens classification (step 1b), Researcher (step 1c), and the market-validation gate (step 1d) for this invocation. Without it, intake goes straight from Context & Discovery to Clarify, same as always.

This is opt-in by design: a {OWNER} who already knows the market and the technical approach shouldn't pay the cost of research they don't need. See `skills/goal/researcher.md` for what Researcher actually does.

## Process Summary

1. **Context & Discovery** — understand current state, load lens definitions, find similar prior goals
2. **Lens classification** (only if `--research`) — determine whether the goal is a new-capability idea (market-validation trigger), a non-trivial technical problem (technical trigger), or neither
3. **Researcher runs** (only if a trigger fired) — market or technical research, written to `research.md`
4. **Gate** (market-validation trigger only) — halt for {OWNER} go/no-go/modify before continuing
5. **Clarify** — ask one question at a time until no blocking ambiguity remains
6. **Classify** — propose the five-tuple, confirm with user if confidence < threshold
7. **Contract** — write `contract.md` + `contract.json` (sidecar) for verifier, commit, request approval
8. **Register** — write the goal entry, set `.loop/active`, hand off to `/plan` or `/loop`

## Checklist

You MUST create a task for each of these items and complete them in order:

### 1. Context & Discovery
0. **Resolve the profile** — read `.loop/config.json`. If `confirmed` is `false`, this is the first goal in this project: ask **once**, with `AskUserQuestion`, how Nav should address them — `founder` (default), `engineer`, `pm` (product manager), `tech-lead`, or `researcher`. Write the choice back as `{profile, label, confirmed: true}` and never ask again. If the file is missing, use "founder", continue, and do not block intake on it.

    Say plainly that this is vocabulary only: the same gates, thresholds and questions apply to every profile. Do not offer it as though it changed the rigor — it does not.
1. **Load Nav policy** — read `CLAUDE.md` (if present) and the Researcher lens from `skills/goal/researcher.md` (used only if `--research` was passed)
2. **Check the registry** — read `.loop/registry.json`; do not start a new goal while one is `ACTIVE`
3. **Look up similar prior goals** — if memory products or patterns are present, scan for analogous goals to seed estimates and acceptance phrasing
4. **Confirm product context** — if the goal mentions a product, read its entry under `.loop/memory/products/<product>/` (lifecycle, metrics, recent goals)

### 2. Lens Classification (only if `--research`)
5. **Run the classification checklist** (see "Classifying with Research" below) against the request. Result is one of: market-validation trigger, technical trigger, or no trigger.
6. **No trigger** — skip straight to step 5 (Clarify), same as if `--research` had not been passed.
7. **Ambiguous** (doesn't cleanly match either trigger) — fall through to the existing confidence<threshold confirmation pattern (step 12): ask the {OWNER} directly rather than guessing.

### 3. Researcher (only if a trigger fired)
8. **Run Researcher** per `skills/goal/researcher.md` for the fired trigger. Market-validation trigger: research competitors/need/TAM/ICP/GTM via WebSearch/WebFetch, produce a scorecard. Technical trigger: research prior art / how others solved this class of problem, compare 2-3 approaches, recommend one.
9. **Human-in-the-loop mid-research** — if Researcher discovers something that changes the picture (e.g. a "technical" goal turns out to expose new user-facing behavior), surface it to the {OWNER} as a question immediately; do not decide alone. Log the exchange to `open_questions_asked` in `research.md`.
10. **Write `.loop/goals/<goal-id>/research.md`** — JSON content per the schema in `skills/goal/researcher.md`. No time or cost cap on this step — see "Why no research budget" below.

### 4. Gate (market-validation trigger only)
11. **Halt** — set contract status to `PENDING_VALIDATION`, present `research.md`'s findings and scorecard to the {OWNER}, and wait for an explicit response:
    - **Go** → status moves toward `ACTIVE` once the contract is written and approved (step 15); continue to Clarify.
    - **No-go** → close the goal as rejected, log it, stop. Do not continue to Clarify.
    - **Modify** → ask the {OWNER} whether the new direction changes what's being built. If yes, re-run Researcher (step 8) and overwrite `research.md` — do not keep the stale version. If no, keep the existing `research.md` and continue to Clarify. `--research` stays in effect for the rest of this invocation either way.
- Technical trigger does **not** gate — proceed straight to Clarify once `research.md` is written; `/plan` will read it later.

### 5. Clarify
12. **Ask clarifying questions one at a time** — prefer `AskUserQuestion` (multi-choice) over open-ended. Focus on: business outcome, scope, success criteria, non-negotiables
13. **Stop asking when there is no blocking ambiguity** — record residual assumptions in the contract rather than asking

### 6. Classify
14. **Propose the five-tuple** — `{taxonomy, execution_mode, completion_mode, template, confidence}` plus the lifecycle-aware mode defaults (table under "Classifying" below)
15. **Confirm with the user if confidence < threshold (default 0.7)** — never silently proceed on an uncertain classification. This is also where an ambiguous lens-classification result (step 7) gets resolved, if one is still open.
16. **Check resource capacity** — read `.loop/resources.json` (if present); flag in the contract if committing would exceed `hours`/`token_budget`/`focus_capacity`

### 7. Contract
17. **Write `contract.md`** to `.loop/goals/<goal-id>/` with frontmatter + every section in the contract schema under "Writing the contract" below (including `business_outcome`, weighted criteria with `mandatory` flags, `verification_commands[]`, `confidence_threshold`, `budgets`, `completion_mode`). If `research.md` exists, its summary informs `business_outcome` and `assumptions[]`.
18. **Write the sidecar `contract.json`** — same goal, machine-readable. Must contain every criterion's `verification_method` and `evidence_required` (prose, not a path — see "Evidence fields" below) so the verifier can read it without parsing markdown
19. **Commit the contract files** — atomic commit; status moves to `PROPOSED` (registry) → `ACTIVE` (registry) only on human approval
20. **Self-review** — placeholders, contradictions, ambiguity, scope; fix inline (mirror brainstorming's self-review loop)
21. **User reviews the contract** — ask user to read `.loop/goals/<goal-id>/contract.md` and approve, revise, or reject

### 8. Register
22. **Update `.loop/registry.json`** — append the goal entry with `taxonomy, mode, classification_confidence, depends_on, status:ACTIVE`, set `outcome_status:n/a` and the four success fields to `pending`
23. **Set `.loop/active`** to this goal id (enforces I1 — one active goal)
24. **Hand off** — invoke `/plan` for execution modes that need a plan, or `/loop` for prototype/maintenance; do not start either until this skill has exited. `/plan` reads `research.md` if present as an additional input.

## Process Flow

```dot
digraph goal_intake {
    "Load policy + lens defs"  [shape=box];
    "Goal already ACTIVE?"     [shape=diamond];
    "Block: complete/close existing goal first" [shape=box];
    "--research passed?"       [shape=diamond];
    "Classify lens trigger"    [shape=box];
    "Trigger fired?"           [shape=diamond];
    "Run Researcher, write research.md" [shape=box];
    "Market-validation trigger?" [shape=diamond];
    "Gate: {OWNER} go/no-go/modify" [shape=diamond];
    "Close: rejected"          [shape=box];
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

    "Load policy + lens defs" -> "Goal already ACTIVE?";
    "Goal already ACTIVE?" -> "Block: complete/close existing goal first" [label="yes"];
    "Goal already ACTIVE?" -> "--research passed?" [label="no"];
    "--research passed?" -> "Classify lens trigger" [label="yes"];
    "--research passed?" -> "Clarify (one Q at a time)" [label="no"];
    "Classify lens trigger" -> "Trigger fired?";
    "Trigger fired?" -> "Clarify (one Q at a time)" [label="no"];
    "Trigger fired?" -> "Run Researcher, write research.md" [label="yes"];
    "Run Researcher, write research.md" -> "Market-validation trigger?";
    "Market-validation trigger?" -> "Clarify (one Q at a time)" [label="no (technical, advisory)"];
    "Market-validation trigger?" -> "Gate: {OWNER} go/no-go/modify" [label="yes"];
    "Gate: {OWNER} go/no-go/modify" -> "Clarify (one Q at a time)" [label="go / modify-no-change"];
    "Gate: {OWNER} go/no-go/modify" -> "Close: rejected" [label="no-go"];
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
/goal [--research] → /plan (or directly /loop for prototype/maintenance) → /loop → /verify → META-REVIEW
```

After /goal exits, the active contract is the source of truth. Nothing else may redefine "done" until the next RECONTRACT.

## The Process

**Loading policy and context:**

- Read `CLAUDE.md` for project-level rules. Project `CLAUDE.md` is a completion layer: it is resolved **once**, here at intake, into the contract (invariant I5). Nothing downstream re-resolves it, so anything it mandates must appear in the contract or it will not be enforced.
- Load `skills/goal/researcher.md` (only needed if `--research` was passed).
- If `.loop/resources.json` exists, note `hours`, `token_budget`, `focus_capacity` — you will need them at hand-off (I21).
- If `.loop/registry.json` has prior goals for the same product, glance at their four success verdicts (`technical_success`, `business_success`, `learning_success`, `strategic_success`) — they inform estimates and prior-similar scoring.

**Classifying with Research (only if `--research` was passed):**

Deterministic checklist, run once, before Clarify:

| Condition | Trigger |
|---|---|
| Goal introduces new user-facing capability (new feature, new product, new integration surface) | Researcher — market-validation |
| Goal is a bug fix or technical problem AND (root cause is unclear OR it touches trust-boundary code per `kb/principles.md`'s Ladder exceptions — auth, payment, data-loss paths, or otherwise high blast-radius) | Researcher — technical |
| Neither of the above | No trigger — proceed to Clarify directly |
| Ambiguous (doesn't cleanly match either row) | Fall through to the confidence<threshold confirmation pattern (step 15) |

Root-cause clarity and blast-radius are both checked — a bug escalates to Researcher if *either* signal fires.

**Why no research budget:** intake taking longer when `--research` is used is accepted by design. Correctly understanding what the {OWNER} needs is the highest-leverage step in the whole pipeline — most downstream waste traces back to an unclear or wrong goal, not a slow one. Researcher runs until it has enough to present, not until a budget expires. If WebSearch/WebFetch fail partway through, Researcher reports what it could and could not verify rather than proceeding silently; the market-validation gate still halts on partial information.

**Clarifying:**

- One question at a time. Prefer `AskUserQuestion` multi-choice. Avoid asking things you can answer from context (existing code, prior goals, `research.md` if present, the product's lifecycle).
- The minimum information needed before you can write a contract:
  1. **Business outcome** (what user-visible change in the world is this for?)
  2. **Scope** (in/out)
  3. **Success criteria** (what would you measure to know it worked?)
- For each unknown, if you can make a reasonable assumption and label it as such in the contract's `assumptions[]`, prefer that to another round-trip.
- If the request is precise (clear domain, clear metric, clear scope), skip clarifying questions and propose the full contract for review — both modes are allowed.

**Classifying:**

- The five-tuple:
  - `taxonomy` ∈ {product, engineering, research, operations}
  - `execution_mode` ∈ {prototype, feature, production, research, maintenance} — apply the lifecycle-aware defaults below

  A product's `lifecycle` (from `.loop/memory/products/<product>/`) is a **prior** that seeds the modes. It is never a gate — the {OWNER} can override any row:

  | Lifecycle | Posture | Default `execution_mode` | Default `completion_mode` |
  |---|---|---|---|
  | `idea` | explore cheaply | prototype | prototype |
  | `validation` | test demand | prototype → feature | prototype → shippable |
  | `early_users` | iterate to fit | feature | shippable |
  | `growth` | harden what works | feature → production | shippable → strict |
  | `scale` | reliability matters | production | strict |
  | `maintenance` | keep it alive | maintenance | shippable |

  Lifecycle advances by {OWNER} decision; META-REVIEW may *recommend* an advance once an outcome is ACHIEVED. Advancing a product raises its default rigor automatically, so a maturing product is held to a higher bar without per-goal fuss. If no product entry exists, default to `prototype`/`prototype` and say so in the classification.

  - `completion_mode` ∈ {strict, shippable, prototype} — tied to `execution_mode`
  - `template` ∈ {crud-feature, bugfix, landing-page, refactor, data-migration, api-integration, new-product-scaffold, ...} — pick from `.loop/templates/`; null is acceptable for novel shapes
  - `confidence` ∈ [0, 1] — your honest read; below threshold triggers user confirmation
- Confirm only the fields you're uncertain about. Don't make the user re-approve fields you're confident in.

**Writing the contract:**

The contract is two files: a markdown document for humans and a sidecar JSON for the verifier. Both are written atomically. **This is the contract schema** — it is authoritative and self-contained; do not go looking for it elsewhere:

```yaml
---
id: <goal-id>
title: <short>
status: PROPOSED | PENDING_VALIDATION | ACTIVE | CLOSED
schema: 1          # contract schema version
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
   · evidence_required · evidence_artifacts[]? · weight · mandatory
verification_commands[]
budgets: { tokens, loops, retries_per_task }
confidence_threshold
definition_of_done
open_questions[]        # empty ⇒ can move to ACTIVE
```

The `contract.json` sidecar is the same data in machine form, validated by `/loop` and `/verify` before each stage. Keep them in lockstep — every change to one is a RECONTRACT (`version++`).

**Evidence fields.** `evidence_required` is **prose** — what evidence would prove this criterion ("unit test output showing the buffer drains within 200ms"). It is never a filesystem path, and nothing existence-checks it. `evidence_artifacts[]` is **optional** and holds the paths that evidence will land at (`evidence/tests/drain.txt`). Paths resolve the same way as everywhere else in the contract: `kb/…` against the project root, everything else against the goal dir. They are existence-checked only at verify time (`drift_check.py --phase=verify`), never at plan time — at plan time no evidence exists yet. Declare `evidence_artifacts[]` only when you know where the evidence will land; leaving it out is normal and costs nothing.

**Self-review checklist (before asking the user):**

1. **Placeholder scan** — any "TBD", "TODO", vague phrases? Fix inline.
2. **Internal consistency** — do `execution_mode` and `completion_mode` agree? Do the criteria cover the scope?
3. **Scope check** — is this one goal, or several? (If several, return to Clarify and decompose.)
4. **Ambiguity check** — could any criterion mean two different things? Pick one and make it explicit.
5. **Verifiability check** — every mandatory criterion has a `verification_method` and an `evidence_required`? If not, this contract cannot reach ACTIVE. `evidence_required` is prose describing the evidence, not a path — see "Evidence fields" above.

**Registering:**

- The registry entry is what `/loop` reads to know what to work on. Status field transitions: `PROPOSED → (PENDING_VALIDATION →) ACTIVE → CLOSED` (or `BLOCKED` / `ESCALATED` mid-execution; `CANCELLED` on interrupt or gate no-go).
- The `.loop/active` file holds a single goal id and enforces I1 (one active goal at a time). If a different goal is already active, this skill halts at step 2.
- On approval, the four success fields in the registry entry default to `pending`; they get populated by META-REVIEW after CLOSE.

## Key Principles

- **One question at a time** — don't overwhelm the {OWNER}
- **Multi-choice preferred** — easier to answer than open-ended
- **Research is opt-in, not automatic** — `--research` triggers it; nothing is forced on a {OWNER} who already knows the market and the approach
- **Human-in-the-loop over self-escalation** — if Researcher finds something that reframes the goal, it asks, it doesn't decide alone
- **Classify before contract** — the classification sets the bar; the contract must align with it
- **Sidecar JSON is the gate's contract** — `/verify` reads `contract.json`, not the markdown. The markdown is for the {OWNER}; the JSON is for the verifier.
- **Version-bound approvals** — once ACTIVE, change = `version++` + RECONTRACT. The verifier will re-check the version on every gate.

## Resource Allocation Hand-off

At step 16, if `resources.json` is present and committing this goal would exceed `hours`, `token_budget`, or `focus_capacity`:

- Flag the capacity conflict in the contract's `constraints[]` (with the resource name and the deficit).
- Recommend the {OWNER} either raise resources (RECONTRACT after close) or drop a lower-priority active commitment.
- Do **not** silently shrink scope to fit — that violates I21.

## Relationship to Other Skills

| Skill | When it runs | Inputs from `/goal` |
|-------|--------------|----------------------|
| `/plan` | After `/goal` (unless prototype/maintenance) | ACTIVE contract, `research.md` if present |
| `/loop` | After `/plan` (or directly) | ACTIVE contract, plan |
| `/verify` | At every claim of completion, and standalone on demand | ACTIVE contract (reads `contract.json`) — never `research.md`; validating the idea and verifying the build are separate concerns |
| `/portfolio` | On demand, independent of any single goal | `.loop/registry.json` across all goals |
| META-REVIEW (in `/loop`) | After CLOSE | ACTIVE contract, OUTCOME evidence, four feedback loops |

## The Bottom Line

**No engine start until the contract is ACTIVE, approved, and registered.**

A goal without a contract is a wish. A contract without verification is theater. This skill is where the difference gets made.
