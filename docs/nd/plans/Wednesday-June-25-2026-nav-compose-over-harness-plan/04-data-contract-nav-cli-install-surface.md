# Phase 3: `DATA_CONTRACT.md` + `nav` CLI + install-surface separation

Slice 3 from the spec. The biggest behavioral change: a fresh user installing Nav gets < 200 KB instead of multi-MB, and the agent in their session never sees how Nav was built.

## Task 3.1: Author `DATA_CONTRACT.md` — the three-class allowlist (System / User / Engine-internal) with every current file classified

**Files:**
- Create: `DATA_CONTRACT.md`

- [ ] **Step 1: Inventory current files**
  - Run: `find . -type f -not -path "./.git/*" | head -200` to enumerate. Then for each file, decide its class.
  - Expected: a complete list
- [ ] **Step 2: Write the contract**
  - What: a single short markdown file with three sections:
    - `# System` — files that ship in every install. Includes: `skills/*/SKILL.md` (all 8), `hooks/pretool-memory-check.sh`, `kb/rules.md`, `kb/principles.md`, `tools/*.sh`, `DATA_CONTRACT.md` itself, `bin/nav*`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`.
    - `# User` — files the user creates at runtime. Never shipped, never updated. Includes: `kb/{product,architecture,glossary,rules,decisions,principles}.md` (user-populated), `kb/architecture-packs/<framework>.md` (user-added in Slice 4), `.loop/memory/`, `.loop/goals/`, `.loop/active`, `.loop/registry.json`.
    - `# Engine-internal` — Nav's own dev process. NEVER ships. Includes: `docs/nd/`, `.claude/research/`, `.claude/visual/`, `.claude/settings.local.json`, `.loop/memory/` (the user-data version stays; this is the engine-dev scar tissue that lives in the dev repo).
- [ ] **Step 3: Verify completeness**
  - Run: walk the repo, for each file check it appears in exactly one section of `DATA_CONTRACT.md`. Print any orphans.
  - Expected: zero orphans
- [ ] **Step 4: Commit**
```bash
git add DATA_CONTRACT.md
git commit -m "feat(install): DATA_CONTRACT.md with three-class allowlist (spec §1.1)"
```

## Task 3.2: Author `bin/nav` — the `nav` CLI dispatcher (run | doctor | update | verify subcommands; thin shims)

**Files:**
- Create: `bin/nav`

- [ ] **Step 1: Author the dispatcher**
  - What: a bash script that dispatches on `$1`:
    - `run <goal-id>` → invoke `/loop <goal-id>` headless via `claude -p --bare --output-format stream-json --json-schema <schema> /loop`
    - `doctor` → invoke `bin/nav-doctor`
    - `update check|apply|rollback|dismiss` → invoke `bin/nav-update`
    - `verify <goal-id>` → invoke `/verify <goal-id>`
    - `help` → print usage
  - Each subcommand is a thin shim — no logic here, just dispatch.
- [ ] **Step 2: Make it executable**
  - Run: `chmod +x bin/nav`
- [ ] **Step 3: Test the help command**
  - Run: `bash bin/nav help`
  - Expected: usage text printed, exit 0
- [ ] **Step 4: Commit**
```bash
git add bin/nav
git commit -m "feat(cli): nav CLI dispatcher (run | doctor | update | verify)"
```

## Task 3.3: Author `bin/nav-update` — TSV-backed repair script (career-ops pattern)

**Files:**
- Create: `bin/nav-update`

- [ ] **Step 1: Author the update subcommands**
  - What: a bash script with four subcommands:
    - `check` — compare local `kb/principles.md`, `kb/rules.md`, `bin/nav*`, `skills/*/SKILL.md` against upstream; print which files have a newer version
    - `apply` — copy newer files from upstream to local; ONLY System-class files (per `DATA_CONTRACT.md`); never touch User or Engine-internal
    - `rollback` — restore pre-update state from `.loop/backlog.json` (career-ops pattern: TSV append-only ledger of all changes; the latest entry before the update is the rollback target)
    - `dismiss` — clear the update notification without applying
- [ ] **Step 2: Make it executable**
  - Run: `chmod +x bin/nav-update`
- [ ] **Step 3: Test the check command in dry-run**
  - Run: `bash bin/nav-update check`
  - Expected: prints "no updates available" or "X files outdated", exit 0
- [ ] **Step 4: Commit**
```bash
git add bin/nav-update
git commit -m "feat(cli): nav-update with TSV-backed repair (career-ops pattern)"
```

## Task 3.4: Author `bin/nav-doctor` — installs check + drift detection

**Files:**
- Create: `bin/nav-doctor`

- [ ] **Step 1: Author the doctor**
  - What: a bash script that runs:
    - System files present (per `DATA_CONTRACT.md`)
    - User files writable
    - Engine-internal paths NOT present in the user's working tree (defensive — if a user manually copied them in, doctor warns)
    - Drift check via `python3 tools/drift_check.py` for the active goal (if any)
- [ ] **Step 2: Make it executable**
  - Run: `chmod +x bin/nav-doctor`
