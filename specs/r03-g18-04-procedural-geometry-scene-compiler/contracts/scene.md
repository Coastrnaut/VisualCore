# Contract: R03-G18-04 scene API

Signatures below are the public surface the gate adds. Every public declaration carries `///` documentation with
cost, determinism and failure notes (`check_documented_api.py`, `check_public_api.py --packages`). Counts use
`check_public_api.py`'s normalizer (one entry per distinct "module | kind | first line" in a module; identical lines in
one module count once). **Compiled at plan** (2026-12-26) in a scratch copy of the three packages: every signature
below built with `swift build --build-tests` (exit 0), and the counts were measured there: VisualCoreScenes +3
(6,516 → 6,519), Wavefront Weaver 222 → 292 (Scene 59 = 62 public lines of §3, three of them repeated and counted
once: `public let source: Int`, `public var text: String`, `public let tier: Int`; Experience 11), Photon Orchard 302
unchanged, 0 undocumented. Internal members are listed for the tests only and are not API.

## §1 VisualCoreScenes: `LatticeLayout` (new file `LatticeLayout.swift`)

```swift
/// The fixed lattice layout shared by the round-three lattice games: pitch 1, lattice x → world x, lattice y → world
/// −z, lattice z → world up (a proper rotation), layers lifted by `lift`; and the bed under the lattice.
public enum LatticeLayout {
    /// The world centre of `cell` in a lattice of `size`: (x − (s_x − 1) ÷ 2, lift + z, (s_y − 1) ÷ 2 − y).
    /// Total for any integers (no check). Cost: O(1). Deterministic (four IEEE 754 operations per axis).
    public static func cellCentre(_ cell: GridPoint, size: GridPoint, lift: Double) -> Vec3

    /// The bed: the closed flat prism of the rectangle ±(s_x ÷ 2 + margin) × ±(s_y ÷ 2 + margin), from y 0 to
    /// `thickness` (centre (0, thickness ÷ 2, 0)); 24 vertices, 12 triangles.
    /// - Throws: `.invalidInput` when a side is below 1 or `margin` is not finite or below 0; `Mesh.flatPrism`'s
    ///   refusal of a `thickness` that is not finite and positive. Cost: O(1). Deterministic.
    public static func bed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh
}
```

Baseline: three added lines, `VisualCoreScenes | enum | public enum LatticeLayout`, `VisualCoreScenes | func | public
static func bed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh`, `VisualCoreScenes |
func | public static func cellCentre(_ cell: GridPoint, size: GridPoint, lift: Double) -> Vec3`.

Tests (`LatticeLayoutTests.swift`, Swift Testing, five in one suite; scratch 5 of 5 pass in 0.07 s):
`cellCentreEqualsTheFormula` (bit-equal to Photon Orchard's expression for every size 1 … 4 per side and every cell:
1,000 cells), `axesAreAProperRotation` (unit steps map to +x, −z, +y; their triple product is +1),
`bedEqualsTheFlatPrism` (bit-equal positions and the same `Mesh.digest` as the direct `Mesh.flatPrism` call),
`bedSpansTheMarginAndIsClosed` (24 / 12, extent ±(s ÷ 2 + margin), y 0 … thickness, validates closed), `refusals`
(side 0, margin −0.1, NaN and +∞, thickness 0 throw `.invalidInput`).

## §2 Photon Orchard forwarding (`PhotonOrchardSceneCompiler.swift`; no API change)

At `561d3e0fe` the bodies of `cellCentre(_:_:)` (:147–151) and `groundMesh(size:)` (:416–421) become:

```swift
    public static func cellCentre(_ level: PhotonOrchardLevel, _ cell: GridPoint) -> Vec3 {
        LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: layerLift)
    }
    static func groundMesh(size: GridPoint) throws(MeshError) -> Mesh {
        try LatticeLayout.bed(size: size, margin: groundMargin, thickness: groundThickness)
    }
```

Their docs gain one sentence each ("through the shared `LatticeLayout`"); signatures, constants (:66–72) and callers
are unchanged; the lines are re-read in the newest commit touching `PhotonOrchard/` when the window opens (R03-G17-04's
close). Proof: `po-unchanged`, `po-pins`, `no-layout-copy-po`, `documented-decls-po` (302), `type-check-scan-po`.
Scratch: built and 31 tests in 3 suites passed with the five pins.

## §3 WavefrontWeaverScene (59 public entries)

