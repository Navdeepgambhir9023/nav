# Rules

Mandatory rules distilled from `mistakes.nav` entries that recurred.
Skills, subagents, and the `PreToolUse` hook must obey these.

Format mirrors `CLAUDE.md`: short, imperative, no rationale (rationale
lives in `mistakes.nav` as the source entry).

## R-001: Verify parent directory before writing
Before `Write` or `Edit`, run `ls` on the parent directory if the path is
non-canonical. Never assume cwd; never resolve a bare filename against
the user's home directory.
Added: 2026-06-20. Source: M-001.

## R-002: Evidence capture order is /verify's job, not the executor's
Never write to `evidence/` files for a criterion before /verify is
dispatched. Evidence must be the output of the verification command,
not a pre-staged artifact. The verifier's freshness rule (evidence_mtime
≥ source_mtime) catches pre-staging, but only if the run is real.
Added: 2026-06-20. Source: M-002.