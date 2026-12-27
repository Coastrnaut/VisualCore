# Contract: the Geode Locksmith scene (R03-G25-04)

Date: 2026-12-27. Corrected at tasks, 2026-12-27: tests of §7 (K4, K5), hash and `memory` line of §8 (K1).
Corrected at analyze, 2026-12-27: A1, A3, A7, A9 and A11 (plan §Corrected at analyze). The
declarations of §1 and §2.1 were type-checked in Swift 6 mode against the package modules built from the tree of
`cf1a840b9`, with a stub for `HexLayout` (R03-G24-04 lifts it, §6). That proves signatures, not behaviour. World axes: x
east, y up, −z north; one lattice step is one unit. Counts are the model's (research D2) until the probe reproduces
them.

## 1. Public API

Imports of the scene target: `GeodeLocksmithCore`, `VisualCoreMath`, `VisualCoreScenes`, `VisualCoreSimulation`.
At implement every public member also gets its own `///` line (row `documented-decls`); the comments below name what
is not obvious. Structs without a shown initialiser have an internal memberwise one.

```swift
/// The kinds of scene parts, in scene order (spec C2). The raw values are the words of the records and digests.
public enum GeodeLocksmithScenePartKind: String, CaseIterable, Sendable {
    case geode, druse, seats, shell, crystals, cut, verdict, fault
}

/// The colour role of a part: one per kind (the still colours only; the look belongs to R03-G25-05).
public enum GeodeLocksmithSceneColorRole: String, CaseIterable, Sendable {
    case geode, druse, seats, shell, crystals, cut, verdict, fault
}

/// One part: a closed, validated world-space mesh with its kind, index (the ring, else 0), records text and role.
public struct GeodeLocksmithScenePart: Sendable, Equatable {
    public let kind: GeodeLocksmithScenePartKind
    public let index: Int
    public let mesh: Mesh
    public let records: String
    public let role: GeodeLocksmithSceneColorRole
}

/// The pose of one ring: its index, its turn 0 … 5 and whether the level locks it.
public struct GeodeLocksmithSceneRing: Sendable, Equatable {
    public let index: Int
    public let turn: Int
    public let locked: Bool
}

/// The geometric detail of one row (spec C6): druse crystals, crystal bevels (2 all, 1 uprights and ridges, 0 none)
/// and ball segments.
public struct GeodeLocksmithSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let druseCrystals: Int
    public let bevelLevel: Int
    public let ballSegments: Int
    /// The four rows (96, 2, 4), (72, 1, 3), (48, 0, 3), (24, 0, 3).
    public static let table: [GeodeLocksmithSceneDetail] = [
        GeodeLocksmithSceneDetail(tier: 0, druseCrystals: 96, bevelLevel: 2, ballSegments: 4),
        GeodeLocksmithSceneDetail(tier: 1, druseCrystals: 72, bevelLevel: 1, ballSegments: 3),
        GeodeLocksmithSceneDetail(tier: 2, druseCrystals: 48, bevelLevel: 0, ballSegments: 3),
        GeodeLocksmithSceneDetail(tier: 3, druseCrystals: 24, bevelLevel: 0, ballSegments: 3),
    ]
}

/// Why a scene could not be compiled; every case carries the reason code "r3-g25.scene".
public enum GeodeLocksmithSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    /// The tier is outside 0 … 3.
    case tier(Int)
    /// The setting is not a board: "rings", "turn <i>", "normal", "offset" or "locked <i>".
    case setting(reason: String)
    /// Even row 3 exceeds the tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part could not be built or is not closed: "<kind> <index>" and the reason.
    case mesh(part: String, reason: String)
    /// "r3-g25.scene".
    public var reasonCode: String { "r3-g25.scene" }
}

/// The compiled scene of one level at one setting and tier: an immutable value of 9 … 12 parts in scene order.
public struct GeodeLocksmithSceneSnapshot: Sendable, Equatable {
    public let fingerprint: String
    public let setting: GeodeLocksmithState
    public let tier: Int
    public let detailTier: Int
    public let parts: [GeodeLocksmithScenePart]
    public let rings: [GeodeLocksmithSceneRing]
    public let cutNormal: Int
    public let cutOffset: Int
    public let verdict: String
    public let readout: String
    public let judgement: String
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    /// One line "<kind> <index> <records>\n" per part, then the two closing lines (contract §3).
    public var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) \(part.records)\n" }
        return text + "readout \(readout)\njudgement \(judgement)\n"
    }
    /// SHA-256 hex of `recordsText`; the same on every tier, platform and build configuration.
    public var recordsDigest: String { StableHash.sha256Hex(Array(recordsText.utf8)) }
    /// SHA-256 hex of the scene text (contract §3); compared within one build configuration only.
    public var digest: String {
        var text: String = "gl-scene 1\n\(tier) \(detailTier)\n"
        for part in parts { text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n" }
        return StableHash.sha256Hex(Array((text + "readout \(readout)\njudgement \(judgement)\n").utf8))
    }
}

/// A part's identity across snapshots of one level (the key of the shared part drawing).
public struct GeodeLocksmithScenePartKey: Hashable, Sendable {
    public let kind: GeodeLocksmithScenePartKind
    public let index: Int
    public init(kind: GeodeLocksmithScenePartKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}

/// The scene compiler: a pure function of (level, setting, tier), without clock, randomness, GL or state.
public enum GeodeLocksmithSceneCompiler {
    /// The authored yaw: north is up.
    public static let cameraYaw: Double = 0
    /// The authored pitch (clarify Q1), inside the shared orbit limit of 1.2.
    public static let cameraPitch: Double = 1.1
    /// The scene of `level` at `setting` on `tier`; throws in the order of contract §4.
    public static func compile(_ level: GeodeLocksmithLevel, setting: GeodeLocksmithState,
                               tier: Int) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot {
        try GeodeLocksmithSceneCache(level: level).snapshot(setting: setting, tier: tier)
    }
    /// The authored camera: the shared framing of the snapshot's sphere with this game's yaw and pitch.
    public static func camera(_ snapshot: GeodeLocksmithSceneSnapshot, aspect: Double = 1) -> OrbitCamera {
        var camera: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                               radius: snapshot.boundsRadius, aspect: aspect)
        camera.yaw = cameraYaw
        camera.pitch = cameraPitch
        return camera
    }
    /// The world centre of `cell` at height 0 (spec C1), through the shared hexagonal layout.
    public static func cellCentre(_ cell: HexCell) -> Vec3 { HexLayout.point(cell, origin: Vec3.zero) }
    /// The two middles of the end triangles, on the rim's middle line at height 0: along +v, then −v (contract §2.4).
    public static func cutEnds(rings: Int, normal: Int, offset: Int) -> (Vec3, Vec3) {
        let frame = cutFrame(rings: rings, normal: normal, offset: offset)
        return (frame.middle + frame.along * frame.half, frame.middle - frame.along * frame.half)
    }
}

/// The scene cache of one level: level-only meshes per row and keyed shell, crystal and cut meshes.
public final class GeodeLocksmithSceneCache {
    /// How many rows built their level-only parts (0 … 4).
    public private(set) var levelBuilds: Int = 0
    /// How many keyed parts were built (the misses of the shared cache).
    public var partBuilds: Int { partMeshes.misses }
    let level: GeodeLocksmithLevel
    let partMeshes: MeshCache
    /// An empty cache of `level` with room for 256 keyed parts.
    public convenience init(level: GeodeLocksmithLevel) { self.init(level: level, partCap: 256) }
    /// The same with another entry limit (the eviction test).
    init(level: GeodeLocksmithLevel, partCap: Int) {
        self.level = level
        partMeshes = MeshCache(maxEntries: partCap)
    }
    /// The scene at `setting` on `tier`; equal to a fresh compile.
    public func snapshot(setting: GeodeLocksmithState,
                         tier: Int) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot {
        try GeodeLocksmithSceneCompiler.validate(level, setting: setting, tier: tier)
        guard let budget: FamilyBudget = try? FamilyBudget.round3(.crystalSolids, tier: tier) else { throw .tier(tier) }
        return try snapshot(setting: setting, tier: tier, budget: budget)
    }
    /// The same against an explicit budget (the step-down and refusal tests).
    func snapshot(setting: GeodeLocksmithState, tier: Int,
                  budget: FamilyBudget) throws(GeodeLocksmithSceneError) -> GeodeLocksmithSceneSnapshot
}
```

