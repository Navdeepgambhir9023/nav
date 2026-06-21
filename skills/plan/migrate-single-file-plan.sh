#!/usr/bin/env bash
# migrate-single-file-plan.sh — convert one goal's legacy plan.md to the
# new plan/ folder shape. Idempotent: re-running on an already-migrated
# goal is a no-op. Preserves the original plan.md as plan.md.legacy.
#
# Usage: migrate-single-file-plan.sh <goal-id>
#        migrate-single-file-plan.sh <goal-id> --force  (re-migrate from .legacy)
#
# What it does:
#   1. Reads .loop/goals/<id>/plan.md (or plan.md.legacy if --force)
#   2. Parses YAML frontmatter (schema: 1) and prose body via python3+yaml
#   3. Writes .loop/goals/<id>/plan/00-overview.md (schema: 2, +phase_file)
#   4. Writes one .loop/goals/<id>/plan/NN-<phase-slug>.md per task
#      with a 4-step phase (apply → verify → commit → update tracking).
#      Legacy acceptance/approach/risk text is preserved verbatim.
#   5. Writes .loop/goals/<id>/plan/tracking.md
#   6. Renames the original plan.md to plan.md.legacy (reversible)
#   7. Prints a one-line summary
#
# Idempotency:
#   - If plan/ already exists, refuse and exit 0 unless --force
#   - plan.md.legacy is the recovery point

set -euo pipefail

GOAL_ID="${1:-}"
FORCE="false"

if [[ -z "$GOAL_ID" ]]; then
  echo "Usage: $0 <goal-id> [--force]" >&2
  exit 2
fi
if [[ "${2:-}" == "--force" ]]; then
  FORCE="true"
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
GOAL_DIR="$REPO_ROOT/.loop/goals/$GOAL_ID"
PLAN_DIR="$GOAL_DIR/plan"
PLAN_MD="$GOAL_DIR/plan.md"
PLAN_LEGACY="$GOAL_DIR/plan.md.legacy"

# Sanity: goal must exist
if [[ ! -d "$GOAL_DIR" ]]; then
  echo "ERROR: goal directory not found: $GOAL_DIR" >&2
  exit 1
fi

# Sanity: not already migrated (unless --force)
if [[ -d "$PLAN_DIR" && "$FORCE" != "true" ]]; then
  echo "SKIP: $PLAN_DIR already exists. Pass --force to re-migrate from .legacy."
  exit 0
fi

# Decide source: plan.md (first run) or plan.md.legacy (--force re-migration)
SOURCE="$PLAN_MD"
if [[ ! -f "$SOURCE" && -f "$PLAN_LEGACY" && "$FORCE" == "true" ]]; then
  SOURCE="$PLAN_LEGACY"
fi
if [[ ! -f "$SOURCE" ]]; then
  echo "ERROR: no plan.md or plan.md.legacy found at $GOAL_DIR" >&2
  exit 1
fi

# If --force, remove the existing plan/ folder
if [[ "$FORCE" == "true" && -d "$PLAN_DIR" ]]; then
  rm -rf "$PLAN_DIR"
fi

mkdir -p "$PLAN_DIR"

# Delegate the YAML+body parsing and the file writing to python3+yaml.
# This is more reliable than awk/sed for nested multi-line block scalars.
SOURCE_PATH="$SOURCE"
GOAL_ID="$GOAL_ID"
PLAN_DIR_PATH="$PLAN_DIR"
FORCE_MOVE_LEGACY="false"
if [[ "$SOURCE" == "$PLAN_MD" ]]; then
  FORCE_MOVE_LEGACY="true"
fi

python3 - "$SOURCE_PATH" "$GOAL_ID" "$PLAN_DIR_PATH" "$FORCE_MOVE_LEGACY" <<'PYEOF'
import sys
import os
import re
import yaml
from datetime import date

source_path, goal_id, plan_dir_path, force_move_legacy = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

with open(source_path, 'r') as f:
    raw = f.read()

# Split YAML frontmatter from body
m = re.match(r'^---\n(.*?)\n---\n?(.*)$', raw, re.DOTALL)
if not m:
    print(f"ERROR: no YAML frontmatter found in {source_path}", file=sys.stderr)
    sys.exit(1)
frontmatter_text = m.group(1)
body_text = m.group(2)

fm = yaml.safe_load(frontmatter_text)
if not isinstance(fm, dict):
    print(f"ERROR: frontmatter did not parse to a dict", file=sys.stderr)
    sys.exit(1)

# Extract top-level fields with sensible defaults
status = fm.get('status', 'PROPOSED')
version = fm.get('version', 1)
created = fm.get('created', date.today().isoformat())
estimated_waves = fm.get('estimated_waves', 1)
ri = fm.get('resources_impact', {}) or {}
hours = ri.get('hours', 0)
tokens = ri.get('tokens', 0)
tasks = fm.get('tasks', []) or []

