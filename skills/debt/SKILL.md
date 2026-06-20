---
name: debt
description: >
  Harvest every `ponytail:` comment in the codebase into
  `.loop/memory/debt.nav` so deliberate shortcuts and deferrals get
  tracked instead of rotting into "later means never". Use when the
  user says "ponytail debt", "/debt", "what did we defer", "list the
  shortcuts", "debt ledger", or "what did we mark to do later". One-shot
  report, idempotent re-run (won't re-append entries that already exist
  for the same file:line).
---

# /debt — Harvest Ponytail Shortcuts Into the Ledger

Every deliberate shortcut from the Ladder (`kb/principles.md`) is marked
inline with a `ponytail:` comment naming its ceiling and upgrade path.
This skill collects those markers into one ledger so a deferral can't
quietly become permanent.

`<HARD-GATE>`
CONSTRAINTS (Must follow):
- Do NOT modify source files — read-only scan.
- Do NOT delete or rewrite `debt.nav` entries — append-only.
- Do NOT skip `no_trigger` markers — they are the rot-risk signal and must be flagged.
- Do NOT cross repo boundaries — only files inside `$REPO_ROOT`.
`</HARD-GATE>`

## Anti-Pattern: "The Quietly Rotting Shortcut"

A `ponytail:` comment without an upgrade path is a TODO in disguise.
Without `/debt`, every shortcut stays visible only at its file:line —
fine for one or two, invisible at scale. `/debt` makes the aggregate
visible: how many shortcuts, where, how many are missing triggers, what
the most common ceilings are.

## Process Summary

1. **Detect repo root** — walk up from cwd looking for `.git/` or `.claude/`.
2. **Scan source** — `grep -rnE '(^|\s)(#|//|/\*|--|;)\s*ponytail:' .` skipping `.git`, `node_modules`, `dist`, `build`, `.loop`, evidence directories.
3. **Parse each hit** — extract `file`, `line`, raw comment, ceiling (text before the comma), upgrade path (text after).
4. **Dedup** — read `.loop/memory/debt.nav`; skip entries that already exist for the same `file:line` (idempotent re-run).
5. **Classify** — for each new entry: `no_trigger: true` if ceiling or upgrade is missing or empty; otherwise `no_trigger: false`.
6. **Append** — write new entries to `debt.nav` (one JSON per line, append-only). Assign IDs `D-NNN` continuing from `index.last_debt_id`.
7. **Update index** — bump `debt_count` and `last_debt_id` in `.loop/memory/index.json`.
8. **Report** — print total scanned, total new, total skipped (already-tracked), no-trigger count, top ceilings.

## Checklist

### 1. Detect Repo Root
1. **Walk up** from cwd looking for `.git/` or `.claude/` directory.
2. **Set `REPO_ROOT`** for the rest of the checklist.

### 2. Scan Source
3. **Run grep:**
   `grep -rnE '(^|\s)(#|//|/\*|--|;)\s*ponytail:' "$REPO_ROOT" \
     --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=dist \
     --exclude-dir=build --exclude-dir=evidence`
   Note: do NOT exclude `.loop/` — goal source files live under
   `.loop/goals/<goal-id>/src/` and contain the markers we want to
   harvest. Do exclude `.loop/memory/` and `.loop/registry.json` etc.
   (engine state, not source). Use a more targeted exclusion if the
   shell grep supports it: `--exclude-dir=memory` (note: not all
   greps support per-subdir exclusion; in that case post-filter to
   drop paths starting with `.loop/memory/` or `.loop/active`).
4. **Filter hits** — drop lines that don't match the comment-marker convention (e.g., prose mentioning "ponytail:" without being a code comment). Drop lines in `.loop/memory/` (the mistake/debt ledgers themselves may reference the word).
5. **For each surviving hit:** record `{file, line, raw}`.

### 3. Parse Each Hit
6. **Strip the comment prefix** (`#`, `//`, `/*`, `--`, `;`) and surrounding whitespace.
7. **Strip the `ponytail:` marker** itself.
8. **Split on the first comma:**
   - `ceiling` = text before the first comma (trimmed)
   - `upgrade_path` = text after the first comma (trimmed)
9. **Empty ceiling or empty upgrade_path** → mark `no_trigger: true`.
10. **Special case** — bare `ponytail: <single phrase>` (no comma at all): treat the whole phrase as the ceiling, `upgrade_path` is empty, `no_trigger: true`.

### 4. Dedup
11. **Read `debt.nav`** — for each existing entry, extract `file:line`.
12. **Build `seen_keys` set.**
13. **Drop parsed hits whose `file:line` is already in `seen_keys`** — these are re-runs of the same shortcut.

### 5. Classify
14. **For each new (non-deduplicated) hit:**
    - `id`: `D-NNN` where NNN = (current `last_debt_id` integer) + 1, in scan order
    - `ts`: current UTC timestamp
    - `goal_id`: if the file path contains `.loop/goals/<goal-id>/`, extract it; otherwise `null`
    - `file`: relative path from `REPO_ROOT`
    - `line`: integer
    - `ceiling`: parsed ceiling (may be empty)
    - `upgrade_path`: parsed upgrade path (may be empty)
    - `no_trigger`: boolean
    - `raw`: the original comment text (verbatim from source)
    - `tags`: array derived from ceiling keywords (e.g., "O(n^2)", "global", "single-call", "naive")

