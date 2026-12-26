# Specification Quality Checklist: R03-G21-04 — Phase Garden: procedural geometry scene compiler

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
  `Mesh.band`, `MeshOutline.glyphShape`, `MeshCache`, `PartMeshDrawing` and the others) because the duplicate-rejection
  rule and the reuse ruling of 2026-12-03 require it, and the run-check argvs name Swift test filters because the exit
  gates must be exact. These names are the only implementation detail in the spec; the polar layout, the part shapes,
  the ghost trails, the gust dial, the petal and pip rings, the detail rows and the records are autonomous specify
  decisions, stated as proposals. Read that way, "no implementation details" and "technology-agnostic success
  criteria" are met in the same sense as R03-G17-04's and R03-G19-04's checklists; a strict reader would mark them
  partial.
- No [NEEDS CLARIFICATION] marker is in the spec. Five open points are left for clarify, each with a recommended
  answer: O1 (lift the bead stack now, coordinated with R03-G20-04, which R03-G19-04 clarify Q7 named as the lift
  point), O2 (lift the spoke point), O3 (the shown tick as an input and the focus tick), O4 (CI host group with the
  measured move rule), O5 (radial layout and tick pitch). None blocks planning: each has an informed default.
- Validated on 2026-12-26 against the archived prompt: 5 user stories with acceptance scenarios, 12 functional
  requirements (FR-R03G2104-001 … 012), 8 success criteria (SC-R03G2104-001 … 008), input schema, nonfunctional
  guardrails (vertex bounds, manifold rules, GL context ownership), impossible states, replay strategy (24 loops
  tested, all 311 witness edits step-checked, the other 95 witnesses bounded by arithmetic), response to invalid
  action (reason code `r3-g21.scene`), UI behaviour, limits, memory, 3 real counterexamples, GL-still acceptance (real
  off-screen frames, PNG with SHA-256, iOS 27.2 and 26.5), source provenance, exit gates as run-check names with
  argument lists, traceability to R03-G21-01 … 03, every proposed file and the duplicate-rejection conditions are
  present; the lessons of R03-G16-04, R03-G17-04 and R03-G19-04 are up front and the reasons that cannot fire are
  listed with their arguments.
- The three counterexamples (pg-042's cascade bloom read from growth alone, pg-022's lone bloom shared by two flowers,
  pg-091's common bloom too late for its hold), every vertex and triangle count and every curriculum fact were
  computed on 2026-12-26 by the specify draft's independent model over the committed `PhaseGardenCurriculum.json`
  (file SHA-256 `5e8d5e20…`); the model first reproduces the two readout hashes pinned by the committed run tests
  (`790d7c7b…`, `4630d7a1…`) and every stored target's `synced` judgement. The catalog digest `4bc24892…`, the fixture
  fingerprints and the judgement digests are not reproduced at specify; the spec says so and leaves them to the plan's
  model. The rules bound has no triangle column yet (vertex budgets only; the plan adds it).
- Every fact about committed code carries its file and line (checked read-only at `290b8a8d2`); the spec's lines are
  at most 120 characters (tables excepted), LF, with no e-mail-shaped, UUID-shaped or absolute home paths.
