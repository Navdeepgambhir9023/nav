---
name: use-nav
description: Use when starting any new conversation or task — establishes how to find and use Nav skills. Invoke /brainstorm before any goal work, /goal to define done, /plan to decompose, /loop to execute in waves, /verify to prove done. Requires Skill tool invocation before building anything.
license: Apache-2.0
compatibility: claude-code (primary), agentskills.io-compliant harnesses. Requires git, python3.
metadata:
  version: 1
  author: nav
  tags:
    - nav
    - framework
    - workflow
    - onboarding
allowed-tools: Read Bash Glob
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

<SUBAGENT-STOP>
If you were dispatched as a subagent to execute a specific task, skip this skill.
</SUBAGENT-STOP>

<EXTREMELY-IMPORTANT>
**START HERE.** If you are starting any new conversation or task with a user, you MUST follow the steps below in order before doing anything else.

Nav is a provably-done workflow framework. It has a specific order. Skipping steps — or working without a KB — is the highest-cost mistake in any agentic project.
</EXTREMELY-IMPORTANT>

## Step 0: KB Check — Mandatory Before Anything Else

**This step is non-negotiable.** Every project using Nav needs a Knowledge Base. Without it, `/brainstorm`, `/goal`, `/plan`, and `/verify` have no ground truth to work against.

### Check: Does a KB exist?

Run this check immediately:

```bash
# Check if kb/ directory exists with at least one foundational file
ls kb/product.md 2>/dev/null || ls kb/architecture.md 2>/dev/null || echo "NO_KB"
```

### If NO KB exists:

**Stop. Do not start any work.**

Tell the user:

> "Nav requires a Knowledge Base before any work begins. The KB is where your product truth lives — what you're building, who it's for, how it's structured, and what rules govern it.
>
> **Before we start, I need you to do one of these:**
>
> 1. **Create the KB now** — run `/kb-init` and I'll help you fill in `kb/product.md`, `kb/architecture.md`, `kb/principles.md`, and `kb/glossary.md`
> 2. **Dump existing docs** — point me to any existing specs, READMEs, architecture docs, or decision notes you already have, and I'll use `/kb-re-structure` to organize them into the KB
>
> Once the KB exists, we'll use `/brainstorm` to clarify the problem before any work begins."

**Do not proceed past this step until the user has either:**
- Run `/kb-init` and populated at least `kb/product.md`
- Dumped existing documentation and run `/kb-re-structure` to structure it
- Explicitly confirmed they want to skip the KB for this session (document why in the conversation)

### If KB exists:

Proceed to Step 1.

---

## Step 1: The Mandatory Workflow

After the KB exists, use Nav in this order for any non-trivial build ("build X", "add feature Y", "refactor Z"):

```
/brainstorm  →  /goal  →  /plan  →  /loop  →  /verify
     ↑            ↑          ↑         ↑          ↑
  Clarify      Define     Decompose   Execute    Prove
  the problem  done       into DAG   in waves   done
```

### Skills Inventory

| Skill | When to invoke | What it does |
|-------|---------------|---------------|
| `/brainstorm` | First — every new problem | Clarify intent + write a spec before any work begins |
| `/goal` | After brainstorm | Define done as a contract with acceptance criteria |
| `/goal --research` | Instead of plain `/goal`, when you want it | Same as `/goal`, plus: validates a new-capability idea against the market (competitors, need, TAM, ICP, GTM) and gates the contract on your go/no-go, OR researches prior art for a non-trivial technical problem before `/plan` runs. Opt-in — omit the flag and `/goal` behaves exactly as it always has. |
| `/plan` | After goal | Decompose the contract into a task DAG |
| `/loop` | After plan | Execute tasks in waves; run /verify at each gate |
| `/verify` | After loop | Gate on 6 reviewer dimensions; prove done |
| `/portfolio` | On demand, any time | Cross-goal report: priority, risk, blockers — reads the whole registry, not just the active goal |
| `/kb-init` | Once per project | Initialize the Knowledge Base (product, architecture, glossary, rules) |
| `/kb-re-structure` | On demand | Re-organize {OWNER} notes into the KB |
| `/debt` | After any goal | Run static analysis (fallow for TS/JS) and record findings in the debt ledger |
| `/meta-review` | After goal CLOSE | Append a self-review entry to `.loop/memory/patterns.md` |

---

## KB Structure

The KB lives in `kb/`. Read it before starting any goal:

- `kb/product.md` — what the product is, who it's for, what it does, what it doesn't
- `kb/architecture.md` — components, data flow, storage, dependencies
- `kb/principles.md` — the Ladder (YAGNI → stdlib → native → dep → one-line → minimum)
- `kb/glossary.md` — project vocabulary
- `kb/rules.md` — mandatory constraints (distilled from past mistakes)
- `kb/decisions.md` — Architecture Decision Records

The KB is **{OWNER}-curated**. Don't invent KB content. If you're unsure, ask.

---

## Instruction Priority

Nav skills override default training behavior, but **user instructions always take precedence**:

1. **User's explicit instructions** — highest priority
2. **Nav skills** — must be followed in the order above
3. **Default training** — lowest priority

---

## Key Rules

Three rule namespaces exist. They are **not** interchangeable — always
name the file a rule comes from.

**Framework rules (`NAV-R-00x`)** — ship with the plugin, apply everywhere,
defined in `skills/plan/SKILL.md`:

- **NAV-R-001**: no file > 300 LOC
- **NAV-R-002**: no function > 50 LOC
- **NAV-R-003**: no dead code
- **NAV-R-004**: ≥ 80% coverage on modified files

**Engine rules (`R-00x` in `.loop/memory/rules.md`)** — written by
META-REVIEW from real execution mistakes, per project:

- **R-001**: verify the parent directory before writing; never resolve a
  bare filename against the home directory
- **R-002**: evidence capture is `/verify`'s job — never pre-stage evidence

**Project rules (`R-00x` in `kb/rules.md`)** — the {OWNER}'s own, and
theirs alone to write. Nav never authors them and never assumes their
content.

Also invariant:

- The `.loop/memory/` layer is append-only.
- NDJSON logs use the `.nav` extension.

---

## Red Flags

These thoughts mean STOP — you're about to skip Nav:

| Thought | Reality |
|---------|---------|
| "This is a quick task, no need for /brainstorm" | Start with /brainstorm anyway. |
| "Let me start building" | You skipped /brainstorm → /goal → /plan. You are running on assumptions. |
| "I can verify this myself" | /verify is mandatory. Self-verification is the trap. |
| "This refactor is small, skip /loop" | /loop gives you waves, worktree isolation, and mechanical verification. |

---

## Architecture Taste Layer

If the project uses a framework (React, Next.js, LangChain, Python), Nav has guardrails:

- `kb/architecture-packs/<framework>.md` — planning input read by /plan
- `skills/taste/<framework>/SKILL.md` — runtime guardrails checked by the PreToolUse hook

---

## Running Nav Headlessly

```bash
nav run <goal-id>       # headless /loop via claude -p
nav verify <goal-id>     # headless /verify
nav doctor               # check install health
```
