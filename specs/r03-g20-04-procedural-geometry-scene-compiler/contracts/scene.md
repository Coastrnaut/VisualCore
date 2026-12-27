# Contract: Time-Lock Labyrinth scene compiler and drawing

Installed API: §3 in `87294cf0d`, §4 in `450442e97`; every declaration below was compared with the source at the
reconcile (2026-12-26). The adopted shared builders are in [beads.md](beads.md).

## 3. Scene API (`TimeLockLabyrinthScene`)

58 public declarations by `check_public_api.py`: 60 public lines are written, and the script counts equal lines of one
target once (`text` and `tier` occur twice) and enum cases not at all. With Core 223 and Experience 11 the count is 292
(223 at T-001, +69; `documented-decls`, 0 undocumented).

```swift
public enum LabyrinthPartKind: String, Sendable, CaseIterable {   // scene order; raw values are the record words
    case ground, route, corridors, door, dial, path, sweep, traveler, sentinel, cursor, verdict
}
public enum LabyrinthColorRole: Sendable, Equatable, CaseIterable {
    case ground, route, corridor, door, dial, path, sweep, traveler, sentinel, cursor, verdict
}
public struct LabyrinthPathRecord: Sendable, Equatable {
    public let indices: [Int]                   // ticks 0 … H
    public let cells: [Int]                     // ticks 0 … H
    public let waited: [Bool]                   // ticks 1 … H
    public var text: String
}
public struct LabyrinthSentinelRecord: Sendable, Equatable {
    public let sentinel: Int
    public let offset: Int
    public let cell: Int
    public var text: String
}
public struct LabyrinthScenePart: Sendable, Equatable {
    public let kind: LabyrinthPartKind
    public let index: Int
    public let role: LabyrinthColorRole
    public let mesh: Mesh
    public let records: String
}
public struct LabyrinthSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let sphereSegments: Int
    public let capsuleSegments: Int
    public let ringSegments: Int
    public let arcSteps: Int
    public let echoSegments: Int
    public static let table: [LabyrinthSceneDetail]
}
public enum TimeLockLabyrinthSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int)
    case tick(Int)
    case patterns(reason: String)               // "gates", "gate <k>", "locked <k>"
    case budget(tier: Int, vertices: Int)       // required by SceneBudgetFailure
    case mesh(part: String, reason: String)     // required by SceneMeshFailure
    public var reasonCode: String               // r3-g20.scene
}
public struct LabyrinthSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String
    public let patterns: LabyrinthPatterns
    public let tick: Int
    public let tier: Int
    public let detailTier: Int
    public let parts: [LabyrinthScenePart]
    public let path: LabyrinthPathRecord
    public let sentinels: [LabyrinthSentinelRecord]
    public let verdict: String?
    public let readout: String
    public let judgement: String
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    public var recordsDigest: String
    public var digest: String
}
public enum TimeLockLabyrinthSceneCompiler {
    public static let timeBase: Double          // 1.60
    public static let tickPitch: Double         // 0.25
    public static func tickY(_ tick: Int) -> Double
    public static func cellCentre(_ level: TimeLockLabyrinthLevel, _ cell: Int, y: Double) -> Vec3
    public static func focusTick(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> Int
    public static func compile(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int,
                               tier: Int) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot
    public static func camera(_ snapshot: LabyrinthSceneSnapshot) -> OrbitCamera
}
public final class LabyrinthSceneCache {
    public convenience init(level: TimeLockLabyrinthLevel)
    public func snapshot(patterns: LabyrinthPatterns, tick: Int,
                         tier: Int) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot
    public var partBuilds: Int { get }
    public private(set) var levelBuilds: Int
}
```

### Internal seams (frozen names; `@testable import`)

