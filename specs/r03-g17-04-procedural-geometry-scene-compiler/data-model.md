# Data Model: R03-G17-04 — Photon Orchard scene compiler

Types of the gate (none existed at `a3b068ee9`; installed by commits `c5bd6e3c7`, `c1b2ce99d`, `52ee78dae` and
`53453a4c5`, reconciled with the sources on 2026-12-26, T-038). Public signatures are in
[contracts/scene.md](contracts/scene.md); this file states fields, invariants and relations. Every public value type is
`Sendable` and `Equatable` (internal helpers such as `PhotonLegWalk` and `PhotonLevelMeshes` are neither);
`PhotonSceneCache` alone is a non-`Sendable` final class. Type prefix: `Photon`, as the Core's `PhotonSetting` and
`PhotonJudgement`; `Orchard…` belongs to Interference Orchard (`OrchardSetting`, InterferenceOrchardLevel.swift:90;
`OrchardSolverError`, `OrchardWitness`), so no new type is named `Orchard…`; none of the names occurred in `Packages`
before the install (T-001, 2026-12-26).

## VisualCoreScenes (lift)

- `MeshOutline.hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2]`: a closed
  counter-clockwise outline; shape 0 → 12 points from π / 2, 1 → 3 from π / 2, 2 → 4 from π / 4, 3 → 4 from π / 2, all
  at `circumradius`. No state. Invariants: equal to `MeshOutline.polar(radii: Array(repeating: circumradius, count:
  n), samples: 1, from: a)` bit for bit; refuses a circumradius that is not finite and positive with polar's
  `.invalidInput` (MeshOutline+Polar.swift:32–37).

## PhotonOrchardScene

### `PhotonPartKind` (enum, `String` raw, `CaseIterable`)

`ground`, `foliage`, `emitters`, `prism`, `fruits`, `beam`, `flares` in this declaration order; the raw value is the
record and probe label ("ground" … "flares"). Part order in a snapshot: declaration order of the kind, then index.

### `PhotonColorRole` (enum, `CaseIterable`)

`ground`, `foliage`, `emitter`, `prism`, `fruit`, `beam`, `flare`: one per kind (`prism` parts carry `prism`, the
pointer included). Colours belong to the experience target (research D8), not to the role.

### `PhotonBeamRecord`

| Field | Type | Invariant |
|---|---|---|
| `emitter` | `Int` | 0 ..< emitters |
| `cells` | `Int` | = `trace(...).path.count` |
| `end` | `BeamEnd` | = `trace(...).end` |
| `finalHue` | `Int` | = `readout(...).beams[e].finalHue.rawValue` (0 … 11) |
| `bends` | `[Int]` | prisms the drawn chain bends at, in order; ≤ 8, each once |
| `text` | `String` | `"<cells>><end text>h<finalHue>:<bends joined by ,>"` |

### `PhotonPrismRecord`

| Field | Type | Invariant |
|---|---|---|
| `prism` | `Int` | 0 ..< prisms |
| `cell` | `GridPoint` | = `level` prism cell |
| `direction` | `Int` | = `setting.directions[prism]`, 0 … 5 (`LatticeAxis` raw) |
| `shift` | `Int` | = level shift of the prism |
| `pinned` | `Bool` | = `PrismReadout.isPinned` (prism ∈ `level.pinned`) |
| `entries` | `Int` | number of beam path cells equal to `cell`, over all beams |
| `text` | `String` | `"<x>,<y>,<z>:d<direction>s<shift>[#]:<entries>"` |

### `PhotonFruitRecord`

| Field | Type | Invariant |
|---|---|---|
| `fruit` | `Int` | 0 ..< fruits |
| `target` | `Int` | = `readout(...).fruits[i].target.rawValue` |
| `state` | `FruitState` | = `readout(...).fruits[i].state` |
| `arrivals` | `[Int]` | = `readout(...).fruits[i].arrivals` raw values (field order) |
| `text` | `String` | `"<i>:h<target><r|d|b>[<arrivals joined by ,>]"` (readout-hash text, PhotonOrchardField.swift:41–47) |

### `PhotonScenePart`

`kind: PhotonPartKind`, `index: Int` (prism and beam index; 0 for the single parts), `role: PhotonColorRole`, `mesh:
Mesh` (closed, validated), `records: String` (research D3). Invariant: `mesh.validate()` passes and the mesh is
closed (`SceneMeshBuild.closed`).

### `PhotonSceneDetail`

`tier`, `bevelSegments`, `sphereSegments`, `tubeSides`, `elbowSamples`, `crownSteps` (`Int`), and `static let table:
[PhotonSceneDetail]` of the four rows of research D6 (row k at index k; strictly fewer vertices per scene down the
table, model): (0, 3, 6, 10, 8, 3), (1, 2, 5, 8, 6, 2), (2, 2, 4, 6, 4, 2), (3, 1, 3, 4, 2, 1) as installed.

### `PhotonOrchardSceneError` (`Error`, `Equatable`, `SceneBudgetFailure`)

