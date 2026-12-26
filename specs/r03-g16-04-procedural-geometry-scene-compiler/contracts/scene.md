# Contract: shared sector ring, Gradient Locksmith adoption, ColorVaultsScene and ColorVaultsExperience (R03-G16-04)

Every public declaration has `///` documentation giving its range, cost and determinism; internal declarations carry
`///` with their cost too (read at reconcile, 2026-12-25: every declaration listed below as installed). Errors use
typed throws; a typed-throws call is caught with a plain `catch` (never `catch let … as`). Test literals use loops,
not nested closure literals (type-check scan). No test kit or seam is public; seams are internal and used through
`@testable import`.

## 1. MeshPlacement+SectorRing.swift (VisualCoreScenes, agent A)

```swift
extension Mesh {
    /// research D0: S = heights.count sectors around `base`; sector j is spoke q = (j + firstSpoke) mod S at
    /// φ_q = π/2 − 2π q ÷ S, half span h = share · (2π ÷ S) ÷ 2, the flat prism of
    /// `MeshOutline.annularSector(inner:outer:from: φ_q − h, to: φ_q + h, steps:)` of depth heights[j] centred at
    /// (base.x, base.y + heights[j] / 2, base.z); merged in sector order. 6 S (2 steps + 2) vertices,
    /// S (8 steps + 4) triangles when inner > 0 (inner 0 gives pie sectors of steps + 2 outline points, as
    /// `annularSector` documents). Throws `.invalidInput` for no sector, a non-finite base, share outside (0, 1] or
    /// firstSpoke outside 0 ..< S (in that order); the outline, prism and merge errors pass through.
    public static func sectorRing(around base: Vec3, inner: Double, outer: Double, heights: [Double],
                                  share: Double, firstSpoke: Int, steps: Int) throws(MeshError) -> Mesh
}
```

- The angle and half-span expressions are written exactly as `Double.pi / 2 - 2 * Double.pi * Double(q) /
  Double(S)` and `share * (2 * Double.pi / Double(S)) / 2`; the centre as `Vec3(base.x, base.y + heights[j] / 2,
  base.z)`. The doc states that a share of 1 makes neighbouring sectors touch (callers keep share < 1 for a closed
  merged ring).
- API baseline: exactly one new declaration line, `VisualCoreScenes | func | public static func sectorRing(around
  base: Vec3, inner: Double, outer: Double, heights: [Double],`. At 8e14dc566 (unchanged at 15a86aab1) the file has
  6,511 lines: a one-line `#` header and 6,510 declaration lines, each a distinct "module | kind | text" entry
  ("public declarations: 6510"). After the lift: 6,511 declarations ("public declarations: 6511"), 6,512 file lines;
  the reviewed diff is +1 / −0.
- Tests (`Tests/VisualCoreScenesTests/MeshSectorRingTests.swift`, agent A; `@Suite struct MeshSectorRingTests`,
  six tests, measured in `host-shared` as 6 tests in 1 suite):
  - `equalsTheDirectCalls`: for S in 3 … 12, firstSpoke 0 ..< S, share 0.9, 0.3 and 0.8, steps 1 … 4, bases (0, 0, 0)
    and (1.5, 0.28, −2.25) and alternating heights 0.06 / 0.18: `digest` equal to `Mesh.merged` of the direct
    `annularSector` + `flatPrism` calls written in the test with Gradient Locksmith's expressions;
  - `countsFollowTheFormula`: 6 S (2 steps + 2) vertices, S (8 steps + 4) triangles (S 12, steps 4: 720, 432);
  - `validatesClosed`: share 0.8 and 0.9 rings validate with closure required, 0 boundary edges;
  - `hueZeroPointsNorth`: sector 0 of firstSpoke 0 has its outline centroid at (base.x, ·, base.z − r) direction
    within 1e-12, sectors run clockwise seen from above;
  - `toothBaseIsExact`: `(0.17 - 0.06 / 2) + 0.06 / 2 == 0.17`, and a ring with base y 0.14 and heights 0.06 equals
    the direct teeth centred at y 0.17 (digest);
  - `refusals`: `[]` heights, a NaN base, share 0, −0.1, 1.1 and NaN, firstSpoke −1 and S each throw `.invalidInput`;
    a height 0 and inner ≥ outer throw the builders' `.invalidInput`.

