# Contract: NeonMosaicRouteCore, TileArrangements and CellGrid.isConnected (R03-G12-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G12; signatures may gain
defaulted parameters only.

## VisualCoreMath.TileArrangements (shared)

```swift
public enum TileArrangements {
    /// The number of distinct orderings of `items` (the multinomial n! / Π kᵢ! over the multiplicities kᵢ of equal
    /// items); 1 for an empty list. nil when the count exceeds `limit` (limit ≥ 0), decided without overflow: the
    /// product of binomials is compared with `limit` before every multiplication. Deterministic; cost O(n log n).
    public static func count<Item: Hashable>(of items: [Item], limit: Int) -> Int?
}
```

## VisualCoreMath.CellGrid.isConnected (shared extension, CellGrid+Region.swift)

```swift
extension CellGrid {
    /// True when `cells` is non-empty, every cell lies inside the grid, and the cells form one region under the
    /// 4-neighbourhood of `neighbours(of:)` restricted to `cells`. Deterministic; cost O(|cells|).
    public func isConnected(_ cells: Set<Int>) -> Bool
}
```

## NeonMosaicRouteCore

```swift
public struct NeonMosaicRouteLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let maxSide = 6, maxBudget = 60, maxArrangements = 1_000_000
    public let version, id, rows, columns, walls, delta, source, hues, pinned, budget, certifiedImpossible
    public init(...) throws(NeonMosaicRouteError)           // validates in the order of plan.md
    public static func decode(_ data: Data) throws(NeonMosaicRouteError) -> NeonMosaicRouteLevel
    public func canonicalData() -> Data                     // CanonicalJSON
    public var fingerprint: String                          // StableHash.sha256Hex of canonicalData()
    public var grid: CellGrid
    public var openSquares: [Int]                           // row-major
    public var movableSquares: [Int]                        // open, not pinned, row-major
    public var startArrangement: MosaicArrangement
    public var arrangementCount: Int                        // TileArrangements.count of the movable hues
}
public struct NeonMosaicRouteError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id size wall delta source hue pinned budget impossibleFlag arrangements, and encoding (decode-only);
//       reasonCode = "r3-g12.<code>"

public struct MosaicArrangement: Sendable, Hashable, Codable { hues: [Int]; var line: String }
public enum MosaicWaveEnding: Sendable, Hashable { complete, stalled, forked(candidates: [Int]) }
public struct MosaicWave: Sendable, Hashable { route: [Int]; ending: MosaicWaveEnding }
public struct MosaicSquareReadout: Sendable, Hashable { square, isWall, hue: Int?, glyph: HueGlyph?, isPinned,
                                                        isSource, routeIndex: Int? }
public struct MosaicReadout: Sendable, Equatable { squares: [MosaicSquareReadout]; wave: MosaicWave }
public enum MosaicJudgement: Sendable, Hashable { solved, forked(at: Int, squares: [Int]),
                                                  stalled(at: Int, covered: Int), impossible }
public enum NeonMosaicRouteWave {
    public static func hue(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement, square: Int) -> Int?
    public static func wave(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> MosaicWave
    public static func readout(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> MosaicReadout
    public static func judge(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> MosaicJudgement
                                                            // impossible on a certified level, before the wave
    public static func physicalJudge(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement)
        -> MosaicJudgement                                  // the wave's judgement, ignoring the flag
    public static func swaps(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> [CellPair]
                                                            // CellGrid.pairs order, both open, unpinned, hues differ
    public static func swapped(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement,
                               _ swap: CellPair) -> MosaicArrangement?     // nil unless the swap is allowed
    public static func constraintCount(_ level: NeonMosaicRouteLevel) -> Int   // 2
    public static func variables(_ level: NeonMosaicRouteLevel) -> [Int]       // movable squares, row-major
    public static func domain(_ level: NeonMosaicRouteLevel) -> [Int]          // sorted distinct movable hues
    public static func arrangement(_ level: NeonMosaicRouteLevel, values: [Int]) -> MosaicArrangement?
    public static func firstViolation(_ level: NeonMosaicRouteLevel, prefix: [Int]) -> Int?  // constraint or nil
    public static func violates(_ level: NeonMosaicRouteLevel, prefix: [Int], constraint: Int) -> Bool
    public static func squareID(_ level: NeonMosaicRouteLevel, square: Int) -> String?     // nil for a wall
    public static func square(_ level: NeonMosaicRouteLevel, id: String) -> Int?           // canonical open ids only
    public static func readoutHash(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> String
    public static func judgementDigest(_ level: NeonMosaicRouteLevel) -> String?  // nil above 4,096 arrangements
    public static func describe(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement, square: Int)
        -> String
}

public enum NeonMosaicRouteAction: Sendable, Hashable, Codable {
    case swap(first: String, second: String, tick: Int)     // square ids r<row>c<column>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownSquare notAdjacent pinnedTile sameHue budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeTile lockTile dimTile flashBudget none; Cue.init(reason:)
public struct NeonMosaicRoutePlay: Sendable, Equatable {
    public init(level: NeonMosaicRouteLevel)
    public let level
    public var arrangement, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                    // nil before the first accepted action
    public enum Outcome { open, failedCommit(MosaicJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: NeonMosaicRouteAction)
        -> Result<NeonMosaicRoutePlay.Outcome, ActionRejected>
}
public struct NeonMosaicRoutePuzzle: PuzzleRules {           // rulesID "r03-g12-neon-mosaic-route"
    public typealias State = MosaicArrangement
    public typealias Move = CellPair                         // the shared VisualCoreMath pair
    public let level; public var start: MosaicArrangement
}
```

`prefix` holds domain indices for the variables in `variables(level)` order, the shape `ProductSearch.run` and
`RefutationChecker.verify` take. Constraint 0 is the multiset bound; constraint 1 the wave refuted while decided
(plan §Fail-closed paths, research S4). On a full prefix `firstViolation` returns nil exactly when the arrangement
solves, because `ProductSearch.run` counts a full prefix with no violation as a solution. `violates(_:prefix:
constraint:)` is true for every constraint `firstViolation` reports. `certifiedImpossible` is not a constraint.

A swap is the shared `CellPair` (no game type of its own). `CellPair`'s initializer does not check its values, so
`swapped` returns nil for a pair that is not (smaller, larger), lies outside the board, is not orthogonally adjacent,
touches a wall or a pinned square, or holds equal hues. The swap ids of an action may come in either order; play
normalizes the pair to (smaller, larger) square. Rejections leave every field unchanged. `fingerprint` of play is the `CanonicalJSON` fingerprint of the level fingerprint, the arrangement,
the moves and the outcome, without the last tick (as in Sinewave Sculptor). Rejection checks run in the order of spec
§Replay, invalid actions.
