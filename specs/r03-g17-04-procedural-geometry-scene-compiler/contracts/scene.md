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

At `a3b068ee9` lines :339–356 of `beaconOutline(target:radius:)` become:

```swift
        let glyph: HueGlyph = HueStep(wrapping: target).glyph
        return (try MeshOutline.hueGlyph(glyph, circumradius: glyphRadius * radius), glyph.marks)
```

The dark star branch (:330–338), the signature (:329), its doc (:322–328, one sentence added: "the hue outline is the
shared `MeshOutline.hueGlyph`") and the call site (:372) are unchanged. Proof: `cv-unchanged`, `cv-pins`,
`no-glyph-copy-cv` (plan §Run-checks); Color Vaults' public declarations stay 303.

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

Internal (tests and seams, not API): `compile(_:setting:tier:budget:)`; `PhotonSceneCache.init(level:prismCap:)`;
`drawnChain(_:_:beam:) -> PhotonDrawnChain`; the per-kind part builders and `rulesBoundParts(row:)` (17 synthetic
parts, spec.md:201–202: 4 emitters, 8 prisms with the cube pointer, 6 fruits, 16 leaves, every badge a circle with 3
marks, every beam bending at all 8 prisms, 6 crowns); `recordsText`.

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

Phase 2 (through the compiler; 336 lines, derive.py):

| Line | Count | Fields |
|---|---|---|
| `PROBE piece` | 4 | as phase 1 |
| `PROBE rules_bound` | 4 | as phase 1 |
| `PROBE scene <id> <start\|target> kinds=<k,…> v0..v3=<…> t0..t3=<…> records=<16 hex> judgement=<text>` | 204 | 200 curriculum + 4 fixture scenes (fx-small start and solution, cx-loop, cube) |
| `PROBE rows_sum row=<k> vertices=<v>` | 4 | 656,410 / 445,354 / 370,506 / 223,642 |
| `PROBE largest row=<k> <id> <label> vertices=<v>` | 4 | po-092 target |
| `PROBE least row=<k> <id> <label> vertices=<v>` | 4 | po-018 start |
| `PROBE still_scene <id> parts=<n> vertices=<v> keys=<n>` | 5 | research D8 (not the still tests' `PROBE still <id> <runtime> sha256=<hex>`) |
| `PROBE counterexample <cx1\|cx2\|cx3> …` | 3 | spec §Counterexamples |
| `PROBE prism_builds <id> <n>` | 101 | 100 levels + total 753 |
| `PROBE beam_ends emitter=100 fruit=383 leaf=23 loop=45 out=407` | 1 | 518 settings |
| `PROBE records_digest <64 hex>` | 1 | `487de9e7…` |
| `PROBE counts_digest <64 hex>` | 1 | `ee5a696d…` |

`probeListsEveryPromisedField` (in the scene suite, failing) asserts the same 336-line list from the sweep, so a
missing field fails a test, not only the probe log.
