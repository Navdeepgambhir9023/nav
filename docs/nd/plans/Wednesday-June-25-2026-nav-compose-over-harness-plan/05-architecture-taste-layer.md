# Phase 4 — Architecture Taste Layer (`kb/architecture-packs/` + `skills/taste/`)

> **Slice 4 of the compose-over-harness refactor.** Establishes two coordinated halves:
> (a) plan-time guidance — `kb/architecture-packs/<framework>.md` read by `/plan` to
> populate `architecture_intent` on each task, and (b) runtime guardrails —
> `skills/taste/<framework>/SKILL.md` consulted by the `PreToolUse` hook before every
> `Edit` on framework-relevant code. Both halves ship together per spec §1.4 AC-5.

---

## Task 4.1 — Author `kb/architecture-packs/react.md`

**Files:** create `kb/architecture-packs/react.md`

Write a framework architecture pack for React (Next/Remix/Vite, JS/TS). Must include,
in this order:

1. **Header block** — frontmatter style: `framework: react`, `applies_to: [nextjs, remix, vite-react]`, `version_range: ">=18.0.0"`, `last_reviewed: 2026-06-25`.
2. **Boundary signals** — what counts as a "React architectural decision":
   Component decomposition (god-components > 200 LOC are an anti-pattern), state ownership
   (lift-state-up vs context vs store), data-fetching layer (server-component vs
   `useEffect` vs library like SWR/TanStack-Query), routing boundary (file-based vs
   programmatic), and styling isolation (CSS-Modules vs Tailwind vs CSS-in-JS).
3. **Allowed patterns** — table of 5–7 canonical patterns with one-line each: `Component does one thing`, `Hooks at top of component`, `Server-component default for Next App Router`, `SWR for client-side cache invalidation`, `Route handler in `app/api/`, `Typed props via `interface Props`, `Error boundary per route segment`.
4. **Forbidden patterns** — bulleted list: god-component (> 200 LOC with > 3 useState), `useEffect` for data-fetching in App Router (server-component is the answer), prop-drilling > 2 levels (lift-state or context), inline `style={{}}` for repeated values (use Tailwind/CSS-Modules), direct `localStorage` access in render (use `useEffect`), dynamic `import()` for static deps (slows initial paint).
5. **Decision prompts** — numbered list of 4 questions the founder must answer before
   shipping: (1) Server-component or client-component for the new route? (2) Where
   does state live — local / context / store? (3) What data-fetching strategy? (4) Where
   does the new component sit in the route tree?
6. **Reviewer rubric** — what to check during `/verify`:
   - PASS: every component ≤ 200 LOC, no `useEffect` for data-fetching in App Router, no prop-drilling > 2 levels, no inline styles for repeated values.
   - CHANGES: any of the above.
   - FAIL: only when contract declares an extension path that bypasses these rules.

**Verification:**
```bash
test -f kb/architecture-packs/react.md && \
  grep -q "^framework: react$" kb/architecture-packs/react.md && \
  grep -q "^applies_to:" kb/architecture-packs/react.md && \
  grep -q "## Boundary signals" kb/architecture-packs/react.md && \
  grep -q "## Allowed patterns" kb/architecture-packs/react.md && \
  grep -q "## Forbidden patterns" kb/architecture-packs/react.md && \
  grep -q "## Decision prompts" kb/architecture-packs/react.md && \
  grep -q "## Reviewer rubric" kb/architecture-packs/react.md && \
  wc -l kb/architecture-packs/react.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0. The last assertion enforces R-001 (no god-file > 300 LOC).

**Commit:** `feat(kb): architecture pack for React (boundary signals, allowed/forbidden patterns, rubric)`

---

## Task 4.2 — Author `kb/architecture-packs/nextjs.md`

**Files:** create `kb/architecture-packs/nextjs.md`

Mirror the React pack structure (header / boundary signals / allowed / forbidden / decision prompts / reviewer rubric) for Next.js-specific concerns. Must cover: App Router vs Pages Router (App Router default for new projects), route group vs nested layout, server actions vs route handlers, middleware boundary (`middleware.ts`), `next/image` / `next/font` / `next/link` enforcement, RSC serialization boundaries (`'use client'` is a one-way door), ISR vs SSR vs static export, env var access (`NEXT_PUBLIC_` prefix discipline), and `app/api/` vs `route.ts` co-location.

The Decision prompts must include at least: (1) New route — App Router or Pages Router? (2) Data source — server-component fetch / server action / route handler? (3) Auth — middleware / RSC guard / client guard? (4) Caching — static / ISR / dynamic / no-store?

**Verification:**
```bash
test -f kb/architecture-packs/nextjs.md && \
  grep -q "^framework: nextjs$" kb/architecture-packs/nextjs.md && \
  grep -q "App Router" kb/architecture-packs/nextjs.md && \
  grep -q "server action" kb/architecture-packs/nextjs.md && \
  grep -q "middleware" kb/architecture-packs/nextjs.md && \
  grep -q "## Reviewer rubric" kb/architecture-packs/nextjs.md && \
  wc -l kb/architecture-packs/nextjs.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0.

