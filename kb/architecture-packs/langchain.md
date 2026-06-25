---
framework: langchain
applies_to: [python, javascript]
version_range: ">=0.1.0"
last_reviewed: 2026-06-25
---

# Architecture Pack — LangChain

Planning-time guidance for any task that touches LangChain in either
the Python (`langchain`, `langchain-core`, `langchain-community`,
`langgraph`) or JavaScript (`@langchain/core`,
`@langchain/community`, `langgraph`) ecosystem. Read by `/plan` before
emitting plan steps that import from these packages.

## Boundary signals

A "LangChain architectural decision" lives wherever the framework asks
the developer to choose between abstractions. The following signals
mark those boundaries; the plan must call out which signal it touches
and which pattern it adopts.

- **Abstraction choice — chain vs agent vs RAG vs tool-calling.** These
  are the four primary execution shapes. Chain = fixed DAG of
  calls. Agent = model picks next step from a tool list. RAG = chain
  with retrieval at one or more steps. Tool-calling = structured model
  output that invokes a typed function. Picking the wrong shape
  inflates complexity by 5-10x; the decision prompt forces the
  founder to justify it.
- **LCEL (`|` pipe operator) vs legacy `LLMChain`.** Since the
  `langchain-core` 0.1 release, `PromptTemplate | ChatModel |
  OutputParser` is the canonical composition form. `LLMChain` and
  other `*-Chain` classes from the pre-0.1 era are deprecated and
  receive only security fixes. Any plan step that uses `LLMChain`
  must justify why LCEL does not work.
- **Prompt-template versioning.** Prompts are content artifacts that
  change frequently and affect output quality. They must be stored
  on disk as files (one template per file), hashed (SHA-256 of the
  rendered string), and pinned in the chain definition by hash — not
  mutated inline. A prompt change is a code change, with review.
- **Vector-store choice.** Pick by data scale and ops budget:
  - FAISS — in-process, single-node, < 1M vectors, zero ops.
  - Chroma — local file or small Docker, < 10M vectors, minimal ops.
  - pgvector — already on Postgres, < 50M vectors, low ops.
  - Pinecone — managed, > 10M vectors, pay for ops abstraction.
- **Memory strategy.** Three tiers, picked by conversation length and
  budget:
  - `BufferWindowMemory` — last N turns, exact, cheap.
  - `ConversationSummaryMemory` — rolling LLM summary, medium cost.
  - Vector-backed memory — semantic recall, highest cost, only when
    recall beats recency.
- **Streaming boundary.** Use LCEL `.stream()` (or `.astream()`) for
  token-level streaming from chains. `CallbackHandler` is for
  observability (latency, token counts, traces), not for surfacing
  tokens to the user. Mixing the two is a common bug.
- **Output-parser discipline.** Always constrain model output to a
  schema. In Python: Pydantic `PydanticOutputParser`. In JS: Zod via
  `StructuredOutputParser`. Free-text parsing with regex or string
  slicing is forbidden — model providers guarantee nothing about raw
  text shape.
- **Token-budget guardrail at chain entry.** Every chain must declare
  a max input-token budget. The guardrail checks `len(input) +
  history + prompt_template_tokens` against the model's context
  window, and either truncates oldest memory or rejects with a typed
  error before the model call. Silent overflow is the most common
  cause of degraded output quality.
- **Human-in-the-loop checkpoint before mutating tool execution.**
  Any tool that creates, updates, deletes, or sends external state
  (DB write, email, file write, API POST) must pass through a HITL
  checkpoint. Read-only tools (search, fetch, query) may run without
  a checkpoint but must still log every invocation.

## Allowed patterns

| # | Pattern | One-line |
|---|---------|----------|
| 1 | `LCEL with \| pipe` | Compose `prompt \| model \| parser` — preferred over any `*-Chain` class. |
| 2 | `Pydantic / Zod output parser` | Constrain model output to a typed schema at the end of the chain. |
| 3 | `File-on-disk prompt templates` | One template per file, version-controlled, hash-pinned in chain definition. |
| 4 | `Token-budget guard at chain entry` | Check input + history + template length against context window; truncate oldest memory or reject. |
| 5 | `HITL checkpoint for mutating tools` | Every tool that writes external state pauses for human approval before execution. |
| 6 | `Vector store picked by scale + ops` | FAISS / Chroma / pgvector / Pinecone, chosen from the scale-and-ops matrix — not by familiarity. |
| 7 | `Streaming via LCEL .stream() / .astream()` | Token-level user output goes through `.stream()`. Callbacks are for observability only. |

