# Contract: R03-G17-04 scene API (proposed)

Signatures below are the public surface the gate adds. Every public declaration carries `///` documentation with
cost, determinism and failure notes (`check_documented_api.py`, `check_public_api.py --packages`). Counts use
`check_public_api.py`'s normalizer (one entry per distinct "module | kind | first line" in a module; identical lines
in one module count once): measured for these drafted first lines in a scratch tree on 2026-12-26 (Scene 66,
Experience 11). Internal members are listed for the tests only and are not API.

## §1 VisualCoreScenes: `MeshOutline.hueGlyph` (new file `MeshOutline+HueGlyph.swift`)

```swift
extension MeshOutline {
    /// The closed counter-clockwise outline of a colour-free hue glyph: shape 0 a 12-gon from π / 2 (a circle),
    /// 1 a triangle from π / 2, 2 a square from π / 4, 3 a diamond from π / 2, every vertex at `circumradius`.
    /// Exactly `polar(radii: Array(repeating: circumradius, count: n), samples: 1, from: a)`.
    /// Throws `.invalidInput` when `circumradius` is not finite and positive. Cost: O(12). Deterministic.
    public static func hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2]
}
```

Baseline: one added line, `VisualCoreScenes | func | public static func hueGlyph(_ glyph: HueGlyph, circumradius:
Double) throws(MeshError) -> [Vec2]`; 6,512 → 6,513 declarations, 6,513 → 6,514 file lines (header included).
Tests (`MeshOutlineHueGlyphTests.swift`, Swift Testing, about five): `equalsTheDirectPolarCalls` (bit-equal points for
the 4 shapes × 3 marks of all 12 `HueStep`s at circumradii 0.16 and 0.219488 · 0.30), `countsAndStartAngles` (12, 3,
4, 4 points; first point angle π / 2, π / 2, π / 4, π / 2 within 1e-12), `outlinesAreCounterClockwise`,
`flatPrismsAreClosed` (`Mesh.flatPrism` of each outline validates closed), `refusals` (0, −0.1, NaN, +∞ throw
`.invalidInput`; no outline).

## §2 Color Vaults adoption (`ColorVaultsSceneCompiler.swift`, internal; no API change)

At `a3b068ee9` lines :339–356 of `beaconOutline(target:radius:)` become (the lines are re-read in the adoption's base,
the newest commit touching `Packages/ExperiencesRound03/ColorVaults` when the install window opens, tasks T-006):

```swift
        let glyph: HueGlyph = HueStep(wrapping: target).glyph
        return (try MeshOutline.hueGlyph(glyph, circumradius: glyphRadius * radius), glyph.marks)
```

