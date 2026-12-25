# Specification Quality Checklist: R03-G17-03 — Photon Orchard: procedural level compiler and authored curriculum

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

- Adapted as in R03-G15-03 and R03-G16-03: this is a data-only game feature of a code-first project, so the spec
  names the shared steps it must reuse (the owner's reuse ruling and the archived prompt require it) and the committed
  rules it builds on; that is traceability, not a design choice. Success criteria name outcomes (counts, digests,
  platforms).
- Every model value in the spec (probe statistics, the 1,000-attempt rare-event run, the full model compilation,
  authored recipes, counterexamples and duplicate copies) was reproduced on the exact model of the committed
  R03-G17-01 rules and R03-G17-02 solver on 2026-12-25; the model's level fingerprints equal the pinned Swift
  fingerprints of all 10 committed fixtures. Unbuilt behaviour is stated as a proposal.
- The catalog digest is the one value the model cannot give (Python's generator stands in for `SeededRandom`); the
  spec says so and leaves it to the Swift compiler's resource run, the tests and the gate record.
- The clarify-level decisions (draw order, rejection reasons and order, geometry key, stored catalog and decoder
  refusals, digest lines and RECORD pin) are taken in the specify session as Q1 … Q9. The clarify session
  (2026-12-25, five questions) fixed the `LatticeSymmetry` API, order and oracle, the walk–trace agreement, the trace
  level (none: `twin`, which replaces the specify session's `ambiguous`), five Photon Orchard decoder checks and the
  CI group budget; every item was re-checked after it and stays ticked.
- One shared lift is decided (Q7: `LatticeSymmetry` in VisualCoreMath, because Wavefront Weaver is a second lattice
  game); SC-R03G1703-008 and the exit gates name the API baseline change it brings.
- Each of the 16 items was checked against the spec text: 5 user stories with acceptance scenarios, 13 functional
  requirements, 9 success criteria, the input schema and impossible states, nonfunctional guardrails, replay, invalid
  input, UI and limits, 3 counterexamples with exact expected outputs, code-only art acceptance assigned to
  R03-G17-04/05, provenance, exit gates, traceability to R03-G17-01/02, proposed files and the duplicate rejection
  condition.
