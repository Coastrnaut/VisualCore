# Specification Quality Checklist: R03-G17-04 — Photon Orchard: procedural geometry scene compiler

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

- As in the earlier round-three scene specs, the shared functions this feature must reuse are named (`Mesh.flatPrism`,
  `Mesh.sphere`, `Mesh.dialMark`, `Mesh.tube`, `Mesh.sectorRing`, `MeshCache`, `PartMeshDrawing` and the others)
  because the duplicate-rejection rule and the reuse ruling of 2026-12-03 require it, and the run-check argvs name
  Swift test filters because the exit gates must be exact. These names are the only implementation detail in the spec;
  the layout, the part shapes, the drawn chain, the detail rows and the records are autonomous specify decisions,
  stated as proposals. Read that way, "no implementation details" and "technology-agnostic success criteria" are met
  in the same sense as R03-G16-04's checklist; a strict reader would mark them partial.
- No [NEEDS CLARIFICATION] marker is in the spec. The five open points of the specify draft (CI group, the lift's
  exact shape, a cue for lost beam ends, a colour-free cue for the prism shift, a sixth still) were answered in the
  clarify session of 2026-12-26; re-validated after clarify: 16/16 items still pass, no change of state.
- Validated on 2026-12-25 against the archived prompt: 5 user stories with acceptance scenarios, 12 functional
  requirements (FR-R03G1704-001 … 012), 8 success criteria (SC-R03G1704-001 … 008), input schema, nonfunctional
  guardrails (vertex bounds, manifold rules, GL context ownership), impossible states, replay strategy (32 settings
  tested, the other 95 witnesses bounded by arithmetic), response to invalid action (reason code `r3-g17.scene`), UI
  behaviour, limits, memory, 3 real counterexamples, GL-still acceptance (real off-screen frames, PNG with SHA-256,
  iOS 27.2 and 26.5), source provenance, exit gates as run-check names with argument lists, traceability to
  R03-G17-01 … 03, every proposed file and the duplicate-rejection conditions are present.
- The three counterexamples (po-031's ping-pong loop, po-047's bruised fruit that receives its target hue, po-002's
  reversal to its own emitter), every vertex and triangle count and every curriculum fact were computed on 2026-12-25
  by the independent model over the committed `PhotonOrchardCurriculum.json`; the model first reproduces 48 facts
  pinned by the committed Photon Orchard tests (catalog digest `135b76fe…` among them) and re-runs the decoder checks
  on all 100 entries (prediction digest `12c1f2ac…`). The replay digest `8dd66352…` of the R03-G17-02 tests is not
  reproduced by the model (it hashes play-state fingerprints the model does not implement); the spec says so.
- Every fact about committed code carries its file and line; the spec's lines are at most 120 characters (tables
  excepted), LF, with no e-mail-shaped, UUID-shaped or absolute home paths.
