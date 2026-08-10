# Lens: Manager

Not goal-scoped and not part of `/goal` intake — Manager never fires
during a single goal's classification, gate, or contract flow. It's a
standalone, on-demand report over the whole registry, invoked via
`/portfolio`.

## What it does

Reads `.loop/registry.json` across **all** goals, not just the active
one, and reports:

- **Priority per goal**: `impact × confidence × alignment ÷ effort`
  (the formula already sketched in `ROADMAP.md`'s Resource Allocation
  section). Where a goal's registry entry doesn't carry explicit
  `impact`/`alignment` fields yet, `/portfolio` notes the gap rather
  than inventing a number.
- **Risk flags** — goals that are `BLOCKED`, `ESCALATED`, or stalled
  (no registry activity in an unusually long window relative to the
  goal's own history).
- **Blockers** — dependency chains (`depends_on`) that are holding up
  an otherwise-ready goal.

## What it does not do

- No gate. Never blocks `/goal`, `/plan`, `/loop`, or `/verify`.
- No persisted state of its own — it's read-and-report, not a new
  ledger. Nothing under `.loop/` is written by this lens.
- No interaction with a single goal's contract or classification.
  Manager operates one level up, across goals, not inside one.

## Invocation

`/portfolio` — see `skills/portfolio/SKILL.md` for the entrypoint.
