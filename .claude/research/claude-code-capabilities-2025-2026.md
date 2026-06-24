# Claude Code Capabilities Map (late 2025 / early 2026)

Raw research dump for brainstorming. Facts only — no recommendations.
All canonical docs now live at `code.claude.com/docs/en/...` (redirects from `docs.claude.com`).

---

## 1. Subagents system

**Docs:** `https://code.claude.com/docs/en/sub-agents`

**Summary:**
- Subagents are Markdown files with YAML frontmatter, each defining a specialized agent with its own system prompt, tool restrictions, permission mode, and model. Each runs in its own isolated context window and returns only a summary to the parent.
- Three built-in types always registered in interactive sessions:
  - **Explore** — Haiku, read-only tools (no Write/Edit). For codebase search/analysis. Skips CLAUDE.md and parent git status.
  - **Plan** — inherits parent model, read-only. Used inside plan mode for read-only research. Skips CLAUDE.md and git status.
  - **general-purpose** — inherits parent model, all tools. For multi-step tasks needing exploration + modification.
- Other helper subagents: `statusline-setup` (Sonnet), `claude-code-guide` (Haiku).
- A subagent can be invoked three ways: natural language (model decides), `@agent-name` mention (forces invocation), or `--agent <name>` CLI flag (whole session runs as that subagent's prompt).
- Subagent scopes (priority: managed > CLI flag > `.claude/agents/` > `~/.claude/agents/` > plugin `agents/`).
- Frontmatter fields: `name` (required), `description` (required), `tools`, `disallowedTools`, `model`, `permissionMode`, `maxTurns`, `skills` (preload), `mcpServers`, `hooks`, `memory` (user/project/local), `background`, `effort`, `isolation: worktree`, `color`, `initialPrompt`.
- Subagents inherit parent's permissions and tools by default; tools unavailable even when listed: `AskUserQuestion`, `EnterPlanMode`, `ExitPlanMode` (unless `permissionMode: plan`), `ScheduleWakeup`, `WaitForMcpServers`.
- Spawn restriction: use `Agent(worker, researcher)` syntax in `tools` to allowlist which subagent types the parent can spawn. Bare `Agent` allows all. Omitting `Agent` blocks spawning entirely.
- **Task vs Agent tool:** The `Task` tool was renamed to `Agent` in v2.1.63. Old `Task(...)` references still work as aliases.
- **Forking:** Setting `CLAUDE_CODE_FORK_SUBAGENT=1` enables `/fork` — a subagent that inherits the parent's full conversation instead of starting fresh. Fork can't spawn another fork. When fork mode is on, all subagent spawns run in background.
- **Nested subagents (v2.1.172+):** A subagent can spawn its own subagents up to a fixed depth (currently 5); depth is fixed at first spawn.
- **Background mode (v2.1.186+):** Permission prompts from background subagents surface in the main session and name the requesting subagent. Press Esc to deny one tool call without stopping the subagent.
- **Resume:** Each subagent invocation gets an ID stored at `~/.claude/projects/{project}/{sessionId}/subagents/agent-{agentId}.jsonl`. Resume via `SendMessage` with the agent's ID. Built-in Explore/Plan are one-shot (no resume). Transcripts survive main-conversation compaction and persist for `cleanupPeriodDays` (default 30).
- **Disabling:** `permissions.deny: ["Agent(Explore)"]` or `--disallowedTools "Agent(Explore)"`.
- **Built-ins in headless:** Set `CLAUDE_AGENT_SDK_DISABLE_BUILTIN_AGENTS=1` in non-interactive / SDK mode to remove all built-in types.
- **Plugin constraint:** Plugin subagents do NOT support `hooks`, `mcpServers`, or `permissionMode` frontmatter fields — they're ignored.

**Non-obvious primitives Nav could compose over:**
- `isolation: worktree` per-subagent — temporary worktree auto-cleaned if no changes made. Built-in primitive for "let this worker edit in parallel without touching my tree."
- `skills: [...]` frontmatter field — inject full skill content into subagent at startup, not lazy-load. Useful for "give this worker the runbook up front."
- `mcpServers` inline definition per subagent — server connects when subagent starts, disconnects when it ends. Useful for scoping tool access without polluting parent context.
- `Agent(worker, researcher)` allowlist syntax — first-class composition primitive for DAGs of named agent types.
- `memory: user|project|local` field — gives subagent a persistent cross-session `~/.claude/agent-memory/<name>/` directory with auto-curated `MEMORY.md`.
- `SendMessage` to resume a subagent by ID — first-class long-running worker with persistent transcript.
- `--agent <name>` to run the whole session as that subagent — turns a subagent definition into a reusable harness.
- `--agents '{...}'` CLI flag — session-scoped agents defined in JSON, no files needed. Useful for ephemeral orchestration.

---

## 2. Skills / slash commands

**Docs:** `https://code.claude.com/docs/en/skills`

**Summary:**
- A skill is a directory `skills/<name>/SKILL.md` (or just `SKILL.md` at plugin root) with YAML frontmatter + instructions body.
- Locations (priority: enterprise > `~/.claude/skills/` > `.claude/skills/` > plugin `skills/<name>/` > `.claude/commands/<name>.md` legacy). Plugin skills are namespaced `plugin-name:skill-name`; enterprise/personal/project override bundles.
- **Commands have been merged into skills.** `.claude/commands/deploy.md` and `.claude/skills/deploy/SKILL.md` both create `/deploy`. Skills add supporting files, invocation control, auto-discovery.
- Frontmatter fields: `name`, `description`, `when_to_use`, `argument-hint`, `arguments`, `disable-model-invocation`, `user-invocable`, `allowed-tools`, `disallowed-tools`, `model`, `effort`, `context: fork`, `agent` (used with fork), `hooks`, `paths` (glob activation), `shell`.
- Invocation control matrix:
  - default → you + Claude can invoke; description always in context; full body loads on invoke
  - `disable-model-invocation: true` → only you; description NOT in context; full body on invoke
  - `user-invocable: false` → only Claude; description always in context; full body on invoke
- Description + `when_to_use` is capped at 1,536 chars in skill listing. Budget is 1% of model context (or `SLASH_COMMAND_TOOL_CHAR_BUDGET` env var). Skills invoked least get dropped first when budget overflows.
- Skill body uses string substitutions: `$ARGUMENTS`, `$ARGUMENTS[N]`, `$N` shorthand, `$name` (declared via `arguments:`), `${CLAUDE_SESSION_ID}`, `${CLAUDE_EFFORT}`, `${CLAUDE_SKILL_DIR}`.
- **Dynamic context injection:** `` !`command` `` (inline) or fenced ` ```! ` block runs a shell command and inlines its output into the prompt before Claude sees it. Substitution runs once, output is not re-scanned.
- **`context: fork` + `agent: <type>`:** Runs the skill body as the prompt in a forked subagent context. Built-in options: `Explore`, `Plan`, `general-purpose`. Skill content becomes the agent's task; agent definition provides tools/model/permissions.
- **`allowed-tools`:** Grants per-call permission for tools listed while skill is active; doesn't restrict availability. Subject to workspace trust gate for project skills.
- **Lifecycle:** Skill body stays in context for the rest of the session after invocation. After compaction, the most recent invocation of each skill is re-attached with first 5,000 tokens; shared 25,000-token budget across all re-attached skills; oldest dropped first.
- **Live reload:** Skill directories are watched. Edits to `SKILL.md` take effect mid-session. For skill-folders-that-are-also-plugins, changes to `hooks/`, `.mcp.json`, `agents/`, `output-styles/` need `/reload-plugins`.
- **Nested discovery:** `apps/web/.claude/skills/deploy/SKILL.md` becomes `/apps/web:deploy` and only loads when working in that subdirectory.
- **`paths` frontmatter:** Glob patterns; skill auto-activates only when Claude works with matching files.
- **Permission-based gating:** `Skill(commit)` exact match, `Skill(name *)` prefix match. `Skill` deny rule disables all skills.
- **`skillOverrides` setting:** From settings.json, override `on | name-only | user-invocable-only | off` per skill name. Doesn't affect plugin skills.
- **Bundled skills** (shipped with Claude Code): `/code-review`, `/batch`, `/debug`, `/loop`, `/claude-api`, plus `/run`, `/verify`, `/run-skill-generator` (v2.1.145+). Can be disabled with `disableBundledSkills` setting.

**Non-obvious primitives Nav could compose over:**
- `context: fork` + `agent: <type>` — a skill body is just a prompt for a forked subagent. Composes skills + subagents as a single unit.
- `!`command`` preprocessing — let a skill pull live state (git diff, current test output) into its prompt before the model sees it.
- `$CLAUDE_SESSION_ID` and `$CLAUDE_SKILL_DIR` — per-session and per-skill directory references for log/output paths.
- `paths:` frontmatter — skills that only fire in matching directories; lets Nav ship skills that are scoped to parts of a codebase.
- Live file-watching reload — edit SKILL.md, take effect mid-session, no restart. Useful for iterative loop authoring.
- Re-attached-after-compaction with token budget — explicit token accounting for skill content survival; oldest-skills-dropped policy is documented.

---

## 3. Hooks

**Docs:** `https://code.claude.com/docs/en/hooks`

**Summary:**
- Hooks are JSON config at any of: `~/.claude/settings.json`, `.claude/settings.json`, `.claude/settings.local.json`, managed policy, plugin `hooks/hooks.json`, or skill/agent frontmatter `hooks:`.
- Structure: `event → matcher → handler[]` (3 levels of nesting).
- Handler types: `command`, `http`, `mcp_tool`, `prompt` (LLM call), `agent` (LLM call with tools).
- Common fields: `type`, `if` (permission-rule filter, only on tool events), `timeout` (default 600s for command/http/mcp_tool, 30s for prompt, 60s for agent), `statusMessage`, `once` (skills frontmatter only).
- Command hooks: `command`, `args` (exec form, no shell tokenization), `async`, `asyncRewake` (run async; wake Claude on exit 2), `shell: bash|powershell`.
- HTTP hooks: `url`, `headers` with `$VAR` interpolation, `allowedEnvVars`. Non-2xx and timeouts are non-blocking errors.
- MCP tool hooks: `server`, `tool`, `input` with `${path}` substitution from hook input.
- Prompt/agent hooks: `prompt` with `$ARGUMENTS` placeholder for hook input JSON.
- Path placeholders: `${CLAUDE_PROJECT_DIR}`, `${CLAUDE_PLUGIN_ROOT}`, `${CLAUDE_PLUGIN_DATA}`.
- **Matcher syntax:** `"*"` / `""` / omitted = match all; only letters/digits/`_`/`|` = exact-or-piped-exact; otherwise JavaScript regex.
- Events without matcher support: `UserPromptSubmit`, `PostToolBatch`, `Stop`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`, `WorktreeCreate`, `WorktreeRemove`, `MessageDisplay`.
- **Exit codes:** 0 = success (stdout parsed for JSON); 2 = blocking error (stderr feeds back to Claude, stdout ignored); other = non-blocking (first line of stderr shown in transcript).
- **Exit 2 blocks per event:** PreToolUse, PermissionRequest, UserPromptSubmit, Stop, SubagentStop, TeammateIdle, TaskCreated, TaskCompleted, ConfigChange, PostToolBatch, PreCompact, Elicitation, ElicitationResult, WorktreeCreate. PostToolUse/PostToolUseFailure/SubagentStart/SessionStart/SessionEnd/Notification cannot block — they only show stderr.
- **JSON output on exit 0:** Universal fields `continue`, `stopReason`, `suppressOutput`, `systemMessage`, `terminalSequence` (OSC escape for terminal title/bell). Plus `hookSpecificOutput` with `hookEventName` and event-specific fields.
- Decision control:
  - Events with `decision: "block"` + `reason` in top-level JSON: UserPromptSubmit, UserPromptExpansion, PostToolUse, PostToolUseFailure, PostToolBatch, Stop, SubagentStop, ConfigChange, PreCompact
  - PreToolUse: `hookSpecificOutput.permissionDecision` = `allow | deny | ask | defer`; `updatedInput` rewrites tool args
  - PermissionRequest: `hookSpecificOutput.decision.behavior` = `allow | deny`; `updatedInput` modifies
  - PermissionDenied: `retry: true` lets model retry
  - WorktreeCreate: stdout path or `hookSpecificOutput.worktreePath`
  - Elicitation/ElicitationResult: `action` = `accept | decline | cancel` + `content`
  - MessageDisplay: `displayContent` replaces displayed text only (transcript keeps original)
  - SessionStart/Setup/SubagentStart: context only — `additionalContext`, `sessionTitle`, `reloadSkills`, `initialUserMessage`, `watchPaths`
- **SessionStart matchers:** `startup | resume | clear | compact`. Access to `CLAUDE_ENV_FILE` for persisting env vars across the session.
- **Verification-before-stop gate pattern** documented as canonical. Stop hook reads transcript, exits with `{decision: "block", reason: "..."}` to prevent exit.
- **Chaining:** All matching handlers run in parallel. Identical handlers deduplicated automatically (command hooks by `command+args`, HTTP by URL).
- **`Setup` hook** (v2.1+): fires with `--init-only` or `-p --init` / `--maintenance`. Matchers: `init | maintenance`. Only `command` and `mcp_tool` supported. Has `CLAUDE_ENV_FILE` access. Cannot block.
- **`InstructionsLoaded` hook:** fires when CLAUDE.md / rules/*.md load. Match `load_reason`: `session_start | nested_traversal | path_glob_match | include | compact`. Async/observability only — no decision control.
- **`ConfigChange` hook:** fires when config files change. Match `user_settings | project_settings | local_settings | policy_settings | skills`. Can block changes (except `policy_settings`).
- **`CwdChanged` hook:** fires on directory changes. No matcher. Has `CLAUDE_ENV_FILE` access.
- **`FileChanged` hook:** fires on watched file change. Matcher is literal filenames (e.g., `.envrc|.env`). Has `CLAUDE_ENV_FILE` access.
- **`WorktreeCreate` / `WorktreeRemove` hooks:** Replace default git behavior. Any non-zero WorktreeCreate exit fails creation. Path returned on stdout (command) or `hookSpecificOutput.worktreePath` (HTTP).
- **`PreCompact` / `PostCompact` hooks:** Match `manual | auto`. PreCompact can block.
- **Disable:** Set `"disableAllHooks": true` (cannot disable individual hooks in config). Managed policy hooks only disabled by managed-level `disableAllHooks`.

**Non-obvious primitives Nav could compose over:**
- Exit code 2 = block, JSON exit 0 = control: a clean two-channel protocol (binary block vs structured control).
- `permissionDecision: "defer"` on PreToolUse — push the decision back to the user instead of allow/deny.
- `updatedInput` to rewrite tool arguments before they execute — implicit input transformation pipeline.
- `additionalContext` injection from PostToolUse/SubagentStart — insert context without blocking.
- `async` / `asyncRewake` — fire-and-forget hook that wakes Claude back up when it exits with code 2.
- `InstructionsLoaded` hook — observability into exactly which CLAUDE.md/rules files load and why, useful for debugging memory.
- `Setup` hook with `--init-only` / `--maintenance` — pre-session bootstrap and scheduled maintenance, separate from SessionStart.
- `CLAUDE_ENV_FILE` from SessionStart/Setup/CwdChanged/FileChanged — persistent env var injection across the session.
- `Elicitation` hook — auto-respond to MCP elicitation dialogs without UI.

---

## 4. Plugins

**Docs:** `https://code.claude.com/docs/en/plugins`, `https://code.claude.com/docs/en/plugins-reference`

**Summary:**
- A plugin is a self-contained directory with optional `.claude-plugin/plugin.json` manifest at root, and components at the plugin root level.
- **DO NOT put `commands/`, `agents/`, `skills/`, `hooks/` inside `.claude-plugin/` — only `plugin.json` goes there.** All other directories at plugin root.
- Manifest fields: `name` (unique id, becomes skill namespace prefix like `/plugin-name:skill`), `description`, `version` (optional, if omitted uses git commit SHA and every commit = new version), `author` (object with `name`).
- Plugin root-level directories:
  - `skills/<name>/SKILL.md` — primary way (supports supporting files)
  - `commands/<name>.md` — flat-file legacy skills
  - `agents/<name>.md` — subagent definitions
  - `hooks/hooks.json` — lifecycle handlers
  - `.mcp.json` — MCP server configs
  - `.lsp.json` — LSP servers for code intelligence
  - `monitors/monitors.json` — background monitors (each stdout line becomes a notification)
  - `bin/` — executables added to Bash tool's PATH while enabled
  - `settings.json` — defaults applied when enabled (only `agent` and `subagentStatusLine` keys supported)
  - `SKILL.md` at root — registers as one skill, `name` field from frontmatter used for invocation
- **`settings.json` plugin effect:** Setting `agent` activates one of the plugin's custom agents as the main thread. Lets a plugin change Claude Code's default behavior when enabled.
- `--plugin-dir <path>` flag for local testing. Also accepts `.zip` archives (v2.1.128+). `--plugin-url <url>` fetches a zip from URL (session only). Multiple `--plugin-dir` flags supported.
- **Marketplaces:** Two Anthropic-maintained — `claude-plugins-official` (curated, registered on first interactive start; pre-interactive scripts must add via `claude plugin marketplace add`) and `claude-plugins-community` (added with `/plugin marketplace add anthropics/claude-plugins-community`, installed as `@claude-community`).
- **Versioning:** If `version` is set, users only get updates when bumped. If omitted and distributed via git, commit SHA is used. CI auto-bumps pins in the community catalog.
- **Submission:** `claude plugin validate` runs locally; same check runs in the review pipeline.
- **Auto-load:** Add `.claude-plugin/plugin.json` to a skill folder → loads as plugin named `<name>@skills-dir`. Needs workspace trust for project `.claude/skills/`.
- **Live reload:** `/reload-plugins` reloads plugins, skills, agents, hooks, plugin MCP servers, plugin LSP servers.
- **Examples shipped in `anthropics/claude-code` repo** under `plugins/`:
  - `agent-sdk-dev`, `claude-opus-4-5-migration`, `code-review`, `commit-commands`, `explanatory-output-style`, `feature-dev`, `frontend-design`, `hookify`, `learning-output-style`, `plugin-dev`, `pr-review-toolkit`, `ralph-wiggum`, `security-guidance`
  - Pattern: `plugin-name/.claude-plugin/plugin.json` + commands/ + agents/ + skills/ + hooks/ + README.md

**Non-obvious primitives Nav could compose over:**
- A skill-folder-with-`.claude-plugin/plugin.json` is BOTH a skill AND a plugin. Single unit can ship skill + agent + hook + MCP server.
- Plugin MCP tool naming `mcp__plugin_<plugin-name>_<server-name>__<tool-name>` — predictable addressing for permission rules.
- `settings.json` with `agent` key can rewire the main thread's system prompt to one of the plugin's subagents — first-class "make me a different harness" primitive.
- `monitors/monitors.json` watches external sources and pipes stdout lines into the session as notifications — built-in event-stream primitive.
- `bin/` directory adds executables to Bash's PATH while the plugin is enabled — bundled CLIs without PATH pollution.

---

## 5. MCP integration

**Docs:** `https://code.claude.com/docs/en/mcp`

**Summary:**
- MCP servers expose `tools`, `resources`, `prompts` to Claude Code.
- **Transports:** `stdio` (local process), `http`/`streamable-http` (remote, OAuth-capable), `sse` (deprecated but supported), `ws` (WebSocket; auth header-only, no OAuth).
- **Configuration locations:** `~/.claude.json` (local + user scope MCPs), `.mcp.json` (project scope, checked in), plugin `.mcp.json`, plugin inline `mcpServers` in `plugin.json`, claude.ai connectors.
- **Scope precedence:** local > project > user > plugin > claude.ai. Same name = duplicate, fields not merged.
- **Env var expansion in `.mcp.json`:** `${VAR}` and `${VAR:-default}` in `command`, `args`, `env`, `url`, `headers`.
- **Project-scope approval gate:** `.mcp.json` servers prompt for approval on first use. `claude mcp reset-project-choices` to reset.
- **Auto-reconnect:** HTTP/SSE servers get exponential backoff (5 attempts, 1s doubling). Stdio not auto-reconnected. Initial connect retries 3x on transient errors (v2.1.121+).
- **Dynamic updates:** Servers can send `list_changed` notifications → Claude Code auto-refreshes.
- **Channels:** MCP server can declare `claude/channel` capability and push messages into session as events (research preview; `--channels` flag at startup).
- **OAuth:** Triggered on 401/403. `claude mcp login <name>` runs OAuth from shell (v2.1.186+). `--callback-port` for fixed callback. `--client-id`/`--client-secret` for pre-configured OAuth apps. CIMD (Client ID Metadata Document) auto-discovered.
- **`authServerMetadataUrl` override:** Bypass default RFC 9728 / RFC 8414 discovery.
- **`oauth.scopes` pin:** Restrict requested scopes to a security-team-approved subset.
- **`headersHelper`:** Runs a shell command at connect time, merges its stdout JSON into connection headers. 10s timeout. Helper receives `CLAUDE_CODE_MCP_SERVER_NAME` and `CLAUDE_CODE_MCP_SERVER_URL` env vars.
- **Resources:** Referenced via `@server:protocol://resource/path` mention. Auto-fetched as attachments.
- **Prompts as commands:** Available as `/mcp__servername__promptname` with space-separated args. Prompt results injected into conversation.
- **Elicitation:** MCP servers can request structured user input mid-tool-call (form mode or URL mode). Auto-responded via `Elicitation` hook.
- **Tool search:** MCP tools deferred and discovered on demand by default (deferral saves context). Configurable via `ENABLE_TOOL_SEARCH` = `true | auto | auto:N | false`. Haiku doesn't support tool search; requires `tool_reference` blocks. Tool descriptions truncated at 2KB. `alwaysLoad: true` per-server or per-tool via `_meta["anthropic/alwaysLoad"]: true`.
- **Output limits:** Default 25,000 tokens per tool output; warning at 10,000. `MAX_MCP_OUTPUT_TOKENS` env override. Per-tool `_meta["anthropic/maxResultSizeChars"]: N` raises to N (max 500,000 chars).
- **MCP timeout:** Per-server `timeout` field in ms. Min effective 1000 (or floor of 1s before v2.1.162). HTTP/SSE 60s first-byte min. v2.1.187: 5-min idle timeout (override `CLAUDE_CODE_MCP_TOOL_IDLE_TIMEOUT`).
- **`claude mcp serve`:** Claude Code itself as an MCP server (stdio), exposes tools to other apps like Claude Desktop.
- **Server name `workspace` reserved.**

**Non-obvious primitives Nav could compose over:**
- `claude mcp serve` — Claude Code itself is an MCP server. Nav could expose its loop engine as an MCP server and let Claude Code (or Claude.ai, or any MCP client) drive it.
- `list_changed` notifications — server can dynamically change its tool surface mid-session without reconnect.
- Channels — server pushes messages into the running session (event-driven MCP).
- `_meta["anthropic/alwaysLoad"]` per-tool and `alwaysLoad: true` per-server — selective context budget control for MCP tools.
- Elicitation hooks — auto-respond to user-input requests programmatically.
- `headersHelper` — runtime token generation per connection.
- `streamable-http` is an alias for `http` — keeps MCP spec compatibility.
- Tool search with `ENABLE_TOOL_SEARCH=auto:N` — threshold-based deferral with custom percentage.

---

## 6. Plan mode / ExitPlanMode

**Docs:** `https://code.claude.com/docs/en/permission-modes#analyze-before-you-edit-with-plan-mode`

**Summary:**
- Plan mode is a permission mode (not a separate tool) that makes Claude read-only: it can read files and run read-only shell commands but cannot edit source. Permission prompts still apply.
- **Trigger:** Press `Shift+Tab` to cycle into `plan` mode, OR prefix a single prompt with `/plan`, OR start with `claude --permission-mode plan`. Default starting mode via `permissions.defaultMode: "plan"` in settings.
- **Built-in Plan subagent:** Plan mode delegates read-only codebase research to the `Plan` subagent so exploration output stays in its own context window; main conversation stays read-only. Plan subagent inherits parent's model, uses read-only tools, skips CLAUDE.md and git status.
- **Approval flow:** When plan is ready, user sees a prompt with options:
  - Approve and start in auto mode
  - Approve and accept edits
  - Approve and review each edit manually
  - Keep planning with feedback
  - Refine with Ultraplan (browser-based)
- `Ctrl+G` opens the proposed plan in user's default editor for direct editing before approval.
- `showClearContextOnPlanAccept` setting: each approve option offers to clear planning context first.
- Accepting a plan exits plan mode and switches to the chosen approve mode's permission mode.
- Accepting auto-names the session from the plan content unless already named with `--name` or `/rename`.
- `EnterPlanMode` and `ExitPlanMode` are TOOLS listed in the tools reference but documented as NOT available to subagents (subagent docs explicitly say `EnterPlanMode` cannot be invoked by subagents, and `ExitPlanMode` only when subagent's `permissionMode` is `plan`).

**Non-obvious primitives Nav could compose over:**
- Plan mode is just a permission mode — nothing structural. The "plan" is whatever Claude writes in the conversation; approval is a UX layer on top of `ExitPlanMode`.
- Plan subagent delegation — exploration happens in a forked read-only context, so plan-mode output doesn't pollute main context.
- `Ctrl+G` editor-open on plan — manual plan editing before approval is supported.
- Ultraplan — alternative browser-based plan review.

---

## 7. Worktrees

**Docs:** `https://code.claude.com/docs/en/worktrees`

**Summary:**
- `--worktree` or `-w` CLI flag creates an isolated git worktree at `<repo>/.claude/worktrees/<name>/` on a new branch `worktree-<name>`, branched from `origin/HEAD` (configurable).
- Default location: `.claude/worktrees/<name>/`. Add to `.gitignore`.
- `claude --worktree "#1234"` checks out a specific PR from `origin/pull/<n>/head`.
- `worktree.baseRef` setting in `settings.json`: `"fresh"` (default, branch from `origin/HEAD`) or `"head"` (branch from local `HEAD`, useful for in-progress work). Accepts only these two values.
- **Tool: `EnterWorktree`** — invoked by Claude mid-session. Switching worktrees is supported; previous worktree stays on disk untouched.
- **Subagent worktree isolation:** Set `isolation: worktree` in subagent frontmatter. Each subagent gets a temporary worktree auto-cleaned if no changes were made.
- **`.worktreeinclude` file:** gitignore-syntax file that copies matching gitignored files (`.env`, `.env.local`) into new worktrees. Only matches files that are also gitignored (tracked files never duplicated).
- **Cleanup:** No changes + named session → prompt to keep. No changes + unnamed → auto-removed. Has changes → prompt. `-p` (non-interactive) → not auto-cleaned. Subagent/background worktrees swept after `cleanupPeriodDays`.
- **Locking:** `git worktree lock` while agent is running so concurrent cleanup can't remove it. Released on finish.
- **Non-git VCS:** `WorktreeCreate` and `WorktreeRemove` hooks replace default git behavior entirely. `.worktreeinclude` is NOT processed under these hooks — must copy files manually in hook.
- Workspace trust gate: `--worktree` interactively requires `claude` run once in dir first; `-p` skips it.

**Non-obvious primitives Nav could compose over:**
- `EnterWorktree` as a mid-session tool — Claude can move between isolated worktrees on its own.
- `worktree.baseRef: "head"` — branch worktrees from local HEAD (with unpushed commits), not just origin.
- `isolation: worktree` per-subagent frontmatter — subagent-level isolation primitive, built-in cleanup.
- `.worktreeinclude` for secrets — `.env` files can be automatically copied without checking them in.
- WorktreeCreate / WorktreeRemove hooks — replace git behavior entirely, so non-git VCS is supported via hooks.
- `git worktree lock` while running — concurrent-safe with the cleanup sweep.

---

## 8. Headless / non-interactive

**Docs:** `https://code.claude.com/docs/en/headless`, `https://code.claude.com/docs/en/cli-reference`

**Summary:**
- `-p` / `--print` flag runs non-interactively; reads prompt from CLI arg or stdin.
- `--output-format` = `text` (default) | `json` | `stream-json` (newline-delimited JSON).
- `--input-format` = `text` | `stream-json`.
- `--include-partial-messages` requires `-p`, `stream-json`, `--verbose` — emits tokens as generated.
- `--include-hook-events` requires `stream-json` — includes all hook lifecycle events.
- `--json-schema '<schema>'` requires `-p` — validates output against JSON Schema, returns in `structured_output` field.
- `--max-turns N` (print mode only) — exit with error on limit.
- `--max-budget-usd N` (print mode only) — stop after N dollars spent.
- `--bare` — minimal mode: skips hooks, skills, plugins, MCP servers, auto memory, CLAUDE.md. Only flags passed explicitly take effect. Claude has access to Bash, file read, file edit tools. Skips OAuth/keychain reads. Recommended for CI/scripts; will become default for `-p` in a future release.
- `--session-id <uuid>` — use a specific session ID.
- `--fork-session` (with `--resume` or `--continue`) — create a new session ID instead of reusing original.
- `--no-session-persistence` (print mode only) — sessions not saved to disk, can't be resumed. Equivalent to `CLAUDE_CODE_SKIP_PROMPT_HISTORY` env var.
- `--continue` / `-c` — load most recent conversation in current directory.
- `--resume <id-or-name>` / `-r` — resume specific session. `--from-pr <n>` resumes sessions linked to a PR.
- `--name` / `-n` — display name for session (shown in `/resume` and terminal title).
- `--tools "<list>"` — restrict built-in tools. `--disallowedTools` for denials. MCP tools via `--disallowedTools "mcp__*"`.
- `--allowedTools "<list>"` — auto-approve tools using permission rule syntax.
- `--permission-mode` = `default | acceptEdits | plan | auto | dontAsk | bypassPermissions`.
- `--permission-prompt-tool <mcp-tool>` — handle permission prompts in non-interactive mode via MCP tool.
- `--system-prompt`, `--system-prompt-file`, `--append-system-prompt`, `--append-system-prompt-file` — system prompt control (replace vs append).
- `--mcp-config <files>` — load MCP servers from JSON files/strings. `--strict-mcp-config` ignores all other MCP configs.
- `--settings <file-or-json>` — override settings.json for this session.
- `--plugin-dir <path>`, `--plugin-url <url>` — load plugins for session only.
- `--add-dir <paths>` — grant file access to additional directories (space-separated).
- `--agents '<json>'` — define session-scoped subagents.
- `--disable-slash-commands` — disable all skills and commands for session.
- `--bg` — start as background agent, print session ID, return immediately. With `--exec` runs a shell command as background job. With `--agent` runs a specific subagent in background.
- `--fallback-model <list>` — comma-separated fallback chain when primary overloaded.
- `--effort <low|medium|high|xhigh|max>` — effort level for session.
- `--model <alias|id>` — model override.
- `--channels` (research preview) — listen for MCP channel notifications.
- `--chrome` / `--no-chrome` — enable/disable browser integration.
- `--safe-mode` (v2.1.169+) — all customizations disabled; managed settings still apply. Sets `CLAUDE_CODE_SAFE_MODE`.
- `--dangerously-skip-permissions` ≡ `--permission-mode bypassPermissions`. Refuses to run as root/sudo outside sandbox.
- `--exclude-dynamic-system-prompt-sections` — moves per-machine info into first user message for better prompt-cache reuse across users.
- `--replay-user-messages` — re-emit user messages on stdout. Requires stream-json in+out + verbose.
- `--prompt-suggestions` — emits `prompt_suggestion` after each turn. Requires `-p`, `stream-json`, `--verbose`.
- **`system/init` event** in stream-json: reports model, tools, MCP servers, plugins. `system/api_retry` events with attempt/max_retries/retry_delay_ms/error_status. `system/plugin_install` events when `CLAUDE_CODE_SYNC_PLUGIN_INSTALL` is set.
- **Piped stdin cap:** 10MB (v2.1.128+). Exceeding → clear error + non-zero exit.
- **Background tasks at exit:** Background Bash tasks terminated ~5s after final result. Background subagents/workflow exempt from grace, capped at 10 min (override `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS`).
- Subcommands include: `claude agents [--cwd] [--json]`, `claude attach <id>`, `claude logs <id>`, `claude mcp ...`, `claude plugin ...`, `claude project purge`, `claude remote-control`, `claude respawn`, `claude rm <id>`, `claude setup-token`, `claude stop <id>`, `claude ultrareview`, `claude auto-mode defaults`, `claude daemon status|stop`, `claude auth login|logout|status`, `claude update`, `claude install`.

**Non-obvious primitives Nav could compose over:**
- `--bare` is the canonical CI mode — explicit opt-in to "no auto-discovery of anything."
- `--include-hook-events` + `stream-json` — full hook lifecycle in output stream; Nav-style engines can observe every PreToolUse/PostToolUse decision.
- `--json-schema` — structured output validated against schema on completion.
- `--permission-prompt-tool <mcp-tool>` — MCP tool handles permission decisions programmatically in `-p` mode.
- `--fork-session` — resume without inheriting original session ID.
- `--exclude-dynamic-system-prompt-sections` — prompt-cache reuse across users.
- `--agents '<json>'` — ephemeral agents defined inline, no files.
- Background-task grace cap (10 min default) — explicit ceiling on `-p` blocking waits.
- `--max-budget-usd` and `--max-turns` — hard spend/turn budgets per invocation.

---

## 9. Settings hierarchy

**Docs:** `https://code.claude.com/docs/en/settings`, `https://code.claude.com/docs/en/permissions`

**Summary:**
- **Scopes:** Managed (highest, can't be overridden) > Command-line args > Local project settings > Project settings > User settings. Permission rules merge across scopes; per-key, lower-scope wins for value conflicts but deny rules from any scope beat allow.
- **Files:**
  - Managed: MDM plist, Windows registry, `/etc/claude-code/managed-settings.json`, `C:\Program Files\ClaudeCode\managed-settings.json`, drop-in `managed-settings.d/*.json` (merged alphabetically).
  - User: `~/.claude/settings.json`, `~/.claude/agents/`, `~/.claude/skills/`, `~/.claude/CLAUDE.md`, `~/.claude/rules/`.
  - Project: `.claude/settings.json`, `.claude/agents/`, `.claude/skills/`, `.claude/CLAUDE.md`, `.claude/rules/`, `CLAUDE.md` at root, `.mcp.json`.
  - Local: `.claude/settings.local.json`, `CLAUDE.local.md` (gitignored), per-project MCP in `~/.claude.json`.
- **`~/.claude.json`:** OAuth session, user/local MCP configs, per-project state (allowed tools, trust), caches.
- **Live reload:** `permissions`, `hooks`, `apiKeyHelper`, and settings files watched; reloaded live. `model`, `outputStyle`, `defaultMode` read once at start (need restart). Fires `ConfigChange` hook.
- **Selected settings keys:**
  - `agent` — run main thread as named subagent
  - `model`, `outputStyle`, `effortLevel`, `defaultMode`
  - `permissions.{allow, deny, ask, defaultMode, additionalDirectories, disableAutoMode, disableBypassPermissionsMode}`
  - `autoMemoryEnabled`, `autoMemoryDirectory`, `cleanupPeriodDays`
  - `disableAllHooks`, `disableBundledSkills`, `disableClaudeAiConnectors`, `availableModels`, `enforceAvailableModels`, `fallbackModel`
  - `worktree.baseRef` ("fresh" or "head"), `worktree.baseRef`, `teammateMode`
  - `skillListingBudgetFraction`, `maxSkillDescriptionChars`
  - `env` (session + subprocess), `apiKeyHelper`, `forceLoginMethod`, `forceLoginOrgUUID`
  - `companyAnnouncements`, `attribution`, `language`, `preferredNotifChannel`
  - `claudeMdExcludes` — skip specific CLAUDE.md files
  - `enabledPlugins` — list of enabled plugin IDs
  - `extraKnownMarketplaces` — additional marketplace sources
  - `mcpServers` (in settings.json) — MCP server config
- **Managed-only:** `allowManagedHooksOnly`, `allowManagedMcpServersOnly`, `allowManagedPermissionRulesOnly`, `allowedMcpServers`, `deniedMcpServers`, `blockedMarketplaces`, `strictKnownMarketplaces`, `pluginSuggestionMarketplaces`, `forceRemoteSettingsRefresh`, `policyHelper`, `claudeMd`, `allowAllClaudeAiMcps`, `allowedChannelPlugins`, `channelsEnabled`, `pluginTrustMessage`, `sandbox.filesystem.allowManagedReadPathsOnly`, `sandbox.network.allowManagedDomainsOnly`, `strictPluginOnlyCustomization`, `wslInheritsWindowsSettings`.
- **Permission modes:** `default`, `acceptEdits`, `plan`, `auto` (v2.1.83+, research preview, classifier model), `dontAsk`, `bypassPermissions`. `auto` ignores `defaultMode` from project/local; v2.1.142+. `auto` mode classifier sees user messages + tool calls + CLAUDE.md (not tool results — those get scanned by separate probe).
- **Auto-mode trust:** Classifier trusts working directory + configured remotes. Blocked by default: download-and-exec (`curl|bash`), sensitive data exfil, production deploys, mass deletion, IAM grants, infrastructure mods, destructive ops, force-push, `--amend` non-session HEAD, `* destroy`, `git reset --hard` / `restore` / `clean -fd` / `stash drop` / `clear`. Allowed: local file ops, lock-file deps, `.env` to matching API, read-only HTTP, push to session branch.
- **Auto-mode fallback:** 3 consecutive or 20 total blocks → falls back to prompting. `auto` not allowed from project/local settings.
- **Protected paths** (never auto-approved except in `bypassPermissions`): `.git`, `.config/git`, `.vscode`, `.idea`, `.husky`, `.cargo`, `.devcontainer`, `.yarn`, `.mvn`, `.claude`. Files: `.gitconfig`, `.gitmodules`, shell rc files, `.npmrc`/`.yarnrc`/etc., `.bazelrc`, `.pre-commit-config.yaml`, `lefthook.yml`, `gradle-wrapper.properties`, `.devcontainer.json`, `.ripgreprc`, `pyrightconfig.json`, `.mcp.json`, `.claude.json`.
- **`/config <key>=<value>`** (v2.1.181+) sets a single option from the prompt without opening the GUI.
- **Permission rule syntax:** `Tool` or `Tool(specifier)`. Deny bare tool name = remove from context entirely. Scoped = block matching calls but keep tool available. `Tool(param:value)` matches tool-call top-level input parameter (deny/ask only). Wildcards: `*` matches anything including spaces. Compound commands (`&&`, `||`, `;`, `|`, `|&`, `&`, newlines) require each subcommand to match independently. Process wrappers stripped before matching: `timeout`, `time`, `nice`, `nohup`, `stdbuf`, bare `xargs`. Read-only command set (built-in, not configurable): `ls`, `cat`, `echo`, `pwd`, `head`, `tail`, `grep`, `find`, `wc`, `which`, `diff`, `stat`, `du`, `cd`, read-only `git`. Allow-list MCP syntax: `mcp__<server>` exact, `mcp__<server>__*` all tools from server, `mcp__<server>__<tool>` specific tool. Deny `mcp__*` removes all MCP tools.
- **Settings validation:** Managed = tolerant (invalid stripped, remaining enforced; security fields stricter); user/project/local = strict (whole file rejected on validation failure). Auto-backups, last 5 retained. `claude doctor` validates.
- **Env vars** (subset): `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`, `ANTHROPIC_MODEL`, `ANTHROPIC_BASE_URL`, `CLAUDE_CODE_API_KEY_HELPER_TTL_MS`, `CLAUDE_CODE_DISABLE_AUTO_MEMORY`, `CLAUDE_CODE_DISABLE_BUNDLED_SKILLS`, `CLAUDE_CODE_DISABLE_FILE_CHECKPOINTING`, `CLAUDE_CODE_DISABLE_GIT_INSTRUCTIONS`, `CLAUDE_CODE_DISABLE_WORKFLOWS`, `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`, `CLAUDE_CODE_EFFORT_LEVEL`, `CLAUDE_CODE_ENABLE_AWAY_SUMMARY`, `CLAUDE_CODE_ENABLE_AUTO_MODE`, `CLAUDE_CODE_ENABLE_TELEMETRY`, `CLAUDE_CODE_FORK_SUBAGENT`, `CLAUDE_CODE_MCP_TOOL_IDLE_TIMEOUT`, `CLAUDE_CODE_OTEL_HEADERS_HELPER_DEBOUNCE_MS`, `CLAUDE_CODE_SAFE_MODE`, `CLAUDE_CODE_SIMPLE` (set by `--bare`), `CLAUDE_CODE_SKIP_PROMPT_HISTORY`, `CLAUDE_CODE_SYNC_PLUGIN_INSTALL`, `CLAUDE_CODE_USE_POWERSHELL_TOOL`, `CLAUDE_AGENT_SDK_DISABLE_BUILTIN_AGENTS`, `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`, `CLAUDE_AX_SCREEN_READER`, `CLAUDE_REMOTE_CONTROL_SESSION_NAME_PREFIX`, `DISABLE_AUTO_COMPACT`, `DISABLE_AUTOUPDATER`, `ENABLE_TOOL_SEARCH`, `ENABLE_CLAUDEAI_MCP_SERVERS`, `MAX_MCP_OUTPUT_TOKENS`, `MAX_THINKING_TOKENS`, `MCP_TIMEOUT`, `MCP_TOOL_TIMEOUT`, `NO_COLOR`, `FORCE_COLOR`, `OTEL_METRICS_EXPORTER`, `CLAUDE_CODE_NEW_INIT` (interactive `/init` flow), `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD`.

**Non-obvious primitives Nav could compose over:**
- `claudeMd` managed-only key — embed CLAUDE.md content directly in managed settings (no separate file).
- `claudeMdExcludes` — selectively skip CLAUDE.md files by glob (monorepos with other teams' CLAUDE.md).
- `claudeMd` and `claudeMdExcludes` at any scope; merge arrays across scopes.
- Settings live-reload on `permissions`/`hooks`/`apiKeyHelper` — Nav could hot-reload engine config without restart.
- `skillOverrides` setting — override per-skill visibility from settings.json without editing SKILL.md.
- `worktree.baseRef: "head"` only accepts `"fresh"` or `"head"` — no arbitrary git refs (use `--worktree "#<pr>"` for PRs).
- `--setting-sources` CLI flag lets a single session opt out of `user`/`project`/`local` loading.
- `parentSettingsBehavior: "merge"` SDK option — embedder-supplied managed policy tightens but cannot loosen.

---

## 10. Memory / context

**Docs:** `https://code.claude.com/docs/en/memory`

**Summary:**
- Two complementary mechanisms:
  - **CLAUDE.md files** — you write persistent instructions; loaded into context at session start.
  - **Auto memory** — Claude writes its own notes based on corrections and preferences.
- Both are loaded at the start of every conversation. Treated as context, not enforced config (use PreToolUse hooks to enforce).
- **CLAUDE.md hierarchy (load order, broadest → most specific):**
  - **Managed policy:** `/Library/Application Support/ClaudeCode/CLAUDE.md` (macOS), `/etc/claude-code/CLAUDE.md` (Linux/WSL), `C:\Program Files\ClaudeCode\CLAUDE.md` (Windows). Cannot be excluded.
  - **User:** `~/.claude/CLAUDE.md`. Just you, all projects.
  - **Project:** `./CLAUDE.md` or `./.claude/CLAUDE.md`. Team-shared via VCS.
  - **Local:** `./CLAUDE.local.md`. Just you, current project. Add to `.gitignore`.
  - **Subdirectory CLAUDE.md:** loaded on demand when Claude reads files in that subdirectory.
- Files concatenated into context (no override). Order: filesystem root → working directory. `CLAUDE.local.md` appended after `CLAUDE.md` at each level.
- **`@path/to/import` syntax** in CLAUDE.md — relative to containing file, max depth 4 hops, imports expanded at launch. Skips Markdown code spans/fenced blocks. Backtick `` `@README` `` keeps literal, unbackticked `@README` imports.
- **First-time external import dialog** — Claude Code shows approval dialog listing files on first encounter.
- **Block-level HTML comments stripped** before context injection: `<!-- maintainer notes -->` doesn't consume tokens.
- **AGENTS.md compatibility:** Symlink or `@AGENTS.md` import from CLAUDE.md.
- **`/init` command:** Generates starting CLAUDE.md from codebase analysis. If exists, suggests improvements. `CLAUDE_CODE_NEW_INIT=1` enables multi-phase interactive flow (CLAUDE.md + skills + hooks proposal).
- **Settings precedence** in `claudeMd`/`claudeMdExcludes` config (managed overrides).
- **Size budget:** Target <200 lines per file. `imports` don't reduce context — they load at launch. Path-scoped rules help.
- **`.claude/rules/*.md` directory:** modular rules files. Recursive. Subfolders allowed. Path-scoped via `paths:` frontmatter globs.
- **User-level rules:** `~/.claude/rules/` apply to every project. Loaded before project rules (lower priority).
- **Symlinks:** `.claude/rules/` supports symlinks for cross-project sharing.
- **Auto memory (v2.1.59+):**
  - On by default. Toggle via `/memory` or `autoMemoryEnabled` setting or `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` env.
  - Stored at `~/.claude/projects/<project>/memory/` (per-git-repo; all worktrees share).
  - Custom location via `autoMemoryDirectory` setting.
  - File structure: `MEMORY.md` (entrypoint, first 200 lines / 25KB loaded into every session) + topic files like `debugging.md`, `api-conventions.md`.
  - First 200 lines or 25KB of `MEMORY.md` loaded at session start; rest on demand.
  - Topic files not loaded at startup; Claude reads them with standard file tools.
  - Plain markdown, human-editable.
- **Subdirectory discovery:** Claude reads CLAUDE.md / CLAUDE.local.md / rules in subdirectories when it reads files there.
- **Additional dirs:** `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD=1` loads memory files from `--add-dir` directories.
- **Compaction:** Project-root CLAUDE.md survives `/compact` and re-injects. Nested CLAUDE.md not re-injected automatically.
- **`InstructionsLoaded` hook** logs which instruction files loaded, when, why — for debugging.

**Non-obvious primitives Nav could compose over:**
- Memory is loaded as context, not enforced — use PreToolUse hooks for enforcement.
- `MEMORY.md` 200-line / 25KB cap is the auto-memory context budget — explicit token accounting.
- `autoMemoryDirectory` setting — relocate auto memory outside default location.
- `InstructionsLoaded` hook observability — instrument when/why files load.
- `/init` with `CLAUDE_CODE_NEW_INIT=1` — interactive bootstrap flow (CLAUDE.md + skills + hooks).
- `claudeMd` in managed settings — embed CLAUDE.md content without a file.

---

## Cross-cutting observations

1. **Context budget is first-class in Claude Code.** Skills have a 1% of context budget for descriptions; auto-memory has 200 lines/25KB; tool search defers MCP tools; MCP output has 25K token default with per-tool `anthropic/maxResultSizeChars` annotation; plugin tool descriptions truncated at 2KB. Every "loadable thing" has explicit accounting.

2. **Plugins are the unit of distribution.** Skills + agents + hooks + MCP servers + monitors + bin/ + settings.json can all ship as one plugin. Marketplace format with two official marketplaces (official + community), commit-SHA or version pinning, in-app submission.

3. **Worktrees + subagents compose.** `isolation: worktree` per-subagent, `EnterWorktree` tool, `--worktree` CLI, `WorktreeCreate`/`WorktreeRemove` hooks for non-git. Built-in primitives for parallel-isolated execution.

4. **Hooks are the universal side-effect channel.** 30+ event types, 5 handler types (command, http, mcp_tool, prompt, agent), exit-code-2 block + JSON-exit-0 control output. Identical handlers deduplicated automatically; matching handlers run in parallel.

5. **The plan/permission system is uniform.** `permissionMode` field works in subagents, skills, main thread. Modes: `default | acceptEdits | plan | auto | dontAsk | bypassPermissions`. `auto` uses a classifier model with trust boundaries.

6. **Headless is a first-class mode, not a hack.** `-p`, `--bare`, `--output-format stream-json`, `--json-schema`, `--max-budget-usd`, `--max-turns`, `--permission-prompt-tool`, `--include-hook-events`, `--agents '<json>'`, `--mcp-config`, `--strict-mcp-config`. `--bare` will become the `-p` default.

7. **MCP is the standard extension protocol.** Tools/resources/prompts distinction. Tools auto-discoverable; resources are @-mentionable; prompts are slash-command-style. Servers can update dynamically via `list_changed` and push events via channels. Claude Code itself is an MCP server via `claude mcp serve`.

8. **Tool naming is canonical, not display.** `TaskStop` (display "Stop Task"), `mcp__<server>__<tool>` etc. Permission rules and hook matchers use canonical names.

9. **`Agent` (formerly `Task`) is the agent-spawn primitive.** `Agent(name)` for subagents, `Agent(worker, researcher)` for allowlisted subagents, `Agent(*)` for any. `Agent(isolation:worktree)` parameter gates, `Agent(model:opus)` parameter gates.

10. **Persistence is multi-tier.** Session persistence (default 30-day `cleanupPeriodDays`), subagent transcript persistence, auto-memory, project-root CLAUDE.md survival across compaction, settings live-reload, plugin auto-load via `.claude-plugin/plugin.json`.
