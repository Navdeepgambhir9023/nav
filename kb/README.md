# Knowledge Base

This folder holds project self-description that any agent or human
reader can use to understand what this product is, how it's built,
what rules govern it, what vocabulary means, and why key choices
were made.

## Files

| File | Purpose |
|---|---|
| `product.md` | What this product is, who it's for, what it does, what it doesn't |
| `architecture.md` | How it's built: components, data flow, storage, dependencies |
| `principles.md` | The Ladder — engineering reflexes (YAGNI, stdlib-first, native-first) and how shortcuts are tracked |
| `rules.md` | Project-level rules (mandatory, distinct from engine rules in `.loop/memory/rules.md`) |
| `glossary.md` | Terminology every reader needs to have the same vocabulary |
| `decisions.md` | ADRs — non-obvious choices captured at decision time |

## How to use this folder

- **Agents:** read all five files at the start of any non-trivial task.
  The agent that knows the project's product truth, architecture, and
  vocabulary makes better decisions than one that doesn't.
- **Humans:** treat this folder as the project's living documentation.
  When something changes, update the relevant file in the same commit.
- **Founders:** the `/loop` skill requires a KB UPDATE before goal
  CLOSE — any goal that builds a new module, ships a new rule, or
  changes architecture must update `kb/` before the goal is marked
  CLOSED.

## How this folder was initialized

Run `/kb-init` to (re)create the KB layout. Run `/kb-re-structure` to
take a folder of free-form dumped files and reorganize them into the
canonical structure here.