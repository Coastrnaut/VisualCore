# Contract: CellGrid (VisualCoreMath) and ColorAlchemySpiresCore (R03-G05-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath (shared, game-free)

```swift
// CellGrid.swift — row-major cells, row 0 north; Colorfall Canyons' neighbour order
public struct CellPair: Sendable, Hashable, Codable { public let first: Int; public let second: Int }
public struct CellGrid: Sendable, Hashable {
    public static let maxCells = 65_536
    public let rows: Int, columns: Int
    public init?(rows: Int, columns: Int)                 // nil unless rows, columns ≥ 1 and rows · columns ≤ maxCells
    public var count: Int { get }                         // rows · columns
    public func contains(_ cell: Int) -> Bool
    public func index(row: Int, column: Int) -> Int?      // nil outside
    public func row(of cell: Int) -> Int                  // precondition: contains(cell)
    public func column(of cell: Int) -> Int               // precondition: contains(cell)
    public func neighbours(of cell: Int) -> [Int]         // east, south, west, north (in-grid); [] outside
    public func rowCells(_ row: Int) -> [Int]             // west → east; [] outside
    public func columnCells(_ column: Int) -> [Int]       // north → south; [] outside
    public var pairs: [CellPair] { get }                  // row-major; east pair, then south pair
}
```

`CellGrid` and `CellPair` are named here for the documented-API check and get rows in `Packages/VisualCore/README.md`.
Colorfall Canyons forwards `ColorfallCanyonsLevel.neighbours(of:)` and `Draft.neighbours(of:)` to `neighbours(of:)`;
the public method keeps its signature.

## ColorAlchemySpiresLevel.swift

```swift
public enum SpireCellKind: String, Sendable, Codable { case plinth, rock, fixed }
public struct SpireCell: Sendable, Equatable, Codable { kind: SpireCellKind, stack: [Int] }
public struct DiscKind: Sendable, Equatable, Codable { transfer: Int, count: Int; var turn: HueStep { get } }
public enum BeamAxis: String, Sendable, Codable { case row, column }
public struct SpireBeam: Sendable, Equatable, Codable { axis: BeamAxis, index: Int, height: Int,
                                                        source: HueStep, target: HueStep }
public struct ColorAlchemySpiresLevel: Sendable, Equatable {
    public static let schema = 1, hold = 7
    schema, id, rows, columns, heights, cells, tray, beams, budget, hold, certifiedImpossible
    public init(...) throws(ColorAlchemySpiresError)      // validates (order of plan §Fail-closed)
    public static func decode(_ data: Data) throws(ColorAlchemySpiresError) -> ColorAlchemySpiresLevel
    public func canonicalData() -> Data                   // sorted keys, LF, integers and strings only
    public var fingerprint: String { get }                // StableHash.sha256Hex(canonicalData)
    public var grid: CellGrid { get }
    public var startStacks: SpireStacks { get }
}
public enum ColorAlchemySpiresError: Error, Sendable, Equatable { …; public var reasonCode: String { get } }
                                                          // "r3-g05.<field>"
```

## ColorAlchemySpiresField.swift

```swift
public struct SpireStacks: Sendable, Hashable, Codable { public var cells: [[Int]] }   // bottom to top
public struct SpireConflict: Sendable, Hashable { pair: CellPair, height: Int }
public enum SpireBlock: Sendable, Hashable { case wrongHue(beam: Int), conflict(SpireConflict) }
public struct SpireJudgement: Sendable, Equatable {
    arrivals: [HueStep], matches: [Bool], conflicts: [SpireConflict], reason: SpireBlock?
    var isSolved: Bool { reason == nil }
}
public enum ColorAlchemySpiresField {
    public static func trayLeft(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> [Int]
    public static func trace(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, beam: Int) -> [HueStep]
                                                          // hue after each cell of the line, travel order
    public static func conflicts(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> [SpireConflict]
                                                          // pair order, then height
    public static func judge(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> SpireJudgement
    public static func traceHash(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String
    public static func judgementDigest(_ level: ColorAlchemySpiresLevel) -> String?   // nil above 4,096 boards
}
```

## ColorAlchemySpiresPlay.swift and ColorAlchemySpiresPuzzle.swift

```swift
public enum ColorAlchemySpiresAction: Sendable, Equatable, Codable {
    case place(cell: Int, kind: Int, tick: Int), lift(cell: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int { get }
    public var controlID: String { get }                  // "cell.4.place.1", "cell.4.lift", "undo", …
}
public enum SpireRejectReason: String, Sendable, Codable {
    case levelEnded, staleTick, unknownControl /* a cell outside the board */, rock, fixedSpire, unknownKind,
         trayEmpty, stackFull, stackEmpty, budgetExhausted, nothingToUndo, nothingToRedo
}
public enum SpireCue: String, Sendable, Codable { case shakeSpire, lockSpire, flashTray, flashBudget, none }
public struct ActionRejected: Error, Sendable, Equatable {
    public let reason: SpireRejectReason; public let cue: SpireCue
}
public enum SpireFailure: String, Sendable, Equatable { case noMovesLeft, impossible }
public enum SpireStatus: Sendable, Equatable { case playing, solved, blocked(SpireBlock), failed(SpireFailure) }
public struct ColorAlchemySpiresState: Sendable, Equatable {
    levelFingerprint, stacks, trayLeft, movesSpent, lastTick, status; public var fingerprint: String { get }
}
public struct ColorAlchemySpiresPlay: Sendable {
    public init(level: ColorAlchemySpiresLevel)
    public mutating func apply(_ action: ColorAlchemySpiresAction) -> Result<ColorAlchemySpiresState, ActionRejected>
    public private(set) var state: ColorAlchemySpiresState
}
public struct ColorAlchemySpiresPuzzle: PuzzleRules {
    public let rulesID = "r03-g05-color-alchemy-spires"
    public typealias State = SpireStacks
    public enum Move: Hashable, Codable, Sendable { case place(cell: Int, kind: Int), lift(cell: Int) }
    // moves(in:): plinths in row-major order; place of each kind in kind order, then lift
    // apply: nil for no disc of that kind left, a full stack, or a lift from an empty stack
}
```

Fail-closed: every limit is checked at load. Actions validate in the order of FR-R03G0501-008 and return before any
mutation. The judge never traps on a loaded level.
