# Contract: MoireObservatoryScene and MoireObservatoryExperience (R03-G22-04)

Status: planned (2026-12-26). A copy check over the Swift files of `Packages/` at `6174855ab` found none of the names
below. Counts are the model's (`g2204/out.txt`, research §1). No Swift ran for this contract: the lead compiles its
declarations with trivial bodies first (plan §Order of work, wave 1) and freezes the names that compiled.

## 1. Shared functions used

| Function | Use here |
|---|---|
| `LatticeLayout.bed`, then `Mesh.framed` | sky board |
| `Mesh.extrusion(outline:depth:caps:)` | console board, foot, field posts, bars, needle, glyphs, star cap, pips, diamond |
| `Mesh.capsule` | posts, rails, masts, verdict rods |
| `Mesh.band`, then `Mesh.aligned(along: (0, 0, 1), at:)` | rings, four-cornered frames, hoops |
| `Mesh.beads(at:shapes:)` with `.sphere` | balls of a grating |
| `Mesh.sectorRing`, then `Mesh.framed` | both dials |
| `Mesh.dialMark` | lock mark |
| `Mesh.sphere`, `Mesh.bevelledBox` with bevel 0 | ball cap, cube cap |
| `MeshOutline.glyphShape`, `MeshOutline.star` | glyphs, star cap (contracts/star-outline.md) |
| `Mesh.merged`, `SceneMeshBuild.closed`, `SceneRowPlan.firstFitting`, `MeshCache`, `MeshBounds.sphere`, `SphereFraming` | assembly |

"Then framed" always means the axes x → (1, 0, 0), y → (0, 0, 1), z → (0, −1, 0). An extrusion already stands
upright: its outline is in the XY plane and its depth is centred on z.

## 2. Public API of `MoireObservatoryScene`

Signatures only. Every line gets `///` docs. The initializers of parts, lines, places and snapshot stay internal.

```swift
public enum MoirePartKind: String, Sendable, CaseIterable {   // raw values are the record and digest words
    case board, frame, marks, field, grating, dial, stars, tally, verdict   // scene order: allCases
}
public enum MoireColorRole: Sendable, Equatable, CaseIterable {
    case board, frame, marks, field, grating, dial, stars, tally, verdict
}
public struct MoireGratingLine: Sendable, Equatable {
    public let first: MoirePoint
    public let last: MoirePoint
    public let count: Int
}
public struct MoireDialPlace: Sendable, Equatable {
    public let layer: Int
    public let dial: MoireDial
    public let centre: Vec3
    public let radius: Double
}
public struct MoireScenePart: Sendable, Equatable {
    public let kind: MoirePartKind
    public let index: Int
    public let mesh: Mesh
    public let records: String
    public let role: MoireColorRole
}
public struct MoireSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let sphereSegments: Int
    public let capsuleSegments: Int
    public let ringSegments: Int
    public let arcSteps: Int
    public let beadSegments: Int
    public static let table: [MoireSceneDetail]
}
public enum MoireObservatorySceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int), mesh(part: String, reason: String)
    public var reasonCode: String { "r3-g22.scene" }
}
public struct MoireSceneSnapshot: Sendable, Equatable {
    public let fingerprint: String
    public let setting: MoireSetting
    public let tier: Int
    public let detailTier: Int
    public let parts: [MoireScenePart]
    public let gratings: [[MoireGratingLine]]
    public let dials: [MoireDialPlace]
    public let verdict: String?
    public let readout: String
    public let judgement: String
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    public var recordsText: String { get }
    public var recordsDigest: String { get }
    public var digest: String { get }
}
public enum MoireObservatorySceneCompiler {
    public static func position(_ point: MoirePoint, layer: Int, in level: MoireObservatoryLevel) -> Vec3
    public static func dialPlaces(_ level: MoireObservatoryLevel) -> [MoireDialPlace]
    public static func compile(_ level: MoireObservatoryLevel, setting: MoireSetting, tier: Int)
        throws(MoireObservatorySceneError) -> MoireSceneSnapshot
    public static func camera(_ snapshot: MoireSceneSnapshot) -> OrbitCamera
}
public final class MoireSceneCache {
    public private(set) var levelBuilds: Int
    public var partBuilds: Int { get }
    public convenience init(level: MoireObservatoryLevel)
    public func snapshot(_ setting: MoireSetting, tier: Int) throws(MoireObservatorySceneError) -> MoireSceneSnapshot
}
public struct MoirePartKey: Hashable, Sendable {
    public let kind: MoirePartKind
    public let index: Int
    public init(kind: MoirePartKind, index: Int)
}
```