`GeodeLocksmithGeometryDrawing` (target `GeodeLocksmithExperience`, whole file in `#if os(iOS)`):

```swift
/// Draws one snapshot through the shared part drawing; after a failure it draws only the black clear.
@MainActor
public final class GeodeLocksmithGeometryDrawing: RenderScene {
    /// Why only the clear colour is drawn; nil while the scene is drawn.
    public private(set) var failureReason: String?
    /// The part renderers held now.
    public var gpuParts: Int { get }
    /// A drawing of `snapshot`; no GPU work yet.
    public init(snapshot: GeodeLocksmithSceneSnapshot)
    /// Replaces the snapshot; the next frame rebuilds only parts whose mesh changed.
    public func update(_ snapshot: GeodeLocksmithSceneSnapshot)
    /// Releases every GPU object; the next frame rebuilds them from the CPU scene.
    public func releaseGPU()
    /// The linear RGBA of a role (spec §GL-still acceptance).
    public nonisolated static func color(_ role: GeodeLocksmithSceneColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

It has the shape of `AuroraGeodeGeometryDrawing` (AuroraGeodeGeometryDrawing.swift): `PartMeshDrawing` keyed by
`GeodeLocksmithScenePartKey`, `MemoryWarningObserver`, `ClearColorScene`, `GLState.resetForVisualCore`, and the test
seams `failSetupForTesting` and `failAfterBuildsForTesting` inside `#if DEBUG || VISUALCORE_AUTOMATION`.

