# Implementation Plan: R03-F06 — Family-specific scene batching and object picking (Round 3)

**Branch**: `r03-f06-family-specific-scene-batching-and-` (spec directory only; work on `main`) | **Date**: 2026-12-01 |
**Spec**: [spec.md](spec.md)

## Summary

Two pure CPU types are added to VisualCoreScenes:

- **`ScenePicker`**: one shared ray picker over spheres, boxes, capsules, tubes, ribbons, convex polytopes, meshes and
  instance lists, with a screen-space fallback for thin objects.
- **`BatchPlanner`**: family budgets per quality tier, plus a planner that splits lists larger than a renderer's cap,
  sorts translucent instances by bounds centre and refuses plans over budget.

Verification:

- Host tests check picking against brute-force references and planning against the budgets.
- Each family's representative scene is drawn through the existing `InstancedMeshRenderer` on both simulator runtimes.

The renderers, the ray primitives and the handle picker are reused unchanged. The MRT path stays deferred. Audit:
research.md §0.

## Technical Context

- **Language/Version:** Swift 6.
- **Primary Dependencies:** VisualCoreMath (`Ray3`, `Plane3`, `ScreenProjection`, `SegmentDistance`, `ExactPolytope`,
  `Mat4.inverse`) and VisualCoreScenes (`Mesh`, `MeshBounds`, `CurveSamples`, `Mesh.ribbon`, `InstanceOrder`). No new
  package dependency; VisualCoreScenes already depends on VisualCoreMath.
- **Storage:** none. The budget table is Swift data, mirrored in `docs/architecture/family-budgets-round3.json`.
- **Testing:**
  - Host: `swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests`.
  - Simulators: `VisualCoreRenderingTests/FamilyBatchFrameTests` on iOS 27.2 and 26.5.
- **Target Platform:** iOS 26+, host macOS for pure tests.
- **Performance Goals:** a pick over 256 pickables under 1 ms on the host, measured and not asserted on CI. Each test
  class finishes in under 30 s.
- **Constraints:**
  - No GPU read-back for picking.
  - No change to existing public declarations.
  - Picking memory is O(input).
- **Scale/Scope:** 2 source files, 3 test files, 1 JSON table, 1 audit.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | Frames drawn through `InstancedMeshRenderer`; no new renderer. | PASS |
| II App-neutral public API | `ScenePicker`, `BatchPlanner` and `FamilyBudget` are general, documented and in the baseline. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Picking and planning are pure and thread-safe (`Sendable`); frame tests destroy their hosts. | PASS |
| IV Host-testable, test-first | Brute-force references are written before the code. | PASS |
| V Implementation before devices | Frame time on D1–D3 belongs to the device campaign. | PASS |
| VI Evidence over assertion | Reference comparisons, PROBE hashes, run-checks. | PASS |
| VII Native, accessible UI | No UI; accessible alternatives stay with R02-F22/R03-F08. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Limits of 4,096 pickables, 16,384 instances and 65,536 triangles, all validated first. | PASS |
| X Licensing and provenance | Original code; standard ray–shape formulas. | PASS |
| XI One app | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Representative scenes built from procedural meshes. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture

```text
touch (Vec2) ──ScreenProjection.ray──▶ Ray3 ──▶ ScenePicker.pick(ray:pickables:)
                                                   ├─ sphere/box/triangle: Ray3.intersect (existing)
                                                   ├─ capsule/tube: analytic ray–capsule (new, private)
                                                   ├─ ribbon: Mesh.ribbon triangles (existing builder)
                                                   ├─ polytope: slab clipping over Plane3 faces (new, private)
                                                   ├─ mesh: MeshBounds early-out + triangles
                                                   └─ instances: ray × inverse model → mesh-local hit
                 ScenePicker.pick(touch:viewport:viewProjection:…) = geometric pick, else screen fallback
scene description ──▶ BatchPlanner.plan(scene, budget: FamilyBudget.round3[family][tier]) ──▶ BatchPlan
                       (split by renderer cap, back-to-front by bounds centre, totals) ──▶ InstancedMeshRenderer.draw
```

