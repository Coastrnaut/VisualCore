# API contract: R02-G24-01 (CrystalQuarryCore)

Every public symbol carries `///` documentation; everything a consumer does not need is `internal`. Cells are
(column, row) from (0, 0); chunks, costs, energies and counts are whole numbers.

```swift
public enum CrystalQuarryError: Error, Equatable, Sendable { case level(String), action(String), budget, stage,
    stale, newerSchema(Int), malformed(String); public var reasonCode: String }
    // r02-g24.level, .action, .budget, .stage, .stale, .newer-schema, .malformed
public struct CrystalQuarryCell: Sendable, Hashable, Codable, Comparable { public let column: Int
    public let row: Int; public init(column: Int, row: Int)            // ordered by (row, column)
    public func moved(_ direction: CrystalQuarryDirection) -> CrystalQuarryCell; public var words: String { get } }
public enum CrystalQuarryDirection: Int, Sendable, Codable, CaseIterable, Comparable { case north, east, south, west
    public var offset: (column: Int, row: Int) { get }; public var words: String { get } }
public enum CrystalQuarryCleavage: Int, Sendable, Codable, CaseIterable, Comparable {
    case horizontal, vertical, rising, falling                          // rotate order
    public var words: String { get } }
public struct CrystalQuarryPlane: Sendable, Hashable, Codable, Comparable {
    public let direction: CrystalQuarryCleavage; public let offset: Int  // ordered by (direction, offset)
    public init(direction: CrystalQuarryCleavage, offset: Int)
    public func isLow(_ cell: CrystalQuarryCell) -> Bool                // r, c, c + r or c − r below the offset
    public var words: String { get } }                                  // "falling plane 3"
public struct CrystalQuarryNode: Sendable, Hashable, Codable { public let cell: CrystalQuarryCell
    public let kind: Kind; public init(cell: CrystalQuarryCell, kind: Kind)
    public enum Kind: String, Sendable, Codable, CaseIterable { case plain, critical, target }
    public var isCritical: Bool { get } }                               // critical or target
public struct CrystalQuarrySeam: Sendable, Hashable, Codable { public let a: Int; public let b: Int
    public let critical: Bool; public init(a: Int, b: Int, critical: Bool) }  // node indices, a < b
public struct CrystalQuarrySplit: Sendable, Hashable, Codable { public let piece: CrystalQuarryCell
    public let plane: CrystalQuarryPlane; public init(piece: CrystalQuarryCell, plane: CrystalQuarryPlane) }
public struct CrystalQuarryPlan: Sendable, Hashable, Codable { public let splits: [CrystalQuarrySplit]
    public let lifts: [CrystalQuarryCell]                               // piece names, ascending, distinct
    public init(splits: [CrystalQuarrySplit], lifts: [CrystalQuarryCell]) }
public enum CrystalQuarryFailure: Sendable, Hashable, Codable {
    case energy(step: Int, plane: CrystalQuarryPlane, piece: CrystalQuarryCell, cost: Int, energyLeft: Int)
    case cleaved(step: Int, seam: Int)                                  // a split across a critical seam
    case carried(piece: CrystalQuarryCell, node: Int)                   // a lift holding a critical node
    case collapse(piece: CrystalQuarryCell)
    case buried(node: Int)
    public var code: String }                                           // energy, gem, gem, collapse, buried
public struct CrystalQuarryStep: Sendable, Equatable {                  // one planned split of the report
    public let index: Int; public let split: CrystalQuarrySplit; public let cost: Int
    public let energyBefore: Int; public let crossedSeams: [Int] }
public struct CrystalQuarryReport: Sendable, Equatable {
    public let chunks: [[Int]]                                          // [row][column] seed index
    public let pieces: [[CrystalQuarryCell]]                            // [row][column] piece name after the splits
    public let pieceNames: [CrystalQuarryCell]                          // ascending
    public let steps: [CrystalQuarryStep]; public let energySpent: Int; public let energyLeft: Int
    public let lifted: [CrystalQuarryCell]; public let supported: [CrystalQuarryCell]
    public let supportGraph: [[CrystalQuarryCell]]                      // edges [a, b], a < b, between remaining pieces
    public let exposedNodes: [Int]; public let exposedSeams: [Int]
    public let failure: CrystalQuarryFailure?; public var wins: Bool { get } }
public enum CrystalQuarryRock {
    public static func chunks(_ level: CrystalQuarryLevel) -> [[Int]]   // least squared distance, ties lower index
    public static func pieces(_ level: CrystalQuarryLevel, splits: [CrystalQuarrySplit]) -> [[CrystalQuarryCell]]
    public static func cost(_ plane: CrystalQuarryPlane, piece: CrystalQuarryCell,
        pieces: [[CrystalQuarryCell]]) -> Int                           // separated edge-adjacent pairs
    public static func report(_ level: CrystalQuarryLevel, plan: CrystalQuarryPlan)
        -> CrystalQuarryReport }                                        // judge: energy, gem, collapse, buried
public struct CrystalQuarryLevel: Sendable, Equatable, Codable {
    public static let schema: Int                                       // 1
    public let id: String; public let seed: UInt64; public let difficulty: Int
    public let width: Int; public let height: Int; public let seeds: [CrystalQuarryCell]  // level order
    public let bedrock: [Int]; public let nodes: [CrystalQuarryNode]; public let seams: [CrystalQuarrySeam]
    public let planes: [CrystalQuarryPlane]; public let energy: Int; public let budget: Int
    public let tutorial: Bool; public let fingerprint: String
    public init(id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, seeds: [CrystalQuarryCell],
        bedrock: [Int], nodes: [CrystalQuarryNode], seams: [CrystalQuarrySeam], planes: [CrystalQuarryPlane],
        energy: Int, budget: Int, tutorial: Bool) throws(CrystalQuarryError)
    public var start: CrystalQuarryPlan { get }                         // no splits, no lifts
    public var startReport: CrystalQuarryReport { get }
    public func contains(_ cell: CrystalQuarryCell) -> Bool
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(CrystalQuarryError) -> CrystalQuarryLevel
    public func cellDescription(_ cell: CrystalQuarryCell, plan: CrystalQuarryPlan,
        report: CrystalQuarryReport) -> String
        // "(5, 3): chunk 4, piece (4, 2), target gem, seams to (3, 2) and (6, 5), exposed, supported"
    public func stepDescription(_ step: CrystalQuarryStep) -> String
        // "split 2: falling plane 3 across piece (2, 1), cost 4 of 9 energy left"
    public func failureDescription(_ failure: CrystalQuarryFailure) -> String
        // "piece (0, 4) unsupported"
    public func progressDescription(report: CrystalQuarryReport, actionsLeft: Int) -> String
        // "targets exposed 2 of 3; seams exposed 3 of 7; 9 pieces, all supported; energy 5 of 12 left; 4 actions left"
}
public enum CrystalQuarryAction: Sendable, Hashable, Codable { case select(CrystalQuarryPlane), rotate
    case split(CrystalQuarryCell); case unsplit; case lift(CrystalQuarryCell); case unlift(CrystalQuarryCell)
    case commit }
public enum CrystalQuarryStage: String, Sendable, Codable, CaseIterable { case loading, tutorial, playing,
    paused, won, failed, result }
public enum CrystalQuarryEvent: Sendable, Equatable { case begin, dismissTutorial, pause, resume, showResult }
public struct CrystalQuarryRecord: Sendable, Equatable, Codable { public let schema: Int
    public let levelSeed: UInt64; public let index: Int; public let kind: Kind
    public let action: CrystalQuarryAction?; public let previous: String; public let next: String
    public enum Kind: String, Sendable, Codable, CaseIterable { case select, rotate, split, unsplit, lift, unlift,
        commit, undo, redo, begin, dismissTutorial, pause, resume, showResult } }
public struct CrystalQuarryPlay: Sendable, Equatable {
    public static var schema: Int { 1 }
    public let level: CrystalQuarryLevel
    public private(set) var stage: CrystalQuarryStage, plan: CrystalQuarryPlan, selected: CrystalQuarryPlane,
        actionsSpent: Int, report: CrystalQuarryReport, failure: CrystalQuarryFailure?,
        records: [CrystalQuarryRecord]
    public var actionsLeft: Int { get }; public var fingerprint: String { get }
    public var canUndo: Bool { get }; public var canRedo: Bool { get }
    public init(level: CrystalQuarryLevel)                              // selected = level.planes[0]
    public mutating func handle(_ event: CrystalQuarryEvent) throws(CrystalQuarryError)
    public mutating func apply(_ action: CrystalQuarryAction, expecting previous: String)
        throws(CrystalQuarryError)                                      // order: .stage, .stale, .action, .budget
    public mutating func undo() throws(CrystalQuarryError); public mutating func redo() throws(CrystalQuarryError)
    public static func replay(level: CrystalQuarryLevel, records: [CrystalQuarryRecord])
        throws(CrystalQuarryError) -> CrystalQuarryPlay                // another level or a broken chain: .malformed
}
public enum CrystalQuarryMove: Sendable, Hashable, Codable {            // a planning step with its plane named
    case split(CrystalQuarryCell, CrystalQuarryPlane); case lift(CrystalQuarryCell) }
public struct CrystalQuarryPuzzle: PuzzleRules {
    public struct Position: Hashable, Codable, Sendable { public let plan: CrystalQuarryPlan
        public let actionsSpent: Int; public init(plan: CrystalQuarryPlan, actionsSpent: Int) }
    public typealias State = Position; public typealias Move = CrystalQuarryMove
    public let level: CrystalQuarryLevel
    public init(level: CrystalQuarryLevel)
    public var rulesID: String { get }                                  // "r02-g24-crystal-quarry"
    public var initialState: Position { get }
    public func moves(in state: Position) -> [CrystalQuarryMove]        // order of research R15, at most 612
    public func apply(_ move: CrystalQuarryMove, to state: Position) -> Position?
    public func isSolved(_ state: Position) -> Bool }                   // CrystalQuarryRock.report(...).wins
```

