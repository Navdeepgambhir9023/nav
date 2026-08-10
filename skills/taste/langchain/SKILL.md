---
name: taste-langchain
description: Runtime guardrail for LangChain edits. Loaded when the file path matches `**/chains/**`, `**/agents/**`, `**/tools/**`, or `**/prompts/**`. Soft-warns on legacy `*-Chain` classes, int-typed temperatures, unbounded agents, sync HTTP inside async chains, and inline prompt templates. The planning-time companion lives at `kb/architecture-packs/langchain.md`.
license: Proprietary
compatibility: claude-code (primary), agentskills.io-compliant harnesses (e.g. codex). Grep-based; no LangChain runtime required.
metadata:
  version: 1
  author: nav
  tags:
    - taste
    - langchain
    - lcel
    - agent
    - boundary
  entrypoints:
    - check_langchain_boundary
allowed-tools: Read Grep
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

# Taste — LangChain

Runtime guardrail for the LangChain ecosystem. This skill
does NOT design — that is the pack's job
(`kb/architecture-packs/langchain.md`). This skill **catches
forbidden patterns** as they are written, before the file
lands on disk.

The hook invokes `check_langchain_boundary` with the file
path and the proposed diff. The skill returns either `OK` or
a soft-warning with the matched rule. The hook is advisory —
it never blocks the write.

## When to load

The hook loads this skill when the file path matches **any** of:

- `**/chains/**` — Chain definitions (LCEL pipes, `*-Chain` legacy classes)
- `**/agents/**` — Agent definitions and executors
- `**/tools/**` — LangChain tool implementations (functions decorated with `@tool` or subclasses of `BaseTool`)
- `**/prompts/**` — Prompt template files (`*.j2`, `*.txt`, `*.md` consumed by `ChatPromptTemplate`)

If the path matches none of the above, the skill is silent.

## Boundary checks

Each rule below is a grep pattern. The hook soft-warns when
the proposed edit matches. The list mirrors the forbidden
patterns in `kb/architecture-packs/langchain.md`.

### 1. `LLMChain(` (and any pre-0.1 `*-Chain` class)

```
grep -nE "\b(LLMChain|ConversationChain|RetrievalQA|MultiPromptChain|MapReduceChain)\(" "$file"
```

Pre-0.1 LangChain used class-based chains. They are
deprecated and lack the streaming, async, and batching
ergonomics of LCEL. New code must use the `|` pipe:

```python
chain = prompt | model | parser
```

Fix: rewrite as LCEL. If a legacy class is genuinely needed
(e.g. an existing dependency forces it), declare the bypass
in the goal contract.

### 2. `OpenAI(.*temperature=0` (int, not typed float)

```
grep -nE "temperature\s*=\s*0\b" "$file"
```

`temperature=0` (the integer literal) is the most common
LangChain typing footgun. Providers that expect a `float`
silently coerce, but `temperature=0.0` is the canonical form
and is required by some typed schemas (`pydantic.Settings`,
`typing.Literal[0.0]`).

Fix: change `temperature=0` to `temperature=0.0`. (Note: this
also catches `temperature=1`, `temperature=2`, etc., if your
project pins a typed schema — keep that in mind.)

### 3. `AgentExecutor.from_agent_and_tools` without `max_iterations`

```
grep -nE "AgentExecutor\.from_agent_and_tools\(" "$file"
```

A bounded iteration limit is mandatory. An unbounded agent
loops until the model stops emitting tool calls, burning
tokens and potentially mutating external state.

Fix: pass `max_iterations=N` (and ideally `max_execution_time=...`)
to the executor. Pair with an explicit termination condition
in the agent's prompt.

### 4. `requests.post` inside a tool

```
grep -nE "requests\.(get|post|put|patch|delete)\(" "$file"
```

Sync HTTP in an async chain blocks the event loop. The
chain appears async end-to-end but stalls on the first
mutating tool call.

Fix: use `httpx.AsyncClient` (or the provider's native
async SDK) inside async chains. For sync chains, plain
`requests` is fine — but the chain itself should not claim
to be async.

### 5. Inline prompt strings passed to `ChatPromptTemplate.from_template`

```
grep -nE "ChatPromptTemplate\.from_template\(\s*['\"]" "$file"
```

Production code must keep prompts in versioned files
(`**/prompts/**`) and load them with `from_template(path)`.
Inline strings bypass the version control, hash-pinning,
and review flow that prompts require.

Fix: move the template to a file under `prompts/`, hash-pin
it in the chain definition, and load with
`ChatPromptTemplate.from_template("prompts/foo.j2")`.

### 6. Secrets in chain config objects

```
grep -nE "(api_key|token|secret)\s*=\s*['\"][^'\"]+['\"]" "$file"
```

API keys, OAuth tokens, and other secrets must come from
env (or a secret manager) at **call time**, never be baked
into a chain config object at definition time.

Fix: read from `os.environ["..."]` (or the project's typed
env module) inside the chain's `invoke` / `ainvoke`
implementation, not at module import.

## Out of scope

This skill does NOT police:

- **Plain Python hygiene** (bare `except`, `print`, mutable
  defaults). Those live in `skills/taste/python/SKILL.md`.
- **LLM provider choice** — OpenAI vs Anthropic vs OSS is a
  business / cost decision, not a taste rule.
- **Vector store choice** — the pack covers the
  scale-and-ops matrix; this skill does not enforce which
  store is used.
- **LangServe / LangGraph deployment topology** — separate
  concerns.
- **HITL checkpoint implementation details** — the pack
  requires HITL for mutating tools, but the wiring lives in
  application code, not in taste checks.

## When in doubt

The pack is the source of truth:
`kb/architecture-packs/langchain.md`. If a rule conflicts
with the pack, the pack wins and this skill should be
patched. If the situation is genuinely novel, escalate to
the {OWNER} rather than overriding the soft-warn silently.