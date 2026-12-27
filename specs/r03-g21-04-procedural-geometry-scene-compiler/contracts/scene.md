# Contract: PhaseGardenScene and PhaseGardenExperience (R03-G21-04)

Status: installed (reconciled 2026-12-26): the scene in `e25067fa0`, the experience in `e4068247a`. The names were
absent from `Packages/` at `54f1aa76a` (research D0 copy check). Counts are the model's
(`.autonomy/private/lead-scripts/g2104/out.txt`, prediction digest `010f56a3…`); the installed code reproduces them
(`probe-r2`, `host-scene-r2`).

## 1. Shared lifts used

`Mesh.beads(at:shapes:)` and `BeadShape` (contracts/beads.md); `SpokeLayout.point(around:radius:spoke:of:y:)`
(contracts/spoke-layout.md). Unchanged builders: research D0.

## 2. Pendulum Timeglass forwarding

`PendulumTimeglassSceneCompiler.swift` :306–318 (`echoesMesh`) and :580–587 (rules-bound echoes) build their stacks
through `Mesh.beads`, and the dial pointer of `cursorMesh` (:365–367) takes its centre from `SpokeLayout.point`, in one
commit (`0579eafa2`); no public line changes (281 declarations); the five pins at PendulumTimeglassSceneTests.swift
:368–373 hold unedited (`pt-unchanged`, `pt-pins`, `pt-forwards`, `pt-no-spoke-copy`).

## 3. Public API of `PhaseGardenScene` (target `PhaseGarden/Scene`)

Signatures only; every line carries `///` docs. The initializers of the records, parts and snapshot stay internal.

```swift
public enum BloomPartKind: String, Sendable, CaseIterable {   // raw values are the record and digest words
    case ground, loop, pollen, flower, trail, cursor, verdict   // scene order: allCases
}
public enum BloomColorRole: Sendable, Equatable, CaseIterable {
    case ground, loop, pollen, flower, trail, cursor, verdict   // the seven colours of spec §GL-still acceptance
}
public struct BloomTrailRecord: Sendable, Equatable {
    public let flower: Int
    public let phases: [Int]
    public let blooms: [Character]
    public var text: String { get }
}
public struct BloomFlowerRecord: Sendable, Equatable {
    public let flower: Int
    public let phase: Int
    public let lone: Int
    public let stamina: Int
    public let bloom: Character?
    public var text: String { get }
}
public struct BloomScenePart: Sendable, Equatable {
    public let kind: BloomPartKind
    public let index: Int
    public let mesh: Mesh
    public let records: String
    public let role: BloomColorRole
}
public struct BloomSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let sphereSegments: Int
    public let capsuleSegments: Int
    public let ringSegments: Int
    public let arcSteps: Int
    public let beadSegments: Int
    public static let table: [BloomSceneDetail]   // rows 0 … 3 (research D6)
}
public enum PhaseGardenSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    case tier(Int), tick(Int), gusts(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)   // SceneMeshFailure's requirement (SceneMeshBuild.swift:12)
    public var reasonCode: String { "r3-g21.scene" }
}
public struct BloomSceneSnapshot: Sendable, Equatable {
    public let fingerprint: String
    public let gusts: GustLoop
    public let tick: Int
    public let tier: Int
    public let detailTier: Int
    public let parts: [BloomScenePart]
    public let trails: [BloomTrailRecord]
    public let flowers: [BloomFlowerRecord]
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
public enum PhaseGardenSceneCompiler {
    public static let headRadius: Double                             // 1.60
    public static let trailStart: Double                             // 2.40
    public static let tickPitch: Double                              // 0.40
    public static func tickRadius(_ tick: Int) -> Double             // 2.40 + 0.40 t
    public static func beadHeight(phase: Int) -> Double              // 0.24 + 0.06 phase
    /// The sync tick, else the wilt tick, else the horizon.
    public static func focusTick(_ level: PhaseGardenLevel, gusts: GustLoop) -> Int
    public static func compile(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int, tier: Int)
        throws(PhaseGardenSceneError) -> BloomSceneSnapshot
    public static func camera(_ snapshot: BloomSceneSnapshot) -> OrbitCamera   // SphereFraming.authoredCamera
}
public final class BloomSceneCache {
    public private(set) var levelBuilds: Int
    public var partBuilds: Int { get }
    public convenience init(level: PhaseGardenLevel)
    public func snapshot(gusts: GustLoop, tick: Int, tier: Int) throws(PhaseGardenSceneError) -> BloomSceneSnapshot
}
public struct BloomPartKey: Hashable, Sendable {
    public let kind: BloomPartKind
    public let index: Int
    public init(kind: BloomPartKind, index: Int)
}
```

