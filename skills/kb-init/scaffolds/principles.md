# Principles

Durable judgment calls for *this* project — the reasoning an agent
should apply when the rules don't cover the case in front of it.

Distinct from `rules.md`: a rule is a hard constraint you either obey
or violate. A principle is a bias that resolves a trade-off. When a
rule and a principle conflict, the rule wins.

`/loop` appends to this file at goal close when execution surfaces a
principle the KB didn't yet capture. Everything below is yours to
write — Nav never invents product judgment.

## Format

`## <short imperative name>`
One paragraph: the bias, and the trade-off it resolves.
Then, if useful, `**Exception:**` lines for where it does not hold.

## Rigor ladder

How much process a change deserves, from lightest to heaviest. Define
your project's own rungs — the point is that most changes sit low on
the ladder and only some earn the expensive treatment.

<!-- Example shape; replace with your own.

## Match rigor to blast radius
Prefer the lightest process that still catches the failure mode that
matters. A copy tweak does not need the ceremony a schema migration
does.

**Exception (trust boundaries):** auth, payment, permissions, and any
data-loss path always take the heaviest rung regardless of diff size.
`/goal --research` escalates a bug to the Researcher when it touches
one of these; keep this list current or that escalation goes stale.

-->

## Principles

<!-- Add project principles below this line. -->
