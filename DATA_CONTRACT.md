# Data Contract — Three-Class Allowlist

Every file in the Nav repo belongs to exactly one of three classes. This
contract is the source of truth for the install surface (what ships in a
fresh `/plugin install nav@nav`) and the agent's allowed read paths.

- **System** — ships in every install. Authored by the framework; read by
  every agent; never mutated at runtime.
- **User** — created and owned by the user at runtime. Never shipped;
  never overwritten by the framework.
- **Engine-internal** — Nav's own dev process. Never ships; exists only
  in the dev repo and is off-limits to the shipped agent.

## Notes

- **Skills** are System (each lives under `skills/<name>/SKILL.md`).
  Skill scaffolds (`skills/<name>/templates/**`, `skills/<name>/scaffolds/**`)
  ship too because skills copy them into user goals at runtime.
- **KB tension.** `kb/rules.md` and `kb/principles.md` are System
  (framework-authored defaults the agent reads cold). `kb/product.md`,
  `kb/architecture.md`, `kb/architecture-packs/<framework>.md`,
  `kb/glossary.md`, and `kb/decisions.md` are User (founder-curated
  per-project truth). `kb/README.md` is Engine-internal (it documents
  the dev process for the founder, not for an end user). They coexist in
  the same directory but serve different classes — class is per-file, not
  per-directory.
- **`.loop/`** split. `.loop/memory/` and `.loop/goals/` are User
  (runtime artifacts of `/goal`, `/plan`, `/loop`). `.loop/registry.json`
  is User. `.loop/backlog.json` is Engine-internal (dev-process state).
- **`.claude/`** split. `.claude/hooks/pretool-memory-check.sh` and
  `.claude/settings.json` ship as System (wiring required by the agent).
  `.claude/settings.local.json`, `.claude/research/`, `.claude/visual/`,
  and `.claude/worktrees/` are Engine-internal / dev-only.
- **Docs.** `docs/nd/` is Engine-internal (dev-process notes, plans,
  briefs, reviews). `docs/plans/format.md` and other `docs/plans/**`
  templates are Engine-internal (shared scaffolding for the dev
  planner, not for end users). `docs/architecture/` is Engine-internal.
- **`apps/web/`** ships as System (the self-hosted React docs app is
  declared in `.claude-plugin/marketplace.json` as part of the plugin).
  `node_modules/` and `dist/` are build output, never shipped.
- **`tools/`** split. `tools/drift_check.py` and `tools/_drift_helpers.py`
  ship (System — planning-boundary enforcement runs in installed
  installs). `tools/test_*` and `tools/loop-smoke-*.sh` are
  Engine-internal (test scaffolding and smoke drivers).
- **No `bin/`** exists in the current repo. If/when CLI entrypoints are
  added, they go under System.

---

# System

Files that ship in every install. Read-only at runtime.

## Plugin manifest
- `.claude-plugin/plugin.json`
- `.claude-plugin/marketplace.json`

## Skills (one SKILL.md per skill; helpers and templates ship too)
- `skills/*/SKILL.md`
- `skills/*/templates/**`
- `skills/*/scaffolds/**`
- `skills/*/executor.md`, `skills/*/wave-analyzer.md`, `skills/*/verifier.md`
  (engine helpers shipped alongside their owning skill)
- `skills/*/*.sh`               (skill-internal helper scripts ship
  inside the owning skill)
- `skills/_adapters/claude-code/README.md`

## Hooks (pre-tool wiring)
- `.claude/hooks/pretool-memory-check.sh`
- `.claude/settings.json`

## Knowledge Base defaults (framework-authored; per-project overrides are User)
- `kb/rules.md`
- `kb/principles.md`

## Planning-boundary tooling
- `tools/drift_check.py`
- `tools/_drift_helpers.py`
- `tools/__init__.py`            (package marker; ships with the
  planning-boundary tooling)

## Self-hosted docs app (declared by marketplace.json)
- `apps/web/**`  (excluding `node_modules/` and `dist/`, which are
  build output and not shipped)

## Root docs
- `README.md`
- `CLAUDE.md`

## This contract
- `DATA_CONTRACT.md`

---

# User

Files the user creates at runtime. Never shipped; never overwritten by
the framework.

## Per-project Knowledge Base (founder-curated, per-project)
- `kb/product.md`
- `kb/architecture.md`
- `kb/architecture-packs/<framework>.md`
- `kb/glossary.md`
- `kb/decisions.md`

## Loop runtime (created by `/goal`, `/plan`, `/loop`)
- `.loop/memory/**`   (rules.md, mistakes.nav, debt.nav, patterns.md,
  index.json, META_REVIEW_*.md)
- `.loop/goals/**`    (every goal folder: contract, plan, evidence,
  journal.nav, state.json, scripts, src, checkpoints)
- `.loop/active`
- `.loop/registry.json`

---

# Engine-internal

Nav's own dev process. Never ships. Off-limits to the shipped agent.

## Dev-process notes and plans
- `docs/nd/**`                  (research notes, brainstorming,
  plans, briefs, specs)
- `docs/plans/**`               (shared scaffolding for the dev planner)
- `docs/architecture/**`        (architecture work-in-progress)

## Founder-facing KB meta-documentation
- `kb/README.md`                (documents the dev process for the
  founder, not for an end user)

## Claude harness dev-only state
- `.claude/research/**`         (research notes harvested into docs)
- `.claude/visual/**`           (visual prototypes)
- `.claude/worktrees/**`        (harness worktree scratch space)
- `.claude/settings.local.json` (local permission overrides)

## Founder/framework specs (dev-process documents)
- `FRAMEWORK_SPEC.md`           (the v2.3 spec — not shipped)
- `ROADMAP.md`                  (founder roadmap — not shipped)

## Loop dev-process state
- `.loop/backlog.json`          (dev-process state — listed in
  `.gitignore`)
- `.gitignore`                  (dev-repo gitignore; lives only in the
  dev repo)

## Test scaffolding and smoke drivers
- `tools/test_brainstorm.sh`
- `tools/test_drift_check.sh`
- `tools/test_loop_regression.sh`
- `tools/test_smoke_driver.sh`
- `tools/loop-smoke-headless.sh`
- `tools/loop-smoke-multi-task.sh`
- `scripts/loop_smoke.py`
- `tests/**`                    (pytest harness + drift fixtures)

## Local-only (never present in shipped install)
- `Research/`                   (founder scratch — not tracked)
- `.fallow/cache.bin`           (fallow runtime cache — not tracked)