# Rules (project-level)

Project-level rules that any agent or contributor must follow when
working in this repo. These are **product rules**, distinct from
`.loop/memory/rules.md` which holds **engine rules** (the framework's
own constraints, derived from execution mistakes).

If a rule is violated, the agent should self-correct before acting and
flag the project owner. Rules here are mandatory.

**Numbering.** Rules here are `R-001`, `R-002`, … in *your* namespace.
Two other namespaces exist and never merge with this one: engine rules
(`R-00x` in `.loop/memory/rules.md`, written by META-REVIEW from real
execution mistakes) and framework code-quality rules (`NAV-R-001`–
`NAV-R-004`, defined in `skills/plan/SKILL.md`). Your `R-001` and the
engine's `R-001` are different rules — always cite the file.

## Format

`## R-<id>: <imperative title>`
One short paragraph: the rule, in imperative voice, no rationale.
Rationale belongs in `decisions.md` or commit history, not here.

## Rules

<!-- Add project rules below this line.

## R-001: <imperative title>
<one short paragraph: the rule, in imperative voice>
Added: YYYY-MM-DD. Source: <why this exists, link to issue or ADR>.

-->