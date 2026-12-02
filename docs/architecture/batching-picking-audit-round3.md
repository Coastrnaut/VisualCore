# Batching and picking audit for Round 3 (R03-F06)

**Date**: 2026-12-02 · **Gate**: R03-F06 · **Prior completions**: R02-F09
([feature 209](../../specs/209-instancing-and-point-beam-renderer/spec.md)) and R02-F22
([feature 222](../../specs/222-spatial-controls-and-analytic-picking/spec.md)) ·
**Specification**: [R03-F06](../../specs/r03-f06-family-specific-scene-batching-and-/spec.md)

**Verdict:** a shared picker and family draw budgets were missing. Both are now in VisualCoreScenes as pure CPU types:
`ScenePicker` and `BatchPlanner`, with `FamilyBudget`. The renderers, ray primitives and handle picker are reused
unchanged. The four family scenes plan within their tier-3 budgets and draw through the existing
`InstancedMeshRenderer` on the iOS 27.2 and iOS 26.5 simulators. The multiple-render-target emission path stays
deferred.

## Families and what they use

| Family | Games | Picking | Batching |
|---|---|---|---|
| Wave mathematics | 12 | **new** `ScenePicker`: tubes (union of capsules), ribbons (`Mesh.ribbon` triangles), spheres; screen fallback for thin curves | **new** `BatchPlanner`; existing `InstancedMeshRenderer`, `Mesh.tube`, `Mesh.ribbon` |
| Chromatic logic | 7 | **new** `ScenePicker`: boxes, meshes, capsules for edge tubes | **new** bounds-centre translucent order; existing `InstancedMeshRenderer` (premultiplied), `InstanceOrder` |
| Temporal puzzles | 3 | **new** `ScenePicker`: meshes and instance lists (the instance index is reported) | **new** tier budgets refuse plans with too many ghost copies |
| Crystal solids | 3 | **new** `ScenePicker`: convex polytopes (slab clipping over R03-F03's `ExactPolytope` faces) and instance lists | **new** splitting of lattices above the renderer cap; existing `PolytopeMeshes.mesh`, `PolytopeMeshes.chamfered` |

**Reused without change:**

- Rendering:
  - `InstancedMeshRenderer` (cap 16,384, equal to `BatchPlanner.defaultCap`; asserted in `FamilyBatchFrameTests`).
  - `BeamRenderer`.
- Ray primitives:
  - `Ray3` (sphere, box and triangle tests).
  - `Plane3`.
  - `ScreenProjection.ray` and `ScreenProjection.project`.
- Picking and ordering:
  - `HandlePicker` (its 22-point minimum touch radius is also `ScenePicker.minimumTouchRadius`).
  - `InstanceOrder.backToFront`.
- Geometry:
  - `MeshBounds`.
  - `CurveSamples`.
  - `ExactPolytope` and `SegmentDistance` (R03-F03).
  - `PolytopeMeshes` (R03-F04).
- Budget pattern: `ParticleBudget.standard`'s tier shares 1, 0.6, 0.35 and 0.2.

## Family budgets

The table is held in `FamilyBudget.round3` and mirrored in
[`family-budgets-round3.json`](family-budgets-round3.json); a test checks that the two are equal and that tiers 1–3
follow the share rule. Each cell is instances / vertices per frame; draw calls are the same on every tier.

| Family | Tier 0 | Tier 1 | Tier 2 | Tier 3 | Draw calls |
|---|---|---|---|---|---|
| Wave mathematics | 4,096 / 262,144 | 2,457 / 157,286 | 1,433 / 91,750 | 819 / 52,428 | 48 |
| Chromatic logic | 2,048 / 196,608 | 1,228 / 117,964 | 716 / 68,812 | 409 / 39,321 | 64 |
| Temporal puzzles | 4,096 / 196,608 | 2,457 / 117,964 | 1,433 / 68,812 | 819 / 39,321 | 48 |
| Crystal solids | 8,192 / 262,144 | 4,915 / 157,286 | 2,867 / 91,750 | 1,638 / 52,428 | 32 |

## Picking evidence

- **Shape kinds:** each of the 8 kinds is checked against an independent brute-force reference:
  - Capsules and tubes against a march along the ray with `SegmentDistance` and bisection.
  - Ribbons, meshes and polytopes against every triangle of the mesh.
  - Instance lists against per-instance inverse transforms.

  Every result has the same id and a distance within 1e-6 · max(1, d).
- **Family scenes:** an 8 × 8 grid of 64 rays per family scene is compared with an in-test brute force over all
  pickables.
- **Ties:** 8 tie cases resolve to the lower id, then the lower instance.
- **Inside starts:** a ray starting inside a shape reports distance 0.
- **Screen fallback:** checked in four cases:
  - it applies only when nothing is hit;
  - the nearest centre line wins;
  - a centre-line point behind the camera is skipped;
  - its point is perspective-correct.
- **Tests:** `ScenePickerTests` has 20 tests and `BatchPlannerTests` has 11. In the `host-full` run the suites
  finished 1.87 s and 1.92 s after the parallel run started. No test asserts wall-clock time; per-pick timing on
  devices belongs to the device campaign.

## Batching evidence

- **Splitting:** 32,773 instances with cap 16,384 plan into 3 draws that cover every instance exactly once.
- **Translucent order:** equals an independent stable sort by the view-space z of the bounds centre.
- **Bounds versus translation:** a slab-and-cube fixture shows the translation order and the bounds order disagree, and
  the plan follows the bounds order (spec counterexample 2).
- **Representative scenes:** each family's scene plans within its budget on all four tiers. Each line gives instances,
  draw calls and vertices.
  - Wave mathematics: 260 / 5 / 13,824.
  - Chromatic logic: 28 / 2 / 672.
  - Temporal puzzles: 9 / 2 / 5,049.
  - Crystal solids: 64 / 1 / 6,144.
- **Enlarged scenes:** one per family, each refused with `overBudget` naming the exceeded quantity:
  - Wave mathematics: instances.
  - Chromatic logic: draw calls.
  - Temporal puzzles: vertices.
  - Crystal solids: vertices.

## Family frames (simulators)

`FamilyBatchFrameTests` draws each family's tier-3 scene into a 128 × 128 RGBA8 target. Each frame:

- covers at least 5% of its pixels;
- shows the near object's colour at the fixed overlap pixel;
- leaves 0 GPU objects leaked.

The frames are attached to the result bundles and were inspected. The hashes are equal on both runtimes:

```text
PROBE chromatic-logic 27.2 128x128 sha256=4debc0383f241dcf043faae6e087b1397ccdfd77df4b3573ed70b769e35128a4
PROBE crystal-solids 27.2 128x128 sha256=b2a08114681bab907ad191d1bee983b74b9871d26ea0a56dd42ac9e980e57f2b
PROBE temporal-puzzles 27.2 128x128 sha256=943fe3c5914f70b31c64e10ec8813c84d0851e0cf7b871c0fdbe3b494e75be0e
PROBE wave-mathematics 27.2 128x128 sha256=e1f2f1ab8d07e3319135e7c3183b61d6e77e0518a3861ebab418fee1e2d11d71
PROBE chromatic-logic 26.5 128x128 sha256=4debc0383f241dcf043faae6e087b1397ccdfd77df4b3573ed70b769e35128a4
PROBE crystal-solids 26.5 128x128 sha256=b2a08114681bab907ad191d1bee983b74b9871d26ea0a56dd42ac9e980e57f2b
PROBE temporal-puzzles 26.5 128x128 sha256=943fe3c5914f70b31c64e10ec8813c84d0851e0cf7b871c0fdbe3b494e75be0e
PROBE wave-mathematics 26.5 128x128 sha256=e1f2f1ab8d07e3319135e7c3183b61d6e77e0518a3861ebab418fee1e2d11d71
```

## Refusal counts

| Area | Refused | Count |
|---|---|---|
| `ScenePicker` | 4,097 pickables, duplicate id, radius 0, width NaN, mesh index out of range, 16,385 instances, singular model, touch radius 21, viewport 0, and three more shape checks; one sample is refused earlier by `CurveSamples` (research N2) | 12 |
| `BatchPlanner` | tier 4 and −1, each maximum 0, unknown tier 9 and −1, empty mesh, mesh without indices, no models, NaN model, non-finite translucent depth, cap 0 and −3 | ≥ 14 |

## Deferred

- **The MRT emission path.** It stays deferred: no family budget needs it, because the glow layer already draws
  selective emission. It is re-examined only if the device campaign shows the glow pass costs frames.
- **Device frame time.** The frame time of each family's tier budgets on D1–D3 is measured after
  ImplementationLock-100 (T-R03F06-017).

## Run-checks of gate R03-F06

| Check | Result |
|---|---|
| `baseline-host`, `baseline-rendering-27` | exit 0 |
| `host-scenes-r2` | exit 0, planner tests |
| `host-scenes` | exit 1, because `RayHit3`'s initialiser is internal to VisualCoreMath. Fixed with a private `Hit` (research N1). |
| `host-scenes-r3` | exit 0, 449 scenes tests |
| `frames-27`, `frames-26` | exit 0, 5 tests each |
| `public-api` | exit 0, 41 declarations added, 0 removed, 0 undocumented |
| `documented-api` | exit 0 |
| `rendering-27`, `rendering-26` | exit 0 |
| `host-full` | exit 0 |
| `reference-1`, `reference-2` | exit 0 |
