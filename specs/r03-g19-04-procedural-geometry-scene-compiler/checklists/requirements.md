# Specification Quality Checklist: R03-G19-04 — Pendulum Timeglass: procedural geometry scene compiler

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

- As in the earlier round-three scene specs, the shared functions this feature must reuse are named (`Mesh.flatPrism`,
  `Mesh.extrusion`, `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.capsule`,
  `Mesh.band`, `MeshCache`, `PartMeshDrawing`, the lifted `MeshOutline.glyphShape` and the others) because the
  duplicate-rejection rule and the reuse ruling of 2026-12-03 require it, and the run-check argvs name Swift test
  filters because the exit gates must be exact. These names are the only implementation detail in the spec; the
  layout, the part shapes, the echo stacks, the dials, the detail rows and the records are autonomous specify
  decisions, stated as proposals. Read that way, "no implementation details" and "technology-agnostic success
  criteria" are met in the same sense as R03-G17-04's and R03-G18-04's checklists; a strict reader would mark them
  partial.
- No [NEEDS CLARIFICATION] marker is in the spec. Three open points are listed at its end for clarify (whether the
  motion-echo stack is lifted now or at R03-G20-04, the shown tick as an input, the CI host group), each with a
  recommended answer; the spec is complete under the recommended answers.
- Validated on 2026-12-26 against the archived prompt: 5 user stories with acceptance scenarios, 12 functional
  requirements (FR-R03G1904-001 … 012), 8 success criteria (SC-R03G1904-001 … 008), input schema, nonfunctional
  guardrails (vertex bounds, manifold rules, GL context ownership), impossible states, replay strategy (29 schedules
  tested, all 366 witness steps step-checked, the other 95 witnesses bounded by arithmetic), response to invalid
  action (reason code `r3-g19.scene`), UI behaviour, limits, memory, 3 real counterexamples, GL-still acceptance (real
  off-screen frames, PNG with SHA-256, iOS 27.2 and 26.5), source provenance, exit gates as run-check names with
  argument lists, traceability to R03-G19-01 … 03, every proposed file and the duplicate-rejection conditions are
  present; the lessons of R03-G16-04, R03-G17-04 and R03-G18-04 are up front and the reasons that cannot fire are
  listed with their arguments.
- The three counterexamples (pt-001's held echo read from the wrong slot, pt-058's contact by swap, pt-049's contact
  after the synchronization), every vertex and triangle count and every curriculum fact were computed on 2026-12-26
  by the independent model over the committed `PendulumTimeglassCurriculum.json`; the model first reproduces 26 facts
  pinned by the committed Pendulum Timeglass tests (catalog digest `1a6bfd92…` among them) and re-runs the decoder
  checks on all 100 entries (prediction digest `a99cf75d…`, two runs agree). The replay digest `325b0a4e…` and the
  play chain `4a37b57b…` of the R03-G19-01/02 tests are not reproduced by the model (they hash play-state
  fingerprints the model does not implement); the spec says so.
- Every fact about committed code carries its file and line; the spec's lines are at most 120 characters (tables
  excepted), LF, with no e-mail-shaped, UUID-shaped or absolute home paths.