```swift
extension TimeLockLabyrinthSceneCompiler {
    /// tier → tick → `boardReason`; nothing is built before it returns.
    static func validate(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int,
                         tier: Int) throws(TimeLockLabyrinthSceneError)
    /// nil exactly where `TimeLockLabyrinthPuzzle.isBoard` holds; else "gates", "gate <k>" or "locked <k>".
    static func boardReason(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> String?
    /// The one compile path; the public `compile` passes the tier's family budget.
    static func compile(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot
    #if DEBUG || VISUALCORE_AUTOMATION
    /// The 14 pieces of §5 in its order (names as the probe prints them).
    static func pieceMeshes(row: Int) throws(TimeLockLabyrinthSceneError) -> [(name: String, mesh: Mesh)]
    /// The 25 parts of the rules bound (spec clarification 4).
    static func rulesBoundParts(row: Int) throws(TimeLockLabyrinthSceneError) -> [LabyrinthScenePart]
    #endif
}
extension LabyrinthSceneCache {   // written in the class body
    init(level: TimeLockLabyrinthLevel, cap: Int)   // the public init passes 256
    func snapshot(patterns: LabyrinthPatterns, tick: Int, tier: Int,
                  budget: FamilyBudget) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot
}
extension LabyrinthSceneSnapshot {
    var recordsText: String { get }
}
```

`pieceMeshes` and `rulesBoundParts` serve tests only, so they are guarded; `compile-time` builds release with
`-DVISUALCORE_AUTOMATION`, so the scene tests compile there too. The others are production code. The part builders are
the compiler's own: no test calls one. Both seams read `boundLevel()` (same guard) and refuse a row outside 0 … 3 with
`.tier(row)`. Further internal members, called by no test: the size constants, the shape and part builders, `records`,
`LabyrinthVerdict`, `LabyrinthSceneRecords`, `LabyrinthLevelMeshes`, `partCapacity` (256) and `closingLines`.

Core access: `readout`, `judge`, `physicalJudge` and `readoutHash` are public; `normalized` is internal to the core, so
the validated patterns are passed as they are. The offset of sentinel j at a tick is the index of its readout cell in
`level.corridor(j)` minus its amplitude; there is no second shuttle walk.

Part geometry (spec clarification 2; all meshes closed, world space, cell centre from `LatticeLayout.cellCentre`).
Tiles, rails, badges, sweeps, sentinels and the path are `Mesh.beads` calls; a flat prism is its `.badge` bead:

| Part | Shapes (row values from the detail table) |
|---|---|
| ground | `LatticeLayout.bed`, margin 0.40, thickness 0.10 (prism of 4) |
| route | per route cell a flat prism y 0.10 … 0.14: entry glyph 3 r 0.36, others glyph 2 r 0.40; exit adds a band 0.42 … 0.48, y 0.10 … 0.16 |
| corridors | per sentinel a rail (2A + 0.60) × 0.12, depth 0.02, and a glyph-j badge r 0.20, depth 0.03, y 0.13 … 0.16 |
| door k | two bevelled posts 0.12 × 0.78 × 0.12 at ±0.36 across, a lintel 0.84 × 0.10 × 0.12 y 0.90 … 1.00, a panel 0.56 × 0.68 × 0.06 when closed in slot tick mod L |
| dial k | `sectorRing` L sectors at (cell, 1.02), inner 0.22, outer 0.40, share 0.8, heights 0.18 open / 0.06 closed; hub `dialMark` at 1.12 r 0.10, cube 0.16 bevel 0.03 (cube when locked) |
| path | `Mesh.beads`, per tick `.cube(edge: 0.16, bevel: 0, segments: bevelSegments)` when it waited into the tick, else `.sphere(radius: 0.10, segments: echoSegments)` |
| sweep j | per tick a glyph-j prism r 0.12, depth 0.05, at the sentinel's cell, y_t |
| traveler | sphere r 0.24 at y 0.40 |
| sentinel j | bevelled cube 0.40, bevel 0.06, at y 0.36; tag glyph j r 0.14, depth 0.03, y 0.57 … 0.60 |
| cursor | capsule r 0.03 at y_tick from X ±(C/2 + 0.30) at Z R/2 + 0.30; per gate a pointer sphere r 0.05 at `SpokeLayout.point(around: door, radius: 0.50, spoke: tick mod L, of: L, y: 1.10)` |
| verdict | escaped: rings band 0.16 … 0.21, ±0.03, around the exit echoes of ticks a … a + hold; caught: a square frame band (4 segments) at the contact cell and tick, halfway for a swap |

