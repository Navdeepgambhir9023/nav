# Rules (project-level)

Project-level rules that any agent or contributor must follow when
working in this repo. These are **product rules**, distinct from
`.loop/memory/rules.md` which holds **engine rules** (the framework's
own constraints, derived from execution mistakes).

If a rule is violated, the agent should self-correct before acting and
flag the founder. Rules here are mandatory.

## Format

`## R-<id>: <imperative title>`
One short paragraph: the rule, in imperative voice, no rationale.
Rationale belongs in `decisions.md` or commit history, not here.

## Rules

<!-- Add project rules below this line.

## R-001: Zero God Files (files stay under 300 LOC)

Every file the engine creates or modifies must stay under 300 lines of code. If a planned change would push a file past 300 LOC, the plan must split it into a follow-on task — do not let the file grow. Enforced by `/plan`'s self-review (refuse to write the plan), `/loop`'s reviewer subagent (flag the file before PASS), and KB UPDATE (note any file that grew past 300 LOC after a goal). Exemptions: generated files (build artifacts, lockfiles, generated types, Mermaid SVG output, JSON dumps), vendored third-party code, and test files.
Added: 2026-06-21. Source: Adopted from superpowers writing-plans skill; promoted from Ladder rung 6 reflex to a hard rule.

-->