# Nav

A Claude Code framework that turns any task into work that is **provably
done**. You write a contract. The framework decomposes it into a
tracked plan, executes it through isolated subagents, and refuses to
close the loop until an independent verifier agrees the contract is
satisfied.

It is harness-aware (reads `CLAUDE.md` or `AGENT.md`) and portable across
the `kb/` knowledge base — your project's truth travels with the repo,
so any agent session starts informed, not cold.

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
plugin ships as a bundle of skills (`/goal`, `/plan`, `/loop`,
`/verify`, `/kb-init`, `/debt`, and friends) and is namespaced under
`nav:` — invoke them as `/nav:goal`, `/nav:plan`, `/nav:loop`,
`/nav:verify`.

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

These three steps turn a fresh repo into a Nav-driven project.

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
The content is yours.**

> Working in this repo (Nav itself)? The KB already exists, populated
> with Nav's own product truth. Read `kb/` to see what a populated KB
> looks like.

### 2. Fill the KB for your project

Open each scaffold and write the answers *for your product*, not for
Nav:

- `kb/product.md` — what *your* product is, who it's for, what it does, what it doesn't
- `kb/architecture.md` — how *your* product is built
- `kb/rules.md` — project-level rules every contributor must obey
- `kb/glossary.md` — terms a new reader needs defined
- `kb/decisions.md` — non-obvious choices captured at decision time

The scaffold headings tell you what belongs in each file. The KB
files in this repo (Nav's own) are the reference shape when populated
— but their content is Nav's, not yours.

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

## What ships in the plugin

```
nav/
├── skills/                 # the framework: /goal, /plan, /loop, /verify, /kb-init, ...
│   ├── goal/               # intake → contract
│   ├── plan/               # contract → foldered plan with TDD steps + tracking ledger
│   ├── loop/               # waves → executor + reviewer + verify gate + close
│   ├── verify/             # whole-contract gate (independent verdict)
│   ├── kb-init/            # KB scaffolding (creates empty files for you to fill)
│   ├── kb-re-structure/    # reorganize free-form notes into canonical KB shape
│   ├── debt/               # harvest `nav:` shortcut comments into the debt ledger
│   └── meta-review/        # framework memory: mistakes, patterns, rules derived from runs
├── apps/web/               # React app rendering the framework's flowcharts, walkthroughs, prompts
├── tools/                  # smoke drivers (multi-task parallel wave test + journal fixture)
├── scripts/                # engine e2e helpers (loop_smoke.py walks ACTIVE → COMPLETE)
├── kb/                     # this repo's own KB (Nav dogfooding itself)
├── CLAUDE.md               # agent entry-point (KB reference + project rules)
├── FRAMEWORK_SPEC.md       # the formal spec: invariants, contract schema, gate semantics
├── ROADMAP.md              # where the framework is going
├── .claude-plugin/         # Claude Code marketplace manifests (plugin.json + marketplace.json)
└── README.md               # you are here
```

When you install the plugin in *your* project, the framework creates
`.loop/` (runtime state, memory, registry) and a `.claude/` harness
wiring the first time you run `/nav:goal`.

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
  fact is forbidden.
- **Shortcuts are tracked, not hidden.** Code below the Ladder's
  rung 6 carries a `nav:` comment with a ceiling and upgrade path.
  `/nav:debt` harvests them at every goal close.

## Learn more

- `FRAMEWORK_SPEC.md` — formal invariants, contract schema, gate semantics
- `ROADMAP.md` — what's next
- `CLAUDE.md` — agent entry-point (KB reference)
- `kb/` — the Knowledge Base
- `skills/*/SKILL.md` — one file per skill, the procedural spec
- `apps/web/` — the React app renders flowcharts, walkthroughs, and
  the prompt catalog

## Status

The framework is functional and dogfooded: every skill has been
exercised on this repo, the multi-task parallel wave driver passes
its fixture, and the verify gate has returned all three verdicts
(COMPLETE / INCOMPLETE / UNVERIFIED) against deliberate dogfood
goals — proving it can say no.

Open issues and roadmap items live in `ROADMAP.md`.
