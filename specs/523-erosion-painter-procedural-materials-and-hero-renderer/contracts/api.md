# API contract: R02-G23-03 (ErosionPainterCore presentation and ErosionPainterExperience)

Every new public name carries `///` documentation. Modelled one for one on feature 513's contract.

```swift
public enum ErosionPainterPalette { /* the 26 colours of clarification Q2 as Vec4 */ public static let hex: [String] }
                                                         // ["#070A1C", "#E2532D", "#2EE6D6", "#3A2350", "#1C1030"]
public struct ErosionPainterTier: Sendable, Equatable, Hashable { public let name: String; public let index: Int
    public let subdivisions, dashFactor, rainStreaks, particles, glowShells: Int; public let bevelled: Bool
    public static let all: [ErosionPainterTier]; public static func of(_ index: Int) -> ErosionPainterTier }
public struct ErosionPainterSceneSnapshot: Sendable, Equatable {
    public let level: ErosionPainterLevel; public let arrangement: ErosionPainterArrangement
    public let report: ErosionPainterReport; public let epochsRun: Int; public let shownEpoch: Int
    public let fitScale: Double; public let failure: ErosionPainterFailure?; public let stage: ErosionPainterStage
    public let actionsLeft: Int; public let budget: Int; public let levelNumber: Int; public let time: Double
    public init(play: ErosionPainterPlay, shownEpoch: Int, levelNumber: Int, time: Double)
    public var isWon: Bool { get }
    public var shownHeights: [[Int]] { get }                  // start (e = 0), epoch e + 1's start, final (e = n)
    public var shownDrains: [[ErosionPainterDrain]] { get }   // epoch 1's (e = 0), epoch e's, final (e = n)
    public var shownFlow: [[Int]] { get }                     // zeros at e = 0
    public var largestFlow: Int { get }                       // max(1, largest shown flow)
    public var sediment: [[Int]] { get }                      // Σ deposited over epochs 1 … e
    public var shownLedger: ErosionPainterLedger { get }      // Σ shown heights, reserve, Σ exported 1 … e
    public func isHeld(_ ridge: Int) -> Bool                  // shown height ≥ guard
    public func isOnTarget(_ canyonCell: Int) -> Bool         // drain = target, |height − target| ≤ tolerance
    public var isBasinDry: Bool { get } }                     // no basin pit with flow > 0 in epoch e
public struct ErosionPainterCamera: Sendable, Equatable { public let eye, target: SIMD3<Double>
    public let fovY, aspect, near, far: Double; public let viewProjection: Mat4 }
public struct ErosionPainterReferencePoint: Sendable, Equatable {
    public enum Kind: Int, Sendable, CaseIterable {
        case gridCentre, highestTop, outlet, ridge, basin, cloud, streak, ledgerMargin, actionsBar }
    public let kind: Kind; public let index: Int; public let centre: SIMD3<Double> }
public enum ErosionPainterSceneGeometry {
    public static let boardSide: Double                  // 1.9
    public static let eye, lookAt, boxLow, boxHigh: SIMD3<Double>   // (0, −2.3, 3.0), (0, −0.2, 0.35), box of Q1
    public static let aspectRange: ClosedRange<Double>   // 0.4 … 2.5
    public static let cloudAltitude: Double              // 1.42
    public static func fitScale(width: Int, height: Int) -> Double   // 1.9 / max(W, H)
    public static func centre(_ cell: ErosionPainterCell, width: Int, height: Int, scale: Double) -> SIMD3<Double>
    public static func topZ(_ height: Int, floor: Int) -> Double     // 0.02 + 0.02 · min(h − floor, 64)
    public static func camera(aspect: Double) -> ErosionPainterCamera
    public static func referencePoints(_ snapshot: ErosionPainterSceneSnapshot) -> [ErosionPainterReferencePoint]
    public static func board(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier) -> Mesh
    public static func glow(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier) -> Mesh }
public enum ErosionPainterShaders { public static let boardVertex, boardFragment, glowVertex, glowFragment: String
    public static let uniformSlots: [String: Int] }
public enum ErosionPainterExperienceRule {
    public static let notWhole: String                   // "r02-g23.not-whole"
    public static let epoch: String }                    // "r02-g23.epoch"
public enum ErosionPainterRestoreRefusal: Error, Equatable, Sendable { /* damaged payload, level, trace */ }
public struct ErosionPainterExperienceCore: ExperienceCore, Equatable {   // the shared contract (as Mycelium Architect)
    public static let experienceID: String              // "r02-g23.erosion-painter"
    public static let digestDomain: String              // "r02-g23.erosion-painter.v1"
    public static let schemaVersion: Int                 // 1
    public static let actionIDs: [String]                // cell.raise, cell.lower, cell.spillway, cell.rain,
                                                         // cell.clear, erosion.run, play.undo, play.redo,
                                                         // level.next, erosion.show
    public static let cellRange: ClosedRange<Int>        // 0 … 15
    public static let epochRange: ClosedRange<Int>       // 0 … 32
    public static var qualityTiers: Int { get }          // 3; names level-0 … level-2 in qualityProfile
    public private(set) var levelNumber: Int; public private(set) var play: ErosionPainterPlay
    public private(set) var shownEpoch: Int
    public static let certifiedCandidates: [Int]         // each R02-G23-02 witness's `skipped`
    public func snapshot(time: Double) -> ErosionPainterSceneSnapshot
    public var snapshotForRendering: ErosionPainterSceneSnapshot { get } }
// Experience (iOS): ErosionPainterExperience (factory), ErosionPainterPresenter (probes(_:), qualityLevels,
// tierLog, fallbackReason), ErosionPainterBoardScene (terrain scene), ErosionPainterControls (labelled minimal panel).
```

## Names expected beyond this listing (to be recorded at convergence, as feature 513's T-R02G2203-015)

- The adapter's further constants (`levelNumbers`, `wonCode`, `failedCode`), state (`openingNumber`, `qualityTier`,
  `renderTier`), functions (`levelNumber(forSeed:)`, `level(number:)`, `generated(number:)`, `freshPlay(of:)`,
  `opening(number:)`) and the scenario statics, as Mycelium Architect's adapter exposed at R02-G22-03.
- The snapshot's `boardSide` and `fitScale(width:height:)`: the geometry and the gauges read them.
- `ErosionPainterElement` (with `Kind`), `ErosionPainterColouredMesh`, the camera's `view` and `projection`,
  `ErosionPainterSceneGeometry.paintOrder(_:)`, `boardPart(_:tier:)`, `glowPart(_:tier:)`, `fallback(_:)`,
  `actionsBar(_:_:)`, `project(_:camera:)` and the backdrop helpers: the scene, the fallback renderer and the frame
  checks use them.
- `ErosionPainterShaders`' board and glow uniform lists, palette constants, tuning constants and
  `glowGain(gain:limit:)`: the scene and the shader-source tests use them.
