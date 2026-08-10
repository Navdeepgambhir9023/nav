---
name: meta-review
description: Use after a goal CLOSEs (COMPLETE, INCOMPLETE, BLOCKED, CANCELLED) to distill session mistakes into reusable patterns and rules. Owns writes to .loop/memory/. Triggered inline by /loop at goal CLOSE — not invoked manually except for retroactive meta-review of older goals.
version: 1
tags: [memory, review]
entrypoints: [meta_review]
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

# Memory — META-REVIEW (Stage S16)

The memory skill runs after a goal closes. It is the only place that
**writes** to `.loop/memory/`. Reading is done by every other skill via
their "Before you start" preamble.

`/loop` dispatches this inline at the CLOSE transition (after the gate
verdict, before the registry status flip). It is not a separate user
command; the {OWNER} does not invoke `/memory` directly except when
retroactively reviewing an older goal.

<HARD-GATE>
CRITICAL CONSTRAINTS (Must follow):
- Do NOT modify the contract, plan, registry, or any state.json field that isn't memory's own.
- Do NOT delete entries from mistakes.nav — it is append-only.
- Do NOT promote a mistake to rules.md without: (a) at least 2 occurrences, OR (b) explicit {OWNER} approval recorded in the mistake's `promoted_to_rule` field.
- Do NOT silently downgrade a verdict to fit memory. Memory reflects what happened; it does not change what happened.
</HARD-GATE>

## Anti-Pattern: "Just Write a Rule"

A single mistake doesn't justify a rule. Rules are expensive: every
future agent reads them, every hook checks them. Promotion criteria must
be evidence-based, not editorial. If a mistake recurred once or twice
and feels intuitive, write it to `patterns.md` instead — patterns are
advisory, rules are mandatory.

## Process Summary

1. **Read** the goal's `journal.nav`, `evidence/verification.md`, and `state.json`.
2. **Read** `.loop/memory/mistakes.nav` (full file) to find any entries already tagged with this `goal_id`.
3. **Classify** — for each mistake in this goal, decide: is it new (write to mistakes.nav), a recurrence (consider promoting to rules.md), or a pattern (write to patterns.md)?
4. **Append** — write new entries to `mistakes.nav` and `patterns.md`; never modify existing entries.
5. **Promote** — only with sufficient evidence (recurrence count or {OWNER} approval).
6. **Update** `.loop/memory/index.json` with new counts and pointers.

## Checklist

You MUST complete these in order. On restart, resume from the last persisted index.

### 1. Gather Goal Context
1. **Read goal_id** from `.loop/active` (or the goal passed as args).
2. **Read `journal.nav`** for this goal — every event from PLAN_APPROVED through GOAL_CLOSED.
3. **Read `evidence/verification.md`** for the verifier's verdict and per-criterion notes.
4. **Read `state.json`** for the goal — final stage, blocked records, budget spend.
5. **Read `registry.json`** entry for this goal — 4-dim success verdicts.

### 2. Inventory Mistakes
6. **Identify mistakes in this goal** — scan journal.nav for `TASK_BLOCKED` events, `INTERIM_VERIFY` failures, evidence-freshness downgrades, scope-creep attempts. Each is a candidate mistake entry.
7. **Check for recurrences** — for each candidate mistake, search mistakes.nav for prior entries with matching `kind` or `tags`. If 2+ entries exist with the same `kind`, mark this as a recurrence candidate for promotion.
8. **Check for patterns** — for each candidate mistake, ask: would the same mistake reasonably happen on a different goal? If yes, it's a pattern candidate (not just a one-off).

### 3. Classify and Append
9. **New mistakes** — append to `mistakes.nav` with `id: M-<next>`, `goal_id`, `stage`, `kind`, `summary`, `root_cause`, `fix`, `recurrence_potential` (high/medium/low), `tags`, and `promoted_to_rule: null`.
10. **Patterns** — append a new section to `patterns.md` with `id: P-<next>`, observation date, source mistake(s), implication for future planners, affected goals.
11. **Recurrence promotions** — only if step 7 found 2+ matches: append to `rules.md` with `id: R-<next>`, source mistake ids, and the distilled imperative. Update the source mistakes' `promoted_to_rule` fields in mistakes.nav.
12. **{OWNER}-curated promotions** — if a mistake was tagged `promoted_to_rule` by a {OWNER}, promote it now.

### 4. Update Index
13. **Update `index.json`** — `mistakes_count`, `patterns_count`, `rules_count`, `last_*_id`, `last_updated`.
14. **Atomic write** — append mistakes.nav first, then patterns.md/rules.md, then index.json last (so a crash mid-update leaves index.json slightly stale, which is safer than out-of-sync).

### 5. Persist and Notify
15. **Append to journal.nav** — one `META_REVIEW_COMPLETED` event with the count of new mistakes/patterns/rules written.
16. **Surface to {OWNER}** — print a one-paragraph summary of what was written. {OWNER} can read mistakes.nav / patterns.md / rules.md directly via Read.

## Process Flow