`tier(Int)` (also a detail row outside 0 … 3 for the probe's `pieceMeshes` and `rulesBoundParts`), `setting(reason:
String)`, `budget(tier: Int, vertices: Int)`, `mesh(part: String, reason: String)` (part "<kind> <index>", "scene", or a
probe piece name); `reasonCode` = "r3-g17.scene" for every case; the two `SceneBudgetFailure` factories
`budget(tier:vertices:)` and `mesh(part:reason:)` return the matching cases (`SceneBudgetFailure`,
SceneRowPlan.swift:12–16, refining `SceneMeshFailure`, SceneMeshBuild.swift:10).

### `PhotonSceneSnapshot`

| Field | Type | Invariant |
|---|---|---|
| `levelFingerprint` | `String` | = `level.fingerprint` |
| `setting` | `PhotonSetting` | the compiled setting (passes `isBoard`) |
| `tier` | `Int` | requested tier 0 … 3 |
| `detailTier` | `Int` | first row that fits, ≥ `tier`; = `tier` for every legal scene (model; the 800-scene sweep) |
| `parts` | `[PhotonScenePart]` | 5 … 17, in kind then index order (5 … 16 over the 200 curriculum scenes, the `kinds=` of `probe-r2`) |
| `beams` | `[PhotonBeamRecord]` | one per emitter |
| `prisms` | `[PhotonPrismRecord]` | one per prism |
| `fruits` | `[PhotonFruitRecord]` | one per fruit |
| `judgement` | `String` | = `judge(level, setting).canonicalText` (PhotonOrchardField.swift:224) |
| `vertexCount` | `Int` | the batch plan's vertices: Σ part vertices (one instance per part) |
| `drawCalls` | `Int` | the batch plan's draw calls: = `parts.count` |
| `boundsCentre`, `boundsRadius` | `Vec3`, `Double` | `MeshBounds.sphere(enclosing:)` of all parts |
| `recordsDigest` | `String` | SHA-256 of the records text (D3), computed on each read |
| `digest` | `String` | SHA-256 of the full scene text (D3), computed on each read (hashes every mesh) |

Internal: `recordsText` (the records text of D3, "<kind> <index> <records>\n" per part, then "judgement <text>\n").

### `PhotonOrchardSceneCompiler` (enum, no cases)

Constants `cellPitch` 1.0, `layerLift` 0.70, `groundMargin` 0.30, `groundThickness` 0.10; `cellCentre(_:_:)` (reads
`level.latticeSize`), `axisVector(_:)`, `compile(_:setting:tier:)` (through a fresh `PhotonSceneCache`), `camera(_:)`
(the `SphereFraming` authored camera of a snapshot's bounds). Internal (frozen names, contract §3):
`compile(_:setting:tier:budget:)` (budget seam), `drawnChain(_:_:beam:) throws(PhotonOrchardSceneError) ->
PhotonDrawnChain`, `tubePoints(_:_:chain:detail:) -> [Vec3]`, `pieceMeshes(row:) throws(PhotonOrchardSceneError) ->
[(name: String, mesh: Mesh)]` (the probe's 13 pieces) and `rulesBoundParts(row:) throws(PhotonOrchardSceneError) ->
[PhotonScenePart]` (17 parts, records "bound"); the per-kind part builders, the shape constants, `validate`,
`boardReason`, `records` and the text helpers are internal and not frozen (contract §3 lists them as installed).

### `PhotonSceneCache` (final class, not `Sendable`)

| State | Type | Note |
|---|---|---|
| `level`, `fingerprint` | `PhotonOrchardLevel`, `String` (internal) | fixed at init |
| centres, level texts | `[Vec3]` × 4, `String` × 3 (internal) | emitter, prism, fruit and leaf centres; the ground, foliage and emitters records texts, fixed at init |
| `levelMeshes` | `[Int: PhotonLevelMeshes]` (internal) | per row: the ground, foliage (optional), emitters and fruits meshes |
| `prismMeshes` | `MeshCache` (internal, `maxEntries` `prismCapacity` 192, or the seam's cap, at least 1) | key `UInt64(row · 48 + k · 6 + d)` |
| `levelBuilds` | `Int` (public, read-only) | +1 per row on first use |
| `prismBuilds` | `Int` (public, read-only) | = the `MeshCache`'s `misses` |

`snapshot(setting:tier:)` equals `compile` bit for bit (fresh compile builds through a fresh cache). The internal
`init(level:prismCap:)` is the eviction seam. `MeshCache.mesh(for:build:)` rethrows an untyped error
(MeshCache.swift:65), so a prism build failure is caught with a plain `catch` and thrown as `.mesh(part: "prism <k>",
reason:)` with the inner reason, or the error's description for any other error (`prismFailure`, research D7).
Measured: one cache per level over its start and witness settings at tier 3 builds 753 prism parts in all (po-092 16;
the still levels 2, 7, 8, 9, 11), `PROBE prism_builds` in `probe-r2`.

### Internal values

- `PhotonDrawnChain` (struct, `Sendable`, `Equatable`): `legs: [PhotonChainLeg]`, `bends: [Int]` (prisms bent at,
  in order, ≤ 8, each once), `stop: PhotonChainStop`.
- `PhotonChainLeg` (struct, `Sendable`, `Equatable`): `from: GridPoint`, `axis: LatticeAxis`, `to: GridPoint?` (nil
  when the leg runs to the stop); a leg's undirected key is never drawn twice (research D4).
- `PhotonChainStop` (enum, `Sendable`, `Equatable`): `.object(GridPoint)`, `.out(GridPoint, LatticeAxis)`,
  `.repeat(prism: Int)` (declared with a backticked `repeat`).
- `PhotonLegKey` (enum, `Hashable`): `.pair(Set<GridPoint>)` (the unordered end cells) or `.out(GridPoint,
  LatticeAxis)`; `PhotonLegWalk` (struct): `last`, `object: PhotonObject?`, `next` (path index), `key(from:axis:)`.
- `PhotonBend` (`centre`, `incoming`, `outgoing`), `PhotonPlacedHue` (`centre`, `hue`), `PhotonCrown` (`centre`,
  `bruised`): the builders' inputs; `PhotonSceneRecords` (`setting`, `beams`, `chains`, `prisms`, `fruits`, `reached`,
  `judgement`): one setting's records, read once per snapshot; `PhotonLevelMeshes` (`ground`, `foliage: Mesh?`,
  `emitters`, `fruits`); `PhotonSceneText` (namespace of the record texts).
- `PhotonPartKey` (experience target, internal): `kind`, `index`, `Hashable`, `Sendable`, the `PartMeshDrawing` key.
- Test API (test target `PhotonOrchardSceneTests`, agent C, contract §6): `PhotonSceneFixtures` (with the three pinned
  fingerprints, `cubeLeaves`, `cubeLevel(certifiedImpossible:)` and `turns(_:_:)`), `PhotonSceneInspection`,
  `PhotonSweepRow` (per scene: id, label, catalog index, tier, detail row, failure, part kinds and indices, per-part
  vertices, triangles and closure result, position extremes, records texts, judgement, vertex and draw-call counts,
  `recordsDigest`, `digest` at tier 3 only, the inspection; no meshes), `PhotonOrchardSceneTests.loaded`,
  `.witnesses` (518 settings), `.sweep` (800 rows, compiled in parallel) and `.promisedProbeLines` (the 336 lines of
  contract §5), each a `static let` computed once per process; `pinnedDigests` and `pinnedIndices` never read the
  last two. Test counts as logged: `host-scene-r3` 31 tests in 3 suites (the scene suite 28, `PhotonOrchardPinSetTests`
  1, `PhotonOrchardSceneProbeTests` 2).

## PhotonOrchardExperience

`PhotonOrchardGeometryDrawing` (`@MainActor public final class`, `RenderScene`, `#if os(iOS)`): a private `snapshot:
PhotonSceneSnapshot`, colour table, `PartMeshDrawing<PhotonPartKey>`, `MemoryWarningObserver` and black
`ClearColorScene`; public `failureReason: String?`, `init(snapshot:)`, `update(_:)`, `setup`, `render`, `teardown`,
`releaseGPU()`, `gpuParts`, `nonisolated static func color(_ role: PhotonColorRole) -> Vec4`, `resize`; internal
seams `failSetupForTesting` and `failAfterBuildsForTesting` (`#if DEBUG || VISUALCORE_AUTOMATION`) and the counter
`partBuilds`. Its tests are `PhotonOrchardStillTests` (3 tests, `PhotonOrchardExperienceTests`).

