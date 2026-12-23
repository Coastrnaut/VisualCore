# Contract: WavefrontWeaverCore and CyclicProfile.travelIndex (R03-G18-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G18; signatures may gain
defaulted parameters only.

## VisualCoreMath (shared, game-free)

```swift
extension CyclicProfile {                                      // CyclicProfile+Travel.swift
    /// waveNumber · distance + offset, nil when the product or the sum overflows Int; unwrapped (weightedSum and
    /// RingTurns.wrapped reduce it). Any integers; deterministic, O(1).
    public static func travelIndex(waveNumber: Int, distance: Int, offset: Int) -> Int?
}
```

Interference Orchard's private `tableIndex` (k · d + 2 · phase) is the same arithmetic; it is left unchanged here (its
gate waits on simulator checks) and may adopt the shared function in a later change.

## WavefrontWeaverCore

```swift
public struct WavefrontWeaverLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let maxSide = 4, minCells = 2, maxCells = 64, maxSources = 4, maxRocks = 16, maxTargets = 8,
                      maxForbidden = 8, maxBudget = 60, digestLimit = 4096, scale = 8, steps = 12
    public static let wavelengths: [Int]                       // [2, 3, 4, 6, 12]
    public let version: Int, id: String, size: [Int], wavelength: Int, sourceCells: [[Int]], sourcePhases: [Int],
               anchored: [Int], locked: [Int], rockCells: [[Int]], targetCells: [[Int]], forbiddenCells: [[Int]],
               budget: Int, certifiedImpossible: Bool
    public init(...) throws(WavefrontWeaverError)              // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(WavefrontWeaverError) -> WavefrontWeaverLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var latticeSize: GridPoint
    public var waveNumber: Int                                 // 12 / wavelength
    public var cells: [GridPoint]                              // every lattice cell, x fastest, then y, then z
    public func cellIndex(_ cell: GridPoint) -> Int?           // x + sx·(y + sy·z); nil outside the lattice
    public var movableSources: [Int]                           // sources not anchored, in order
    public var tunableSources: [Int]                           // sources not locked, in order
    public var startState: WeaveState
    public func isRock(_ cell: GridPoint) -> Bool
}
public struct WavefrontWeaverError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id size wavelength sources anchored locked rocks targets forbidden cells budget startSolved, and
//       encoding (decode-only); reasonCode = "r3-g18.<code>"

public struct WeaveState: Sendable, Hashable, Codable {
    public let positions: [GridPoint]                          // one per source
    public let phases: [Int]                                   // one per source, 0 … 11
    public init(positions: [GridPoint], phases: [Int])
    public var line: String                                    // "<x>,<y>,<z>p<φ>" per source joined by ";"
}
public struct WeaveCellReadout: Sendable, Hashable {
    public let cell: GridPoint
    public let distances: [Int]                                // per source, manhattanDistance
    public let arrivals: [Int]                                 // per source, (waveNumber · d + φ) mod 12
    public let intensity: Int                                  // weightedSum over the cosine table, −32 … 32
    public let isNode: Bool                                    // every arrival 0
}
public enum WeaveMarkState: Sendable, Hashable { case lit, dark, burning, quiet }   // targets lit/dark;
                                                                             // forbidden burning/quiet
public struct WavefrontReadout: Sendable, Equatable {
    public let cells: [WeaveCellReadout]                       // in level.cells order
    public let targets: [WeaveMarkState]; public let forbidden: [WeaveMarkState]
    public var nodes: [GridPoint]                              // node cells in cells order
}
public enum WeaveJudgement: Sendable, Hashable {
    case woven, unwoven(missing: [Int], burning: [Int]), impossible
    public var canonicalText: String
}
public enum WeaveMove: Sendable, Hashable, Codable {
    case move(source: Int, axis: LatticeAxis)
    case turn(DialTurn)                                        // control = the source index
}
public enum WavefrontWeaverField {
    public static let cosineTable: [Int]                       // CyclicProfile.cosineTable(steps: 12, scale: 8)!
    public static func cell(_ level: WavefrontWeaverLevel, _ state: WeaveState, at cell: GridPoint) -> WeaveCellReadout
    public static func readout(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WavefrontReadout
    public static func judge(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WeaveJudgement
                                                               // impossible on a certified level, before the field
    public static func physicalJudge(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WeaveJudgement
    public static func moves(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> [WeaveMove]
        // per source k in order: if movable, each axis in LatticeAxis order whose target cell is free; then, if
        // tunable, turn (k, +1), turn (k, −1)
    public static func applied(_ level: WavefrontWeaverLevel, _ state: WeaveState,
                               _ move: WeaveMove) -> WeaveState?  // nil for any move not in moves(level, state)
    public static func constraintCount(_ level: WavefrontWeaverLevel) -> Int   // 3
    public static func domainSizes(_ level: WavefrontWeaverLevel) -> [Int]     // per source in order: cell count if
                                                                               // movable, then 12 if tunable
    public static func state(_ level: WavefrontWeaverLevel, values: [Int]) -> WeaveState?
    public static func firstViolation(_ level: WavefrontWeaverLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: WavefrontWeaverLevel, prefix: [Int], constraint: Int) -> Bool
    public static func sourceID(_ level: WavefrontWeaverLevel, source: Int) -> String?  // s<k> for 0 … n − 1
    public static func source(_ level: WavefrontWeaverLevel, id: String) -> Int?        // canonical ids only
    public static func readoutHash(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> String
    public static func judgementDigest(_ level: WavefrontWeaverLevel) -> String?  // nil above 4,096 states
    public static func describe(_ level: WavefrontWeaverLevel, _ state: WeaveState, target: Int) -> String
    public static func describe(_ level: WavefrontWeaverLevel, _ state: WeaveState, forbidden: Int) -> String
    public static func describe(_ level: WavefrontWeaverLevel, _ state: WeaveState, source: Int) -> String
}

public enum WavefrontWeaverAction: Sendable, Hashable, Codable {
    case move(source: String, axis: Int, tick: Int)           // source id s<k>, axis raw 0 … 5
    case turn(source: String, direction: Int, tick: Int)      // direction +1 or −1
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownSource badDirection anchoredSource lockedPhase blockedCell
//   budgetExhausted nothingToUndo nothingToRedo
// Cue: shakeSource lockSource bumpCell flashBudget none; Cue.init(reason:)
public struct WavefrontWeaverPlay: Sendable, Equatable {
    public init(level: WavefrontWeaverLevel)
    public let level
    public var state, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(WeaveJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: WavefrontWeaverAction) -> Result<WavefrontWeaverPlay.Outcome, ActionRejected>
}
public struct WavefrontWeaverPuzzle: PuzzleRules {             // rulesID "r03-g18-wavefront-weaver"
    public typealias State = WeaveState
    public typealias Move = WeaveMove
    public let level; public var start: WeaveState
    // moves(in:) is WavefrontWeaverField.moves; apply is applied; isSolved is physicalJudge == .woven;
    // the budget belongs to play
}
```

