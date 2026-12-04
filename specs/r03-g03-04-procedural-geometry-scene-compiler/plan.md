# Implementation Plan: R03-G03-04 — Prism Symphony: procedural geometry scene compiler

**Branch**: `r03-g03-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-03
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Harmonic Helix and Ripple Clockwork settled
on, and lifts two helpers both earlier games copied into the shared packages (owner ruling 2026-12-03):

- **`ProjectedCoverage`** (VisualCoreScenes, pure). The CPU mask of the pixels a list of meshes covers under a
  view-projection, its square dilation and erosion and the two still ratios (drawn, stray). Harmonic Helix and Ripple
  Clockwork still tests drop their private copies for it.
- **`PartMeshDrawing<Key>`** (VisualCoreRendering, iOS). The GPU copies of keyed part meshes: one `MeshRenderer` per
  key, rebuilt only for a new key or a changed mesh, retired renderers released together, everything released on a
  memory warning, context loss or failure, and one depth-tested draw of the parts in a given order and colour. Ripple
  Clockwork's geometry and lit drawings keep their public and test surfaces and delegate their part tables to it.
- **`PrismSymphonyScene`** (pure, host-testable). `PrismSceneLayout` places lanes, junction columns and prism
  occurrences; `PrismSymphonySceneCompiler.compile` turns (level, settings, tier) into a `PrismSceneSnapshot` of voice
  tubes, prism parts, chord rings and the link part; `PrismSceneCache` builds the level-only meshes once and rebuilds
  only the prisms whose index changed.
- **`PrismSymphonyExperience`** (iOS only). `PrismSymphonyGeometryDrawing` is a `RenderScene` over
  `PartMeshDrawing`, framed with `SphereFraming`.

Every mesh primitive, the merge, validation, digest, batch planner, renderer, depth pass and still encoder are the
shared ones (research §0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `PrismSymphonyScene`: PrismSymphonyCore (`PrismSymphonyLevel`, `PrismSettings`, `VoicePosition`), VisualCoreScenes
    (`Mesh`, `MeshShapes.extrusion`/`tube`, `Mesh.merged`, `Mesh.translated(by:)`, `CatmullRomSpline`, `validate`,
    `digest`, `BatchPlanner`, `FamilyBudget`, `SphereFraming`) and VisualCoreMath (`Vec2`, `Vec3`, `Mat4`,
    `OrbitCamera`, `StableHash`).
  - `PrismSymphonyExperience`: the scene target plus VisualCoreRendering on iOS only (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`).
  - `ProjectedCoverage`: VisualCoreMath and `Mesh` only. `PartMeshDrawing`: `MeshRenderer`, `DepthMeshPass`,
    `ResourceRegistry`.
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonySceneTests`;
  `swift test --package-path Packages/VisualCore --filter ProjectedCoverageTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PrismSymphonySceneTests
  PrismSymphonyExperienceTests`; the adopting still classes (`RippleClockworkStillTests`,
  `RippleClockworkLitStillTests`, `HarmonicHelixStillTests`) in the same way; `PartMeshDrawingTests` in the
  VisualCoreRendering package scheme.
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted); the 800-scene sweep inside the 30 s class limit (research D7).
- **Constraints:** "Chromatic logic" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one writer
  per file.
- **Scale:** at most 3 voices, 24 prisms (36 occurrences), 6 rings and 1 link part: at most 34 parts and draw calls
  (≤ 64). Largest tier-0 scene about 20 k vertices (research D3).
- **XcodeGen:** no app target links the experience before X-R03-G03, so `project.yml` is unchanged.
- **Device automation:** none; device frame time and memory are tagged for the campaign after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives; two copied helpers lifted and adopted |
| Truth separate from picture | pass: the compiler reads the Core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: adoptions keep every earlier test and pinned digest unchanged |
| Short tests | pass: one curriculum sweep, one-shot stills |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/ProjectedCoverage.swift             (agent A) shared coverage mask
Packages/VisualCore/Tests/VisualCoreScenesTests/ProjectedCoverageTests.swift     (agent A) host tests
Packages/VisualCoreRendering/Sources/VisualCoreRendering/PartMeshDrawing.swift   (agent B) shared part drawing
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/PartMeshDrawingTests.swift (agent B) simulator tests
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) two targets and two test targets
  PrismSymphony/Scene/PrismSymphonyScene.swift                     (agent C) parts, roles, detail, snapshot, errors
  PrismSymphony/Scene/PrismSceneLayout.swift                       (agent C) lanes, columns, occurrences, segments
  PrismSymphony/Scene/PrismSymphonySceneCompiler.swift             (agent C) compile, builders, fallback, cache
  PrismSymphony/SceneTests/PrismSymphonySceneTests.swift           (agent D) host and simulator tests
  PrismSymphony/Experience/PrismSymphonyGeometryDrawing.swift      (agent E) iOS RenderScene
  PrismSymphony/ExperienceTests/PrismSymphonyStillTests.swift      (agent E) stills, release and rebuild
  RippleClockwork/Experience/RippleClockworkGeometryDrawing.swift  (agent F) adopt PartMeshDrawing
  RippleClockwork/Experience/RippleClockworkLitDrawing.swift       (agent F) adopt PartMeshDrawing for its parts
  RippleClockwork/ExperienceTests/RippleClockworkStillTests.swift  (agent G) adopt ProjectedCoverage
  RippleClockwork/ExperienceTests/RippleClockworkLitStillTests.swift (agent G) adopt ProjectedCoverage
  HarmonicHelix/ExperienceTests/HarmonicHelixStillTests.swift      (agent G) adopt ProjectedCoverage
docs/api baseline, READMEs, docs/automatedtesting.md, README.md    (lead)
docs/apps/prism-symphony/stills/<runtime>/ps-0X1.png               (lead) evidence written under VC_WRITE_STILLS
```

