# Principles

The founding engineering principles of this project — the *how* behind
"what we ship" that lives in `product.md` and "how it's built" in
`architecture.md`. Principles are **the senior dev's reflexes**, not
project-specific rules (those go in `rules.md`) and not engine
constraints (those go in `.loop/memory/rules.md`).

A principle is mandatory when a contributor (human or agent) faces the
choice it covers. Reach for the principle first; reach for the rule
second.

## The Ladder

Before writing code, stop at the first rung that holds. The ladder is
a reflex, not a research project — two rungs work, take the higher one
and move on.

1. **Does this need to exist at all?**
   Speculative need = skip it, say so in one line. (YAGNI)

2. **Does the standard library do it?**
   Use it. Reimplementing stdlib is debt with interest.

3. **Does a native platform feature cover it?**
   `<input type="date">` over a picker lib. CSS over JS. A DB
   constraint over app code. The platform ships more than most code
   thinks.

4. **Does an already-installed dependency solve it?**
   Use it. Never add a new dependency for what a few lines can do.

5. **Can it be one line?**
   One line.

6. **Only then:** the minimum code that works.

The ladder is **lazy, not negligent**. Validation at trust boundaries,
error handling that prevents data loss, security, accessibility — those
are off-limits for cuts. The principle is *minimum code*, not *minimum
thinking*.

## Source

The ladder is adapted from
[Ponytail](https://github.com/DietrichGebert/ponytail) (MIT, Dietrich
Gebert). Ponytail's contribution: formalizing "do less" as a
**protocol** — six stoppable rungs instead of one judgment call — and
pairing every shortcut with a `ponytail:` comment that names its
ceiling and upgrade path. We use the same ladder; we name the debt
entries in `.loop/memory/debt.nav` instead of relying on the comment
alone.

## Marking deliberate shortcuts

When you cut a rung below 6, the code carries a comment marker so the
deferral is tracked, not forgotten:

```
# ponytail: <ceiling>, <upgrade path>
// ponytail: this exists, single-call inline
/* ponytail: O(n^2) scan, switch to index when n > 10k */
```

Format: `<comment-prefix> ponytail: <ceiling>. <upgrade path>`.
Examples in `kb/decisions.md` cover the canonical forms.

A `ponytail:` comment with no upgrade path or no ceiling is a
**no-trigger** marker — these rot silently and should be either
filled in or deleted. `/debt` (run by `/loop` before META-REVIEW)
flags no-trigger entries.

## When the ladder does not apply

- **Trust boundaries.** Input validation, auth, payment, anything where
  the cost of being wrong is the user's data or money.
- **Hardware-adjacent code.** A real clock drifts, a real sensor reads
  off, a motor controller runs a few percent fast. Leave the
  calibration knob. The physical world needs tuning a minimal model
  can't see.
- **Non-trivial logic.** A branch, a loop, a parser, a money or
  security path leaves ONE runnable check behind — the smallest thing
  that fails if the logic breaks. An `assert`-based `demo()`,
  `__main__` self-check, or one small `test_*.py`. No frameworks, no
  fixtures, no per-function suites unless asked.
- **User-explicit full versions.** If the founder says "build the
  full thing", build it. The ladder applies by default; explicit
  overrides win.

## How this fits the loop

- **`/goal` intake:** if the contract requests a feature that's
  obviously below rung 1, surface the ladder rung before starting.
- **`/loop` step 11 (dispatch):** every executor subagent prompt
  includes the ladder preamble.
- **`/loop` step 16 (review):** the reviewer subagent's first
  question is "which rung did you stop at, and why?"
- **`/loop` step 24a-pre (debt harvest):** `/debt` reads every
  `ponytail:` comment produced this goal and appends to
  `.loop/memory/debt.nav`. No-trigger markers get a follow-up event.
- **`/loop` step 24b (KB UPDATE):** if the goal introduced a new
  principle-derived pattern (e.g., "we always reach for stdlib's X
  instead of pulling in Y"), append to `principles.md`.

## Boundaries

The ladder governs *what we build*, not *how we talk*. Pair with
short, direct prose when reporting — the explanation is shorter than
the code, or it gets cut. The ladder applies to features; the
documentation standards in `kb/product.md` govern copy.

The shortest path to done is the right path. The shortest code that
*works* is the shortest path.