**Count.** 60 public lines are written for the scene. `check_public_api.py` counts equal lines of one target once
(`let kind`, `let index` and `let tier` repeat), so it prints **57** for the scene target. With the Core's 221 and the
experience's 11 it prints **289** for Moire Observatory, 0 undocumented. The number was taken by the script's own
scan of the two blocks of this contract, not of installed code.

### Internal names (frozen; `@testable import`)

```swift
extension MoireObservatorySceneCompiler {
    /// The one compile path; the public `compile` passes the tier's family budget.
    static func compile(_ level: MoireObservatoryLevel, setting: MoireSetting, tier: Int, budget: FamilyBudget)
        throws(MoireObservatorySceneError) -> MoireSceneSnapshot
    /// nil exactly where `MoireObservatoryPuzzle.isBoard` holds; else "layers", "dial <k>" or "locked <k>".
    static func settingReason(_ level: MoireObservatoryLevel, setting: MoireSetting) -> String?
    /// The bars of layer `k`, by ascending a·x + b·y, from the readout's lit points alone.
    static func lines(_ lit: [MoirePoint], rotation: Int) -> [MoireGratingLine]
    #if DEBUG || VISUALCORE_AUTOMATION
    static func pieceMeshes(row: Int) throws(MoireObservatorySceneError) -> [(name: String, mesh: Mesh)]
    static func rulesBoundParts(row: Int) throws(MoireObservatorySceneError) -> [MoireScenePart]
    #endif
}
extension MoireSceneCache {   // written in the class body
    convenience init(level: MoireObservatoryLevel, partCap: Int)
    static func key(row: Int, kind: MoirePartKind, index: Int, setting: MoireSetting) -> UInt64
}
```

`pieceMeshes` returns the 18 pieces of `PROBE piece` in its order. `rulesBoundParts` returns 15 parts: the last layer
free, the other three locked, 72 stars of which 8 are targets, the larger of the two verdict shapes.

## 3. Layout

World units. ox = (W − 1) ÷ 2, oy = (H − 1) ÷ 2; z_k = 0.28 + 0.16 k; z_top = z of the last layer;
P = c · (max(W, H) + 1) + 0.4 with c = 0.30 for 2 and 3 layers and 0.42 for 4. **(S)** is the spec's number, **(P)**
this plan's choice (rulings R1, R2).

| Shape | Place and size |
|---|---|
| sky board | (W + 1) × (H + 1), z −0.10 … 0 (S) |
| console board | top edge at y_t = −(H + 1) ÷ 2 − 0.10; n·P wide, 2 P high, z −0.10 … 0 (S) |
| foot | below the console: y_t − 2 P − 0.10 … y_t − 2 P; max(W + 1, n·P) wide, z −0.60 … 1.00 (S) |
| corner post | at (±(ox + 0.42), ±(oy + 0.42)) (S, read from the outermost points: R1); radius 0.04 (S); axis z 0 … z_top + 0.38, so its tip is at z_top + 0.42 (P) |
| rails of layer k | radius 0.025 at z_k (S); level ones corner to corner, upright ones 0.01 shorter at each end (P, R2) |
| target ring | 0.30 … 0.38, z 0 … 0.05, ring segments (S) |
| forbidden frame | 0.30 … 0.40 to the corners, 4 segments, z 0 … 0.05 (S); its corners point left, right, up and down |
| field post | 0.16 square, 0.03 + 0.03 c high (S) |
| bar | from first to last lit point and 0.35 beyond both; 0.09 wide, 0.04 deep, centred on z_k (S) |
| ball of a lit point | radius 0.07 on z_k (S) |
| glyph tag k | circumradius 0.16 (S), at x = −ox − 0.66, y = oy − 0.36 k, 0.04 deep, centred on z_k (P) |
| rotation dial k | centre (x_k, y_t − P ÷ 2), x_k = (k − (n − 1) ÷ 2) · P (S) |
| offset dial k | centre (x_k, y_t − 3 P ÷ 2) (S) |
| dial ring | 0.24 P … 0.40 P, share 0.8; tall sector max(0.16, 0.10 P), others 0.05 (S) |
| needle | 0.18 P to each side, 0.025 P half width (S); z 0 … 0.08 (P) |
| dial glyph | circumradius 0.12 P (S); z 0 … 0.05 (P) |
| lock mark | centre (x_k, y_t − P): ball of radius 0.06 P or cube of edge 0.10 P (S), standing on z 0, cube bevel 0.015 P (P) |
| mast | radius 0.035, axis z 0.10 … z_top + 0.12 (S) |
| cap | centre z_top + 0.28 (S); star 0.26 and 0.11, 0.26 deep; ball radius 0.13; plain cube of edge 0.26 (P) |
| tally pip i | x = (i − allowance ÷ 2) · 0.30, y = oy + 0.75; 0.14 square; 0.16 high when used, else 0.05 (P) |
| tally diamond | slot i = allowance, circumradius 0.12, z 0 … 0.16 (P) |
| solved rods | radius 0.05, axes 0.05 inside the board's edge at z 0.05; upright ones 0.01 shorter at each end (P, R2) |
| round hoop | 0.34 … 0.42, z_top + 0.20 … z_top + 0.28, ring segments (P) |
| four-cornered hoop | 0.42 … 0.52 to the corners, same depth, 4 segments (P) |

