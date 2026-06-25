# Phase Overview

51 commits across 5 phases. Each phase is independently shippable and revertable.

## Phase 0 — Port `/brainstorm` from superpowers

**Commits:** 4 (`2a746ee`, `4c021a7`, `9663457` + `2e6da99`, fix `eb23d29`)

Ported the superpowers brainstorm skill verbatim, then wired it into Nav. The brainstorm gate is the entry point to every Nav workflow — it forces explicit intent before any work begins.

**What shipped:**
- `skills/brainstorm/SKILL.md` — verbatim port with Nav-specific appendix
- `skills/brainstorm/templates/spec-scaffold.md` — per-section scaffold template
- `tools/test_brainstorm.sh` — structural conformance smoke (AC-10)
- Wiring in `CLAUDE.md` + `.claude-plugin/plugin.json`

**Key decision:** The upstream procedure was ported verbatim, not rewritten. Iterate after it runs, not before.

---

## Phase 1 — Wire `/loop` onto worktree + headless + drift check

**Commits:** 10

Replaced `/loop`'s custom worktree plumbing with Claude Code's `isolation: worktree` subagent primitive. Added headless `claude -p` invocation for batch mode. Added the planning-boundary drift check (spec↔contract / plan↔contract / phase-file↔task).

**What shipped:**
- `tools/drift_check.py` — three pairwise consistency checks
- `tools/_drift_helpers.py` — shared path resolution utilities
- `tests/tools/test_drift_check.py` — pytest suite (7 scenarios)
- `tools/test_drift_check.sh` — smoke runner (AC-11)
- `tools/loop-smoke-headless.sh` — headless JSONL parse smoke (AC-2)
- `tools/loop-smoke-multi-task.sh` — extended for worktree creation (AC-1)
- `scripts/loop_smoke.py` — updated for headless invocation
- `skills/loop/SKILL.md` — rewritten to use `isolation: worktree`
- `skills/plan/SKILL.md` — extended with drift-check step

**Key decision:** The harness's `isolation: worktree` is more reliable than custom plumbing. Headless `claude -p` enables smoke tests without spawning a full Claude Code session.

---

## Phase 2 — Port every skill to `agentskills.io`

**Commits:** 10

Added `agentskills.io`-compliant manifest to every skill. Moved Claude-Code-specific bits into a thin `_adapters/claude-code/` layer. This makes Nav Codex-compatible — any agentskills.io-compliant harness can load its skills.

**What shipped:**
- `kb/decisions.md` — ADR-005 documenting the agentskills.io decision + exact field shape
- `skills/_adapters/claude-code/README.md` — adapter contract for Claude-Code-specific primitives
- All 9 skills updated with agentskills.io manifest (name, description, license, compatibility, metadata, tags, entrypoints, allowed-tools)
- `tools/test_smoke_driver.sh` — mock Codex-compatible loader asserting discovery + invocation (AC-3)

**Key decision:** The manifest accepts two shapes (flat top-level vs `metadata`-nested) to handle both the spec's prescription and existing practice.

---

## Phase 3 — `DATA_CONTRACT.md` + `nav` CLI + install-surface separation

**Commits:** 10

Authored the three-class file allowlist. Built the `nav` CLI. Physically separated Engine-internal paths so a fresh install is < 200 KB and the agent never sees how Nav was built.

**What shipped:**
- `DATA_CONTRACT.md` — 205 files classified into System / User / Engine-internal
- `bin/nav` — CLI dispatcher (`run | doctor | update | verify`)
- `bin/nav-update` — TSV-backed repair script (career-ops pattern)
- `bin/nav-doctor` — install check + drift detection
- `.claude-plugin/plugin.json` — tightened to declare only shipped skills
- `tools/test_install_surface.sh` — AC-8 smoke (zero Engine-internal leaks)
- `tools/test_install_smoke.sh` — AC-9 smoke (agent refuses Engine-internal)

**Key decision:** Engine-internal paths are excluded from the install artifact entirely, not just hidden. The AC-9 smoke proves the agent refuses even if content is manually copied in.

---

## Phase 4 — Architecture Taste Layer

**Commits:** 17 (including post-review fixes)

Added framework-specific guardrails in two coordinated halves: planning-time packs read by `/plan`, runtime guardrails consulted by the PreToolUse hook.

**What shipped:**
- `kb/architecture-packs/{react,nextjs,langchain,python}.md` — boundary signals, allowed/forbidden patterns, decision prompts
- `skills/taste/{react,nextjs,langchain,python}/SKILL.md` — runtime guardrails with `## When to load` globs + `## Boundary checks`
- `skills/plan/SKILL.md` — extended with `## Populate architecture_intent`
- `skills/verify/rubric.md` — new reviewer dimension `architecture_fit` as 3rd (after completeness, correctness)
- `.claude/hooks/pretool-memory-check.sh` — new `taste_check` stage before `memory_check`
- `tools/test_architecture_pack.sh` — AC-5 smoke (3 fixtures: god-component → CHANGES, personas_json → CHANGES, clean_component → PASS)

**Key decision:** The Taste Layer is advisory (soft-warn only). The PreToolUse hook never blocks — it surfaces boundary violations for the agent to acknowledge or override.

---

## Post-review fixes

Five additional commits after the whole-branch review identified 7 findings:

1. **`7811529`** — `test_smoke_driver.sh` skips `skills/taste/` (taste is runtime guardrail, not discoverable skill)
2. **`fb6af7c`** — canonical journal event enum in `skills/loop/SKILL.md`
3. **`7b240ce`** — `loop-smoke-headless.sh` synthetic JSONL aligned with canonical enum
4. **`5770d64`** — python mass-assignment rule #9 added to `skills/taste/python/SKILL.md`
5. **`a83c0fe`** — bridge regex removed from `test_architecture_pack.sh` helper (taste skill now encodes the rule)
