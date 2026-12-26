# Specification Quality Checklist: R04-F03 — Mathematical kernels and bounded numeric solvers (Round 4)

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — see note 1
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders — see note 1
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details) — see note 2
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification — see note 1

## Notes

1. The users are engineers who call shared library code; the contract is the set of declarations they reuse, so the
   spec names existing types (`ExactPolytope`, `CoverageMask`, `LatticeSymmetry`), integer widths and proposed file
   paths, as the R03-F03 precedent did. These are deliberate and stay; plan.md carries the algorithms. Left unticked by
   the draft; the lead ticked them on 2026-12-26 with this reading, as R03-F03's checklist did.
2. SC-R04F03-001 … 004 name the three platforms (host, iOS 27.2, iOS 26.5) and SHA-256 hashes. Platform-independent
   replay is the feature's purpose, so the criteria must name where it is proven.
3. Five open points are listed under Assumptions for /speckit-clarify instead of [NEEDS CLARIFICATION] markers: exact
   volume versus the adapter, K1's plane limit, K3's units and module, and whether K4 also returns the unscaled
   direction. Each has a stated default, so no requirement is blocked.
4. The golden hashes in the success criteria are model predictions (proposals). An independent stdlib Python model
   computed them; it reproduces the committed R03-F03 64-cut hash, which anchors its byte layout.
5. Counts checked against the audit table: 51 needs = 35 reuse + 2 adapter + 5 new (4 kernels) + 4 game-specific +
   5 portrayal; 5 user stories, 12 functional requirements, 8 success criteria, 3 counterexamples.
6. Lead re-evaluation (2026-12-26, after clarify Q1–Q5 and checklist F1–F3): 16 of 16 pass under notes 1 and 2; note 3's
   open points are settled in §Clarifications.
