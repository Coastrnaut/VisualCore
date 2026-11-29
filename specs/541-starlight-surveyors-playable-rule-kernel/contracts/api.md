# API contract: R02-G25-01 (StarlightSurveyorsCore)

Every public symbol carries `///` documentation; everything a consumer does not need is `internal`. Angles are whole
5° steps, zooms are quarters, coordinates and measures are whole numbers or exact reduced fractions; indices are
0-based (numbered from 1 in words).

```swift
public enum StarlightSurveyorsError: Error, Equatable, Sendable { case level(String), action(String), budget, stage,
    stale, newerSchema(Int), malformed(String); public var reasonCode: String }
    // r02-g25.level, .action, .budget, .stage, .stale, .newer-schema, .malformed
public enum StarlightSurveyorsAxis: Int, Sendable, Codable, CaseIterable, Comparable { case x, y, z
    public var words: String { get } }                                  // "gimbal x"
public enum StarlightSurveyorsStep: Int, Sendable, Codable, CaseIterable { case down = -1, up = 1 }
public struct StarlightSurveyorsPose: Sendable, Hashable, Codable {
    public let x: Int; public let y: Int; public let z: Int; public let zoom: Int  // steps; zoom in quarters
    public init(x: Int, y: Int, z: Int, zoom: Int)
    public func angle(_ axis: StarlightSurveyorsAxis) -> Int
    public var words: String { get } }                                  // "x 30°, y −15°, z 0°, zoom 2.5×"
public struct StarlightSurveyorsStar: Sendable, Hashable, Codable {
    public let x: Int; public let y: Int; public let z: Int; public let kind: Kind
    public init(x: Int, y: Int, z: Int, kind: Kind)
    public enum Kind: Int, Sendable, Codable, CaseIterable { case plain, designated, bright
        public var words: String { get } } }                            // "star", "designated star", "bright star"
public struct StarlightSurveyorsLens: Sendable, Hashable, Codable {
    public let x: Int; public let y: Int; public let radius: Int        // 256ths of the viewport half-width
    public init(x: Int, y: Int, radius: Int) }
public struct StarlightSurveyorsPair: Sendable, Hashable, Codable { public let star: Int; public let lens: Int
    public init(star: Int, lens: Int) }
public struct StarlightSurveyorsFraction: Sendable, Hashable, Codable, Comparable {
    public let numerator: Int; public let denominator: Int              // reduced, denominator > 0
    public init(_ numerator: Int, _ denominator: Int)                   // reduces; precondition denominator != 0
    public var words: String { get } }                                  // "5/16", "0", "1"
public struct StarlightSurveyorsCamera: Sendable, Hashable { public let x: Int; public let y: Int
    public let z: Int }                                                 // right, up, forward (depth)
public enum StarlightSurveyorsEdge: String, Sendable, Codable, CaseIterable { case right, left, top, bottom }
public struct StarlightSurveyorsPairReport: Sendable, Equatable {
    public let checkpoint: Int; public let pair: Int; public let star: Int; public let lens: Int
    public let camera: StarlightSurveyorsCamera; public let projected: Bool; public let insideViewport: Bool
    public let edge: StarlightSurveyorsEdge?; public let overshoot: StarlightSurveyorsFraction?
    public let u: StarlightSurveyorsFraction?; public let v: StarlightSurveyorsFraction?
    public let n: Int; public let limit: Int                            // N and (d·r)²
    public let residual: StarlightSurveyorsFraction; public let error: StarlightSurveyorsFraction
    public let insideLens: Bool }
public struct StarlightSurveyorsGlare: Sendable, Equatable { public let checkpoint: Int; public let star: Int
    public let lens: Int; public let n: Int; public let limit: Int; public let residual: StarlightSurveyorsFraction }
public struct StarlightSurveyorsCheckpointReport: Sendable, Equatable {
    public let checkpoint: Int; public let pose: StarlightSurveyorsPose; public let locked: Bool
    public let pairs: [StarlightSurveyorsPairReport]; public let glare: [StarlightSurveyorsGlare] }
public enum StarlightSurveyorsFailure: Sendable, Hashable, Codable {
    case depth(checkpoint: Int, star: Int, depth: Int, near: Int)
    case edge(checkpoint: Int, star: Int, edge: StarlightSurveyorsEdge, overshoot: StarlightSurveyorsFraction)
    case aperture(checkpoint: Int, star: Int, lens: Int, residual: StarlightSurveyorsFraction,
        allowed: StarlightSurveyorsFraction)
    case glare(checkpoint: Int, star: Int, lens: Int, residual: StarlightSurveyorsFraction,
        allowed: StarlightSurveyorsFraction)
    case unfinished(checkpoint: Int, locked: Int, total: Int)
    public var code: String }                       // viewport (depth, edge), aperture, glare, unfinished
public struct StarlightSurveyorsReport: Sendable, Equatable {
    public let checkpoints: [StarlightSurveyorsCheckpointReport]        // one per locked checkpoint, lock order
    public let preview: StarlightSurveyorsCheckpointReport?             // current pose vs the next checkpoint
    public let failure: StarlightSurveyorsFailure?; public var wins: Bool { get } }
public enum StarlightSurveyorsSky {
    public static let scale: Int                                        // 16384
    public static let sineTable: [Int]                                  // the 19 literals of research R3
    public static func sine(_ step: Int) -> Int                         // any whole step, by symmetry
    public static func cosine(_ step: Int) -> Int                       // sine(step + 18)
    public static func basis(_ pose: StarlightSurveyorsPose) -> [[Int]] // R = Rz·Ry·Rx at scale S, rounded once
    public static func camera(_ star: StarlightSurveyorsStar, basis: [[Int]]) -> StarlightSurveyorsCamera
    public static func rounded(_ n: Int, by divisor: Int) -> Int        // half away from zero; even divisor > 0
    public static func checkpointReport(_ level: StarlightSurveyorsLevel, checkpoint: Int,
        pose: StarlightSurveyorsPose, locked: Bool) -> StarlightSurveyorsCheckpointReport
    public static func report(_ level: StarlightSurveyorsLevel, pose: StarlightSurveyorsPose,
        locks: [StarlightSurveyorsPose]) -> StarlightSurveyorsReport }  // judge: viewport, aperture, glare, unfinished
public struct StarlightSurveyorsLevel: Sendable, Equatable, Codable {
    public static let schema: Int                                       // 1
    public let id: String; public let seed: UInt64; public let difficulty: Int
    public let stars: [StarlightSurveyorsStar]; public let lenses: [StarlightSurveyorsLens]; public let near: Int
    public let zooms: [Int]; public let zoom: Int; public let start: StarlightSurveyorsPose   // start.zoom == zoom
    public let turnable: [StarlightSurveyorsAxis]; public let checkpoints: [[StarlightSurveyorsPair]]
    public let budget: Int; public let tutorial: Bool; public let fingerprint: String
    public init(id: String, seed: UInt64, difficulty: Int, stars: [StarlightSurveyorsStar],
        lenses: [StarlightSurveyorsLens], near: Int, zooms: [Int], zoom: Int, start: (x: Int, y: Int, z: Int),
        turnable: [StarlightSurveyorsAxis], checkpoints: [[StarlightSurveyorsPair]], budget: Int,
        tutorial: Bool) throws(StarlightSurveyorsError)
    public var startReport: StarlightSurveyorsReport { get }            // start pose, no locks
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel
    public func starDescription(_ star: Int, pose: StarlightSurveyorsPose,
        locks: [StarlightSurveyorsPose]) -> String
        // "star 3: designated, depth 412, upper-right quarter (5/16, 1/8); lens 2 at checkpoints 1 and 3;
        //  residual 9/65536 of 1/64 allowed"
    public func lensDescription(_ lens: Int, pose: StarlightSurveyorsPose,
        locks: [StarlightSurveyorsPose]) -> String
        // "lens 2: centre (1/4, −1/8), radius 1/8; star 3 at checkpoints 1 and 3"
    public func pairDescription(_ report: StarlightSurveyorsPairReport) -> String
        // "checkpoint 2: star 3 projects 1/4 beyond the right edge" | "star 5 depth 12, not beyond near depth 16"
    public func failureDescription(_ failure: StarlightSurveyorsFailure) -> String
        // "checkpoint 3 not locked: 2 of 3 locked"
    public func progressDescription(pose: StarlightSurveyorsPose, report: StarlightSurveyorsReport,
        actionsLeft: Int) -> String
        // "gimbal x at 30°, gimbal y at −15°, zoom 2.5×; checkpoints locked 1 of 3; actions left 4 of 11"
}
public enum StarlightSurveyorsAction: Sendable, Hashable, Codable {
    case turn(StarlightSurveyorsAxis, StarlightSurveyorsStep); case zoom(StarlightSurveyorsStep)
    case lock; case unlock; case commit }
public enum StarlightSurveyorsStage: String, Sendable, Codable, CaseIterable { case loading, tutorial, playing,
    paused, won, failed, result }
public enum StarlightSurveyorsEvent: Sendable, Equatable { case begin, dismissTutorial, pause, resume, showResult }
public struct StarlightSurveyorsRecord: Sendable, Equatable, Codable { public let schema: Int
    public let levelSeed: UInt64; public let index: Int; public let kind: Kind
    public let action: StarlightSurveyorsAction?; public let previous: String; public let next: String
    public enum Kind: String, Sendable, Codable, CaseIterable { case turn, zoom, lock, unlock, commit, undo, redo,
        begin, dismissTutorial, pause, resume, showResult } }
public struct StarlightSurveyorsPlay: Sendable, Equatable {
    public static var schema: Int { 1 }
    public let level: StarlightSurveyorsLevel
    public private(set) var stage: StarlightSurveyorsStage, pose: StarlightSurveyorsPose,
        locks: [StarlightSurveyorsPose], actionsSpent: Int, report: StarlightSurveyorsReport,
        failure: StarlightSurveyorsFailure?, records: [StarlightSurveyorsRecord]
    public var actionsLeft: Int { get }; public var fingerprint: String { get }   // research R11
    public var canUndo: Bool { get }; public var canRedo: Bool { get }
    public init(level: StarlightSurveyorsLevel)                         // pose = level.start, no locks
    public mutating func handle(_ event: StarlightSurveyorsEvent) throws(StarlightSurveyorsError)
    public mutating func apply(_ action: StarlightSurveyorsAction, expecting previous: String)
        throws(StarlightSurveyorsError)                                 // order: .stage, .stale, .action, .budget
    public mutating func undo() throws(StarlightSurveyorsError)
    public mutating func redo() throws(StarlightSurveyorsError)
    public static func replay(level: StarlightSurveyorsLevel, records: [StarlightSurveyorsRecord])
        throws(StarlightSurveyorsError) -> StarlightSurveyorsPlay       // another level or a broken chain: .malformed
}
public enum StarlightSurveyorsMove: Sendable, Hashable, Codable {
    case turn(StarlightSurveyorsAxis, StarlightSurveyorsStep); case zoom(StarlightSurveyorsStep); case lock }
public struct StarlightSurveyorsPuzzle: PuzzleRules {
    public struct Position: Hashable, Codable, Sendable { public let pose: StarlightSurveyorsPose
        public let locks: [StarlightSurveyorsPose]; public let actionsSpent: Int
        public init(pose: StarlightSurveyorsPose, locks: [StarlightSurveyorsPose], actionsSpent: Int) }
    public typealias State = Position; public typealias Move = StarlightSurveyorsMove
    public let level: StarlightSurveyorsLevel
    public init(level: StarlightSurveyorsLevel)
    public var rulesID: String { get }                                  // "r02-g25-starlight-surveyors"
    public var initialState: Position { get }                           // start pose, no locks, 0 spent
    public func moves(in state: Position) -> [StarlightSurveyorsMove]   // order of research R15, at most 9
    public func apply(_ move: StarlightSurveyorsMove, to state: Position) -> Position?
    public func isSolved(_ state: Position) -> Bool }                   // all locked and report(...).wins
```