## Relations

```text
PhotonOrchardLevel 1 ── * PhotonSceneSnapshot (per setting and tier)
PhotonSceneSnapshot 1 ── 5…17 PhotonScenePart ── 1 Mesh
PhotonSceneSnapshot 1 ── emitters PhotonBeamRecord, prisms PhotonPrismRecord, fruits PhotonFruitRecord, 1 judgement
PhotonSceneCache 1 ── 1 level; per row 4 level parts; ≤ 192 prism meshes
PhotonOrchardGeometryDrawing 1 ── 1 snapshot ── PartMeshDrawing<PhotonPartKey> (one renderer per part)
```

## State transitions

- Setting → snapshot: pure; a `DialTurn` changes one prism direction (`PhotonOrchardField.turned`), so the cache
  builds the turned prism's part only for a (row, prism, direction) key not seen before, and builds every beam part,
  the flares part and every record for each snapshot (as installed, `rowParts`); the drawing then rebuilds only the
  parts whose mesh changed (the turned prism, the beams whose chains changed, the flares).
- Drawing: `init` (no GPU; hands the parts to the shared drawing) → `setup` (clears `failureReason`, starts the memory
  observer) → `render` (GL state reset, lazy builds of changed parts, draw) → `update` (hands the new parts; no GL call)
  → memory warning / `releaseGPU()` (release all GPU copies) or context loss (the shared drawing forgets the ended
  generation's objects) → `render` (rebuild) → `teardown` (release, stop observing). A thrown step sets `failureReason`,
  releases all and draws only the clear colour until the next `setup`.