## Constraint form

`prefix` holds raw values for the variables in `domainSizes(level)` order, the shape `ProductSearch.run` and
`RefutationChecker.verify` take: per source in index order its cell index (if movable, 0 ..< cell count, x fastest)
and then its phase (if tunable, 0 … 11). An anchored source's cell and a locked source's phase come from the start. A
source is decided once all its variables are in the prefix; a value outside its domain leaves it undecided.
`firstViolation` returns the smallest violated constraint, nil when nothing decided fails:

- 0: a decided source on a rock, or on the cell of another decided source (the cell index is always inside);
- 1: a target cell that some decided source reaches with a non-zero arrival (it can never become a node);
- 2: a forbidden cell that every source reaches at arrival 0, all sources decided.

On a full prefix it is nil exactly when the placement is legal and `physicalJudge` is `woven`.
`violates(_:prefix:constraint:)` is true for every constraint the decided sources violate. `certifiedImpossible` is
not a constraint. The search covers legal placements, not reachability.

## Malformed states

`cell`, `readout`, `judge`, `physicalJudge`, `readoutHash` and the `describe` functions never trap: a state with fewer
cells or phases than sources takes the level's start values for the missing ones, extra entries are dropped, and every
phase is wrapped modulo 12 (`RingTurns.wrapped`), so −1 reads as 11. A distance or index that overflows gives arrival
6 and intensity contribution −8 (never a node). An index outside the targets, forbidden cells or sources gives "" from
`describe`. Play and the puzzle only ever build well-formed states.

## Texts

- `WeaveJudgement.canonicalText`: `woven`, `impossible` or `unwoven:<missing>:<burning>`, index lists joined by `,`
  (e.g. `unwoven:0,1,2:`).
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `WeaveMarkState` text: `l`, `d`, `b`, `q`.
- `describe(target:)` names the target, its cell, whether it is a bright node and each source's arrival in twelfths;
  `describe(forbidden:)` likewise with "burning" or "quiet"; `describe(source:)` names the source, its cell, its phase
  in twelfths and whether it is anchored or locked. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `lattice <sx>,<sy>,<sz> lambda <λ>\n` +
  `sources ` + per source `<i>:<x>,<y>,<z>p<φ>` (+ `a` when anchored, `l` when locked) joined by `;` + `\n` +
  `nodes ` + node cells `<x>,<y>,<z>` in cells order joined by `;` + `\n` +
  `intensity ` + every cell's intensity in cells order joined by `,` + `\n` +
  `targets ` + per target `<i>:<state text>` joined by `;` + `\n` +
  `forbidden ` + per forbidden cell `<i>:<state text>` joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per state
  `<line> <judge canonicalText>\n`, successors the `moves` of each state applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the state line, the moves spent and
  the outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
