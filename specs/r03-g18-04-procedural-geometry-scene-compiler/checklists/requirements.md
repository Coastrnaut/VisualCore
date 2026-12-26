# Specification Quality Checklist: R03-G18-04 — Wavefront Weaver: procedural geometry scene compiler

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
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

- As in the earlier round-three scene specs, the shared functions this feature must reuse are named (`Mesh.extrusion`,
  `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.dialMark`, `Mesh.band`, `Mesh.tube`, `MeshCache`, `PartMeshDrawing`, the
  lifted `LatticeLayout` and the others) because the duplicate-rejection rule and the reuse ruling of 2026-12-03
  require it, and the run-check argvs name Swift test filters because the exit gates must be exact. These names are
  the only implementation detail in the spec; the layout, the part shapes, the crest shells, the detail rows and the
  records are autonomous specify decisions, stated as proposals. Read that way, "no implementation details" and
  "technology-agnostic success criteria" are met in the same sense as R03-G17-04's checklist; a strict reader would
  mark them partial.
- No [NEEDS CLARIFICATION] marker is in the spec. The three open points of the specify draft (the shell
  representation and whether its builder is lifted, a geometric interference heightfield in this gate, the CI group)
  were settled by clarify Q13 … Q15 on 2026-12-26 with their recommended answers; re-validated after clarify, 16/16.
- Validated on 2026-12-26 against the archived prompt: 5 user stories with acceptance scenarios, 12 functional
  requirements (FR-R03G1804-001 … 012), 8 success criteria (SC-R03G1804-001 … 008), input schema, nonfunctional
  guardrails (vertex bounds, manifold rules, GL context ownership), impossible states, replay strategy (29 states
  tested, all 415 witness steps step-checked, the other 95 witnesses bounded by arithmetic), response to invalid
  action (reason code `r3-g18.scene`), UI behaviour, limits, memory, 3 real counterexamples, GL-still acceptance (real
  off-screen frames, PNG with SHA-256, iOS 27.2 and 26.5), source provenance, exit gates as run-check names with
  argument lists, traceability to R03-G18-01 … 03, every proposed file and the duplicate-rejection conditions are
  present; the lessons of R03-G17-04 are up front and the reasons that cannot fire are listed with their arguments.
- The three counterexamples (ww-082's fractional crest radii, ww-001's shells lost to a centre-clipped box, ww-044's
  equal non-zero arrivals at a target), every vertex and triangle count and every curriculum fact were computed on
  2026-12-26 by the independent model over the committed `WavefrontWeaverCurriculum.json`; the model first reproduces
  28 facts pinned by the committed Wavefront Weaver tests (catalog digest `83abe769…` among them) and re-runs the
  decoder checks on all 100 entries (prediction digest `6f10fdb8…`). The replay digest `42cbc6ae…` of the R03-G18-02
  tests is not reproduced by the model (it hashes play-state fingerprints the model does not implement); the spec says
  so.
- Every fact about committed code carries its file and line; the spec's lines are at most 120 characters (tables
  excepted), LF, with no e-mail-shaped, UUID-shaped or absolute home paths.