An internal `var partBuilds: Int { parts.partBuilds }`, as in that drawing, lets `releaseAndRebuild` prove the promise
of `update`: with gl-001 on tier 0, going from its start to its target builds exactly the parts whose mesh differs or is
new; a second `update` with the same snapshot builds none.

Not provided, on purpose: no in-between scene (spec C8), no gesture, no side test, no seed.

## 2. Construction

### 2.1 Internal seams (used by the tests through `@testable`)

```swift
extension GeodeLocksmithSceneCompiler {
    /// Refuses in the order of §4: tier, rings, turn <i>, normal, offset, locked <i>.
    static func validate(_ level: GeodeLocksmithLevel, setting: GeodeLocksmithState,
                         tier: Int) throws(GeodeLocksmithSceneError)
    /// The first reason that keeps `setting` from being a board of `level`; nil for a board.
    static func boardReason(_ level: GeodeLocksmithLevel, _ setting: GeodeLocksmithState) -> String?
    /// The cut's middle (height 0), unit normal, unit direction along the ridge and half length to the end triangles.
    static func cutFrame(rings: Int, normal: Int,
                         offset: Int) -> (middle: Vec3, normal: Vec3, along: Vec3, half: Double)
    /// floor, core, rim, crust.
    static func geodeMesh(rings: Int) throws(MeshError) -> Mesh
    /// Side by side, then along the side.
    static func druseMesh(rings: Int, detail: GeodeLocksmithSceneDetail) throws(GeodeLocksmithSceneError) -> Mesh
    /// One hollow hexagon per target cell, target order.
    static func seatsMesh(_ level: GeodeLocksmithLevel) throws(MeshError) -> Mesh
    /// The band of ring `ring` (0-based), then its stud.
    static func shellMesh(ring: Int, turn: Int, locked: Bool,
                          detail: GeodeLocksmithSceneDetail) throws(MeshError) -> Mesh
    /// The crystals of one ring in the order of `cells`; bit j of `kept` stands cell j up.
    static func crystalsMesh(cells: [HexCell], kept: Int, turn: Int, locked: Bool,
                             detail: GeodeLocksmithSceneDetail) throws(GeodeLocksmithSceneError) -> Mesh
    /// The ridge, the end at +along, the end at −along.
    static func cutMesh(rings: Int, normal: Int, offset: Int) throws(MeshError) -> Mesh
    /// Disc, triangle or star on the core.
    static func verdictMesh(_ judgement: GeodeLocksmithJudgement) throws(MeshError) -> Mesh
    /// Triangle or star on the named cell; nil when solved.
    static func faultMesh(_ judgement: GeodeLocksmithJudgement) throws(MeshError) -> Mesh?
    /// The part records of §3, one function per kind that has any.
    static func shellText(turn: Int, locked: Bool) -> String
    static func crystalsText(cells: [HexCell], kept: Int, locked: Bool) -> String
}

/// The four exact solids of the scene and their meshes in thousandths of a step (contract §2.2).
enum GeodeLocksmithSceneCrystals {
    /// The solids; `pointed` stands on free rings and in the druse, `block` on locked rings.
    enum Shape: Int, CaseIterable, Sendable {
        case pointedFull, pointedStub, blockFull, blockStub
    }
    /// The exact solid of `shape` with bevel level 0, 1 or 2.
    static func solid(_ shape: Shape, bevelLevel: Int) throws(GeodeLocksmithSceneError) -> ExactPolytope
    /// The solid's mesh, unscaled, from an immutable table built once per process.
    static func mesh(_ shape: Shape, bevelLevel: Int) throws(GeodeLocksmithSceneError) -> Mesh
}
extension GeodeLocksmithSceneCache {
    /// The packed key of a shell, crystals or cut mesh (contract §5).
    static func partKey(row: Int, kind: GeodeLocksmithScenePartKind, ring: Int, turn: Int, mask: Int) -> UInt64
    /// Every part of row `row` in scene order.
    func rowParts(row: Int, setting: GeodeLocksmithState,
                  readout: GeodeLocksmithReadout) throws(GeodeLocksmithSceneError) -> [GeodeLocksmithScenePart]
}
```