if not tasks:
    print(f"ERROR: no tasks found in frontmatter of {source_path}", file=sys.stderr)
    sys.exit(1)

# Derive the goal title from the first H1 in the body, fall back to "Plan for <id>"
title_match = re.search(r'^#\s+(.+)$', body_text, re.MULTILINE)
title = title_match.group(1).strip() if title_match else f"Plan for {goal_id}"

def slugify(s):
    s = re.sub(r'[^a-zA-Z0-9]+', '-', s)
    s = re.sub(r'^-|-$', '', s)
    return s.lower()[:40] or 'task'

# --- Write 00-overview.md ---
overview_lines = []
overview_lines.append('---')
overview_lines.append(f'goal_id: {goal_id}')
overview_lines.append('schema: 2')
overview_lines.append(f'status: {status}')
overview_lines.append(f'version: {version}')
overview_lines.append(f'created: {created}')
overview_lines.append(f'estimated_waves: {estimated_waves}')
overview_lines.append('resources_impact:')
overview_lines.append(f'  hours: {hours}')
overview_lines.append(f'  tokens: {tokens}')
overview_lines.append('tasks:')

phases_index = []  # for the body's Phases Index section

for idx, task in enumerate(tasks, start=1):
    task_id = task.get('id', f'T{idx}')
    task_title = task.get('title', f'Task {idx}')
    phase_num = f'{idx:02d}'
    phase_slug = slugify(task_title)
    phase_file = f'{phase_num}-{phase_slug}.md'

    # Build the task block. We emit each field in a stable order so the
    # resulting YAML is clean. Block scalars use '|' notation to preserve
    # newlines in multi-line strings.
    overview_lines.append(f'  - id: {task_id}')
    overview_lines.append(f'    title: {task_title}')
    overview_lines.append(f'    phase_file: {phase_file}')
    if task.get('scope_paths'):
        overview_lines.append('    scope_paths:')
        for sp in task['scope_paths']:
            overview_lines.append(f'      - {sp}')
    else:
        overview_lines.append('    scope_paths: []')
    if task.get('produces'):
        overview_lines.append('    produces:')
        for p in task['produces']:
            overview_lines.append(f'      - {p}')
    else:
        overview_lines.append('    produces: []')
    if task.get('consumes'):
        overview_lines.append('    consumes:')
        for c in task['consumes']:
            overview_lines.append(f'      - {c}')
    else:
        overview_lines.append('    consumes: []')
    overview_lines.append('    depends_on: []')
    overview_lines.append(f'    parallelizable: {str(task.get("parallelizable", True)).lower()}')
    # acceptance / approach / risk as block scalars
    for field in ('acceptance', 'approach', 'risk'):
        val = (task.get(field) or '').strip()
        if val:
            overview_lines.append(f'    {field}: |')
            for line in val.splitlines():
                overview_lines.append(f'      {line}')
        else:
            overview_lines.append(f'    {field}: ""')
    if task.get('covers_criteria'):
        overview_lines.append('    covers_criteria:')
        for c in task['covers_criteria']:
            overview_lines.append(f'      - {c}')
    else:
        overview_lines.append('    covers_criteria: []')

    phases_index.append((idx, task_title, phase_file))

overview_lines.append('---')
overview_lines.append('')
overview_lines.append(f'# {title}')
overview_lines.append('')
overview_lines.append(f'> **Migrated from legacy `plan.md`** on {date.today().isoformat()}. The original is preserved at `plan.md.legacy`. The next `/plan` run on this goal should re-author the phase files with proper TDD step shape — this migration preserves the legacy acceptance / approach / risk text verbatim.')
overview_lines.append('')
overview_lines.append('**Goal:** (see legacy body below)')
overview_lines.append('')
overview_lines.append('**Architecture:** (see legacy body below)')
overview_lines.append('')
overview_lines.append('**Tech Stack:** (see legacy body below)')
overview_lines.append('')
overview_lines.append('**Phases Index:**')
for idx, task_title, phase_file in phases_index:
    overview_lines.append(f'- [Phase {idx}: {task_title}](./{phase_file})')
overview_lines.append('- [Tracking](./tracking.md)')
overview_lines.append('')
overview_lines.append('## Legacy Body (preserved from plan.md)')
overview_lines.append('')
overview_lines.append(body_text.rstrip())

with open(os.path.join(plan_dir_path, '00-overview.md'), 'w') as f:
    f.write('\n'.join(overview_lines) + '\n')

