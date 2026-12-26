# Contract: Time-Lock Labyrinth scene compiler and drawing

Proposed API (none exists at `bfe6e12c8`). §1 is the lift ([echo-stack.md](echo-stack.md)); §2 its adopters.

## 3. Scene API (`TimeLockLabyrinthScene`, 58 public declarations in the scratch draft)

```swift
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
    public var partBuilds: Int
    public private(set) var levelBuilds: Int
}
```

Internal for tests: `validate`, `boardReason`, the eleven part builders, `rulesBoundParts(row:)`,
`compile(…, budget:)` (step-down seam), `LabyrinthSceneCache(level:cap:)` (eviction seam).

Part geometry (spec clarification 2; all meshes closed, world space, cell centre from `LatticeLayout.cellCentre`):

| Part | Shapes (row values from the detail table) |
|---|---|
| ground | `LatticeLayout.bed`, margin 0.40, thickness 0.10 (prism of 4) |
| route | per route cell a flat prism y 0.10 … 0.14: entry glyph 3 r 0.36, others glyph 2 r 0.40; exit adds a band 0.42 … 0.48, y 0.10 … 0.16 |
| corridors | per sentinel a rail (2A + 0.60) × 0.12, depth 0.02, and a glyph-j badge r 0.20, depth 0.03, y 0.13 … 0.16 |
| door k | two bevelled posts 0.12 × 0.78 × 0.12 at ±0.36 across, a lintel 0.84 × 0.10 × 0.12 y 0.90 … 1.00, a panel 0.56 × 0.68 × 0.06 when closed in slot tick mod L |
| dial k | `sectorRing` L sectors at (cell, 1.02), inner 0.22, outer 0.40, share 0.8, heights 0.18 open / 0.06 closed; hub `dialMark` at 1.12 r 0.10, cube 0.16 bevel 0.03 (cube when locked) |
| path | `Mesh.echoStack` (or the adopted builder), radius 0.10, box 0.16, bevel 0, boxed = waited |
| sweep j | per tick a glyph-j prism r 0.12, depth 0.05, at the sentinel's cell, y_t |
| traveler | sphere r 0.24 at y 0.40 |
| sentinel j | bevelled cube 0.40, bevel 0.06, at y 0.36; tag glyph j r 0.14, depth 0.03, y 0.57 … 0.60 |
| cursor | capsule r 0.03 at y_tick from X ±(C/2 + 0.30) at Z R/2 + 0.30; per gate a pointer sphere r 0.05 at (doorX + 0.50 sin θ, 1.10, doorZ − 0.50 cos θ), θ of slot tick mod L |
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
added.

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
arrays stored by index (no order dependence). Still tests (iOS): `stillsMatchTheCPUCoverage`, `releaseAndRebuild`.

Pinned digests: tl-001, tl-021, tl-041, tl-061, tl-081 at their targets, escape tick, tier 0 — written as `RECORD`, set
from two agreeing RECORD runs (`host-scene`, `host-scene-a2`), equal on `sim-27` and `sim-26`.