The needle and the bars of layer k take their direction from one expression: (−b, a) ÷ √(a² + b²) with (a, b) =
`MoireObservatorySky.normals[rotation]`.

**The bounding sphere depends on the level only.** Board, foot and corner posts reach further than every part that may
change, on every row, so the camera never moves on an edit (model: all 491 witness settings and 14 named scenes).

## 4. Records (integers and fixed letters)

As spec D7. The board of `r03-g22-fx-small` at `2/1,0/1,2/1` is the spec's example text (SHA-256 `3ac3ff27…`).
`recordsText` ends with the `readout` and `judgement` lines. `recordsDigest` is SHA-256 of `recordsText`. `digest` is
SHA-256 of "mo-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest> <records>\n", then the readout
and judgement lines. Mesh digests differ in a release build, so `digest` is pinned and compared in debug builds only.

`gratings[k]` and `dials` hold the same facts as values, so later gates parse no text.

## 5. Order of refusal

1. `.tier` outside 0 … 3.
2. `.setting(reason:)` in the order of `isBoard`: "layers"; per layer "dial <k>"; per locked layer "locked <k>".
3. Budget lookup (cannot fail after 1; mapped to `.tier`).
4. One readout, then the records.
5. Rows from the tier's own row down through `SceneRowPlan.firstFitting`. A builder's error is
   `.mesh(part: "<kind> <index>", reason:)`. When row 3 does not fit: `.budget(tier:vertices:)` with its vertices.

A refused call builds nothing and leaves `levelBuilds` and `partBuilds` unchanged.

## 6. Cache

- `board`, `frame`, `marks`: once per row, counted by `levelBuilds`.
- `MeshCache(maxEntries: 256)` with its shared 32 MiB limit, counted by `partBuilds`. The key is
  (row · 10 + slot) · 48⁴ + code. Slots: 0 … 3 grating k, 4 … 7 dial k, 8 field, 9 stars. The code of a layer is
  rotation · 6 + offset, 0 … 47; field and stars take all layers' codes as digits of base 48. The largest possible key
  is 212,336,639. A cache serves one level, so the level is not in the key.
- `tally` and `verdict`: built per snapshot.
- Model: at most 33 keys per row in one level's witness, 132 on four rows, at most 7,288,000 bytes. One rules-bound
  snapshot takes 1,732,688 bytes at row 0, so on the largest skies the byte limit evicts before the entry limit. An
  evicted part is built again and is equal.

## 7. Public API of `MoireObservatoryExperience` (iOS; empty on macOS)

`MoireObservatoryGeometryDrawing.swift`, over `PartMeshDrawing<MoirePartKey>`, `@MainActor`:

```swift
public final class MoireObservatoryGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public init(snapshot: MoireSceneSnapshot)
    public func update(_ snapshot: MoireSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: MoireColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

Internal: `partBuilds: Int`; under `#if DEBUG || VISUALCORE_AUTOMATION` the seams `failSetupForTesting: Bool` and
`failAfterBuildsForTesting: Int?`. The nine colours are the spec's (§GL-still acceptance).

## 8. Tests

