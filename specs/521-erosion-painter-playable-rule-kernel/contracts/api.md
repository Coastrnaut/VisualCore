# API contract: R02-G23-01 (ErosionPainterCore)

Every public symbol carries `///` documentation; everything a consumer does not need is `internal`. Cells are
(column, row) from (0, 0); heights, flows, loads and the ledger are whole numbers.

```swift
public enum ErosionPainterError: Error, Equatable, Sendable { case level(String), action(String), budget, stage,
    stale, newerSchema(Int), malformed(String); public var reasonCode: String }
    // r02-g23.level, .action, .budget, .stage, .stale, .newer-schema, .malformed
public struct ErosionPainterCell: Sendable, Hashable, Codable, Comparable { public let column: Int
    public let row: Int; public init(column: Int, row: Int)            // ordered by (row, column)
    public func moved(_ direction: ErosionPainterDirection) -> ErosionPainterCell; public var words: String { get } }
public enum ErosionPainterDirection: Int, Sendable, Codable, CaseIterable, Comparable { case north, east, south, west
    public var offset: (column: Int, row: Int) { get }; public var words: String { get } }
public enum ErosionPainterDrain: Sendable, Hashable, Codable {           // where a cell's water goes
    case toward(ErosionPainterDirection); case outlet(Int); case pit }  // outlet index 0-based in code
public struct ErosionPainterRidge: Sendable, Hashable, Codable { public let cell: ErosionPainterCell
    public let guardHeight: Int; public init(cell: ErosionPainterCell, guardHeight: Int) }
public struct ErosionPainterCanyonCell: Sendable, Hashable, Codable { public let cell: ErosionPainterCell
    public let drain: ErosionPainterDirection; public let targetHeight: Int
    public init(cell: ErosionPainterCell, drain: ErosionPainterDirection, targetHeight: Int) }
public struct ErosionPainterEdit: Sendable, Hashable, Codable { public let cell: ErosionPainterCell
    public let delta: Int; public init(cell: ErosionPainterCell, delta: Int) }  // delta ≠ 0
public struct ErosionPainterArrangement: Sendable, Hashable, Codable { public let edits: [ErosionPainterEdit]
    public let clouds: [ErosionPainterCell]                              // placed clouds only; both sorted by cell
    public init(edits: [ErosionPainterEdit], clouds: [ErosionPainterCell]) }
public enum ErosionPainterFailure: Sendable, Hashable, Codable {
    case flood(epoch: Int, cell: ErosionPainterCell, flow: Int)
    case ridge(epoch: Int, cell: ErosionPainterCell, height: Int, guardHeight: Int)
    case drainage(cell: ErosionPainterCell, drain: ErosionPainterDrain, target: ErosionPainterDirection,
                  mismatches: Int, tolerance: Int)
    case depth(cell: ErosionPainterCell, height: Int, target: Int, tolerance: Int)
    public var code: String }                                           // flood, ridge, drainage, depth
public struct ErosionPainterEpoch: Sendable, Equatable {                // one epoch of the predicted run
    public let index: Int                                               // 1 … E
    public let heights: [[Int]]                                         // [row][column] at the epoch's start
    public let drains: [[ErosionPainterDrain]]; public let flow: [[Int]]
    public let eroded: [[Int]]; public let deposited: [[Int]]; public let exported: Int }
public struct ErosionPainterLedger: Sendable, Equatable { public let ground: Int; public let reserve: Int
    public let exported: Int; public var total: Int { get } }
public struct ErosionPainterReport: Sendable, Equatable {
    public let startHeights: [[Int]]                                    // the arrangement applied, before rain
    public let epochs: [ErosionPainterEpoch]                            // the epochs run (stops at a failure)
    public let finalHeights: [[Int]]; public let finalDrains: [[ErosionPainterDrain]]
    public let ledger: ErosionPainterLedger                             // after the last epoch run
    public let basinWater: Int                                          // flow into basin pits at the failing or last epoch
    public let failure: ErosionPainterFailure?; public var wins: Bool { get } }
public enum ErosionPainterErosion {
    public static func drains(_ heights: [[Int]], level: ErosionPainterLevel) -> [[ErosionPainterDrain]]
    public static func order(_ heights: [[Int]]) -> [ErosionPainterCell] // descending height, ties ascending (row, column)
    public static func report(_ level: ErosionPainterLevel, arrangement: ErosionPainterArrangement)
        -> ErosionPainterReport }                                       // epochs and judge: flood, ridge, drainage, depth
public struct ErosionPainterLevel: Sendable, Equatable, Codable {
    public static let schema: Int                                       // 1
    public let id: String; public let seed: UInt64; public let difficulty: Int
    public let width: Int; public let height: Int; public let heights: [[Int]]  // [row][column]
    public let floor: Int; public let ceiling: Int; public let outlets: [ErosionPainterCell]
    public let ridges: [ErosionPainterRidge]; public let basin: [ErosionPainterCell]
    public let canyon: [ErosionPainterCanyonCell]; public let drainageTolerance: Int; public let depthTolerance: Int
    public let editable: [ErosionPainterCell]; public let reserve: Int; public let maxClouds: Int
    public let fixedRain: [ErosionPainterCell]; public let rainAmount: Int; public let erosionRate: Int
    public let capacity: Int; public let epochs: Int; public let budget: Int; public let tutorial: Bool
    public let fingerprint: String
    public init(id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, heights: [[Int]], floor: Int,
        ceiling: Int, outlets: [ErosionPainterCell], ridges: [ErosionPainterRidge], basin: [ErosionPainterCell],
        canyon: [ErosionPainterCanyonCell], drainageTolerance: Int, depthTolerance: Int,
        editable: [ErosionPainterCell], reserve: Int, maxClouds: Int, fixedRain: [ErosionPainterCell],
        rainAmount: Int, erosionRate: Int, capacity: Int, epochs: Int, budget: Int, tutorial: Bool)
        throws(ErosionPainterError)
    public var start: ErosionPainterArrangement { get }                 // no edits, no clouds
    public func heights(with arrangement: ErosionPainterArrangement) -> [[Int]]
    public func reserveLeft(with arrangement: ErosionPainterArrangement) -> Int
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(ErosionPainterError) -> ErosionPainterLevel
    public func cellDescription(_ cell: ErosionPainterCell, arrangement: ErosionPainterArrangement,
        report: ErosionPainterReport) -> String       // "(4, 2): height 12, drains east, flow 12, canyon target 10"
    public func failureDescription(_ failure: ErosionPainterFailure) -> String
        // "ridge (1, 1) worn to 7, below its guard 8, on epoch 5"
    public func ledgerDescription(_ ledger: ErosionPainterLedger) -> String
        // "ledger 412: ground 380, reserve 20, exported 12"
    public func progressDescription(report: ErosionPainterReport, actionsLeft: Int) -> String
        // "canyon 5 of 6 cells on target; ridges held; basin dry; 4 actions left"
}
public enum ErosionPainterAction: Sendable, Hashable, Codable { case raise(ErosionPainterCell)
    case lower(ErosionPainterCell); case spillway(ErosionPainterCell); case rain(ErosionPainterCell)
    case clearRain(ErosionPainterCell); case run }
public enum ErosionPainterStage: String, Sendable, Codable, CaseIterable { case loading, tutorial, playing,
    paused, won, failed, result }
public enum ErosionPainterEvent: Sendable, Equatable { case begin, dismissTutorial, pause, resume, showResult }
public struct ErosionPainterRecord: Sendable, Equatable, Codable { public let schema: Int
    public let levelSeed: UInt64; public let index: Int; public let kind: Kind
    public let action: ErosionPainterAction?; public let previous: String; public let next: String
    public enum Kind: String, Sendable, Codable, CaseIterable { case raise, lower, spillway, rain, clearRain, run,
        undo, redo, begin, dismissTutorial, pause, resume, showResult } }
public struct ErosionPainterPlay: Sendable, Equatable {
    public static var schema: Int { 1 }
    public let level: ErosionPainterLevel
    public private(set) var stage: ErosionPainterStage, arrangement: ErosionPainterArrangement,
        actionsSpent: Int, report: ErosionPainterReport, failure: ErosionPainterFailure?,
        records: [ErosionPainterRecord]
    public var actionsLeft: Int { get }; public var fingerprint: String { get }
    public var canUndo: Bool { get }; public var canRedo: Bool { get }
    public init(level: ErosionPainterLevel)
    public mutating func handle(_ event: ErosionPainterEvent) throws(ErosionPainterError)
    public mutating func apply(_ action: ErosionPainterAction, expecting previous: String)
        throws(ErosionPainterError)                                     // order: .stage, .stale, .action, .budget
    public mutating func undo() throws(ErosionPainterError); public mutating func redo() throws(ErosionPainterError)
    public static func replay(level: ErosionPainterLevel, records: [ErosionPainterRecord])
        throws(ErosionPainterError) -> ErosionPainterPlay              // another level or a broken chain: .malformed
}
public struct ErosionPainterPuzzle: PuzzleRules {
    public struct Position: Hashable, Codable, Sendable { public let arrangement: ErosionPainterArrangement
        public let actionsSpent: Int; public init(arrangement: ErosionPainterArrangement, actionsSpent: Int) }
    public typealias State = Position; public typealias Move = ErosionPainterAction   // arrangement actions only
    public let level: ErosionPainterLevel
    public init(level: ErosionPainterLevel)
    public var rulesID: String { get }                                  // "r02-g23-erosion-painter"
    public var initialState: Position { get }
    public func moves(in state: Position) -> [ErosionPainterAction]     // order of research R14
    public func apply(_ move: ErosionPainterAction, to state: Position) -> Position?
    public func isSolved(_ state: Position) -> Bool }                   // ErosionPainterErosion.report(...).wins
```