## Forbidden patterns

- `LLMChain` (or any pre-0.1 `*-Chain` class) — use LCEL `|` pipe.
- `OpenAI(temperature=0)` — must be `0.0` (typed float, not int).
- `AgentExecutor` without `max_iterations` — runaway loops burn
  tokens and can mutate state.
- `requests.post` inside a tool (sync HTTP in an async chain) — use
  `httpx.AsyncClient` or the provider's async SDK; sync calls block
  the event loop.
- Regex or string slicing to parse model output — always go through
  a typed output parser.
- Mutating tools (DB write, email, file write, external API POST)
  without a HITL checkpoint.
- Inline prompt strings passed to `ChatPromptTemplate.from_template`
  in production code — prompts belong in versioned files.
- Vector store chosen by familiarity (e.g. always FAISS "because
  it's what we used last time") — pick from the scale-and-ops
  matrix.
- Storing secrets (API keys, OAuth tokens) in chain config objects
  — pull from env or a secret manager at call time, never at
  definition time.
- `import langchain` (the old monolithic package) — import from
  `langchain_core`, `langchain_community`, `langchain_openai`, etc.

## Decision prompts

The founder must answer these four questions before the plan
proposes a LangChain shape. The plan's contract must restate the
answers in a `langchain_shape` block; `/verify` checks the block
exists and references the chosen pattern.

1. **Which abstraction — chain / agent / RAG / tool-calling?**
   Justify why the chosen shape is the right one. If the answer is
   "agent," also answer: what is the termination condition, and
   what is the max-iteration bound?
2. **Which prompt-template storage — file / DB / inline?**
   File-on-disk is the default. Inline is forbidden in production
   code; DB is acceptable only when prompts are owned by a
   non-engineering team and a versioning story is in place.
3. **Which memory strategy — buffer / summary / vector-backed?**
   Pick by conversation length, cost budget, and whether the use
   case values recency (buffer) or recall (vector-backed).
4. **Which vector store given data scale and ops budget?**
   Walk the scale-and-ops matrix (FAISS / Chroma / pgvector /
   Pinecone). The answer must reference expected vector count and
   who runs the infrastructure.

## Reviewer rubric

Run during `/verify` on any task that touches the LangChain
ecosystem. Flag with the severity below; do not PASS until the
CHANGES items are resolved.

### PASS

- All chains composed with LCEL `|` pipe; no `LLMChain` or other
  legacy `*-Chain` class.
- Every chain has a token-budget guard at the entry point.
- Every chain ending in model output ends in a Pydantic / Zod
  output parser.
- Prompt templates live in versioned files and are hash-pinned
  in the chain definition.
- Every mutating tool passes through a HITL checkpoint; the
  checkpoint is wired, not stubbed.
- Vector store choice is documented in the contract and matches
  the scale-and-ops matrix.
- `AgentExecutor` (if used) declares `max_iterations` and a
  termination condition.
- No sync HTTP calls inside async chains.
- No secrets in chain config objects; secrets come from env at
  call time.
- Streaming uses LCEL `.stream()` / `.astream()`; callbacks are
  for observability only.

### CHANGES

- Chain works but uses a legacy `*-Chain` class — refactor to
  LCEL before PASS.
- Output parser missing or replaced by regex — add a typed parser.
- Prompt template inlined in production code — extract to file.
- Token-budget guard absent or present but disabled — enable and
  test.
- Mutating tool without a HITL checkpoint — wire the checkpoint
  before PASS.
- Vector store chosen without scale/ops justification — add the
  justification to the contract.
- `AgentExecutor` without `max_iterations` — set the bound.
- Sync HTTP inside an async chain — swap to async client.
- Secrets stored in chain config — move to env or secret manager.

### FAIL

- Contract declares an extension path that bypasses these rules
  (e.g. "we will migrate to LCEL later") — refuse; the rules are
  the contract, not a roadmap.
- Secrets committed to the repo in chain config files.
- Plan step that uses `LLMChain` with the rationale "the existing
  codebase uses it" — the existing code is the bug, not the
  precedent.
- Mutating tool that calls external state with no HITL wiring
  anywhere in the chain.