The dark star branch (:330–338), the signature (:329), its doc (:323–328; :322 is blank; one sentence added: "the hue
outline is the shared `MeshOutline.hueGlyph`"), the call site (:372) and the mark row (:377–381) are unchanged.
Proof: `cv-unchanged`, `cv-pins`, `no-glyph-copy-cv` (plan §Run-checks); Color Vaults' public declarations stay 303.

## §3 PhotonOrchardScene (66 public entries: 4 enum, 6 struct, 1 class, 5 func, 1 init, 43 let, 6 var)

```swift
public enum PhotonPartKind: String, Sendable, CaseIterable {
    case ground, foliage, emitters, prism, fruits, beam, flares
}
public enum PhotonColorRole: Sendable, Equatable, CaseIterable {
    case ground, foliage, emitter, prism, fruit, beam, flare
}
public struct PhotonBeamRecord: Sendable, Equatable {
    public let emitter: Int
    public let cells: Int
    public let end: BeamEnd
    public let finalHue: Int
    public let bends: [Int]
    public var text: String { get }            // "<cells>><end text>h<finalHue>:<bends joined by ,>"
}
public struct PhotonPrismRecord: Sendable, Equatable {
    public let prism: Int
    public let cell: GridPoint
    public let direction: Int
    public let shift: Int
    public let pinned: Bool
    public let entries: Int
    public var text: String { get }            // "<x>,<y>,<z>:d<direction>s<shift>[#]:<entries>"
}
public struct PhotonFruitRecord: Sendable, Equatable {
    public let fruit: Int
    public let target: Int
    public let state: FruitState
    public let arrivals: [Int]
    public var text: String { get }            // "<i>:h<target><r|d|b>[<arrivals joined by ,>]"
}
public struct PhotonScenePart: Sendable, Equatable {
    public let kind: PhotonPartKind
    public let index: Int
    public let role: PhotonColorRole
    public let mesh: Mesh
    public let records: String
}
public struct PhotonSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let bevelSegments: Int
    public let sphereSegments: Int
    public let tubeSides: Int
    public let elbowSamples: Int
    public let crownSteps: Int
    public static let table: [PhotonSceneDetail]   // research D6, rows 0 … 3
}
public enum PhotonOrchardSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int)
    case setting(reason: String)
    case budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String { get }       // "r3-g17.scene"
}
public struct PhotonSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String
    public let setting: PhotonSetting
    public let tier: Int
    public let detailTier: Int
    public let parts: [PhotonScenePart]
    public let beams: [PhotonBeamRecord]
    public let prisms: [PhotonPrismRecord]
    public let fruits: [PhotonFruitRecord]
    public let judgement: String
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    public var recordsDigest: String { get }
    public var digest: String { get }
}
public enum PhotonOrchardSceneCompiler {
    public static let cellPitch: Double          // 1.0
    public static let layerLift: Double          // 0.70
    public static let groundMargin: Double       // 0.30
    public static let groundThickness: Double    // 0.10
    public static func cellCentre(_ level: PhotonOrchardLevel, _ cell: GridPoint) -> Vec3
    public static func axisVector(_ axis: LatticeAxis) -> Vec3
    public static func compile(_ level: PhotonOrchardLevel, setting: PhotonSetting,
                               tier: Int) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot
    public static func camera(_ snapshot: PhotonSceneSnapshot) -> OrbitCamera
}
public final class PhotonSceneCache {
    public private(set) var levelBuilds: Int
    public var prismBuilds: Int { get }
    public init(level: PhotonOrchardLevel)
    public func snapshot(setting: PhotonSetting,
                         tier: Int) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot
}
```

The `compile` and `snapshot` declarations are wrapped after `setting: PhotonSetting,`: the baseline records the first
line only, as measured. Enum cases are not counted by the tool. Identical lines that count once: `public let tier: Int`
(detail and snapshot) and `public var text: String` (three records).

Internal (tests and seams, not API; frozen names of tasks.md §Frozen name list, written exactly so):

```swift
extension PhotonOrchardSceneCompiler {
    static func compile(_ level: PhotonOrchardLevel, setting: PhotonSetting, tier: Int,
                        budget: FamilyBudget) throws(PhotonOrchardSceneError) -> PhotonSceneSnapshot
    static func drawnChain(_ level: PhotonOrchardLevel, _ setting: PhotonSetting,
                           beam: Int) throws(PhotonOrchardSceneError) -> PhotonDrawnChain
    static func tubePoints(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, chain: PhotonDrawnChain,
                           detail: PhotonSceneDetail) -> [Vec3]
    static func pieceMeshes(row: Int) throws(PhotonOrchardSceneError) -> [(name: String, mesh: Mesh)]
    static func rulesBoundParts(row: Int) throws(PhotonOrchardSceneError) -> [PhotonScenePart]
}
struct PhotonDrawnChain: Sendable, Equatable {
    let legs: [PhotonChainLeg]
    let bends: [Int]
    let stop: PhotonChainStop
}
struct PhotonChainLeg: Sendable, Equatable {
    let from: GridPoint
    let axis: LatticeAxis
    let to: GridPoint?
}
enum PhotonChainStop: Sendable, Equatable {
    case object(GridPoint)
    case out(GridPoint, LatticeAxis)
    case `repeat`(prism: Int)                     // written `.repeat(prism: k)` at a use site
}
// PhotonSceneCache (the class of the public block): internal init(level: PhotonOrchardLevel, prismCap: Int)
extension PhotonSceneSnapshot {
    var recordsText: String { get }
}
```

`pieceMeshes(row:)` returns the 13 pieces of the probe's `PROBE piece` line in its field order (ground, leaf,
lantern, prism-body, pointer-sphere, pointer-cube, crystal, badge-min, badge-max, tube-p0, tube-p1, tube-p8, crown);
`rulesBoundParts(row:)` the 17 synthetic parts (spec.md:201–204: 4 emitters, 8 prisms with the cube pointer, 6 fruits,
16 leaves, every badge a circle with 3 marks, every beam bending at all 8 prisms, 6 crowns), both from the same part
builders as `compile`. The per-kind part builders are internal and not frozen. `PhotonSceneCache` reaches
`MeshCache.mesh(for:build:)` (`rethrows` over an untyped closure, MeshCache.swift:65), so the typed builder error
leaves that call as `any Error`: the call sits in a `do` with a plain `catch` that throws `.mesh(part: "prism <k>",
reason: <the error's description>)` (never `catch let … as`; research D7); it cannot fire on valid input (D13).