| Suite | Tests |
|---|---|
| `MoireObservatorySceneTests` | `everyCurriculumLevelCompiles`, `everyWitnessSettingCompiles`, `everyPartIsClosed`, `noTwoShapesShareAPosition`, `everySceneFitsItsTier`, `rowsShrink`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `stepDownSeam`, `layoutStandsUpright`, `marksShowThePattern`, `fieldCountsTheLayers`, `gratingsFollowTheReadout`, `emptyLayerKeepsItsTag`, `dialsShowTheSetting`, `needleIsParallelToTheBars`, `starsStandOnTheReadout`, `tallyShowsTheStrays`, `verdictFollowsThePhysicalJudge`, `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `countsDigest`, `readoutIsTheCores`, `dialPlacesMatchTheMeshes`, `dialCentresAreTouchable`, `boundsFollowTheLevelOnly`, `refusals`, `refusalPopulation`, `cacheEqualsCompile`, `witnessStepsRebuildOnlyTheirParts`, `sceneCacheEvictsOldestPastItsCap`, `keysAreExact`, `replayGivesOneScenePerSetting`, `compilingLeavesThePlayStateUnchanged`, `fixturesAreR03G2201s`, `counterexamples`, `digestsArePinned` (debug only), `probeCompileTimeOfTheLargestLevel` |
| `MoireObservatoryScenePinSetTests` | `noDigestIsRecord` |
| `MoireObservatorySceneProbeTests` | `piecesAndRulesBound` (phase 1), `probeLines` (phase 2) |
| `MoireObservatoryStillTests` (iOS) | `stillsMatchTheCPUCoverage`, `everyKindReachesThePixels`, `releaseAndRebuild`, `failureDrawsNothingPartial` |

- `stillsMatchTheCPUCoverage` proves the outline only: the board lies behind the gratings (spec §GL-still acceptance).
- `everyKindReachesThePixels` draws each still again without one kind, from a copy of the snapshot made with its
  internal initializer: the same bounds, so the same camera. At least 100 pixels differ for `grating`, at least 10 for
  `frame`, `marks`, `field`, `dial`, `stars` and `verdict`. A pixel differs when any channel does. It prints `PROBE
  still-without <id> <kind> pixels=<n>`.
- `counterexamples` finds the crossings with exact fractions (spec, counterexample 1) at the five targets and 16 starts
  and requires that no mast, cap, ball or post is centred on one; mo-066 must give six beside its seven masts.

`camera(_:)` is `SphereFraming.authoredCamera(centre:radius:)`, the square view of the stills. The dial distances use
the form with an aspect, 390 ÷ 844, from the snapshot's bounds.

Fixtures (`MoireObservatorySceneFixtures.swift`): the ten levels of R03-G22-01 as literals, their fingerprints asserted
against MoireObservatoryLevelTests.swift:34–43, and two new levels:

| Level | Content | Fingerprint |
|---|---|---|
| `r03-g22-empty` | 2 × 2; periods 6, 2; start `0/3,0/0`; target 0.0; allowance 0; budget 4 | `4b2a7a92…` |
| `r03-g22-full` | 12 × 12; four layers of period 2 at `0/0`; target 1.0; allowance 8; budget 4 | `6249dbc2…` |

`r03-g22-empty` has a layer that lights nothing (9 parts, row 0 3,578 / 3,368). `r03-g22-full` shows 72 stars (15
parts, row 0 34,026 / 48,792). The independent side of the tests (`MoireSceneModel` in the fixtures file) computes lit
points, bars and counts again from the rule text and calls no function of the compiler. It also places the shapes one
by one, which `noTwoShapesShareAPosition` needs, because a part's mesh is merged.

### Probe lines (frozen formats)

The model writes the 354 promised lines to `probe.txt` (SHA-256
`29ae04731107f0055b7eae352e2c298c1396d50f436cf92a42f37438b1130ed4`). The lead compares sorted logs with it.

| Lines | Format |
|---|---|
| 4 | `PROBE piece row=<k> <name>=<v>/<t> …` with 18 names |
| 4 | `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=15 largest=<v>` |
| 208 | `PROBE scene <id> <word> kinds=<letters> v0..v3=<4> t0..t3=<4> records=<first 16 hex> judgement=<text>`: 200 in curriculum order, then 8 named scenes |
| 4, 4, 4 | `PROBE rows_sum …`, `PROBE largest …`, `PROBE least …`, one per row |
| 101 | `PROBE cache_keys <id> <n>` per level and `PROBE cache_keys total 2206` |
| 5, 5 | `PROBE still_scene …`, `PROBE bounds …` for the still levels |
| 6 | `PROBE dial_distance <all\|curriculum> layers=<n> least=<points, 3 decimals>` |
| 3 | `PROBE counterexample cx1 … cx3` |
| 1 each | `records_digest`, `counts_digest`, `steps`, `refusals`, `gaps`, `memory` |

Letters of `kinds=`: b, r, m, f, g<k>, d<k>, s, t, v. Outside the 354: `PROBE scene-digest <id> <hex>`,
`PROBE compile-ms <ms>`, `PROBE still …`, `PROBE still-without …`. The counts digest is SHA-256 over 200 lines
"<id> <word> <kinds> <v0> <t0> <v1> <t1> <v2> <t2> <v3> <t3>\n".