**Count.** 68 public lines are written (kind 1, role 1, trail record 5, flower record 7, part 6, detail 9, error 2,
snapshot 19, compiler 9, cache 5, key 4; cases are not counted), but `check_public_api.py` counts equal lines of one
target once, and five of them repeat: `let flower: Int`, `var text: String`, `let kind: BloomPartKind`, `let index: Int`
and `let tier: Int`. The script therefore prints **63** for the scene target and 212 + 63 + 11 = **286** for Phase
Garden (measured at analyze on these declarations in a scratch folder; Pendulum Timeglass's scene writes 63 and counts
60 the same way). The block typechecked against the built modules at analyze with trivial bodies; `documented-decls`
prints 286 on the installed code. `camera` returns `OrbitCamera`, as `SphereFraming.authoredCamera`
(SphereFraming.swift:76) and Pendulum Timeglass's `camera` (its compiler :174).

### Internal seams (frozen names; `@testable import`)

```swift
extension PhaseGardenSceneCompiler {
    /// The one compile path; the public `compile` passes the tier's family budget.
    static func compile(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int, tier: Int, budget: FamilyBudget)
        throws(PhaseGardenSceneError) -> BloomSceneSnapshot
    /// nil exactly where `PhaseGardenPuzzle.isBoard` holds; else "slots", "slot <s>" or "locked <s>".
    static func boardReason(_ level: PhaseGardenLevel, gusts: GustLoop) -> String?
    /// The one builder of the tick, sync and hold ring.
    static func ringMesh(tick: Int, halfWidth: Double, top: Double, detail: BloomSceneDetail) throws(MeshError) -> Mesh
    #if DEBUG || VISUALCORE_AUTOMATION
    /// The 16 pieces of research D2 in its order (names as the probe prints them).
    static func pieceMeshes(row: Int) throws(PhaseGardenSceneError) -> [(name: String, mesh: Mesh)]
    /// The 13 parts of the rules bound of research D6 (7 of 8 slots locked).
    static func rulesBoundParts(row: Int) throws(PhaseGardenSceneError) -> [BloomScenePart]
    #endif
}
extension BloomSceneCache {   // written in the class body
    convenience init(level: PhaseGardenLevel, partCap: Int)
    init(level: PhaseGardenLevel, partCap: Int, internCap: Int)
}
```

The first three and both cache initializers are production code (the public forms call them). `pieceMeshes` and
`rulesBoundParts` serve tests only, so they are guarded; `compile-time` builds release with
`-DVISUALCORE_AUTOMATION`, so the scene tests compile there too.

Installed beside these (internal, not frozen): in the compiler `validate`, `records`, `countedRing`, `beadShape`,
`beadCentre` and `headPoint`, with the helper types `BloomLink`, `BloomSceneCode`, `BloomVerdict` and
`BloomSceneRecords`; in the cache `snapshot(gusts:tick:tier:budget:)`, which the public `snapshot` calls with the tier's
family budget, `partCapacity` 256, `internCapacity` 4,096 (`internCap` is clamped to 1 … 4,096), `recordIDs` and
`BloomLevelMeshes`. `pieceMeshes` refuses an unknown row with `.tier` and names the piece in `.mesh(part:reason:)`.

## 4. Records (integers only; research D3)

