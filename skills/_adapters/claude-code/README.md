# Claude-Code Adapter — Contract

This directory holds the **Claude-Code-specific surface** of Nav's skill
layer. Every artifact here is named, structured, or controlled by the
Claude Code harness. The agentskills.io-conformant skill body lives at
`skills/<name>/SKILL.md`; this adapter is what *talks to the harness*.

The shape of this directory is the contract. A future harness-port
(Codex, Gemini-CLI, Goose, etc.) would live at
`skills/_adapters/<harness>/` with the same shape — same four surfaces,
same surface names, same agent-facing vocabulary. The skill body itself
stays portable.

## What Belongs Here

Anything Claude-Code-specific. If a future Codex adapter could read the
same content unchanged, it does NOT belong here. Four surfaces qualify:

| Surface              | What it is                                          |
|----------------------|-----------------------------------------------------|
| Subagent isolation   | `isolation: worktree` frontmatter on subagent specs |
| Hook events          | `PreToolUse` / `Stop` matcher config and JSON output shapes |
| Permission decisions | `permissionDecision` return shapes (allow/deny/ask/defer) |
| Settings keys        | `permissions.allow`, `permissions.deny`, etc.       |

## What Does NOT Belong Here

- Skill body prose (`## How to /goal`, `<HARD-GATE>` checklists).
- The KB at `kb/`.
- Engine scar tissue at `.loop/memory/`.
- Plan structure, contract schema, executor prompt template.

Those are harness-portable. This adapter only covers what the Claude
Code harness literally has to do.

---

## Surface 1 — Subagent Isolation (`isolation: worktree`)

The primitive that lets `/loop` dispatch parallel tasks without trampling
each other's writes. Today it is referenced in skill prose and in the
executor prompt template; in Slice 2 it remains inline. A future slice
will move the reference here.

### Today (Slice 2, inline)

- **Where:** `skills/loop/SKILL.md` step 11 — *"declare each
  parallel-eligible task as a Claude Code subagent with
  `isolation: worktree`."*
- **Where:** `skills/loop/executor.md` template — the executor runs in
  a worktree assigned by `/loop`.

### Future slice — would move here

- A reference subagent frontmatter snippet:
  ```yaml
  ---
  name: executor
  description: Execute one plan task in isolation.
  isolation: worktree
  ---
  ```
- The harness-level behavior: `isolation: worktree` creates
  `<repo-root>/.claude/worktrees/<task-id>/` on a `worktree-<task-id>`
  branch; auto-cleaned if no changes made.
- Cross-reference from `skills/loop/SKILL.md` step 11: *"See
  `skills/_adapters/claude-code/README.md` Section 1 for the isolation
  primitive."*

---

## Surface 2 — Hook Events (PreToolUse, Stop)

Hooks are JSON-config-driven handlers in Claude Code. They live at
`.claude/settings.json` (project), `.claude/settings.local.json`
(local), `~/.claude/settings.json` (user), or skill/agent frontmatter
`hooks:` blocks.

### Today (Slice 2, inline)

- **Where:** `.claude/settings.json`:
  ```json
  {
    "hooks": {
      "PreToolUse": [
        { "matcher": "Write|Edit",
          "hooks": [{ "type": "command",
                      "command": "bash .claude/hooks/pretool-memory-check.sh" }] }
      ],
      "Stop": [
        { "hooks": [{ "type": "command",
                      "command": "bash .claude/hooks/stop-gate.sh" }] }
      ]
    }
  }
  ```
- **Where:** `.claude/hooks/pretool-memory-check.sh` — soft-warns on
  writes that match `rules.md` patterns; exits 0 always (advisory).
- **Where:** `.claude/hooks/stop-gate.sh` — the verification gate. Exits
  2 to refuse a stop while the active goal is unverified or its evidence
  is stale; stderr becomes the reason handed back to the agent. Note the
  asymmetry with the hook above: rules are advisory, the completion gate
  is not. `Stop` takes no `matcher` — it is not tool-scoped.
- **Where:** `.claude/hooks/pretool-memory-check.sh` lines 2, 8, 11,
  23–24, 27 — comments reference the `PreToolUse` event name and the
  JSON-on-stdin input shape.

### Events Nav relies on

| Event       | Purpose in Nav                                      | Matcher today           |
|-------------|-----------------------------------------------------|-------------------------|
| `PreToolUse`| Soft-warn writes that match `rules.md` patterns      | `Write|Edit`            |
| `Stop`      | Verification-before-stop gate — reads the active goal's `state.json`, exits 2 with a stderr reason to refuse the stop | `.claude/hooks/stop-gate.sh` |

### Matchers and exit codes

- Matcher syntax: `"*"` / `""` / omitted = match all; only letters,
  digits, `_`, `|` = exact-or-piped-exact; otherwise JavaScript regex.
