# Specification Quality Checklist: R04-F04 — Procedural surface, ribbon and shape compiler improvements (Round 4)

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
- [x] Success criteria are measurable — see note 3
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
   spec names existing types (`Mesh`, `ExactPolytope`, `CurveSamples`, `MeshError`), proposed signatures, evaluation
   orders and proposed file paths, as the R03-F04 and R04-F03 precedents did. These are deliberate and stay; plan.md
   carries the algorithms. Left unticked by the draft for the lead to tick with this reading, as R04-F03's checklist
   was ticked.
2. SC-R04F04-001 … 004 name the three platforms (host, iOS 27.2, iOS 26.5) and SHA-256 digests, and SC-R04F04-008 names
   the GL renderer. Platform-independent replay and real GL captures are what the prompt requires, so the criteria must
   name where they are proven.
3. Measurable with one exception left open on purpose: SC-R04F04-003's full tick-ribbon mesh digest is not predicted by
   the model (the ribbon's parallel-transport frames use rotations the model does not restate); only its texture
   stream, runs and counts are predicted. The plan's feasibility check records the full digest on a scratch copy and
   cross-checks it on a second runtime before a test pins it. Ticked by the lead once the plan states that procedure;
   left unticked in the draft. SC-R04F04-002's subset edge-tube mesh is anchored by the existing pin `c29ca9b9…`
   instead of the model.
4. No [NEEDS CLARIFICATION] marker is used. The draft's five open points were settled by `/speckit-clarify` on
   2026-12-26 (spec §Clarifications Q1 … Q5) with the requirements' own defaults.
5. Counts checked against the audit probe (`model/audit_round4_geometry.py`, run read-only on 2026-12-26): 58 needs =
   19 covered + 17 composition + 12 gap (L1 7, L2 2, L3 1, L4 2) + 1 pending round-three lift + 9 portrayal; 44 of 44
   named declarations found in `Packages/VisualCore/Sources`. Lift callers: L1 13 games, L2 8, L3 5, L4 5 (each two or
   more, rule 13). 5 user stories, 12 functional requirements, 8 success criteria, 3 counterexamples.
6. The digests in the success criteria are model predictions (proposals). The independent stdlib Python model
   (`model/r04f04_model.py`) reproduces the committed `Mesh.cube()` pin `b4801697…2899e682` (MeshCompatibilityTests),
   which anchors the `Mesh.digest` byte layout; its prediction digest is `06aa1fcd…c35a7702`. It assumes no fused
   multiply-add in the Swift builders (spec §Assumptions); the plan confirms on a scratch copy.
7. Vertex order confirmed on 2026-12-26 in `ExactPolytope.swift` (sorted by x, then y, then z). Still for the plan:
   that the L1 frame tolerance 1e-9 accepts every frame `Mesh.orthonormalFrame` returns; which CI host group runs the
   new VisualCoreScenes suites; that 64 × 64 offscreen stills resolve the five fixtures with the 4-pixel centre check.
8. Pending round-three lifts (`Mesh.echoStack` / `Mesh.beads`, `SpokeLayout.point`, `HexSymmetry`,
   `LitShading.levelled`, `TickBlend`) are referenced, not specified; none was built at the draft date (searched in
   `Packages/VisualCore/Sources`).
9. Evaluated by the lead on 2026-12-26 with the reading of notes 1 and 2: 16 of 16. Note 3 is settled: the plan
   measured the full tick-ribbon digest in Swift debug and release, an independent Python check gives the same value,
   and SC-R04F04-003 now carries it. Note 7 is settled by the plan (tolerance over 2,000,000 directions, the unfiltered
   `host-tests` job, a fixed stills camera). In note 8 the bead lift's ruled name is `Mesh.beads(at:shapes:)`.
