# Phase 0: Port `/brainstorm` from superpowers

Slice 0 from the spec. The brainstorm gate is the entry point to every Nav workflow. Without it, the loop runs on assumptions, which is the highest-cost mistake in any agentic workflow.

## Task 0.1: Fetch the source `brainstorming/SKILL.md` from superpowers and verify the open-spec is canonical

**Files:**
- Create: `docs/nd/brainstorming/source-of-truth/superpowers-brainstorming-SKILL.md`

- [ ] **Step 1: Fetch the canonical upstream SKILL**
  - Run: `curl -sSL https://raw.githubusercontent.com/obra/superpowers/main/skills/brainstorming/SKILL.md -o docs/nd/brainstorming/source-of-truth/superpowers-brainstorming-SKILL.md`
  - Expected: 200 OK, file written, ≥ 50 lines
- [ ] **Step 2: Verify the upstream is unmodified**
  - Run: `wc -l docs/nd/brainstorming/source-of-truth/superpowers-brainstorming-SKILL.md`
  - Expected: a non-trivial line count (the upstream SKILL is ≥ 200 lines)
- [ ] **Step 3: Commit**
```bash
git add docs/nd/brainstorming/source-of-truth/superpowers-brainstorming-SKILL.md
git commit -m "chore(plan): cache upstream brainstorming SKILL as source-of-truth"
```

## Task 0.2: Author `skills/brainstorm/SKILL.md` — verbatim port with Nav-flavored header

**Files:**
- Create: `skills/brainstorm/SKILL.md`

- [ ] **Step 1: Write the SKILL frontmatter**
  - What: name `brainstorm`, description in the third-person imperative ("Use when..."), referencing the spec's rationale that harness plan mode assumes things and Nav needs the Q&A loop.
- [ ] **Step 2: Port the procedure body**
  - What: copy the upstream's "Context & Discovery", "Asking Questions", "Presenting the Design", "After the Design" sections verbatim. Do not paraphrase. Do not add Nav-specific commentary inside the procedure body — that goes in a separate "Nav-specific notes" appendix at the bottom.
  - Why: the upstream procedure is proven. Iterate after we have it running, not before.
- [ ] **Step 3: Add the Nav-specific appendix**
  - What: at the bottom of the file, after the upstream body, add a `## Nav-Specific Notes` section with three items: (a) the spec lives at `docs/nd/specifications/<Day-Month-DD-YYYY>-<topic>-design.md` (engine-internal per spec §1.1), (b) profile-level `brainstorm.skip_for_prototype: true` permits skipping for prototype mode only, (c) self-review checklist must produce zero placeholders before handoff to `/architecture`.
- [ ] **Step 4: Verify the SKILL is parseable as a Nav skill**
  - Run: `head -5 skills/brainstorm/SKILL.md` — confirm frontmatter is valid YAML with `name: brainstorm`
  - Expected: frontmatter present, name field set
- [ ] **Step 5: Commit**
```bash
git add skills/brainstorm/SKILL.md
git commit -m "feat(skill): port /brainstorm from superpowers brainstorming SKILL.md"
```

## Task 0.3: Author `skills/brainstorm/templates/spec-scaffold.md` — the per-section scaffold

**Files:**
- Create: `skills/brainstorm/templates/spec-scaffold.md`

- [ ] **Step 1: Author the scaffold**
  - What: a single markdown file with section headers for each design dimension the upstream procedure covers: Problem, Goal, Non-goals, Design (with subsections Architecture / Data flow / Error handling / Testing), Acceptance criteria, Alternatives considered, Sources. Each section is empty with a one-line prompt describing what goes there. No fabricated content.
- [ ] **Step 2: Verify the scaffold is referenced from the SKILL**
  - Run: `grep -n "templates/spec-scaffold" skills/brainstorm/SKILL.md`
  - Expected: at least one match (the SKILL body references the scaffold path)
- [ ] **Step 3: Commit**
```bash
git add skills/brainstorm/templates/spec-scaffold.md
git commit -m "feat(skill): add spec-scaffold template for /brainstorm"
```

## Task 0.4: Wire `/brainstorm` into the project — CLAUDE.md, `.claude-plugin/plugin.json`

**Files:**
- Modify: `CLAUDE.md` — add `/brainstorm` to the Skills list (alphabetical, before `/goal`)
- Modify: `.claude-plugin/plugin.json` — add a placeholder entry for the brainstorm skill (the agentskills.io manifest is added in Slice 2; this is just the entry)

- [ ] **Step 1: Update CLAUDE.md**
  - Run: insert a line `- \`/brainstorm\` — clarify intent, write spec section-by-section with inline approval` between `## Skills` and the existing `- \`/goal\` — intake, clarify, write contract` line.
  - Verify: `grep -n "brainstorm" CLAUDE.md`
  - Expected: 1 match in the Skills section
- [ ] **Step 2: Update plugin.json**
  - Run: add a `"skills"` array entry referencing the new skill path. Keep the existing PreToolUse hook untouched.
  - Verify: `python3 -c "import json; json.load(open('.claude-plugin/plugin.json'))"` — must not raise
  - Expected: clean JSON parse
- [ ] **Step 3: Commit**
```bash
git add CLAUDE.md .claude-plugin/plugin.json
git commit -m "chore(skill): wire /brainstorm into CLAUDE.md and plugin manifest"
```

## Task 0.5: Smoke test — run `/brainstorm` against three fixture goals; assert ≥3 clarifying questions and zero-placeholder specs

**Files:**
- Create: `tools/test_brainstorm.sh`

- [ ] **Step 1: Author the smoke script**
  - What: a bash script that creates three fixture goals (a feature, a refactor, a bugfix — one per common taxonomy), invokes `/brainstorm` against each in a mock-friendly way (we capture the questions it would ask by reading the SKILL procedure and asserting it specifies "ask one question at a time" for each, and asserting the spec-scaffold template has no placeholders after the founder fills it).
  - Important: this is a *structural* smoke (the SKILL says it does the right thing), not a behavior smoke (we don't actually run the LLM here — Slice 3's headless invocation is what lets us do behavior smokes later).
- [ ] **Step 2: Run the smoke**
  - Run: `bash tools/test_brainstorm.sh`
  - Expected: exit 0, "3 fixtures, 0 placeholders" printed
- [ ] **Step 3: Commit**
```bash
git add tools/test_brainstorm.sh
git commit -m "test(skill): smoke for /brainstorm structural conformance (AC-10)"
```