- Events without matcher support: `UserPromptSubmit`, `PostToolBatch`,
  `Stop`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`,
  `WorktreeCreate`, `WorktreeRemove`, `MessageDisplay`.
- Exit 0 = success; stdout parsed for JSON. Exit 2 = blocking error;
  stderr feeds back to Claude. Other = non-blocking.

### Future slice — would move here

- A canonical "Nav hook cookbook" — JSON snippets for each event Nav
  needs, with the input/output shapes documented.
- For `PreToolUse`: the soft-warn snippet + the planned hard-block
  snippet (when /verify's freshness rule is enforced by hook rather
  than by post-hoc check).
- For `Stop`: the verification-before-stop gate template — read
  `journal.nav` + `state.gates.verify`, block on `!= "COMPLETE"`.

---

## Surface 3 — Permission Decisions (`permissionDecision`)

The return shape a `PreToolUse` hook uses to grant, deny, ask, or defer
a tool call. Lives in `hookSpecificOutput.permissionDecision` on JSON
exit 0.

### Allowed values

| Value    | Meaning                                                |
|----------|--------------------------------------------------------|
| `allow`  | Permit the tool call.                                  |
| `deny`   | Block the tool call; emit a `reason`.                  |
| `ask`    | Surface the prompt to the user / permission system.    |
| `defer`  | Push the decision back to the user instead of resolving it. |

### Return shape (PreToolUse, JSON exit 0)

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "allow | deny | ask | defer",
    "permissionDecisionReason": "<string, optional>"
  }
}
```

To rewrite tool args before execution, add `updatedInput`:
```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "allow",
    "updatedInput": { "file_path": "/rewritten/path" }
  }
}
```

### Today (Slice 2, inline)

- **Where:** `.claude/settings.local.json` — `permissions.allow` lists
  the four Bash invocations the user pre-approved (a `python3 -m
  json.tool` self-introspection, `git worktree *`, `bash --version`,
  `bash -n tools/loop-smoke-multi-task.sh`).

### Future slice — would move here

- The canonical allow/deny list for the executor subagent — what Bash
  commands it may run unsupervised, what `Agent(...)` types it may
  spawn, what skills it may invoke.
- The "soft-warn upgrade" plan: today `pretool-memory-check.sh` is
  advisory; the upgrade path is to emit
  `{"hookSpecificOutput": {"hookEventName": "PreToolUse",
  "permissionDecision": "defer", "permissionDecisionReason": "..."}}`
  for rules-pattern matches, pushing the call back to the user.

---

## Surface 4 — Settings Keys

Claude Code reads JSON config from a layered set of files. The keys
Nav uses or plans to use:

| Key path                                  | Used by Nav? | Purpose                                  |
|-------------------------------------------|--------------|------------------------------------------|
| `hooks.PreToolUse[].matcher`              | Yes          | Soft-warn hook matchers                  |
| `hooks.PreToolUse[].hooks[].command`      | Yes          | Soft-warn hook command                   |
| `hooks.Stop[].hooks[].command`            | Yes          | Verification-before-stop gate            |
| `permissions.allow`                       | Yes          | Pre-approved Bash commands / tools       |
| `permissions.deny`                        | Planned      | Hard-deny list (e.g. `Agent(Explore)` in headless) |
| `permissions.defaultMode`                 | Future       | `plan` / `acceptEdits` / `bypassPermissions` |
| `permissions.additionalDirectories`       | Future       | Granting tool access outside cwd         |
| `permissions.disableAutoMode`             | Future       | Disable permission-mode auto-cycling     |
| `permissions.disableBypassPermissionsMode`| Future       | Hide the "bypass permissions" option     |

### File-layer precedence

`managed policy` > `~/.claude/settings.json` (user) >
`.claude/settings.json` (project, checked-in) >
`.claude/settings.local.json` (project, local, gitignored).

Nav currently ships:
- `.claude/settings.json` — project hooks (PreToolUse soft-warn).
- `.claude/settings.local.json` — user's per-machine allow list.

### Today (Slice 2, inline)

- **Where:** `.claude/settings.json` (full file is shown in Section 2 above).
- **Where:** `.claude/settings.local.json` (full file is shown in Section 3
  above).

### Future slice — would move here

- A canonical settings schema fragment — every key Nav uses or plans to
  use, with its purpose, its layer (user/project/local/managed), and
  its interaction with the others.

---

## Slice 2 Status (Documentation Only)

This README is a contract document. It describes what the adapter WOULD
contain. Today, the Claude-Code-specific syntax referenced here lives
inline in `skills/loop/SKILL.md`, `skills/loop/executor.md`,
`.claude/settings.json`, `.claude/settings.local.json`, and
`.claude/hooks/pretool-memory-check.sh`. A future slice will:

1. Move the worktree reference and the hook JSON snippets from inline
   into this adapter.
2. Update `skills/loop/SKILL.md` to cross-reference this README instead
   of inline syntax.
3. Leave the skill body prose unchanged — `/loop`, `/goal`, `/plan`,
   `/verify`, etc. remain harness-portable.

Until that slice runs, the source of truth for each Claude-Code-specific
construct is the inline file cited above, not this README. The README
documents the *destination shape*, not the current location.

---

## Related

- `skills/loop/SKILL.md` — orchestrator (the heaviest inline user of
  Claude-Code-specific syntax today).
- `.claude/settings.json` / `.claude/settings.local.json` — current
  settings files.
- `.claude/hooks/pretool-memory-check.sh` — current soft-warn hook.
- `kb/decisions.md` ADR-005 — agentskills.io as the multi-harness
  manifest; this adapter is its physical counterpart on disk.