Call and data flow: games build pickables from their render data each frame (pure values). Nothing is stored or
persisted; pick results go to the game's own selection state.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/ScenePicker.swift                         new  pickables, picker, result
Packages/VisualCore/Sources/VisualCoreScenes/BatchPlanner.swift                        new  budgets, planner, plan
Packages/VisualCore/Tests/VisualCoreScenesTests/ScenePickerTests.swift                 new  references, ties, fallback
Packages/VisualCore/Tests/VisualCoreScenesTests/BatchPlannerTests.swift                new  split, order, budgets, table
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/FamilyBatchFrameTests.swift new  4 frames per runtime
docs/architecture/family-budgets-round3.json                                           new  16 entries
docs/architecture/batching-picking-audit-round3.md                                     new
docs/api/visualcore-public-api.txt, shared-feature-map.json, Auto-Creator.md, testing doc, README.md   modify
```

No XcodeGen change: package targets only. One Package.swift change: `VisualCoreScenesTests` gains a test-only
dependency on VisualCoreDiagnostics (the share rule, research D5). Interfaces:
[contracts/picking-batching-api.md](contracts/picking-batching-api.md).
Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation first:** all inputs are validated before any work, and a failure throws `ScenePickError` or
  `BatchPlanError`. Covered cases: non-finite values, radius ≤ 0, too few samples, an empty polytope, too many
  pickables, duplicate ids, a non-invertible model, an unknown tier, and over-budget plans.
- **Ray–capsule:** solved with the quadratic in the segment-perpendicular frame. The discriminant is clamped at 0 within
  1e-12 · scale². The end caps are spheres. A ray starting inside gives distance 0.
- **Slab clipping:** the polytope's faces are converted exactly from the integer half-spaces (Int32 → Double is exact).
  A parallel ray outside a face plane misses. Entry and exit are tracked in t; equal entries keep the lowest face index.
- **Instances:** the ray is mapped by the inverse model matrix, and the hit distance is measured back in world space.
  A singular model is refused.
- **Order and ties:** comparisons use `distance` with ties in favour of the lower id (exact equality after the 1e-9
  relative snap documented in the contract). The planner sorts with `InstanceOrder.backToFront` over bounds-centre
  depths.

## Tests and commands

- **Host:** `swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` (`host-scenes`).
- **Simulators:** `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
  VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  VisualCoreRenderingTests/FamilyBatchFrameTests` (`frames-27`, `frames-26`).
- **Gate checks:** `baseline-host`, `baseline-rendering-27`, `rendering-27`, `rendering-26`, `host-full`,
  `public-api`, `documented-api`, `reference-1`, `reference-2`, `script-tests`, `docs`.
- **Fixtures:** fixed scenes written as code in the tests. There is no random generation and no fixture files.
- **Device automation:** prepared but disabled. Frame time on D1–D3 is a `{device}` task after ImplementationLock-100.

## Memory budget

- A query holds its pickables and O(1) state. The ribbon triangles are built per query from the samples and bounded
  by `MeshBudget.default`.
- A plan holds one record per draw.
- Frame tests use 128 × 128 RGBA8 targets, under 1 MiB each.

## Rollback

Revert the commits; all files are additive.

## Parallel work and ownership

- **Agent A:** `ScenePicker.swift` and `ScenePickerTests.swift`.
- **Agent B:** `BatchPlanner.swift`, `BatchPlannerTests.swift` and `family-budgets-round3.json`.
- **Agent C:** `FamilyBatchFrameTests.swift`, after A and B's types are fixed in the contract.
- **The lead:** the audit, the API baseline, the documents, all runs and all commits.

## Pre-mortem (all Round 3 families' visual complexity)

If Round 3 scenes fail, these are the likely failures and what catches them:

| Failure | Family | Caught by |
|---|---|---|
| A tap on a thin ribbon misses | Wave mathematics | The screen fallback and its tests |
| A crystal behind glass steals the tap from the glass, or the reverse | Chromatic logic | Nearest geometric hit; the fallback only applies when nothing is hit |
| Glass blends in the wrong order | Chromatic logic | Bounds-centre sort and its counterexample |
| Ghost copies flood the draw budget | Temporal puzzles | Tier budgets refuse at plan time |
| A lattice overflows the instance cap at draw time | Crystal solids | Splitting |

Not covered here:

- Frame time on devices (device campaign).
- Overdraw of large translucent surfaces (measured on devices).
- Picking through deforming shaders. Games pick against CPU truth, never against shader-displaced geometry.

## Complexity Tracking

None.
