# Specification Quality Checklist: R03-G21-02 — Phase Garden: deterministic solver, proof and replay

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

- **The three content-quality items are ticked under the owner's reuse ruling**, as in every round-three solver
  spec (R03-G17-02 … R03-G20-02). The spec names shared types, proposed public names, file:line citations and
  run-check argv, because the reuse ruling (2026-12-03, CLAUDE.md rule 13) makes reuse of committed shared steps a
  requirement and the archived prompt asks for every new file, exit gate and duplicate condition. Product meaning,
  the user stories and the success criteria stay readable without the names. Every unbuilt name is marked a
  proposal and was grepped across `Packages/` with no match (`GardenWitness`, `GardenContrast`, `GardenSolverError`
  and `GardenSolverResult` exist in other games, so the `Bloom` prefix is used).
- **Success criteria.** Each outcome is a count or share of named levels, a digest identical across a number of
  runtimes or a number of refusals; type names, checkers and runtimes appear only after **Evidence:**. On that basis
  the technology-agnostic item is ticked.
- **Values.** Every number in §Model predictions, the user stories, the counterexamples and the success criteria comes
  from the independent model (prediction digest `f346dcd0fdb531694d4564ff147b33318d7def8b648d6690b5a4d5f5fdda89aa` after
  clarify, two agreeing runs on 2026-12-25), which first reproduces all 26 pinned values of `PhaseGardenCoreTests`; a
  model script confirmed every row of the level and seeded tables, the three replay digests, the three data-only
  fingerprints and the prediction digest against the spec text. The test-budget timings (fx-small 130 … 172 ms, wide
  20,000 nodes 3.8 … 3.9 s, 100,000 nodes 18.6 … 19.1 s) were measured on a debug host build of a scratch copy of the
  committed code, outside the repository; they are predictions for the probe, not evidence.
- **Mandatory sections present:** 5 user stories with acceptance scenarios (User Story 2 now 6), 13 functional
  requirements (FR-R03G2102-001 … 013), 9 success criteria (SC-R03G2102-001 … 009), input schema, nonfunctional
  guardrails, impossible states (a 10-row table of reasons that cannot fire, each with its argument and the asserting
  test), replay strategy, invalid actions, UI behaviour, limits, 3 counterexamples with exact expected outputs (two on
  committed levels, one on a data-only literal), code-only art acceptance (no renderer or UI change; screenshots from
  the GL renderer belong to R03-G21-04 and R03-G21-05), source provenance, exit gates with run-check argv as argument
  lists, traceability to R03-G21-01 and the two prior completions, proposed files and duplicate-rejection conditions.
- **Text rules** checked on 2026-12-25: LF only, lines of at most 120 characters outside tables, no home or scratch
  paths, no e-mail or UUID shaped strings.
- **Clarify session of 2026-12-25 (C1 … C5).** C1 is a lift, by lead decision under the owner's reuse ruling of
  2026-12-03, replacing the first draft's deferral. The unit-cost overload `CheapestDialSearch.run(sizes:start:
  budget:keepLimit:violated:)` returns the existing `CheapestDialOutcome`, adds exactly 1 API baseline line and
  leaves the ring-and-line overload, its tests and its 8 call sites unchanged. Phase Garden is its first user and
  Moire Observatory (R03-G22-02) its second. Its consequences are in the spec:
  - FR-R03G2102-013 and SC-R03G2102-009;
  - the install windows (lift first, never overlapping R03-G16-04's);
  - the run-checks `host-vc`, `documented-api-sim`, `dial-lines`, `dial-tests-unchanged`, `vc-27`, `vc-26`,
    `reference-1` and `reference-2`;
  - the README row, Reuse, Rejection as a duplicate, proposed files and traceability.

  No statement that VisualCore stays unchanged is left. C2 … C5 are unchanged from the first draft: default budget
  500,000, 12 seeded levels, wide at 20,000 nodes, and "cycle memoization" as one decision per loop slot, tested by
  `searchBranchesOncePerLoopSlot` and `no-judgement-memo`. "Open points for clarify" says none remain.
- **Model after clarify:** `lift.py` added (the overload's synthetic table A … H, malformed and refusal cases, and its
  agreement with the solver model on 24 of 24 levels and wide at 20,000). Two agreeing runs give the prediction digest
  `f346dcd0fdb531694d4564ff147b33318d7def8b648d6690b5a4d5f5fdda89aa`. The output before `lift.py` is byte-identical,
  so no earlier value changed (specify digest `32b7328b…`). The model's spec check confirms every level row, the
  replay digests and the new digest. The once-per-slot figures (variables 1 … 6 equal to the free slots on the 24
  small levels, horizons 6 … 48; work at most the whole tree, equal on 14; 13,166 nodes in all) come from the same
  model modules.
- Validated in two passes on 2026-12-25 (specify, then clarify); 16 of 16 items ticked.