## 2. Gradient Locksmith adoption (lead)

`GradientLocksmithSceneCompiler.wheelMesh` (GradientLocksmithSceneCompiler.swift:197–239) becomes:

```swift
var meshes: [Mesh] = [try Mesh.sectorRing(around: Vec3(0, 0, 0), inner: inner, outer: inner + ringWidth,
                                          heights: Array(repeating: depth, count: sectors), share: blockShare,
                                          firstSpoke: offset, steps: detail.arcSteps)]
// .free: append the handle sphere as today
// .geared:
meshes.append(try Mesh.sectorRing(around: Vec3(0, toothCentre - toothDepth / 2, 0), inner: inner + toothInner,
                                  outer: inner + toothOuter, heights: Array(repeating: toothDepth, count: sectors),
                                  share: toothShare, firstSpoke: offset, steps: 1))
return try Mesh.merged(meshes)
```

The locals `sectorAngle`, `blockHalf`, `toothHalf` go; `outlineAngle` stays (LockPartCodes uses it). Proof:
`gl-unchanged`, then `check_package_manifest.py --experience r03-g06.gradient-locksmith --write` and `manifest-gl`.
As installed: drafted by agent A, installed by the lead (wheelMesh −21 / +7 lines); `gl-unchanged` 208 tests in 17
suites with the five pinned scene digests unchanged, `gl-pins` and `manifest-gl` exit 0 (only the compiler's hash
moved).

## 3. ColorVaultsScene target (agent B; its tests agent C)

Exact public declaration lines (one per line, as written; the counts below depend on it). Dedup note:
`check_public_api.py` counts distinct "module | kind | text" lines, so a repeated line in one module counts once.

`Scene/ColorVaultsScene.swift`:

```swift
public enum VaultPartKind: String, Sendable, CaseIterable {          // vault, gate, lights, targets, clashes
public enum VaultColorRole: Sendable, Equatable, CaseIterable {      // vault, gate, light, target, clash
public struct VaultChamberRecord: Sendable, Equatable {
    public let chamber: Int                                          // 0 ..< n
    public let parent: Int?                                          // nil for chamber 0
    public let depth: Int
    public let hue: Int                                              // readout hue 0 … 11
    public let lit: Bool
    public var text: String {                                        // "<k>:<parent or ->:<depth>:<hue>:<l|d>"
public struct VaultGateRecord: Sendable, Equatable {
    public let gate: Int                                             // the chamber 1 ..< n
    public let shift: Int
    public let filterStart: Int
    public let filterWidth: Int
    public let pinned: Bool
    public let blocked: Bool                                         // parent lit and hue on the arc
    public var text: String {                                        // "<shift>,<start>,<width>,<0|1>,<0|1>"
public struct VaultTargetRecord: Sendable, Equatable {
    public let chamber: Int
    public let target: Int                                           // stored 0 … 11 or 12
    public let holds: Bool                                           // readout.chambers[k].targetHolds == true
    public var text: String {                                        // "<k>:<target>:<0|1>"
public struct VaultScenePart: Sendable, Equatable {
    public let kind: VaultPartKind
    public let index: Int                                            // the chamber for gates, else 0
    public let role: VaultColorRole
    public let mesh: Mesh
    public let records: String                                       // research D3
public struct VaultSceneDetail: Sendable, Equatable {
    public let tier: Int
    public let arcSteps: Int
    public let sphereSegments: Int
    public let capsuleSegments: Int
    public let bevelSegments: Int
    public let tubeSides: Int
    public let pathSamples: Int
    public static let table: [VaultSceneDetail] = [                  // 4 rows, research D4
public enum ColorVaultsSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    // case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int), mesh(part: String, reason: String)
    public var reasonCode: String {                                  // "r3-g16.scene"
public struct VaultSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String
    public let setting: VaultSetting
    public let tier: Int
    public let detailTier: Int                                       // ≥ tier
    public let parts: [VaultScenePart]
    public let chambers: [VaultChamberRecord]
    public let gates: [VaultGateRecord]
    public let lights: [Int]                                         // lit inner chambers in order
    public let targets: [VaultTargetRecord]
    public let clashes: [[Int]]                                      // the judgement's clashing walls
    public let judgement: String                                     // judge(level, setting).canonicalText
    public let vertexCount: Int
    public let drawCalls: Int
    public let boundsCentre: Vec3
    public let boundsRadius: Double
    public var recordsDigest: String {                               // research D3, equals the model
    public var digest: String {                                      // research D3
```

