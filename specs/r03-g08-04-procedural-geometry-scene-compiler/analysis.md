# Analysis: R03-G08-04 — Phase Prism scene compiler

**Date**: 2026-12-10. **Inputs**: spec.md, plan.md, research.md, data-model.md, contracts/scene.md, quickstart.md,
tasks.md, checklists/geometry.md, the constitution. Checked read-only against
`Packages/ExperiencesRound03/Package.swift`, `PhasePrism/Core`, the stored curriculum, `VisualCoreScenes` (BatchPlanner, ProjectedCoverage, MeshDigest) and
`VisualCoreRendering` (RenderHost, PartMeshDrawing) and the Bessel Fountain scene and drawing sources.

## Findings (all fixed in the artifacts)

| ID | Category | Severity | Location | Summary | Resolution |
|----|----------|----------|----------|---------|------------|
| A1 | Inconsistency | HIGH | spec US3 AC2, counterexample 1; plan Fixtures; tasks header, T-008 | The "smallest non-zero intensity 1/4^8" is not reachable: a unit quarter-turn chamber keeps every facet's numerator a sum of squares of Gaussian integers that halve at most per layer. The curriculum's dimmest lit facet per layer k is 2, 4, 32, 64, 256, 512, 4096, 16384 over 4^k (layer 8: 1/4); a 40,000-crystal seeded search (seed 7, up to 6 lanes and 8 layers) found 1/64 as the dimmest. | The fixture is the found crystal (4 lanes, 8 layers, source lane 1, nine chambers listed in tasks.md); the spec, plan and tasks name 1/64. The light radius rule is unchanged and still has its 0.05 floor. |
| A2 | Inconsistency | MEDIUM | tasks T-010 | "the play state's fingerprint" was vague. | Named `PrismPlayState.fingerprint` (PhasePrismPlay.swift line 184). |
| A3 | Underspecification | MEDIUM | tasks T-002, T-010 | The largest curriculum level was named pp-094 without a measure, and the probe's print format differed from quickstart.md. | The probe prints every curriculum scene's vertices in the quickstart format and names the largest; the compile-time probe uses it. By size pp-093 (6 lanes, 8 layers, 8 chambers, 3 packets) is expected. |
| A4 | Coverage | LOW | spec Proposed files (checklist CHK007) | A VisualCore helper and a CI edit were listed though research D0 decided no lift and the half-b filter already matches. | Fixed at the checklist step. |

## Cross-checks without findings

- Names and paths: `PhasePrismScene`, `PhasePrismExperience` and their test targets follow the Bessel Fountain shape;
  `PhasePrism/Core` exists with the curriculum resource; no app target, bundle id or scheme is added.
- Shared API signatures used by the contract exist: `FamilyBudget.round3(_:tier:)` (BatchPlanner.swift:132),
  `ProjectedCoverage.mask(_:viewProjection:size:)`, `Mesh.digest`, `RenderHost.renderOffscreen(width:height:time:)`
  and `recreateContext()`, `PartMeshDrawing<Key>`.
- Runtime and shaders: iOS 26.5 and 27.2 simulators; no new GLSL (the shared ES 3.00 part program); GL calls stay on
  the render thread through `RenderScene`; the scene module imports neither UIKit nor GL.
- Memory: parts at most 33, vertex counts bounded by the tier budget (≤ 262,144 at tier 0); the cache keeps one
  level build per row and per-(chamber, dial) and per-(packet, harmonic) builds, bounded by 24 × 4 and 3 × 4.
- Identity: one mechanic (quarter-turn interference of packets with per-packet harmonics) and its signature visual
  (exact light beads on crystal facets), distinct from the other round-three games' scenes.
- Constitution: no conflict (code-only geometry, CPU truth separate from the scene, no ads, no network, premium tier
  from the shared purchase controller, device work only after ImplementationLock-100).
- Coverage: every FR-R03G0804-001 … 012 and SC-R03G0804-001 … 008 has at least one task (tasks.md Traceability).

## Metrics

Requirements 20 (12 FR, 8 SC); tasks 21; coverage 100 %; ambiguities 1 (A2); duplications 0; critical 0.

## Stale assumptions to verify during implementation

- The detail rows of clarification 3 fit the budgets (the probe, T-002).
- Merged shapes of a chamber and a source share no vertex after the spacing amendment of research D1 (closed-mesh
  validation in T-008).
- The light-bead centre test uses the bounding-box midpoint of each sphere (T-004).
