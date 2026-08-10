---
name: taste-nextjs
description: Runtime guardrail for Next.js edits. Loaded when the file path matches `next.config.*`, `**/app/**`, `**/pages/**`, `middleware.ts`, `**/route.ts`, or `**/route.js`. Soft-warns on App Router boundary violations, RSC serialization holes, mixed caching configs, and unsafe HTML. The planning-time companion lives at `kb/architecture-packs/nextjs.md`.
license: Proprietary
compatibility: claude-code (primary), agentskills.io-compliant harnesses (e.g. codex). Grep-based; no Node runtime required.
metadata:
  version: 1
  author: nav
  tags:
    - taste
    - nextjs
    - app-router
    - rsc
    - boundary
  entrypoints:
    - check_nextjs_boundary
allowed-tools: Read Grep
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

# Taste — Next.js

Runtime guardrail for Next.js. This skill does NOT design —
that is the pack's job (`kb/architecture-packs/nextjs.md`). This
skill **catches forbidden patterns** as they are written, by
the PreToolUse hook, before the file lands on disk.

The hook invokes `check_nextjs_boundary` with the file path
and the proposed diff. The skill returns either `OK` or a
soft-warning with the matched rule. The hook is advisory —
it never blocks the write.

## When to load

The hook loads this skill when the file path matches **any** of:

- `next.config.*` (`.js`, `.mjs`, `.ts`)
- `**/app/**` — App Router tree (routes, layouts, server actions, route handlers)
- `**/pages/**` — Pages Router tree (legacy)
- `middleware.ts` / `middleware.js` — Edge-runtime middleware at project root
- `**/route.ts` / `**/route.js` — Route handlers (HTTP endpoints)

If the path matches none of the above, the skill is silent.

## Boundary checks

Each rule below is a grep pattern. The hook soft-warns when
the proposed edit matches. The list mirrors the forbidden
patterns in `kb/architecture-packs/nextjs.md` (Decision
prompts: Section 1.4).

### 1. `'use client'` inside `app/**/layout.tsx` (server-component boundary violation)

```
grep -nE "^['\"]use client['\"]" "$file"
```

A `"use client"` directive at the top of any `layout.tsx`
under `app/` pushes the **entire subtree** to the client. It
defeats React Server Components — every descendant renders
on the client even if it does not need to.

Fix: keep `layout.tsx` as a server component. Move the
client boundary **down** to a leaf component, and import
that leaf into the layout.

### 2. `getServerSideProps` in App Router

```
grep -nE "getServerSideProps|getStaticProps" "$file"
```

These two functions are Pages Router primitives. They
silently do nothing in App Router (no error, no data, no
SSR) — the most common App Router footgun.

Fix: read data in the server component, or in a `route.ts`
handler for write paths.

### 3. `dangerouslySetInnerHTML` without sanitization

```
grep -nE "dangerouslySetInnerHTML" "$file"
```

Every use of `dangerouslySetInnerHTML` requires an explicit
sanitizer (`DOMPurify` or equivalent). A bare assignment is
XSS by default.

Fix: pipe the string through `DOMPurify.sanitize(...)` (or
an equivalent) before passing to `dangerouslySetInnerHTML`.

### 4. `fetch(.*cache: 'no-store'.*)` paired with `revalidate` config

```
grep -nE "cache:\s*['\"]no-store['\"]" "$file"
grep -nE "export\s+const\s+revalidate\s*=" "$file"
```

The two caching strategies fight each other on the same
route. Pick one: either `revalidate = N` for ISR, or
`fetch(..., { cache: 'no-store' })` for per-call freshness.

Fix: keep the caching story consistent within each route.
If the contract calls for ISR, set `revalidate` and remove
per-fetch `cache: 'no-store'`. If the route needs per-call
freshness, use `cache: 'no-store'` and remove `revalidate`.

### 5. Raw `<a href="/...">` for internal navigation

```
grep -nE "<a\s+href=['\"]/" "$file"
```

Full-page reload. Breaks App Router prefetch and client
state.

Fix: use `<Link href="...">` from `next/link`.

### 6. `process.env.SECRET` accessed from a client component

```
grep -nE "process\.env\." "$file" | grep -v "NEXT_PUBLIC_"
```

A client component reading a non-`NEXT_PUBLIC_` env var
silently gets `undefined` — and the read itself leaks the
variable name into the client bundle.

Fix: read the env on the server; if the value is genuinely
client-safe, rename with `NEXT_PUBLIC_` prefix.

## Out of scope

This skill does NOT police:

- **Component-level concerns** (props, hooks, state ownership,
  styling). Those live in `skills/taste/react/SKILL.md`.
- **TypeScript config, ESLint, Prettier** — handled by the
  language server / formatter.
- **Non-Next.js routing** (TanStack Router, React Router
  standalone, custom routers). Out of scope for this pack.
- **Build / deploy config** (Vercel, Docker, CI). The pack
  covers Next.js-shaped decisions; infra lives elsewhere.
- **Pages Router migration shims** — these may be declared
  as an explicit bypass in the goal contract (see the
  Reviewer rubric's FAIL clause in the pack).

## When in doubt

The pack is the source of truth:
`kb/architecture-packs/nextjs.md`. If a rule conflicts with
the pack, the pack wins and this skill should be patched.
If the situation is genuinely novel, escalate to the {OWNER}
rather than overriding the soft-warn silently.