### 2.2 Exact solids

Thousandths of a step; x east, y up, z = −north. A half-space keeps a·x + b·y + c·z ≤ d. Start box, then the cuts in
the order given; "six" means the six side normals (a, c) = (26, 15), (0, 30), (−26, 15), (−26, −15), (0, −30),
(26, −15) in this order, and s(k) = normal k + normal k + 1 (cyclic).

| Solid | Start box | Cuts | Rows |
|---|---|---|---|
| pointed, full | (−400, 0, −400) … (400, 700, 400) | sides (a, 0, c) d 7,280; caps (a, 28, c) d 17,360 | all |
| | | + uprights (s.a, 0, s.c) d 13,624; ridges (s.a, 56, s.c) d 33,320 | 0, 1 |
| | | + shoulder (2a, 28, 2c) d 23,940 | 0 |
| pointed, stub | (−400, 0, −400) … (400, 120, 400) | sides d 7,280 | all |
| | | + uprights d 13,624 | 0, 1 |
| | | + top edge (a, 30, c) d 10,480 | 0 |
| block, full | (−190, 0, −190) … (190, 500, 190) | `chamfered(depth: 40)` on row 0, `(depth: 24)` on row 1, none on rows 2, 3 | all |
| block, stub | (−190, 0, −190) … (190, 120, 190) | the same | all |

Checked in exact fractions: every half-space keeps a face, no other face remains (the start box of a pointed solid
keeps only its bottom, and the top of a stub), all are closed.

| Solid | Row 0 v / t (faces) | Row 1 | Rows 2, 3 | Height | Furthest corner from the axis |
|---|---|---|---|---|---|
| pointed, full | 168 / 106 (31) | 132 / 82 (25) | 48 / 22 (13) | 595 on rows 0, 1; 620 on rows 2, 3 | 264.0; 280.156 |
| pointed, stub | 108 / 68 (20) | 72 / 44 (14) | 36 / 20 (8) | 120 | 264.0; 280.156 |
| block, full | 96 / 60 (18) | 96 / 60 (18) | 24 / 12 (6) | 500 | 242.1, 252.3, 268.7 |
| block, stub | 96 / 60 (18) | 96 / 60 (18) | 24 / 12 (6) | 120 | the same |

At most 30 cuts (limit 64), coefficients at most 60, |d| at most 33,320. Shortest edge 9.06 (stub, row 0).

`GeodeLocksmithSceneCrystals.mesh` reads a `static let` table of `Result` values per (shape, bevel level): twelve
solids once per process. `solid`, `mesh`, `druseMesh` and `crystalsMesh` do not know the ring index, so they throw
`.mesh(part: "<shape>", reason:)`. `rowParts` catches that and throws `.mesh(part: "<kind> <index>", reason:)` with the
same reason. `SceneMeshBuild.closed` takes only a closure that throws `MeshError`; so `rowParts` builds these two meshes
first and hands the finished mesh to `closed`.

### 2.3 Laying a mesh down

`Mesh.framed(origin:x:y:z:scale:)` in one call per crystal, scale 0.001:

- turn t: x = `HexLayout.direction(t)` (a unit vector), y = (0, 1, 0), z = (−x.z, 0, x.x). This is
  right-handed, and the length error is at most 1.2e-16 against the 1e-9 the function allows. No sine or cosine.
- A **block** is laid down with t = its ring's turn, so it turns with the ring. A **pointed** crystal always uses
  t = 0: a sixth-turn maps it onto itself, and equal vertices are then equal bits.
- origin = `cellCentre(placed cell)` with y = 0.005. The place always comes from the cell the kernel returns.

