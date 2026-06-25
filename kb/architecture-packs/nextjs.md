```
framework: nextjs
applies_to: [app-router, pages-router, middleware]
version_range: ">=14.0.0"
last_reviewed: 2026-06-25
```

# Next.js Architecture Pack

Planning-time guidance for Next.js apps. Read this before
`/plan` decomposes a goal that touches routing, data-fetching,
auth, or rendering. The companion runtime guardrail lives at
`skills/taste/nextjs/SKILL.md`.

This pack is framework-specific. Component-level concerns
(props, hooks, state ownership, styling) live in
`kb/architecture-packs/react.md`. Cross over only when a
decision is uniquely Next.js-shaped (e.g. server component vs
route handler, ISR vs dynamic).

## Boundary signals

A decision is "Next.js architectural" when it crosses one of
these boundaries. If none of these move, the question belongs
to the React pack instead.

- **App Router vs Pages Router** — App Router is the default
  for any new project (`app/` directory, React Server
  Components). Pages Router (`pages/`) is legacy and only
  chosen when migrating an existing app or supporting a plugin
  that requires it. New routes always go in `app/`.
- **Route group vs nested layout** — `(group)/` folders
  organize routes without affecting the URL; nested
  `layout.tsx` files wrap children with shared chrome. Pick
  one based on whether the boundary is structural (layout) or
  organizational (group). A folder that needs its own
  `<html>`/`<body>` or its own data-loading shell is a
  nested layout, not a group.
- **Server actions vs route handlers** — A server action is a
  function annotated with `"use server"` invoked from a form
  or a client component. A route handler is a `route.ts` file
  exposing an HTTP endpoint. Use server actions for form
  mutations and tightly-coupled UI flows; use route handlers
  for webhooks, third-party callbacks, and any endpoint a
  non-Next.js client must hit.
- **Middleware boundary** — `middleware.ts` at the project
  root runs on every request that matches its `config.matcher`.
  Reserve it for cross-cutting concerns: auth redirects,
  A/B cookie assignment, header rewrites, geo-routing. Do not
  put business logic in middleware — it runs on the Edge
  runtime with a restricted API surface.
- **`next/image` / `next/font` / `next/link` enforcement** —
  These three helpers exist to fix the same three mistakes
  repeatedly: layout shift from raw `<img>`, FOUT from
  ad-hoc Google Fonts, and full-page reloads from raw `<a>`.
  Use the helpers, not the underlying primitives.
- **RSC serialization boundary** — `"use client"` is a
  one-way door. Once a module is a client component, every
  import becomes a serialized prop. Keep client components
  small and leaf-level; let server components own data
  fetching and pass already-fetched values down as props.
  Props across the boundary must be JSON-serializable — no
  functions, no `Date`, no class instances, no `Map`/`Set`.
- **ISR vs SSR vs static export** — Static (default) renders
  at build time. ISR (`export const revalidate = N`) rebuilds
  in the background. SSR (`export const dynamic = "force-dynamic"`)
  renders per request. No-store (`fetch(..., { cache: "no-store" })`)
  opts specific calls out of caching. Pick the cheapest
  option that satisfies the data-freshness requirement.
- **Env var access discipline** — Variables without the
  `NEXT_PUBLIC_` prefix are server-only and must never be
  referenced from a client component. Variables with the
  prefix are inlined at build time; do not put secrets there.
  Validate env shape with a single typed module at startup,
  not ad-hoc reads throughout the code.
- **`app/api/` vs `route.ts` co-location** — A `route.ts` may
  live next to the page that calls it (`app/dashboard/route.ts`),
  or in a dedicated `app/api/...` tree. Use `app/api/` for
  public HTTP endpoints; use co-located `route.ts` only for
  internal handlers that one route segment needs.

## Allowed patterns

Canonical patterns the taste layer promotes. Use these unless
a decision prompt below says otherwise.

- **App Router for new projects** — `app/` directory, RSC by
  default, layouts instead of `_app.tsx`.
- **Server component default for data** — Fetch data in the
  server component, not in `useEffect`. Pass serializable
  values down to client leaves.
- **Route handler in `app/api/...`** — For HTTP endpoints
  consumed by external clients, webhooks, or non-Next code.