## Architecture and data flow

```text
PrismSymphonyLevel + PrismSettings + tier
      │  (read only; settings validated before use)
      ▼
PrismSceneLayout (level only) ── lanes y = +1, 0, −1 · junction columns X_j · occurrence centres · position segments
      │
      ▼
PrismSymphonySceneCompiler ──▶ CatmullRomSpline (wave control points) ──▶ fixed samples ──▶ MeshShapes.tube (voices)
      │                    ──▶ rotated n-gon outline ──▶ MeshShapes.extrusion ──▶ axis permutation ──▶ translate
      │                        + bridge tubes ──▶ Mesh.merged (prism parts)
      │                    ──▶ circle points ──▶ MeshShapes.tube(closed) (rings)
      │                    ──▶ segment midpoints ──▶ capped tubes ──▶ Mesh.merged (links)
      │                    ──▶ validate(requireClosed) ──▶ BatchPlanner.plan(budget tier k) ──▶ step down or refuse
      ▼
PrismSceneSnapshot (parts, detailTier, counts, bounds, digest)   ◀── PrismSceneCache (level parts per detail row)
      │
      ▼
PrismSymphonyGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<PrismPartKey> ── DepthMeshPass ── RenderHost
                                                       ▲ also used by RippleClockworkGeometryDrawing / LitDrawing
Stills test ── ProjectedCoverage (VisualCoreScenes) ── also used by Helix and Ripple still tests
```

## Package dependency graph

```text
PrismSymphonyCore ◀── PrismSymphonyScene ◀── PrismSymphonyExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (ProjectedCoverage) ◀── PrismSymphonyScene, every still test target
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── Prism and Ripple experience targets
```

## Context lifecycle

`PartMeshDrawing` holds renderers keyed by part; `sync(registry)` forgets objects of an ended context generation,
releases everything when more than 16 retired renderers pile up, then builds a renderer for every new key or changed
mesh (retiring the old one) and retires renderers of vanished keys. `release()` frees renderers, retired renderers
and its depth pass while their generation is current, and only forgets them otherwise. The Prism drawing records its
registry at `setup`, syncs and draws in `render` with the `SphereFraming` camera of the snapshot's bounds, releases on
`teardown`, a memory warning and context loss, and after a thrown build or draw records `failureReason`, releases
everything and draws only the black clear (nothing partial).

## Numeric stability

- The layout uses exact multiples of 0.8 and lane heights ±1, 0; columns are sums of small multiples, the same on
  every platform.
- Prism outlines use `cos`/`sin` of 2π m ÷ n + 2π i ÷ n only, which the shared R03-F04 digests already showed
  platform-equal; the axis permutation and translation add no rounding beyond one addition per coordinate.
- Spline samples at t = q ÷ samples of each segment; control points are taken at t = 0, so prism centres are exact.
- Rings use θ = 2πk ÷ segments; bridges and links are two-point tubes.
- Digests hash the meshes' shared `digest` (exact Double bit patterns).

