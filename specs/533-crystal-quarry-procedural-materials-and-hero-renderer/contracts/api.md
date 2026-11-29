# API contract: R02-G24-03 (CrystalQuarryCore presentation and CrystalQuarryExperience)

Every new public name carries `///` documentation. Modelled one for one on feature 523's contract.

```swift
public enum CrystalQuarryPalette { /* the 27 colours of clarification Q2 as Vec4 */ public static let hex: [String] }
                                                         // ["#05070B", "#2B2F36", "#2BD98B", "#FF4F7B", "#141821"]
public struct CrystalQuarryTier: Sendable, Equatable, Hashable { public let name: String; public let index: Int
    public let bevelSegments, sparkle, dust, glowShells: Int
    public static let all: [CrystalQuarryTier]; public static func of(_ index: Int) -> CrystalQuarryTier }
public struct CrystalQuarrySceneSnapshot: Sendable, Equatable {
    public let level: CrystalQuarryLevel; public let stage: CrystalQuarryStage; public let plan: CrystalQuarryPlan
    public let selected: CrystalQuarryPlane; public let report: CrystalQuarryReport
    public let failure: CrystalQuarryFailure?; public let fitScale: Double; public let actionsLeft: Int
    public let budget: Int; public let levelNumber: Int; public let liftFraction: Double; public let time: Double
    public init(play: CrystalQuarryPlay, liftFraction: Double, levelNumber: Int, time: Double)
    public var isWon: Bool { get }
    public var isCommitted: Bool { get }                      // stage won, failed or result
    public func pieceOf(_ cell: CrystalQuarryCell) -> CrystalQuarryCell   // the report's piece name
    public func isLifted(_ piece: CrystalQuarryCell) -> Bool  // in the report's `lifted`
    public func isSupported(_ piece: CrystalQuarryCell) -> Bool          // in the report's `supported`
    public func isExposed(node: Int) -> Bool                  // in the report's `exposedNodes`
    public func isExposed(seam: Int) -> Bool                  // in the report's `exposedSeams`
    public var largestChunk: Int { get }                      // most cells; ties lowest index
    public var fractureEdges: [CrystalQuarryEdge] { get }     // unit edges between pieces of one chunk
    public var chunkEdges: [CrystalQuarryEdge] { get } }      // unit edges between chunks
public struct CrystalQuarryEdge: Sendable, Hashable { public let a, b: CrystalQuarryCell } // a < b, neighbours
public struct CrystalQuarryCamera: Sendable, Equatable { public let eye, target: SIMD3<Double>
    public let fovY, aspect, near, far: Double; public let viewProjection: Mat4 }
public struct CrystalQuarryReferencePoint: Sendable, Equatable {
    public enum Kind: Int, Sendable, CaseIterable {
        case largestChunk, gem, criticalRing, selectedPlane, fracture, lifted, gaugeMargin, actionsBar }
    public let kind: Kind; public let index: Int; public let centre: SIMD3<Double> }
public enum CrystalQuarrySceneGeometry {
    public static let slabWidth, slabHeight: Double      // 1.9, 1.5
    public static let eye, lookAt, boxLow, boxHigh: SIMD3<Double>   // (0, −3.2, 1.6), (0, 0, 0.75), box of Q1
    public static let aspectRange: ClosedRange<Double>   // 0.4 … 2.5
    public static let ghostLift, fullLift: Double        // 0.05, 0.45
    public static func fitScale(width: Int, height: Int) -> Double   // min(1.9 / W, 1.5 / H)
    public static func centre(_ cell: CrystalQuarryCell, width: Int, height: Int, scale: Double) -> SIMD3<Double>
                                                         // front-face centre, y = −0.2
    public static func lift(_ snapshot: CrystalQuarrySceneSnapshot) -> Double   // 0.05 playing, 0.45 · f committed
    public static func camera(aspect: Double) -> CrystalQuarryCamera
    public static func referencePoints(_ snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryReferencePoint]
    public static func board(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier) -> Mesh
    public static func glow(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier) -> Mesh }
public enum CrystalQuarryShaders { public static let boardVertex, boardFragment, glowVertex, glowFragment: String
    public static let uniformSlots: [String: Int] }
public enum CrystalQuarryExperienceRule {
    public static let notWhole: String                   // "r02-g24.not-whole"
    public static let plane: String }                    // "r02-g24.plane"
public enum CrystalQuarryRestoreRefusal: Error, Equatable, Sendable { /* damaged payload, level, trace */ }
public struct CrystalQuarryExperienceCore: ExperienceCore, Equatable {   // the shared contract (as Erosion Painter)
    public static let experienceID: String              // "r02-g24.crystal-quarry"
    public static let digestDomain: String              // "r02-g24.crystal-quarry.v1"
    public static let schemaVersion: Int                 // 1
    public static let actionIDs: [String]                // plane.select, plane.rotate, cell.split, plan.unsplit,
                                                         // cell.lift, cell.unlift, quarry.commit, play.undo,
                                                         // play.redo, level.next
    public static let columnRange: ClosedRange<Int>      // 0 … 11
    public static let rowRange: ClosedRange<Int>         // 0 … 9
    public static let planeRange: ClosedRange<Int>       // 0 … 15
    public static let liftSeconds: Double                // 0.5
    public static var qualityTiers: Int { get }          // 3; names level-0 … level-2 in qualityProfile
    public private(set) var levelNumber: Int; public private(set) var play: CrystalQuarryPlay
    public static let certifiedCandidates: [Int]         // each R02-G24-02 witness's `skipped`, copied at
                                                         // implementation
    public func liftFraction(time: Double, reduceMotion: Bool) -> Double   // research R11
    public mutating func noteShown(time: Double)         // sets committedAt after the first committed snapshot
    public func snapshot(time: Double, reduceMotion: Bool) -> CrystalQuarrySceneSnapshot
    public var snapshotForRendering: CrystalQuarrySceneSnapshot { get } }  // time 0, f = 1 when committed
// Experience (iOS): CrystalQuarryExperience (factory), CrystalQuarryPresenter (probes(_:), qualityLevels,
// tierLog, fallbackReason), CrystalQuarryBoardScene (slab scene), CrystalQuarryControls (labelled minimal panel).
```