**Commit:** `feat(kb): architecture pack for Next.js (App Router, RSC boundaries, caching strategies)`

---

## Task 4.3 — Author `kb/architecture-packs/langchain.md`

**Files:** create `kb/architecture-packs/langchain.md`

Mirror the pack structure for LangChain (Python and JS). Must cover: chain vs agent vs
RAG vs tool-calling — the four primary abstractions; LCEL (`|` pipe operator) vs
legacy `LLMChain`; prompt-template versioning (file-on-disk, hash-pinned); vector-store
choice (FAISS / Chroma / pgvector / Pinecone) — driven by data scale + ops budget;
memory strategy (BufferWindow / ConversationSummary / vector-backed); streaming
boundary (LCEL `.stream()` vs callback handler); output-parser discipline (Pydantic /
Zod schema over free-text parsing); token-budget guardrail at chain entry; and the
human-in-the-loop checkpoint before any tool execution that mutates external state.

Decision prompts must include: (1) Which abstraction — chain / agent / RAG / tool? (2)
Which prompt-template storage — file / DB / inline? (3) Which memory strategy? (4)
Which vector store given data scale + ops budget?

**Verification:**
```bash
test -f kb/architecture-packs/langchain.md && \
  grep -q "^framework: langchain$" kb/architecture-packs/langchain.md && \
  grep -q "LCEL" kb/architecture-packs/langchain.md && \
  grep -q "vector store" kb/architecture-packs/langchain.md && \
  grep -q "tool" kb/architecture-packs/langchain.md && \
  grep -q "## Reviewer rubric" kb/architecture-packs/langchain.md && \
  wc -l kb/architecture-packs/langchain.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0.

**Commit:** `feat(kb): architecture pack for LangChain (LCEL, memory, vector store, tool guardrails)`

---

## Task 4.4 — Author `kb/architecture-packs/python.md`

**Files:** create `kb/architecture-packs/python.md`

Mirror the pack structure for Python (3.10+). Must cover: module-vs-package
boundary (`__init__.py` discipline), type-hint coverage (PEP 604 `X | Y`,
PEP 695 type params), async boundary (anyio over asyncio for libraries; asyncio for
apps), data-validation layer (Pydantic v2 over manual `__init__` checks), testing
hierarchy (unit → property-based via Hypothesis → integration → e2e), dependency
isolation (uv over pip+venv; `pyproject.toml` as single source of truth), CLI surface
(Typer over argparse for new tools), logging discipline (structlog over `print`), and
error-handling pattern (custom exception hierarchy, never bare `except:`).

Decision prompts must include: (1) Library or application? (anyio vs asyncio answer)
(2) Data-shape boundary — Pydantic or stdlib `dataclass`? (3) CLI surface needed —
Typer / argparse / none? (4) Logging audience — dev / prod / both? (structlog config
differs)

**Verification:**
```bash
test -f kb/architecture-packs/python.md && \
  grep -q "^framework: python$" kb/architecture-packs/python.md && \
  grep -q "Pydantic" kb/architecture-packs/python.md && \
  grep -q "asyncio\|anyio" kb/architecture-packs/python.md && \
  grep -q "pyproject.toml" kb/architecture-packs/python.md && \
  grep -q "## Reviewer rubric" kb/architecture-packs/python.md && \
  wc -l kb/architecture-packs/python.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0.

**Commit:** `feat(kb): architecture pack for Python (Pydantic, async, packaging, testing)`

---

## Task 4.5 — Mirror react pack as `skills/taste/react/SKILL.md`

**Files:** create `skills/taste/react/SKILL.md`