## Pre-mortem: Chromatic logic visual complexity

Six months on, the scene reads as a tangle: three wavy tubes, up to 36 glass polygons, 36 bridges crossing the middle
lane, six rings and 32 grey links, all at once; the player cannot tell which polygons are the same prism or which
positions a link joins.

- **Mitigations here:** fixed lanes and columns (every junction a vertical ring, prisms of one gap evenly spread);
  bridges thinner than tubes, links thinner still; each part kind its own colour role; the camera fits the bounds.
- **Mitigations deferred:** hue colour per position and glass translucency (R03-G03-05); highlight of the selected
  prism and its bridges, focus and touch (R03-G03-06).
- **Early warning:** the stills of ps-081 (band 5, the most prisms and junctions), committed for review.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, API baseline, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `ProjectedCoverage.swift` + tests | shared coverage mask |
| Agent B | `PartMeshDrawing.swift` + tests | shared part drawing |
| Agent C | `PrismSymphony/Scene/*.swift` | layout, compiler, snapshot, cache |
| Agent D | `PrismSymphonySceneTests.swift` | host tests over the curriculum |
| Agent E | Prism drawing + still tests | GL drawing and stills |
| Agent F | Ripple geometry and lit drawings | adopt `PartMeshDrawing` |
| Agent G | Ripple and Helix still tests | adopt `ProjectedCoverage` |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits.

## Analysis amendments (2026-12-03, `/speckit-analyze`)

- F1: the snapshot's bounding sphere is two stored fields, `boundsCentre` and `boundsRadius` (a tuple is not
  `Equatable`); contract and data model corrected.
- F2: the cache keys a prism part by (detail row, prism, setting index) in research D5 and the data model alike.
- B1: the wave sign is +0.3 on even spans and −0.3 on odd spans, counted from the start (research D2).
- C1: a mesh refusal names its part as `"<kind> <index>"` (contract rules).
- C2: SC-002's 60 % bound holds although prism outlines never shrink: research D3 estimates 33 % (smallest shape) and
  44 % (largest); the sweep test measures it on all 100 levels.

## Implementation amendments (2026-12-03, `/speckit-implement`)

- I1: a regular n-gon turned by 2π · i ÷ n maps onto itself, so the setting would not change the geometry (found by
  the scene tests' author). The outline is keyed: vertex m = 0 lies at radius 0.36, the others at 0.28; the outline
  stays convex and the key moves to a different facet with every index. Spec FR-004, second pass Q1, assumptions and
  research D2 corrected; the tests check the key vertex and a centroid 0.08 ÷ n towards it.
- I2: `RippleClockworkLitDrawing` keeps its own renderer table: its parts are `ShaderMeshRenderer`s, which
  `PartMeshDrawing` (a `MeshRenderer` table) does not hold; it shares only `PartMeshDrawing.retiredLimit`.
  `RippleClockworkGeometryDrawing` delegates to `PartMeshDrawing<PartKey>`.
- I3: shape validation welds equal positions, so two capped tubes of one merged part that start at the same point (two
  bridges or two links from one centre, collinear A–B and A–C bridges) gave non-manifold edges on 196 curriculum scenes
  in the first host run. Bridges now chain consecutive occurrences (A–B, B–C) and stop 0.1 short of each centre; links
  stop 0.06 (the voice radius) short of each midpoint, and an A–C link bends through its middle lifted to z + 0.2 (each
  end inset along its own segment), since on aligned lanes it would otherwise start with the same ring as the A–B link
  (the 32-pair edge level). Spec FR-004, FR-006, the part list and edge cases, and research D2 corrected; the tests
  recompute the inset ends.
- I4: one simulator run of the four test targets fails three suites with `.readback` (Ripple's presenter and memory
  suites, Helix's presenter suite), with or without this gate's drawing changes: those suites must run in a process
  of their own, as the experience regression scripts do. T-019's evidence is therefore the Prism targets on both
  runtimes (`sim-27-r3`, `sim-26-r3`) plus `ripple_clockwork_regression.py` and `harmonic_helix_regression.py`, and
  the two Ripple test files that still called the removed private helpers (`RippleClockworkGuideTests`,
  `RippleClockworkInputTests`) use `ProjectedCoverage` too.

## Complexity Tracking

None.
