# Tracking: <Goal Title>

> **Owner:** executor subagents. **Update cadence:** after every step. **Commit:** every update.
>
> This is the live ledger. The phase files (e.g. `01-foo.md`) are the static spec. When the two disagree, `tracking.md` is what `/loop` trusts for resume.
>
> The format is a strict checklist. Do not nest deeper than 3 levels. Do not add prose. Do not reorder items — the wave-analyzer walks this file top-to-bottom.

- [ ] **Phase 1: <Phase Name>** — see [01-<phase-slug>.md](./01-<phase-slug>.md)
  - [ ] Task 1.1: <Task Title>
    - [ ] Step 1: <step summary, 3-7 words>
    - [ ] Step 2: <step summary>
    - [ ] Step 3: <step summary>
    - [ ] Step 4: <step summary>
    - [ ] Step 5: <step summary>
    - [ ] Step 6: <step summary>
    - [ ] Step 7: <step summary>
  - [ ] Task 1.2: <Task Title>
    - [ ] Step 1: ...
    - [ ] Step 2: ...
- [ ] **Phase 2: <Phase Name>** — see [02-<phase-slug>.md](./02-<phase-slug>.md)
  - [ ] Task 2.1: <Task Title>
    - [ ] Step 1: ...
- [ ] **Phase 3: <Phase Name>** — see [03-<phase-slug>.md](./03-<phase-slug>.md)
  - [ ] Task 3.1: <Task Title>
    - [ ] Step 1: ...

## How a Wave Re-Reads This File

When `/loop` restarts (or a task fails and is re-dispatched), the wave-analyzer reads this file. For each task in the current plan:

1. If every step in this task's block is `- [x]`, the task is **done** — skip it.
2. If the first step is `- [ ]` and the rest are also `- [ ]`, the task is **untouched** — dispatch fresh.
3. If the first step is `- [x]` and a later step is `- [ ]`, the task is **partially done** — re-dispatch with the next unchecked step highlighted in the executor's brief.

The executor must therefore flip step checkboxes in order. Skipping ahead is a discipline violation that the wave-analyzer catches and the reviewer subagent flags as `CHANGES`.

## Discipline Rules

- **Never flip a step to `- [x]` without first completing it.** "I'll catch up later" is a pattern that produces false progress and broken resumability.
- **Never edit a phase file from inside `tracking.md` updates.** Phase files are spec. `tracking.md` is state. Keep them separate.
- **Never delete a `- [x]` item.** The audit trail is append-only. If a step needs to be re-done, the executor re-flips it to `- [ ]`, adds a comment in `journal.nav` with the reason, and proceeds.
- **Commit after every step.** `git log` is the second ledger; it survives context loss better than this file does.
