# Contract: PhaseGardenScene and PhaseGardenExperience (R03-G21-04)

Status: proposed at plan (2026-12-26). Names checked absent from `Packages/` at `54f1aa76a` (research D0 copy check).
Counts are the model's (`.autonomy/private/lead-scripts/g2104/out.txt`, prediction digest `5b3fc9eb…`); the installed
code must reproduce them (`probe-r2`, `host-scene`).

## 1. Shared lifts used

`Mesh.beads(at:shapes:)` and `BeadShape` (contracts/beads.md); `SpokeLayout.point(around:radius:spoke:of:y:)`
(contracts/spoke-layout.md). Unchanged builders: research D0.

## 2. Pendulum Timeglass forwarding

`PendulumTimeglassSceneCompiler.swift` :306–320 (`echoesMesh`) and :574–585 (rules-bound echoes) build their stacks
through `Mesh.beads`; no public line changes (281 declarations); the five pins at PendulumTimeglassSceneTests.swift
:368–373 hold unedited (`pt-unchanged`, `pt-pins`, `pt-forwards`).

## 3. Public API of `PhaseGardenScene` (target `PhaseGarden/Scene`)

```swift
public enum BloomPartKind: String, Sendable, CaseIterable {   // raw values are the record and digest words
    case ground, loop, pollen, flower, trail, cursor, verdict   // scene order: allCases
}
public enum BloomColorRole: Sendable, Equatable, CaseIterable {
    case ground, loop, pollen, flower, trail, cursor, verdict   // the seven colours of spec §GL-still acceptance
}
public struct BloomTrailRecord: Sendable, Equatable { flower, phases: [Int], blooms: [Character], text: String }
public struct BloomFlowerRecord: Sendable, Equatable { flower, phase, lone, stamina, bloom: Character?, text }
public struct BloomScenePart: Sendable, Equatable { kind, index, mesh: Mesh, records: String, role: BloomColorRole }
public struct BloomSceneDetail: Sendable, Equatable {
    tier, bevelSegments, sphereSegments, capsuleSegments, ringSegments, arcSteps, beadSegments
    public static let table: [BloomSceneDetail]   // rows 0 … 3 (research D6)
}
public enum PhaseGardenSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    case tier(Int), tick(Int), gusts(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)   // SceneMeshFailure's requirement (SceneMeshBuild.swift:12)
    public var reasonCode: String { "r3-g21.scene" }
}
public struct BloomSceneSnapshot: Sendable, Equatable {
    fingerprint, gusts: GustLoop, tick, tier, detailTier, parts: [BloomScenePart], trails: [BloomTrailRecord],
    flowers: [BloomFlowerRecord], verdict: String?, readout: String, judgement: String, vertexCount, drawCalls,
    boundsCentre: Vec3, boundsRadius: Double, recordsText: String, recordsDigest: String, digest: String
}
public enum PhaseGardenSceneCompiler {
    public static let headRadius: Double, trailStart: Double, tickPitch: Double
    public static func tickRadius(_ tick: Int) -> Double            // 2.40 + 0.40 t
    public static func beadHeight(phase: Int) -> Double              // 0.24 + 0.06 phase
    /// The sync tick, else the wilt tick, else the horizon.
    public static func focusTick(_ level: PhaseGardenLevel, gusts: GustLoop) -> Int
    public static func compile(_ level: PhaseGardenLevel, gusts: GustLoop, tick: Int, tier: Int)
        throws(PhaseGardenSceneError) -> BloomSceneSnapshot
    public static func camera(_ snapshot: BloomSceneSnapshot) -> OrbitCamera   // SphereFraming.authoredCamera
}
public final class BloomSceneCache {
    public init(level: PhaseGardenLevel)
    public var levelBuilds: Int { get }; public var partBuilds: Int { get }
    public func snapshot(gusts: GustLoop, tick: Int, tier: Int) throws(PhaseGardenSceneError) -> BloomSceneSnapshot
}
public struct BloomPartKey: Hashable, Sendable { kind: BloomPartKind, index: Int; public init(kind:index:) }
```

The block is a sketch (field lists without `let`); each field is `public let` (or a computed `public var`)
with `///` docs. Counted by `check_public_api.py`'s rule (cases are not counted): kind 1, role 1, trail record 5,
flower record 7, part 6, detail 9, error 2, snapshot 19, compiler 9, cache 5, key 4 (with its `public init`): 68. The
contract compile (plan O6) confirms or replaces the count before any agent drafts. `camera` returns `OrbitCamera`, as
`SphereFraming.authoredCamera` (SphereFraming.swift:76) and Pendulum Timeglass's `camera` (its compiler :174).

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
row in `levelBuilds`; cursor and verdict uncached. Internal seams `init(level:partCap:)`, `init(level:partCap:
internCap:)`. Model: 2,245 keys per row over the witnesses, at most 38 per level; steps 311 (loop 311, flower 307,
trail 311, verdict 193, others 0).

## 7. Experience (`PhaseGarden/Experience`, iOS)

`public final class PhaseGardenGeometryDrawing: RenderScene` (Pendulum Timeglass's 206-line drawing as the pattern,
11 public lines): `init(snapshot:)`, `update(_:)`, `render`, `teardown`, `nonisolated static func color(_:
BloomColorRole) -> Vec4`, over `PartMeshDrawing<BloomPartKey>`.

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
  fingerprints), `counterexamples`, `boundsAndGaps`, `digestsArePinned`, `probeCompileTimeOfTheLargestLevel` (release
  only).
- `PhaseGardenScenePinSetTests.noDigestIsRecord`.
- `PhaseGardenSceneProbeTests`: phase 1 `piecesAndRulesBound` (8 lines), phase 2 `probeLines` (342 lines:
  pieces 4, rules_bound 4, scene 205, rows_sum 4, largest 4, least 4, still_scene 5, counterexample 3, cache_keys 101,
  steps, every_tick, verdicts, bounds, gaps, memory, records_digest, counts_digest 1 each), `probeReplayAllCost`.
- `PhaseGardenStillTests` (iOS): five stills (pg-001, pg-021, pg-041, pg-061, pg-081 targets at their sync ticks,
  tier 0, 256 × 256), coverage against `ProjectedCoverage.mask` and the play fingerprint unchanged
  (`stillsMatchTheCPUCoverage`); release, memory warning and context recreation rebuild equal pixels
  (`releaseAndRebuild`); a forced setup or build failure draws only black (`failureDrawsNothingPartial`).
