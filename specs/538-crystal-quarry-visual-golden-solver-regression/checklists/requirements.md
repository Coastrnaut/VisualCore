# Specification Quality Checklist: R02-G24-08 — Crystal Quarry: visual golden and solver regression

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

- The golden-set membership and the work bound are the regression's contract, kept as in feature 528's spec; the bound
  is the solver's own `workBound` (50,000; largest catalog work 1,840, level 94).
- Choices of this draft for `/speckit-clarify` to confirm or change:
  1. The 15 level frames (levels 1, 21, 41, 61 and 81 at tiers 0 … 2, the feature-533 render-test levels) show the
     certified plan made but not committed (the predicted report as ghosts), as feature 528 pins the plan before the
     run; the won state at lift fraction 1 is covered by the hero frame (level 1's certified plan and commit) and the
     broken marks by the failed frame (level 1's start plan committed, failing `buried`).
  2. The alteration levels are 1, 41 and 81 (bands 1, 3 and 5; level 1 a tutorial level); the list and count of
     alteration kinds over the level parts (size, seeds, bedrock, planes, nodes, seams, energy, budget, tutorial) and
     the witness parts are settled in clarify.
  3. The golden baseline is pinned only after R02-G24-05 … 07 are recorded (they may still change the picture); the
     solver regression, the memory check and the CI step do not wait.
- The golden set, digests, tolerances, memory bound and CI step are settled in `/speckit-clarify`.