# --- Write one phase file per task ---
for idx, task in enumerate(tasks, start=1):
    task_id = task.get('id', f'T{idx}')
    task_title = task.get('title', f'Task {idx}')
    phase_num = f'{idx:02d}'
    phase_slug = slugify(task_title)
    phase_file = f'{phase_num}-{phase_slug}.md'

    acceptance = (task.get('acceptance') or '').strip()
    approach = (task.get('approach') or '').strip()
    risk = (task.get('risk') or '').strip()
    scope_paths = task.get('scope_paths', []) or []
    covers = task.get('covers_criteria', []) or []

    files_block = '\n'.join(f'- Create: `{sp}`' if not sp.startswith('.loop/goals/') else f'- Create: `{sp}`' for sp in scope_paths)
    if not files_block:
        files_block = '- (no scope_paths in legacy plan — re-author on next /plan run)'

    covers_line = ', '.join(covers) if covers else '(see 00-overview.md tasks[].covers_criteria)'

    approach_first = approach.splitlines()[0] if approach else 'Apply the change described above.'

    # Indent multi-line acceptance/risk so they render correctly in the
    # markdown bullet. The first line of the block sits next to the
    # "**Acceptance:**" or "**Risk (preserved):**" label; continuation
    # lines need 4 spaces of indent (2 for the sub-bullet, 2 for wrap).
    def indent_block_for_acceptance(s):
        lines = s.splitlines()
        if not lines:
            return ''
        out = [lines[0]]
        for line in lines[1:]:
            if line.strip():
                out.append('    ' + line)
            else:
                out.append('')
        return '\n'.join(out)

    def indent_block_for_risk(s):
        # Risk block lives at the top level (no sub-bullet); 2 spaces of
        # indent is the markdown standard.
        return '\n'.join(('  ' + line) if line.strip() else line for line in s.splitlines())

    acceptance_block = indent_block_for_acceptance(acceptance) if acceptance else '(no acceptance text in legacy plan — re-author on next /plan run)'
    risk_block = indent_block_for_risk(risk) if risk else '(no risk text in legacy plan — re-author on next /plan run)'

    phase_content = f'''# Phase {idx}: {task_title}

> **Migrated from legacy plan.md** on {date.today().isoformat()}. The acceptance / approach / risk text below is preserved verbatim from the legacy plan. The next /plan run on this goal should re-author this file with proper TDD step shape.

## Task {idx}: {task_title}

**Files:**

{files_block}

**Covers criteria:** {covers_line}

- [ ] **Step 1: Apply the change**

  - **What:** {approach_first}
  - **Acceptance:** {acceptance_block}

- [ ] **Step 2: Verify the change**

  - **What:** Confirm the acceptance criteria are met (read the file, run the test, or execute the verification command).

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "feat(<scope>): {task_title}"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for task {idx}. Commit.

**Risk (preserved):**

{risk_block}
'''
    with open(os.path.join(plan_dir_path, phase_file), 'w') as f:
        f.write(phase_content)

# --- Write tracking.md ---
tracking_lines = []
tracking_lines.append(f'# Tracking: {title}')
tracking_lines.append('')
tracking_lines.append(f'> **Migrated from legacy plan.md** on {date.today().isoformat()}. All steps are `- [ ]` because the legacy plan did not carry a tracking ledger. As executors complete steps, they flip the matching `- [ ]` → `- [x]` and commit.')
tracking_lines.append('')
for idx, task in enumerate(tasks, start=1):
    task_title = task.get('title', f'Task {idx}')
    phase_num = f'{idx:02d}'
    phase_slug = slugify(task_title)
    phase_file = f'{phase_num}-{phase_slug}.md'
    tracking_lines.append(f'- [ ] **Phase {idx}: {task_title}** — see [{phase_file}](./{phase_file})')
    tracking_lines.append(f'  - [ ] Task {idx}: {task_title}')
    tracking_lines.append('    - [ ] Step 1: Apply the change')
    tracking_lines.append('    - [ ] Step 2: Verify the change')
    tracking_lines.append('    - [ ] Step 3: Commit')
    tracking_lines.append('    - [ ] Step 4: Update tracking.md')

with open(os.path.join(plan_dir_path, 'tracking.md'), 'w') as f:
    f.write('\n'.join(tracking_lines) + '\n')

# --- Move the source to .legacy if it was plan.md ---
if force_move_legacy == 'true':
    legacy_path = source_path + '.legacy'
    if not os.path.exists(legacy_path):
        os.rename(source_path, legacy_path)
    else:
        # .legacy already exists — keep both, but log it
        print(f'WARN: {legacy_path} already exists; leaving {source_path} in place', file=sys.stderr)

print(f'wrote 00-overview.md ({len(phases_index)} tasks)')
print(f'wrote {len(phases_index)} phase files')
print(f'wrote tracking.md')
PYEOF

echo "MIGRATED: $GOAL_ID"
echo "  plan/             : $PLAN_DIR"
echo "  00-overview.md    : $(wc -l < "$PLAN_DIR/00-overview.md") lines"
echo "  phase files       : $(ls -1 "$PLAN_DIR" | grep -E '^[0-9]+-' | wc -l)"
echo "  tracking.md       : $(wc -l < "$PLAN_DIR/tracking.md") lines"
echo "  plan.md.legacy    : preserved at $PLAN_LEGACY (reversible with: mv $PLAN_LEGACY $PLAN_MD)"