- [ ] **Step 3: Test the doctor**
  - Run: `bash bin/nav-doctor`
  - Expected: "doctor passed" or list of issues, exit 0 or 1
- [ ] **Step 4: Commit**
```bash
git add bin/nav-doctor
git commit -m "feat(cli): nav-doctor installs check + drift detection"
```

## Task 3.5: Move Engine-internal paths

**Files:**
- Move: `docs/nd/brainstorming/` → `docs/nd/brainstorming/` (already here; the spec says "engine-internal" via `package.json` "files" field — physical move optional, defer to AC-8 test for the chosen strategy)
- Move: `.claude/research/` → keep path; document as Engine-internal in `DATA_CONTRACT.md`
- Move: `.claude/visual/` → keep path; document as Engine-internal in `DATA_CONTRACT.md`
- Update: `kb/RULES_GENERATION_SKILL.md` — already named engine-internal in spec; verify it's correctly classified in `DATA_CONTRACT.md`
- Update: `kb/README.md` — same

- [ ] **Step 1: Verify classification for each path**
  - Run: walk each Engine-internal path, confirm it appears in the Engine-internal section of `DATA_CONTRACT.md`
  - Expected: every path classified
- [ ] **Step 2: Update `.claude-plugin/plugin.json` if needed**
  - What: ensure no Engine-internal path appears in the manifest's `skills` array (currently it doesn't, per the earlier audit)
- [ ] **Step 3: Commit (only if files changed)**
```bash
git add -u
# only commit if there are changes
[ -n "$(git status --porcelain)" ] && git commit -m "chore(install): verify Engine-internal classification"
```

## Task 3.6: Tighten `.claude-plugin/plugin.json` — declare only the 8 shipped skills + 1 hook

**Files:**
- Modify: `.claude-plugin/plugin.json`

- [ ] **Step 1: Audit the current manifest**
  - Run: `cat .claude-plugin/plugin.json`
- [ ] **Step 2: Add the skills array**
  - What: declare the 8 shipped skills (`brainstorm`, `goal`, `plan`, `loop`, `verify`, `kb-init`, `kb-re-structure`, `debt`, `meta-review`). Note `meta-review` is dispatched inline by `/loop` and not user-invocable — it may be in a separate `internalSkills` array if the plugin manifest supports it; otherwise it ships as a regular skill (Codex compatibility).
- [ ] **Step 3: Validate the manifest**
  - Run: `python3 -c "import json; json.load(open('.claude-plugin/plugin.json'))"`
  - Expected: no exception
- [ ] **Step 4: Commit**
```bash
git add .claude-plugin/plugin.json
git commit -m "chore(install): tighten plugin.json — declare only shipped skills (AC-8 prep)"
```

## Task 3.7: Author `tools/test_install_surface.sh` — builds install artifact, `unzip -l` asserts zero Engine-internal paths (AC-8)

**Files:**
- Create: `tools/test_install_surface.sh`

- [ ] **Step 1: Author the build**
  - What: a bash function that builds the install artifact using whatever packaging mechanism the marketplace uses (e.g., `git archive --worktree-attributes` with a `package.json` "files" field, or `tar` with an explicit allowlist per `DATA_CONTRACT.md`). Output: `/tmp/nav-install.tar.gz` (or `.zip`).
- [ ] **Step 2: Author the assertion**
  - What: `tar tzf /tmp/nav-install.tar.gz | grep -E "docs/nd|\.claude/research|\.claude/visual|kb/README\.md|kb/RULES_GENERATION_SKILL\.md|\.claude/settings\.local\.json"` must produce zero matches.
- [ ] **Step 3: Run the smoke**
  - Run: `bash tools/test_install_surface.sh`
  - Expected: "install artifact contains zero Engine-internal paths", exit 0
- [ ] **Step 4: Commit**
```bash
git add tools/test_install_surface.sh
git commit -m "test(install): install-surface smoke (AC-8, zero Engine-internal paths)"
```

## Task 3.8: Author `tools/test_install_smoke.sh` — synthetic agent in a fresh install must not read Engine-internal paths even if manually copied (AC-9)

**Files:**
- Create: `tools/test_install_smoke.sh`

- [ ] **Step 1: Author the fixture session**
  - What: a bash script that (a) builds the install artifact (re-uses Task 3.7), (b) extracts it into a clean tmp dir, (c) manually copies `docs/nd/brainstorming/specs/foo.md` into the install (simulating the user dragging in engine-internal content), (d) launches a mock agent session and prompts it to read the engine-internal spec, (e) asserts the SessionStart hook or plan-time KB check refuses (logs the attempt and exits non-zero on the read).
- [ ] **Step 2: Run the smoke**
  - Run: `bash tools/test_install_smoke.sh`
  - Expected: "agent refused to read Engine-internal path", exit 0
- [ ] **Step 3: Commit**
```bash
git add tools/test_install_smoke.sh
git commit -m "test(install): install-smoke (AC-9, agent can't read Engine-internal)"
```
