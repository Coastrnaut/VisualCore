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
- **Values.** Every number in §Model predictions, the user stories, the counterexamples and the success criteria
  comes from the independent model (prediction digest
  `32b7328bff00cc90f86a24fe3051fd008b465c2d3d47a05758dd313fafcb5f94`, two agreeing runs on 2026-12-25), which first
  reproduces all 26 pinned values of `PhaseGardenCoreTests`; a model script confirmed every row of the level and
  seeded tables, the three replay digests, the three data-only fingerprints and the prediction digest against the
  spec text. The test-budget timings (fx-small 130 … 172 ms, wide 20,000 nodes 3.8 … 3.9 s, 100,000 nodes 18.6 …
  19.1 s) were measured on a debug host build of a scratch copy of the committed code, outside the repository; they
  are predictions for the probe, not evidence.
- **Mandatory sections present:** 5 user stories with acceptance scenarios, 12 functional requirements
  (FR-R03G2102-001 … 012), 8 success criteria (SC-R03G2102-001 … 008), input schema, nonfunctional guardrails,
  impossible states (a 10-row table of reasons that cannot fire, each with its argument and the asserting test),
  replay strategy, invalid actions, UI behaviour, limits, 3 counterexamples with exact expected outputs (two on
  committed levels, one on a data-only literal), code-only art acceptance (no renderer or UI change; screenshots from
  the GL renderer belong to R03-G21-04 and R03-G21-05), source provenance, exit gates with run-check argv as argument
  lists, traceability to R03-G21-01 and the two prior completions, proposed files and duplicate-rejection conditions.
- **Text rules** checked on 2026-12-25: LF only, lines of at most 120 characters outside tables, no home or scratch
  paths, no e-mail or UUID shaped strings.
- "Open points for clarify" lists four autonomous decisions (the one lift considered, the default budget, the seeded
  level count, the wide test budget); none is a [NEEDS CLARIFICATION] marker.
- Validated in one pass on 2026-12-25.