```dot
digraph memory_skill {
    "Goal closed in /loop?" [shape=diamond];
    "Read goal context (journal + verification + state)" [shape=box];
    "Mistakes identified?" [shape=diamond];
    "Append to mistakes.nav" [shape=box];
    "Pattern candidate?" [shape=diamond];
    "Append to patterns.md" [shape=box];
    "Recurrence (2+ same kind)?" [shape=diamond];
    "{OWNER} pre-approved?" [shape=diamond];
    "Promote to rules.md" [shape=box];
    "Update index.json" [shape=box];
    "Append META_REVIEW_COMPLETED to journal" [shape=box];
    "Print summary to {OWNER}" [shape=doublecircle];

    "Goal closed in /loop?" -> "Read goal context (journal + verification + state)" [label="yes"];
    "Read goal context (journal + verification + state)" -> "Mistakes identified?";
    "Mistakes identified?" -> "Append to mistakes.nav" [label="yes"];
    "Mistakes identified?" -> "Pattern candidate?" [label="no"];
    "Append to mistakes.nav" -> "Pattern candidate?";
    "Pattern candidate?" -> "Append to patterns.md" [label="yes"];
    "Pattern candidate?" -> "Recurrence (2+ same kind)?" [label="no"];
    "Append to patterns.md" -> "Recurrence (2+ same kind)?";
    "Recurrence (2+ same kind)?" -> "Promote to rules.md" [label="yes"];
    "Recurrence (2+ same kind)?" -> "{OWNER} pre-approved?" [label="no"];
    "{OWNER} pre-approved?" -> "Promote to rules.md" [label="yes"];
    "{OWNER} pre-approved?" -> "Update index.json" [label="no"];
    "Promote to rules.md" -> "Update index.json";
}
```

**The terminal state is writing to index.json and printing the summary.**

## Mistake Entry Schema

```json
{
  "id": "M-001",
  "ts": "2026-06-20T15:30:00+05:30",
  "goal_id": "mini-migration-goal",
  "stage": "PLAN",
  "kind": "wrong_path",
  "summary": "Wrote Button.jsx to wrong path",
  "root_cause": "Used a relative path without verifying cwd",
  "fix": "Removed stray file; rewrote with absolute path",
  "recurrence_potential": "high",
  "tags": ["path", "write", "verify-parent"],
  "promoted_to_rule": "R-001"
}
```

`recurrence_potential` is set at write time. The META-REVIEW skill
re-reads mistakes.nav later and uses this field as one signal among
many when deciding promotion.

## Pattern Entry Schema

```markdown
## P-<id>: <title>
**First observed:** <goal_id> (<date>)
**Source mistake:** M-<id> [, M-<id>]

<paragraph: what was observed>

**Implication for planners/executors:** <paragraph>

**Affected goals:** <comma-separated list>
```

## Rule Entry Schema

```markdown
## R-<id>: <imperative title>
<body: short, imperative, no rationale>
Added: <date>. Source: M-<id>[, M-<id>].
```

## Promotion Criteria

A mistake is promoted from mistakes.nav to rules.md only when:

1. **Recurrence**: 2+ entries with matching `kind` exist in mistakes.nav, OR
2. **{OWNER} approval**: an explicit `promoted_to_rule` field set on a single entry by a {OWNER} via direct edit, OR
3. **High recurrence_potential + observed at multiple stages**: the mistake was tagged `high` and observed in more than one stage of the framework.

Without one of these, the mistake stays in `mistakes.nav` and is
written to `patterns.md` if it's generalizable. Rules are precious;
promote carefully.

## When to Skip META-REVIEW

For goals that close with `CANCELLED` and never produced evidence,
META-REVIEW is optional — there may be nothing to learn. The `/loop`
skill can skip META-REVIEW for CANCELLED goals and just append a
`META_REVIEW_SKIPPED` event to the journal.

## Relationship to Other Skills

| Skill | When META-REVIEW runs | Inputs |
|---|---|---|
| `/goal` | N/A | writes nothing to memory |
| `/plan` | N/A | reads memory (preamble) |
| `/loop` | inline at goal CLOSE | provides goal_id, journal.nav, evidence/verification.md, state.json |
| `/verify` | N/A | reads memory (preamble); may append a mistake entry on unexpected rule firings |

## Self-Review Checklist

After writing:

1. **No deletions** — every existing entry in mistakes.nav is still there.
2. **Index synced** — index.json counts match the actual file contents.
3. **No over-promotion** — rules.md has fewer entries than mistakes.nav (rules are precious).
4. **Source attribution** — every pattern.md entry cites its source mistake(s); every rules.md entry cites its source mistake(s).

## Red Flags — STOP

- About to delete an entry from mistakes.nav.
- About to promote a single mistake to a rule without {OWNER} approval.
- About to write a rule that contradicts an existing rule.
- About to skip reading journal.nav and just write generic entries.
- About to run on a goal that didn't actually close (no GOAL_CLOSED event).

## The Bottom Line

**Memory is what makes the engine self-improving. A mistake recorded
once is data; a mistake recorded, distilled, and promoted to a rule is
the framework getting sharper. META-REVIEW is where the loop closes on
itself — not just on the contract, but on the process.**

The test is simple: if the same mistake fires twice, the second time
must produce a rule, not a fresh mistake entry. META-REVIEW is the only
mechanism that prevents the engine from accumulating the same scar
tissue forever.