# Research: R03-F06 — Family-specific scene batching and object picking (Round 3)

## 0. Read-only audit (2026-12-01; signatures verified in source)

- **Instancing (feature 209):**
  - `InstancedMeshRenderer`: `maxInstances = 16_384`; `init(mesh:registry:) throws`;
    `draw(_:view:projection:fog:translucent:) throws`. The translucent sort uses the translation.
  - `BeamRenderer`: `maxBeams = 65_536`.
  - `InstancingError`: `tooMany(count:limit:)`, `notFinite(index:)`, `badWidth(index:)`.
  - `InstanceOrder.backToFront(depths:) throws(MeshError) -> [Int]`. Depths are view-space z, ascending; the camera
    looks down −z; ties keep the index order.
  - `MeshInstance` lives in VisualCoreRendering, so VisualCoreScenes cannot name it.
- **Meshes (VisualCoreScenes):**
  - `Mesh` (`positions`, `normals`, `uvs`, `indices: [UInt32]`) and `Mesh.bounds: MeshBounds` (`.empty`,
    `.box(min:max:)`, `center`, `radius`).
  - `Mesh.ribbon(_:width: RibbonWidth, repeatLength:initialNormal:budget:)` and `Mesh.merged(_:budget:)`.
  - `MeshBudget.default` (262,144 vertices, 1,572,864 indices).
  - `CurveSamples` (`positions`, `tangents`, …).
  - `PolytopeMeshes.mesh(_:)` (R03-F04).
- **Picking primitives (VisualCoreMath):**
  - `Ray3` (`init?(origin:direction:)`; `intersect(boxMin:boxMax:)`, `intersect(sphereCenter:radius:)`,
    `intersect(triangle:_:_:)`, `nearest(_:)`) and `RayHit3` (`distance`, `point`, `normal`).
  - `Plane3`.
  - `ScreenProjection.ray(through:viewport:inverseViewProjection:)` and `project(_:viewProjection:viewport:)`.
  - `Mat4.inverse: Mat4?` and `Mat4.applyPoint(_:)`.
  - `SegmentDistance` and `Segment3` (R03-F03).
  - `ExactPolytope` with `faces` (`plane: HalfSpace`, inside a·x + b·y + c·z ≤ d, Int32 coefficients).
- **Screen-space picking (feature 222):** `HandlePicker.pick(_:at:viewProjection:viewport:touchRadius:)` with
  `maxHandles = 1_024` and `minimumTouchRadius = 22.0`.
- **Budgets:** `ParticleBudget.standard` (shares 1, 0.6, 0.35, 0.2) is in VisualCoreDiagnostics. VisualCoreScenes
  does not depend on VisualCoreDiagnostics.
- **Missing:** a shared picker, ray queries against a capsule, tube, ribbon, polytope, mesh or instance list, family
  budgets, splitting lists above a renderer's cap, a bounds-centre sort, and draw-call totals. About 20 Round 2 games
  carry private pickers.

## Decisions

- **D1 — `ScenePicker` in VisualCoreScenes.** It works on pure values (`Pickable`, `PickShape`, `PickResult`) and
  reuses `Ray3`'s sphere, box and triangle tests. Rejected: VisualCoreMath, which cannot see `Mesh` or
  `CurveSamples`; and a GPU id buffer (clarification 2).
- **D2 — Shapes.**
  - A capsule uses the analytic ray–capsule test (cylinder quadratic plus two end spheres).
  - A tube is the union of capsules over consecutive samples.
  - A ribbon is tested against the triangles of `Mesh.ribbon(samples, width: .constant(width))`.
  - A polytope (`ExactPolytope`) is tested by slab clipping against its face half-spaces, converted exactly to
    `Double`, in the same coordinates as `PolytopeMeshes.mesh`.
  - A mesh is tested against its triangles after a `MeshBounds` box early-out.
  - Instances: the ray is mapped by each model's inverse, and the hit is mapped back.
- **D3 — Ties and tolerance.** Results are ordered by `distance`. Two distances within 1e-9 · max(1, d) count as
  equal, and the lower id (then the lower instance) wins. The reference tolerance is 1e-6 · max(1, d)
  (clarification 2).
- **D4 — Screen fallback** (clarification 3). It applies only when no geometric hit exists. The candidates are
  capsules, tubes and ribbons, each projected with `ScreenProjection.project`. The candidate whose centre-line
  distance is smallest and within the touch radius wins; ties go to the lower id. The point is the centre-line point
  nearest the touch, unprojected to the line, and `distance` is the ray parameter of that point.
- **D5 — `BatchPlanner` and `FamilyBudget` in VisualCoreScenes.**
  - Budgets are written-out data for 4 families × 4 tiers (clarification 1).
  - The share rule is checked by a test that imports VisualCoreDiagnostics through a test-only dependency (added to
    `VisualCoreScenesTests` in Package.swift).
  - Draw items carry a mesh, model matrices, a translucent flag and the renderer cap, which defaults to 16,384, equal to
    `InstancedMeshRenderer.maxInstances`. The frame test asserts the two are equal.
- **D6 — Translucent order.** All translucent instances are sorted together by the view-space z of their bounds centre,
  using `InstanceOrder.backToFront`. Consecutive instances of the same item are merged into one draw. Opaque items
  come first, in submission order, each split by the cap.
- **D7 — Frames** (clarification 5). `FamilyBatchFrameTests` draws each family's scene with
  `InstancedMeshRenderer` into a 128 × 128 target. It checks coverage of at least 5% and one near-over-far pixel, and
  prints one `PROBE` line per frame.
- **D8 — MRT** stays deferred (spec override).

## Pre-mortem

See plan.md.

## Implementation notes (2026-12-01)

- **N1 — `RayHit3` cannot be built outside VisualCoreMath** (its initialiser is internal). `ScenePicker` uses a
  private `Hit` with the same fields and converts `Ray3`'s results, so no existing module changes (FR-R03F06-011).
- **N2 — "One sample" never reaches the picker.** `CurveSamples(positions:closed:)` is the only initialiser and throws
  `MeshError.invalidInput` below 2 kept positions; the test asserts that refusal, and the picker keeps a defensive
  check. 12 refusals assert exact `ScenePickError` values.
- **N3 — Perspective-correct fallback point.** The fallback's 3D point uses the clip-space w of the segment ends
  (`s = u·w_a / ((1 − u)·w_b + u·w_a)`), so it projects to the nearest screen point, as the contract states.
- **N4 — Choices the contract left open:** a negative id, an empty instance list and a box with min above max are
  refused as `invalidShape`; the instance limit is checked per shape before the total; a mesh has no inside rule (a
  ray starting inside hits the far triangles), while sphere, box, capsule, tube and polytope report distance 0; an
  `ExactPolytope` with fewer than 4 faces (zero volume) is tested against its mesh triangles.
- **N5 — Tests use Swift Testing**, like every file in VisualCoreScenesTests.
- **N6 — Budget decoding.** `FamilyBudget` has a hand-written `init(from:)` that applies the same validation, required
  for its `Codable` conformance to refuse a tier-4 or zero budget.
