---
name: taste-react
description: Runtime guardrail for React code (Next.js App Router, Remix, Vite-React). Load on *.tsx, *.jsx, components/, app/, pages/ edits. Soft-warns on god-components, useEffect-fetch anti-pattern, prop-drilling > 2 levels, repeated inline style={{}}, and direct localStorage access in render. Mirrors the planning-time rules in kb/architecture-packs/react.md so the PreToolUse hook and the plan-phase taste the same boundaries.
license: Proprietary
compatibility: claude-code (primary), agentskills.io-compliant harnesses. Requires grep, awk.
metadata:
  version: 1
  author: nav
  tags:
    - taste
    - react
    - nextjs
    - guardrail
  pack: kb/architecture-packs/react.md
allowed-tools: Read Grep Bash
---

# Taste: React

Runtime mirror of the React architecture pack. The pack at
`kb/architecture-packs/react.md` is what `/plan` reads; this file is
what the PreToolUse hook consults when an edit lands in a React file.
Both halves must agree on the same boundaries — if you change a rule
here, change it in the pack too (and vice versa).

## When to load

Load this skill only when the file path being edited matches at least
one of:

- `*.tsx`
- `*.jsx`
- `**/components/**`
- `**/app/**`
- `**/pages/**`

If none of these match, defer to a more specific taste skill (or, for
non-React code, the relevant framework's pack).

## Boundary checks

The hook soft-warns when an edit matches any of the following. Soft-
warn means: surface the rule to the agent, do not block the edit.

1. **`useEffect.*fetch\(.*then\(`** — `useEffect` that fetches and
   then-chains is the App-Router data-fetching anti-pattern. Default
   to a server-component or SWR; client `useEffect` fetch is only
   acceptable when the contract declares an exception (e.g. legacy
   integration in `CHANGES` rubric).
2. **God-component regex** — `function [A-Z]\w+\(props\) {[\s\S]{50,200}useState`
   flags a function-style component whose body is large and contains
   `useState`. Combined with the pack's > 200 LOC / > 3 `useState`
   thresholds, this is the canonical "split me" signal.
3. **Inline `style={{}}` count > 3 in a single component** — repeated
   inline styles are a styling-isolation leak. Pick one of Tailwind,
   CSS-Modules, or CSS-in-JS per component; do not mix.
4. **Prop-drilling heuristic** — a prop name appearing in more than 2
   component signatures without an intervening `createContext` /
   `useContext` call is treated as drilling. Lift state, add context,
   or move to an external store (Zustand, Redux) per the pack's
   ownership rule.
5. **`localStorage` access in render** — direct `localStorage.getItem`
   or `setItem` outside `useEffect` is a render-phase side effect
   and is forbidden.
6. **Dynamic `import()` of a static dep** — dynamic import for code
   that is statically known to ship with the bundle slows initial
   paint. Flag and request a static import unless the import is
   behind a route boundary.

These are phrased as imperative "if the edit matches X, soft-warn"
rules so the hook can apply them mechanically.

## Soft-warn examples

Concrete code shapes the hook can grep for. Each example is the
canonical anti-pattern; the soft-warn copy is the line the hook
emits.

### 1. `useEffect` for data-fetching (App Router)

```tsx
// BAD: client-side fetch inside useEffect
useEffect(() => {
  fetch("/api/users")
    .then(r => r.json())
    .then(setUsers);
}, []);
```

Soft-warn: *"Server-component or SWR is the default. `useEffect` for
data-fetching in the App Router is forbidden unless the contract
declares a legacy exception."*

### 2. God-component (function-style with body that contains `useState`)

```tsx
// BAD: one component does fetching, layout, validation, formatting
function UserDashboard(props) {
  const [users, setUsers] = useState([]);
  const [filter, setFilter] = useState("");
  const [sort, setSort] = useState("asc");
  const [page, setPage] = useState(0);
  // ...200+ LOC of mixed concerns...
}
```

Soft-warn: *"> 200 LOC with > 3 useState is a god-component. Split
into sub-components and hooks."*

### 3. Repeated inline `style={{}}`

```tsx
// BAD: more than 3 inline-style usages in the same component
<div style={{ padding: 8, color: "red" }}>...</div>
<span style={{ padding: 8, color: "red" }}>...</span>
<button style={{ padding: 8, color: "red" }}>...</button>
<p style={{ padding: 8, color: "red" }}>...</p>
```

Soft-warn: *"Inline `style={{}}` repeated > 3 times in one component.
Pick Tailwind, CSS-Modules, or CSS-in-JS and stick to it."*

### 4. Prop-drilling > 2 levels

```tsx
// BAD: `user` threaded through three components without context
<App user={user}>
  <Layout user={user}>
    <Sidebar user={user}>      // 3 levels down — lift state or add context
      <UserCard user={user} />
    </Sidebar>
  </Layout>
</App>
```

Soft-warn: *"Prop appears in > 2 component signatures without
context. Lift state to a parent, create a context, or move to an
external store."*

### 5. `localStorage` in render

```tsx
// BAD: side effect during render
function ThemeToggle() {
  const theme = localStorage.getItem("theme"); // runs every render
  return <div className={theme}>...</div>;
}
```

Soft-warn: *"Direct `localStorage` access in render is a render-phase
side effect. Wrap reads in `useEffect` or use a store."*

## Decision prompts (planning-time reminder)

The hook does not answer these — they belong in the goal contract —
but it echoes them when the edit crosses a boundary:

1. Server-component or client-component for the new route?
2. Where does state live — local, context, or store?
3. What data-fetching strategy — server-component fetch, SWR, route handler?
4. Where does the new component sit in the route tree?

If the contract does not answer these for the touched route, soft-
warn that the decision is unrecorded.

## Out of scope

This skill does NOT police:

- **Python** — see the Python taste skill (Task 4.6).
- **Go** — see the Go taste skill when it ships.
- **Non-React JavaScript / TypeScript** — vanilla Node, Express,
  Deno, Bun, plain DOM scripts. These have their own boundaries.
- **Vue / Svelte / Solid / Angular** — separate framework, separate
  pack. Do not apply React rules to a `.vue` file.
- **Build config** — `vite.config.ts`, `next.config.js`,
  `webpack.config.js` are infrastructure; their boundaries live in
  the relevant framework pack, not here.
- **CSS-only files** — `.css`, `.scss`, `.module.css` are styled by
  the styling-isolation rule only when they appear inside a component
  that already triggers another rule.

If the file matches none of the "When to load" patterns, this skill
stays silent.

## Hook integration

The PreToolUse hook reads this file once per session, caches the
boundary-check list, and matches each edit against the regexes in
order. Soft-warn = emit to the agent, allow the edit. Hard-stop is
reserved for the contract-declared exception path (see pack's
`FAIL` rubric).

When a rule here and a rule in the pack disagree, the pack wins —
this file is a mirror, not a source of truth.