Mirror `kb/architecture-packs/react.md` as an agentskills.io-conformant skill (use
the manifest shape from Slice 2 Task 2.1 as the template). The SKILL.md body must
contain: name, description (≤ 1024 chars), then a `## When to load` block (only when
the file path matches `*.tsx`, `*.jsx`, `**/components/**`, `**/app/**`, `**/pages/**`),
then a `## Boundary checks` section with the same forbidden-pattern list as the pack
but phrased as imperative "if the edit matches X, soft-warn" rules, then a `## Soft-warn
examples` section with concrete code snippets the hook can grep for, and finally a
`## Out of scope` block listing what this skill does NOT police (Python, Go, non-React JS).

The boundary-check rules must include: `useEffect.*fetch\(.*then\(`, `function [A-Z]\w+\(props\) {[\s\S]{50,200}useState`, `style=\{\{[^}]*\}\}` appearing > 3 times in a single component, prop-drilling detection (heuristic: prop appears in > 2 component signatures without context).

**Verification:**
```bash
test -f skills/taste/react/SKILL.md && \
  head -1 skills/taste/react/SKILL.md | grep -q "^---$" && \
  grep -q "^name: taste-react$" skills/taste/react/SKILL.md && \
  grep -q "^description:" skills/taste/react/SKILL.md && \
  grep -q "## When to load" skills/taste/react/SKILL.md && \
  grep -q "## Boundary checks" skills/taste/react/SKILL.md && \
  grep -q "## Out of scope" skills/taste/react/SKILL.md && \
  wc -l skills/taste/react/SKILL.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0.

**Commit:** `feat(skills): taste/react SKILL — React boundary checks mirrored from architecture pack`

---

## Task 4.6 — Mirror remaining packs as `skills/taste/<framework>/SKILL.md`

**Files:** create `skills/taste/nextjs/SKILL.md`, `skills/taste/langchain/SKILL.md`, `skills/taste/python/SKILL.md`

For each of the three remaining frameworks, mirror the corresponding pack into a
skills/taste/<framework>/SKILL.md with the same structure as Task 4.5. The `## When to
load` block must match the framework's file globs:

- `skills/taste/nextjs/SKILL.md` — loads on `next.config.*`, `**/app/**`, `**/pages/**`, `middleware.ts`, `**/route.ts`, `**/route.js`.
- `skills/taste/langchain/SKILL.md` — loads on `**/chains/**`, `**/agents/**`, `**/tools/**`, `**/prompts/**`.
- `skills/taste/python/SKILL.md` — loads on `*.py`, `pyproject.toml`, `requirements*.txt`, `**/tests/**/*.py`.

The `## Boundary checks` must include framework-specific forbidden-pattern greps
(parallel to Task 4.5). Examples per skill:

- nextjs: `'use client'` inside `app/**/layout.tsx` (server-component boundary
  violation), `getServerSideProps` in App Router (Pages-Router API in App-Router
  project), `dangerouslySetInnerHTML` without sanitization, `fetch(.*cache: 'no-store'.*)` paired with `revalidate` config (contradictory).
- langchain: `LLMChain\(` (legacy class — should be LCEL `|`), `OpenAI\(.*temperature=0` (should be `temperature=0.0`), `AgentExecutor.from_agent_and_tools` without `max_iterations` (runaway risk), `requests.post` inside a tool (synchronous HTTP in async chain).
- python: bare `except:` or `except Exception: pass`, `print(` outside `__main__` / tests, `import *`, mutable default arg (`def f(x=[])`), `asyncio.run` inside an already-running loop, `os.system` / `subprocess.call` with `shell=True` (prefer `subprocess.run([...]))`.

**Verification:**
```bash
for fw in nextjs langchain python; do
  f="skills/taste/${fw}/SKILL.md"
  test -f "$f" || { echo "missing $f"; exit 1; }
  grep -q "^name: taste-${fw}$" "$f" || { echo "bad name in $f"; exit 1; }
  grep -q "## When to load" "$f" || { echo "missing when-to-load in $f"; exit 1; }
  grep -q "## Boundary checks" "$f" || { echo "missing checks in $f"; exit 1; }
  grep -q "## Out of scope" "$f" || { echo "missing out-of-scope in $f"; exit 1; }
  wc -l "$f" | awk -v f="$f" '{exit ($1 > 300 ? 1 : 0)}' || { echo "$f > 300 LOC"; exit 1; }
done
echo OK
```
Expected: prints `OK`.

**Commit:** `feat(skills): taste/{nextjs,langchain,python} SKILL — boundary checks mirrored from packs`

---

## Task 4.7 — Extend `/plan` to populate `architecture_intent`

**Files:** modify `skills/plan/SKILL.md`

Add a new section to the `/plan` SKILL titled `## Populate architecture_intent`. The
section must instruct the planner to:

1. After decomposing the contract into tasks (before the DAG emit), inspect the
   contract's `framework` field (added in Slice 3 Task 3.1's `DATA_CONTRACT.md`).
