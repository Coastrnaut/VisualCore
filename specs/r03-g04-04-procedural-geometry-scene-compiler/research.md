# Research: R03-G04-04 — Harmonic Archipelago scene compiler

## §0 Audit (read-only, 2026-12-04)

- `HarmonicArchipelagoLevel`:
  - islands carry `anchor: GridPoint`, `modes: [Int]` (1 … 8), `steps` (1, 4, 8 or 16), the start indices and
    `phase`;
  - bridges carry `from`, `to`, `segments` (8, 16 or 32) and `fixed` modes;
  - stones carry `bridge`, `order`, `centre` and `radius`, and volumes carry `a`, `b` and `radius`;
  - `hold` is 7, and the limits are 2 … 8 islands, 1 … 8 bridges, ≤ 24 stones (≤ 6 per bridge) and ≤ 16 volumes.
- `HarmonicArchipelagoField.samples(_:bridge:settings:tick:)` returns the M + 1 exact walkway points (samples 0 and M
  are the anchors).
- VisualCoreScenes:
  - `Mesh.revolution(profile:segments:)` turns the profile about +y. `extrusion(outline:depth:caps:)` extrudes
    along z with flat side normals. `tube(path:radius:sides:caps:closed:)` has a circular section;
  - `CurveMeshes.ribbon` is open;
  - `Mesh.sphere(centre:radius:segments:)` and `Mesh.capsule(from:to:radius:segments:)` are closed, and
    `Mesh.merged` joins meshes without welding;
  - `validate` checks closure on welded positions; `digest`, `BatchPlanner.plan`, `FamilyBudget.round3(.waveMathematics,
    tier:)`, `SphereFraming.authoredCamera` and `ProjectedCoverage` are available.
- VisualCoreRendering: `PartMeshDrawing<Key>`, `MeshRenderer`, `DepthMeshPass`, `RenderHost` and `StillImageEncoder`.
- The Prism Symphony scene (R03-G03-04) is the pattern: a snapshot with parts, detail tier, counts, bounds and a
  digest computed on read; a level cache; a `RenderScene` drawing; stills with coverage.

## D1 World mapping

- **Decision** (clarification 1): world = (x, z, −y) ÷ 16,384.
- **Rationale:** a proper rotation, so windings and normals survive; the y-up shared shapes and camera need no
  turning; division by a power of two is exact.

## D2 Part meshes

- **Rock:** revolution of (0, 0), (0.55, −0.10), (0.62, −0.30), (0.35, −0.75), (0, −1.05) with the row's segments,
  translated to the anchor. Both ends are poles on the axis, so the solid is closed.
- **Crown:** a star of L = mode + 2 lobes. Vertex m (0 … 2L − 1) lies at angle 2π m ÷ 2L + 2π · step ÷ steps and
  radius 0.42 for even m and 0.30 for odd m. The key vertex m = 0 lies at radius 0.52 on an island with more
  than one phase step (steps > 1; analyze A2), and at 0.42 on a one-step island, which has no key.
  The star is extruded with depth 0.08 and caps; each point and normal (a, b, c) maps to
  (a, c, −b), and the crown is moved to the anchor + (0, 0.08, 0), so its lower face is 0.04 above the rock's top
  pole. The crown is merged with its rock, and the two share no position.
- **Membrane:** `Mesh.strip(path: samples ÷ u mapped, width: 0.30, thickness: 0.05, up: +y, sides: row,
  caps: true)`.
- **Stones:** `Mesh.sphere(centre: c ÷ u mapped, radius: r ÷ u, segments: row)`, merged per bridge in stone order.
- **Storms:** `Mesh.capsule(from: a, to: b, radius: r ÷ u, segments: row)` (a sphere when a = b), merged in volume
  order.
- **Separation:** two stones or two volumes of one part could only share a welded position if they were equal. An
  equal repeat is the same set of points, so the compiler draws it once (implement-log I5: the curriculum levels
  ha-078 and ha-086 each repeat one spherical volume, which the first sweep found).

## D3 Tier detail and fallback

- **Decision** (clarification 4): rows (rock segments, strip sides, sphere and capsule arc steps): tier 0: 32, 12, 6;
  tier 1: 24, 10, 5; tier 2: 20, 8, 4; tier 3: 16, 6, 3.
