# Research: R03-G01-04 — Harmonic Helix: procedural geometry scene compiler

## §0 Audit (read-only, 2026-12-03)

The public API signatures, as found in the source:

- `CurveSamples.init(positions: [Vec3], closed: Bool) throws(MeshError)` merges coincident samples.
- `Mesh.tube(samples: CurveSamples, radius: Double, sides: Int, caps: Bool, repeatLength: Double = 1, budget:)
  throws(MeshError) -> Mesh` (CurveMeshes). Sides are clamped to 3 … 256, and an open curve gets fan caps.
- `Mesh.tube(path: [Vec3], radius: Double, sides: Int, caps: Bool, closed: Bool, budget:) throws(MeshError) -> Mesh`
  (MeshShapes).
- `Mesh.revolution(profile: [Vec2], segments: Int, budget:) throws(MeshError) -> Mesh` revolves around the y axis.
  Axis points become poles.
- `Mesh` has public `var positions, normals, uvs, indices`. It has no transform, so vertices are moved in place.
- `Mesh.validate(requireClosed: Bool, budget:) -> MeshReport` judges edges on position-welded topology. `Mesh.digest`
  gives a hex string.
- `BatchPlanner.plan(_ items: [DrawItem], view: Mat4, budget: FamilyBudget, cap:) throws(BatchPlanError) -> BatchPlan`,
  where `BatchPlan` has `drawCalls`, `instanceCount` and `vertexCount`. `FamilyBudget.round3(.waveMathematics, tier:)`
  gives the tier budgets.
- `HarmonicHelixField.samples(_ level:, spiral:, steps:, spinTick:) -> [GridPoint]` uses 1,024 grid units per world
  unit and traps on a spiral out of range.
- On the rendering side:
  - `MeshRenderer(mesh:registry:)` draws with `draw(model:view:projection:color:fog:)` and `release()`;
  - `RenderScene` has `setup`, `resize`, `render` and `teardown`;
  - `RenderHost(scene:)` provides `renderOffscreen(width:height:time:) throws(OffscreenRenderError) -> StillImage`;
  - `StillImageEncoder` writes the PNG.
- `OrbitCamera(target:distance:yaw:pitch:…)` has `view()` and `projection(aspect:)`.
- Ranges found in the compiler: generated amplitudes 4,096 … 16,384 grid units (4 … 16 world units), rise 1,024 per
  sample, ring radius at least 128 grid units (0.125 world units).

Conclusion: no VisualCore change is needed, and the API baseline and reference regression are unaffected except as
the gate's standing check.

## D1 Part meshes in world coordinates

- **Decision** (clarification 1): build each mesh at the origin with a shared primitive, then move its vertices.
  Rotation also turns normals.
  - Spirals: `CurveMeshes.tube` (radius 0.12, caps) along the world samples.
  - Rings: `MeshShapes.tube(closed: true)` along a circle of `ringSegments` points with radius = ring radius, in the
    plane z = centre.z, tube radius = max(0.06 × R, 0.02) but below R.
  - Volumes: revolution of a capsule profile with `capsuleSegments` arc steps per hemisphere. A volume shorter than
    1 grid unit becomes a sphere.
  - Markers: sphere radius 0.3 at sample 0.
- **Rationale:** a single identity model matrix per part keeps the digest, the batch plan and the CPU coverage
  reference independent of matrices.
- **Alternatives:** instanced unit meshes (rejected in clarification 1).

## D2 Tier detail and fallback

- **Decision** (clarification 2): the detail table, as (tube sides, ring segments, ring sides, capsule segments):
  - tier 0: 12, 48, 8, 16;
  - tier 1: 10, 40, 8, 12;
  - tier 2: 8, 32, 6, 10;
  - tier 3: 6, 24, 6, 8.

  The compiler plans at the requested tier's detail. While the plan exceeds the requested tier's budget, it moves to
  the next detail row. Past row 3 it throws `.budget`. An internal overload takes an explicit budget so the fallback
  and the refusal are testable.
- **Estimate:** the largest tier-0 scene is about 3 × 512 × 13 + 6 × 49 × 9 + 16 × 18 × 17 + 3 × 18 × 17 ≈ 29 k
  vertices, well inside 52,428 (tier 3).

## D3 Digest

