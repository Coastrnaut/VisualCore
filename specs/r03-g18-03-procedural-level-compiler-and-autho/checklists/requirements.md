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
- Re-validated after the clarify session (2026-12-25): SC-R03G1803-002, 004 and 009 now state outcomes (an
  exhaustive count finds one placement, an independent breadth-first search reaches it in the stated moves, the same
  digest on 3 of 3 platforms, the pair rule equal to an exhaustive relabeling test); their oracles
  (`WeaveSolverFixtures.plainCount`, `plainNearest`, `PuzzleValidator.certify`, the iOS 27.2 and 26.5 runtimes, the
  permutation helper) moved to "Evidence oracles" beside the criteria and to FR-R03G1803-006 and the exit gates. The
  item "Success criteria are technology-agnostic" is therefore ticked on the text itself, no longer on the reading of
  earlier gates.
- Every model value in the spec (the uniqueness survey, the 5,000-attempt probe, the full model compilation, the
  `certify` run, authored recipes, counterexamples and duplicate copies) was reproduced on the exact model of the
  committed R03-G18-01 rules and R03-G18-02 solver on 2026-12-25; the model's level fingerprints equal the pinned
  Swift fingerprints of all 10 committed fixtures and its solver equals the `g1802` model on 33 of 33 committed solver
  levels. Unbuilt behaviour is stated as a proposal.
- Unlike R03-G17-03, the model ports `SeededRandom`, `SeedDerivation` and `PuzzleWalk` exactly, so it predicts the
  catalog digest for a Swift compiler that follows the stated draw order; the spec still pins by the RECORD rule and
  treats a mismatch as a finding for planning.
- The clarify-level decisions (draw order, rejection reasons and order, twin rule, geometry key, stored catalog and
  decoder refusals, digest lines and RECORD pin, no lift) were taken in the specify session as Q1 … Q9; the clarify
  session added five answers: the nine draw-order details the digest depends on and the port check (five pinned
  first-draft fixtures, the model digest a recorded expectation), the outcome form of SC-002/004/009, CI group c kept
  with an estimate of about 21 s of new tests, `detour`, λ 2 and 3 and four sources kept as specified with corrected
  rationale, and the full decoder order with the six checks W1 … W6. No model value changed (`catalog.py` rerun:
  digest 83abe769… unchanged); new model figures are marked (model) in the spec.
- No shared lift is proposed (Q7): `LatticeSymmetry` was lifted at R03-G17-03 for this game, and no other game-free
  step is missing; the API baseline must stay unchanged (SC-R03G1803-008).
- Each of the 16 items was checked against the spec text: 5 user stories with acceptance scenarios, 12 functional
  requirements, 9 success criteria, the input schema, stored-catalog refusals and impossible states, nonfunctional
  guardrails, replay, invalid input, UI and limits, 3 counterexamples with exact expected outputs, code-only art
  acceptance assigned to R03-G18-04/05, provenance, exit gates, traceability to R03-G18-01/02, proposed files and the
  duplicate rejection condition.
