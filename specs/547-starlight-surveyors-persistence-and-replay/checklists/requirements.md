# Specification Quality Checklist: R02-G25-07 — Starlight Surveyors: persistence and replay

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details)
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

- The snapshot schema and replay controls are the experience's public contract, kept as in feature 537's spec.
- The schema 3 shape, reconciliation rules, replay controls and sound persistence are settled in `/speckit-clarify`,
  following feature 537's answers (as built at R02-G24-07) where the games agree.
- `/speckit-clarify` (session 2026-11-29) re-validated every item; no marker changed state (all stay checked). Its five
  answers settle the three draft choices, each as the draft recorded it:
  1. **Trace form:** the winning play's effective actions (turns, zooms and locks not undone, a lock taken back by an
     unlock left out with that unlock, an undone failed commit left out, then the commit), clarification Q2.
  2. **Trace length bound:** 64 actions verify, as in 537; an honest trace holds at most 24 turns and zooms, one lock
     per checkpoint (6 at most) and the commit, 31 in all (checked against the kernel's rules), clarification Q2.
  3. **Replay step granularity:** one step per trace action (a lock is its own step, so each step's fingerprint is one
     witness fingerprint), clarification Q4.
- Also settled: schema 3 and migrations 1 → 2 → 3 with the sound choice saved (Q1), reconciliation and the dropped
  count (Q3), refusal codes `r02-g25.no-replay`, `r02-g25.replay-end`, `r02-g25.replay` (Q4) and the test seed 5_470
  (Q5). One draft edge case was corrected: a redo never wins (a redone commit fails again; a won play is final).