Fail-closed order (`compile` and `snapshot`): `.tier` (outside 0 … 3) → `.setting(reason: "directions count")` →
`.setting(reason: "direction <k>")` → `.setting(reason: "pinned <k>")` → build (`.mesh(part:reason:)`) → plan
(`.budget(tier:vertices:)` past row 3, `.mesh(part: "scene", …)`). Nothing is built before the checks pass; no partial
snapshot.

## §4 PhotonOrchardExperience (iOS; 11 public entries)

```swift
@MainActor
public final class PhotonOrchardGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public init(snapshot: PhotonSceneSnapshot)
    public func update(_ snapshot: PhotonSceneSnapshot)
    public func releaseGPU()
    public nonisolated static func color(_ role: PhotonColorRole) -> Vec4
    public func setup(_ context: RenderContext) throws
    public func resize(_ context: RenderContext)
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)
}
```

Internal: `PhotonPartKey` (kind, index), seams `failSetupForTesting`, `failAfterBuildsForTesting`, counter
`partBuilds`. Compiled out on macOS (`#if os(iOS)`), as Color Vaults' drawing.

Counts: `check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard` prints "public declarations: 225;
undocumented: 0" at `a3b068ee9` (Core only); after the gate 225 + 66 + 11 = 302, undocumented 0.

## §5 Probe output (`PhotonOrchardSceneProbeTests`, prints only; `probeListsEveryPromisedField` counts the lines)

Phase 1 (pieces and the rules bound from the shared builders, before the compiler exists):

```text
PROBE piece row=<k> ground=<v>/<t> leaf=… lantern=… prism-body=… pointer-sphere=… pointer-cube=… crystal=…
      badge-min=… badge-max=… tube-p0=… tube-p1=… tube-p8=… crown=…        (4 lines, rows 0 … 3)
PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=17 largest=<v>  (4 lines)
```

Phase 2 (through the compiler; 336 lines, derive.py; exact forms as tasks T-017 fixes them):