## 4. Experience API (`TimeLockLabyrinthExperience`, iOS only; 11 public entries as Pendulum Timeglass's)

```swift
public final class TimeLockLabyrinthGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public init(snapshot: LabyrinthSceneSnapshot)
    public func update(_ snapshot: LabyrinthSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: LabyrinthColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

Colours (linear RGBA): the spec's GL-still table. Drawing through `PartMeshDrawing`; no shader, uniform or attribute
added. Internal, as in `PendulumTimeglassGeometryDrawing`: the key `LabyrinthPartKey: Hashable, Sendable` (`kind`,
`index`) of `PartMeshDrawing<LabyrinthPartKey>` and `partBuilds: Int`, always there; under `#if DEBUG ||
VISUALCORE_AUTOMATION` the seams `failSetupForTesting: Bool` and `failAfterBuildsForTesting: Int?`.

## 5. Probe lines (`TimeLockLabyrinthSceneProbeTests`, never failing; frozen formats)

343 promised lines, each starting with `PROBE `. The model prints them in this order (`probe.py`, output `probe.txt`,
SHA-256 `fb8edeecc8257dc971519f678a7c51af354918adfe4bfb6596e3c9697b4b7d04`); a changed format is a changed contract.

| Lines | Format |
|---|---|
| 4 | `piece row=<k> <name>=<vertices>/<triangles> …`: bed, box, traveler, capsule, ring, frame, dial-3, dial-8, echo-sphere, echo-box, glyph-0 … glyph-3 |
| 4 | `rules_bound row=<k> vertices=<v> triangles=<t> parts=25 largest=<v>` |
| 205 | `scene <id> <start\|target> tick=<t> kinds=<k,…> v0..v3=<v,v,v,v> t0..t3=<t,t,t,t> records=<first 16 hex> judgement=<canonicalText>`: 200 in catalog order (start, then target), then fx-small `start`, fx-small `target` (its solution), cx-swap `start`, cx-after `target` (`001`), wide `start` |
| 4 | `rows_sum row=<k> vertices=<v>`: 1490489, 1086721, 984541, 705261 |
| 4, 4 | `largest row=<k> <id> <start\|target> vertices=<v>` (tl-087 target at rows 0 and 2, tl-098 target at rows 1 and 3), then `least …` in the same form (tl-010 start) |
| 5 | `still_scene <id> parts=<p> vertices=<v> keys=<n> witness-steps=<n>` |
| 3 | `counterexample cx1 readings=7618 differ=1489 first=<id>:<patterns>:t<tick>`; `counterexample cx2 caught=296 swaps=42 first=<id>:<patterns>:<judgement>s`; `counterexample cx3 caught=296 on-exit=77 first=<id>:<patterns>:<judgement>` |
| 101 | `cache_keys <id> <n>` per level, then `cache_keys total 2151` (row 0; every row has the same number) |
| 1 | `steps total=362 dial=362 path=285 verdict=244 traveler=122 door=109 other=0` |
| 1 | `every_tick scenes=2930 largest-row3=7761` |
| 1 | `verdicts parts=186 of=200` |
| 1 | `bounds lowest-y=0.00 highest-y=9.20 radius-min=3.346 radius-max=7.465` (200 focus scenes; `%.2f`, `%.3f`) |
| 1 | `gaps echo=0.05 sweep=0.20 tile=0.4343 entry-tile=0.3572 exit-ring=0.0200 panel=0.02 lintel=0.02 hub=0.1069 badge=0.01 tag=0.01 rings=0.19 pointer-below-capsule=0.42` |
| 1 | `memory bound-cpu=2838208 bound-gpu=1358088 largest-part-bytes=76864 bound-part-bytes=230384` |
| 1, 1 | `records_digest <64 hex>` (`5cf6284c…`); `counts_digest <64 hex>` (`22d827fb…`, over "<id> <label> <kinds> <v t per row>\n") |
| 1 | `echo_stack paths=200 digest=<64 hex>` (`c303ea3d…`, over "<id> <label> <wait flags of ticks 0 … H> <v t of the path per row>\n") |

Letters of `kinds=`: g ground, r route, c corridors, d<k> door, l<k> dial, p path, w<j> sweep, t traveler, s<j>
sentinel, u cursor, v verdict. `<patterns>` is `LabyrinthPatterns.line`.

**Who prints.** Phase 1: `piecesAndRulesBound` prints the first eight lines. Phase 2: it prints the 241 lines other than
`cache_keys` and `steps`, builds the first eight again through the two seams and prints only a difference, as `PROBE
error <text>`; `probeCacheAndSteps` prints the other 102, then `PROBE replay-all-ms <ms>`, outside the 343.
`probeListsEveryPromisedField` counts the lines per kind and compares the SHA-256 of the whole list with `probe.txt`'s.
The walks and the replay also print plain `scene-tests …` lines, which no comparison reads.

**Comparison** (a shell step after rows 13, 19 and 22). The order of the log is not promised, since two tests print; the
lines are compared sorted, and `diff` prints nothing:

```bash
K='piece|rules_bound|scene|rows_sum|largest|least|still_scene|counterexample|cache_keys|steps|every_tick'
K="$K|verdicts|bounds|gaps|memory|records_digest|counts_digest|echo_stack"
grep -o -E "PROBE ($K) .*" <log> | sort | diff - <(sort .autonomy/private/lead-scripts/g2004/probe.txt)
```

After phase 1 (row 13) the right side is `head -8` of the file.

## 6. Test API (`TimeLockLabyrinthSceneTests`, installed names)

Scene suite (34): `everyCurriculumLevelCompiles`, `everyTickCompiles`, `layoutFollowsTheGrid`,
`routeAndCorridorsFollowTheLevel`, `doorsFollowTheShownSlot`, `dialsFollowThePatterns`, `pathFollowsTheRun`,
`pathUsesTheSharedStack`, `sweepsFollowTheSentinels`, `bodiesStandAtTheTick`, `cursorMarksTheTick`,
`verdictFollowsThePhysicalJudge`, `focusTickFollowsTheJudge`, `recordsEqualTheRun`, `recordsDigestEqualsTheModel`,
`oneToggleChangesOnlyItsGate`, `fixturesAreR03G2001s`, `counterexamplesAreCaught`, `everySceneFitsItsTier`,
`overBudgetStepsDown`, `tooSmallBudgetIsRefused`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`,
`everyPartIsClosed`, `edgeLevelsAreClosed`, `digestsArePinned`, `replayGivesOneDigestPerPatternSet`,
`stepsChangeOnlyTheirParts`, `cacheEqualsCompileAndCountsPartBuilds`, `sceneCacheEvictsOldestPastItsCap`,
`compilingLeavesThePlayStateUnchanged`, `refusals`, `probeListsEveryPromisedField`,
`probeCompileTimeOfTheLargestLevel`; `TimeLockLabyrinthPinSetTests.noDigestIsRecord`. Shared sweeps are `static let`
arrays stored by index (no order dependence). Still tests (iOS, `TimeLockLabyrinthStillTests`):
`stillsMatchTheCPUCoverage`, `releaseAndRebuild`, `failureDrawsNothingPartial` (US5 AS2: a program or buffer failure
reports its reason, only the clear colour is drawn, the snapshot is unchanged). The still suite prints `PROBE still <id>
<runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`. `refusals` covers
all five reasons (tier, tick, `gates`, `gate k`, `locked k`). Totals: 34 scene tests, 2 probe tests, 1 pin-set test, 3
still tests, so `host-scene` runs 36 tests in 2 suites and `host-scene-r2` 37 in 3.

Pinned digests: tl-001, tl-021, tl-041, tl-061, tl-081 at their targets, escape tick, tier 0: written as `RECORD`, set
from two agreeing RECORD runs (`host-scene`, `host-scene-a2`), held in `host-scene-r2`, equal on `sim-27`; iOS 26.5 at
X-R03-G20. Values: research §Measurements.