### 2.4 The cut

With D(k) = `HexLayout.direction(k)`: unit normal u = (D(n) + D(n + 5)) / √3, along v = D(n + 1),
signed distance p = (offset + ½) · √3 / 2, half length h = R + ¾ − |p| / √3. Middle = p · u; end middles =
p · u ± h · v. Kept side = −u. (u agrees with the angle −30° + 60° · n to 2.5e-16.)

### 2.5 Parts, pieces and merge order

A = R + ½. "Ring a … b" is `Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)` with six equal
heights, share 0.97, first spoke 0 and 1 step. Its corners lie at 0°, 60°, … (less 0.9° each side); `around` is the
centre of the **bottom** plane. A prism is `Mesh.flatPrism(outline:depth:centre:)`; its `centre` is the middle of the
height. Outlines are `MeshOutline.polar(radii:samples:from:)` with 1 sample.

| Part | Pieces in merge order | v / t each |
|---|---|---|
| geode | floor: prism, 6 radii A + 0.20, y −0.16 … −0.10 | 36 / 20 |
| | core: prism, 6 radii 0.44, y −0.08 … 0.02 | 36 / 20 |
| | rim: ring A + 0.05 … A + 0.45, y −0.16 … 0.10 | 144 / 72 |
| | crust: ring A + 0.50 … A + 0.95, y −0.40 … −0.06 | 144 / 72 |
| druse | side j = 0 … 5, then m = 0 ..< M = count ÷ 6: pointed full solid of bevel level 0 | 48 / 22 |
| seats | per target cell, target order: ring 0.32 … 0.44, y 0.005 … 0.05 | 144 / 72 |
| shell i | band: ring i + 0.545 … i + 1.455, y −0.08 … 0 | 144 / 72 |
| | stud: ball r 0.085 at y 0.09 (4, 3, 3, 3 segments), or cube 0.14, bevel 0.02, 1 segment at y 0.075 | 65 / 112 on row 0, 37 / 60 on rows 1 … 3; or 92 / 108 |
| crystals i | per placed cell, the kernel's order in the ring | §2.2 |
| cut | ridge: prism −0.025 … 0.025 along u, −(h − 0.20) … h − 0.20 along v, y 0.01 … 0.16 | 24 / 12 |
| | end at +v, then at −v: triangle 0.26, tip to −u, y 0.105 … 0.19 | 18 / 8 |
| verdict | `solved`: `glyphShape(0, circumradius: 0.34)` | 72 / 44 |
| | `missing`: `glyphShape(1, circumradius: 0.36)` | 18 / 8 |
| | `excess`: polar radii (0.38, 0.22) · 6 from 0; all y 0.025 … 0.085 | 72 / 44 |
| fault | `missing`: `glyphShape(1, circumradius: 0.24)`, y 0.135 … 0.185 | 18 / 8 |
| | `excess`: polar radii (0.45, 0.30) · 6 from 0, y 0.005 … 0.06 | 72 / 44 |

- Druse crystal (j, m): f = (m + ½) / M · 0.92 + 0.04; place = r · ((1 − f) · D(j) + f · D(j + 1)) with r = A + 0.725
  + 0.09 for odd m and − 0.09 for even m; y = −0.06; scale 0.30, 0.22, 0.26 for (m + j) mod 3 = 0, 1, 2, times 0.001;
  t = 0.
- Stud of ring index i with turn t: ground place (i + ⅔) · D(t) + ⅔ · D(t + 1), through
  `Mesh.beads(at:shapes:)` with one bead.
- Ridge outline in (u, v), counter-clockwise seen from above: (−, −), (+, −), (+, +), (−, +). The end triangle's
  `from` is (2n + 5) · π / 6, the angle of −u.
- **The two stars must not use `MeshOutline.star`.** Its first tip points north, so a tip would come within 0.008 of
  the ridge instead of 0.018. `polar` from 0 puts the tips at the cell's corners.
- A piece's first vertex is the sum of the counts before it, so records and row tell every range (FR-009).
- No two pieces of a part share a position (3,528 different parts of the model).

## 3. Records and digests

| Kind | Records | Example |
|---|---|---|
| geode, druse | `<R>` | `2` |
| seats | target cells (`HexCell.text`) joined by `;` | `2.-1;-2.0` |
| shell | turn, then `l` when locked | `4`, `3l` |
| crystals | per placed cell its text and `+` (kept) or `-`, joined by `;`, then `l` when locked | `-1.0+;-1.1-l` |
| cut | `<normal>/<offset>` | `2/1` |
| verdict | `solved`, `missing` or `excess` | |
| fault | `physicalJudge(…).canonicalText` | `missing:1.0` |