```text
ground 0 <n>,<L>,<H>
loop 0 <normalized loop>|<locked slots joined by "," or ->
pollen 0 <from>><to>+<nudge>[;…]                       (only with links)
flower <k> <phase>,<lone>/<stamina>[c|l]
trail <k> <phase t=0>,…,<phase t=H>|<per tick . c l>
cursor 0 <s>,<s mod L>
verdict 0 synced:<T>+<hold> | wilted:<t>:<f>           (only when the physical judgement is one of them)
readout <PhaseGardenRun.readoutHash>
judgement <PhaseGardenRun.judge(…).canonicalText>
```

Example (fx-small at `020202`, tick 8): `ground 0 3,6,24`, `loop 0 020202|-`, `pollen 0 1>2+1`, `flower 0 0,0/1c`,
`flower 1 0,0/1c`, `flower 2 0,0/0c`, three trails ending `|........c.......c.......c`, `cursor 0 8,2`,
`verdict 0 synced:8+4`, `readout 4630d7a1…`, `judgement synced:8`. `recordsDigest` = SHA-256 of the text;
`digest` = SHA-256 of "pg-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest> <records>\n" and
the two closing lines.

## 5. Fail-closed order

tier → tick → `gusts(reason:)` ("slots", "slot <s>", "locked <s>", in `isBoard`'s order) → budget lookup (→ `.tier`)
→ readout → records → rows from the tier's own row down (`SceneRowPlan.firstFitting`), `.budget(tier:vertices:)` with
the last row's vertices when none fits → `.mesh(part:reason:)` for a builder error (its summary or the closed-mesh
report's first line). A refused call builds nothing.

## 6. Cache

`MeshCache(maxEntries: 256)`; keys `UInt64(((row · 3 + kind) · 4 + index) · 4096 + id)` with `id` from an intern table
of "<kind> <index> <records>" (first-seen order), cleared together with the cache at 4,096 ids; ground and pollen per
row in `levelBuilds`; cursor and verdict uncached. Internal seams: §3. Measured (`probe-r2`, equal to the model): 2,245
keys per row over the witnesses, at most 38 per level; steps 311 (loop 311, flower 307, trail 311, verdict 193, others
0).

## 7. Experience (`PhaseGarden/Experience`, iOS)

PhaseGardenGeometryDrawing.swift (205 lines) follows Pendulum Timeglass's drawing, over `PartMeshDrawing<BloomPartKey>`;
`#if os(iOS)`, `@MainActor`. Eleven public lines:

```swift
public final class PhaseGardenGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public init(snapshot: BloomSceneSnapshot)
    public func update(_ snapshot: BloomSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: BloomColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

Internal: `partBuilds: Int` (always there), and under `#if DEBUG || VISUALCORE_AUTOMATION` the two failure seams
`failSetupForTesting: Bool` and `failAfterBuildsForTesting: Int?` that `failureDrawsNothingPartial` uses.

## 8. Tests and probe (one suite per file)

- `PhaseGardenSceneTests`: `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed`,
  `everySceneFitsItsTier`, `rowsShrink`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `stepDownSeam`,
  `loopShowsTheGusts`, `pollenShowsTheLinks`, `flowersShowTheTick`, `trailsFollowTheRun`, `cursorMarksTheTick`,
  `verdictFollowsThePhysicalJudge`, `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `countsDigest`,
  `readoutIsTheCores`, `refusals`, `refusalPopulation`, `cacheEqualsCompileAndCountsPartBuilds`,
  `witnessStepsRebuildOnlyTheirParts`, `sceneCacheEvictsOldestPastItsCap`, `internTableResetsWithTheCache`,
  `replayGivesOneScenePerLoop` (24 loops, tier 3, twice), `compilingLeavesThePlayStateUnchanged`,
  `focusTickFollowsTheJudge`, `layoutFollowsTheRays`, `ringsHaveACornerOnEveryRay` (2, 3 and 4 flowers × four rows;
  tick, sync and hold ring, each built by the compiler's one internal ring function; per ray a vertex within 1e-9 of the
  `SpokeLayout.point` at the inner and at the outer radius), `fixturesAreR03G2101s` (the rebuilt fixtures'
  fingerprints), `counterexamples`, `boundsAndGaps`, `digestsArePinned`, `probeCompileTimeOfTheLargestLevel` (runs in
  every configuration and asserts no time; only the release run's value is read). 34 tests.
- `PhaseGardenScenePinSetTests.noDigestIsRecord`.
- `PhaseGardenSceneProbeTests`. Phase 1: `piecesAndRulesBound` prints the 8 piece and rules-bound lines. Phase 2, three
  tests: `probeLines` prints all 342 promised lines once, in the order below, and asserts only the number of lines per
  kind; `piecesAndRulesBound` compares the two seams with the first 8 promised lines and prints only a difference (as
  `PROBE error …`); `probeReplayAllCost` prints `PROBE replay-all-ms <ms>`, outside the 342.
- Test-side names shared by agents C and D: `BloomSceneFixtures` (the ten levels, their fingerprints, fx-small's
  `020202` and three-edit path) and its statics `loaded`, `witnesses`, `sweep`, `tickSweep`, `stepRows`, `cacheWalk` and
  `pinnedIndices`; `pinnedDigests` is in `PhaseGardenSceneTests`, `promisedLines` in the probe suite. The independent
  sides are `BloomSceneModel` (the layout and shapes again from the spec) and `BloomSceneTruth`.
- `PhaseGardenStillTests` (iOS): five stills (pg-001, pg-021, pg-041, pg-061, pg-081 targets at their sync ticks,
  tier 0, 256 × 256), coverage against `ProjectedCoverage.mask` and the play fingerprint unchanged
  (`stillsMatchTheCPUCoverage`); release, memory warning and context recreation rebuild equal pixels
  (`releaseAndRebuild`); a forced setup or build failure draws only black (`failureDrawsNothingPartial`).

### The promised lines (frozen formats)

The model writes them to `probe.txt` (342 lines, SHA-256
`13dd98039f5d9bc81722b36e5d4dcb46450a8fc052c0c3f65287dce96e0146be`); the lead compares the log with that file line by
line, so a changed format is a changed contract. The logs of `host-scene-b`, `host-scene-a2-b`, `host-scene-r2`,
`probe-r2` and `sim-27-x` equal the file. In this order:

| Lines | Format |
|---|---|
| 4 | `PROBE piece row=<k> <name>=<vertices>/<triangles> …`: bed, bead-sphere, sphere, lock-cube, capsule, ring, petals-3, petals-12, dial-8, pips-6, box-bead, square-frame, glyph-0 … glyph-3 |
| 4 | `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=13 largest=<v>` |
| 205 | `PROBE scene <id> <start\|target> tick=<t> kinds=<k,…> v0..v3=<v,v,v,v> t0..t3=<t,t,t,t> records=<first 16 hex> judgement=<text>`: 200 in curriculum order (start, then target), then five fixture scenes |
| 4, 4, 4 | `PROBE rows_sum row=<k> vertices=<v>`; `PROBE largest row=<k> <id> <start\|target> vertices=<v>`; `PROBE least …` in the same form |
| 5 | `PROBE still_scene <id> parts=<p> vertices=<v> keys=<n> witness-edits=<n>` |
| 3 | `PROBE counterexample cx1 cascade-blooms=<n> targets-needing-cascade=<n>`; `… cx2 partial-multi-bloom-ticks=<n>`; `… cx3 late-common-bloom-loops=<n> first=<id>:<loop>` |
| 101 | `PROBE cache_keys <id> <n>` per level, then `PROBE cache_keys total <n>` |
| 1 each | `PROBE steps …`, `every_tick …`, `verdicts …`, `bounds …`, `gaps …`, `memory …`, `records_digest <hex>`, `counts_digest <hex>`, spelled as in `probe.txt` |

Letters of `kinds=`: g, l, p, f<k>, t<k>, c, v. The least scene is pg-018's start on rows 0 … 2 and pg-017's start on
row 3 (1,237).
