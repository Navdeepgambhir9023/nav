# Tracking — Nav Compose Over the Harness

Live checklist. Every `- [ ]` flips to `- [x]` as the executor completes it.

## Phase 0 — Port `/brainstorm` from superpowers

- [ ] Task 0.1: Fetch the source `brainstorming/SKILL.md` from superpowers and verify the open-spec is canonical
- [ ] Task 0.2: Author `skills/brainstorm/SKILL.md` — verbatim port with Nav-flavored header
- [ ] Task 0.3: Author `skills/brainstorm/templates/spec-scaffold.md` — the per-section scaffold
- [ ] Task 0.4: Wire `/brainstorm` into the project — CLAUDE.md, `.claude-plugin/plugin.json` (entry only, manifest added in Slice 2)
- [ ] Task 0.5: Smoke test — run `/brainstorm` against three fixture goals; assert ≥3 clarifying questions and zero-placeholder specs

## Phase 1 — Wire `/loop` onto worktree + headless + drift check

- [ ] Task 1.1: Author the planning-boundary drift check (`tools/drift_check.py`)
- [ ] Task 1.2: Author the drift-check smoke (`tools/test_drift_check.sh`) with three fixture scenarios (AC-11)
- [ ] Task 1.3: Add the drift-check step to `/plan` SKILL.md (after self-review, before handoff)
- [ ] Task 1.4: Add the drift-check re-run to `/loop` SKILL.md state-load (every restart)
- [ ] Task 1.5: Rewrite `skills/loop/SKILL.md` — replace custom worktree plumbing with `isolation: worktree` declaration
- [ ] Task 1.6: Extend `tools/loop-smoke-multi-task.sh` to assert harness worktree creation via `git worktree list` (AC-1)
- [ ] Task 1.7: Author `tools/loop-smoke-headless.sh` — runs `/loop` headlessly via `claude -p` and parses JSONL (AC-2)
- [ ] Task 1.8: Update `scripts/loop_smoke.py` for the new headless invocation
- [ ] Task 1.9: Regression — re-run all eight closed goals through the new dispatcher; assert each still closes
- [ ] Task 1.10: Update `.gitignore` — `nav init` adds `.claude/worktrees/` (Slice 3 ships the init script; for now add directly)

## Phase 2 — Port every skill to `agentskills.io` + add `kb-re-structure`

- [ ] Task 2.1: Verify the `agentskills.io` open spec — fetch the canonical schema, document the exact required fields in `kb/decisions.md`
- [ ] Task 2.2: Author `skills/_adapters/claude-code/README.md` — the thin Claude-Code-specific adapter layer contract
- [ ] Task 2.3: Add the agentskills.io manifest to `skills/goal/SKILL.md`
- [ ] Task 2.4: Add the agentskills.io manifest to `skills/plan/SKILL.md`
- [ ] Task 2.5: Add the agentskills.io manifest to `skills/loop/SKILL.md`
- [ ] Task 2.6: Add the agentskills.io manifest to `skills/verify/SKILL.md`
- [ ] Task 2.7: Add the agentskills.io manifest to `skills/kb-init/SKILL.md`, `skills/kb-re-structure/SKILL.md`, `skills/debt/SKILL.md`, `skills/meta-review/SKILL.md`
- [ ] Task 2.8: Extend `tools/test_smoke_driver.sh` — load each skill in a mock Codex-compatible harness; assert discovery + invocation (AC-3)

## Phase 3 — `DATA_CONTRACT.md` + `nav` CLI + install-surface separation

