---
name: kb-re-structure
description: Use when the {OWNER} has dumped free-form notes (Markdown, text, or pasted prose) into a folder and wants them reorganized into the canonical `kb/` structure (product / architecture / rules / glossary / decisions). Reads the dumped files, classifies each chunk, and writes them into the right `kb/*.md` file. Idempotent — re-running merges new content without overwriting existing curated sections.
version: 1
tags: [kb, restructure]
entrypoints: [kb_restructure]
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

# /kb-re-structure — Organize Dumped Notes into the KB

{OWNER}s think in streams; agents think in structured files. This
skill is the bridge: take a folder of free-form dumped notes (often
named `dump/`, `notes/`, `inbox/`, or just a set of files pasted into
the conversation) and reorganize them into the canonical KB layout.

<HARD-GATE>
CONSTRAINTS (Must follow):
- Do NOT delete the source dumps — move or rename them to `kb/.archive/<date>-<original-folder>/`. The {OWNER}'s raw words are evidence; never throw them away.
- Do NOT silently rewrite existing curated KB sections. If a section already has {OWNER}-written content, append below it with a clear `## <date>: imported from <filename>` marker.
- Do NOT invent content the {OWNER} did not write. If a dumped file is ambiguous, ask before classifying it.
- Do NOT touch `.loop/memory/` — that's engine scar tissue, not product description.
</HARD-GATE>

## Anti-Pattern: "The Silent Reorganizer"

The worst version of this skill silently mutates the {OWNER}'s KB and
loses information. Every run must (a) preserve the source files in
`.archive/`, (b) clearly mark imported content with date and source,
and (c) surface every classification decision to the {OWNER} for
review before finalizing. Speed is not the goal — fidelity is.

## Process Summary

1. **Locate the dump folder** — arg path, or scan common locations (`dump/`, `notes/`, `inbox/`, `kb-dump/`).
2. **Inventory** — list every file in the dump; for each, count lines and identify likely format (markdown, plain text, mixed).
3. **Classify** — for each chunk (file or section), decide: which of the five canonical KB files does it belong to?
4. **Confirm with {OWNER}** — present the proposed classification as a table; wait for approval before writing.
5. **Archive sources** — `mv` (or copy) dump files to `kb/.archive/<timestamp>-<original-name>/`.
6. **Merge into KB** — append to each target file under a clearly-marked section with date and source attribution.
7. **Report** — show what was archived, what was merged where, and any chunks left unclassified for the {OWNER} to handle manually.

## Checklist

### 1. Locate Dump Folder
1. **If args[0] is a path** — use it.
2. **Else scan** for any of `dump/`, `notes/`, `inbox/`, `kb-dump/` at repo root.
3. **Else ask** the {OWNER} where the dumped notes live. Do not guess.

### 2. Inventory
4. **List every file** in the chosen folder, recursively. Record: filename, line count, detected format (markdown headings present? bullet lists? code blocks? plain prose?).
5. **Group files** by likely topic if multiple files seem related (e.g., a notes folder with 10 files about the same product).

### 3. Classify
6. **For each file or section**, assign a target KB file:
   - Mentions of "what this is", "users", "features", "scope" → `product.md`
   - Mentions of "components", "data flow", "modules", "stack" → `architecture.md`
   - Mentions of "must", "never", "always", "rule", "policy" → `rules.md`
   - Mentions of terminology, definitions, "X means Y", acronyms → `glossary.md`
   - Mentions of "we chose X because", "rejected Y", "tradeoff", "ADR" → `decisions.md`
   - Cannot classify → flag for {OWNER} review
7. **Build a classification table** — file → target KB file → first 1-line summary → confidence (high/medium/low).
8. **Surface to {OWNER}** — print the table; ask for confirmation or adjustments before writing.

### 4. Archive Sources
9. **Create `kb/.archive/<UTC-timestamp>-<original-folder-name>/`** at repo root.
10. **Move (or copy if {OWNER} prefers) all source files** into the archive folder. Preserve filenames.
11. **Write an `ARCHIVE_INDEX.md`** in the archive folder listing every file archived, its original size, and its KB destination.

