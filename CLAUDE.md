# Nav

> **This file describes the Nav framework repo itself — it is NOT part of
> the install surface, and it is NOT a template for your project.**
>
> If you are reading this from inside an installed plugin directory
> (`~/.claude/plugins/…/nav/CLAUDE.md`), stop: this is not your project's
> context. Your project's entry-point document is the `CLAUDE.md` at
> *your* repo root, and `/nav:kb-init` will create one if you don't have
> it. Nav is a framework for building **your** product; nothing in this
> file describes what you are building.
>
> Contributors working *on* Nav are the only intended audience below.

This file is the entry-point document for agents and humans working on
the Nav framework. Everything below the KB section is free-form notes.

## Knowledge Base

The `kb/` folder holds *a project's* self-description — product truth,
architecture, principles, rules, vocabulary, decisions. Read all files at
the start of any non-trivial task.

**Nav's own repo deliberately has no `kb/`.** A framework that shipped a
knowledge base describing itself would tell every installed agent that the
product under development is Nav — and it would start building Nav inside
someone else's repo. The KB belongs to the product, and Nav is not the
product. `/nav:kb-init` scaffolds one into *your* project; the layout it
creates is:

- `kb/product.md` — what this product is, who it's for, what it does, what it doesn't
- `kb/architecture.md` — components, data flow, storage, dependencies, design choices
- `kb/principles.md` — durable judgment calls; the project's own rigor ladder and trust-boundary paths
- `kb/rules.md` — project-level rules (mandatory)
- `kb/glossary.md` — terminology
- `kb/decisions.md` — ADRs (architecture decision records)

In a project that uses Nav, the KB must be updated whenever `/loop`
closes a goal that built a new module, added a new rule, or changed
architecture. See `skills/loop/SKILL.md` step 24b.

---

## Engine Memory (separate layer)

`.loop/memory/` holds engine scar tissue — mistakes, patterns, and
hard rules derived from execution. Distinct from the KB (which holds
product truth):

- `.loop/memory/rules.md` — engine rules (R-001, R-002, ...), written by
  META-REVIEW. These share the `R-00x` prefix with the founder's project
  rules in `kb/rules.md` but are a separate namespace in a separate file;
  never merge the two. The framework's own code-quality rules are
  `NAV-R-001`–`NAV-R-004` and are defined in `skills/plan/SKILL.md`.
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