---
framework: react
applies_to: [nextjs, remix, vite-react]
version_range: ">=18.0.0"
last_reviewed: 2026-06-25
---

# Architecture Pack: React

This pack guides `/plan` and the PreToolUse hook for any change inside a
React project (Next.js App Router, Remix, or Vite-React). Read it before
decomposing a feature; consult it again during `/verify`.

The pack is intentionally short. It encodes a few hard rules, not
a tutorial. When a rule feels wrong for the situation, raise the
question in the goal's "Open questions" section — do not silently
violate it.

## Boundary signals

A "React architectural decision" appears whenever one of the
following boundaries must be crossed. If none of them is touched,
the change is local and this pack is informational only.

### Component decomposition

A component is the unit of reuse and isolation. When one component
starts to do several jobs (fetching, formatting, layout, validation),
split it. A component with more than 200 LOC, or more than 3
`useState` calls, is treated as a god-component and flagged.

### State ownership

State has a home. The question is always: does this state belong to
the component, to a shared context, or to an external store? Wrong
ownership shows up as either prop-drilling (> 2 levels) or as
re-render storms (a single piece of global state in component-local
storage that re-renders the whole tree).

### Data-fetching layer

How and where data is fetched defines the rendering model. In the
Next.js App Router, the default is the server-component. Client-side
fetch belongs to SWR or TanStack-Query. A `useEffect` that fetches
on mount is almost always the wrong default.

### Routing boundary

The route tree is the strongest isolation boundary in a React app.
Server-only code, layouts, error boundaries, and loading states all
hang off it. Cross-route imports of internal modules signal a leak.

### Styling isolation

Styling choices (Tailwind, CSS-Modules, CSS-in-JS) are reversible
locally. What is not reversible is mixing them inside a single
component. Pick one per component and stick to it.

## Allowed patterns

These are the canonical shapes the pack expects to see. Match them
unless a goal declares an explicit exception.

| Pattern | One-line description |
|---|---|
| `Component does one thing` | A component renders one view; logic is extracted into hooks or sub-components. |
| `Hooks at top of component` | All hooks called unconditionally at the top of the function body. |
| `Server-component default for Next App Router` | Pages are server-rendered unless they need interactivity or browser APIs. |
| `SWR for client-side cache invalidation` | Client fetches use SWR (or TanStack-Query) for cache, dedup, and revalidation. |
| `Route handler in app/api/` | HTTP endpoints live in `app/api/<route>/route.ts`; do not invent ad-hoc servers. |
| `Typed props via interface Props` | Every component declares a `Props` interface (or `type Props`); no `any`. |
| `Error boundary per route segment` | Each route segment exports `error.tsx` (or `ErrorBoundary` in Remix) at the smallest sensible scope. |

## Forbidden patterns

These shapes block the PR. They are not "code smell" — they are
hard stops.

- god-component (> 200 LOC with > 3 `useState`)
- `useEffect` for data-fetching in App Router (server-component is the answer)
- prop-drilling > 2 levels (lift-state or context)
- inline `style={{}}` for repeated values (use Tailwind/CSS-Modules)
- direct `localStorage` access in render (use `useEffect`)
- dynamic `import()` for static deps (slows initial paint)

## Decision prompts

Before writing code, the founder (or `/plan`) must answer these
four questions. The answers are recorded in the goal's contract.

1. **Server-component or client-component for the new route?**
   Default is server. Choose client only when you need state, effects, or browser APIs.
2. **Where does state live — local / context / store?**
   Local first, context second, external store (Zustand, Redux) last.
3. **What data-fetching strategy?**
   Server-component fetch, SWR, or route handler — and why this one.
4. **Where does the new component sit in the route tree?**
   The route tree defines isolation; pick the smallest segment that owns the concern.

## Reviewer rubric

`/verify` applies this rubric. The contract may add project-specific
checks; it may not weaken these.

- **PASS** — every component ≤ 200 LOC, no `useEffect` for
  data-fetching in App Router, no prop-drilling > 2 levels, no
  inline styles for repeated values, all four decision prompts
  answered in the contract.
- **CHANGES** — any of the above violated; the PR is fixable and
  the fix is small enough to not require a new plan.
- **FAIL** — only when the contract declares an extension path
  that bypasses these rules (for example, a legacy integration
  with `useEffect` fetch). FAIL forces a re-plan; the pack rules
  are not relaxed by a CHANGES verdict.