`ErosionPainterPlay` and `ErosionPainterPuzzle` agree: a move is legal in the puzzle exactly when `apply(_:expecting:)`
accepts it in `playing` with actions left, and both produce the same arrangement. No existing module's API changes; no
VisualCore API baseline update is needed.

## Public names beyond this contract (feature 521, T-R02G2301-002 … 006)

The implementation exposes these additional public names; each is documented in the source:

- Range constants on `ErosionPainterLevel` (`difficulties`, `sides`, `floors`, `ceilingLimit`, `outletCounts`,
  `canyonCounts`, `drainageTolerances`, `depthTolerances`, `reserves`, `cloudLimits`, `fixedRainCounts`, `rainAmounts`,
  `erosionRates`, `capacityLimit`, `epochRange`, `budgets`): the limits as integer ranges for the play, the generator of
  R02-G23-02 and the tests, as in `MyceliumArchitectLevel`.
- `ErosionPainterLevel.startReport` (the start's report), `materialTotal` (Σ heights + reserve, the ledger invariant),
  `contains(_:)` (the on-board check of the play) and `grouped(_:)` (number words).
- `ErosionPainterDrain.words` ("drains east", "drains off the land at outlet 1", "pools here") for FR-R02G2301-014.
- `ErosionPainterArrangement.delta(at:)` (the play's raise, lower and spillway checks) and its `init(from:)` /
  `encode(to:)`, which decode through the canonical initializer (edits summed per cell, zero edits dropped, clouds
  sorted and distinct).
- Memberwise initializers of `ErosionPainterEpoch`, `ErosionPainterLedger`, `ErosionPainterReport` and
  `ErosionPainterRecord`: tests, the independent reference and later features build these values directly, and stored
  records are decoded.
- `ErosionPainterCell` and `ErosionPainterDirection` are `Comparable` (by (row, column) and by number): the processing
  order, the sorted stored lists and the puzzle's move order.

The puzzle applies a move through the play's internal `ErosionPainterPlay.changed(_:_:by:)`, so the two share one rule
for legal moves. A load arriving at a non-pit cell never exceeds its capacity (each donor passes at most q times its own
flow, and flow only grows downstream), so deposition happens only at pits; the over-capacity branch of the cell rule is
kept as a guard and tested directly.
