# Specification Quality Checklist: R02-G24-05 — Crystal Quarry: progression and player teaching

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

- Reason codes in the requirements are the experience's public contract, kept as in feature 525's spec.
- The tutorial texts, hint bound, star thresholds, daily multiplier and practice budget are settled in
  `/speckit-clarify`.
- Choices made in this draft, to confirm or change in `/speckit-clarify`:
  1. A hint's suggested step is the next play action of the certified actions, so a plane selection before a split on
     an unselected plane is a hint step of its own (it spends nothing) and exact hints replay the witness's action list.
  2. The tutorial steps are `cleave`, `lift`, `recover`, `done`, advancing only on accepted splits and lifts (never on
     select, rotate, unsplit or unlift), so a lift alone also advances them.
  3. Stars count accepted split and lift records of the play, undone ones included (as feature 525 counts effort);
     select, rotate, unsplit, unlift and the commit never count.
