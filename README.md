# Nav

A Claude Code framework that turns any task into work that is **provably
done**. You write a contract. The framework decomposes it into a
tracked plan, executes it through isolated subagents, and refuses to
close the loop until an independent verifier agrees the contract is
satisfied.

It is harness-aware (reads `CLAUDE.md` or `AGENT.md`) and portable across
a `kb/` knowledge base you create in *your* project — your project's
truth travels with the repo, so any agent session starts informed,
not cold.

## Install

Nav is a Claude Code plugin. Install it from the marketplace with one
command:

```
/plugin install nav@nav
```

If this is your first time installing from this marketplace, add it
first:

```
/plugin marketplace add Navdeepgambhir9023/nav
/plugin install nav@nav
```

That's it. No clone, no `npm install`, no path configuration. The
plugin ships as a bundle of skills (`/brainstorm`, `/goal`, `/plan`,
`/loop`, `/verify`, `/kb-init`, `/debt`, `/portfolio`, and friends) and
is namespaced under `nav:` — invoke them as `/nav:goal`, `/nav:plan`,
`/nav:loop`, `/nav:verify`.

## What you do with it

1. Tell the framework what you want (`/nav:goal`).
2. Let it decompose the work into a tracked plan (`/nav:plan`).
3. It executes the plan in waves across isolated worktrees
   (`/nav:loop`).
4. The whole contract is verified against your declared bar
   (`/nav:verify`).
5. The goal closes — or it doesn't, and you see why.

The framework applies to any task type: technical, product, research,
writing, planning. The contract is what defines "done." The loop is
what guarantees the agent can't quietly mark it done anyway.

## Quickstart — your first loop on a new project

These steps turn a fresh repo into a Nav-driven project.

### 0. Bootstrap the runtime

Ask Claude Code to run one of these. The plugin adds the command for Claude, so there is no path to set up:

```bash
nav-init                      # creates .loop/, defaults to the founder profile
nav-init --profile engineer   # or pick one up front
```

This creates the `.loop/` tree every skill reads — the goal registry, the
memory ledgers, the active-goal pointer. Safe to re-run; it never
overwrites anything you own.

**Profiles** decide what Nav calls you. `founder` is the default;
`engineer`, `pm`, `tech-lead` and `researcher` are also available, and
`/nav:goal` asks you once on your first goal if you haven't chosen. It
changes vocabulary and nothing else — every gate, threshold, default and
question is identical across profiles. An engineer gets exactly the same
engine as a founder. Change it any time in `.loop/config.json`.

### 1. Initialize the Knowledge Base

The KB is your project's memory bank: product truth, architecture,
rules, vocabulary, decisions. It lives at `kb/` in your repo and is
read by every agent session so you never repeat yourself.

```bash
# From your project root:
/nav:kb-init
```

This creates `kb/product.md`, `kb/architecture.md`, `kb/rules.md`,
`kb/glossary.md`, `kb/decisions.md`, and a `kb/README.md` index —
each with prompt-only scaffolds. **The skill does not fill them in.
The content is yours.** The scaffold templates themselves live in
`skills/kb-init/scaffolds/` if you want to see their shape before
running the skill.

### 2. Fill the KB for your project

Open each scaffold and write the answers *for your product*, not for
Nav:

- `kb/product.md` — what *your* product is, who it's for, what it does, what it doesn't
- `kb/architecture.md` — how *your* product is built
- `kb/rules.md` — project-level rules every contributor must obey
- `kb/glossary.md` — terms a new reader needs defined
- `kb/decisions.md` — non-obvious choices captured at decision time

The scaffold headings tell you what belongs in each file.

If you have free-form notes (design docs, Slack dumps, voice memos),
dump them in a folder and run `/nav:kb-re-structure` to organize them
into the canonical files.

### 3. Run your first loop

In your project (with `kb/` populated), open Claude Code and:

```
/nav:goal
```

The intake skill will clarify your intent, classify the work, write a
verifiable contract, and register it as ACTIVE. From there:

```
/nav:plan    # decompose the contract into a foldered plan with TDD steps
/nav:loop    # execute the plan in waves, with subagent review and a verify gate
/nav:verify  # run standalone any time you want a fresh verdict
```

The loop closes only when `/nav:verify` returns `COMPLETE` against the
contract's declared bar. Every other verdict (`INCOMPLETE`,
`UNVERIFIED`, `BLOCKED`, `ESCALATED`) keeps the goal open with a
specific reason.

**Optional, on demand:**

```
/nav:goal --research   # before writing the contract, validate a new-capability
                        # idea against the market (competitors, need, TAM, ICP,
                        # GTM) or research prior art for a non-trivial technical
                        # problem — gates on your go/no-go for market-validation
                        # goals, advisory-only for technical ones. Off by default.
/nav:debt              # run static analysis (fallow, TS/JS) for antipatterns —
                        # also runs automatically at every goal close
/nav:portfolio         # cross-goal report: priority, risk, blockers across the
                        # whole registry, not just the active goal
```

