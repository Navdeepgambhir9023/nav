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
- **`kb/` is User, wholesale.** No `kb/` file ships. The knowledge base is
  per-project founder content, scaffolded into the *user's* repo by
  `/nav:kb-init` and never authored by the framework. That includes
  `kb/rules.md` and `kb/principles.md`: earlier revisions of this contract
  classed them System, which was wrong twice over — they never existed in
  the repo to ship, and a framework-authored `kb/rules.md` would collide
  with the founder's own `R-00x` numbering. Framework code-quality rules
  are `NAV-R-001`–`NAV-R-004` and live in `skills/plan/SKILL.md`; engine
  rules are `R-00x` in `.loop/memory/rules.md`. Every skill that reads a
  `kb/` file must tolerate its absence.
- **`kb/README.md`** is written by `/nav:kb-init` into the user's project
  (User), not shipped.
- **Nav must never describe itself to an installed agent.** Nav is a
  framework for building *someone else's* product. Any file that says
  "this project is Nav" — a `kb/` describing Nav, or Nav's own
  `CLAUDE.md` — becomes a lie the moment it lands in a user's install: the
  agent concludes the product under development is Nav and starts building
  Nav inside their repo. This is why `kb/` never ships and why `CLAUDE.md`
  is repo-only. Nav's self-description is for contributors, never for
  installs.
- **`.loop/`** split. `.loop/memory/` and `.loop/goals/` are User
  (runtime artifacts of `/goal`, `/plan`, `/loop`). `.loop/registry.json`
  is User. `.loop/backlog.json` is Engine-internal (dev-process state).
- **`.claude/`** split. `.claude/hooks/pretool-memory-check.sh`,
  `.claude/hooks/stop-gate.sh` and `.claude/settings.json` ship as System
  (wiring the agent requires). The Stop gate is inert unless its
  `settings.json` registration travels with it, so the two must ship or
  not ship together.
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
- **`bin/`** is System. `bin/nav` (dispatcher), `bin/nav-init`
  (`.loop/` bootstrap), `bin/nav-doctor` (install integrity + drift) and
  `bin/nav-update` ship — `nav-init` in particular must be present in an
  install, because every skill's opening memory read assumes the `.loop/`
  tree it creates.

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
- `skills/goal/researcher.md`, `skills/portfolio/manager.md`
  (lens definitions — they were previously under `.loop/lenses/`, which is
  gitignored, so `/goal --research` and `/portfolio` referenced files that
  never reached an install)
- `skills/*/*.sh`               (skill-internal helper scripts ship
  inside the owning skill)
- `skills/_adapters/claude-code/README.md`

## Hooks (wiring the engine requires)
- `.claude/hooks/pretool-memory-check.sh`   (soft warn before writes)
- `.claude/hooks/stop-gate.sh`              (blocks session end while the
  active goal is unverified — the enforcement behind I3/I7)
- `.claude/settings.json`

## CLI entrypoints
- `bin/nav`
- `bin/nav-init`
- `bin/nav-doctor`
- `bin/nav-update`

## Planning-boundary tooling
- `tools/drift_check.py`
- `tools/_drift_helpers.py`
- `tools/__init__.py`            (package marker; ships with the
  planning-boundary tooling)

## Self-hosted docs app (declared by marketplace.json)
- `apps/web/**`  (excluding `node_modules/` and `dist/`, which are
  build output and not shipped)

## Root docs
- `README.md`                   (tells a user what Nav is and how to start)

NOTE: `CLAUDE.md` and `ROADMAP.md` are tracked in git but are **repo-only**
— see "Published but not installed" below. `FRAMEWORK_SPEC.md` is
gitignored entirely. Shipped skills must therefore be self-sufficient: any
spec content a skill depends on is inlined into that skill, and remaining
`FRAMEWORK_SPEC.md` mentions are non-normative pointers for contributors,
never instructions an installed agent has to resolve.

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
- `kb/rules.md`
- `kb/principles.md`
- `kb/glossary.md`
- `kb/decisions.md`
- `kb/README.md`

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

## Claude harness dev-only state
- `.claude/research/**`         (research notes harvested into docs)
- `.claude/visual/**`           (visual prototypes)
- `.claude/worktrees/**`        (harness worktree scratch space)
- `.claude/settings.local.json` (local permission overrides)

## Published but not installed
Tracked in git (a visitor to the GitHub repo should see them) but never
copied into a user's install, because they describe Nav itself:
- `CLAUDE.md`                   (Nav's own agent entry-point + conventions)
- `ROADMAP.md`                  (Nav's build order)

## Founder/framework specs (dev-process documents)
- `FRAMEWORK_SPEC.md`           (the v2.3 spec — not shipped; see the
  note under System > Root docs about skills that cite it)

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