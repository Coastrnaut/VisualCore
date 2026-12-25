# Specification Quality Checklist: R03-G18-03 — Wavefront Weaver: procedural level compiler and authored curriculum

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

- Adapted as in R03-G15-03 … R03-G17-03: this is a data-only game feature of a code-first project, so the spec names
  the shared steps it must reuse (the owner's reuse ruling and the archived prompt require it) and the committed
  R03-G18-01/02 rules it builds on; that is traceability, not a design choice, and the two "implementation details"
  items are ticked on that reading.
- Ticked by the lead (2026-12-25) on the reading of R03-G16-03 and R03-G17-03, whose checklists ticked the same
  wording; noted, so the clarify session can restate them as outcomes: SC-R03G1803-002 and SC-R03G1803-009 name test oracles (`WeaveSolverFixtures.plainCount`,
  `plainNearest`, `PuzzleValidator.certify`, a plain all-permutation test) and SC-R03G1803-004 names the two simulator
  runtimes. Their outcomes are measurable (counts out of 100, 0 disagreements), but they are not technology-agnostic.
  Earlier curriculum gates accepted the same wording; the clarify session may restate them as outcomes ("an
  independent count finds one placement") and tick the item.
- Every model value in the spec (the uniqueness survey, the 5,000-attempt probe, the full model compilation, the
  `certify` run, authored recipes, counterexamples and duplicate copies) was reproduced on the exact model of the
  committed R03-G18-01 rules and R03-G18-02 solver on 2026-12-25; the model's level fingerprints equal the pinned
  Swift fingerprints of all 10 committed fixtures and its solver equals the `g1802` model on 33 of 33 committed solver
  levels. Unbuilt behaviour is stated as a proposal.
- Unlike R03-G17-03, the model ports `SeededRandom`, `SeedDerivation` and `PuzzleWalk` exactly, so it predicts the
  catalog digest for a Swift compiler that follows the stated draw order; the spec still pins by the RECORD rule and
  treats a mismatch as a finding for planning.
- The clarify-level decisions (draw order, rejection reasons and order, twin rule, geometry key, stored catalog and
  decoder refusals, digest lines and RECORD pin, no lift) are taken in the specify session as Q1 … Q9.
- No shared lift is proposed (Q7): `LatticeSymmetry` was lifted at R03-G17-03 for this game, and no other game-free
  step is missing; the API baseline must stay unchanged (SC-R03G1803-008).
- Each of the 16 items was checked against the spec text: 5 user stories with acceptance scenarios, 12 functional
  requirements, 9 success criteria, the input schema, stored-catalog refusals and impossible states, nonfunctional
  guardrails, replay, invalid input, UI and limits, 3 counterexamples with exact expected outputs, code-only art
  acceptance assigned to R03-G18-04/05, provenance, exit gates, traceability to R03-G18-01/02, proposed files and the
  duplicate rejection condition.