```swift
public enum WavefrontPartKind: String, Sendable, CaseIterable { case ground, rocks, marks, source, shells, nodes }
public enum WavefrontColorRole: Sendable, Equatable, CaseIterable { case ground, rock, mark, source, shell, node }

public struct WavefrontSourceRecord: Sendable, Equatable {
    public let source: Int
    public let cell: GridPoint
    public let phase: Int
    public let anchored: Bool
    public let locked: Bool
    public var text: String            // "<x>,<y>,<z>p<φ>[a][l]"
}
public struct WavefrontShellRecord: Sendable, Equatable {
    public let source: Int
    public let waveNumber: Int         // k = 12 ÷ λ
    public let radii: [Int]            // numerators 12 m − φ > 0, ascending (radius = R ÷ k)
    public let facets: [Int]           // kept facets per radius
    public var text: String            // "k<k>:<R>f<n>,…"
}
public struct WavefrontScenePart: Sendable, Equatable {
    public let kind: WavefrontPartKind
    public let index: Int
    public let role: WavefrontColorRole
    public let mesh: Mesh
    public let records: String
}
public struct WavefrontSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let sphereSegments: Int
    public let tubeSides: Int
    public let oscillatorSamples: Int
    public let ringSegments: Int
    public static let table: [WavefrontSceneDetail]   // rows 0 … 3 (research D6)
}
public enum WavefrontWeaverSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int)
    case state(reason: String)         // "lists count", "cell k", "shared k", "phase k", "anchored k", "locked k"
    case budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String      // "r3-g18.scene"
}
public struct WavefrontSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String
    public let state: WeaveState
    public let tier: Int
    public let detailTier: Int
    public let parts: [WavefrontScenePart]
    public let sources: [WavefrontSourceRecord]
    public let shells: [WavefrontShellRecord]
    public let targets: [WeaveMarkState]
    public let forbidden: [WeaveMarkState]
    public let nodes: [GridPoint]
    public let intensities: [Int]
    public let judgement: String
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    public var recordsDigest: String   // SHA-256 of recordsText (internal)
    public var digest: String          // SHA-256 of "ww-scene 1\n<tier> <detailTier>\n" + parts + field + judgement
}
public enum WavefrontWeaverSceneCompiler {
    public static let layerLift: Double      // 0.70
    public static let bedMargin: Double      // 0.30
    public static let bedThickness: Double   // 0.10
    public static func cellCentre(_ level: WavefrontWeaverLevel, _ cell: GridPoint) -> Vec3
    public static func compile(_ level: WavefrontWeaverLevel, state: WeaveState,
                               tier: Int) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot
    public static func camera(_ snapshot: WavefrontSceneSnapshot) -> OrbitCamera
}
public final class WavefrontSceneCache {
    public private(set) var levelBuilds: Int
    public var partBuilds: Int               // MeshCache misses
    public init(level: WavefrontWeaverLevel)
    public func snapshot(state: WeaveState, tier: Int) throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot
}
```

Member initializers of the records, part, detail and snapshot structs are internal. Internal seams used by the tests
and the probe (not API): `compile(_:state:tier:budget:)`, `WavefrontSceneCache.init(level:partCap:)`,
`snapshot(state:tier:budget:)`, `validate`, `boardReason`, `crestShell(size:waveNumber:cell:phase:) ->
WavefrontCrestShell`, `slicePoints(extent:reach:)` (distinct points by `[Int]` equality, ordered by the shared
`ConvexHull2D.hull` of their (u₀, u₁) projection; research D4), `worldOffset`, `shellsMesh(_:centre:)`,
`facetSlab(_:normal:)`,
`sourceMesh`, `rocksMesh`, `marksMesh`, `nodesMesh`, `role(_:)`, `closedMesh`, `cacheFailure`, `pieceMeshes(row:) ->
[(name: String, mesh: Mesh)]` (names `ground`, `rock`, `target-ring`, `forbidden-frame`, `movable-body`,
`anchored-body`, `oscillator`, `tunable-hand`, `locked-hand`, `node-bead`, `facet-3`, `facet-6`; facet-3 is the first
facet of size 4 × 4 × 4, cell (0, 0, 0), λ 2, φ 6; facet-6 a 6-point facet of λ 3, φ 3) and `rulesBoundParts(row:) ->
[WavefrontScenePart]` (12 parts, records "bound"); `recordsText`; the values `WavefrontFacet`, `WavefrontCrestShell`,
`WavefrontSceneRecords`, `WavefrontLevelMeshes`, `WavefrontSceneText` (`cell` only; the field line is the shared
`CurriculumText.joined`, so the scene target depends on `VisualCoreSimulation`).

