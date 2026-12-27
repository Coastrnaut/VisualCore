# Contract: SnowflakeFoundryScene and SnowflakeFoundryExperience (R03-G24-04)

Status: planned (2026-12-27), nothing installed. Every public name below is (new). Figures are the independent model's;
the Swift probe is the evidence. The shared names of [lift.md](lift.md) are used here and exist before this code does.

## 1. Public API of `SnowflakeFoundryScene` (target `SnowflakeFoundry/Scene`)

Every public line carries `///` docs with range, cost and determinism; here only what a caller must know. The
initializers of part, ice and snapshot stay internal, so only the compiler makes them.

```swift
public enum SnowflakeFoundryScenePartKind: String, Sendable, CaseIterable {   // raw values: record and digest words
    case mould, rim, studs, target, seeds, console, dial, clock, arms, ice, verdict   // scene order: allCases
}
public enum SnowflakeFoundrySceneColorRole: Sendable, Equatable, CaseIterable {
    case mould, rim, studs, target, seeds, console, dial, clock, arms, ice, verdict
}
public struct SnowflakeFoundryScenePart: Sendable, Equatable {
    public let kind: SnowflakeFoundryScenePartKind
    public let index: Int                       // the dial 0 ... 5, else 0
    public let mesh: Mesh                       // closed, world space
    public let records: String                  // section 3, without kind and index
    public let role: SnowflakeFoundrySceneColorRole
}
public struct SnowflakeFoundrySceneIce: Sendable, Equatable {
    public let cell: SnowflakeFoundryCell
    public let frozenAt: Int                    // the tick it last froze, 0 ... tick
    public let age: Int                         // tick - frozenAt, 0 ... 8
}
public struct SnowflakeFoundrySceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let ballSegments: Int
    public let rodSegments: Int
    public let armPoints: Int                   // 12 or 4
    public let shoulderedSpires: Bool
    public static let table: [SnowflakeFoundrySceneDetail]   // rows 0 ... 3 (C7)
}
public enum SnowflakeFoundrySceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    case tier(Int), tick(Int), rule(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)     // SceneMeshFailure's requirement (SceneMeshBuild.swift)
    public var reasonCode: String { get }       // "r3-g24.scene"
}
public struct SnowflakeFoundrySceneSnapshot: Sendable, Equatable {
    public let fingerprint: String              // the level's
    public let rule: SnowflakeFoundryRule
    public let tick: Int
    public let tier: Int
    public let detailTier: Int                  // the row used, tier ... 3
    public let parts: [SnowflakeFoundryScenePart]
    public let ice: [SnowflakeFoundrySceneIce]  // row-major, equal to frames[tick]
    public let verdict: String?                 // physicalJudge's text at the last tick, else nil
    public let readout: String                  // SnowflakeFoundryMould.readoutHash(level, rule)
    public let judgement: String                // SnowflakeFoundryMould.judge(level, rule).canonicalText
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    public var recordsText: String { get }
    public var recordsDigest: String { get }
    public var digest: String { get }           // one build configuration only
}
public enum SnowflakeFoundrySceneCompiler {
    public static let cameraYaw: Double         // 0
    public static let cameraPitch: Double       // 1.0
    /// The middle of `cell` on the mould's floor (y 0.20). Total: a cell outside the mould is placed the same way.
    public static func cellPoint(_ level: SnowflakeFoundryLevel, _ cell: SnowflakeFoundryCell) -> Vec3
    /// The middle of dial `dial` on the console (y 0.20); an index outside 0 ... 5 is clamped.
    public static func dialPoint(_ level: SnowflakeFoundryLevel, _ dial: Int) -> Vec3
    /// P, the distance of neighbouring dial columns; the rows are 1.1 P apart.
    public static func dialPitch(_ level: SnowflakeFoundryLevel) -> Double
    public static func compile(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule, tick: Int, tier: Int)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot
    /// `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot's sphere with this game's yaw and pitch.
    public static func camera(_ snapshot: SnowflakeFoundrySceneSnapshot, aspect: Double = 1) -> OrbitCamera
}
public final class SnowflakeFoundrySceneCache {
    public private(set) var levelBuilds: Int    // at most one per row
    public var partBuilds: Int { get }          // dial, clock, arms and ice builds: the part cache's misses
    public convenience init(level: SnowflakeFoundryLevel)
    public func snapshot(rule: SnowflakeFoundryRule, tick: Int, tier: Int)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot
}
public struct SnowflakeFoundryScenePartKey: Hashable, Sendable {
    public let kind: SnowflakeFoundryScenePartKind
    public let index: Int
    public init(kind: SnowflakeFoundryScenePartKind, index: Int)
}
```

**Count.** `check_public_api.py` counts equal lines of one folder once. Its own `scan` of this block gives 54
declarations; section 6 adds 11. Snowflake Foundry goes from 205 to **270**.

## 2. Internal seams (frozen names; `@testable import`)

```swift
/// The places of one level: the shared layout with this level's origin, the outline's corners and the dials.
struct SnowflakeFoundrySceneLayout: Sendable, Equatable {
    /// The origin for HexLayout.point: (-cx, 0, cr * rowStep), (cx, cr) the middle of the outline's box. Each shape
    /// adds its own height.
    let origin: Vec3
    let pitch: Double           // P = max(1.2, 0.24 * longer side of that box)
    let consoleNorth: Double    // the outline's southern edge + 0.30
    init(level: SnowflakeFoundryLevel)
    /// The axial place of corner i, between facets i - 1 and i, at offset d + `offset`; exact for multiples of 1/8.
    static func corner(_ bounds: [Int], _ index: Int, offset: Double) -> (q: Double, r: Double)
    /// d(i-1) + d(i+1) - d(i), the rim record of facet i: cells along the facet minus one.
    static func facetSteps(_ bounds: [Int]) -> [Int]
}
extension SnowflakeFoundrySceneCompiler {
    static func compile(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot
    /// nil exactly where `SnowflakeFoundryPuzzle.isBoard` holds; else "dials", "dial <i>" or "locked <i>".
    static func boardReason(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> String?
    /// The rule in base three, dial 0 the highest digit: 0 ... 728 for a board.
    static func ruleNumber(_ rule: SnowflakeFoundryRule) -> Int
    /// Per cell of `frames[tick]` the tick since which it has been ice without a break.
    static func iceAges(_ frames: [[SnowflakeFoundryCell]], tick: Int) -> [SnowflakeFoundrySceneIce]
    #if DEBUG || VISUALCORE_AUTOMATION
    /// The 14 pieces of a detail row, in the probe's order and with its names.
    static func pieceMeshes(row: Int) throws(SnowflakeFoundrySceneError) -> [(name: String, mesh: Mesh)]
    /// The 16 parts of the rules bound.
    static func rulesBoundParts(row: Int) throws(SnowflakeFoundrySceneError) -> [SnowflakeFoundryScenePart]
    #endif
}
// In the class body of the cache (an extension cannot hold a designated initializer):
//   init(level: SnowflakeFoundryLevel, partCap: Int)          the public init passes 256
//   func snapshot(rule:tick:tier:budget:) throws(...)         the step-down and refusal seam
//   static func partKey(row: Int, kind: SnowflakeFoundryScenePartKind, index: Int, code: Int) -> UInt64
```

`compile` makes a fresh cache and asks it for the snapshot, as Aurora Geode's does, so there is one path.

## 3. Shapes, merge order and vertex counts

P is the dial pitch; "row" columns are vertices per detail row 0 / 1 / 2 / 3. Shapes are merged in the order given, with
`Mesh.merged`, which throws. `Mesh.mergedOrFirst` is never used: it drops shapes when a merge is refused.

| Part | Shapes in merge order | Vertices per shape |
|---|---|---|
| `mould` 0 | slab on the six corners at offset 1, y 0 … 0.20 | 36 |
| `rim` 0 | bar i on facet i: (rim record + 0.635) × 0.24 × 0.10, bevel 0.02, centre y 0.32 on the line at offset 7/8 | 380 / 212 / 212 / 92 |
| `studs` 0 | sphere 0.07 at y 0.20, 2 segments, per non-target cell, row-major | 17 |
| `target` 0 | hexagon 0.54, y 0.20 … 0.32, per target cell, row-major | 36 |
| `seeds` 0 | star of 6 tips, 0.46 and 0.27, y 0.32 … 0.35, per seed, row-major | 72 |
| `console` 0 | rectangle 3 P × 2.4 P, y 0 … 0.20, south of `consoleNorth` | 24 |
| `dial` i | tiles 0 … 5 in the order of `HexCell.directions` (hexagon 0.13 P at 0.27 P; the first i + 1 are 0.20 P tall, the others 0.04 P); the middle; the mark | 6 × 36; middle 72 / spire / 288; mark: ball or bar |
| `clock` 0 | pip 0 … T − 1 from west to east: hexagon 0.10 P, P ÷ 3 apart, 0.24 P tall below `tick`, else 0.05 P | 36 |
| `arms` 0 | per ice cell, row-major, per direction j = 0, 1, 2 with ice there: outline turned by j · 60°, middle between both cells, y 0.36 … 0.44 | 72 / 72 / 24 / 24 |
| `ice` 0 | spire 0.22, y 0.20 … 0.62 + 0.06 · age, per ice cell, row-major | 108 / 108 / 72 / 72 |
| `verdict` 0 `solved` | ball 0.12 on corner 0 … 5, then rod 0.03 from corner i to i + 1, its axis 0.05 short of both corners; all at y 0.56, offset 7/8 | ball 145 / 101 / 65 / 37; rod 44 / 44 / 22 / 22 |
| `verdict` 0 `missing` | cup 0.44 … 0.54, y 0.32 … 0.60, 6 segments, flat normals | 144 |
| `verdict` 0 `excess` | fence 0.34 … 0.46, y 0.20 … 0.32, 4 segments, flat normals | 96 |

- **Dial**: middle at (k mod 3 − 1) P east, `consoleNorth` + 0.65 P + 1.1 P · (k div 3) south, k = dial index. Inert: a
  12-corner disc 0.10 P, 0.05 P high. Freeze: the row's spire, radius 0.12 P, height 0.46 P. Thaw: band 0.06 P … 0.12 P,
  0.10 P high, 12 segments, flat normals. Mark 0.50 P south: ball 0.07 P (free) or bar 0.60 P × 0.14 P × 0.14 P with
  bevel 0.02 (locked), centre 0.07 P above the console; balls as in the solved frame.
- **Clock**: row at `consoleNorth` + 0.15 P, centred.
- **Spire profile** (radius r, foot y, height h), revolved in 6 segments, flat normals: (0, y), (0.86 r, y),
  (r, y + 0.30 h), (0.60 r, y + 0.72 h), (0, y + h). The plain spire leaves the fourth point out.
- **Arm outline**: `MeshOutline.polar` with samples 1 and `from` j · π ÷ 3; 12 points: 0.26, 0.09, 0.15, 0.09, 0.15,
  0.09, twice; 4 points: 0.26, 0.15, twice.
- **Bar axes**: x = `HexLayout.direction(i + 1)` (facet i runs along that direction), y = up, z = x × y = outward.
- Hexagons use `MeshOutline.polar` with `from` π ÷ 6, so their corners point north and south like the lattice cells.

## 4. Records (integers and letters; spec C9)

```text
mould 0 <d0>,...,<d5>
rim 0 <s0>,...,<s5>                      (facetSteps)
studs 0 <n>                              (part absent when n is 0)
target 0 <q.r>,...
seeds 0 <q.r>,...
console 0 6
dial <i> <value>[l]
clock 0 <tick>/<T>
arms 0 <q.r>/<j>,...                     (part absent when no two ice cells touch)
ice 0 <q.r>:<frozenAt>,...
verdict 0 solved | missing:<q.r> | excess:<q.r>     (last tick only)
readout <readoutHash>
judgement <judge text>                   (impossible on a certified-impossible level)
```

`recordsText` ends with one LF; `recordsDigest` is its SHA-256. `digest` is the SHA-256 of "sf-scene 1\n<tier>
<detailTier>\n", per part "<kind> <index> <mesh digest> <records>\n", then the two closing lines. Joined records, one
text after another in curriculum order, start before target, ticks ascending:

- 200 scenes at the last tick: `270a534a7f0023e654826fd61534d66a550fb341d7f3806ff48092c76832b621`
- 1,004 scenes at every tick: `af8afd9b278d446229acba2be7a710458742074f37ee3092c23d03a68ad5e02a`

## 5. Fail-closed order and cache

`tier` → `tick` → `rule` ("dials"; per dial i "dial <i>"; per locked dial "locked <i>") → budget lookup (a missing
family budget is `.tier`) → one `SnowflakeFoundryMould.readout`, which every part and record uses; `readoutHash` and
`judge` give the closing lines → rows from the tier's own row down (`SceneRowPlan.firstFitting`), `.budget` with the
last row's vertices when none fits → `.mesh` for a builder error or an open part (`SceneMeshBuild.closed`). A call
refused for its tier, tick or rule builds nothing and leaves both build counters as they were; before `.budget` the rows
tried have been built. `MeshCache.mesh(for:build:)` is `rethrows` and loses
the error type: the cache uses a plain `catch`, passes a `SnowflakeFoundrySceneError` on unchanged and turns anything
else into `.mesh(part:reason:)`, as Aurora Geode's does. No `catch let … as` stands on a typed-throws call.

`MeshCache(maxEntries: 256)` at the shared default of 32 MiB, one cache per level, packed exact key:

```text
key = ((row * 4 + kind) * 8 + index) * 8192 + code
kind 0 dial:  code = value (0 ... 2)       kind 1 clock: code = tick (0 ... 8)
kind 2 arms, 3 ice: code = ruleNumber * 9 + tick       (at most 6,560)
```

The row is in every key, so a clock is built once per row although it looks the same. Lock, places and T are the
level's. Mould, rim, studs, target, seeds and console are kept per row (`levelBuilds`). The verdict is built per
snapshot. Absent arms are never looked up. Expected keys with every tick on one row: 5,335 in all, at most 132 for one
level (sf-100); at the last ticks only, at most 26. By bytes (`MeshCache.byteSize`: 32 per vertex, 12 per triangle) a
full replay on one row needs at most 19.0 MiB (sf-085), so nothing is evicted there. On all four rows it needs up to 528
entries (sf-100) and 55.8 MiB (sf-085). An evicted part is built again and must be equal.

## 6. Experience (`SnowflakeFoundry/Experience`, iOS)

`SnowflakeFoundryGeometryDrawing.swift`, `#if os(iOS)`, `@MainActor`, over
`PartMeshDrawing<SnowflakeFoundryScenePartKey>`, in the shape of `AuroraGeodeGeometryDrawing`:

```swift
public final class SnowflakeFoundryGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public init(snapshot: SnowflakeFoundrySceneSnapshot)
    public func update(_ snapshot: SnowflakeFoundrySceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: SnowflakeFoundrySceneColorRole) -> Vec4   // spec, GL-still acceptance
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

Internal: `partBuilds: Int`; under `#if DEBUG || VISUALCORE_AUTOMATION` `failSetupForTesting: Bool`,
`failAfterBuildsForTesting: Int?` and `hiddenKindForTesting: SnowflakeFoundryScenePartKind?`. The last one leaves the
parts of one kind out of the hand-over to `PartMeshDrawing`; the omission test needs it.

## 7. Tests

`SnowflakeFoundrySceneTests` (target and suite), 40 tests:

| Test | Proves |
|---|---|
| `everyCurriculumLevelCompiles`, `everyTickCompilesOnTierThree` | 800 and 1,004 scenes: parts, order, vertices, triangles equal the model |
| `everyPartIsClosed` | no scene is refused, so every part passed the compiler's own validation; a sample again |
| `everySceneFitsItsTier`, `rowsShrink`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier` | FR-008, SC-002 |
| `stepDownSeam` | sf-087 target, tier 0, budgets 23,600 / 22,000 / 14,000 / 12,500 use rows 0 / 1 / 2 / 3; 12,329 is refused with `budget(tier: 0, vertices: 12330)` |
| `outlineIsTheFacets`, `cellShapesStayInsideTheWalls`, `shapesKeepTheirGaps` | C1; six sides on the shortest mould; gaps of data-model.md; no position shared by two shapes of a part, the solved frame included |
| `levelPartsShowTheLevel`, `dialsShowCountValueAndLock`, `clockShowsTheTick` | FR-003, FR-004 |
| `spiresStandOnTheFrame`, `spireHeightIsTheAge`, `armsJoinTheNeighbours`, `starStandsUnderASpire` | FR-005 against the test-side growth |
| `verdictOnlyAtTheLastTick`, `verdictFollowsThePhysicalJudge` | C5, Q4; all 98 cups, 2 fences, 100 frames |
| `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `recordsDigestOfEveryTick`, `countsDigests` | FR-006, SC-004 |
| `readoutIsTheKernels`, `impossibleLevelStaysPhysical` | closing lines; cx-symmetry: verdict `excess:0.-2`, judgement `impossible` |
| `refusals`, `refusalPopulation` | order and codes; 3,720 rules of the five still levels: 531 boards, 3,114 `locked`, 60 `dial`, 15 `dials` |
| `cacheEqualsCompile`, `witnessEditsChangeOnlyTheirParts`, `cacheEvictsAndRebuildsEqual` | FR-010; 310 edits; `partCap` 2 |
| `replayGivesOneScenePerRuleAndTick`, `playStateIsUnchanged`, `varietyIsNotRead` | FR-011, FR-001 |
| `cameraIsSteepAndShared`, `pointsAreTheMarks` | FR-007; `cellPoint` and `dialPoint` against the meshes |
| `shapesStayVisible` | floors below, through `ProjectedCoverage.nearest` |
| `counterexamples` | the three cases with the wrong scene built test-side and shown to differ |
| `fixturesAreR03G2401s`, `digestsArePinned` | fingerprints; five digests, debug only, "RECORD" first |

Corrected at analyze, 2026-12-27 (A3, A4, A6):

- **Record order.** `levelPartsShowTheLevel`, `dialsShowCountValueAndLock`, `clockShowsTheTick`, `spiresStandOnTheFrame`
  and `armsJoinTheNeighbours` read shape n of a part as its vertex run n, by the counts of section 3. They compare the
  place of that run with entry n of the part's record; studs, dials (tiles 0 … 5, middle, mark) and pips, whose records
  name no cell, with the order of section 3. A scene with the right shapes in another order fails.
- **`varietyIsNotRead`.** Palette and variety are fields of the curriculum entry, and `compile` gets the level alone, so
  two entries that differ only there give equal snapshots by construction. The test therefore also builds the levels of
  sf-001 and sf-041 again with another id and budget: parts, ice, `recordsText` and `digest` are equal, only
  `fingerprint` differs.
- **`cacheEqualsCompile`** also checks that `ruleNumber` gives 729 different numbers 0 … 728 for the 729 rules.

Corrected at implementation, 2026-12-27 (CPU time of the suite; `SnowflakeFoundrySceneFixtures.full`):

- **One cache per level.** The witness, every tick of start and target and their last ticks on all tiers go through one
  cache, so each distinct mesh is built and validated once: 10,842 meshes.
- **Short sweep and full sweep.** With `VC_FULL_SWEEP=1` the suite compiles all 800 scenes and every witness at every
  tick. Without it (CI, simulator) it compiles 436 of the 800: all on tiers 0 and 3, and on tiers 1 and 2 only sf-001,
  sf-014, sf-019, sf-021, sf-041, sf-061, sf-081, sf-087 and sf-099. The other 364 lines of the row sums, of
  `counts_digest last` and of the probe then hold the test-side model's numbers. Witnesses run at every tick on 20
  levels (sf-005, sf-010 … sf-100) and at the last tick on the others. This leaves 6,942 distinct meshes.
- **`everyPartIsClosed`** rests on `SceneMeshBuild.closed` and validates a sample again: all parts of the six fixture
  scenes and the locked dials on rows 0 and 3. `rulesBoundFitsEveryTier` does so for the 14 pieces on rows 0 … 3 and
  for the rules bound on rows 0 and 3.
- **`shapesKeepTheirGaps`** measures 26 levels: every fifth from sf-001 to sf-096 and the seven of tier 3 below. Every
  other mesh is compared with the model's places.
- **`cacheEqualsCompile`** compares the cache with a fresh compile at start and target of the same 20 levels.

- `SnowflakeFoundryScenePinSetTests.noDigestIsRecord` (1 test).
- `SnowflakeFoundrySceneProbeTests` (3 tests, serialized): `piecesAndRulesBound`, `probeLines`,
  `probeCompileTimeOfTheLargestLevel` (prints `PROBE compile-ms <value>`, asserts nothing).
  Corrected at tasks, 2026-12-27: it is written in two phases.
  - Phase 1 (row `probe`): the suite holds `piecesAndRulesBound` alone, 1 test. It builds the pieces and the rules bound
    from the shared builders and `HexLayout`, before the scene target exists, and prints lines 1 … 8 below.
  - Phase 2 (row `probe-r2`): 3 tests. `probeLines` prints all 334 lines once; `piecesAndRulesBound` builds its shapes
    again through the seams of section 2 and prints only a difference, as `PROBE error …`.
- `SnowflakeFoundryStillTests` (4 tests, iOS): `stillsMatchTheCPUCoverage` (16 renderers each), `everyKindIsSeen`
  (omission: at least 100 differing pixels per kind, 10 for studs and seeds; clock and arms 60, see below),
  `releaseAndRebuild`, `failureDrawsNothingPartial`.

A pixel differs when any R, G or B byte of the two read-backs differs (same run, same runtime); it is lit by
`StillProbe.isLit`, a byte above 8.

**Omission.** The model counts the pixels that show each kind in the five stills. The least are clock 86 (sf-001 and
sf-021, two ticks), arms 111 (sf-001), ice 177 (sf-001), verdict 210 and rim 312 (sf-081), studs 22 (sf-061), seeds 22
(sf-081). Without the clock at most the pixels that showed it can change, so 100 cannot be met there. 60 for clock
and arms is the lead's ruling (plan R1).

**Visible area** (`shapesStayVisible`): 200 start and target scenes on tier 0, and on tier 3 both rules of sf-047,
sf-058, sf-081, sf-082, sf-083, sf-088 and sf-092, at 256 × 256 under the authored camera. All parts but `mould` and
`console` go to `nearest`; those two lie below everything else and hide nothing. The triangle index gives the shape by
the counts of section 3. Pixels per shape:

| Shape | Least, row 0 | Least, row 3 | Floor |
|---|---|---|---|
| spire | 6 | 6 | 4 |
| plinth under a spire | 12 | 9 | 7 |
| empty plinth | 33 | 33 | 26 |
| seed star | 5 | 5 | 3 |
| arm | 2 | 4 | 1 |
| dial tile, middle, mark | 32, 28, 14 | 34, 28, 10 | 25, 22, 8 |
| clock pip | 33 | 33 | 26 |
| cup | 44 | 44 | 35 |
| fence | 41 | not in these 14 scenes | 32 |
| solved frame | 119 | 109 | 87 |

Corrected at implementation, 2026-12-27: the model drew the frame with square rods and the marks as pointed bodies, and
gave 180 (floor 144) and 11. With the round rods of section 3 it gives 120 for the frame on row 0. The table holds what
the compiled scenes show, for the frame at sf-083's target; its floor is four fifths of 109, like the other floors.

A stud has no floor: at 256 pixels 177 of 3,656 studs on empty cells cover no pixel centre, 143 of them even alone. At
512 × 512 every one has at least 2 pixels and none is more than half hidden.

### Promised probe lines

The model writes them to `probe.txt`: 334 lines, SHA-256
`bb1f7ecf006ded784b57e897a1dd0172962658644513618fa0b07649a8afb07b`, in this order:

| Lines | Format |
|---|---|
| 4 | `PROBE piece row=<k> mould= bar= stud= plinth= star= console= disc= spire= thaw= ball= arm= rod= cup= fence=`, each `<vertices>/<triangles>` |
| 4 | `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=16 largest=<v>` |
| 206 | `PROBE scene <id> <start\|target\|solution> parts=<n> v0..v3=<v,v,v,v> t0..t3=<t,t,t,t> records=<first 16 hex> judgement=<text>`: 200 of the curriculum, then fx-small start and solution, cx-symmetry start, wide start and solution, thaw solution |
| 4, 4, 4 | `PROBE rows_sum row=<k> vertices=<v>`; `PROBE largest row=<k> <id> <start\|target> vertices=<v>`; `PROBE least row=<k> <id> <start\|target> vertices=<v>`; the first in curriculum order on a tie |
| 101 | `PROBE cache_keys <id> all=<n> last=<n>` per level, then `PROBE cache_keys total=<n>` |
| 3 | `PROBE counterexample cx1 sf-022 ice=6 ever=8`; `PROBE counterexample cx2 sf-041 judgement=missing:0.-4 missing=16 excess=8`; `PROBE counterexample cx3 sf-001 target=7 turned=13 outside=6` |
| 4 | `PROBE records_digest last\|all <hex>`, `PROBE counts_digest last\|all <hex>` |

`counts_digest` hashes one line "<id> <start|target> <tick> <row> <parts> <vertices> <triangles>\n" per scene: 800 lines
(last tick, rows 0 … 3) and 1,004 lines (row 3, every tick).

Test-side names shared by the writers: `SnowflakeFoundrySceneFixtures` (fixture literals with fingerprints, shared
walks), `SnowflakeFoundrySceneTruth` (growth, ages, arms, judgement from the rule text) and `SnowflakeFoundrySceneModel`
(layout, shapes, counts and records from the spec).
