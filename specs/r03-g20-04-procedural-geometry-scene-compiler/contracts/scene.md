# Contract: Time-Lock Labyrinth scene compiler and drawing

Proposed API (none exists at `bfe6e12c8`). The shared bead stack and its adopters are in
[beads.md](beads.md).

## 3. Scene API (`TimeLockLabyrinthScene`)

58 public declarations by `check_public_api.py` on the compiled draft; the tool counts a repeated line (`text`, `tier`,
`tick`, `index`) once and enum cases not at all. With Core 223 and Experience 11 the count after implement is 292.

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
    public init(level: TimeLockLabyrinthLevel)
    public func snapshot(patterns: LabyrinthPatterns, tick: Int,
                         tier: Int) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot
    public var partBuilds: Int { get }
    public private(set) var levelBuilds: Int
}
```

Internal for tests: `validate`, `boardReason`, the eleven part builders, `rulesBoundParts(row:)`,
`compile(…, budget:)` (step-down seam), `LabyrinthSceneCache(level:cap:)` (eviction seam),
`LabyrinthSceneSnapshot.recordsText`.

Part geometry (spec clarification 2; all meshes closed, world space, cell centre from `LatticeLayout.cellCentre`):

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
| cursor | capsule r 0.03 at y_tick from X ±(C/2 + 0.30) at Z R/2 + 0.30; per gate a pointer sphere r 0.05 at (doorX + 0.50 sin θ, 1.10, doorZ − 0.50 cos θ), θ of slot tick mod L; `SpokeLayout.point` where it exists (plan O6) |
| verdict | escaped: rings band 0.16 … 0.21, ±0.03, around the exit echoes of ticks a … a + hold; caught: a square frame band (4 segments) at the contact cell and tick, halfway for a swap |

## 4. Experience API (`TimeLockLabyrinthExperience`, iOS only; 11 public entries as Pendulum Timeglass's)

```swift
public final class TimeLockLabyrinthGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int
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
added. Internal for tests, as in `PendulumTimeglassGeometryDrawing`: `failSetupForTesting`,
`failAfterBuildsForTesting` and `partBuilds`.

## 5. Probe lines (`TimeLockLabyrinthSceneProbeTests`, never failing)

`PROBE <kind> …` lines of data model §5 (343). Values the model predicts (derived digest `32a7a4cd…`): pieces per row,
rules bound, `rows_sum 1490489 1086721 984541 705261`, `verdicts 186`, `records_digest 5cf6284c…`, `counts_digest
22d827fb…`, the five `still_scene` lines, `cache_keys … 2151`, `steps 362 dial 362 path 285 verdict 244 traveler 122
door 109`, `every_tick 2930 largest 7761`, the counterexample counts 1,489 / 7,618, 42 / 296, 77 / 296.

## 6. Test API (`TimeLockLabyrinthSceneTests`, proposed names)

Scene suite: `everyCurriculumLevelCompiles`, `everyTickCompiles`, `layoutFollowsTheGrid`,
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
reports its reason, only the clear colour is drawn, the snapshot is unchanged). `refusals` covers all five reasons
(tier, tick, `gates`, `gate k`, `locked k`). Totals: 34 scene tests, 2 probe tests, 1 pin-set test, 3 still tests, so
`host-scene` runs 36 tests in 2 suites and `host-scene-r2` 37 in 3.

Pinned digests: tl-001, tl-021, tl-041, tl-061, tl-081 at their targets, escape tick, tier 0 — written as `RECORD`, set
from two agreeing RECORD runs (`host-scene`, `host-scene-a2`), equal on `sim-27`, and on iOS 26.5 at X-R03-G20.