### 6. Append
15. **For each classified entry:** append a JSON line to `debt.nav`.
16. **Update `.loop/memory/index.json`:**
    - `debt_count` += new entries
    - `last_debt_id` = max assigned `D-NNN`
    - `last_updated` = current UTC timestamp

### 7. Report
17. **Print the report:**
    ```
    /debt report
    ────────────
    Scanned:      <N> files with ponytail: markers
    New entries:  <M>
    Already tracked: <K>
    No-trigger (rot risk): <R>
    
    Top ceilings:
      1. <ceiling phrase> × <count>
      2. ...
    
    New entries:
      <id>  <file>:<line>  ceiling="..."  upgrade="..."
      ...
    
    No-trigger entries (must add upgrade path or delete):
      <id>  <file>:<line>  raw=<comment text>
      ...
    ```

## Process Flow

```dot
digraph debt {
    "Detect repo root" [shape=box];
    "Scan for ponytail: markers" [shape=box];
    "Parse each hit (ceiling + upgrade)" [shape=box];
    "Read existing debt.nav" [shape=box];
    "Drop already-tracked (dedup)" [shape=box];
    "Classify no_trigger flag" [shape=box];
    "Append new entries to debt.nav" [shape=box];
    "Update index.json" [shape=box];
    "Print report" [shape=doublecircle];

    "Detect repo root" -> "Scan for ponytail: markers";
    "Scan for ponytail: markers" -> "Parse each hit (ceiling + upgrade)";
    "Parse each hit (ceiling + upgrade)" -> "Read existing debt.nav";
    "Read existing debt.nav" -> "Drop already-tracked (dedup)";
    "Drop already-tracked (dedup)" -> "Classify no_trigger flag";
    "Classify no_trigger flag" -> "Append new entries to debt.nav";
    "Append new entries to debt.nav" -> "Update index.json";
    "Update index.json" -> "Print report";
}
```

**The terminal state is the printed report.**

## Comment Conventions Accepted

The scanner accepts the most common comment markers:

| Language family | Markers |
|---|---|
| Shell / Python / Ruby / YAML / TOML / INI | `#` |
| C / C++ / Go / Java / JavaScript / TypeScript / Rust | `//`, `/* */` |
| SQL / Lua / Haskell | `--`, `--` |
| Lisp / Clojure | `;` |
| HTML / XML | `<!-- -->` |

If a stack uses a marker not in this list, add it to the regex in
step 3. Do not invent conventions outside this list — consistency
matters more than coverage.

## Canonical Examples

```js
// ponytail: single-call inline. only inline when callsite count == 1
// ponytail: O(n^2) scan, switch to indexed lookup when n > 10k
// ponytail: global lock, per-account lock if throughput matters
// ponytail: this exists
/* ponytail: assumes sorted input, validate at entry if input becomes user-controlled */
```

```python
# ponytail: single-call inline, extract when called twice
# ponytail: hardcoded path, make configurable when reused
```

```sql
-- ponytail: no index, add when row count > 100k
```

A `ponytail:` comment with only a ceiling and no upgrade path is a
**no-trigger** marker. The /debt report flags these as rot risk.
Re-run the marker with `ponytail: <ceiling>, <upgrade>` to clear.

## Self-Review Checklist

After running:

1. **No duplicates** — every `file:line` in `debt.nav` is unique.
2. **IDs sequential** — `D-001`, `D-002`, ... with no gaps from re-runs.
3. **`no_trigger` flag set correctly** — entries with missing ceiling OR upgrade are flagged.
4. **`index.json` updated** — `debt_count` matches `debt.nav` line count; `last_debt_id` is the highest assigned.
5. **No source files modified** — read-only scan.
6. **Report printed** — counts and top ceilings visible.

## Red Flags — STOP

- About to modify a source file because a `ponytail:` comment looks wrong.
- About to delete an entry from `debt.nav` because it's "out of date" — that's what `/loop` step 24a-pre is for (resolve via a new goal, not retroactive deletion).
- About to invent an upgrade path for a `no_trigger` entry — that's the founder's call. Just flag it.
- About to scan `.loop/` or `evidence/` directories — those are engine state, not source.

## Relationship to Other Skills

| Skill | When it runs | Relationship |
|---|---|---|
| `/debt` | Founder invokes or `/loop` step 24a-pre dispatches | Harvests ponytail: comments; appends to `debt.nav` |
| `meta-review` | `/loop` step 24a | Reads `mistakes.nav` (what broke) — orthogonal to debt |
| `/loop` step 24a-pre | Before META-REVIEW at every goal CLOSE | Dispatches `/debt` so the goal's shortcuts are harvested before reflection |
| `/loop` step 24b (KB UPDATE) | After META-REVIEW | Updates `kb/principles.md` if the goal introduced a new principle pattern |

## The Bottom Line

**A shortcut is a promise: "we'll come back to this when X." Without
the promise being recorded, the shortcut becomes a bug. `/debt` is
the receipt.**

The skill that silently edits source to "fix" ponytail: comments is
the skill that breaks the contract. Read, parse, append, report. The
founder decides what to do with rot-risk entries — not this skill.