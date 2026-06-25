# Reviewer Rubric

`/verify` applies this rubric. The contract may add project-specific
checks, but the six dimensions below are mandatory and applied in
order. Each dimension emits one row in the rubric output table and
one of four verdicts: `PASS`, `CHANGES`, `FAIL`, `N/A`.

The ordering matters: dimensions are applied left-to-right and
earlier dimensions gate later ones. A goal that fails `completeness`
or `correctness` is not worth evaluating for `style`. The
`architecture_fit` dimension sits third because it answers a
"boundary before surface" question — does the work respect the
framework's pack — and that must be checked before surface-level
concerns like security or performance.

## Output shape

The verifier emits one row per dimension:

```
| <dimension> | <verdict> | <one-line note> |
```

Example row:

```
| architecture_fit | PASS | no avoid-patterns triggered in changed files |
```

## Dimensions

### completeness

Every artifact the plan declared as `produces` exists, and every
acceptance criterion in `contract.json` is addressed by at least
one produced artifact. A criterion with no artifact is
`INCOMPLETE` at the whole-contract level — completeness precedes
all other judgments.

- `PASS` — all declared artifacts present, every criterion addressed
- `CHANGES` — declared artifact missing or criterion unaddressed but
  remediation is straightforward (re-run, re-emit, document gap)
- `FAIL` — multiple artifacts missing or scope drift indicates the
  plan was not followed
- `N/A` — only valid when the contract has zero `produces[]` and
  zero `acceptance_criteria[]` (empty contract)

### correctness

The artifacts satisfy their acceptance criteria *as stated*.
Correctness is the criterion's truth value, not the quality of the
implementation. "p95 < 2s" is a correctness criterion; "cleaner
code" is not.

- `PASS` — every mandatory criterion satisfied with evidence
- `CHANGES` — one or more criteria unmet but a single-line edit,
  re-run, or fresh-evidence capture closes the gap
- `FAIL` — a mandatory criterion is structurally unmet (wrong
  algorithm, missing dependency, broken contract)
- `N/A` — never; correctness is always judged when criteria exist

### architecture_fit

Read `architecture_intent` from the task being verified. The field
is populated by `/plan` from `kb/architecture-packs/<framework>.md`
when a pack exists for the task's framework and the task's
`scope_paths` match the pack's `applies_to` globs.

- If `architecture_intent.applies` is `true`:
  - Walk the changed files. From within the worktree:
    `git diff --name-only <prev-commit>..HEAD`
  - For each changed file, check it against the
    `patterns_to_avoid` list using grep. Patterns are listed in
    `architecture_intent.patterns_to_avoid[]` and the canonical
    grep forms live in the matching
    `skills/taste/<framework>/SKILL.md` (## Boundary checks).
  - Emit:
    - `PASS` — no avoid-patterns triggered in changed files
    - `CHANGES` — one or more avoid-patterns triggered (soft-reject;
      the executor must refactor and re-verify)
    - `FAIL` — only when the contract declares an explicit
      extension path that bypasses the rule, AND the change still
      triggers it (the rule is load-bearing, not negotiable)
- If `architecture_intent.applies` is `false` (no pack exists for
  the framework, or the task's scope does not match the pack's
  `applies_to` globs): emit `N/A` and skip the dimension.

Example row:

```
| architecture_fit | PASS | no avoid-patterns triggered in changed files |
```

### security

No new attack surface, no leaked secrets, no input-handling
regressions. Security is surface-level — checked *after*
architecture_fit so that a goal whose framework contract was
violated is not also cleared on security in isolation.

- `PASS` — no security-relevant changes, or changes reviewed and
  accepted
- `CHANGES` — soft issue (e.g. secrets in a test fixture, missing
  input validation in a non-public code path)
- `FAIL` — hard issue (e.g. secrets in committed source, auth
  bypass, dependency with a known CVE pulled in without justification)
- `N/A` — no security-relevant surface in the changed files (e.g.
  docs-only change)

### performance

No regressions against declared budgets (latency, throughput,
memory, bundle size). Performance budgets are declared in
`contract.json` or in the framework pack. If no budget is
declared, this dimension emits `N/A`.

- `PASS` — measured within budget, or no budget declared and no
  observed regression
- `CHANGES` — measured over budget, or a regression vs the prior
  baseline that exceeds the budget's tolerance
- `FAIL` — a load-bearing performance invariant is broken (e.g.
  startup time doubled, memory leak introduced)
- `N/A` — no declared budget and no measurable surface

### style

Code matches the conventions declared in the project's KB
(principles, glossary, framework pack's `Allowed patterns`). Style
is the last dimension — checked only after correctness and
architecture are clean, because polishing broken code wastes work.

- `PASS` — no style violations, or violations are pre-existing and
  out of scope for this goal
- `CHANGES` — new violations introduced by this goal's changes
- `FAIL` — only when the contract explicitly forbids a style
  outcome (e.g. "must remain ESLint-clean") and the changes
  violate it
- `N/A` — only for docs-only or pure-data changes with no style
  surface

## Aggregation rule

The six dimensions compose into the binary verdict via the
existing `/verify` adjudication rules:

- `COMPLETE` — `completeness`, `correctness`, and `architecture_fit`
  (when not `N/A`) all `PASS`; remaining dimensions `PASS` or `N/A`
- `INCOMPLETE` — `completeness` or `correctness` is not `PASS`
- `UNVERIFIED` — `architecture_fit` is `CHANGES` or `FAIL`, OR a
  later dimension's `CHANGES` lacks fresh evidence

A dimension's `N/A` does not contribute to the verdict.
