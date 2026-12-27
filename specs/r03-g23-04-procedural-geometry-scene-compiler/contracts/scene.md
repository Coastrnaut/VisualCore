# Contract: AuroraGeodeScene and AuroraGeodeExperience (R03-G23-04)

Status: planned (2026-12-26), nothing installed. None of the public names below occurs in `Packages/` at `8470fde07`.
Counts are the model's (`.autonomy/private/lead-scripts/g2304/out.txt`). `VisualCoreScenes`, `VisualCoreMath` and
`AuroraGeodeCore` are used as they are; no line of them changes.

## 1. Public API of `AuroraGeodeScene` (target `AuroraGeode/Scene`)

Signatures only; every line carries `///` docs with range, cost and determinism. The initializers of the part, source
and snapshot stay internal, so only the compiler can make them.

```swift
public enum AuroraGeodeScenePartKind: String, Sendable, CaseIterable {   // raw values are the record and digest words
    case ground, crystal, panes, lattice, target, source, fan, aurora, verdict   // scene order: allCases
}
public enum AuroraGeodeSceneColorRole: Sendable, Equatable, CaseIterable {
    case ground, crystal, panes, lattice, target, source, fan, aurora, verdict
}
public struct AuroraGeodeScenePart: Sendable, Equatable {
    public let kind: AuroraGeodeScenePartKind
    public let index: Int
    public let mesh: Mesh
    public let records: String
    public let role: AuroraGeodeSceneColorRole
}
public struct AuroraGeodeSceneSource: Sendable, Equatable {   // the pose R03-G23-05 needs (C8)
    public let index: Int
    public let x: Int
    public let y: Int
    public let aim: Int
    public let locked: Bool
}
public struct AuroraGeodeSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let ballSegments: Int
    public let rodSegments: Int
    public let smallSegments: Int
    public static let table: [AuroraGeodeSceneDetail]   // rows 0 ... 3 (C6)
}
public enum AuroraGeodeSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)   // SceneMeshFailure's requirement (SceneMeshBuild.swift:12)
    public var reasonCode: String { "r3-g23.scene" }
}
public struct AuroraGeodeSceneSnapshot: Sendable, Equatable {
    public let fingerprint: String
    public let setting: AuroraGeodeSetting
    public let tier: Int
    public let detailTier: Int
    public let parts: [AuroraGeodeScenePart]
    public let sources: [AuroraGeodeSceneSource]
    public let verdict: String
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
public enum AuroraGeodeSceneCompiler {
    public static let lightHeight: Double   // 0.65
    public static let cameraYaw: Double     // 0
    public static let cameraPitch: Double   // 1.0
    /// The world centre of lattice point (x, y) at light height: a source mark or a step target (R03-G23-06).
    /// Total: any integers are placed by the same formula; the caller asks `AuroraGeodeCrystal.isInterior` first.
    public static func lightPoint(_ level: AuroraGeodeLevel, x: Int, y: Int) -> Vec3
    public static func compile(_ level: AuroraGeodeLevel, setting: AuroraGeodeSetting, tier: Int)
        throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot
    /// `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot's sphere with this game's yaw and pitch.
    public static func camera(_ snapshot: AuroraGeodeSceneSnapshot, aspect: Double = 1) -> OrbitCamera
}
public final class AuroraGeodeSceneCache {
    public private(set) var levelBuilds: Int
    public var partBuilds: Int { get }
    public convenience init(level: AuroraGeodeLevel)
    public func snapshot(setting: AuroraGeodeSetting, tier: Int)
        throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot
}
public struct AuroraGeodeScenePartKey: Hashable, Sendable {
    public let kind: AuroraGeodeScenePartKind
    public let index: Int
    public init(kind: AuroraGeodeScenePartKind, index: Int)
}
```

**Count.** 56 public lines are written, but `check_public_api.py` counts equal lines of one target once, and three
repeat: `let kind` (2), `let index` (3) and `let tier` (2). The script's own `scan` on this block gives **52** for the
scene target and 11 for the experience (§6), so Aurora Geode goes from 208 to 208 + 52 + 11 = **271** declarations. Enum
cases carry no `public` and are not counted.

## 2. Internal seams (frozen names; `@testable import`)

```swift
extension AuroraGeodeSceneCompiler {
    /// The one compile path; the public `compile` passes the tier's family budget.
    static func compile(_ level: AuroraGeodeLevel, setting: AuroraGeodeSetting, tier: Int, budget: FamilyBudget)
        throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot
    /// nil exactly where `AuroraGeodePuzzle.isBoard` holds; else "sources", "aim <i>", "point <i>", "shared <i>" or
    /// "locked <i>".
    static func boardReason(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String?
    /// The frame of present facet k: edge middle at y 0, outward and along (unit), edge length.
    static func facetFrame(_ level: AuroraGeodeLevel, facet: Int)
        -> (middle: Vec3, outward: Vec3, along: Vec3, length: Double)
    /// The exit point of band b of a source at light height, on the plane of the first facet the readout names.
    static func exitPoint(_ level: AuroraGeodeLevel, source: AuroraGeodeSource, band: Int, facet: Int) -> Vec3
    #if DEBUG || VISUALCORE_AUTOMATION
    /// The 14 pieces of a detail row, in the probe's order and with its names.
    static func pieceMeshes(row: Int) throws(AuroraGeodeSceneError) -> [(name: String, mesh: Mesh)]
    /// The 22 parts of the rules bound.
    static func rulesBoundParts(row: Int) throws(AuroraGeodeSceneError) -> [AuroraGeodeScenePart]
    #endif
}
extension AuroraGeodeSceneCache {   // both are written in the class body; an extension cannot hold a designated init
    init(level: AuroraGeodeLevel, partCap: Int)   // designated; the public `init(level:)` calls it with partCap 256
    func snapshot(setting: AuroraGeodeSetting, tier: Int, budget: FamilyBudget)
        throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot
}
```

`pieceMeshes` and `rulesBoundParts` serve tests only, so they are guarded; `compile-time` builds release with
`-DVISUALCORE_AUTOMATION`, so the scene tests compile there too. `compile` and the cache share one part builder; the
cache only decides whether it is called.

## 3. Records (integers only; spec C7)

```text
ground 0 <W>,<H>
crystal 0 <W>,<H>|<ne>,<nw>,<sw>,<se>
panes 0 <k>,<k>,...
lattice 0 <interior points>
target 0 <k>:<mask>[;...]                         (facets with a target, compass order)
source <i> <x>.<y>[l]
fan <i> <x>.<y>/<aim>|<b0>;<b1>;<b2>              (a band is its exit facets joined by "+")
aurora <k> <mask>
verdict 0 solved | dark:<k>.<b> | stray:<k>.<b>   (physicalJudge(...).canonicalText)
readout <readoutHash>
judgement <judge(...).canonicalText>              (impossible on a certified-impossible level)
```

`recordsText` ends with one LF. `recordsDigest` = SHA-256 of it. `digest` = SHA-256 of "ag-scene 1\n<tier>
<detailTier>\n", then per part "<kind> <index> <mesh digest> <records>\n" and the two closing lines. The joined digest
of SC-R03G2304-004 is the SHA-256 of the 200 records texts one after another in curriculum order, start before target:
`d94f22a1c7575aa88d87b70daace86f658c0dee7b9afa0a479b6a14bd74aa45d`.

## 4. Fail-closed order

`tier` → `setting(reason:)` ("sources"; per source i "aim <i>", "point <i>", "shared <i>"; then per locked source
"locked <i>") → budget lookup (a missing family budget is `.tier`) → one `readout`, which every part and record uses;
`readoutHash` and `judge` evaluate the kernel again for the two closing lines → records → rows from the tier's own row
down (`SceneRowPlan.firstFitting`), `.budget(tier:vertices:)` with the last row's vertices when none fits →
`.mesh(part:reason:)` for a builder error or an open part (`SceneMeshBuild.closed`). A `PolytopeError` or
`PolytopeMeshError` of the crystal becomes `.mesh(part: "crystal 0", reason:)`; the solid is clipped and chamfered
before `SceneMeshBuild.closed` is called, since that closure may throw a `MeshError` only. A refused call builds nothing
and leaves `levelBuilds` and `partBuilds` as they were. Every refusal has the reason code `r3-g23.scene`.

## 5. Cache

`MeshCache(maxEntries: 256)` at the shared default of 32 MiB. The key is packed and exact, with no intern table:

```text
key = ((row * 3 + kind) * 8 + index) * 1024 + code
kind 0 source: code = (y * 11 + x) * 8            kind 1 fan: code = (y * 11 + x) * 8 + aim      (at most 967)
kind 2 aurora: code = mask                        (1 ... 7)
```

A cache belongs to one level, so the lock flag, the cuts and the facet frame need no place in the key. Ground, crystal,
panes, lattice and target are kept per row (`levelBuilds`, one per row used); the verdict is built per snapshot.
Expected: 1,897 keys per row over the 100 witnesses, at most 35 for one level (ag-081).

## 6. Experience (`AuroraGeode/Experience`, iOS)

`AuroraGeodeGeometryDrawing.swift`, `#if os(iOS)`, `@MainActor`, over `PartMeshDrawing<AuroraGeodeScenePartKey>`
(PartMeshDrawing.swift:44), as Phase Garden's drawing. Eleven public lines:

```swift
public final class AuroraGeodeGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public init(snapshot: AuroraGeodeSceneSnapshot)
    public func update(_ snapshot: AuroraGeodeSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: AuroraGeodeSceneColorRole) -> Vec4   // spec §GL-still acceptance
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

`render` passes the aspect of the context to `AuroraGeodeSceneCompiler.camera(_:aspect:)` and to `projection(aspect:)`.
Internal: `partBuilds: Int`, and under `#if DEBUG || VISUALCORE_AUTOMATION` the seams `failSetupForTesting: Bool` and
`failAfterBuildsForTesting: Int?`.

## 7. Tests (one suite per file)

- `AuroraGeodeSceneTests`: `everyCurriculumLevelCompiles`, `everyPartIsClosed`, `everySceneFitsItsTier`, `rowsShrink`,
  `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `stepDownSeam`, `crystalKeepsEveryFacet` (4 … 8 facets),
  `levelPartsShowTheLevel`, `sourcesShowPointLockAndNumber`, `rodsEndOnTheExitPoints`, `spillsHaveTheirBead`,
  `curtainsFollowTheAurora`, `verdictFollowsThePhysicalJudge`, `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`,
  `countsDigest`, `readoutIsTheKernels`, `impossibleLevelStaysPhysical` (`r03-g23-cx-spill`), `refusals`,
  `refusalPopulation` (equal to `isBoard`), `cacheEqualsCompileAndCountsPartBuilds`,
  `witnessEditsChangeOnlyTheirParts` (311 edits), `sceneCacheEvictsOldestPastItsCap`,
  `replayGivesOneScenePerSetting` (26 settings, tier 3, twice), `compilingLeavesThePlayStateUnchanged`,
  `varietyIsNotRead`, `cameraIsSteepAndShared`, `lightPointsAreTheMarks`, `boundsAndGaps`,
  `fixturesAreR03G2301s` (fingerprints), `counterexamples` (three), `digestsArePinned` (debug only),
  `probeCompileTimeOfTheLargestLevel` (prints, asserts no time). 34 tests. The last one and
  `recordsDigestOfTheCurriculum` also run in the release row `compile-time`; only the `PROBE compile-ms` of that row is
  the value of SC-R03G2304-008, the one a debug run prints is not.
  - `stepDownSeam` compiles ag-077's target on tier 0 with vertex budgets of 9,000 (row 1, 8,443 vertices), 8,000 (row
    2, 7,933), 5,000 (row 3, 4,997) and 4,900 (refused, `.budget(tier: 0, vertices: 4997)`).
  - `refusalPopulation` enumerates 2,541 settings of 15 levels, the ten literal and the five still levels: the start;
    one source fewer; one more at `1.1/0`; per source the aims −1 … 8 and every point −1 … W + 1, −1 … H + 1.
    Expected: 759 boards, 30 `sources`, 56 `aim`, 1,562 `point`, 36 `shared`, 98 `locked`.
  - `boundsAndGaps` measures the nine gaps of the probe table on the compiled parts, whose shapes are found by the
    vertex counts of their builders. Each is at least its formula less 1e-9: a faceted ball lies inside its sphere.
- `AuroraGeodeScenePinSetTests.noDigestIsRecord`.
- `AuroraGeodeSceneProbeTests` (serialized): `piecesAndRulesBound` (phase 1: prints the first 8 promised lines from the
  shared builders; phase 2: builds them again through the seams of §2 and prints only a difference, as `PROBE error …`,
  so that no line appears twice), `probeLines` (phase 2: prints all 341 once, in order, and asserts the number of lines
  per kind), `probeReplayCost` (phase 2: prints `PROBE replay-ms <ms>`, outside the 341). 3 tests.
- `AuroraGeodeStillTests` (iOS): `stillsMatchTheCPUCoverage` (also: `gpuParts` equals the part count, 9, 14, 16, 20 and
  18), `releaseAndRebuild`, `failureDrawsNothingPartial`. 3 tests. Per still it prints two lines outside the 341:
  `PROBE still <id> <runtime> sha256=<hex>` and
  `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>` (covered pixels, then the two ratios).
- Test-side names shared by the fixture, test and probe writers: `AuroraGeodeSceneFixtures` (ten kernel levels with
  fingerprints, fx-small's solution and four-edit path; statics `loaded`, `witnesses`, `sweep`, `stepRows`, `cacheWalk`,
  `pinnedIndices`), `AuroraGeodeSceneModel` (layout, shapes and records again from the spec),
  `AuroraGeodeSceneTruth` (the kernel's rules again from the rule text). `pinnedDigests` is in `AuroraGeodeSceneTests`,
  `promisedLines` in the probe suite. The four-edit path of fx-small is `3.3/2,3.1/5` → `3.3/2,2.1/5` → `3.2/2,2.1/5` →
  `3.1/2,2.1/5` → `3.1/3,2.1/5` (step source 1 W, step source 0 S twice, turn source 0 to aim 3).

### Promised probe lines (frozen formats)

The model writes them to `probe.txt`: 341 lines, SHA-256
`04f7d115af2a4c421bb7db7c533ab189ea1bb36c61ed54524022f05b1256d60e`. In this order:

| Lines | Format |
|---|---|
| 4 | `PROBE piece row=<k> <name>=<vertices>/<triangles> …`: bed, crystal-4, crystal-8, box, source-ball, rod, small-ball, pin, glyph-0 … glyph-2, diamond, ring, frame |
| 4 | `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=22 largest=<v>` |
| 205 | `PROBE scene <id> <start\|target\|solution> kinds=<k,…> v0..v3=<v,v,v,v> t0..t3=<t,t,t,t> records=<first 16 hex> judgement=<text>`: 200 in curriculum order, then fx-small start and solution, cx-spill, locked and wide starts |
| 4, 4, 4 | `PROBE rows_sum row=<k> vertices=<v>`; `PROBE largest row=<k> <id> <start\|target> vertices=<v>`; `PROBE least …` in the same form; the first in curriculum order on a tie |
| 1, 1 | `PROBE bounds radius=<min>…<max> lowest=<y> highest=<y>`; `PROBE gaps <name>=<gap> …` (three decimals) |
| 101 | `PROBE cache_keys <id> <n>` per level, then `PROBE cache_keys total <n>` |
| 3 | `PROBE counterexample cx1 …`, `cx2 …`, `cx3 …` |
| 5 | `PROBE still_scene <id> parts=<p> vertices=<v> keys=<n> witness-edits=<n>` |
| 1 each | `steps`, `aurora_changes`, `memory`, `records_digest`, `counts_digest`, spelled as in `probe.txt` |

How the summary lines are computed (three decimals where a decimal is shown):

- `bounds`: least and greatest `boundsRadius`, least and greatest y over the 200 start and target scenes.
- `gaps`, from the layout constants of `AuroraGeodeSceneModel`:
  curtain-curtain = 0.30 − 0.22; badge-badge = 0.30 − 2 · 0.12; glyph-curtain = 1.05 − 0.015 − 1.02;
  mark-rod = 0.71 − 0.015 − 0.68; pip-pip = 0.10 − 2 · 0.04; ball-pip = 0.95 − 0.04 − 0.85;
  rod-ball = 0.28 − 0.03 − 0.20; frame-badge = 0.18 · √½ − 0.12 (seen from above); pane-light = 0.62 − 0.55.
  rod-ball holds for a free source. A locked source is a block, and a diagonal rod starts nearer to its rounded edge:
  0.28 − 0.03 − (0.12 · √2 + 0.04) = 0.0403 (added on 2026-12-26 at implement; measured by the scene tests, above 0.04).
- `memory`: 64 bytes per vertex and 12 per triangle of the rules bound, rows 0 and 3.

Letters of `kinds=`: g, c, p, l, t, s<i>, f<i>, a<k>, v.
`counts_digest` is the SHA-256 of one line per scene of the 200:
"<id> <start|target> <v0>/<t0> <v1>/<t1> <v2>/<t2> <v3>/<t3>\n".