- **Server action for form mutations** — Annotate with
  `"use server"`, call from a form `action={...}` or a
  client transition.
- **Middleware in `middleware.ts`** — For auth redirects,
  header rewrites, and A/B assignment only.
- **`next/image` / `next/font` / `next/link`** — For images,
  fonts, and internal navigation respectively.
- **Typed env via a single module** — One `env.ts` exports a
  validated object; everything else imports from it.

## Forbidden patterns

Bulleted list of anti-patterns the taste layer blocks. Each
maps to a specific failure mode.

- `getServerSideProps` / `getStaticProps` in App Router — use
  server components or `route.ts` instead.
- `"use client"` at the top of a `layout.tsx` — pushes the
  entire subtree to the client, defeating RSC.
- `dangerouslySetInnerHTML` without an explicit sanitizer
  (`DOMPurify` or equivalent) — XSS by default.
- `fetch(..., { cache: "no-store" })` paired with
  `export const revalidate` — the two configs fight each
  other; pick one caching story per route.
- `process.env.SECRET` accessed from a client component —
  silently inlined as `undefined`; either move the read to
  the server or rename with `NEXT_PUBLIC_` (only for
  non-secrets).
- Raw `<a href="/...">` for internal navigation — full page
  reload, breaks App Router's prefetch and client state.
- Business logic in `middleware.ts` — Edge runtime has no
  Node APIs, no native modules, no `fs`; logic there is also
  unmeasurable in normal observability tooling.
- `dynamic(() => import(...))` for a module that is already in
  the initial bundle — `dynamic` is for code-splitting, not
  ceremony.
- `export const dynamic = "force-dynamic"` on a route that
  has no per-request data — wastes a render per request.
- Calling a server action from a non-form context without
  thinking about revalidation — stale UI by default; pair
  with `revalidatePath` or `revalidateTag`.

## Decision prompts

Four questions the founder must answer before `/plan`
decomposes a Next.js-shaped goal. Answer in the contract
intake; do not defer.

1. **New route — App Router or Pages Router?**
   Default: App Router. Pages Router only when migrating
   existing code or supporting a Pages-only plugin.
2. **Data source — server-component fetch, server action, or
   route handler?**
   Read path: server-component `fetch`. Write path from a
   form: server action. External HTTP endpoint: route
   handler. Webhook or third-party callback: route handler
   with raw `Request`/`Response`.
3. **Auth — middleware, RSC guard, or client guard?**
   Cross-route redirect (e.g. unauthenticated → `/login`):
   `middleware.ts`. Per-page role check with server-rendered
   fallback: guard in the server component. Client-only
   gating of UI fragments: client guard. Pick the cheapest
   layer that enforces the rule on every code path.
4. **Caching — static, ISR, dynamic, or no-store?**
   Static (build-time) is the default. ISR
   (`revalidate = N`) for content that ages on a known
   cadence. Dynamic (`dynamic = "force-dynamic"`) for
   per-request data. `cache: "no-store"` only for specific
   fetches that must be fresh, never as a route-wide escape
   hatch.

## Reviewer rubric

`/verify` checks these items. Each maps to PASS / CHANGES /
FAIL. The reviewer is a subagent; be explicit in the report.

- **PASS** — all of the following hold:
  - New routes are in `app/`, not `pages/`.
  - No `"use client"` at the top of any `layout.tsx`.
  - Server components own data fetching; no `useEffect` +
    `fetch` for primary data in App Router.
  - `next/image`, `next/font`, `next/link` are used for
    images, fonts, and internal links respectively.
  - Middleware contains no business logic (auth redirect,
    header rewrite, or A/B only).
  - Caching story is consistent within each route: either
    `revalidate`, `dynamic`, or per-fetch `cache` — never
    mixed.
  - Server actions paired with `revalidatePath` /
    `revalidateTag` when the mutation invalidates a read
    path.
  - Env access goes through a single typed module; no raw
    `process.env` reads in components.
- **CHANGES** — any of the above is violated. The reviewer
  lists each violation with file path and line range.
- **FAIL** — only when the contract declares an extension
  path that explicitly bypasses one of these rules (e.g.
  "migrate from Pages Router, ship a `getServerSideProps`
  shim in this goal"). Even then, the bypass must be named in
  the contract, not discovered at review time.