Records text: `<kind> <index> <records>\n` per part, `readout <readoutHash>\n`, `judgement <judge(…).canonicalText>\n`.
Scene text: `gl-scene 1\n<tier> <detailTier>\n`, `<kind> <index> <mesh digest> <records>\n` per part, the same two
closing lines. The verdict is `readout.judgement` (always physical); only the judgement line can say `impossible`.

Predicted: `r03-g25-fx-small` at `43/2/1` has records digest
`cb7c26555619851ac32972a18034259d7d81b942fadcc72b9e1201365aae11a4`; the 200 curriculum texts joined (level order, start
then target) have `81412dcf96f5a3323b0c1d377e50b91162dbc9d22896534daf8ab4ea91bcbcf6`.

## 4. Fail-closed order

1. `tier`: outside 0 … 3 → `.tier(tier)`.
2. `rings`: `setting.turns.count ≠ level.rings`.
3. `turn <i>`: the first ring index whose turn is outside 0 … 5.
4. `normal`: outside 0 … 5.
5. `offset`: outside −R … R.
6. `locked <i>`: the first locked ring, ascending, whose turn is not the stored one.
7. While building a row: `.mesh(part:reason:)`.
8. After row 3: `.budget(tier: <requested>, vertices: <of row 3>)`.

2 … 6 are the conditions of `GeodeLocksmithPuzzle.isBoard` in its order. Nothing is built before 1 … 6 passed. Whether
a setting is a board is asserted against `isBoard` over 550 settings: 382 boards, 30 `rings`, 68 `turn`, 30 `normal`,
30 `offset`, 10 `locked`. The 15 levels are the ten fixtures and the five pinned levels. Per level: the start; the start
without its last turn; the start with one more turn 0; for each ring every turn −1 … 6; every normal −1 … 6; every
offset −R − 1 … R + 1, all else as at the start. That is 34 settings for R = 2 (11 levels) and 44 for R = 3 (4 levels);
repetitions of the start are counted. `tier` is tested apart, with −1 and 4 (`refusalOrder`).

## 5. Cache

- Per row: geode, druse and seats once (`levelBuilds` counts rows, 0 … 4).
- Keyed in one `MeshCache(maxEntries: 256)`, default 32 MiB:
  `key = ((((row · 3 + k) · 3 + ring) · 6 + turn) << 18) | mask`.
  - shell: k 0, mask 0. crystals: k 1, bit j of the mask = placed cell j of the ring is kept (at most 18).
  - cut: k 2, **row 0**, ring 0, turn = normal, mask = offset + R. The cut has no detail, so all rows share it.
  - The key is exact: no hash, no intern table. The lock is a fact of the level and is not in it.
- The byte limit cannot act first: the largest keyed part (18 pointed crystals on row 0, 3,024 vertices and 1,908
  triangles) has 119,664 bytes as `Mesh.byteSize` counts them, and 256 of those are 30.6 of 33.6 million.
- Verdict and fault are built per snapshot (at most 144 vertices).
- `MeshCache.mesh(for:build:)` rethrows untyped: catch plainly and cast to `GeodeLocksmithSceneError`.
- Every built part passes `SceneMeshBuild.closed` (druse and crystals as a finished mesh, §2.2). Rows go through
  `SceneRowPlan.firstFitting(from:rowCount:…)`, 4 rows.
- The bounding sphere is `MeshBounds.sphere(enclosing: [geode])`: centre (0, −0.15, 0), radius 3.459046 (R = 2) or
  4.457017 (R = 3).

Predicted over the 100 witnesses (466 settings): 1,408 keys on one row, at most 24 per level (gl-093). On all four rows
4,819 and at most 84, so nothing is evicted.

## 6. Shared pieces taken from R03-G24-04

All six are lifted by that gate before this one places anything; the names are those of its `contracts/lift.md`. No
copy and no fallback exists here.

