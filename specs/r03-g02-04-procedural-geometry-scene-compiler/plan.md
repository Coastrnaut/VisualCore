# Implementation Plan: R03-G02-04 — Ripple Clockwork: procedural geometry scene compiler

**Branch**: `r03-g02-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-03
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03`, in the shape Harmonic Helix settled on (R03-G01-04):

- **`RippleClockworkScene`** (pure, host-testable). `RippleClockworkSceneCompiler.compile` turns (level, settings,
  tick, tier) into a `ClockSceneSnapshot`. The snapshot holds the path tube, the gear rings, node spheres, volume
  capsules and the particle marker as world-space meshes, plus the detail row used, the batch counts and a digest.
  `ClockSceneCache` builds the level-only meshes once, rebuilds the path tube only when the setting changes and only
  moves rings and the marker when the tick changes. `ClockSceneFraming` gives the fixed camera of the stills.
- **`RippleClockworkExperience`** (iOS only). `RippleClockworkGeometryDrawing` is a `RenderScene` that draws a
  snapshot with one shared `MeshRenderer` per part in its flat colour role through the shared `DepthMeshPass`. It
  owns the GPU copies, releases them on a memory warning or context loss and rebuilds them, and reports a failure
  without drawing anything partial.

Every mesh primitive, the validation, the digest, the batch planner, the renderer, the depth pass and the still
encoder are the shared ones (research §0). Under the owner ruling of 2026-12-03 the placement helpers (sphere,
capsule, translate) and the loop period move into VisualCore, with a faster `validate` (research D8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `RippleClockworkScene`: RippleClockworkCore (`RippleClockworkLevel`, `ClockSettings`, `RippleClockworkField`
    `effectiveGears`/`position`/`cycle`), VisualCoreScenes (`Mesh`, `MeshShapes.tube`, `MeshShapes.revolution`,
    `validate`, `digest`, `BatchPlanner`, `FamilyBudget`) and VisualCoreMath (`Vec3`, `Mat4`, `OrbitCamera`,
    `StableHash`).
  - `RippleClockworkExperience`: the scene target plus VisualCoreRendering on iOS only (`RenderScene`,
    `MeshRenderer`, `DepthMeshPass`, `RenderHost`, `StillImage`, `StillImageEncoder`).
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkSceneTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing RippleClockworkSceneTests
  RippleClockworkExperienceTests` (one list after one flag).
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted); the 800-scene sweep inside the 30 s class limit (estimate below).
- **Constraints:** "Wave mathematics" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one writer
  per file.
- **Detail rows:** `ClockDetail.sphereSegments` serves node spheres, volume capsules and the marker alike.
- **Scale:** 512 path points, at most 8 gears, 12 nodes, 16 volumes and 1 marker: at most 38 parts and draw calls
  (≤ 48). Largest tier-0 scene about 42 k vertices (research D2).
- **XcodeGen:** no app target links the experience before X-R03-G02, so `project.yml` is unchanged.
- **Device automation:** none; device frame time and memory are tagged for the campaign after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives; new helpers lifted into VisualCore (D8) |
| Truth separate from picture | pass: the compiler reads the Core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: one curriculum sweep per tier pair, one-shot stills |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                               (lead) two targets and two test targets
  RippleClockwork/Scene/RippleClockworkScene.swift            (agent A) parts, roles, detail table, snapshot, errors
  RippleClockwork/Scene/RippleClockworkSceneCompiler.swift    (agent A) compile, builders, fallback, digest, cache
  RippleClockwork/Scene/ClockSceneFraming.swift               (agent A) camera of the stills
  RippleClockwork/SceneTests/RippleClockworkSceneTests.swift  (agent B) host and simulator tests
  RippleClockwork/Experience/RippleClockworkGeometryDrawing.swift   (agent C) iOS RenderScene
  RippleClockwork/ExperienceTests/RippleClockworkStillTests.swift   (agent C) stills, coverage, release and rebuild
docs/apps/ripple-clockwork/stills/<runtime>/rc-0X1.png        (lead) evidence written under VC_WRITE_STILLS
```

## Architecture and data flow

```text
RippleClockworkLevel + ClockSettings + tick + tier
      │  (read only; settings validated before any Core call)
      ▼
RippleClockworkSceneCompiler ──▶ RippleClockworkField.cycle ──▶ MeshShapes.tube(closed) (path)
      │                      ──▶ gear orbit ellipse ──▶ MeshShapes.tube(closed) ──▶ move to prefix position (gears)
      │                      ──▶ sphere / capsule profile ──▶ MeshShapes.revolution ──▶ turn/move (nodes, volumes,
      │                          marker at RippleClockworkField.position)
      │                      ──▶ validate(requireClosed) ──▶ BatchPlanner.plan(budget tier k) ──▶ step down or refuse
      ▼
ClockSceneSnapshot (parts, detailTier, counts, digest)
      │                                ▲ ClockSceneCache keeps level-only parts per (fingerprint, detail row)
      ▼
RippleClockworkGeometryDrawing (iOS, RenderScene) ── MeshRenderer per part ── DepthMeshPass ── RenderHost
```

## Context lifecycle

As Harmonic Helix: `setup` makes the renderers; `render` draws with the camera of `ClockSceneFraming`; `teardown`, a
memory warning and a context loss release every renderer, and the next `render` rebuilds them from the CPU snapshot.
`update(_:)` replaces only the renderers whose part's mesh digest changed, setting replaced ones aside and releasing
them together (the shared-program hazard recorded in R03-G01-04). A thrown setup or draw error sets `failureReason`,
after which the scene draws only the clear colour.

## Numeric stability

- Grid to world is exact: grid ÷ 1,024 is a power-of-two division.
- Path points come from the exact integer cycle; `MeshShapes.tube` drops repeated neighbours and a closing duplicate.
- Ring centres are exact integer prefix positions; ring shapes use `sin`/`cos` of θ = 2πk / segments only, which the
  shared R03-F04 digests already showed platform-equal.
- Capsule axes shorter than 1 grid unit are spheres; rotation uses an orthonormal basis built with the least-aligned
  world axis as helper.
- Digests hash the meshes' shared `digest` (exact Double bit patterns).

## Pre-mortem: Wave mathematics visual complexity

Six months on, the clockwork reads as a tangle: a 512-point looping path crosses eight rings and twelve node spheres,
and large node spheres hide the path.

- **Mitigations here:** sizes scale with the level's reach; the path is never thinned; each part kind has its own
  colour role; the camera fits the bounding sphere.
- **Mitigations deferred:** translucency of nodes, glow and the ripple field to R03-G02-05; focus and touch to
  R03-G02-06.
- **Early warning:** the stills of rc-081 (band 5, 4 gears, up to 4 nodes and 4 volumes), committed for review.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `Scene/*.swift` | compiler, snapshot, cache, framing |
| Agent B | `SceneTests/RippleClockworkSceneTests.swift` | host tests over the curriculum |
| Agent C | `Experience/…Drawing.swift`, `ExperienceTests/…StillTests.swift` | GL drawing and stills |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
