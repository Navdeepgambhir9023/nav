# Nav — Compose Over the Harness

**Plan:** `docs/nd/plans/Wednesday-June-25-2026-nav-compose-over-harness-plan/`
**Base:** `c1ea5d4`
**Commits:** 51 (post-review fixes: 5 additional)
**Files changed:** 76 (+5956 / -195)

---

## What changed

Nav was refactored from "reimplement the harness" to **compose over the harness"** — leveraging Claude Code's built-in primitives instead of rebuilding them.

### The five phases

| Phase | What it does |
|-------|-------------|
| **Phase 0** | Ported `/brainstorm` from superpowers — the entry gate to every workflow |
| **Phase 1** | Rewired `/loop` onto Claude Code's `isolation: worktree` + headless `claude -p` + planning-boundary drift check |
| **Phase 2** | Added `agentskills.io` manifest to every skill — Nav is now Codex-compatible |
| **Phase 3** | `DATA_CONTRACT.md` allowlist + `nav` CLI + install-surface separation (< 200 KB) |
| **Phase 4** | Architecture Taste Layer: packs + taste skills + rubric dimension + PreToolUse hook |

### Key files

```
skills/brainstorm/SKILL.md              — Phase 0: brainstorm gate (from superpowers)
skills/loop/SKILL.md                    — Phase 1: worktree + headless + drift check
kb/decisions.md                        — Phase 2: ADR-005 agentskills.io
DATA_CONTRACT.md                       — Phase 3: three-class file allowlist
bin/nav, bin/nav-update, bin/nav-doctor — Phase 3: CLI
kb/architecture-packs/{react,nextjs,langchain,python}.md  — Phase 4: framework packs
skills/taste/{react,nextjs,langchain,python}/SKILL.md       — Phase 4: runtime guardrails
skills/verify/rubric.md                 — Phase 4: rubric with architecture_fit dimension
.claude/hooks/pretool-memory-check.sh  — Phase 4: taste_check + memory_check hook
tools/drift_check.py                   — Phase 1: planning-boundary drift detection
tools/test_architecture_pack.sh        — Phase 4: AC-5 smoke fixtures
```

---

## Architecture

### End-to-end wiring

```
/brainstorm  →  /goal  →  /plan (populates architecture_intent)  →  /loop (worktree + headless)
                                                                        ↓
/verify ← (architecture_fit rubric reads architecture_intent) ←  PreToolUse (taste_check stage)
```

### Planning boundary drift detection

Three pairwise consistency checks run on every `/loop` restart:
- **spec ↔ contract** — each `mandatory` criterion's anchor still resolves
- **plan ↔ contract** — every `covers_criteria[]` entry matches a `mandatory` criterion
- **phase file ↔ task** — each task's phase steps collectively cover the acceptance nouns

### Architecture Taste Layer

Four frameworks (React, Next.js, LangChain, Python), two halves:
- **Planning half** — `kb/architecture-packs/<fw>.md` read by `/plan` to populate `architecture_intent`
- **Runtime half** — `skills/taste/<fw>/SKILL.md` consulted by PreToolUse hook for soft-warn guardrails

### Journal event vocabulary (canonical)

```
GOAL_STARTED → WAVE_ANALYZED → WAVE_DISPATCHED → TASK_EXECUTED
→ TRACKING_VERIFIED → MECHANICAL_VERIFICATION → VERIFIER_VERDICT → GOAL_CLOSED
```

---

## Acceptance criteria

| ID | Criterion | Where verified |
|----|-----------|---------------|
| AC-1 | Worktree creation via `git worktree list` | `tools/test_loop_regression.sh` |
| AC-2 | Headless `claude -p` JSONL parse | `tools/loop-smoke-headless.sh` |
| AC-3 | agentskills.io manifest discovery | `tools/test_smoke_driver.sh` |
| AC-4 | Drift check on all three boundaries | `tools/test_drift_check.sh` |
| AC-5 | Architecture pack smoke (3 fixtures) | `tools/test_architecture_pack.sh` |
| AC-8 | Zero Engine-internal path leaks | `tools/test_install_surface.sh` |
| AC-9 | Agent refuses Engine-internal paths | `tools/test_install_smoke.sh` |
| AC-10 | `/brainstorm` structural conformance | `tools/test_brainstorm.sh` |
| AC-11 | Drift check fixture recovery | `tools/test_drift_check.sh` |

---

## Smoke test suite

```bash
bash tools/test_smoke_driver.sh          # 9 skills, agentskills.io manifest
bash tools/test_drift_check.sh           # 7 scenarios, 0 drifted (3 recovered)
bash tools/test_install_surface.sh        # AC-8: zero Engine-internal leaks
bash tools/test_install_smoke.sh          # AC-9: agent refuses Engine-internal
bash tools/test_architecture_pack.sh     # AC-5: 3/3 scenarios pass
bash tools/loop-smoke-headless.sh        # AC-2: 8/8 JSONL events parsed
bash tools/test_loop_regression.sh        # 8 closed goals (5 pass, 3 skip, 0 fail)
```

All scripts exit 0.

---

## Concerns (post-review)

| # | Concern | Status |
|---|---------|--------|
| 1 | `skills/taste/` namespace causes false-positive in smoke driver | Fixed (Post-1 commit `7811529`) |
| 2 | Journal event vocabulary drifts across emitters | Fixed (Post-2 commits `fb6af7c`, `7b240ce`) |
| 3 | Python mass-assignment rule lives in bridge regex | Fixed (Post-3 commits `5770d64`, `a83c0fe`) |
| 4 | Python taste skill grep form simplified (`"can"` bare word) | Accepted — catches the smell |
| 5 | React taste skill `**` glob treated as substring match | Accepted — soft-warn only |
| 6 | `validate_skill` in smoke driver is ~90 LOC (approaching R-002) | Follow-up candidate |
| 7 | "Aggregation rule" in rubric.md vs `/verify/SKILL.md` placement | Follow-up candidate |