2. Read `kb/architecture-packs/<framework>.md` if it exists. If no pack exists for
   the framework, log a `nav:` debt entry and continue without `architecture_intent`.
3. For each task in the plan, emit an `architecture_intent` field on the task frontmatter:
   - If the task's `scope_paths` matches the pack's `applies_to` globs, copy the
     pack's `Allowed patterns` summary into `architecture_intent`.
   - Otherwise leave `architecture_intent` empty (out-of-scope task).

The exact YAML shape to emit on each task is:

```yaml
- id: <task-id>
  architecture_intent:
    framework: <framework-name>
    pack_path: kb/architecture-packs/<framework>.md
    applies: <true|false>
    patterns_to_follow: [<list of allowed-pattern names from the pack>]
    patterns_to_avoid: [<list of forbidden-pattern names from the pack>]
```

**Verification:**
```bash
test -f skills/plan/SKILL.md && \
  grep -q "## Populate architecture_intent" skills/plan/SKILL.md && \
  grep -q "architecture_intent:" skills/plan/SKILL.md && \
  grep -q "patterns_to_follow:" skills/plan/SKILL.md && \
  grep -q "patterns_to_avoid:" skills/plan/SKILL.md && \
  wc -l skills/plan/SKILL.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0.

**Commit:** `feat(skills/plan): populate architecture_intent from kb/architecture-packs/<framework>.md`

---

## Task 4.8 — Extend reviewer rubric with `architecture_fit` dimension

**Files:** modify `skills/verify/rubric.md`

Add a new reviewer-check dimension `architecture_fit` to the rubric. The dimension
must:

1. Read `architecture_intent` from the task being verified.
2. If `architecture_intent.applies` is `true`:
   - Walk the changed files (use `git diff --name-only <prev-commit>..HEAD` from
     within the worktree).
   - For each file, check it against the `patterns_to_avoid` list using grep.
   - Emit one of: `PASS` (no avoid-patterns triggered), `CHANGES` (one or more
     triggered, soft-reject), `FAIL` (only when contract declares an extension path
     that explicitly bypasses the rule).
3. If `architecture_intent.applies` is `false` (no pack for the framework, or task
   scope does not match pack), emit `N/A` and skip the dimension.

The dimension's emit shape is a row in the rubric output table:

```
| architecture_fit | PASS | no avoid-patterns triggered in changed files |
```

The dimension ordering must be: completeness, correctness, architecture_fit, security, performance, style. (architecture_fit comes third per the spec's "boundary before surface" rule.)

**Verification:**
```bash
test -f skills/verify/rubric.md && \
  grep -q "^### architecture_fit$" skills/verify/rubric.md && \
  grep -q "architecture_intent" skills/verify/rubric.md && \
  grep -q "patterns_to_avoid" skills/verify/rubric.md && \
  wc -l skills/verify/rubric.md | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0.

**Commit:** `feat(skills/verify): rubric adds architecture_fit dimension reading from architecture_intent`

---

## Task 4.9 — Extend `pretool-memory-check.sh` to consult `skills/taste/`

**Files:** modify `.claude/hooks/pretool-memory-check.sh`

Add a new hook stage (call it `taste_check`) that runs before the existing
`memory_check` stage. The new stage must:

1. Detect the framework from the file being edited. Heuristic: match the file path
   against each `skills/taste/<framework>/SKILL.md`'s `## When to load` globs (parse
   them at hook-init time, not per-call — cache in a bash associative array at the
   top of the hook).
2. If a matching taste skill is found, read its `## Boundary checks` section and
   grep the proposed edit content (from `$CLAUDE_TOOL_INPUT`) against each rule.
3. If a rule matches, emit a soft-warn to stderr in the same format as the existing
   memory-check warnings:
   ```
   [taste:<framework>] soft-warn: rule "<rule-id>" matched at <file>:<line>
     see skills/taste/<framework>/SKILL.md for context
   ```