`Scene/ColorVaultsSceneCompiler.swift`:

```swift
public enum ColorVaultsSceneCompiler {
    public static let vaultRadius: Double = 4.0
    public static let childShare: Double = 0.38
    public static let childOffset: Double = 0.5
    public static let floorStep: Double = 0.14
    public static let floorThickness: Double = 0.10
    public static func layout(_ level: ColorVaultsLevel) -> [VaultRoom] {          // research D1
    public static func hueAngle(_ hue: Int) -> Double {                            // π/2 − 2π hue ÷ 12
    public static func compile(_ level: ColorVaultsLevel, setting: VaultSetting,
                               tier: Int) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
    static func compile(_:setting:tier:budget:)       // internal: step-down tests with a given FamilyBudget
    public static func camera(_ snapshot: VaultSceneSnapshot) -> OrbitCamera {      // SphereFraming of the bounds
public struct VaultRoom: Sendable, Equatable {
    public let chamber: Int
    public let x: Double
    public let z: Double
    public let radius: Double
    public let depth: Int
    public let bottom: Double
    public let top: Double
public struct VaultSceneCache: Sendable {
    public private(set) var levelBuilds: Int = 0
    public private(set) var gateBuilds: Int = 0
    public init(level: ColorVaultsLevel) {
    init(level: ColorVaultsLevel, gateCap: Int)       // internal seam (research D6); the public init uses 256
    public mutating func snapshot(setting: VaultSetting,
                                  tier: Int) throws(ColorVaultsSceneError) -> VaultSceneSnapshot {
```

Internal declarations as installed (no public line; each with `///` and its cost):

- `ColorVaultsScene.swift`: one memberwise `init` per record, part, detail row and snapshot type (only the compiler
  and `VaultSceneDetail.table` build them).
- `ColorVaultsSceneCompiler`: `family` (`.chromaticLogic`), `tileCount` 12 and the shape constants `ringInner` 1.04,
  `ringOuter` 1.12, `pointerRing` 1.08, `tileShare` 0.8, `openHeight` 0.06, `filterHeight` 0.18, `pointerLift` 0.07,
  `pointerRadius` 0.06, `pointerCube` 0.12, `pointerBevel` 0.03, `tubeRadius` 0.06, `tubeStart` 0.04, `tubeLift`
  0.02, `archBase` 0.25, `archScale` 0.5, `glyphRadius` 0.30, `starInner` 0.12, `glyphThickness` 0.05, `glyphLift`
  0.40, `markGap` 0.01, `markRadius` 0.05, `markPitch` 0.14, `clashRadius` 0.03, `clashLift` 0.30, `clashStep` 0.01
  (research D2); `compile(_:setting:tier:budget:)`; `validate(_:setting:tier:)`, `boardReason(_:setting:)` (D5);
  the part builders `vaultMesh(_:)`, `tileHeights(_:gate:radius:)`, `gateMesh(_:gate:hue:room:detail:)`,
  `lightPath(_:chamber:rooms:samples:)`, `lightsMesh(_:lit:rooms:detail:)`, `beaconOutline(target:radius:)`,
  `targetsMesh(_:rooms:detail:)`, `clashesMesh(_:rooms:detail:)`, each `throws(MeshError)` and not validated
  itself; `role(_:)`, `closedMesh(_:index:_:)` (through `SceneMeshBuild.closed`); `records(_:setting:)` and the
  text helpers `joined(_:separator:)`, `vaultText(_:)`, `targetsText(_:)`, `clashesText(_:)`.
- `struct VaultRecords` {chambers, gates, lights, targets, clashes, judgement}: one field read per snapshot.
- `VaultRoom.init(chamber:x:z:radius:depth:bottom:top:)` (only `layout(_:)` builds rooms).
- `VaultSceneCache`: `struct LevelEntry` {vault, targets}, `struct GateKey` {row, gate, hue}, `static let
  gateCapacity` 256, the stored `level`, `fingerprint`, `rooms`, `gateCap`, `levelMeshes`, `gateMeshes`,
  `gateOrder` (per row, oldest first), `cachedGateCount(row:)`, `snapshot(setting:tier:budget:)`,
  `planned(setting:tier:budget:)`, `rowParts(row:records:)`, `gateEntry(gate:hue:detail:)`, `levelEntry(_:)`.