Fail-closed order: tier → board reasons → budget lookup (`FamilyBudget.round3(.waveMathematics, tier:)`; its error →
`.tier`) → records → per row parts (`SceneMeshBuild.closed`, `MeshCache`) → `SceneRowPlan.firstFitting`. Cache key
`UInt64((((row · 2 + kind) · 4 + source) · 64 + cellIndex) · 12 + phase)`, kind 0 source, 1 shells.

## §4 WavefrontWeaverExperience (iOS; 11 public entries)

```swift
#if os(iOS)
@MainActor public final class WavefrontWeaverGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int
    public init(snapshot: WavefrontSceneSnapshot)
    public func update(_ snapshot: WavefrontSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: WavefrontColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
#endif
```

`PhotonOrchardGeometryDrawing` (PhotonOrchardGeometryDrawing.swift) with Wavefront Weaver's types; colours (linear
RGBA): ground (0.18, 0.20, 0.26, 1), rock (0.40, 0.38, 0.36, 1), mark (0.92, 0.92, 0.86, 1), source (0.96, 0.78, 0.46,
1), shell (0.46, 0.72, 0.96, 1), node (1.00, 0.98, 0.86, 1). Internal `WavefrontPartKey` (kind, index). Internal
seams for the still tests, as Photon Orchard's (PhotonOrchardGeometryDrawing.swift:58–70): `var
failSetupForTesting: Bool` and `var failAfterBuildsForTesting: Int?` (forwarding to `PartMeshDrawing`) under
`#if DEBUG || VISUALCORE_AUTOMATION`, and `var partBuilds: Int` (read only, unconditional). Still tests
(`WavefrontWeaverStillTests`, iOS only, run only on `sim-27.2` and `sim-26.5`): `stillsMatchTheCPUCoverage`,
`releaseAndRebuild`, `failureDrawsNothingPartial` (3 tests).

## §5 Probe output (`WavefrontWeaverSceneProbeTests`, prints only; `probeListsEveryPromisedField` counts the lines)

Phase 1 (pieces and the rules bound from the shared builders, before the compiler exists; `probe`):

```text
PROBE piece row=<k> ground=<v>/<t> rock=… target-ring=… forbidden-frame=… movable-body=… anchored-body=…
      oscillator=… tunable-hand=… locked-hand=… node-bead=… facet-3=… facet-6=…          (4 lines, rows 0 … 3)
PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=12 largest=<v>               (4 lines)
```

Phase 2 (through the compiler; 340 lines, `derive.py`). Kind codes in `kinds=`: `g`, `r`, `m`, `s<k>`, `w<k>`, `n`.

| Line | Count | Fields (model values) |
|---|---|---|
| `PROBE piece` | 4 | as phase 1 (research D2) |
| `PROBE rules_bound` | 4 | 18,532 / 12,436 / 10,724 / 6,604; largest 6,080 / 3,392 / 3,392 / 1,472 |
| `PROBE scene <id> <start\|target> kinds=<k,…> v0..v3=<…> t0..t3=<…> records=<16 hex> judgement=<text>` | 204 | 200 curriculum + 4 fixture scenes (fx-small `start` and its solution labelled `target`, cx-coherence `start`, cube `start`) |
| `PROBE rows_sum row=<k> vertices=<v>` | 4 | 552,009 / 367,969 / 298,593 / 180,017 |
| `PROBE largest row=<k> <id> <label> vertices=<v>` | 4 | ww-084 target (5,687 / 3,895 / 3,247 / 2,085) |
| `PROBE least row=<k> <id> <label> vertices=<v>` | 4 | ww-019 start (949 / 603 / 457 / 243) |
| `PROBE still_scene <id> parts=<n> vertices=<v> keys=<n> witness-steps=<n>` | 5 | research D8 |
| `PROBE counterexample cx1 fractional=55 l4=40 l6=15 ww-082=k2:5f8 vertices=240 triangles=128` | 1 | spec §Counterexamples 1 |
| `PROBE counterexample cx2 losing=190 facets=1796 flat=60` | 1 | spec §Counterexamples 2 |
| `PROBE counterexample cx3 equal=603 troughs=66` | 1 | spec §Counterexamples 3 |
| `PROBE cache_keys <id> <n>` | 100 | per curriculum level, catalog order (ww-099 12) |
| `PROBE cache_keys total 584` | 1 | the sum (one cache run per level over its start and witness settings at tier 3) |
| `PROBE steps total=415 moves=285 turns=130 source-own=415 shells-both=377 shells-flip=17 shells-none=21 nodes=273 marks=211` | 1 | research D7 |
| `PROBE shells max-vertices=612 max-triangles=312 radii=6 facets=28 crest-cells=32` | 1 | research D4 |
| `PROBE facets points=3..6 min-area=0.024056 min-edge=0.235702` | 1 | research D4 |
| `PROBE crest cells=5431 on-facet=5431 own-phase0=85` | 1 | research D4 |
| `PROBE edges gap-hand=0.0100 gap-oscillator=0.0487 gap-crest=0.1150 wall-reach=0.0087` | 1 | research D1, D2 |
| `PROBE records_digest <64 hex>` | 1 | `bc5fd415…` |
| `PROBE counts_digest <64 hex>` | 1 | `d58c69f3…` |

