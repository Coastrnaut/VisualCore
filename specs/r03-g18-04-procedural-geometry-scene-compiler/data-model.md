# Data Model: R03-G18-04 — Wavefront Weaver scene compiler

Types of the lift and the two new targets. Public members are listed in [contracts/scene.md](contracts/scene.md); this
file states fields, invariants, relations and transitions. Every count is the model's (research) and was reproduced by
the plan step's scratch draft and by the installed code (`probe-r2`, `host-scene-r3`, 2026-12-26).

## VisualCoreScenes (lift)

### `LatticeLayout` (enum, no cases)

- `cellCentre(_:size:lift:)`: (x − (s_x − 1) ÷ 2, lift + z, (s_y − 1) ÷ 2 − y); total; pure.
- `bed(size:margin:thickness:)`: a closed flat prism of 4 outline points (24 vertices, 12 triangles), x and z in
  ±(s ÷ 2 + margin), y 0 … thickness. Refuses a side below 1 or a margin not finite or below 0.
- Users: Photon Orchard (forwards, bit for bit), Wavefront Weaver.

## WavefrontWeaverScene

### `WavefrontPartKind` (enum, `String` raw, `CaseIterable`)

`ground`, `rocks`, `marks`, `source`, `shells`, `nodes` — scene order; the raw value is the digest's kind word.

### `WavefrontColorRole` (enum, `CaseIterable`)

`ground`, `rock`, `mark`, `source`, `shell`, `node` — one per kind (the drawing maps each to a linear RGBA colour).

### `WavefrontSourceRecord`