| Line | Count | Fields |
|---|---|---|
| `PROBE piece` | 4 | as phase 1 |
| `PROBE rules_bound` | 4 | as phase 1 |
| `PROBE scene <id> <start\|target> kinds=<k,…> v0..v3=<…> t0..t3=<…> records=<16 hex> judgement=<text>` | 204 | 200 curriculum + 4 fixture scenes (fx-small start and solution, cx-loop, cube) |
| `PROBE rows_sum row=<k> vertices=<v>` | 4 | 656,410 / 445,354 / 370,506 / 223,642 |
| `PROBE largest row=<k> <id> <label> vertices=<v>` | 4 | po-092 target |
| `PROBE least row=<k> <id> <label> vertices=<v>` | 4 | po-018 start |
| `PROBE still_scene <id> parts=<n> vertices=<v> keys=<n>` | 5 | research D8 (not the still tests' `PROBE still <id> <runtime> sha256=<hex>`) |
| `PROBE counterexample cx1 twice=71 po-031-cells=26 points=11` | 1 | spec §Counterexamples 1 (readings entering a cell twice over the 518 settings; po-031's start, beam 0; its tube points) |
| `PROBE counterexample cx2 bruised=13 with-target=5` | 1 | spec §Counterexamples 2 (bruised readings over the witness settings; those with the target hue) |
| `PROBE counterexample cx3 reversals=131 emitter=86 loop=45` | 1 | spec §Counterexamples 3 (chains ending at an undirected repeat; at an emitter; in a loop) |
| `PROBE prism_builds <id> <n>` | 100 | one per curriculum level, catalog order (po-092 16) |
| `PROBE prism_builds total 753` | 1 | the sum (one cache run per level over its witness at tier 3, row 3) |
| `PROBE beam_ends emitter=100 fruit=383 leaf=23 loop=45 out=407` | 1 | 518 settings |
| `PROBE records_digest <64 hex>` | 1 | `487de9e7…` |
| `PROBE counts_digest <64 hex>` | 1 | `ee5a696d…` |

The 336 lines are `PhotonOrchardSceneTests.promisedProbeLines` (§6), printed by the probe in this order (4 + 4 + 204 +
4 + 4 + 4 + 5 + 3 + 100 + 1 + 1 + 1 + 1 = 336). `probeListsEveryPromisedField` (in the scene suite, failing) asserts
the same list (count per prefix and the asserted values of tasks T-017), so a missing field fails a test, not only the
probe log.

Printed outside the 336 (never counted by `probeListsEveryPromisedField`):

| Line | Where | Fields |
|---|---|---|
| `PROBE replay-all-ms <ms>` | probe, phase 2 | every witness setting (518) compiled twice at tier 3 plus its digests; printed only (research D14) |
| `PROBE error <text>` | probe, phases 1 and 2 | only when a builder or the compiler throws; a passing run prints none |
| `PROBE scene-digest <id> <64 hex>` | `digestsArePinned` | five lines, po-001 … po-081 targets, tier 0 (RECORD rule) |
| `PROBE scene-compile-ms po-092 <ms>` | `probeCompileTimeOfTheLargestLevel` | printed only (SC-008) |

## §6 Test API of agent C (internal to the test target `PhotonOrchardSceneTests`; frozen names)

```swift
enum PhotonSceneFixtures {
    static func fxSmall() throws(PhotonOrchardError) -> PhotonOrchardLevel   // r03-g17-fx-small
    static func cxLoop() throws(PhotonOrchardError) -> PhotonOrchardLevel    // r03-g17-cx-loop
    static func cube() throws(PhotonOrchardError) -> PhotonOrchardLevel      // r03-g17-cube, certified impossible
    static func cubeTwin() throws(PhotonOrchardError) -> PhotonOrchardLevel  // certifiedImpossible: false
    static let fxSmallSolution: PhotonSetting   // directions [1, 2, 5, 3]; Core's fxSolution (fixtures :73)
    static let fxSmallWitness: [DialTurn]       // 5 turns; Core's fxWitness (fixtures :76)
}
struct PhotonSweepRow: Sendable { /* id, label, tier, detail row, part kinds and indices, per-part vertices,
    triangles and closure result, position extremes, records text, recordsDigest, digest; no meshes */ }
extension PhotonOrchardSceneTests {
    static let pinnedDigests: [String: String]  // keys po-001, po-021, po-041, po-061, po-081
    static let pinnedIndices: [Int]             // [0, 20, 40, 60, 80]
    static let sweep: [PhotonSweepRow]          // 800 rows, computed once per process
    static let promisedProbeLines: [String]     // the 336 lines of §5, computed once per process
}
```

The Core fixtures are internal to `PhotonOrchardCoreTests`, so these are literal copies under the scene names above
(PhotonOrchardTestFixtures.swift:64, :73, :76, :100, :161), each fingerprint pinned to R03-G17-01's
(PhotonOrchardLevelTests.swift:34, :37, :42). `pinnedDigests`, `pinnedIndices` and
`probeCompileTimeOfTheLargestLevel` never read `sweep` or `promisedProbeLines`.
