# Specification Quality Checklist: R03-G20-03 — Time-Lock Labyrinth: procedural level compiler and authored curriculum

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
  - Evaluated: the requirements and success criteria state outcomes; type names, shared helpers and file names appear
    only where the canonical overrides require reuse of named committed code (rule 13) and in the clarifications,
    evidence oracles, model predictions and proposed files, as in the R03-G19-03 precedent.
- [x] Focused on user value and business needs
  - Evaluated: product meaning and the five user stories describe what the player and the curriculum author get.
- [x] Written for non-technical stakeholders
  - Evaluated: product meaning, user stories and success criteria are plain language; the technical sections are
    labelled clarifications, predictions and exit gates.
- [x] All mandatory sections completed
  - Evaluated: user scenarios, requirements and success criteria are present, with edge cases, key entities and
    assumptions.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
  - Evaluated: none in the spec; the three open decisions were resolved at clarify (2026-12-26, Q10 … Q12).
- [x] Requirements are testable and unambiguous
  - Evaluated: FR-R03G2003-001 … 012 each name a check (count, digest, certificate re-check, plain count, plain depth,
    key comparison, typed refusal) and the draw list is normative.
- [x] Success criteria are measurable
  - Evaluated: SC-R03G2003-001 … 008 state counts and percentages (100 levels, 100 %, 0 shared keys, 3 of 3
    platforms, 30 of 30 tampers, 7 of 7 reference steps).
- [x] Success criteria are technology-agnostic (no implementation details)
  - Evaluated: the criteria state outcomes; the oracles that prove them are named separately under "Evidence
    oracles".
- [x] All acceptance scenarios are defined
  - Evaluated: each user story has Given/When/Then scenarios (2, 2, 2, 2, 3).
- [x] Edge cases are identified
  - Evaluated: 20 edge cases, each rejection reason marked reached by a named fixture or seeded draft, or a guard with
    its argument.
- [x] Scope is clearly bounded
  - Evaluated: data only; rendering, GLSL, UX and accessibility belong to R03-G20-04/05 and later; no device work;
    no app target or purchase path.
- [x] Dependencies and assumptions identified
  - Evaluated: prior completions R03-G20-01/02 with commits, shared VisualCore features, assumptions section and the
    lift proposals.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
  - Evaluated: each FR maps to an SC and to evidence (FR-001/009 to SC-001/007, FR-005/006 to SC-002, FR-007 to
    SC-003, FR-002/010 to SC-004, FR-008 to SC-005, FR-003/004 to SC-006, FR-011/012 to SC-007/008).
- [x] User scenarios cover primary flows
  - Evaluated: catalog, determinism, uniqueness and fairness, authored teaching, refusals.
- [x] Feature meets measurable outcomes defined in Success Criteria
  - Evaluated: the exact model meets every criterion it can check (100 levels, 100 of 100 certified, 100 distinct
    keys, strictly rising medians 1.5, 2, 3, 4, 7); the Swift values remain the evidence.
- [x] No implementation details leak into specification
  - Evaluated: as for the first item; named code is limited to required reuse, evidence oracles and proposals.

## Notes

- Model prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995; model catalog digest
  1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1 (pinned in Swift only by the RECORD rule).
- Clarify (2026-12-26) resolved the three open points: Q10 probe counter, Q11 uniqueness over pattern sets, Q12
  lifts L1 and L2 now; 16/16 items still pass.