| Field | Type | Invariant |
|---|---|---|
| `source` | `Int` | 0 … sources − 1 |
| `cell` | `GridPoint` | inside the lattice, not a rock, distinct from other sources |
| `phase` | `Int` | 0 … 11 |
| `anchored`, `locked` | `Bool` | from the level's lists; anchored ⇒ the start cell, locked ⇒ the start phase (validated) |
| `text` | `String` | `<x>,<y>,<z>p<φ>[a][l]` (the readout hash's source text without its index) |

### `WavefrontShellRecord`

| Field | Type | Invariant |
|---|---|---|
| `source` | `Int` | a source with at least one kept facet |
| `waveNumber` | `Int` | k = 12 ÷ λ ∈ {1, 2, 3, 4, 6} |
| `radii` | `[Int]` | numerators 12 m − φ > 0, ascending, 1 … 6 entries |
| `facets` | `[Int]` | kept facets per radius, 1 … 8 each, ≤ 28 in all |
| `text` | `String` | `k<k>:<R>f<n>,…` |

### `WavefrontScenePart`

`kind`, `index` (0 for ground, rocks, marks, nodes; the source index for source and shells), `role`, `mesh` (closed,
validated), `records` (the part's record text, D3).

### `WavefrontSceneDetail`

`tier`, `bevelSegments`, `sphereSegments`, `tubeSides`, `oscillatorSamples`, `ringSegments`; `table` holds rows 0 … 3:
(3, 6, 10, 24, 24), (2, 5, 8, 18, 18), (2, 4, 6, 12, 12), (1, 3, 4, 8, 8).

### `WavefrontWeaverSceneError` (`Error`, `Equatable`, `SceneBudgetFailure`)

`.tier(Int)`, `.state(reason: String)`, `.budget(tier: Int, vertices: Int)`, `.mesh(part: String, reason: String)`;
`reasonCode` "r3-g18.scene" for every case.

### `WavefrontSceneSnapshot`

| Field | Type | Invariant |
|---|---|---|
| `levelFingerprint` | `String` | the level's fingerprint |
| `state` | `WeaveState` | a board of the level (validated) |
| `tier`, `detailTier` | `Int` | 0 … 3; `detailTier` ≥ `tier` (0 step-downs on the curriculum) |
| `parts` | `[WavefrontScenePart]` | scene order; 3 … 12 parts |
| `sources` | `[WavefrontSourceRecord]` | one per source, index order |
| `shells` | `[WavefrontShellRecord]` | one per source with a kept facet, index order |
| `targets`, `forbidden` | `[WeaveMarkState]` | the readout's (`l`/`d`, `b`/`q`) |
| `nodes` | `[GridPoint]` | the readout's nodes, cells order |
| `intensities` | `[Int]` | every cell's intensity, cells order |
| `judgement` | `String` | `WavefrontWeaverField.judge(level, state).canonicalText` |
| `vertexCount`, `drawCalls` | `Int` | from the batch plan; draw calls = parts |
| `boundsCentre`, `boundsRadius` | `Vec3`, `Double` | `MeshBounds.sphere(enclosing:)` of the parts |
| `recordsDigest`, `digest` | `String` | D3 |

### `WavefrontWeaverSceneCompiler` (enum, no cases)

Constants `layerLift` 0.70, `bedMargin` 0.30, `bedThickness` 0.10; `cellCentre(_:_:)`, `compile(_:state:tier:)`,
`camera(_:)`; internal constants `family` (`.waveMathematics`) and `slab` (0.03); internal seams
`compile(_:state:tier:budget:)`, `validate`, `boardReason`, `gridPoint`, `crestShell`, `slicePoints` (with
`distinctSlicePoints` and `hullOrdered`), `worldOffset`, `shellsMesh`, `facetSlab`, `sourceMesh` (with `bodyMesh`,
`oscillatorMesh` and `handMesh`), `rocksMesh`, `marksMesh`, `nodesMesh`, `role`, `closedMesh`, `cacheFailure`,
`pieceMeshes(row:)`, `rulesBoundParts(row:)` (contract §3, as installed).

### `WavefrontSceneCache` (final class, not `Sendable`)

| Field | Invariant |
|---|---|
| `level`, `fingerprint`, `size` | fixed at init |
| `levelMeshes: [Int: WavefrontLevelMeshes]` | at most 4 entries (rows); `levelBuilds` counts insertions |
| `partMeshes: MeshCache` | 128 entries (`partCapacity`; or the seam's cap, at least 1), LRU; `partBuilds` = misses |

Internal steps (as installed): `snapshot(state:tier:budget:)` (the explicit-budget seam), `records(_:)` (one readout,
one judgement, one crest shell per source), `planned` (the row plan and the bounds), `rowParts` (the parts of one row
in scene order), `partEntry` (the cached source or shells part by its key) and `levelEntry` (the level-only meshes of
a row; `levelBuilds` grows by 1 on a row's first use).

### Internal values

- `WavefrontFacet` (`octant` 0 … 7, `signs` [±1, ±1, ±1], `points` 3 … 6 `GridPoint`s in units of 1 ÷ (2 k), `ordered`
  true when `ConvexHull2D.hull` kept every point: always, research D4).
- `WavefrontCrestShell` (`waveNumber`, `scale` = 2 k, `radii`, `facets` per radius; `facetCounts`).
- `WavefrontSceneRecords` (one state's records, read once per snapshot).
- `WavefrontLevelMeshes` (ground, optional rocks, marks of one row).
- `WavefrontSceneText` (`cell`), `recordsText` (the field line through the shared `CurriculumText.joined`).
- A facet's points are distinct by `[Int]` equality and ordered by the shared `ConvexHull2D.hull` (research D4).

## WavefrontWeaverExperience

`WavefrontWeaverGeometryDrawing` (`RenderScene`, `@MainActor`, iOS only): the class, `failureReason`, `gpuParts`,
`init(snapshot:)`, `update(_:)`, `releaseGPU()`, `color(_:)`, `setup`, `resize`, `render`, `teardown` (11 public
entries); an internal `WavefrontPartKey` (kind, index) keys `PartMeshDrawing`. Internal seams (contract §4):
`failSetupForTesting` and `failAfterBuildsForTesting` under `#if DEBUG || VISUALCORE_AUTOMATION`, `partBuilds`.
As installed, `gpuParts` and `partBuilds` read the shared drawing's counts (computed, read only).

Test fixtures (contract §6): `WavefrontSceneFixtures.cubeTwin()` is the cube with `certifiedImpossible: false`
(judgement `unwoven:0,1,2,3,4,5,6,7:`, research D3); both cubes come from `cubeLevel(certifiedImpossible:)`.
`WavefrontSceneFixtures.smallestFacet()` is the synthetic level `r03-g18-04-smallest-facet` (2 × 1 × 1, λ 2, one
source at (0, 0, 0) with φ 11, target (1, 0, 0)) that holds research D4's smallest kept facet.

## Relations

```text
WavefrontWeaverLevel 1 ── * WavefrontSceneSnapshot (per state and tier)
WavefrontSceneSnapshot 1 ── 3 … 12 WavefrontScenePart
WavefrontScenePart(source k) 1 ── 1 WavefrontSourceRecord(k)
WavefrontScenePart(shells k) 1 ── 1 WavefrontShellRecord(k) ── 1 … 6 radii ── 1 … 8 facets each
WavefrontSceneCache 1 ── 1 WavefrontWeaverLevel; 1 ── 0 … 4 WavefrontLevelMeshes; 1 ── 1 MeshCache (source, shells)
WavefrontWeaverGeometryDrawing 1 ── 1 snapshot ── 1 PartMeshDrawing<WavefrontPartKey>
```

## State transitions

- Compiler: input → (tier invalid → `.tier`) → (board invalid → `.state(reason:)`) → records → row r parts → plan fits
  → snapshot; plan over budget → row r + 1; past row 3 → `.budget`; a part error → `.mesh`.
- Cache: key miss → build, insert (evicting the oldest past the cap) → hit afterwards; a step changes one source's
  key (two parts) and the nodes part; the level-only meshes are built once per row.
- Drawing: created → `setup` (clears failure) → `render` (builds changed parts lazily) → `update` (marks changed
  parts) → `releaseGPU` / memory warning / context loss (all GPU copies released) → `render` rebuilds → `teardown`.
  A thrown setup, build or draw sets `failureReason`, releases every copy and draws the clear colour only until the
  next `setup`.
