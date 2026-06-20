# Architecture

## System overview

A 1-paragraph description of how the major pieces fit together. What
runs where, what talks to what, where data lives.

## Components

For each major component:

- **Name** — one-line purpose
- **Location** — directory or file
- **Owns** — what state or contract this component is responsible for
- **Talks to** — its neighbors in the system

<!-- Example:
- **Goal intake** — turn a vague ask into a verifiable contract
  - Location: `skills/goal/SKILL.md`
  - Owns: `contract.json`, registry entry
  - Talks to: `/plan` (provides contract), `/verify` (consumes contract)
-->

## Data flow

The path of a typical request or operation, traced end to end. If the
system has multiple distinct flows, list each.

## Storage

What's persisted, where, and why. Schemas if relevant — link to the
canonical schema file rather than duplicating it here.

## External dependencies

Libraries, services, APIs. Note any version pins or constraints.

## Design decisions

For each non-obvious choice: what was decided, why, and what was
rejected. Link to `decisions.md` for the full ADR record.