4 + 4 + 204 + 4 + 4 + 4 + 5 + 3 + 101 + 1 + 1 + 1 + 1 + 1 + 1 + 1 = 340. The 340 lines are
`WavefrontWeaverSceneTests.promisedProbeLines` (§6), printed by the probe in this order; `probeListsEveryPromisedField`
(in the scene suite, failing) asserts the same list, so a missing field fails a test, not only the probe log. Line
ownership: the probe prints only these 340 and `PROBE replay-all-ms`; the scene suite prints only `PROBE
scene-digest` and `PROBE scene-compile-ms`; the still tests only `PROBE still` and `PROBE still-coverage`; `PROBE
error <text>` from any of them only on a failure.

## §6 Test API of agent C (internal to the test target `WavefrontWeaverSceneTests`; frozen names)

```swift
enum WavefrontSceneFixtures {
    static let fxSmallFingerprint: String       // R03-G18-01's pin, WavefrontWeaverLevelTests.swift:34
    static let cxCoherenceFingerprint: String   // :36
    static let cubeFingerprint: String          // :42
    static func fxSmall() throws(WavefrontWeaverError) -> WavefrontWeaverLevel       // r03-g18-fx-small
    static func cxCoherence() throws(WavefrontWeaverError) -> WavefrontWeaverLevel   // r03-g18-cx-coherence
    static func cube() throws(WavefrontWeaverError) -> WavefrontWeaverLevel          // r03-g18-cube
    static func cubeTwin() throws(WavefrontWeaverError) -> WavefrontWeaverLevel      // cube, certifiedImpossible: false
    static let cubeRocks: [[Int]], cubeTargets: [[Int]], cubeForbidden: [[Int]]
    static let fxSmallSolution: WeaveState      // [[0, 0, 1], [2, 2, 0]], phases [4, 0] (fixtures :69)
    static let fxSmallWitness: [WeaveMove]      // s1 +y, s1 +y, s1 +1, s1 +1 (WavefrontWeaverReplayTests.swift:146)
}
struct WavefrontSweepRow: Sendable { /* id, label, tier, detailRow, failure, kinds, indices, vertices, triangles,
    closure, records, recordsText, judgement, vertexCount, drawCalls, recordsDigest, digest (tier 3 only);
    no meshes */ }
@Suite("WavefrontWeaverScene") struct WavefrontWeaverSceneTests {   // 29 tests (plan §Parallel work)
    static let pinnedDigests: [String: String]  // keys ww-001, ww-021, ww-041, ww-061, ww-081; "RECORD" first
    static let pinnedIndices: [Int]             // [0, 20, 40, 60, 80]
    static let loaded: Result<WavefrontWeaverCurriculum, WeaveCurriculumError>   // the catalog, once
    static let witnesses: [[WeaveState]]        // 100 walks, start included: 515 states
    static let sweep: [WavefrontSweepRow]       // 800 rows, once per process, in parallel
    static let promisedProbeLines: [String]     // the 340 lines of §5, once per process
    static func milliseconds(_ duration: Duration) -> Double
    static func checkDigest(_ id: String, _ digest: String)   // the RECORD rule's non-failing helper
}
@Suite struct WavefrontWeaverPinSetTests { @Test func noDigestIsRecord() }
@Suite("WavefrontWeaverSceneProbeTests", .serialized) struct WavefrontWeaverSceneProbeTests {
    @Test func piecesAndRulesBound()            // phase 1: 8 lines; phase 2: the 340 lines
    // @Test func probeReplayAllCost()          // only if the phase-2 test passes 30 s (plan §Host)
}
```

The Core fixtures are internal to `WavefrontWeaverCoreTests`, so these are literal copies under the scene names above
(WavefrontWeaverTestFixtures.swift:62, :69, :82, :131–148, :150), each fingerprint pinned to R03-G18-01's.
`pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read `sweep` or `promisedProbeLines`.
`WavefrontWeaverCurriculum.load()` throws `WeaveCurriculumError` (WavefrontWeaverCurriculum.swift:686).
