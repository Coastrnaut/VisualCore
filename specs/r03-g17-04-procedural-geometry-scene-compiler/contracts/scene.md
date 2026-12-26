# Contract: R03-G17-04 scene API (as installed)

Signatures below are the public surface the gate adds, reconciled with the installed sources on 2026-12-26 (T-038;
lift commit `c5bd6e3c7`, scene `c1b2ce99d`, probe phase 2 `52ee78dae`, experience `53453a4c5`). Every public
declaration carries `///` documentation with cost, determinism and failure notes (`check_documented_api.py`,
`check_public_api.py --packages`). Counts use `check_public_api.py`'s normalizer (one entry per distinct "module |
kind | first line" in a module; identical lines in one module count once): Scene 66, Experience 11, first measured on
the drafted lines in a scratch tree and confirmed on the installed files by `documented-decls` ("public declarations:
302; undocumented: 0" = 225 + 66 + 11). Internal members are listed for the tests only and are not API.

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

Installed as written (the doc adds that the marks are the caller's and that a shape outside 0 … 2 is drawn as the
diamond, the `default` branch). Baseline: one added line, `VisualCoreScenes | func | public static func hueGlyph(_
glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2]`; 6,512 → 6,513 declarations, 6,513 → 6,514 file
lines (header included); `api` printed "public declarations: 6513; undocumented: 0" and PASS.
Tests (`MeshOutlineHueGlyphTests.swift`, Swift Testing, five in one suite; `host-shared` 5 tests in 1 suite,
`host-visualcore-scenes` 826 tests in 81 suites): `equalsTheDirectPolarCalls` (bit-equal points for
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

As installed (`c5bd6e3c7`; no newer commit under `ColorVaults/` at T-006, so the base stayed `a3b068ee9`): the hue
branch is :339–340, the function :329–341, its doc :323–328 with the added sentence at the end of :325, the call site
now :356 and the mark row :361–365 (both 16 lines up, unedited). `cv-unchanged` 28 tests in 3 suites with the five
pinned scene digests, `cv-pins` exit 0 (lines 202–206 equal to `a3b068ee9`), `no-glyph-copy-cv` lists the file,
`documented-decls-cv` "public declarations: 303; undocumented: 0".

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
(detail and snapshot) and `public var text: String` (three records). Installed exactly so (`PhotonOrchardScene.swift`:
the kinds, roles, records, part, detail, error and snapshot; `PhotonOrchardSceneCompiler.swift`: the compiler and the
cache): 44 `public let` lines (43 distinct), 8 `public var` lines (6 distinct), 4 enums, 6 structs, 1 class, 5 funcs
and 1 init give 66. Every record, part, detail and snapshot type has an internal memberwise `init`, so only the
compiler makes them. `snapshot.boundsCentre` / `boundsRadius` are `MeshBounds.sphere(enclosing:)` of the part meshes;
`camera(_:)` is `SphereFraming.authoredCamera(centre:radius:)` of them. `compile` builds through a fresh
`PhotonSceneCache`, so a cache snapshot equals `compile` bit for bit.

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
builders as `compile`. As installed: the pieces sit on synthetic placements at (0, 0.70, 0) (ground of a 1 × 1 × 1
lattice; badge-min is hue 3, a triangle with 1 mark, badge-max hue 2, a circle with 3 marks; tube-p0, -p1, -p8 a
staircase chain of 0, 1 and 8 bends; crown full), the rules bound on placements one pitch apart (ground of a 5 × 5 × 5
lattice), its records "bound"; both throw `.tier(row)` for a row outside 0 … 3. The per-kind part builders are
internal and not frozen (listed below). `PhotonSceneCache` reaches `MeshCache.mesh(for:build:)` (`rethrows` over an
untyped closure, MeshCache.swift:65), so the typed builder error leaves that call as `any Error`: the call sits in a
`do` with a plain `catch` (never `catch let … as`; research D7) whose error goes to `prismFailure(_:prism:)`, which
throws `.mesh(part: "prism <k>", reason:)` with the inner `.mesh` reason when the error is a scene error (`as?`) and
the error's description otherwise; it cannot fire on valid input (D13).

Further internal declarations as installed (not frozen; for the tests and the seams):

```swift
extension PhotonOrchardSceneCompiler {
    static let family: RenderFamily                        // .chromaticLogic
    // shape constants (world units): leafOuter 0.40, leafInner 0.18, leafLobes 5, leafDepth 0.30, lanternSize 0.44,
    // lanternBevel 0.08, badgeRadius 0.16, badgeThickness 0.04, emitterBadgeLift 0.27, fruitBadgeLift 0.30,
    // markRadius 0.03, markPitch 0.09, markGap 0.01, prismRadius 0.30, prismHeight 0.50, pointerReach 0.40,
    // pointerRadius 0.07, pointerCube 0.13, pointerBevel 0.03, crystalRadius 0.24, crystalSegments 3,
    // tubeRadius 0.05, face 0.30, elbowInset 0.10, outFace 0.50, crownDrop 0.07, crownInner 0.30, crownOuter 0.36,
    // crownTall 0.14, crownLow 0.05, crownShare 0.6, crownSectors 6, prismKeysPerRow 48
    static func validate(_:setting:tier:) throws(PhotonOrchardSceneError)  // research D5 order
    static func boardReason(_:setting:) -> String?         // "directions count", "direction <k>", "pinned <k>"
    static func gridPoint(_ cell: [Int]) -> GridPoint      // (−1, −1, −1) for a list of another length
    static func axis(_ raw: Int) -> LatticeAxis            // raw modulo 6
    static func chain(_:_:trace:beam:) throws(PhotonOrchardSceneError) -> PhotonDrawnChain
    static func walkLeg(_:trace:from:axis:index:part:) throws(PhotonOrchardSceneError) -> PhotonLegWalk
    static func checkEnd(_:trace:next:part:) throws(PhotonOrchardSceneError)
    static func chainPoints(start:bends:end:elbowSamples:) -> [Vec3]
    static func groundMesh(size:), leafMesh(centre:), foliageMesh(_:), lanternMesh(centre:detail:),
        badgeMeshes(centre:lift:hue:detail:) -> [Mesh], emittersMesh(_:detail:), prismBodyMesh(centre:),
        pointerMesh(at:adjustable:detail:), prismMesh(centre:axis:pinned:detail:), crystalMesh(centre:),
        fruitsMesh(_:detail:), beamMesh(_:detail:), crownMesh(centre:bruised:detail:), flaresMesh(_:detail:)
        // each throws(MeshError) -> Mesh unless noted
    static func role(_ kind: PhotonPartKind) -> PhotonColorRole
    static func closedMesh(_:index:_:) throws(PhotonOrchardSceneError) -> Mesh   // SceneMeshBuild.closed
    static func prismFailure(_ error: any Error, prism: Int) -> PhotonOrchardSceneError
    static func records(_:setting:) throws(PhotonOrchardSceneError) -> PhotonSceneRecords
    static func groundText(_:), foliageText(_:), emittersText(_:), fruitsText(_:), flaresText(_:) -> String
    static func piece(_:_:), boundPart(_:index:_:), staircasePoints(bends:detail:) -> [Vec3]
}
enum PhotonLegKey: Hashable { case pair(Set<GridPoint>); case out(GridPoint, LatticeAxis) }
struct PhotonLegWalk { let last: GridPoint; let object: PhotonObject?; let next: Int; func key(from:axis:) }
struct PhotonBend: Sendable, Equatable { let centre: Vec3; let incoming, outgoing: LatticeAxis }
struct PhotonPlacedHue: Sendable, Equatable { let centre: Vec3; let hue: Int }
struct PhotonCrown: Sendable, Equatable { let centre: Vec3; let bruised: Bool }
struct PhotonSceneRecords: Sendable, Equatable { setting, beams, chains, prisms, fruits, reached, judgement }
struct PhotonLevelMeshes { let ground: Mesh; let foliage: Mesh?; let emitters: Mesh; let fruits: Mesh }
enum PhotonSceneText { joined(_:separator:), letter(_:), cell(_:) }      // PhotonOrchardScene.swift
// PhotonSceneCache internals: static let prismCapacity = 192; let level, fingerprint, emitterCentres,
// prismCentres, fruitCentres, leafCentres, groundText, foliageText, emittersText, prismMeshes: MeshCache;
// var levelMeshes: [Int: PhotonLevelMeshes]; static func centres(_:_:); func snapshot(setting:tier:budget:),
// planned(setting:tier:budget:), rowParts(row:records:), prismEntry(prism:direction:detail:), levelEntry(_:)
```

(The block abbreviates parameter lists; the full signatures are in the two source files.)

Fail-closed order (`compile` and `snapshot`, as installed): `.tier` (outside 0 … 3) → `.setting(reason: "directions
count")` → `.setting(reason: "direction <k>")` → `.setting(reason: "pinned <k>")` (`validate`) → the tier's
`FamilyBudget.round3` lookup (its error maps to `.tier`; the public overload only) → the records and drawn chains
(`records`, `.mesh(part: "beam <e>", …)`) → per detail row from the requested tier, the row's parts and its batch plan
through `SceneRowPlan.firstFitting` (a part `.mesh(part: "<kind> <index>", …)`, `.budget(tier:vertices:)` past row
3, another plan error `.mesh(part: "scene", …)`). Nothing is read from the field or built before the checks pass; no
partial snapshot.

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

Internal: `struct PhotonPartKey: Hashable, Sendable` (`kind`, `index`: the prism or emitter index, 0 for the single
parts), the key of the shared `PartMeshDrawing<PhotonPartKey>`; the seams `failSetupForTesting: Bool` and
`failAfterBuildsForTesting: Int?` (forwarded to the shared drawing), both under `#if DEBUG || VISUALCORE_AUTOMATION`;
the counter `partBuilds: Int` (the shared drawing's, not guarded). Private state: the snapshot, the colour table per
key, the `PartMeshDrawing`, a `MemoryWarningObserver` and a black `ClearColorScene`. Compiled out on macOS (`#if
os(iOS)`), as Color Vaults' drawing. As installed: `setup` clears `failureReason` and starts the memory-warning
observer (whose handler is `releaseGPU()`); `render` resets the GL state, draws the black clear only after a failure
or at a zero size, else every part through `PartMeshDrawing.draw` with `camera(snapshot)`'s view and projection at
the context's aspect (no fog), and on a thrown draw records the reason, releases everything and draws the clear;
`teardown` releases and stops observing. No new GLSL.

Counts: `check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard` printed "public declarations: 225;
undocumented: 0" at `a3b068ee9` (Core only, `documented-decls-before`) and "public declarations: 302; undocumented:
0" after the gate (`documented-decls`, 225 + 66 + 11).

Still tests (`PhotonOrchardExperienceTests`, `@Suite(.serialized) @MainActor struct PhotonOrchardStillTests`, three
tests, iOS only): `stillsMatchTheCPUCoverage`, `releaseAndRebuild`, `failureDrawsNothingPartial`; with
`MissingPhotonLevel` (an `Error` naming a level id not in the curriculum).

## §5 Probe output (`PhotonOrchardSceneProbeTests`, prints only; `probeListsEveryPromisedField` counts the lines)

Phase 1 (pieces and the rules bound from the shared builders, before the compiler exists; `probe`, one test,
the two prefixes interleaved per row):

```text
PROBE piece row=<k> ground=<v>/<t> leaf=… lantern=… prism-body=… pointer-sphere=… pointer-cube=… crystal=…
      badge-min=… badge-max=… tube-p0=… tube-p1=… tube-p8=… crown=…        (4 lines, rows 0 … 3)
PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=17 largest=<v>  (4 lines)
```

Phase 2 (through the compiler; 336 lines, derive.py; exact forms as tasks T-017 fixes them). As installed the suite
is `@Suite("PhotonOrchardSceneProbeTests", .serialized)` with two non-failing tests: `piecesAndRulesBound` prints the
8 phase-1 lines from `pieceMeshes(row:)` and `rulesBoundParts(row:)`, compares them with the first 8 promised lines
and prints the other 328; `probeReplayAllCost` prints `PROBE replay-all-ms` (split off at T-023). `probe-r2` printed
the 336 lines with the values below, 0 `PROBE error` lines. Kind codes in `kinds=`: `g` ground, `l` foliage, `e`
emitters, `p<k>` prism k, `f` fruits, `b<e>` beam e, `c` flares.

| Line | Count | Fields |
|---|---|---|
| `PROBE piece` | 4 | as phase 1 |
| `PROBE rules_bound` | 4 | as phase 1 |
| `PROBE scene <id> <start\|target> kinds=<k,…> v0..v3=<…> t0..t3=<…> records=<16 hex> judgement=<text>` | 204 | 200 curriculum + 4 fixture scenes (fx-small `start` and its solution labelled `target`, cx-loop `start`, cube `start`) |
| `PROBE rows_sum row=<k> vertices=<v>` | 4 | 656,410 / 445,354 / 370,506 / 223,642 |
| `PROBE largest row=<k> <id> <label> vertices=<v>` | 4 | po-092 target |
| `PROBE least row=<k> <id> <label> vertices=<v>` | 4 | po-018 start |
| `PROBE still_scene <id> parts=<n> vertices=<v> keys=<n>` | 5 | research D8 (not the still tests' `PROBE still <id> <runtime> sha256=<hex>`) |
| `PROBE counterexample cx1 twice=71 po-031-cells=26 points=11` | 1 | spec §Counterexamples 1 (readings entering a cell twice over the 518 settings; po-031's start, beam 0; its tube points at detail row 0) |
| `PROBE counterexample cx2 bruised=13 with-target=5` | 1 | spec §Counterexamples 2 (bruised readings over the witness settings; those with the target hue) |
| `PROBE counterexample cx3 reversals=131 emitter=86 loop=45` | 1 | spec §Counterexamples 3 (chains ending at an undirected repeat; at an emitter; in a loop) |
| `PROBE prism_builds <id> <n>` | 100 | one per curriculum level, catalog order (po-092 16) |
| `PROBE prism_builds total 753` | 1 | the sum (one cache run per level over its start and witness settings at tier 3, row 3) |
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
| `PROBE replay-all-ms <ms>` | `probeReplayAllCost` | every witness setting (518) compiled twice at tier 3 plus its digests; printed only (research D14; 22053.221 in `probe-r2`) |
| `PROBE error <text>` | probe, phases 1 and 2; `promisedProbeLines` | only when a builder or the compiler throws, a phase-1 line differs from its promised line (`PROBE error promised line <i> differs: …`) or the replay fails; a passing run prints none (0 in `probe-r2`, `host-scene-r3`, `sim-27`, `sim-26`) |
| `PROBE scene-digest <id> <64 hex>` | `digestsArePinned` | five lines, po-001 … po-081 targets, tier 0 (RECORD rule) |
| `PROBE scene-compile-ms po-092 <ms>` | `probeCompileTimeOfTheLargestLevel` | printed only (SC-008; 11.546 in release, `compile-time`) |
| `PROBE still <id> <runtime> sha256=<hex>` | `stillsMatchTheCPUCoverage` | five per runtime, the PNG's SHA-256 (equal on 27.2 and 26.5) |
| `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>` | `stillsMatchTheCPUCoverage` | five per runtime (drawn 1.0, stray 0.0 on both) |

## §6 Test API of agent C (internal to the test target `PhotonOrchardSceneTests`; frozen names)

```swift
enum PhotonSceneFixtures {
    static let fxSmallFingerprint: String       // R03-G17-01's pin, PhotonOrchardLevelTests.swift:34
    static let cxLoopFingerprint: String        // :37
    static let cubeFingerprint: String          // :42
    static func fxSmall() throws(PhotonOrchardError) -> PhotonOrchardLevel   // r03-g17-fx-small
    static func cxLoop() throws(PhotonOrchardError) -> PhotonOrchardLevel    // r03-g17-cx-loop
    static func cube() throws(PhotonOrchardError) -> PhotonOrchardLevel      // r03-g17-cube, certified impossible
    static func cubeTwin() throws(PhotonOrchardError) -> PhotonOrchardLevel  // certifiedImpossible: false
    static let fxSmallSolution: PhotonSetting   // directions [1, 2, 5, 3]; Core's fxSolution (fixtures :73)
    static let fxSmallWitness: [DialTurn]       // 5 turns; Core's fxWitness (fixtures :76)
    static let cubeLeaves: [[Int]]              // the cube's 16 leaves, stored order
    static func cubeLevel(certifiedImpossible: Bool) throws(PhotonOrchardError) -> PhotonOrchardLevel
    static func turns(_ controls: [Int], _ directions: [Int]) -> [DialTurn]
}
struct PhotonSceneInspection: Sendable { /* the mismatch lines of one scene by group: keys, ground, foliage,
    emitters, prisms, fruits, beams, flares, records, bounds; var all */ }
struct PhotonSweepRow: Sendable { /* id, label, entryIndex, tier, detailRow, failure, kinds, indices, vertices,
    triangles, closure, lowest, highest, records, recordsText, judgement, vertexCount, drawCalls, recordsDigest,
    digest (tier 3 only; empty at tiers 0 … 2), inspection; var triangleCount; no meshes */ }
@Suite("PhotonOrchardScene") struct PhotonOrchardSceneTests {   // 28 tests
    static let pinnedDigests: [String: String]  // keys po-001, po-021, po-041, po-061, po-081 (pinned, below)
    static let pinnedIndices: [Int]             // [0, 20, 40, 60, 80]
    static let loaded: Result<PhotonOrchardCurriculum, PhotonCurriculumError>   // the catalog, once per process
    static let witnesses: [[PhotonSetting]]     // 100 walks, start included: 518 settings
    static let sweep: [PhotonSweepRow]          // 800 rows, computed once per process, in parallel
    static let promisedProbeLines: [String]     // the 336 lines of §5, computed once per process
    static func milliseconds(_ duration: Duration) -> Double   // read by the probe
    static func checkDigest(_ id: String, _ digest: String)     // the RECORD rule's non-failing helper
    final class LineBox: @unchecked Sendable    // lines from worker threads under an NSLock
}
@Suite struct PhotonOrchardPinSetTests { @Test func noDigestIsRecord() }
```

The five pins as installed (`pinnedDigests`, written after the two agreeing RECORD runs `host-scene` and
`host-scene-a2`): po-001 `d184b58c…`, po-021 `364b930d…`, po-041 `e7168d44…`, po-061 `af44a177…`, po-081
`f7d5e6f0…` (64 hex each in the file); every later host and simulator run printed the same five.

The Core fixtures are internal to `PhotonOrchardCoreTests`, so these are literal copies under the scene names above
(PhotonOrchardTestFixtures.swift:64, :73, :76, :100, :161), each fingerprint pinned to R03-G17-01's
(PhotonOrchardLevelTests.swift:34, :37, :42). `pinnedDigests`, `pinnedIndices` and
`probeCompileTimeOfTheLargestLevel` never read `sweep` or `promisedProbeLines`.