| Piece | Name (its contract section) | Use here |
|---|---|---|
| stamped assembly | `CurriculumBandAssembly.assemble(…, stamped:)` (L1) | forwarded there, checked by `host-core` |
| facet and cell images | `HexSymmetry.facetIndex(_:)`, `images(of:shift:)` (L2) | the same |
| place check | `CurriculumDocument.standsInPlace(bands:perBand:idPrefix:place:)` (L3) | the same |
| fewest-left repair | `CurriculumRepair.locked(_:maxRounds:mostLocked:probe:variables:)` (L4) | the same |
| layout | `HexLayout.point(_:origin:)`, `direction(_:)`, `rowStep` (L5) | `cellCentre`, frames, cut, stud and druse places |
| raster | `ProjectedCoverage.nearest(_:viewProjection:size:)` (L6), debug and automation builds only | `readabilityFloors`, `everyKindIsSeen` |

`nearest` returns per pixel, row by row from the top, the index of the nearest mesh and of its triangle, −1 where
nothing is; the first mesh, then the first triangle, wins a tie. The scene target does not call it.

## 7. Tests

| Suite | Tests |
|---|---|
| `GeodeLocksmithSceneTests` | `fixturesMatchTheKernel` (ten fingerprints, three readouts), `modelReproducesTheCommittedFacts`, `solidsKeepEveryFace` (§2.2), `piecesMatchTheTable`, `placementFollowsTheLayout` (every crystal within 0.2802 of its cell; seat, fault, stud and cut places; block frames; `cellCentre`, `cutEnds`; camera of yaw 0 and pitch 1.1 with the shared target, distance and field of view), `curriculumMatchesTheModel` (800 scenes: parts, counts, records, closed, budget, falling rows, ring and cut poses equal to the setting, one sphere per R with every vertex inside it to 1e-9), `standingCrystalsAreTheKey` (records and mesh heights), `recordsDigestOfTheCurriculum`, `stepsChangeOnlyTheirParts` (366 edits), `replayTwice` (23 settings), `cacheEqualsFreshAndCounts`, `evictionRebuildsEqual` (part limit 2), `stepDownAndRefusal`, `refusalOrder`, `refusalPopulation`, `gapsAtEveryCut` (72 cuts: 30 for R = 2, 42 for R = 3), `endsStayOnTheRim`, `denseGeode` (36 cells), `counterexamples`, `impossibleLevelsStayPhysical`, `compilingLeavesThePlayStateAlone`, `readabilityFloors`, `pinnedDigestsMatch`, `probeCompileTimeOfTheLargestLevel` |
| `GeodeLocksmithScenePinSetTests` | `noDigestIsRecord` |
| `GeodeLocksmithSceneProbeTests` | serialized: `piecesAndRulesBound` (phase 1: prints lines 1 … 8 from the shared builders; phase 2: builds them again through the seams of §2.1 and prints only a difference, as `PROBE error …`), `probeLines` (phase 2: prints all 341 once, in order) |
| `GeodeLocksmithStillTests` (iOS) | `stillsMatchTheCPUCoverage`, `everyKindIsSeen`, `releaseAndRebuild`, `failureDrawsNothingPartial` |

- **Counts cannot tell every shape.** A full and a stub block have equal counts (96 / 60 or 24 / 12), and so have the
  disc and the excess star (72 / 44). Each is therefore read from the mesh, by the vertex ranges of §2.5:
  - `standingCrystalsAreTheKey`, 200 settings on rows 0 and 3: crystal j of a crystals part has its highest vertex at
    0.6 (pointed, row 0), 0.625 (pointed, row 3) or 0.505 (block) when the kernel's key holds its cell, and at 0.125
    when not, to 1e-9. The 200 settings hold 97 full and 103 stub blocks.
  - `placementFollowsTheLayout`: the vertices of a block, measured from its cell along the axes of its ring's turn, stay
    within 0.19 + 1e-9 (in the frame of another turn, other than the opposite one, they reach at least 0.239); the
    middle of seat k is target cell k; the middle of the fault mark is the cell that `physicalJudge` names; the
    verdict's furthest vertex from the axis is 0.34 (disc), 0.36 (triangle) or 0.38 (star), to 1e-9.
- `everyKindIsSeen`: for each kind that the still has, the CPU count of pixels in front is above 0 and at least half of
  them differ. Without the first condition a hidden kind would pass with 0 of 0. The model's least counts are 140
  (verdict) and 66 (fault, in the two starts only).
- `stepDownAndRefusal`: gl-088 target, tier 0, vertex budgets 9,000 → row 1 (8,499), 7,000 → row 2 (6,099), 5,000 →
  row 3 (4,947), 4,800 → `.budget(tier: 0, vertices: 4947)`.
