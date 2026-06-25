# Phase 2: Port every skill to `agentskills.io` + add `kb-re-structure` manifest

Slice 2 from the spec. Adds the open `agentskills.io` manifest to every skill so Codex (and any other compliant harness) loads them without rewrite. Claude-Code-specific bits move into a thin adapter layer.

## Task 2.1: Verify the `agentskills.io` open spec — fetch the canonical schema, document the exact required fields in `kb/decisions.md`

**Files:**
- Modify: `kb/decisions.md` — append a new ADR

- [ ] **Step 1: Fetch the canonical spec**
  - Run: `curl -sSL https://agentskills.io/spec.md -o /tmp/agentskills-spec.md` (or whatever the canonical URL is — verify it; if the spec lives at a different URL, use that)
  - Expected: 200 OK, file written, ≥ 100 lines
- [ ] **Step 2: Author the ADR**
  - What: append a new section to `kb/decisions.md` titled `## ADR-005: agentskills.io as the multi-harness skill manifest`. Body: (a) the decision (use agentskills.io), (b) the exact required fields per the canonical spec (name, description, plus any others the spec mandates), (c) the optional fields we use (`version`, `tags`, `entrypoints`), (d) the Claude-Code-specific bits we move into `_adapters/claude-code/`, (e) the verification path (each skill is loaded in a mock Codex-compatible harness and the manifest is parsed cleanly).
- [ ] **Step 3: Commit**
```bash
git add kb/decisions.md
git commit -m "docs(kb): ADR-005 agentskills.io as multi-harness manifest"
```

## Task 2.2: Author `skills/_adapters/claude-code/README.md` — the thin Claude-Code-specific adapter layer contract

**Files:**
- Create: `skills/_adapters/claude-code/README.md`

- [ ] **Step 1: Author the README**
  - What: a contract document describing what goes in this adapter layer. Specifically: `isolation: worktree` subagent frontmatter, hook event matchers (`PreToolUse`, `Stop`), `permissionDecision` return shapes, settings key paths. The goal: a future harness-port (Codex, etc.) can add `skills/_adapters/<harness>/` with the same shape.
- [ ] **Step 2: Move Claude-Code-specific bits**
  - What: scan `skills/loop/SKILL.md` and the other skill frontmatters for any Claude-Code-specific syntax; document where each piece lives now and where it would move if a future slice splits skills/adapters. For Slice 2, this is documentation-only — we don't actually split files yet.
- [ ] **Step 3: Commit**
```bash
git add skills/_adapters/claude-code/README.md
git commit -m "docs(skills): Claude-Code adapter contract (Slice 2 documentation)"
```

## Task 2.3: Add the agentskills.io manifest to `skills/goal/SKILL.md`

**Files:**
- Modify: `skills/goal/SKILL.md`

- [ ] **Step 1: Extend the frontmatter**
  - What: add the agentskills.io fields alongside the existing Claude-Code fields. Do NOT remove existing fields. The new fields are: `version: 1`, `tags: [intake, clarify, contract]`, `entrypoints: [goal_intake]` (whatever the spec mandates). Existing Claude-Code `description` stays.
- [ ] **Step 2: Verify the SKILL parses**
  - Run: `python3 -c "import yaml; yaml.safe_load(open('skills/goal/SKILL.md').read().split('---')[1])"`
  - Expected: no exception
- [ ] **Step 3: Commit**
```bash
git add skills/goal/SKILL.md
git commit -m "feat(skill): add agentskills.io manifest to /goal"
```

## Task 2.4: Add the agentskills.io manifest to `skills/plan/SKILL.md`

Same shape as Task 2.3. Apply to `skills/plan/SKILL.md`. Run the same parse test. Commit.

## Task 2.5: Add the agentskills.io manifest to `skills/loop/SKILL.md`

Same shape as Task 2.3. Apply to `skills/loop/SKILL.md`. Run the same parse test. Commit.

## Task 2.6: Add the agentskills.io manifest to `skills/verify/SKILL.md`

Same shape as Task 2.3. Apply to `skills/verify/SKILL.md`. Run the same parse test. Commit.

## Task 2.7: Add the agentskills.io manifest to `skills/kb-init/SKILL.md`, `skills/kb-re-structure/SKILL.md`, `skills/debt/SKILL.md`, `skills/meta-review/SKILL.md`

Same shape as Task 2.3. Apply to all four files. Each gets a commit.

## Task 2.8: Extend `tools/test_smoke_driver.sh` — load each skill in a mock Codex-compatible harness; assert discovery + invocation (AC-3)

**Files:**
- Modify: `tools/test_smoke_driver.sh`

- [ ] **Step 1: Author the mock loader**
  - What: a bash function that, for each skill in `skills/*/SKILL.md`, parses the frontmatter, validates the agentskills.io fields are present (name, description, version, tags), and asserts the skill is discoverable by an `agentskills.io`-compatible loader (we mock the loader — it just checks the fields exist and the file path resolves).
- [ ] **Step 2: Run the smoke**
  - Run: `bash tools/test_smoke_driver.sh`
  - Expected: "8 skills loaded cleanly via agentskills.io manifest", exit 0
- [ ] **Step 3: Commit**
```bash
git add tools/test_smoke_driver.sh
git commit -m "test(skills): agentskills.io discovery + invocation smoke (AC-3)"
```