- **Decision:** the SHA-256 hex (`StableHash`) of the header `"hh-scene 1\n<tier> <detailTier>\n"` followed by one line
  per part, `<kind> <index> <mesh digest>\n`.
- **Rationale:** the mesh digests already pin exact bit patterns (R03-F04), and the header separates tiers.

## D4 Cache

- **Decision:** `HelixSceneCache` is a value type keyed by level fingerprint and detail row.
  - It keeps the ring, volume and marker parts.
  - It keeps each spiral's tube keyed by (that spiral's dial steps, tick).
  - Counters `levelBuilds` and `spiralBuilds` let tests prove reuse (FR-008).
- **Alternatives:** a global cache (rejected: shared mutable state across actors).

## D5 Stills and coverage

- **Decision** (clarification 4):
  - Levels hh-001, hh-021, hh-041, hh-061 and hh-081, at witness setting, tick 0 and tier 0, drawn off screen at
    256 × 256 with clear colour black.
  - `HelixSceneFraming.camera` targets the bounds centre with yaw 0.6 and pitch 0.35, at a distance of 2.2 × the
    bounds radius, with a fixed field of view.
  - The CPU reference rasterizes the same projected triangles (pixel-centre inclusion) into a mask. A mask pixel
    counts as drawn when a lit pixel lies within 1 px; "empty" is the complement of the mask dilated by 1 px.
    Revised 2026-12-03: the first rule eroded the mask by 1 px, which left no pixel, because spiral tubes
    (0.12 world units) and rings (0.125 world units major radius) are 1–2 px wide at 256 × 256 and the framing.
  - **Follow-up for R03-G01-05:** at this framing the rings are nearly invisible. The visual signature (glow, a minimum
    on-screen width) must make rings and tubes readable. Until then, the stills prove the geometry, not the look.
  - The test prints `PROBE still <id> <runtime> sha256=<hex>` and, under `VC_WRITE_STILLS`, writes the PNGs.
- **Rationale:** robust to the rasterization differences between runtimes; the PNGs are real GL frames.

## D6 Not applicable here (prompt list)

The following items do not apply to this feature:

- input model and camera or gesture timing (R03-G01-06);
- shading (R03-G01-05);
- versioned persistence (R03-G01-08);
- the level catalog (R03-G01-03, unchanged);
- D3 resource caps (the shared tier table; device numbers wait for the campaign).

## Implementation record (2026-12-03)

- **Texture v of spiral tubes:** `CurveMeshes.tube` gives v = arc length ÷ `repeatLength`, and the default repeat
  of 1 broke the shared check of texture coordinates in 0 … 1. The tube now repeats over the spiral's own length.
- **Digest is computed on read:** in debug builds a fresh compile spent about 132 ms in mesh digests, out of
  about 220 ms. `HelixSceneSnapshot.digest` is now computed when read, so drawing never pays for it. A release-build
  compile of the largest curriculum level takes 12.1 ms (SC-008).
- **Shared program hazard (VisualCore, unchanged):** `MeshRenderer.release()` releases the registry's shared cached
  program for every renderer. The drawing therefore sets a replaced renderer aside and releases all of them together
  at `releaseGPU()` or `teardown`. Past 16 set-aside renderers it rebuilds everything on the next frame. A VisualCore
  fix would need its own feature.
- **Depth:** the off-screen and window targets have no depth buffer, so the drawing uses the shared
  `DepthMeshPass`.
- **Package:** the experience's VisualCoreRendering dependency is limited to iOS
  (`condition: .when(platforms: [.iOS])`), as in ExperiencesRound02, because the ANGLE binaries have no macOS
  slice. With more than one product, the simulator scheme is `ExperiencesRound03-Package`.
- **Package check:** `check_experience_packages.py` allowed only `<Name>Core` and `<Name>CoreTests` of an
  unregistered experience, so the new Scene and Experience targets made `ExperiencesRound03` an `EMPTY_PACKAGE` and
  the script tests failed. Round 2 registered a candidate at its renderer gate; Round 3 registers later (R03-G01-06
  and after), and registering an unfinished game early was rejected. The allowance now covers every target named
  after the unregistered catalog experience once its Core exists; a link of its product by the app is still
  `EXTRA_LINK`, so nothing reaches the app before registration. Three tests cover the new rule.
