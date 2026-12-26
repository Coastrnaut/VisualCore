# Contract: R03-G19-04 scene API

Signatures below are the public surface the gate adds. Every public declaration carries `///` documentation with cost,
determinism and failure notes (`check_documented_api.py`, `check_public_api.py --packages`). Counts use
`check_public_api.py`'s normalizer (one entry per distinct "module | kind | first line" in a module; identical lines in
one module count once). **Compiled at plan** (2026-12-26) in a scratch copy of `Packages/VisualCore`,
`Packages/VisualCoreRendering` and the Pendulum Timeglass, Photon Orchard and Color Vaults folders of
`Packages/ExperiencesRound03` (trimmed manifest): every signature below built with `swift build --build-tests` (exit 0,
binary targets resolved), and the counts were measured there: VisualCoreScenes +1 (6,516 → 6,517 declarations at
`215989dc4`; 6,519 → 6,520 on the committed baseline since R03-G18-04's lift `64eb91fc1`), Pendulum Timeglass 210 → 281
(Scene 60 = 63 public lines of §3, three repeated and counted once: `public let pendulum: Int`, `public let tier: Int`,
`public var text: String`; Experience 11), Photon Orchard 302 and Color Vaults 390 unchanged, 0 undocumented. Internal
members are listed for the tests only and are not API.

**As installed** (reconciled 2026-12-26, T-039): §1 at the lift commit `64756e575` ("public declarations: 6520",
`api`); §3 at the scene commit `6b0fd7885`, its 63 public lines exactly those below (agent F's comparison, T-021; no
mismatch); §4 in the working tree at T-029 (11 public lines); the Pendulum Timeglass total of 281 is re-measured by
`documented-decls` (T-032). Documentation written at plan that the installed code refines is marked "installed".

## §1 VisualCoreScenes: `MeshOutline.glyphShape` (in `MeshOutline+HueGlyph.swift`)

```swift
extension MeshOutline {
    /// (existing; body changed) The outline of `glyph`'s shape: exactly `glyphShape(glyph.shape, circumradius:)`.
    public static func hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2] {
        try glyphShape(glyph.shape, circumradius: circumradius)
    }

    /// The closed counter-clockwise outline of colour-free glyph shape `shape`: 0 a 12-gon from π / 2 (a circle),
    /// 1 a triangle from π / 2, 2 a square from π / 4, any other value a diamond from π / 2, every vertex at
    /// `circumradius`. Exactly `polar(radii: Array(repeating: circumradius, count: n), samples: 1, from: a)`.
    /// Range: `circumradius` finite and > 0; any `shape`. Points 12, 3, 4 or 4. Cost: O(12). Deterministic.
    /// - Throws: `.invalidInput` (from `polar`) when `circumradius` is not finite and positive.
    public static func glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2]
}
```

The body of `glyphShape` is the former `hueGlyph` body (MeshOutline+HueGlyph.swift:23–32 before the lift) with
`glyph.shape` replaced by `shape`; the `hueGlyph` doc comment (:12–21) is kept and gains "through
``glyphShape(_:circumradius:)``". Installed: the file has 52 lines, `glyphShape` declared at :40. Baseline:
one added line, `VisualCoreScenes | func | public static func glyphShape(_ shape: Int, circumradius: Double)
throws(MeshError) -> [Vec2]`. Callers of `hueGlyph` (ColorVaultsSceneCompiler.swift:340,
PhotonOrchardSceneCompiler.swift:468) are not edited; scratch and installed: `ColorVaultsSceneTests` (61 tests, 6
suites, `cv-unchanged`) and `PhotonOrchardSceneTests` (31 tests, 3 suites, `po-unchanged`) pass with their pins. The
baseline line sits at :3798 (between `glowBand` and `gridPoint`).

Tests (`MeshOutlineGlyphShapeTests.swift`, Swift Testing, five in one suite; scratch 5 of 5 pass, with
`MeshOutlineHueGlyphTests` 5 of 5; installed: `host-shared` "10 tests in 2 suites"): `equalsTheDirectPolarCalls`
(shapes −1, 0 … 4, `Int.max`; radii 0.30, 0.16,
0.10, 0.219488 · 0.30; bit patterns equal to the direct `polar` call), `hueGlyphForwardsBitForBit` (the 12
`HueStep(wrapping:)` glyphs: `hueGlyph` equal to `glyphShape(glyph.shape, …)` bit for bit), `countsStartsAndOrientation`
(12 / 3 / 4 / 4 points, first point angle, positive signed area), `prismsAndTagsAreClosed` (`Mesh.flatPrism` depth
0.04 and `Mesh.extrusion` depth 0.03 of every shape validate closed: 72 / 44, 18 / 8, 24 / 12, 24 / 12), `refusals`
(circumradius 0, −0.1, NaN, +∞ throw `.invalidInput` for every shape).

## §2 Color Vaults and Photon Orchard (no source change)

Neither caller is edited; `hueGlyph` keeps its signature and its outlines bit for bit. Proof: `cv-unchanged`,
`cv-pins` (ColorVaultsSceneTests.swift:202–206), `po-unchanged`, `po-pins` (PhotonOrchardSceneTests.swift:243–247),
`documented-decls-cv` (390), `documented-decls-po` (302).

## §3 PendulumTimeglassScene (60 public entries)

```swift
public enum TimeglassPartKind: String, Sendable, CaseIterable {
    case ground, frame, marks, window, dial, echoes, pendulum, cursor, verdict
}
public enum TimeglassColorRole: Sendable, Equatable, CaseIterable {
    case ground, frame, mark, window, dial, echo, pendulum, cursor, verdict
}
public struct TimeglassEchoRecord: Sendable, Equatable {
    public let pendulum: Int
    public let positions: [Int]          // ticks 0 … H
    public let held: [Bool]              // ticks 1 … H (TimeglassTick.held)
    public var text: String              // "x0,x1,…|h1h2…"
}
public struct TimeglassPendulumRecord: Sendable, Equatable {
    public let pendulum: Int
    public let pivot: Int
    public let position: Int
    public let locked: Bool
    public let onMark: Bool
    public var text: String              // "<pivot>,<x>" + "l" if locked + "m" if on its mark
}
public struct TimeglassScenePart: Sendable, Equatable {
    public let kind: TimeglassPartKind
    public let index: Int
    public let role: TimeglassColorRole
    public let mesh: Mesh
    public let records: String
}
public struct TimeglassSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let sphereSegments: Int
    public let capsuleSegments: Int
    public let ringSegments: Int
    public let arcSteps: Int
    public let echoSegments: Int
    public static let table: [TimeglassSceneDetail]   // research D6
}
public enum PendulumTimeglassSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int)
    case tick(Int)
    case schedule(reason: String)
    case budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String        // "r3-g19.scene"
}
public struct TimeglassSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String
    public let schedule: TimeglassSchedule
    public let tick: Int
    public let tier: Int
    public let detailTier: Int
    public let parts: [TimeglassScenePart]
    public let echoes: [TimeglassEchoRecord]
    public let pendulums: [TimeglassPendulumRecord]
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
public enum PendulumTimeglassSceneCompiler {
    public static let tickPitch: Double      // 0.5
    public static let presentZ: Double       // 1.0
    public static let dialZ: Double          // 2.40
    public static func lineX(_ level: PendulumTimeglassLevel, _ position: Int) -> Double
    public static func tickZ(_ tick: Int) -> Double
    public static func focusTick(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> Int
    public static func compile(_ level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int,
                               tier: Int) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot
    public static func camera(_ snapshot: TimeglassSceneSnapshot) -> OrbitCamera
}
public final class TimeglassSceneCache {
    public private(set) var levelBuilds: Int
    public var partBuilds: Int               // { partMeshes.misses }: computed, read only (MeshCache.misses)
    public init(level: PendulumTimeglassLevel)
    public func snapshot(schedule: TimeglassSchedule, tick: Int,
                         tier: Int) throws(PendulumTimeglassSceneError) -> TimeglassSceneSnapshot
}
```

Behaviour:

- `focusTick`: `physicalJudge`'s synced or contact tick, else the window's first tick.
- `compile` = `TimeglassSceneCache(level:).snapshot(…)`. Order: tier (0 … 3) → tick (0 … H) → board reason ("slots",
  "slot <s>", "locked <k>") → budget lookup (`FamilyBudget.round3(.temporalPuzzles, tier:)`, its error → `.tier`) →
  records (one `PendulumTimeglassRun.readout`, `readoutHash`, `judge`) → `SceneRowPlan.firstFitting` from the tier's
  row down to row 3 → `MeshBounds.sphere(enclosing:)`. Nothing is built before the checks.
- A part's mesh passes `SceneMeshBuild.closed` (`.mesh(part: "<kind> <index>", reason:)` on a failure); a part caught
  from `MeshCache` is mapped by `cacheFailure` to the same case; a plan error other than over-budget is `.mesh(part:
  "scene", …)`; past row 3 `.budget(tier:vertices:)` with row 3's vertices.
- `camera` = `SphereFraming.authoredCamera(centre: boundsCentre, radius: boundsRadius)`.

Internal (tests and probe; frozen names): constants `pastZ` 0.20, `bedMargin` 0.30, `bedThickness` 0.10, `bedFront`
3.10, `bedBack` 0.22, `beamY` 1.90, `beamSide` 0.12, `beamOverhang` 0.40, `beamBevel` 0.03, `badgeY` 0.12,
`badgeDepth` 0.04, `markRadius` 0.30, `railOverhang` 0.20, `railHeight` 0.04, `railDepth` 0.08, `railBevel` 0.015,
`dialBase` 0.10, `dialInner` 0.22, `dialOuter` 0.40, `dialShare` 0.8, `heldHeight` 0.18, `freeHeight` 0.06,
`dialGlyphRadius` 0.16, `echoY` 0.30, `echoRadius` 0.12, `echoBox` 0.20, `shadowRadius` 0.24, `shadowBottom` 0.145,
`shadowTop` 0.16, `pivotY` 1.84, `bobY` 0.62, `rodRadius` 0.03, `bobRadius` 0.22, `bobCube` 0.36, `bobBevel` 0.06,
`tagRadius` 0.10, `tagDepth` 0.03, `tagZ` 1.245, `cursorRadius` 0.025, `cursorOverhang` 0.10, `pointerReach` 0.55,
`pointerY` 0.16, `pointerRadius` 0.05, `ringInner` 0.16, `ringOuter` 0.21, `ringHalf` 0.03; `family`
(`.temporalPuzzles`); `compile(_:schedule:tick:tier:budget:)` (budget seam); `validate`; `boardReason(_:_:) ->
String?`; part builders `bedMesh(width:pendulums:horizon:)`, `beamMesh(width:detail:)`,
`badgeMesh(shape:radius:centre:)`, `marksMesh(_:)`, `windowMesh(width:first:last:detail:)`, `dialCentre(_:count:)`,
`dialMesh(pendulum:count:held:detail:)`, `echoesMesh(_:record:detail:)`, `pendulumMesh(_:pendulum:position:detail:)`,
`cursorMesh(_:tick:detail:)`, `ringMesh(at:segments:)`; `role(_:)`, `closedMesh(_:index:_:)`,
`cacheFailure(_:kind:index:)`, `records(_:schedule:tick:)`, `dialText(mask:loop:locked:)`; `pieceMeshes(row:) ->
[(name: String, mesh: Mesh)]` (15 pieces of research D2) and `rulesBoundParts(row:) -> [TimeglassScenePart]` (18
synthetic parts: width 24, four pendulums, H 120, L 8, pendulums 0 … 2 locked, every slot held, echoes as boxes
where a box has more vertices than the sphere); `TimeglassSceneCache.partCapacity` 256, `init(level:partCap:)`,
`snapshot(schedule:tick:tier:budget:)`. Values `TimeglassVerdictShape`, `TimeglassSceneRecords`,
`TimeglassLevelMeshes`, `TimeglassSceneText` (`flags(_:)` only; every integer list of the records is joined by the
shared `CurriculumText.joined`, so the target depends on VisualCoreSimulation; analyze A3); extension
`TimeglassSceneSnapshot.recordsText`. Installed, beyond the frozen names (internal, not used by the tests' API): the
cache's stored `level`, `fingerprint`, `partMeshes` (the `MeshCache`) and `levelMeshes` (per detail row), and its
helpers `planned(schedule:tick:tier:budget:)`, `rowParts(row:tick:records:)`, `cached(row:kind:pendulum:value:_:)`
(the key below) and `levelEntry(_:)` (`levelBuilds` grows on a row's first use).

The parts (research D1, D2): ground = the bed alone (flat prism of 4 points); frame = the beam (bevelled box (W +
0.40) × 0.12 × 0.12, bevel 0.03, at (0, 1.90, 1.0)); marks = one `glyphShape(k, 0.30)` badge per pendulum at its mark
on the present plane (flat prism, depth 0.04, centre y 0.12); window = one rail (W + 0.20) × 0.04 × 0.08 at the
window's first tick and a second at its last when they differ; dial k, echoes k, pendulum k, cursor and verdict as
research D2. Cache key `UInt64(((row · 3 + kind) · 4 + pendulum) · 256 +
value)`, kind 0 dial, 1 echoes, 2 pendulum; value the slot-flag mask (dial, echoes) or the position (pendulum).

## §4 PendulumTimeglassExperience (iOS; 11 public entries)

```swift
#if os(iOS)
@MainActor public final class PendulumTimeglassGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int
    public init(snapshot: TimeglassSceneSnapshot)
    public func update(_ snapshot: TimeglassSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: TimeglassColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
#endif
```

`PhotonOrchardGeometryDrawing` (PhotonOrchardGeometryDrawing.swift, 196 lines) with Pendulum Timeglass's types
(installed: PendulumTimeglassGeometryDrawing.swift, 206 lines, over the shared `PartMeshDrawing<TimeglassPartKey>`;
`gpuParts` is computed from it, `{ parts.gpuParts }`, read only); colours (linear RGBA, spec §GL-still acceptance):
ground (0.16, 0.17, 0.22, 1), frame (0.55, 0.50, 0.42, 1), mark (0.92, 0.90, 0.80, 1), window (0.70, 0.70, 0.76, 1),
dial (0.80, 0.66, 0.40, 1), echo (0.50, 0.62, 0.86, 1), pendulum (0.96, 0.80, 0.50, 1), cursor (0.90, 0.90, 0.95, 1),
verdict (1.00, 0.96, 0.80, 1); clear black. Internal `TimeglassPartKey` (kind, index). Seams as Photon Orchard's
(PhotonOrchardGeometryDrawing.swift:58–70): `failSetupForTesting`, `failAfterBuildsForTesting` under `#if DEBUG ||
VISUALCORE_AUTOMATION`, `partBuilds` (read only). Still tests (`PendulumTimeglassStillTests`, iOS only, `sim-27.2` and
`sim-26.5`): `stillsMatchTheCPUCoverage`, `releaseAndRebuild`, `failureDrawsNothingPartial` (3 tests). Scratch: the
renamed copy compiles on the macOS host as an empty module (11 public lines counted). Installed: `build-experience` exit
0 on the host (the module is empty on macOS); the iOS compile and the three tests: `sim-27` and `sim-26` exit 0, "3
tests in 1 suite" each, 10 stills equal across iOS 27.2 and 26.5. `Package.swift` (d1af1c0ca) holds the product
`PendulumTimeglassExperience` beside the scene product and the target and test target of plan §Package dependency graph,
the list of `PhotonOrchardExperienceTests`.

## §5 Probe output (`PendulumTimeglassSceneProbeTests`, prints only; `probeListsEveryPromisedField` counts the lines)

Phase 1 (pieces and the rules bound from the shared builders, before the compiler exists; `probe`):

```text
PROBE piece row=<k> bed=<v>/<t> box=… free-bob=… capsule=… shadow=… synced-ring=… contact-frame=… dial-3=…
      dial-8=… echo-sphere=… echo-box=… glyph-0=… glyph-1=… glyph-2=… glyph-3=…           (4 lines, rows 0 … 3)
PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=18 largest=<v>               (4 lines)
```

Phase 2 (through the compiler; 342 lines, `derive.py`). Kind codes in `kinds=`: `g`, `f`, `m`, `w`, `d<k>`, `e<k>`,
`p<k>`, `c`, `v`.

| Line | Count | Fields (model values) |
|---|---|---|
| `PROBE piece` | 4 | as phase 1 (research D2) |
| `PROBE rules_bound` | 4 | 24,535 / 22,547 / 15,477 / 14,233 vertices; triangles 36,488 / 33,876 / 9,688 / 8,036; largest 4,477 / 4,477 / 2,904 / 2,904 |
| `PROBE scene <id> <start\|target> tick=<t> kinds=<k,…> v0..v3=<…> t0..t3=<…> records=<16 hex> judgement=<text>` | 205 | 200 curriculum + 5 fixture scenes (fx-small `start` and its solution labelled `target`, cx-swap `start`, cx-after's solution `1\|0` labelled `target`, wide `start`) |
| `PROBE rows_sum row=<k> vertices=<v>` | 4 | 707,161 / 535,273 / 424,769 / 312,833 |
| `PROBE largest row=<k> <id> <label> vertices=<v>` | 4 | pt-093 target (6,726 / 5,150 / 4,040 / 3,032) |
| `PROBE least row=<k> <id> <label> vertices=<v>` | 4 | pt-011 start (1,638 / 1,198 / 982 / 682) |
| `PROBE still_scene <id> parts=<n> vertices=<v> keys=<n> witness-steps=<n>` | 5 | research D8 |
| `PROBE counterexample cx1 readings=8529 differ=3175 first=pt-001:0\|-:t1` | 1 | spec §Counterexamples 1 |
| `PROBE counterexample cx2 contacts=75 swaps=1 first=pt-058:contact:1:0,1s@9` | 1 | spec §Counterexamples 2 |
| `PROBE counterexample cx3 targets=100 later-contact=1 first=pt-049:synced:7:t8` | 1 | spec §Counterexamples 3 |
| `PROBE cache_keys <id> <n>` | 100 | per curriculum level, catalog order (pt-081 and pt-100 38) |
| `PROBE cache_keys total 1795` | 1 | one cache per level over its witness settings (466 in all) at their focus ticks, row 0 |
| `PROBE steps total=366 dial=366 echoes=366 pendulum=343 verdict=159 other=0` | 1 | research D7 |
| `PROBE every_tick scenes=1548 largest-row3=3032` | 1 | research D6 |
| `PROBE verdicts parts=119 of=200` | 1 | research D6 |
| `PROBE bounds lowest-y=0 highest-y=1.96 radius-min=<r> radius-max=<r>` | 1 | research D1 |
| `PROBE gaps echo=0.26 tag=0.01 shadow=0.24 dial-glyph=0.06` | 1 | research D2 |
| `PROBE memory bound-cpu=2008096 bound-gpu=1026696 largest-part-bytes=27136 bound-part-bytes=230384` | 1 | research D7, D12 |
| `PROBE records_digest <64 hex>` | 1 | `616bd199…` |
| `PROBE counts_digest <64 hex>` | 1 | `ab655c67…` |

4 + 4 + 205 + 4 + 4 + 4 + 5 + 3 + 101 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 1 = 342. The 342 lines are
`PendulumTimeglassSceneTests.promisedProbeLines` (§6, one static computed once per process, its witness part in
parallel per level); `probeListsEveryPromisedField` (in the scene suite, failing) asserts the same list, so a missing
field fails a test, not only the probe log. Line ownership: the probe prints only these 342 and `PROBE
replay-all-ms`; within it `piecesAndRulesBound` prints the 240 lines that need no witness walk (every kind of the
table but `cache_keys` and `steps`, in table order) and `probeCacheAndSteps` prints the 101 `cache_keys` lines, the
`steps` line and `PROBE replay-all-ms` (the elapsed time of compiling all 466 witness settings at tier 3 at their
focus ticks, serially and once each, research D14); 240 + 101 + 1 = 342. The cache walk behind the `cache_keys` lines
runs inside `promisedProbeLines` and the step walk behind `steps` inside `stepRows` (§6), once per process; the probe
prints them and never walks again (analyze A1). The scene suite prints only `PROBE
scene-digest` and `PROBE scene-compile-ms`; the still tests only `PROBE still` and `PROBE still-coverage`; `PROBE
error <text>` from any of them only on a failure. `bounds` prints the radii the compiler measures (scratch: 4.853 …
10.270 over the five stills; installed, `probe-r2`: `radius-min=4.853 radius-max=10.270`); its `lowest-y` and
`highest-y` are asserted by `layoutFollowsTheLine`. Installed: `probe` (phase 1) printed the 8 phase-1 lines equal to
the model; `probe-r2` printed 343 PROBE lines, the 342 promised (every model value of the table above reproduced) and
`PROBE replay-all-ms 7152.9`, with no `PROBE error`.

## §6 Test API of agent C (internal to the test target `PendulumTimeglassSceneTests`; frozen names)

```swift
enum TimeglassSceneFixtures {
    static let fingerprints: [String: String]   // the five ids below → R03-G19-01's pins,
                                                // PendulumTimeglassLevelTests.swift:33, :34, :36, :39, :41
    static func fxSmall() throws(PendulumTimeglassError) -> PendulumTimeglassLevel    // r03-g19-fx-small
    static func cxSwap() throws(PendulumTimeglassError) -> PendulumTimeglassLevel     // r03-g19-cx-swap
    static func cxAfter() throws(PendulumTimeglassError) -> PendulumTimeglassLevel    // r03-g19-cx-after
    static func locked() throws(PendulumTimeglassError) -> PendulumTimeglassLevel     // r03-g19-locked
    static func wide() throws(PendulumTimeglassError) -> PendulumTimeglassLevel       // r03-g19-wide
    static let fxSolution: TimeglassSchedule    // [[], [], [2], [1, 2]] (PendulumTimeglassTestFixtures.swift:64)
    static let cxAfterSolution: TimeglassSchedule   // "1|0"
    static func schedule(_ holds: [[Int]]) -> TimeglassSchedule
}
struct TimeglassSweepRow: Sendable { /* id, label, tick, tier, detailRow, failure, kinds, indices, vertices,
    triangles, closure, records, recordsText, judgement, verdict, vertexCount, drawCalls, recordsDigest,
    digest (tier 3 only); no meshes */ }
struct TimeglassStepRow: Sendable { /* id, step, pendulum (the toggled one), changed (the "<kind> <index>" names of
    the parts present in only one of the two scenes or whose mesh or records differ, scene order), recordsDiffer,
    failure (a compile error of either side, or nil); row 0 at the window's first tick; analyze A1 */ }
@Suite("PendulumTimeglassScene") struct PendulumTimeglassSceneTests {   // 31 tests (plan §Parallel work)
    static let pinnedDigests: [String: String]  // keys pt-001, pt-021, pt-041, pt-061, pt-081; "RECORD" first
    static let pinnedIndices: [Int]             // [0, 20, 40, 60, 80]
    static let loaded: Result<PendulumTimeglassCurriculum, TimeglassCurriculumError>   // the catalog, once
    static let witnesses: [[TimeglassSchedule]] // 100 walks, start included: 466 settings, 366 steps
    static let sweep: [TimeglassSweepRow]       // 800 rows, once per process, in parallel
    static let tickSweep: [TimeglassSweepRow]   // 1,548 rows at row 3, once per process, in parallel
    static let stepRows: [TimeglassStepRow]     // the 366 witness steps, once per process, in parallel per level
    static let promisedProbeLines: [String]     // the 342 lines of §5, once per process (the cache walk inside)
    static func milliseconds(_ duration: Duration) -> Double
    static func checkDigest(_ id: String, _ digest: String)   // the RECORD rule's non-failing helper
}
@Suite struct PendulumTimeglassPinSetTests { @Test func noDigestIsRecord() }
@Suite("PendulumTimeglassSceneProbeTests", .serialized) struct PendulumTimeglassSceneProbeTests {
    @Test func piecesAndRulesBound()            // phase 1: 8 lines; phase 2: 240 of the 342 lines (§5)
    @Test func probeCacheAndSteps()             // phase 2: cache_keys (101), steps (1), replay-all-ms (§5)
}
```

Installed beside these (internal helpers of the scene suite, not used by the probe or the stills):
`TimeglassSceneInspection` (mismatch lines per check), `TimeglassSceneTruth` and `TimeglassVerdictTruth` (the run,
judgements and verdict written again from the Core), `TimeglassCount` and `TimeglassDetailRow` (counts and detail
rows written again). `changed` counts a records difference as well as a mesh difference (`changedParts`,
PendulumTimeglassSceneTests.swift:669–685; the frozen text said "whose mesh differs"); with that rule the step check
prints the model's counts (dial 366, echoes 366, pendulum 343, verdict 159, other 0).

The Core fixtures are internal to `PendulumTimeglassCoreTests` (`TimeglassFixtures`,
PendulumTimeglassTestFixtures.swift:37), so the five levels are literal copies (:57, :69, :86, :111, :127) with each
fingerprint pinned to R03-G19-01's. `pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never
read `sweep`, `tickSweep` or `promisedProbeLines`. `PendulumTimeglassCurriculum.load()` throws
`TimeglassCurriculumError` (PendulumTimeglassCurriculum.swift:678). The probe's second test exists from the
start of phase 2 (in phase 1 the compiler does not exist, so the file holds `piecesAndRulesBound` alone; scratch: the
cache and step runs took 50.1 s serially in debug, above the 30 s rule, research D14). It prints the `cache_keys` and
`steps` lines of `promisedProbeLines`, whose cache walk runs in parallel per level (one `TimeglassSceneCache` per
level, never shared), and times its own serial compile of the 466 settings for `PROBE replay-all-ms` (analyze A1).
Installed: 31 tests in `PendulumTimeglassSceneTests`, 1 in `PendulumTimeglassPinSetTests` and 2 in the probe
(`host-scene-r3` "34 tests in 3 suites"); the five pins are research D11's; the shared walks' measured times are in
research §Measurements at implement.