Test declarations as installed (`SceneTests/ColorVaultsSceneTests.swift`, agent C; `@testable import
ColorVaultsScene`):

- `enum VaultSceneFixtures`: `fxSmallFingerprint`, `cxClashFingerprint`, `dozenFingerprint` (R03-G16-01's pins,
  `ColorVaultsLevelTests.swift:33`, `:34`, `:38`); `fxSmall()` (`r03-g16-fx-small`), `cxClash()` and its physical twin
  `cxClashTwin()` through `cxClashLevel(certifiedImpossible:)` (`r03-g16-cx-clash`), `dozen()` (`r03-g16-dozen`),
  each literal copied from `ColorVaultsTestFixtures.swift`; `rulesMaximum()` (`r03-g16-rules-max`).
- `struct VaultSceneInspection` (mismatch lines by check), `struct VaultSweepRow` (one compiled scene without its
  meshes; `digest` filled at tier 3 only).
- `@Suite("ColorVaultsScene") struct ColorVaultsSceneTests`: `static let sweep` (the 800 scenes, built once per
  process), `pinnedDigests` (the five values of research D11), `pinnedIndices` [0, 20, 40, 60, 80] and 25 tests
  (plan §Parallel work and ownership); `@Suite struct ColorVaultsPinSetTests` with `noDigestIsRecord`.

Rules:

- **Validation:** research D5; the first bad value throws; nothing is built before it passes.
- **Parts:** vault 0, gate 1 … n − 1, lights 0 (when L > 0), targets 0, clashes 0 (when C > 0); names "<kind>
  <index>" in `.mesh(part:reason:)`; every part through `SceneMeshBuild.closed`; rows through
  `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget: try FamilyBudget.round3(.chromaticLogic, tier:), …)`.
- **Shapes:** research D2 (sector ring, dial mark, polar prisms, Bézier tube, capsule); no private copy of a shared
  builder, the coverage mask, the part drawing or a regular polygon.
- **Records:** research D3, read from `ColorVaultsField.readout`, `lit`, `judge` (and `physicalJudge` for the
  clashes of a `certifiedImpossible` level).
- **Equality:** a cache snapshot equals `compile`; compiling never changes the play state.
- **Counts:** ColorVaults' public declarations go from 218 to exactly 303 (+74 Scene, +11 Experience), 0
  undocumented (`documented-decls`, `check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults`); the
  74 Scene lines are 4 enums, 8 structs, 5 functions, 1 init, 50 lets (44 distinct instance lets, 6 static) and 6 vars
  (`text` once, `reasonCode`, `recordsDigest`, `digest`, `levelBuilds`, `gateBuilds`). Measured 2026-12-25
  (`documented-decls`): "public declarations: 303; undocumented: 0" (218 + 74 Scene + 11 Experience).

## 4. ColorVaultsExperience target (agent D)

`Experience/ColorVaultsGeometryDrawing.swift` (iOS only, `#if os(iOS)`; internal `VaultPartKey` {kind, index}):

```swift
@MainActor
public final class ColorVaultsGeometryDrawing: RenderScene {
    public private(set) var failureReason: String?
    public var gpuParts: Int { parts.gpuParts }
    public init(snapshot: VaultSceneSnapshot) {
    public func update(_ snapshot: VaultSceneSnapshot) {                // rebuilds only parts whose mesh changed
    public func releaseGPU() {                                          // also on a memory warning
    public nonisolated static func color(_ role: VaultColorRole) -> Vec4 {
    public func setup(_ context: RenderContext) throws {
    public func resize(_ context: RenderContext) {}
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
    public func teardown(_ context: RenderContext) {
}
```