`StarlightSurveyorsPlay` and `StarlightSurveyorsPuzzle` agree: a move `turn(axis, step)`, `zoom(step)` or `lock` is
legal in the puzzle exactly when `apply(.turn(axis, step), expecting:)`, `apply(.zoom(step), expecting:)` or
`apply(.lock, expecting:)` accepts it in `playing` from the same pose, locks and actions spent, and both produce the
same pose, locks and actions spent. No existing module's API changes; no VisualCore API baseline update is needed.

The `start` parameter of the initializer is a tuple so the starting zoom is given once (`zoom`); `start` as stored is a
`StarlightSurveyorsPose` whose zoom equals `zoom`. Public names beyond this contract, if the implementation needs them
(range constants such as `StarlightSurveyorsLevel.budgets`, `nears`, `zoomSettings`, memberwise initializers of the
report types for tests and the adapter), are added in the task that introduces them with a reason, as feature 531 did.

## Public names added beyond the contract (feature 541, T-R02G2501-002 … 005; listed by T-R02G2501-013)

- `StarlightSurveyorsLevel.difficulties`, `starCounts`, `designatedCounts`, `brightCounts`, `coordinates`,
  `lensCounts`, `lensCentres`, `lensRadii`, `nears`, `zoomSettings`, `zoomCounts`, `turnableCounts`,
  `checkpointCounts`, `pairCounts`, `budgets` (ranges, `ClosedRange<Int>` or `[Int]`): the initializer's limits, read
  by the tests, fixtures and the later generator so that no range is restated.
- `StarlightSurveyorsPose.stepsPerTurn` (72), `angles` (0 … 71) and `tilts` (−17 … 17): the pose bounds, read by the
  play and the puzzle so both turn and refuse at the same limits.
- Memberwise `public init` of `StarlightSurveyorsCamera`, `StarlightSurveyorsPairReport`, `StarlightSurveyorsGlare`,
  `StarlightSurveyorsCheckpointReport` and `StarlightSurveyorsReport`: so the R02-F23 adapter, the later renderer
  (R02-G25-03) and the tests can build expected values.
- `StarlightSurveyorsFraction`'s own `Codable` (`init(from:)`, `encode(to:)`): reduces on decode and refuses a zero
  denominator, so a stored fraction is always in lowest terms.
- `StarlightSurveyorsRecord.init(schema:levelSeed:index:kind:action:previous:next:)`: the play builds its records with
  it and the replay and tamper tests construct edited records, as feature 531's record does.
