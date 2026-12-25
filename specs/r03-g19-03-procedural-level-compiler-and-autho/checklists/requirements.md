# Specification Quality Checklist: R03-G19-03 — Pendulum Timeglass: procedural level compiler and authored curriculum

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-25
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

- Adapted as in R03-G15-03 … R03-G18-03: this is a data-only game feature of a code-first project, so the spec names
  the shared steps it must reuse (the owner's reuse ruling and the archived prompt require it) and the committed
  R03-G19-01/02 rules it builds on; that is traceability, not a design choice, and the two "implementation details"
  items are ticked on that reading.
- The success criteria state outcomes (an exhaustive count finds one schedule, an independent breadth-first search
  reaches it in the stated toggles, the same digest on 3 of 3 platforms, the draft run equal to the committed run);
  their oracles (`TimeglassSolverFixtures.plainCount`, `plainNearestDepth`, `PuzzleValidator.certify`, the iOS 27.2
  and 26.5 runtimes, `TimeglassFixtures.plainPositions`) sit in "Evidence oracles" beside the criteria and in
  FR-R03G1903-006 and the exit gates, so "Success criteria are technology-agnostic" is ticked on the text itself.
- Every model value in the spec (the uniqueness survey, the 5,000-attempt probe, the full model compilation, the
  `validate` and `certify` runs, authored recipes, first drafts, counterexamples and duplicate copies) was reproduced
  on the exact model of the committed R03-G19-01 rules and R03-G19-02 solver on 2026-12-25; the model's level
  fingerprints equal the pinned Swift fingerprints of all 10 committed fixtures and its fast solver equals the
  `g1902` model on 400 random levels. Unbuilt behaviour is stated as a proposal.
- The model ports `SeededRandom`, `SeedDerivation` and `PuzzleWalk` exactly, so it predicts the catalog digest
  (4ae3d207…) for a Swift compiler that follows the stated draw order; the spec still pins by the RECORD rule (a
  non-failing helper, since the shared `checkPin` fails on "RECORD") and treats a mismatch as a finding for planning.
- The clarify-level decisions (draw order, hold classes, rejection reasons and order, no twin test, no `stranded`,
  geometry key with the line mirror, stored catalog and decoder refusals P1 … P6, digest lines and RECORD pin, no lift)
  were taken in the specify session as Q1 … Q9.
- No shared lift is proposed (Q7): the line mirror has one user and two images; the API baseline must stay unchanged
  (SC-R03G1903-008).
- Facts that differ from the archived product text are recorded, not hidden (Assumptions): synchronization is one tick
  (R03-G19-01), not "held for 5 fixed ticks"; three pendulums appear from band 4, four in band 5.
- Each of the 16 items was checked against the spec text: 5 user stories with acceptance scenarios, 12 functional
  requirements, 9 success criteria, the input schema, stored-catalog refusals and impossible states, nonfunctional
  guardrails, replay, invalid input, UI and limits, 3 counterexamples with exact expected outputs, code-only art
  acceptance assigned to R03-G19-04/05, provenance, exit gates, traceability to R03-G19-01/02, proposed files and the
  duplicate rejection condition.
