---
goal_id: clean-goal
schema: 2
status: APPROVED
tasks:
  - id: T1
    title: Implement WidgetBuilder for criterion C1
    phase_file: 01-t1.md
    acceptance: |
      scripts/_smoke_types.py exists and defines a WidgetBuilder class
      that satisfies criterion C1.
    covers_criteria: [C1, C-NONEXISTENT]
  - id: T2
    title: Wire RuleRegistry for criterion C2
    phase_file: 02-t2.md
    acceptance: |
      The RuleRegistry helper exposes a load function that satisfies
      criterion C2.
    covers_criteria: [C2]
---

# Clean goal — drift-check smoke control

This plan overview exists only to back the `clean-goal` drift fixture.
It is intentionally minimal: two mandatory criteria, each covered by one
task whose phase file mentions the relevant acceptance noun.