- **Estimate**, largest shape at tier 0:
  - islands 8 × (33 × 5 + 4 · 20 + 2 · 20) ≈ 2.3 k;
  - membranes 8 × (33 × 13 + 2 · 13) ≈ 3.6 k;
  - stones 24 × 13² ≈ 4.1 k;
  - capsules 16 × ≈ 180 ≈ 2.9 k;
  - total ≈ 12.9 k, below tier 3's 52,428.
- **Tier 3 of the same shape:** islands 8 × (17 × 5 + 120) ≈ 1.6 k, membranes 8 × 33 × 7 ≈ 1.8 k, stones 24 × 49
  ≈ 1.2 k and capsules ≈ 1.0 k, about 5.6 k (43 %). Crowns and walkway samples do not shrink, so SC-002's 60 %
  bound is measured on all 100 levels by the sweep.

## D4 Digest

- **Decision:** `StableHash.sha256Hex` of `"ha-scene 1\n<tier> <detailTier> <tick>\n"`, then one line per part,
  `<kind> <index> <mesh digest>\n`, computed when read.

## D5 Cache

- **Decision:** `ArchipelagoSceneCache` is a value type for one level, keyed by detail row:
  - rocks, stone parts and the storm part are built once per row;
  - crowns are built per (row, island, mode index, step);
  - membranes are built per (row, bridge, the two islands' (mode index, step), tick).
  Its counters are `levelBuilds`, `crownBuilds` and `membraneBuilds`. A cache snapshot equals `compile` for the same
  inputs.

## D6 Stills and coverage

- **Decision** (clarification 5): ha-001, ha-021, ha-041, ha-061 and ha-081 at the entry's `target`, tick 0, tier 0,
  256 × 256, clear black.
  - The camera is `SphereFraming.authoredCamera(centre:radius:)` of the snapshot's bounds.
  - The reference is `ProjectedCoverage.mask` of the snapshot's meshes, with drawn ≥ 0.95 and stray ≤ 0.02.
  - The test prints `PROBE still <id> <runtime> sha256=<hex>`, and writes PNGs under `VC_WRITE_STILLS` (passed as
    `TEST_RUNNER_VC_WRITE_STILLS` through xcodebuild).

## D7 Test cost

- **Estimate:** a tier-0 scene of about 13 k vertices validates in about 26 ms in debug (≈ 2 µs per vertex), so 800
  scenes would take ≈ 21 s worst case. The sweep therefore uses one `ArchipelagoSceneCache` per level, so start and
  target share rocks, stones and storms. That leaves 100 × 4 level builds plus the changed crowns and membranes,
  measured and recorded at implement.
- The 7-tick check of SC-004 runs on the 20 band-5 levels only (their drift is non-zero); its membranes change and
  are rebuilt per tick, about 20 × 7 × 5 strips.

## D8 Shared lift

- **`Mesh.strip(path: [Vec3], width: Double, thickness: Double, up: Vec3, sides: Int, caps: Bool, budget:
  MeshBudget = .default) throws(MeshError) -> Mesh`.**
  - Repeated consecutive points are dropped, as in `tube`.
  - The tangent at point i is `(p[i+1] − p[i−1])` normalized, one-sided at the ends; side = normalize(T × up);
    normal = side × T.
  - Section point j of `sides` (clamped 4 … 256) is p + side · (width ÷ 2) cos θ_j + normal · (thickness ÷ 2)
    sin θ_j, with θ_j = 2π j ÷ sides.
  - Normals are the ellipse's outward normals, with fans at both ends when `caps` is set.
  - It throws `.invalidInput` for fewer than 2 distinct points, a non-finite point, a non-positive width or
    thickness, a zero `up`, or a tangent parallel to `up` (|T × up| < 1e-9); and `.budget` past `budget`.
  - Tests: closure, the centre line through every point (within 1e-9), the flat side facing `up`, the counts, every
    refusal, and determinism.

## D9 Not applicable here (prompt list)

Input and gesture timing (R03-G04-06); glow, emissive colour, interference shading and animation (R03-G04-05);
persistence (R03-G04-08); the level catalog (R03-G04-03, unchanged); D3 resource caps (the shared tier table; device
numbers wait for the campaign).
