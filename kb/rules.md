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

## R-002: Functions stay short (≤ 50 LOC, single responsibility)

No function or method should exceed 50 lines of code. Functions that grow past 50 LOC are doing too much — extract helpers, split into multiple functions, or use a strategy/policy pattern. A function should be readable on one screen without scrolling. Enforced by the `/loop` reviewer subagent (flag functions over 50 LOC as `CHANGES` with a "split this function" rubric item). Exemptions: generated functions, framework-provided code (e.g. framework-registered lifecycle methods that take a single config object), and test setup. Industry convention: 50 LOC is the upper bound for "fits in your head" code.
Added: 2026-06-21. Source: Industry convention; matches the Ladder's "minimum code" rung at the function level.

## R-003: No dead code (no commented-out blocks, no unused exports)

Code that isn't run is a liability: it rots, it lies about what the system does, and it confuses the next reader. Do not commit commented-out code blocks — if a block was wrong, delete it (git history preserves it). Do not leave unused exports — if a function or type isn't used anywhere, either use it or remove it. Exemptions: code under active development (commits within the last 7 days) and platform-required stubs (e.g. a framework interface that demands a method even if it's a no-op). Enforced by `/loop`'s reviewer subagent (flag any commented-out code block, any exported symbol with no in-repo consumer). The `/debt` skill may be used to mark a deliberate "kept for later" with a `ponytail:` comment instead of leaving it as raw commented code.
Added: 2026-06-21. Source: Repeated observation across goals; matches the Ladder's "minimum code" rung at the artifact level.

## R-004: Test coverage follows the Ladder

Every artifact a plan declares as `produces` (a function, a module, an interface) must have a corresponding test before the task can return PASS. Test coverage for any modified file should not drop below 80% line coverage — drops below this are flagged by the `/loop` reviewer subagent as a `CHANGES` rubric item. Exemptions: pure type-only files, generated files, configuration, and "throwaway prototype" tasks where the goal explicitly carries `execution_mode: prototype` in `contract.json`. TDD is the load-bearing practice here: by writing the test before the implementation (per the phase-file template), coverage is the natural byproduct, not a separate metric to chase.
Added: 2026-06-21. Source: Industry standard (80% line coverage is the conventional floor); reinforced by the TDD discipline baked into the plan format.

-->