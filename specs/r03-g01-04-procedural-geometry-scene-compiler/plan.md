# Implementation Plan: R03-G01-04 — Harmonic Helix: procedural geometry scene compiler

**Branch**: `r03-g01-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-03
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03`:

- **`HarmonicHelixScene`** (pure, host-testable). `HarmonicHelixSceneCompiler.compile` turns (level, dial steps, spin
  tick, tier) into a `HelixSceneSnapshot`. The snapshot holds spiral tubes, ring tori, volume capsules and start
  markers as world-space meshes, plus the detail step used, the batch counts and a digest. `HelixSceneCache` builds
  the level-only meshes once and rebuilds a spiral tube only when its dials or the tick change. `HelixSceneFraming`
  gives the fixed camera of the stills.
- **`HarmonicHelixExperience`** (iOS only). `HarmonicHelixGeometryDrawing` is a `RenderScene` that draws a snapshot
  with one shared `MeshRenderer` per part in its flat colour role. It owns the GPU copies, releases them on a memory
  warning or context loss and rebuilds them, and reports a failure without drawing anything partial.

Nothing in VisualCore changes: every mesh primitive, the validation, the digest, the batch planner, the renderer and
the still encoder are the shared ones (research §0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared `MeshRenderer` program).
- **Dependencies:**
  - `HarmonicHelixScene`: HarmonicHelixCore, VisualCoreScenes (`Mesh`, `CurveSamples`, `CurveMeshes.tube`,
    `MeshShapes.tube`, `MeshShapes.revolution`, `validate`, `digest`, `BatchPlanner`, `FamilyBudget`) and
    VisualCoreMath (`Vec3`, `Mat4`, `OrbitCamera`, `StableHash`).
  - `HarmonicHelixExperience`: the scene target plus VisualCoreRendering (`RenderScene`, `RenderContext`,
    `MeshRenderer`, `RenderHost`, `StillImage`, `StillImageEncoder`).
- **Storage:** none. Snapshots are not persisted. The stills are evidence files written only under
  `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixSceneTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03 --destination sim-27.2|sim-26.5 --action test --only-testing HarmonicHelixSceneTests
  --only-testing HarmonicHelixExperienceTests`. A repeated `--only-testing` must be passed as one list, since a
  repeated flag keeps the last value (R03-F08 lesson); the quickstart gives the exact form.
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:**
  - one tier-0 compile of the largest curriculum level takes under 50 ms on the host (printed, not asserted);
  - all 800 curriculum scenes compile within the test's time on the host (estimate: about 30 k vertices per tier-0
    scene).
- **Constraints:**
  - vertex, draw-call and instance budgets of "Wave mathematics" tiers 0 … 3;
  - no GPU, time or randomness in the compiler;
  - one writer per file.
- **Scale:** at most 3 spirals × 512 samples, 6 rings, 16 volumes and 3 markers, so at most 28 parts and 28 draw calls
  (≤ 48).
- **XcodeGen:** no app target links the experience before X-R03-G01, so `project.yml` is unchanged.
- **Device automation:** prepared but disabled. Device frame time and memory are tagged for the device campaign after
  ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives called, not copied; VisualCore unchanged |
| Truth separate from picture | pass: the compiler reads the Core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: one curriculum sweep, one-shot stills |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                          (lead) two targets and two test targets
  HarmonicHelix/Scene/HarmonicHelixScene.swift           (agent A) parts, roles, detail table, snapshot, errors
  HarmonicHelix/Scene/HarmonicHelixSceneCompiler.swift   (agent A) compile, part builders, fallback, digest, cache
  HarmonicHelix/Scene/HelixSceneFraming.swift            (agent A) camera of the stills
  HarmonicHelix/SceneTests/HarmonicHelixSceneTests.swift (agent B) host and simulator tests
  HarmonicHelix/Experience/HarmonicHelixGeometryDrawing.swift   (agent C) iOS RenderScene
  HarmonicHelix/ExperienceTests/HarmonicHelixStillTests.swift   (agent C) stills, coverage, release and rebuild
docs/apps/harmonic-helix/stills/<runtime>/hh-0X1.png     (lead) evidence written under VC_WRITE_STILLS
```

## Architecture and data flow

```text
HarmonicHelixLevel + steps + spinTick + tier
      │  (read only)
      ▼
HarmonicHelixSceneCompiler ──▶ HarmonicHelixField.samples ──▶ CurveSamples ──▶ CurveMeshes.tube (spirals)
      │                     ──▶ circle path ──▶ MeshShapes.tube(closed) (rings)
      │                     ──▶ capsule profile ──▶ MeshShapes.revolution ──▶ turn/move vertices (volumes, markers)
      │                     ──▶ validate(requireClosed) ──▶ BatchPlanner.plan(budget tier k) ──▶ step down or refuse
      ▼
HelixSceneSnapshot (parts, detailTier, counts, digest)
      │                                      ▲ HelixSceneCache keeps level-only parts per (fingerprint, detail)
      ▼
HarmonicHelixGeometryDrawing (iOS, RenderScene) ── one MeshRenderer per part ── RenderHost (GL → ANGLE → Metal)
```

## Context lifecycle

`setup` makes the renderers in the host's registry. `render` draws the parts with the camera of `HelixSceneFraming`.
`teardown`, a memory warning and a context loss release every renderer. The next `render` rebuilds them from the CPU
snapshot, which is never dropped. `update(_:)` replaces only the renderers whose part's mesh digest changed. A thrown
setup or draw error sets `failureReason`, after which the scene draws only the clear colour (fail closed).

## Numeric stability

- Grid to world is exact: grid ÷ 1,024 is a power-of-two division.
- Coincident spiral samples are merged by `CurveSamples` (tolerance 1e-9 × (1 + extent)).
- Capsule axes shorter than 1 grid unit are treated as spheres.
- Vertex rotation uses an orthonormal basis built from the axis with the least-aligned world axis as helper, so it is
  never degenerate.
- Digests hash the meshes' shared `digest` (exact Double bit patterns), so they are platform-equal when the arithmetic
  is: IEEE 754 operations with no fused multiply-add, the same as R03-F04's pinned digests.

## Pre-mortem: Wave mathematics visual complexity

Picture a failure six months from now: the braid looks like spaghetti. Three tall spirals of 512 samples cross each
other, the rings are lost inside them, and tier 3 shows stair-stepped tubes.

- **Mitigations here:** spiral samples are never thinned; tube radius is fixed at 0.12 world units; ring tori have
  their own colour role; the framing camera fits the bounding sphere.
- **Mitigations deferred:** glow and depth cues to R03-G01-05; touch focus to R03-G01-06.
- **Early warning:** the stills of hh-081 (band 5, 3 spirals), committed as evidence for review.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `Scene/*.swift` | compiler, snapshot, cache, framing |
| Agent B | `SceneTests/HarmonicHelixSceneTests.swift` | host tests over the curriculum |
| Agent C | `Experience/…Drawing.swift`, `ExperienceTests/…StillTests.swift` | GL drawing and stills |

Agents draft in isolated copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