- [ ] Task 3.1: Author `DATA_CONTRACT.md` — the three-class allowlist (System / User / Engine-internal) with every current file classified
- [ ] Task 3.2: Author `bin/nav` — the `nav` CLI dispatcher (run | doctor | update | verify subcommands; thin shims)
- [ ] Task 3.3: Author `bin/nav-update` — TSV-backed repair script (career-ops pattern)
- [ ] Task 3.4: Author `bin/nav-doctor` — installs check + drift detection
- [ ] Task 3.5: Move Engine-internal paths — `docs/nd/brainstorming/`, `.claude/research/`, `.claude/visual/`, `kb/RULES_GENERATION_SKILL.md`, `kb/README.md`, `.claude/settings.local.json` (spec §1.1, §4.10)
- [ ] Task 3.6: Tighten `.claude-plugin/plugin.json` — declare only the 8 shipped skills + 1 hook
- [ ] Task 3.7: Author `tools/test_install_surface.sh` — builds install artifact, `unzip -l` asserts zero Engine-internal paths (AC-8)
- [ ] Task 3.8: Author `tools/test_install_smoke.sh` — synthetic agent in a fresh install must not read Engine-internal paths even if manually copied (AC-9)

## Phase 4 — Architecture Taste Layer (`kb/architecture-packs/` + `skills/taste/`)

- [ ] Task 4.1: Author `kb/architecture-packs/react.md` — boundary signals, allowed/forbidden patterns, decision prompts, reviewer rubric (≤ 300 LOC) [covers_criteria: AC-5]
- [ ] Task 4.2: Author `kb/architecture-packs/nextjs.md` — App Router, RSC boundaries, caching strategies, middleware [covers_criteria: AC-5]
- [ ] Task 4.3: Author `kb/architecture-packs/langchain.md` — LCEL, memory strategy, vector store choice, tool guardrails [covers_criteria: AC-5]
- [ ] Task 4.4: Author `kb/architecture-packs/python.md` — Pydantic, async strategy, pyproject.toml, testing hierarchy [covers_criteria: AC-5]
- [ ] Task 4.5: Mirror react pack as `skills/taste/react/SKILL.md` — agentskills.io manifest + When-to-load globs + Boundary checks + Out-of-scope [covers_criteria: AC-5]
- [ ] Task 4.6: Mirror remaining packs as `skills/taste/{nextjs,langchain,python}/SKILL.md` — framework-specific forbidden-pattern greps [covers_criteria: AC-5]
- [ ] Task 4.7: Extend `/plan` SKILL.md — populate `architecture_intent` field from the relevant pack (framework / pack_path / applies / patterns_to_follow / patterns_to_avoid) [covers_criteria: AC-5]
- [ ] Task 4.8: Extend reviewer rubric — add `architecture_fit` dimension (PASS / CHANGES / FAIL / N/A) as 3rd check [covers_criteria: AC-5]
- [ ] Task 4.9: Extend `hooks/pretool-memory-check.sh` — add `taste_check` stage consulting `skills/taste/<framework>` before any Edit (soft-warn only, never blocks) [covers_criteria: AC-5]
- [ ] Task 4.10: Author `tools/test_architecture_pack.sh` — three fixtures: scenario_god_component → CHANGES, scenario_personas_json → CHANGES, scenario_clean_react_component → PASS [covers_criteria: AC-5] (asserts AC-5 god-component + personas.json anti-pattern both emit CHANGES)

---

## Self-review (run before handoff to `/loop`)

- [ ] All 41 tasks above are listed in exactly one phase
- [ ] No task is duplicated across phases
- [ ] Each task's `phase_file` (this file's parent plan folder) exists
- [ ] Every task has an exact file path, exact command, and exact expected outcome in its phase file
- [ ] No file any task creates will exceed 300 LOC (R-001); no function > 50 LOC (R-002)
- [ ] No placeholders: scan for "TBD", "TODO", "implement later", "fill in", "similar to Task N"
- [ ] Type/method/identifier names are consistent across phase files
- [ ] Each task's acceptance is verifiable (the executor can produce evidence or the verifier can run a command)
- [ ] Drift check (`tools/test_drift_check.sh`) ships in Slice 1 with three fixture scenarios (AC-11)
- [ ] `tools/loop-smoke-multi-task.sh` is extended in Slice 1 to assert harness worktree creation (AC-1) and headless `claude -p` JSONL parse (AC-2)
- [ ] Architecture pack smoke (`tools/test_architecture_pack.sh`) ships in Slice 4 with three fixture scenarios (AC-5)
