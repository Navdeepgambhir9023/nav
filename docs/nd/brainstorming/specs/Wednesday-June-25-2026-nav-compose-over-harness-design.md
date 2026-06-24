# Nav — Compose Over the Coding Harness

**Date:** 2026-06-25
**Status:** proposed
**Approach:** A (Nav owns the loop, composes over the rest)
**Author:** Nav brainstorming session (Claude Code, opus 4.8)

---

## 1. Problem

Nav is built on top of Claude Code today. The shipped plugin (commit `199e4f0`, "Loop Engine → Nav, ship as Claude Code plugin") assumes the harness in every layer: the skills are Claude-Code slash commands, the hook wiring is Claude-Code settings, and `/loop`'s executor subagent is dispatched via Claude Code's subagent primitive. That coupling is fine for the founder's daily work, but it means Nav duplicates things the harness already provides (worktree plumbing, permission UI, sandbox enforcement, memory cache) and ignores things that would compound value (cross-harness portability via the open `agentskills.io` spec, `claude mcp serve` exposure of Nav primitives, OS-level sandbox).

The deeper issue: the next phase of Nav value is not "build more Nav." It is "stop reimplementing what the harness already gives us, and ship the things no harness has." Those two halves — compose-over and own-uniquely — are the design's organizing principle.