Feature 532's names used (from its contract; implemented before this gate starts): `CrystalQuarryCatalog.levels()`,
`CrystalQuarryCatalog.digest(_:)`, `CrystalQuarryGenerator.generate(_:previous:)` and its internal candidate
certification `attempt(_:index:previous:profile:)` (same module), pinned catalog digest
`eae8c1a8ae29f99abd7fb1a23096ad4a792bd0038e43ee87d8ec8bb1607501ef`,
`CrystalQuarryGeneratedLevel` (`level`, `solution.actions`, `skipped`), `CrystalQuarryManifest.entries`. The pinned
catalog digest is copied into the registration's content facts at implementation.

## Names expected beyond this listing (to be recorded at convergence, as feature 523's)

- The adapter's further constants (`levelNumbers`, `wonCode`, `failedCode`), state (`openingNumber`, `qualityTier`,
  `renderTier`, `committedAt`, `liftSettled`), functions (`levelNumber(forSeed:)`, `level(number:)`,
  `generated(number:)`, `certify(_:index:)`, `freshPlay(of:)`, `opening(number:)`) and the scenario statics, as Erosion
  Painter's adapter exposed at R02-G23-03.
- The snapshot's `slabWidth`, `slabHeight` and `fitScale(width:height:)`: the geometry and the gauges read them.
- `CrystalQuarryElement` (with `Kind`), `CrystalQuarryColouredMesh`, the camera's `view` and `projection`,
  `CrystalQuarrySceneGeometry.paintOrder(_:)`, `boardPart(_:tier:)`, `glowPart(_:tier:)`, `fallback(_:)`,
  `actionsBar(_:_:)`, `decorationPoints(_:tier:)`, `project(_:camera:)` and the backdrop helpers: the scene, the
  fallback renderer and the frame checks use them.
- `CrystalQuarryShaders`' board and glow uniform lists, palette constants, tuning constants and
  `glowGain(gain:limit:)`: the scene and the shader-source tests use them.