### 5. Merge into KB
12. **For each target KB file** with one or more assigned sources:
    - Read the current target file
    - Find the right insertion point (end of file, or under a related existing heading)
    - Append a clearly-marked section:
      ```markdown

      ---

      ## Imported YYYY-MM-DD from <filename>

      <content>

      ```
    - If the content is itself multi-section (e.g., 5 paragraphs spanning 3 KB targets), split it at the section/heading boundary and merge each part under the right target with the same attribution.

### 6. Report
13. **Print a final report:**
    - Files archived (count + paths)
    - Files merged into which KB targets (mapping table)
    - Files left unclassified (need {OWNER} attention)
    - Any classification decisions the {OWNER} adjusted during the approval step

## Process Flow

```dot
digraph kb_re_structure {
    "Locate dump folder" [shape=box];
    "Inventory files" [shape=box];
    "Classify chunks → KB targets" [shape=box];
    "{OWNER} approves?" [shape=diamond];
    "Re-classify per feedback" [shape=box];
    "Archive sources to kb/.archive/" [shape=box];
    "Merge into KB targets with attribution" [shape=box];
    "Print final report" [shape=doublecircle];

    "Locate dump folder" -> "Inventory files";
    "Inventory files" -> "Classify chunks → KB targets";
    "Classify chunks → KB targets" -> "{OWNER} approves?";
    "{OWNER} approves?" -> "Re-classify per feedback" [label="changes"];
    "{OWNER} approves?" -> "Archive sources to kb/.archive/" [label="yes"];
    "Re-classify per feedback" -> "{OWNER} approves?";
    "Archive sources to kb/.archive/" -> "Merge into KB targets with attribution";
    "Merge into KB targets with attribution" -> "Print final report";
}
```

**The terminal state is the printed report.**

## Archive Format

```
kb/.archive/
  2026-06-20T18-30-00-dump/
    ARCHIVE_INDEX.md        # listing every file archived + destination
    original-file-1.md
    original-file-2.md
    ...
```

`ARCHIVE_INDEX.md` format:

```markdown
# Archive Index

**Archived at:** <UTC timestamp>
**Source folder:** <original path>
**Total files:** <count>

| File | Lines | Format | KB Destination |
|---|---|---|---|
| intro.md | 42 | markdown | product.md |
| stack.md | 18 | markdown | architecture.md |
| vocab.md | 7 | markdown | glossary.md |
| rambling.txt | 200 | plain | (unclassified — needs review) |
```

## Attribution Marker

When merging into an existing KB file, every imported section starts
with this marker:

```markdown
---

## Imported YYYY-MM-DD from <filename>

<content from source>
```

The dashed rule separates imported content from {OWNER}-curated
content above it. The date and filename make provenance traceable.

## Self-Review Checklist

After running:

1. **Sources archived** — every input file has a copy in `kb/.archive/`.
2. **No deletions** — original dump folder is empty after the move; archive folder has every file.
3. **No silent overwrites** — every existing curated section in the target KB files is intact; new content was appended under attribution.
4. **Classification fidelity** — every imported chunk went to a KB target that matches its content. If unsure, flagged for {OWNER}.
5. **ARCHIVE_INDEX.md** exists and lists every file with destination.

## Red Flags — STOP

- About to delete the source dump without archiving.
- About to overwrite an existing KB section without preserving the {OWNER}'s original content.
- About to classify content into a wrong KB target because it's faster.
- About to invent classifications for ambiguous content instead of asking the {OWNER}.
- About to touch `.loop/memory/` (that's engine scar tissue, not product description).

## Relationship to Other Skills

| Skill | When it runs | Relationship |
|---|---|---|
| `/kb-init` | {OWNER} sets up a new project | Creates the empty KB scaffold; doesn't fill it |
| `/kb-re-structure` | {OWNER} dumps notes, invokes to organize | This skill — fills KB from {OWNER}'s raw content |
| `/loop` | At every goal CLOSE | Step 24b may add new content directly to KB files; this skill handles bulk reorganization only |

## The Bottom Line

**{OWNER} dumps are evidence, not noise. `/kb-re-structure` preserves
them in `.archive/`, classifies them into the canonical KB structure,
and attributes every merged section with date and source.**

The skill that silently overwrites the {OWNER}'s curated KB is the
skill that gets uninstalled. This one preserves everything, asks when
unsure, and marks its work.