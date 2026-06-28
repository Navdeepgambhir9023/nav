# Nav Loop Engine Test Suite

Real tests for the loop engine components. Spawn Claude Code in another terminal to test interactive skills.

## Structure

```
.test/
├── runner.sh              # Test runner framework
├── cases/
│   ├── wave-analyzer/     # Wave construction tests
│   ├── journal-vocab/     # Journal event vocabulary tests
│   ├── loop-state/        # State persistence tests
│   ├── memory-hooks/      # Memory layer tests
│   └── pipeline-integration/ # End-to-end integration tests
└── harness/               # Shared test harness utilities
```

## Running Tests

```bash
# Run all tests
.test/runner.sh

# Run specific suite
.test/runner.sh wave-analyzer

# Run with verbose output
.test/runner.sh -v pipeline-integration
```

## Test Categories

### Wave Analyzer (wave-analyzer/)
Tests the three dependency signals and wave construction algorithm.
- `produces-consumes.sh` — Signal 1: topological dependency
- `depends-on.sh` — Signal 2: explicit override
- `scope-paths.sh` — Signal 3: file-level safety net
- `parallel-eligibility.sh` — Disjoint scope + no unsatisfied consumes
- `cycles.sh` — Cycle detection and BLOCKED:CYCLE reporting
- `worked-example.sh` — React-JS → Next/TypeScript migration waves

### Journal Vocabulary (journal-vocab/)
Tests that journal events match the canonical enum.
- `event-schema.sh` — Each event type has correct payload schema
- `lifecycle-order.sh` — Events fire in correct lifecycle order
- `emit-and-parse.sh` — Events round-trip through parse

### Loop State (loop-state/)
Tests state persistence and resume.
- `state-schema.sh` — state.json schema validation
- `resume-from-crash.sh` — Resume from persisted state
- `checkpoint-restore.sh` — Checkpoint snapshot and restore
- `budget-ledger.sh` — Token/loop/retry budget tracking

### Memory Hooks (memory-hooks/)
Tests the engine memory layer integration.
- `rules-apply.sh` — Rules from rules.md are enforced
- `mistakes-logged.sh` — Mistakes are appended to mistakes.nav
- `patterns-append.sh` — Patterns are appended to patterns.md
- `debt-harvest.sh` — nav: markers are harvested to debt.nav

### Pipeline Integration (pipeline-integration/)
End-to-end tests of the full loop cycle.
- `goal-active-gate.sh` — /loop blocks when no active goal
- `two-signals-before-advance.sh` — Executor + reviewer + verifier
- `mechanical-verification-gate.sh` — verification_commands must pass
- `drift-check.sh` — Drift detection on every restart
- `full-goal-cycle.sh` — Complete ACTIVE → CLOSED cycle
