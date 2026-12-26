# Specification Quality Checklist: R03-G20-04 — Time-Lock Labyrinth: procedural geometry scene compiler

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

- As in the earlier round-three scene specs, the shared functions this feature must reuse are named
  (`LatticeLayout.cellCentre`, `LatticeLayout.bed`, `Mesh.flatPrism`, `MeshOutline.glyphShape`, `Mesh.sectorRing`,
  `Mesh.dialMark`, `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.capsule`, `Mesh.band`, `MeshCache`, `PartMeshDrawing`,
  the shared `Mesh.beads` and the others) because the duplicate-rejection rule and the reuse ruling of 2026-12-03
  require it, and the run-check argvs name Swift test filters because the exit gates must be exact. These names are
  the only implementation detail in the spec; the layout (the grid on the floor, the time stacked above it), the part
  shapes, the doors, dials, path and sweeps, the detail rows and the records are autonomous specify decisions, stated
  as proposals. Read that way, "no implementation details" and "technology-agnostic success criteria" are met in the
  same sense as R03-G17-04's and R03-G19-04's checklists; a strict reader would mark them partial.
- No [NEEDS CLARIFICATION] marker is in the spec. The three open points (CI group e, stranded focus tick at the
  horizon, glyph-prism sweeps) and one reconciling question (the shared bead stack, lifted by whichever of
  R03-G20-04/R03-G21-04 implements first) were settled by `/speckit-clarify` on 2026-12-26 with the recommended
  answers (§Clarifications, clarify session); re-validated after clarify, all items still pass. None changes a
  model value.
- Validated on 2026-12-26 against the archived prompt: 5 user stories with acceptance scenarios, 12 functional
  requirements (FR-R03G2004-001 … 012), 8 success criteria (SC-R03G2004-001 … 008), input schema, nonfunctional
  guardrails (vertex bounds, manifold rules, GL context ownership), impossible states, replay strategy (the five still
  witnesses and fx-small's three-toggle path tested, all 362 witness steps step-checked, the other 95 witnesses bounded
  by arithmetic), response to invalid action (reason code `r3-g20.scene`), UI behaviour, limits, memory, 3 real
  counterexamples, GL-still acceptance (real off-screen frames, PNG with SHA-256, iOS 27.2; 26.5 at X-R03-G20), source
  provenance, exit gates as run-check names with argument lists, traceability to R03-G20-01 … 03, every proposed file
  and the duplicate-rejection conditions are present; the lessons of R03-G16-04, R03-G17-04, R03-G18-04 and
  R03-G19-04 (its Reconcile amendments R1, R2, R3 and R5 among them) are up front and the reasons that cannot fire
  are listed with their arguments.
- The lift (`Mesh.beads`, first named `Mesh.echoStack`, clarification 6) answers R03-G19-04 clarify Q7, which deferred
  lifting Pendulum Timeglass's motion-echo stack until this gate; Pendulum Timeglass forwards to it in the same commit
  and its pinned scene digests must hold (`pt-unchanged`). The lift's contract is
  R03-G21-04's (contracts/beads.md); it compiled in a scratch copy at checklist.
  Analyze (2026-12-26): R03-G21-04 installed it first (`f622e65c3`, forwarding `0579eafa2`); this gate adopts it.
- The three counterexamples (tl-001's wait read from the wrong slot, tl-063's contact by swap, tl-001's contact
  during the hold), every vertex and triangle count and every curriculum fact were computed on 2026-12-26 by the
  independent model over the committed `TimeLockLabyrinthCurriculum.json`; the model first reproduces 16 facts pinned
  by the committed Time-Lock Labyrinth tests (catalog digest `1923e77f…` among them) and re-runs the decoder checks
  on all 100 entries (prediction digest `60725005…`, two runs agree). The R03-G20-02 replay digest and play chain
  are not reproduced by the model (they hash play-state fingerprints the model does not implement); the spec says so.
  The stills' bounding radii and pixel sizes are the model's box estimates, marked as such.
- Every fact about committed code carries its file and line; the spec's lines are at most 120 characters (tables
  excepted), LF, with no e-mail-shaped, UUID-shaped or absolute home paths.
