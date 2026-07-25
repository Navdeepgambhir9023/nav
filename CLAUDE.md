# Nav

This file is the project's entry-point document for AI agents and
humans. The first section is the **Knowledge Base reference** —
the canonical pointer to project self-description. Everything below
the KB section is free-form notes the founder can edit.

## Knowledge Base

The `kb/` folder at the repo root holds project self-description.
Read all files at the start of any non-trivial task. They are
the canonical source for product truth, architecture, principles,
rules, vocabulary, and decisions.

- `kb/product.md` — what this product is, who it's for, what it does, what it doesn't
- `kb/architecture.md` — components, data flow, storage, dependencies, design choices
- `kb/principles.md` — the Ladder (YAGNI → stdlib → native → dep → one-line → minimum) — engineering reflexes
- `kb/rules.md` — project-level rules (mandatory)
- `kb/glossary.md` — terminology
- `kb/decisions.md` — ADRs (architecture decision records)

The KB must be updated whenever `/loop` closes a goal that built a new
module, added a new rule, or changed architecture. See
`skills/loop/SKILL.md` step 24b.

---

## Engine Memory (separate layer)

`.loop/memory/` holds engine scar tissue — mistakes, patterns, and
hard rules derived from execution. Distinct from the KB (which holds
product truth):

- `.loop/memory/rules.md` — engine rules (R-001, R-002, ...)
- `.loop/memory/mistakes.nav` — append-only mistake ledger (one JSON per line)
- `.loop/memory/debt.nav` — append-only ledger of antipatterns found by `/debt`'s static analysis
- `.loop/memory/patterns.md` — narrative patterns observed across goals
- `.loop/memory/index.json` — counts and pointers

Skills read this on every run via their "Before You Start" preamble.
The `PreToolUse` hook at `.claude/hooks/pretool-memory-check.sh`
consults `.loop/memory/rules.md` to soft-warn before writes that match
known mistake patterns.

## Skills

This repo is the Nav framework itself. Skills live in `skills/`:

- `/use-nav` — how to use Nav (read this first if starting a new conversation)
- `/brainstorm` — clarify intent + write spec before any goal work (entry point; gates `/goal`)
- `/goal` — intake, clarify, write contract
- `/plan` — decompose contract into DAG
- `/loop` — execute waves, verify, gate, close
- `/verify` — whole-contract gate
- `meta-review` — engine memory (S16), dispatched inline by `/loop` at goal CLOSE
- `/kb-init` — initialize or refresh the KB
- `/kb-re-structure` — reorganize dumped founder notes into the KB
- `/debt` — run static analysis (fallow for TS/JS) and record findings in `.loop/memory/debt.nav`

## Conventions

- NDJSON-style append-only logs use the `.nav` extension (e.g.,
  `journal.nav`, `mistakes.nav`). Never create files with `.ndjson`.
- All goal-scoped state lives under `.loop/goals/<goal-id>/`.
- Memory layer (`.loop/memory/`) is append-only — never delete entries.
- KB layer (`kb/`) is founder-curated — never invent content; if unsure, ask.