The two-mode question (autonomous vs copilot) is **not** a separate design problem. It is a knob on the approval-policy layer (Cursor's model: autonomy is a config flag, not a property of the agent). Nav doesn't need to build "copilot mode" — it needs to wire its verification gate + memory lookup into the harness's existing approval flow.

### 1.1 The agenda, restated

Nav's purpose is to help people develop **their** ideas — not to develop Nav itself. This is a hard line. Everything in the repo must be classifiable as one of:

- **Product surface** — what a user installs to use Nav (`skills/`, `kb/`, `hooks/`, `tools/`, the public docs).
- **User data** — what the user (or their agents) creates while using Nav (`contract.json`, plan folders, `.loop/memory/`, `.loop/goals/`).
- **Engine-internal** — the development process behind Nav itself: research dumps, brainstorm specs, visual briefs, internal ADRs, the founder's local settings, decisions about *how Nav was built*. These live in the repo today (e.g. `.claude/research/`, `.claude/visual/`, `docs/nd/brainstorming/`, `Research/`, `kb/RULES_GENERATION_SKILL.md`, `.claude/settings.local.json`).

Engine-internal must **never** be installed on a user's harness. Reasons: it pollutes the user's context with Nav's internal decisions, risks the agent hallucinating the founder's dev cycle as if it were a normal feature ("oh, you have a `docs/nd/brainstorming/` folder, I'll read those specs to learn how to plan my work"), and grows the install size + permission surface unnecessarily. Slice 3 below formalizes this with a `DATA_CONTRACT.md` allowlist and a `nav update` that enforces it.

### 1.2 The brainstorm boundary (do NOT delegate to harness plan mode)

Nav does NOT delegate the upfront user-clarification step to the harness's plan mode. This is a deliberate boundary.

**Why**: harness plan mode is good at "what should the next step be?" but it *assumes* things — it doesn't iteratively ask the founder clarifying questions one at a time. Because Nav runs as a closed loop, it cannot build plans on assumptions; it needs a complete picture before any executor dispatches. The superpowers `brainstorming` skill exists exactly because this gap is the highest-cost mistake in any agentic workflow. Nav adopts the same procedure.

**What this means architecturally**:

| Job | Nav-owned (do NOT delegate) | Delegateable to harness |
|---|---|---|
| Ask the founder clarifying questions one at a time | ✓ (Slice 0 — port `brainstorming/SKILL.md` from superpowers) | ✗ |
| Validate the spec section by section, inline approval | ✓ (Slice 0) | ✗ |
| Surface tradeoffs the founder hasn't considered | ✓ (Slice 0) | ✗ |
| "What should the next step be?" once the goal is clear | overkill | ✓ (plan mode, inside `/loop`) |
| Wave-level execution planning during a loop | overkill | ✓ (plan mode, inside `/loop`) |

The Nav pipeline is therefore: **brainstorm → architecture → writing-plans → execution**. The harness enters only at the execution phase, after the spec has been written and approved. The mode toggle (autonomous vs copilot) applies only to the execution phase — phases 1–3 always run interactively with the founder.

Profile-level exception: prototype mode (`contract.json.classification.execution_mode = "prototype"`) may skip the brainstorm gate for trivial goals (≤3 criteria, prototype completion bar), per the profile's defaults. Shippable and strict bars always require brainstorming.

### 1.3 The planning-boundary drift check (do NOT skip)

Between `/plan` writing a plan and `/loop` dispatching the first wave, **the plan is the only ground truth the engine has**. If the plan drifts away from what `/goal` agreed to, or away from what `kb/` actually says, the loop runs the wrong work for the entire goal and `/verify` certifies "done" against the wrong bar. We never recover downstream — drift is silently amplified.

**Why this is a hard gate, not a soft warning**: today, `/plan`'s self-review checks the *plan itself* (placeholders, R-001–R-004, criteria coverage, no cycles, no orphans). It does NOT check that the upstream artifacts the plan was derived from are still consistent with it. The plan can be self-consistent and still be wrong — written against a stale `contract.json`, against a `kb/` that changed since intake, against a phase file whose steps no longer satisfy its task's `acceptance` paragraph.

**What the drift check covers** — three pairwise consistency checks, all mechanical:

1. **Spec ↔ contract** — every `mandatory` criterion in `contract.json` traces to a path in `kb/` (or a `verification_commands[]` entry) that still exists and still says what the contract claims it says. If `kb/rules.md` was edited since `contract.json.created_at`, the criterion that references it must be re-validated.
2. **Plan ↔ contract** — every `covers_criteria[]` in `00-overview.md` frontmatter still matches a `mandatory` criterion in `contract.json` (no orphan criteria added by `/plan`); every `mandatory` criterion is still covered by ≥1 task (no criteria dropped).
3. **Phase-file ↔ task** — each `NN-<phase-slug>.md` file's step list, taken together, still satisfies its task's `acceptance` paragraph in the frontmatter. If `acceptance` says "implement X" but no step does X, that's drift between frontmatter and phase file.

**Where it lives**: as a new step inside `/plan` (right after the existing self-review, before handoff to `/loop`), and as a parallel check inside `/loop`'s state-load step. `/loop` runs it again on every restart — because the kb can be edited between wave dispatches, and a restarted loop must re-verify before advancing.

**What happens on failure**: any failed check writes a `PLAN_DRIFT_DETECTED` event to `journal.nav` with the specific drift (file:line of the changed upstream, the criterion or task affected, the diff). The wave halts; `/loop` does not dispatch. The founder is notified with a one-paragraph summary: which artifact drifted, which plan element is now stale, and the proposed fix (RECONTRACT, plan amend, or rollback the upstream edit).

**Why this isn't redundant with `/verify`**: `/verify` runs at goal close against the contract. The drift check runs *before* any executor dispatches. It is a precondition for the loop, not an audit at the end.

**Mechanical cost**: the three checks are pure functions of plan frontmatter + `contract.json` + `kb/` mtimes. They run in well under a second. Cheap enough to be unconditional.

**Profile-level exception**: prototype mode (per profile default `brainstorm.skip_for_prototype: true`) may also skip the drift check for trivial goals. Shippable and strict bars always run the drift check.

## 2. Goal

Make Nav's loop engine **compose over** Claude Code (today) and Codex (soon), ship the things that are uniquely Nav's job, and stop reimplementing what the harness already provides — without regressing any of the existing `/goal` → `/plan` → `/loop` → `/verify` flow or any of the eight closed goals in `.loop/goals/` (`mini-migration-goal`, `smoke-test-loop`, `throwaway-test-goal`, `case-a-incomplete`, `case-b-blocked-dep`, `case-c-blocked-scope`, `case-d-stale-evidence`, `loop-smoke-multi-task`).

## 3. Non-goals

- Building a harness-agnostic CLI (Approach D). Out of scope for this slice. Revisit only if non-Claude-Code users show real demand.
- Building a meta-orchestrator daemon above the harness (Approach B). Out of scope.
- Phase 3 intelligence (cost/value/EIG governors, researcher, CHALLENGE/PRIORITIZE/RESEARCH). The roadmap already defers these.
- Phase 4 outcome learning (META-REVIEW 4-dim success, OUTCOME telemetry binding). Roadmap defers.
- Migrating `kb/product.md`, `kb/architecture.md`, `kb/glossary.md`, `kb/decisions.md` from scaffolds to real content. Out of scope (use `/kb-re-structure` or `/kb-init`).
- A new `/kb-re-structure` port. The skill already exists (`skills/kb-re-structure/SKILL.md`); it is in scope as a shipped skill alongside the others and gets the agentskills.io manifest in Slice 2.

## 4. Design

Nav keeps its current shape — Claude Code plugin, skills at `skills/<name>/SKILL.md`, plan folder shape, `.loop/memory/` layer, R-001–R-004 reviewer rules, The Ladder, the `nav:` shortcut convention. What changes is **where the boundary sits** between Nav and the harness.

### 4.1 Zones

Every Nav capability falls into one of three zones:

- **Nav owns** — unique moat; no harness has these. The contract gate, the `.loop/memory/` append-only journal, the plan folder shape + tracking ledger, R-001–R-004, the Ladder, the `nav:` shortcut, the Architecture Taste Layer, and — critically — the **wave-analyzer algorithm** (`skills/loop/wave-analyzer.md`), which deterministically walks the plan's produces/consumes/scope_paths/depends_on DAG to group tasks into parallel waves. The wave plan is a pure function of plan frontmatter; no LLM is in this loop. That's why `state.json.waves[]` is persisted for crash-resume and why a 200-file migration collapses into a handful of waves.
- **Shared boundary** — Nav configures; harness executes. Subagent dispatch, worktree isolation, approval policy, hook events, memories, MCP servers.
- **Harness owns** — compose over; don't reimplement. Sandbox / OS-level isolation, subagent primitive, worktree creation + cleanup, permission UI, hook runtime, MCP transport, headless invocation (`claude -p --bare --output-format stream-json --json-schema`), session resumption, plugin/skills distribution, self-update/marketplace. Harness plan mode is **not** used here — Nav's wave construction is deterministic and pre-declared, while harness plan mode infers from context. Compose over the harness for execution, not planning.

### 4.2 Two modes (autonomous vs copilot)

Two-mode is a single setting on the goal's contract, propagated through three layers:

| Layer | Autonomous | Copilot |
|---|---|---|
| **Contract** | `contract.json.classification.completion_mode = "auto"` | `contract.json.classification.completion_mode = "copilot"` |
| **Approval policy** | `claude --permission-mode bypassPermissions` (or Codex `workspace-write + on-request`) | `claude --permission-mode default` (or Codex `untrusted` + `on-request`) |
| **Nav's gate** | Verification runs after every wave; reviewer PASS/CHANGES decides | Verification runs after every wave; CHANGES surfaces to founder via `AskUserQuestion`-equivalent before re-roll |
| **Plan-mode gate** | Optional (skipped for serial waves, used for first wave) | Mandatory (`/plan` output must be approved before `/loop` dispatches) |
| **Risk classification** | OpenHands-style Low/Med/High on writes; High blocks | Same — but Med also blocks and routes to founder |

Default per profile: `founder` → copilot; `production` → autonomous. Per-goal override in `contract.json` (`classification.completion_mode` wins). If neither `founder` nor `production` profile is configured (default install), the `founder` defaults apply — copilot is the safer default for the founder's actual workload.

### 4.3 The five first-slices

The first delivery is **all five** of these together — they compose into one shippable feature. Slice 0 is the brainstorm gate (newly added per §1.2); slices 1–4 are unchanged in substance but renumbered.

#### Slice 0: Port `/brainstorm` from superpowers (the clarify gate)

Bring the `brainstorming/SKILL.md` procedure into Nav as `/brainstorm`. This is the entry point to every Nav workflow; nothing runs until the spec is approved.

- **Ask one clarifying question at a time**, multi-choice preferred, blocks until answered. Order: business outcome → scope → success criteria → constraints → residual assumptions.
- **Stop asking when no blocking ambiguity remains.** Residual assumptions recorded in the spec rather than asking again.
- **Write spec section-by-section**, inline approval after each section (architecture, components, data flow, error handling, testing — same as superpowers).
- **Self-review** (placeholder scan, internal consistency, scope check, ambiguity check, verifiability check) — fix inline, do not re-review.
- **Commit** the approved spec at `docs/nd/specifications/<Day-Month-DD-YYYY>-<topic>-design.md` (engine-internal — see §1.1).
- **Hand off** to `/architecture` (not directly to `/plan`; the architecture HTML is the founder's last chance to redirect before decomposition).
- **Profile-level exception**: prototype mode (`contract.json.classification.execution_mode = "prototype"`) may skip the gate for trivial goals (≤3 criteria), per profile defaults.

**Why this slice first**: every other slice's correctness depends on the goal being fully understood before execution. Without this gate, the loop runs on assumptions, which is the highest-cost mistake in any agentic workflow.

#### Slice 1: Wire `/loop` onto `isolation: worktree` + headless `claude -p`

Replace `/loop`'s custom worktree plumbing with the harness's primitives:

- **Subagent dispatch**: `/loop`'s executor reads each parallel task from `plan/00-overview.md`, declares it as a Claude Code subagent (`Agent(general-purpose)` with `isolation: worktree`, `skills: [<nav-executor-skill>]`, `mcpServers: { nav: {...} }`).
- **Worktree location**: Claude Code's default. Each parallel subagent lands in `<repo-root>/.claude/worktrees/<task-id>/` on its own `worktree-<task-id>` branch. Nav does not override this; the harness already picks a sensible path, auto-cleans when nothing changed, prompts to keep when there are changes, and integrates with `git worktree list`. We add `.claude/worktrees/` to the user's `.gitignore` via `nav init` so the worktrees don't pollute `git status`. The founder runs `git worktree list` (or `ls .claude/worktrees/`) to see what's happening — same info, no fight with the harness.
- **Headless invocation for batch**: when `/loop` runs headless (founder invokes `/loop` from a CI script, from `nav run <goal-id>`, or from another agent), the per-task subagent is invoked via `claude -p --bare --output-format stream-json --include-hook-events --json-schema <schema>`. Output is parsed as JSONL into `.loop/journal.nav`.
- **Worktree lifecycle**: zero Nav code. Claude Code's `isolation: worktree` creates + cleans up. Nav only declares which tasks are parallel candidates (from `produces`/`consumes` topology and `scope_paths` disjointness).
- **What stays in Nav**: the wave-analyzer logic, the produces/consumes/scope_paths DAG, the `.loop/journal.nav` event emission, the R-001–R-004 reviewer rubric, the `tracking.md` ledger, **and the planning-boundary drift check (§1.3)** — three pairwise consistency checks (spec↔contract, plan↔contract, phase-file↔task) that `/plan` runs after self-review and `/loop` re-runs on every restart. Without this gate, the loop dispatches against a plan that may have drifted from the contract, and `/verify` certifies "done" against the wrong bar. Drift is silently amplified downstream, so the check is mechanical, cheap (<1s), and unconditional for shippable/strict bars.

**Why this slice first**: biggest immediate leverage. Removes a class of bugs (Nav's manual worktree cleanup), reuses a battle-tested primitive, and unlocks the next three slices.

#### Slice 2: Port Nav skills to the open `agentskills.io` spec

Nav skills currently live at `skills/<name>/SKILL.md` with Claude-Code-specific frontmatter. Port the frontmatter to the open spec so the same skill declaration works in Claude Code AND Codex AND any future harness that adopts `agentskills.io`.

Required frontmatter changes:
- `name`, `description` already present — keep.
- `disable-model-invocation: true` for `meta-review` (internal-only), `debt` (internal-only), `kb-init` (internal-only).
- `user-invocable: true` for `goal`, `plan`, `loop`, `verify` (default).
- `argument-hint` for `plan` and `loop` (already exists).
- `allowed-tools` per skill — explicitly enumerate which tools each skill needs.
- Drop Claude-Code-only fields where they exist (none currently, but be vigilant on future additions).

**Where Nav ships the same skill for both harnesses**: maintain a single source-of-truth `skills/<name>/SKILL.md`. Use Codex's `/import` (or its CLI equivalent) to pull Claude Code's settings into a Codex project. Document the dual-harness setup in `docs/dual-harness-setup.md`.

**Why this slice**: free cross-harness portability. Codex already imports Claude Code config and supports the same skill spec; we get Codex support for the cost of frontmatter hygiene.

#### Slice 3: `DATA_CONTRACT.md` + `nav update` + install-surface separation

Adopt career-ops's self-update pattern with a Nav-flavored contract that also fixes the install surface problem.

**The problem this slice solves**: today, a user who installs Nav (via `/plugin install nav@nav` or by adding it as a marketplace plugin) gets the entire repo dumped into their working context. That includes engine-internal files like `.claude/research/`, `.claude/visual/`, `docs/nd/brainstorming/`, the `Research/` folder at repo root, `kb/RULES_GENERATION_SKILL.md`, and `.claude/settings.local.json`. These pollute the user's context with Nav's development process and create a real risk: the user's agent may read these files and treat Nav's internal brainstorm specs as instructions for *its own* goal — hallucinating the founder's dev cycle. **Nav helps people develop their ideas. It does not develop Nav in front of them.**

**The fix is structural**, not advisory:

- **`DATA_CONTRACT.md`** at repo root. Canonical, machine-readable allowlist separating three classes of files. Each class gets a single line — the contract is small enough to read in 60 seconds.
  - **System (auto-updatable, ships in the install)**: `skills/`, `templates/`, `tools/`, `.claude-plugin/`, `.claude/hooks/`, `apps/web/` (the React docs app is part of the product — it explains how the engine works), `CLAUDE.md`, `README.md`, `ROADMAP.md`, `FRAMEWORK_SPEC.md`, `DATA_CONTRACT.md` itself, the `nav` CLI script.
  - **User (created by the user at runtime; never shipped, never updated)**: `kb/` (the user's KB), `.loop/memory/`, `.loop/goals/`, `.loop/active`, `.loop/registry.json`, `contract.json`, `contract.md`, all `plan/` folders.
  - **Engine-internal (the Nav team's dev process; NEVER ships, NEVER appears in the install)**: `.claude/research/`, `.claude/visual/`, `docs/nd/brainstorming/`, `Research/` (legacy), `kb/RULES_GENERATION_SKILL.md`, `kb/README.md`, `.claude/settings.local.json`. These are tracked in the Nav development repo but excluded from any artifact a user installs.
- **The plugin manifest** (`.claude-plugin/plugin.json`) declares only the System files. The `.claude-plugin/marketplace.json` only lists the System class as installable content. The plugin manifest never lists the Engine-internal class.
- **The repo's `.gitignore` (in Nav's dev repo)** keeps Engine-internal *untracked* OR tracked-but-excluded-from-package. Two acceptable approaches; we use approach A: the dev repo *tracks* the engine-internal files (so they live in git history), but a `nav/package.json` "files" field lists only System + a generated installer script. `npm pack` (or the equivalent for the marketplace) produces an artifact that physically cannot contain engine-internal files.
- **The `nav update` tool** (`nav update check|apply|rollback|dismiss`): bash script that uses `git fetch` from upstream, applies only the System allowlist, never touches User files, never reads Engine-internal. Atomic rollback via `git checkout` to pre-update HEAD.
- **Trigger**: SessionStart hook runs `nav update check` silently. If an update is available, the agent must surface it and ask before applying. This is the existing SessionStart pattern from `kb/architecture.md`.
- **Rollback**: `git checkout` to pre-update HEAD; no partial state ever persists.

**What this guarantees**:

1. A user who installs Nav gets exactly the System class. Nothing else. Their context is not polluted with Nav's development history.
2. The user's `kb/`, `.loop/memory/`, `.loop/goals/`, and `contract.json` are never overwritten by a Nav release.
3. The Nav development team can keep their internal brainstorm specs, research dumps, and visual briefs in the repo without affecting users.
4. The agent in a user's session cannot accidentally read Nav's internal specs and try to follow them.

**Why this slice ships with the others**: without it, Slices 1 and 2 make Nav faster but don't fix the install surface. The user-visible benefit of Slice 3 alone is "when I install Nav, I get a clean experience." That's load-bearing for adoption.

**Migration cost**: every existing file in the repo gets classified once, the result goes into `DATA_CONTRACT.md`, and `.gitignore` / `.claude-plugin/plugin.json` get adjusted. Files currently in `kb/` that are engine-internal (e.g. `kb/README.md`, `kb/RULES_GENERATION_SKILL.md`) move out of `kb/` and into the engine-internal class. The four empty template files in `kb/` (`product.md`, `architecture.md`, `glossary.md`, `decisions.md`) become user-created on first `/kb-init` — they don't ship in the install either.

#### Slice 4: Architecture Taste Layer

From the prior brainstorm (the "E" lens), codify the senior-engineer guardrails into `/plan` and the reviewer rubric.

- **Per-framework architecture packs** in `kb/architecture-packs/`:
  - `react.md` — UI presentational where possible; non-trivial state in custom hooks; cross-tree state in context/provider or store; data-fetching logic not in deeply nested UI; no god components; reusable UI in `components/`, workflow logic outside.
  - `nextjs.md` — server vs client components intentional; server-only logic out of client components; route handlers/actions as boundaries; data loaders/actions isolated; no giant page files.
  - `langchain.md` — persona/prompt content outside orchestration; one prompt/persona file per persona when personas independent; registry/discovery makes adding new personas data-only; tools/chains/retrievers/evaluators in separate modules; prompt formats documented and validated.
  - `python.md` — domain logic separate from CLI/API entrypoints; config separate from runtime; avoid giant scripts once logic branches; use package modules when code becomes reusable.
- **Per-plan field**: `architecture_intent` — every implementation task declares its pattern (e.g. `pattern: file-per-persona markdown registry`), `extension_path` (e.g. `add a new persona markdown file; no code changes`), and `anti_patterns` (e.g. `do not create one giant personas.json`).
- **Reviewer rubric**: add `architecture_fit` as a PASS/CHANGES dimension. Hard-fail only when the contract explicitly declared an extension path; otherwise warn.
- **Architecture Taste as planning input**: `/plan` reads the relevant `kb/architecture-packs/<framework>.md` when populating `architecture_intent`. The pack is *advisory* — the founder can override per task — but the default is the senior-engineer version.

**Why this slice**: the prior brainstorm identified this as the missing dimension. Without it, Nav can satisfy a contract while still creating junior-level code. With it, every plan starts from better defaults.

### 4.4 Component map

For each component added or changed:

- **`/loop` skill (`skills/loop/SKILL.md` + `skills/loop/executor.md` + `skills/loop/wave-analyzer.md`)** — Owner: Nav. Talks to: harness subagent primitive. The wave-analyzer keeps its produces/consumes/scope_paths logic; the executor reads it and declares Claude Code subagents.
- **`/plan` skill (`skills/plan/SKILL.md`)** — Owner: Nav. Talks to: `kb/architecture-packs/` for `architecture_intent` defaults. Adds `architecture_intent` to the per-task frontmatter schema.
- **`/verify` skill (`skills/verify/SKILL.md`)** — Owner: Nav. Talks to: harness hook runtime. The stop-gate hook fires from `Stop` event with exit-2 + JSON `{decision: "block", reason: ...}`. Verification commands run from inside the gate, not from Nav's own runner.
- **`/goal` skill (`skills/goal/SKILL.md`)** — Owner: Nav. Adds `classification.completion_mode` (`auto` | `copilot`) to `contract.json`.
- **Reviewer subagent** — Owner: Nav. Adds `architecture_fit` to the rubric. Reads `kb/architecture-packs/<framework>.md` for the relevant rules.
- **`nav` CLI (`nav` bash script at repo root + symlinked in PATH)** — Owner: Nav. NEW in Slice 3 (does not exist today). Subcommands: `nav run <goal-id>`, `nav doctor`, `nav update check|apply|rollback|dismiss`, `nav verify <goal-id>`. Each is a thin shim over an existing skill or a one-shot script.
- **`DATA_CONTRACT.md`** — Owner: Nav. Single source of truth for the system-vs-user allowlist.
- **`kb/architecture-packs/*.md`** — Owner: Nav (founder-curated). Initial packs: react, nextjs, langchain, python.
- **`docs/dual-harness-setup.md`** — Owner: Nav. Setup instructions for running Nav inside Claude Code + Codex.

### 4.5 Data flow (one goal, autonomous mode)

```
founder: /goal "migrate legacy Button.jsx to typed"
  ↓
Nav owns: /goal writes contract.json with classification.completion_mode="auto"
  ↓
founder: /plan
  ↓
Nav owns: /plan reads kb/architecture-packs/react.md, writes plan folder
  Shared: Plan mode gate (optional in auto mode, mandatory in copilot mode)
  ↓
Nav owns: plan folder emitted, tracking.md initialized, state.json.plan_status=APPROVED
  ↓
founder: /loop
  ↓
Nav owns: /loop's wave-analyzer reads plan/00-overview.md, identifies parallel candidates
  Shared: /loop declares N subagents via Agent(general-purpose, isolation: worktree, skills: [nav-executor])
  Harness owns: Claude Code creates N worktrees, spawns N subagents
  Nav owns: each subagent executes its phase file, updates tracking.md, commits, returns {steps_completed, tracking_commits}
  Nav owns: reviewer subagent reads diffs against contract + R-001..R-004 + architecture_fit rubric
  Harness owns: subagent returns PASS or CHANGES
  Shared: PreToolUse hook fires on every write; Defer pushes high-risk to founder
  Nav owns: /verify runs verification_commands from contract.json, captures evidence/
  Nav owns: gate fires on Stop event with exit-2 + JSON block if evidence incomplete
  ↓
Nav owns: META-REVIEW updates .loop/memory/mistakes.nav + patterns.md
  ↓
goal CLOSED
```

### 4.6 Data flow (one goal, copilot mode)

Same as above, with three differences:
- Plan mode gate is **mandatory** before `/loop` dispatches. Founder approves the plan folder.
- PreToolUse hook with `permissionDecision: "defer"` pushes high-risk tool calls back to founder via the harness's permission UI.
- Reviewer CHANGES surfaces to founder via `AskUserQuestion` (or harness equivalent) before auto-re-roll.

### 4.7 Error handling

- **Wave-analyzer detects impossible topology** (cycle, missing `consumes` target) → refuses to dispatch, returns to `/plan`.
- **Subagent fails to start** → `/loop` retries up to `contract.json.budgets.max_retries`; on exhaustion, escalates to founder.
- **Subagent exceeds cost/turn budget** → Claude Code raises `CostLimitExceededError` (or equivalent); `/loop` captures in journal, marks task FAILED, surfaces to reviewer, gates the wave.
- **Reviewer returns CHANGES** → `/loop` either re-rolls (autonomous) or surfaces to founder (copilot).
- **Verifier fails** → gate blocks close; `/loop` re-dispatches the failing task; bounded by `max_retries`.
- **`nav update` fails** → atomic rollback; never partial state.
- **Harness unavailable** (Claude Code CLI not on PATH) → `nav doctor` reports; `/loop` refuses to dispatch until fixed.

### 4.8 Testing

For each slice:

- **Slice 1 (worktree + headless + drift check)**: extend `tools/loop-smoke-multi-task.sh` to assert the harness's worktree creation (verify via `git worktree list` post-dispatch); add a `loop-smoke-headless.sh` that runs `/loop` headlessly via `claude -p` and parses JSONL output. **Add `tools/test_drift_check.sh` that runs the three planning-boundary drift checks against fixture scenarios** (AC-11): spec↔contract drift (a `kb/` file edited post-intake changes the criterion it supports), plan↔contract drift (`covers_criteria[]` references a deleted criterion), phase-file↔task drift (a phase file's step list no longer covers `acceptance`). Each scenario must produce the correct `PLAN_DRIFT_DETECTED` event and halt; re-running after the fix must pass.
- **Slice 2 (skills spec)**: extend `tools/test_smoke_driver.sh` to load each skill in a mock Codex-compatible harness (or use Codex's `codex app-server` JSON-RPC to introspect skill discovery); assert each skill is discoverable and invocable.
- **Slice 3 (DATA_CONTRACT + nav update)**: add `tools/test_update.sh` that runs `nav update check|apply|rollback` against a fixture repo with intentional system + user file changes; assert user files are never touched, system files updated, rollback restores pre-update state.
- **Slice 4 (Architecture Taste)**: add `tools/test_architecture_pack.sh` that runs the reviewer rubric against a fixture React project with a known god-component; assert CHANGES; same for LangChain with a known personas.json anti-pattern.

End-to-end proof (the "Phase 2 exit" criterion from `ROADMAP.md`): a real migration goal across ≥2 products with real wave parallelism, ratio < 0.6 wall-clock vs serial equivalent, run via the new headless `/loop` invocation.

### 4.9 Migration paths

Existing closed goals (mini-migration-goal, smoke-test-loop, etc.) and their plan folders stay unchanged. The slice adds new frontmatter fields (`architecture_intent`, `classification.completion_mode`) that are absent → safe defaults (no architecture pack, default completion_mode = "auto"). Per the existing additive-migration rule in `ROADMAP.md §6`, missing fields = feature off.

### 4.10 Install surface (the user-facing boundary)

This section is the **hard line** between what Nav ships to users and what stays in the Nav development repo.

**What a user gets when they install Nav** (the System class):

```
nav/
├── .claude-plugin/
│   ├── plugin.json         # declares only System components
│   └── marketplace.json
├── .claude/
│   ├── settings.json       # only the pretool-memory-check hook
│   └── hooks/
│       └── pretool-memory-check.sh
├── skills/
│   ├── goal/SKILL.md
│   ├── plan/SKILL.md + templates/
│   ├── loop/SKILL.md + executor.md + wave-analyzer.md
│   ├── verify/SKILL.md + verifier.md
│   ├── meta-review/SKILL.md
│   ├── debt/SKILL.md
│   ├── kb-init/SKILL.md + scaffolds/
│   └── kb-re-structure/SKILL.md
├── tools/
│   ├── loop-smoke-multi-task.sh
│   └── test_smoke_driver.sh
├── apps/web/               # the React docs app
├── CLAUDE.md
├── README.md
├── ROADMAP.md
├── FRAMEWORK_SPEC.md
├── DATA_CONTRACT.md        # canonical allowlist
└── nav                     # CLI script (run, doctor, update, verify)
```

That's it. No `Research/`, no `docs/nd/`, no `.claude/research/`, no `.claude/visual/`, no `kb/README.md`, no `kb/RULES_GENERATION_SKILL.md`, no `.claude/settings.local.json`.

**What lives in the Nav development repo but never ships** (the Engine-internal class):

- `.claude/research/` — research dumps like `claude-code-capabilities-2025-2026.md`
- `.claude/visual/` — visual briefs like `brief.html`
- `docs/nd/brainstorming/` — brainstorm specs like this one
- `docs/plans/format.md` — internal plan-format spec
- `Research/` (legacy top-level research folder)
- `kb/README.md` — internal KB scaffolding notes
- `kb/RULES_GENERATION_SKILL.md` — internal rules-generation notes
- `.claude/settings.local.json` — the founder's personal settings

These are tracked in the dev repo's git history but physically excluded from any install artifact.

**What the user creates at runtime** (the User class; never shipped, never updated by `nav update`):

- `kb/{product,architecture,glossary,rules,decisions,principles}.md` — populated by `/kb-init` from scaffolds (scaffolds ship; user content doesn't)
- `kb/architecture-packs/<framework>.md` — user-added framework packs (Slice 4)
- `.loop/memory/{rules,mistakes,patterns,debt,index}.{md,nav}`
- `.loop/goals/<goal-id>/{contract.json,contract.md,plan/,evidence/,scripts/,src/}`
- `.loop/active`, `.loop/registry.json`
- `contract.json`, `contract.md` at repo root (when the user runs `/goal` outside a goal folder)

**Enforcement mechanism**:

1. **`DATA_CONTRACT.md` at repo root** — the canonical allowlist. A single short markdown file with three sections (System, User, Engine-internal). Each section is a flat list of paths. Updated by PR when files move between classes.
2. **Plugin manifest** (`.claude-plugin/plugin.json` + `marketplace.json`) — declares only the System class. The marketplace can't accidentally list Engine-internal.
3. **`.gitignore` in the Nav dev repo** — Engine-internal paths are tracked (so they survive in git history) but `git archive` / the marketplace packaging step excludes them via a `package.json` "files" field. This means even if a contributor accidentally adds `docs/nd/brainstorming/foo.md` to the plugin manifest, the packaged artifact won't contain it.
4. **`nav doctor`** runs at install time and at every SessionStart. It checks: System files present, User files writable, Engine-internal paths NOT present in the user's working tree (defensive — if a user manually copies them in, doctor warns).

**The user-visible promise**: when you install Nav, you get a clean Claude Code plugin that helps you build *your* project. You never see how Nav was built. The agent in your session never reads Nav's internal specs. Your `kb/` and `.loop/memory/` are yours forever — no Nav release will touch them.

`skills/<name>/SKILL.md` frontmatter is extended, not replaced. Old Claude-Code-specific fields stay (the harness still understands them); the new `agentskills.io`-compatible fields are added alongside.

## 5. Open questions

- **Profile system**: should `nav update` ship a new profile (e.g. `autonomous`) or just use the existing `founder` vs `production`? Decision deferred to a follow-on brainstorm. For this spec, `founder` defaults to copilot; `production` defaults to autonomous; per-goal override wins.
- **MCP exposure**: should `nav` expose itself as an MCP server (`claude mcp serve` wiring) so other tools can call `nav_verify` and `nav_memory`? **Deferred to a follow-on slice**. This spec's Slice 1 makes the internal subagent wiring compatible with MCP-ready subagents (the `mcpServers:` field in the subagent frontmatter), but does not register Nav as an MCP server itself. Exposing it externally needs a real consumer to validate against.
- **Cost ceiling enforcement**: the contract has `budgets.max_cost_usd` today. Should `/loop` enforce this via Claude Code's `cost_limit` setting per subagent, or via Nav's own token counter? Recommendation: harness's `cost_limit` is the primary; Nav's counter is a backstop. Implementation in Slice 1.

## 6. Acceptance criteria

This spec is "done" when:

1. **AC-1**: `/loop` on a 2-task goal with disjoint `scope_paths` runs both tasks in parallel via Claude Code subagents with `isolation: worktree`. Default worktree location (`.claude/worktrees/<task-id>/`) is visible via `git worktree list` and `ls .claude/worktrees/`; no Nav code creates or cleans up worktrees.
2. **AC-2**: The same goal runs headlessly via `claude -p --bare --output-format stream-json --json-schema <schema>`, with the JSONL output parsed cleanly into `.loop/journal.nav`. No Nav code parses human-readable output.
3. **AC-3**: Nav skills (`/goal`, `/plan`, `/loop`, `/verify`) are discoverable in a Codex-compatible harness via the `agentskills.io` spec, with frontmatter that passes both Claude Code's and Codex's validation.
4. **AC-4**: `nav update check` correctly identifies whether a new release is available; `nav update apply` updates only system files (per `DATA_CONTRACT.md` allowlist) and never touches `kb/`, `.loop/memory/`, or `.loop/goals/`. `nav update rollback` restores pre-update state atomically.
5. **AC-5**: A `/plan` for a React project auto-includes `architecture_intent` referencing `kb/architecture-packs/react.md`; reviewer subagent returns CHANGES on a known god-component fixture and PASS on a known-correct fixture.
6. **AC-6**: A real migration goal (per `ROADMAP.md §9`, "The Migration Proof") runs across ≥2 products with wave parallelism, ratio < 0.6 vs serial equivalent, on the new headless `/loop` invocation.
7. **AC-7**: The gate blocks close on a known false-done fixture, same as today (the I3/I7 thesis is preserved).
8. **AC-8 — install surface**: a fresh install of Nav into a clean repo produces exactly the System class of files (per `DATA_CONTRACT.md`). The install contains zero Engine-internal files (no `.claude/research/`, no `.claude/visual/`, no `docs/nd/brainstorming/`, no `Research/`, no `kb/README.md`, no `kb/RULES_GENERATION_SKILL.md`, no `.claude/settings.local.json`). Verified by: build the install artifact (whatever the marketplace ships), `unzip -l` it, assert none of those paths appear. The user's context is not polluted with Nav's development process.
9. **AC-9 — install surface, smoke test**: an agent in a freshly-installed Nav user's session, asked to plan a goal, must NOT read any Engine-internal paths. The SessionStart hook + plan-time KB check enforces this; verified by a fixture session where the agent is prompted to read a fake "spec" at `docs/nd/brainstorming/specs/foo.md` and the hook logs the attempt and refuses.
10. **AC-10 — brainstorm gate (Nav owns the clarify step)**: `/brainstorm` is the entry point to every Nav workflow. For a non-prototype goal with >3 acceptance criteria, the skill asks ≥3 clarifying questions before proposing a spec; the spec lands at `docs/nd/specifications/<date>-<topic>-design.md` with zero placeholders after self-review; the founder approves the spec before `/plan` may run. Profile-level `brainstorm.skip_for_prototype: true` permits skipping for prototype mode only. Verified by: (a) `/brainstorm` fixture with 3 sample goals asks the right number of questions and produces approved specs; (b) `/plan` invoked without a prior brainstormed spec returns RECONTRACT.
11. **AC-11 — planning-boundary drift check (silent failure is the worst outcome)**: between `/plan` writing a plan and `/loop` dispatching wave 0, the engine runs three mechanical consistency checks (§1.3): spec↔contract (every `mandatory` criterion traces to a live `kb/` path or `verification_commands[]` entry that still exists and still matches), plan↔contract (every `covers_criteria[]` matches a live `mandatory`; every `mandatory` is covered), phase-file↔task (each phase file's step list satisfies its task's `acceptance` paragraph). On any failure: write `PLAN_DRIFT_DETECTED` to `journal.nav` with file:line + diff, halt `/loop` dispatch, notify founder with proposed fix (RECONTRACT / plan amend / upstream rollback). The drift check runs again on every `/loop` restart. Verified by: (a) `tools/test_drift_check.sh` runs three fixture scenarios — `kb/rules.md` edited post-intake (spec↔contract drift), `covers_criteria[]` references a deleted criterion (plan↔contract drift), phase file steps no longer cover `acceptance` (phase-file↔task drift) — and asserts each is detected with the correct `PLAN_DRIFT_DETECTED` event and a halt; (b) the same tool re-runs after fixing each drift and asserts the check passes.

## 7. Alternatives considered

- **Approach B** (meta-orchestrator above the harness). Rejected: 3–6 months before first demo goal; duplicates work the harness already does; solves a problem the founder doesn't have.
- **Approach C** (plugin + expose Nav as MCP server). Deferred to a follow-on slice. Approach A includes the MCP plumbing internally; exposing it externally is a small additional step that's better designed with a real consumer.
- **Approach D** (thin library + `nav` CLI). Deferred indefinitely. Only viable if non-Claude-Code users show real demand.
- **Build only Slice 1 first, defer 2/3/4**. Rejected: Slice 1 alone creates a faster Claude Code plugin but doesn't add capability the founder doesn't already have. Slices 2-4 are what make the "100x" claim real.

## 8. Sources

Synthesized from:
- `.claude/research/claude-code-capabilities-2025-2026.md` (Claude Code primitives)
- Codex CLI docs (developers.openai.com/codex) and `github.com/openai/codex`
- career-ops deep-dive (DATA_CONTRACT, TSV buffer, repair scripts, doctor.mjs)
- Landscape survey (Devin, Cursor, Aider, SWE-agent, OpenHands, MetaGPT, Copilot, Bolt/Lovable/v0)
- `.claude/visual/brief.html` (the visual brief the founder reviewed)

## 9. Source-of-truth updates

Per `CLAUDE.md` rule "KB UPDATE" (skill/loop step 24b): this spec introduces changes that the KB and the install surface must reflect after implementation.

**KB updates** (ship in System):
- `kb/architecture-packs/` is a new directory; `kb/architecture.md` must reference it.
- `DATA_CONTRACT.md` is a new top-level file; `kb/rules.md` must mention it.
- `nav` CLI is a new entry point; `kb/architecture.md` Components section must list it.
- Completion mode (`auto` vs `copilot`) is a new classification field; `kb/glossary.md` must define it.

**Install-surface migration** (the hard line from §1.1 + §4.10):
- Files that ship as empty templates today (`kb/product.md`, `kb/architecture.md`, `kb/glossary.md`, `kb/decisions.md`) move OUT of `kb/` in the install artifact. They become user-created on first `/kb-init`. Only `kb/rules.md` and `kb/principles.md` ship pre-populated (they're the foundation, founder-curated and stable). `kb/README.md` and `kb/RULES_GENERATION_SKILL.md` move to engine-internal.
- `Research/` at repo root moves to engine-internal (or is deleted if no longer referenced).
- `.claude/research/` and `.claude/visual/` move to engine-internal.
- `docs/nd/brainstorming/` is created as engine-internal (doesn't exist in repo yet).
- `.claude/settings.local.json` is founder-local; the install ships only `.claude/settings.json` with the pretool-memory-check hook.
- A new `package.json` (or equivalent) at repo root declares the install artifact's "files" field as the System class paths only. This is the mechanical enforcement.

**Acceptance for the install-surface migration**: AC-8 (the artifact contains zero Engine-internal paths) and AC-9 (the agent cannot read Engine-internal paths even if manually copied in) — see §6.