## What ships in the plugin

```
nav/
├── skills/                 # the framework: /goal, /plan, /loop, /verify, /kb-init, ...
│   ├── brainstorm/         # clarify intent + write a spec before any goal work
│   ├── goal/               # intake → contract (supports --research, see below)
│   ├── plan/               # contract → foldered plan with TDD steps + tracking ledger
│   ├── loop/               # waves → executor + reviewer + verify gate + close
│   ├── verify/             # whole-contract gate (independent verdict)
│   ├── kb-init/            # KB scaffolding — scaffolds/ holds the shipped templates
│   ├── kb-re-structure/    # reorganize free-form notes into canonical KB shape
│   ├── debt/               # static-analysis antipattern detection into the debt ledger
│   ├── portfolio/          # cross-goal priority/risk/blocker report (Manager lens)
│   ├── meta-review/        # framework memory: mistakes, patterns, rules derived from runs
│   └── use-nav/            # onboarding — read first if starting a new conversation
├── hooks/                  # registers the Stop hook when you install the plugin
├── .claude/hooks/          # the hook scripts, including stop-gate.sh
├── bin/                    # nav-init, nav-doctor and nav-update
├── tools/                  # drift_check.py: does the plan still match the contract?
├── CLAUDE.md               # agent entry-point (KB reference + project rules)
├── DATA_CONTRACT.md        # which files belong to Nav and which belong to you
├── ROADMAP.md              # where the framework is going
├── .claude-plugin/         # Claude Code marketplace manifests (plugin.json + marketplace.json)
└── README.md               # you are here
```

When you install the plugin in *your* project, the framework creates
`.loop/` (runtime state, memory, registry) in step 0 above. It also
creates `kb/` — *your* project's own Knowledge Base — the first time
you run `/nav:kb-init`; this repo (Nav's own source) does not ship a
populated `kb/` itself.

## The loop at a glance

```
   /nav:goal            /nav:plan                /nav:loop                    /nav:verify
┌──────────┐      ┌──────────────┐      ┌───────────────┐      ┌──────────────┐
│  Vague   │ ───▶ │  Contract    │ ───▶ │  Plan folder  │ ───▶ │   Verifier   │
│  ask     │      │  (verifiable)│      │  + tracking   │      │   subagent   │
└──────────┘      └──────────────┘      └───────────────┘      └──────────────┘
   intake         contract.json      waves in worktrees        COMPLETE | INCOMPLETE
                                                                     | UNVERIFIED
```

Two independent signals gate every advance: executor success *and*
reviewer/verifier judgment. The framework never auto-completes.

## Project rules and conventions

- **KB is the truth.** Any non-trivial task starts by reading `kb/`.
- **Contracts are the source of done.** Until a contract is ACTIVE,
  no framework work begins.
- **Plans are foldered.** Each plan is a folder with `00-overview.md`,
  numbered phase files, and `tracking.md`. Executors update
  `tracking.md` per step.
- **The verify gate is structural.** `state.json.gates.verify` must
  read `COMPLETE` before a goal closes. Lowering the bar after the
  fact is forbidden. If the agent tries to finish with a goal still
  open, a Stop hook sends it back once with the reason.
- **Antipatterns are detected, not hoped away.** `/nav:debt` runs
  static analysis (fallow for TS/JS) at every goal close and tracks
  what it finds — dead code, duplication, complexity hotspots — in
  `.loop/memory/debt.nav`.
- **Research is opt-in, not automatic.** Lenses (`.loop/lenses/`) are
  specialist behaviors Nav dispatches, never a mode you manually pick.
  Pass `--research` to `/nav:goal` to have it validate a new-capability
  idea against the market, or research prior art for a non-trivial
  technical problem, before the contract is written. Omit it and
  `/nav:goal` behaves exactly as it always has.

## Learn more

- `DATA_CONTRACT.md`: which files belong to Nav and which belong to you
- `ROADMAP.md` — what's next
- `CLAUDE.md` — agent entry-point (KB reference)
- `kb/` — *your* project's Knowledge Base, created by `/nav:kb-init`
- `skills/*/SKILL.md` — one file per skill, the procedural spec

## Status

The framework is functional and dogfooded: every skill has been
exercised on this repo, the multi-task parallel wave driver passes
its fixture, and the verify gate has returned all three verdicts
(COMPLETE / INCOMPLETE / UNVERIFIED) against deliberate dogfood
goals — proving it can say no.

Open issues and roadmap items live in `ROADMAP.md`.

## License

Apache 2.0. See `LICENSE`. Copyright 2026 Navdeep Singh Gambhir.