- `stepsChangeOnlyTheirParts`, changed parts over the 366 edits: shell 195, crystals 467, cut 171, verdict 104, fault
  159; geode, druse, seats 0. It also names the two settings with an empty key, gl-060 at `13/5/-2` (`missing:-2.1`) and
  gl-086 at `334/2/-3` (`missing:2.-3`): every crystal is a stub.
- `denseGeode`: R = 3, 36 pointed crystals, 36 targets, no lock.
  - `000/2/0`: 21 stand, 15 are stubs; 12 parts; 16,023 / 8,730 on row 0, 8,883 / 4,506 on row 3; `missing:-3.1`.
  - `000/0/3`: all stand; 11 parts; 16,959 / 9,328 and 9,099 / 4,564; `solved`.
  - `100/2/0`: ring 1 looks alike after its turn. Crystal records and meshes equal those of `000/2/0`; the stud moved.
  - `000/2/0` and `000/0/3` on rows 0 and 3, meshes and counting as in `readabilityFloors`: every standing crystal, stub
    and seat keeps its floor (model: at least 122, 64 and 73 px).
- `gapsAtEveryCut` bounds (seen from above, model value less 0.001): ridge to seat 0.022, excess star 0.017, stud
  0.030, core marks 0.047, end triangles 0.029, crystal 0.147; end triangle to seat 0.004, excess star on a kept cell
  0.128, crystal 0.140, stud 0.186; seat to stud 0.104; seat to seat 0.119; crystal to its seat 0.019;
  fault triangle to the ridge 0.167, to an end triangle 0.193; end triangle to the core marks 1.785 (model 1.786). The
  probe's `gaps` line keeps its seven values; the others are asserted only.
- Test-side names: `GeodeLocksmithSceneFixtures`, `GeodeLocksmithSceneModel` (written from §2 … §4 without calling the
  scene target); pins in `GeodeLocksmithSceneTests.pinnedDigests`, "RECORD" until two runs agree.

`readabilityFloors`: per level, start and target, rows 0 and 3, `ProjectedCoverage.nearest` at 256 × 256 over these
meshes: the rim alone, seats, shells, crystals, cut, verdict and fault. The rim is cut out of the merged geode part by
its range (vertices 72 ..< 216, triangles 40 ..< 112). Floor, core plate, crust and druse are not passed: they hide
nothing. The triangle index gives the piece by the counts of §2.5; count the pixels per piece, each end triangle on its
own. Floors: plan §Readability. `everyKindIsSeen` passes the whole parts, because it counts per kind.

## 8. Promised probe lines

341 lines, SHA-256 `96efc4e1da316a42c74463b5b9163137d551c46a6598ad89b73f4f55b387487d` (each line with its newline), in
`probe.txt` of the model. In this order:

| Lines | Format |
|---|---|
| 4 | `PROBE piece row=<k> <name>=<v>/<t> …`: pointed-full, pointed-stub, block-full, block-stub, ball, cube, druse, floor, core, rim, crust, seat, band, ridge, end, disc, triangle, star |
| 4 | `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=12 largest=5184` |
| 211 | `PROBE scene <id> <start\|target\|solution> parts=<n> v=<4> t=<4> records=<16 hex> judgement=<text>`: 200, ten fixtures at their starts, fx-small's solution |
| 4, 4, 4 | `rows_sum row=<k> vertices= triangles=`; `largest row=<k> <id> <which> vertices=`; `least …`; first in order on a tie |
| 1, 1 | `bounds r2= r3= centre=`; `gaps ridge-seat= ridge-star= ridge-stud= ridge-core= ridge-end= seat-stud= seat-seat=` |
| 101 | `cache_keys <id> <n>`, then `cache_keys total 1408` (one row) |
| 3 | `counterexample cx1 …`, `cx2 …`, `cx3 …` |
| 1 each | `steps`, `memory`, `records_digest`, `counts_digest` |

`memory` is the sum of `Mesh.byteSize` over the rules-bound parts: `row0=659904 row3=355776`. `counts_digest` is over
`<id> <start|target> <v>/<t> <v>/<t> <v>/<t> <v>/<t>\n` per scene:
`24b8cccecc1706bc628bd42e9aa5548fc378fc42baa3a097590a0dc5d4891ca0`. Outside the 341: `PROBE scene-digest <id> <hex>`,
`PROBE compile-ms`, `PROBE readability …`, `PROBE still …`, `PROBE still-coverage …`, `PROBE still-kind …`.
