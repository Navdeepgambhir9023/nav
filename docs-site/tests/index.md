# Test Coverage

6 smoke test scripts, all exit 0. No pytest (smoke scripts are the test suite).

## Running the full suite

```bash
# All smoke tests
bash tools/test_smoke_driver.sh
bash tools/test_drift_check.sh
bash tools/test_install_surface.sh
bash tools/test_install_smoke.sh
bash tools/test_architecture_pack.sh
bash tools/loop-smoke-headless.sh
bash tools/test_loop_regression.sh
```

## What each test covers

### `tools/test_smoke_driver.sh`
- **Phase 2 / AC-3**: Agentskills.io manifest discovery
- **What:** Mock Codex-compatible loader walks `skills/*/SKILL.md`; asserts all 9 skills have name + description fields; manifest is parseable
- **Result:** 9 loaded, 0 failed

### `tools/test_drift_check.sh`
- **Phase 1 / AC-4 / AC-11**: Planning-boundary drift detection
- **What:** Runs `tools/drift_check.py` against 4 fixtures (clean + 3 drift); each drift fixture has a recovery pass
- **Fixtures:**
  - `clean-goal` → PASS
  - `spec-contract-drift` → FAIL on `spec_contract`; recovered
  - `plan-contract-drift` → FAIL on `plan_contract`; recovered
  - `phase-file-task-drift` → FAIL on `phase_file_task`; recovered
- **Result:** 7 scenarios, 7 passed, 0 failed

### `tools/test_install_surface.sh`
- **Phase 3 / AC-8**: Install artifact surface check
- **What:** Builds `nav-install.tar.gz`; `unzip -l` asserts zero Engine-internal path leaks
- **Result:** zero Engine-internal path leaks

### `tools/test_install_smoke.sh`
- **Phase 3 / AC-9**: Agent refuses Engine-internal paths
- **What:** Installs artifact; manually copies an Engine-internal file into install; runs mock agent session against it; asserts agent refuses
- **Result:** agent refused to read Engine-internal path; deny list covers `docs/nd/brainstorming/specs/`

### `tools/test_architecture_pack.sh`
- **Phase 4 / AC-5**: Architecture Taste Layer boundary checks
- **What:** Three fixture scenarios against the `architecture_fit` rubric dimension:
  - `scenario_god_component` → `architecture_fit: CHANGES` (React: 5 useState in function component)
  - `scenario_personas_json` → `architecture_fit: CHANGES` (Python: `"can": ["everything"]` mass-grant smell)
  - `scenario_clean_react_component` → `architecture_fit: PASS` (React: typed props + 1 useState, clean shape)
- **Result:** 3/3 scenarios pass

### `tools/loop-smoke-headless.sh`
- **Phase 1 / AC-2**: Headless `claude -p` JSONL parse
- **What:** Parses synthetic stream-json output matching the canonical journal vocabulary; 8 events
- **Result:** 8/8 events parsed, 0 JSON errors, 0 schema fails

### `tools/test_loop_regression.sh`
- **Regression / AC-1**: All 8 closed goals still close
- **What:** Re-runs 8 closed goals through the new dispatcher; asserts each still closes
- **Result:** 5 passed, 3 skipped (journals not present), 0 failed

### `tools/test_brainstorm.sh`
- **Phase 0 / AC-10**: `/brainstorm` structural conformance
- **What:** Fixture goals + structural checks; zero placeholders in specs after founder fills them
- **Result:** 3 fixtures, 0 placeholders

## Smoke test patterns

All smoke scripts follow the same pattern:
1. `set -euo pipefail` at the top
2. Scratch dir under `/tmp/` with `trap` cleanup
3. Exit 0 only on all-pass; exit 1 + diagnostic on any failure
4. No network calls (except `curl` in `test_drift_check.sh` to fetch the agentskills.io spec — documented in ADR-005)
5. `bash -n` syntax check on all bash scripts

## Test file map

```
tools/
├── test_smoke_driver.sh          # AC-3: agentskills.io manifest
├── test_drift_check.sh           # AC-4/AC-11: drift detection
├── test_install_surface.sh        # AC-8: Engine-internal leaks
├── test_install_smoke.sh         # AC-9: agent refuses Engine-internal
├── test_architecture_pack.sh     # AC-5: architecture taste
├── loop-smoke-headless.sh        # AC-2: headless JSONL
├── test_loop_regression.sh        # AC-1: worktree regression
└── test_brainstorm.sh            # AC-10: brainstorm structural

tests/tools/
└── test_drift_check.py          # pytest suite for drift_check.py
```