11 public lines, the shape of `StandingWaveGardenGeometryDrawing` at R03-G10-04 (commit 263c01177): internal seams
`failSetupForTesting`, `failAfterBuildsForTesting`, `partBuilds` and `renderer(_:_:)` (the renderer of part (kind,
index), or nil); private `snapshot`, `colors`, `parts` (`PartMeshDrawing<VaultPartKey>`), `memoryWarnings`,
`clearScene`, `hand(_:)` and `fail(_:)`. A failed setup, build or draw sets `failureReason`, releases every GPU copy
and draws only the clear colour until the next `setup`.

Stills (`ExperienceTests/ColorVaultsStillTests.swift`, `@Suite(.serialized) @MainActor struct ColorVaultsStillTests`,
`@testable import ColorVaultsExperience`): research D7; `stillsMatchTheCPUCoverage`, `releaseAndRebuild` (release,
memory warning, `RenderHost.recreateContext()`), `failureDrawsNothingPartial`; constants `size` 256, `stillIDs`,
`blackThreshold` 8, `leastDrawn` 0.95, `mostStray` 0.02; the error `MissingVaultLevel` for a still level absent from
the curriculum; prints `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n>
drawn <r> stray <r>`; PNGs only under `VC_WRITE_STILLS`. Measured on iOS 27.2 and 26.5: 3 still tests pass, covered
12,995 … 13,102, drawn 1.0, stray 0.0; the 10 PNGs hash equal on both runtimes.

## 5. Probe output (FR-R03G1604-010, lead)

`SceneTests/ColorVaultsSceneProbeTests.swift`, non-failing; phase 1 (before the compiler, shared shapes only, one
test, `probe`), then phase 2, which replaced it (through the compiler, `probe-r2`). As installed (phase 2):
`@Suite("ColorVaultsSceneProbeTests") struct ColorVaultsSceneProbeTests` with `@testable import ColorVaultsScene`
and two tests: `piecesAndRulesMaximum` builds the pieces with the compiler's internal part builders on its own
`layout`, from two small literal levels made by `pieceLevel(id:chambers:target:)` (`r03-g16-probe-pieces`, three
chambers with a circle target; `r03-g16-probe-star`, two chambers with a dark target) and the tile helper
`tile(_:detail:)`, and the rules maximum from `VaultSceneFixtures.rulesMaximum()`; `scenesThroughTheCompiler` reads
`ColorVaultsSceneTests.sweep`, so a process that runs both suites compiles the 800 scenes once, and compiles only the
three fixtures' starts (`--filter ColorVaultsSceneTests` selects the probe too, plan §Host SwiftPM commands). Helpers
`counts(_:)`, `kinds(_:)`, `triangles(_:)`, `sceneLine(_:)`, `chambers(_:)`, `isWall(_:_:parents:)` and
`counterexamples(_:)`; a thrown error prints `PROBE error <text>`. Measured (`probe-r2`, 2026-12-25): 2 tests,
33.6 s, 334 PROBE lines, no `PROBE error`, every value below equal to the model. Lines, all space-separated integers
or hex:

- `PROBE piece row <r> tile <v> <t> gate-turn <v> <t> gate-pinned <v> <t> floor <v> <t> tube <v> <t> bar <v> <t>
  beacon-circle3 <v> <t> star <v> <t>` (both phases; model table "Pieces");
- `PROBE rules-max row <r> vertices <v> parts 15` (both phases);
- `PROBE scene <id> <start|target> parts <n> <kinds> r0 <v> <t> r1 <v> <t> r2 <v> <t> r3 <v> <t> records <16 hex>
  judge <text>` for the 200 curriculum scenes and the three fixtures (phase 2);
- `PROBE rows-sum <r> <sum>`, `PROBE largest <r> <id> <label> <v>`, `PROBE least <r> <id> <label> <v>` (phase 2);
- `PROBE still <id> parts <kind><index>:<v>/<t> …` for the five stills (phase 2);
- `PROBE counterexample 1 206 targets 103`, `… 2 44 targets 13`, `… 3 55 levels 35` (model values; phase 2, from the
  compiled records versus the shift, the own filter and every lit same-hue pair);
- `PROBE gate-builds <id> <n>` per level and `PROBE gate-builds-total 1732` (phase 2, `VaultSceneCache` at tier 3
  over the start and every witness setting);
- `PROBE records-digest-200 <hex>` and `PROBE counts-digest-200 <hex>` (phase 2, research D3).