4. The hook MUST NOT block the edit (taste is advisory). Exit code remains 0.
5. The hook MUST remain idempotent (no state writes from this stage — taste is
   read-only).

**Verification:**
```bash
test -f .claude/hooks/pretool-memory-check.sh && \
  grep -q "taste_check" .claude/hooks/pretool-memory-check.sh && \
  grep -q 'skills/taste/' .claude/hooks/pretool-memory-check.sh && \
  grep -q "## Boundary checks" .claude/hooks/pretool-memory-check.sh && \
  bash -n .claude/hooks/pretool-memory-check.sh && \
  wc -l .claude/hooks/pretool-memory-check.sh | awk '{exit ($1 > 300 ? 1 : 0)}'
```
Expected: exit 0. The `bash -n` check confirms syntax validity (no parse errors).

**Commit:** `feat(hooks): pretool-memory-check.sh adds taste_check stage consulting skills/taste/<framework>`

---

## Task 4.10 — Author `tools/test_architecture_pack.sh` (AC-5 fixture)

**Files:** create `tools/test_architecture_pack.sh`

Author the architecture-pack smoke test. The script must:

1. Set up a temporary working directory under `/tmp/nav-test-architecture-pack-$$`.
2. Copy the 4 packs (`kb/architecture-packs/{react,nextjs,langchain,python}.md`) into
   `$WORKDIR/kb/architecture-packs/`.
3. Copy the 4 taste skills (`skills/taste/{react,nextjs,langchain,python}/SKILL.md`)
   into `$WORKDIR/skills/taste/<fw>/SKILL.md`.
4. Copy the 2 modified framework files (`skills/plan/SKILL.md`, `skills/verify/rubric.md`)
   into `$WORKDIR/skills/`.
5. Define a helper `assert_dimension` that invokes the `architecture_fit` dimension on
   a fake task and asserts the emit value.

Three fixture scenarios (each in a separate function `scenario_<n>`):

- **scenario_god_component** — fabricate a file with a 250-LOC React component using 5
  `useState` hooks. Expect `architecture_fit: CHANGES`. The test fails if the
  dimension emits `PASS` or `N/A`.

- **scenario_personas_json** — fabricate a `personas.json` file with the anti-pattern
  `{"personas": {"admin": {"can": ["everything"]}}}`. Expect `architecture_fit:
  CHANGES` for the python framework (mass-assignment-of-permission is a forbidden
  pattern). Test fails if `PASS`.

- **scenario_clean_react_component** — fabricate a 50-LOC React component that uses
  props + 1 useState + a typed `interface Props`. Expect `architecture_fit: PASS`.

The script must exit 0 only if all three scenarios pass their expectations.

**Verification:**
```bash
chmod +x tools/test_architecture_pack.sh && \
  bash tools/test_architecture_pack.sh
```
Expected: exit 0, prints `PASS scenario_god_component`, `PASS scenario_personas_json`, `PASS scenario_clean_react_component`, then `ALL PASS`. Test fails (exit 1) if any emit mismatches.

**Commit:** `test(tools): test_architecture_pack.sh — AC-5 fixtures for god-component, personas.json, clean component`

---

## Self-review checklist (Phase 4 only)

- [ ] Four `kb/architecture-packs/<framework>.md` files exist, each ≤ 300 LOC, each with header / boundary signals / allowed / forbidden / decision prompts / reviewer rubric sections.
- [ ] Four `skills/taste/<framework>/SKILL.md` files exist, each conformant to the agentskills.io manifest from Slice 2, each with `## When to load` / `## Boundary checks` / `## Out of scope` sections.
- [ ] `/plan` SKILL has the new `## Populate architecture_intent` section with the YAML shape emitted per task.
- [ ] `/verify` rubric has `architecture_fit` as the 3rd dimension, reading from `architecture_intent`.
- [ ] `.claude/hooks/pretool-memory-check.sh` runs `taste_check` before `memory_check`, grepping `CLAUDE_TOOL_INPUT` against each loaded taste skill's `## Boundary checks`.
- [ ] `tools/test_architecture_pack.sh` exists, is executable, and passes all three fixtures (AC-5).
- [ ] All ten tasks end in a commit; no commit spans two tasks.
- [ ] All `wc -l` guards pass (R-001: no file > 300 LOC).
- [ ] Every skill/pack file has its `covers_criteria: AC-5` annotation in the matching `tracking.md` row.
