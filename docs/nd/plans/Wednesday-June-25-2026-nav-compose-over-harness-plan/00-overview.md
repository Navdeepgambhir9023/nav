# Nav — Compose Over the Harness Implementation Plan Overview

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Follow the phase files in sequentially numbered order. Check steps off in [tracking.md](./tracking.md) as you complete them.

**Goal:** Refactor Nav from "reimplement the harness" to "compose over the harness" by shipping five coordinated slices together — the brainstorm gate (Slice 0), the worktree + headless + drift-check rewrite of `/loop` (Slice 1), the agentskills.io port of every skill (Slice 2), the `DATA_CONTRACT.md` + `nav` CLI + install-surface separation (Slice 3), and the Architecture Taste Layer with `kb/architecture-packs/` + `skills/taste/` (Slice 4). Together they ship as one feature that makes Nav's plugin install < 200 KB (down from multi-MB), Codex-compatible, and drift-checked at the planning boundary.

**Architecture:** Each slice is independently shippable and revertable (own git commit). Slice 0 ports superpowers' `brainstorming/SKILL.md` verbatim into Nav as `/brainstorm` — the entry point to every workflow. Slice 1 turns `/loop` into a thin dispatcher that hands work to Claude Code's `isolation: worktree` subagent primitive and headless `claude -p` invocation, and adds the planning-boundary drift check (spec↔contract / plan↔contract / phase-file↔task) inside `/plan` and `/loop`'s state-load. Slice 2 adds the `agentskills.io`-compliant manifest to every skill and moves Claude-Code-specific bits into a thin `_adapters/claude-code/` layer. Slice 3 authorsthe `DATA_CONTRACT.md` allowlist (System / User / Engine-internal), builds the `nav` CLI (`nav run | nav doctor | nav update | nav verify`), and physically separates Engine-internal paths. Slice 4 adds framework packs in two coordinated halves — `kb/architecture-packs/<framework>.md` (planning input read by `/plan` to populate `architecture_intent`) and `skills/taste/<framework>/SKILL.md` (runtime guardrails consulted by the PreToolUse hook).

**Tech Stack:** bash 5.x, Python 3 (already required by the engine), the existing nav framework (`skills/`, `tools/`, `kb/`, `.loop/memory/`), the Claude Code plugin manifest schema (`.claude-plugin/plugin.json`), Claude Code's `Agent(general-purpose)` subagent primitive with `isolation: worktree`, headless `claude -p --bare --output-format stream-json --json-schema <schema>`, the `agentskills.io` open skill spec (exact field set verified in Slice 2 Task 1), superpowers' `brainstorming/SKILL.md` (the source-of-truth procedure — ported, not rewritten).

**Phases Index:**

- [Phase 0: Port `/brainstorm` from superpowers](./01-port-brainstorm.md)
- [Phase 1: Wire `/loop` onto worktree + headless + add drift check](./02-loop-worktree-headless-drift-check.md)
- [Phase 2: Port every skill to `agentskills.io` + add `kb-re-structure` manifest](./03-port-skills-to-agentskills-io.md)
- [Phase 3: `DATA_CONTRACT.md` + `nav` CLI + install-surface separation](./04-data-contract-nav-cli-install-surface.md)
- [Phase 4: Architecture Taste Layer (`kb/architecture-packs/` + `skills/taste/`)](./05-architecture-taste-layer.md)
- [Tracking](./tracking.md)

---

## Self-review checklist (run before handoff to `/loop`)

- [ ] Every `mandatory` criterion from the spec (AC-1 through AC-11) has a task that `covers_criteria` it
- [ ] All 41 tasks across 5 phases are accounted for in `tracking.md`
- [ ] All eight closed goals (`mini-migration-goal`, `smoke-test-loop`, `throwaway-test-goal`, `case-a-incomplete`, `case-b-blocked-dep`, `case-c-blocked-scope`, `case-d-stale-evidence`, `loop-smoke-multi-task`) are referenced in Slice 1's regression smoke
- [ ] Phase ordering respects slice dependencies: 0 → 1 → 2 → 3 → 4
- [ ] No file any task creates will exceed 300 LOC (R-001); no function > 50 LOC (R-002)
- [ ] Every step has a verification command with an explicit expected outcome
- [ ] Every step ends in a commit (per the spec's "atomic commit" rule)
- [ ] No placeholders: scan for "TBD", "TODO", "implement later", "fill in", "similar to Task N"
- [ ] No file the tasks modify is left unmapped to a debt.nav entry if it accumulates a `nav:` shortcut
- [ ] `tracking.md` discipline preserved — every phase file's steps appear in `tracking.md` as `- [ ]`
- [ ] Each phase file is ≤ 3 pages (signal: an executor reads it in one screen)
- [ ] Drift check (`tools/test_drift_check.sh`) ships in Slice 1 with three fixture scenarios (AC-11)
- [ ] `tools/loop-smoke-multi-task.sh` is extended in Slice 1 to assert harness worktree creation (AC-1) and headless `claude -p` JSONL parse (AC-2)
