# Analysis: R03-G09-04 — Polar Waveglass scene compiler

**Date**: 2026-12-11. **Inputs**: spec.md, plan.md, research.md, data-model.md, contracts/scene.md, quickstart.md,
tasks.md, checklists/geometry.md, the constitution. Checked read-only against
`Packages/ExperiencesRound03/Package.swift`, `PolarWaveglass/Core` (Level, Rim, Puzzle, Play, Curriculum), the stored
curriculum, `VisualCoreScenes` (MeshOutline, MeshShapes, MeshPlacement, SceneRowPlan, BatchPlanner,
ProjectedCoverage) and `VisualCoreRendering` (RenderHost, PartMeshDrawing), and the Harmonic Archipelago, Harmonic
Helix, Ripple Clockwork and Phase Prism scene sources.

## Findings (all fixed in the artifacts)

| ID | Category | Severity | Location | Summary | Resolution |
|----|----------|----------|----------|---------|------------|
| A1 | Inconsistency | HIGH | spec Clarifications Q3; tasks header; research D5; plan Scale | The rules-maximum fixture and estimate assumed 4 lenses of amplitude 4. The level's radius floor (base − 16 · Σ largest allowed amplitude ≥ 1, PolarWaveglassLevel.swift header) with base ≤ 255 allows Σ ≤ 15, so that level is refused as `.radius`; and four fully adjustable lenses exceed the 1,000,000-setting cap. | The fixture is base 255, amplitudes 4, 4, 4, 3, with 82,944 settings (adjustable dials listed in tasks.md); the estimate is ≈ 17,500 vertices. |

## Cross-checks without findings

- Names and paths: `PolarWaveglassScene`, `PolarWaveglassExperience` and their test targets follow the Phase Prism
  shape; `PolarWaveglass/Core` holds the curriculum resource; no app target, bundle id or scheme is added. The
  experience id is `r03-g09.polar-waveglass`; Harmonic Archipelago's is `r03-g04.harmonic-archipelago`.
- Shared API signatures used by the contract exist: `MeshOutline.annularSector(inner:outer:from:to:steps:)`,
  `Mesh.extrusion(outline:depth:caps:)`, `Mesh.tube(path:radius:sides:caps:closed:)` (closed loops already built by
  Harmonic Helix and Ripple Clockwork), `Mesh.sphere(centre:radius:segments:)`, `Mesh.capsule(from:to:radius:
  segments:minimumLength:)`, `Mesh.translated(by:)`, `SceneRowPlan.firstFitting(from:rowCount:budget:as:mesh:parts:)`,
  `RenderHost.renderOffscreen(width:height:time:)` and `recreateContext()`, `PartMeshDrawing<Key>`.
- Core names used by the tasks exist: `PolarWaveglassLevel.startSetting`, `PolarCurriculumEntry.level`, `.target`,
  `.moves`, `PolarWaveglassPuzzle.apply(_:to:)`, `PolarWaveglassPlay.fingerprint`, `PolarJudgement.canonicalText`.
- Runtime and shaders: iOS 26.5 and 27.2 simulators; no new GLSL (the shared ES 3.00 part program); GL calls stay on
  the main-actor render path through `RenderScene`; the scene module imports neither UIKit nor GL.
- Memory: at most 9 parts; vertex counts bounded by the tier budget; the lens cache capped at 256 parts per row.
- Identity: one mechanic (tuning angular wave modes so the rim's crests land in gate windows and its sweeps miss the
  shards) and its signature geometry (a petal rim through 24 exact spoke points over a glass disk), distinct from
  Harmonic Archipelago's crowns and Ripple Clockwork's gears. The shader signature (glass, emissive rim,
  interference heightfield) is R03-G09-05's, as the canonical overrides state.
- Adoption: the crown's loop (`2 * .pi * Double(m) / Double(count) + turn`, radius times cos and sin) equals
  research D1's k = 0 expression term for term, so the byte-identical claim is testable (T-003's
  `crownExpressionIsReproduced`, T-005's pinned digests).
- Constitution: no conflict (code-only geometry, CPU truth separate from the scene, no ads, no network, premium tier
  from the shared purchase controller, device work only after ImplementationLock-100; the VisualCore change carries
  docs, API baseline, tests and the reference regression).
- Coverage: every FR-R03G0904-001 … 012 and SC-R03G0904-001 … 008 has at least one task (tasks.md Traceability).

## Metrics

Requirements 20 (12 FR, 8 SC); tasks 26; coverage 100 %; ambiguities 0; duplications 0; critical 0.

## Stale assumptions to verify during implementation

- The detail rows of clarification 3 fit the budgets (the probe, T-002).
- Merged shapes of the rim (tube and crest beads) and of a lens share no vertex position (closed-mesh validation in
  T-012).
- A closed tube of radius 0.035 along a rim with tight petals validates closed (it may self-intersect visually,
  which validation does not refuse); the stills of pw-081 are reviewed.
- Foundation `cos`/`sin` give equal bits on the host and both simulators (pinned digests, T-016, T-019).