`CrystalQuarryPlay` and `CrystalQuarryPuzzle` agree: a move `split(cell, plane)` is legal in the puzzle exactly when
`apply(.split(cell), expecting:)` accepts it in `playing` with actions left and `plane` selected, a move `lift(cell)`
exactly when `apply(.lift(cell), expecting:)` accepts it, and both produce the same plan. No existing module's API
changes; no VisualCore API baseline update is needed.

## Public names beyond the contract (added in T-R02G2401-002, with reasons)

- `CrystalQuarryLevel.difficulties`, `widths`, `heights`, `seedCounts`, `bedrockCounts`, `planeCounts`, `nodeCounts`,
  `targetCounts`, `seamCounts`, `seamReach`, `energies`, `budgets`: the range constants, so the generator (R02-G24-02)
  and tests read the same bounds as the initializer.
- Memberwise `public init` of `CrystalQuarryStep` and `CrystalQuarryReport`: the adapter and tests build expected values.
- `CrystalQuarryNode.Kind.words` ("gem", "critical gem", "target gem"): the words of FR-R02G2401-013.
- `CrystalQuarryRock.sides(_:piece:pieces:) -> (low, high)`: the play and the puzzle refuse an empty side by count, since
  a piece may be disconnected and a cost of 0 does not prove the plane missed it.
- `CrystalQuarryLevel.isBedrock(chunk:)`, `nodeDescription(_:report:)` ("target (5, 3) exposed") and
  `seamDescription(_:)`: the per-chunk rule and the node and seam words of the clarifications' report.
