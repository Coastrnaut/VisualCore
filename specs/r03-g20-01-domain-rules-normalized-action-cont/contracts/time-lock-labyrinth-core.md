# Contract: TimeLockLabyrinthCore (R03-G20-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G20; signatures may gain
defaulted parameters only. No VisualCore declaration is added or changed.

```swift
public struct TimeLockLabyrinthLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minSide = 2, maxSide = 12, minRoute = 2, maxRoute = 32, maxGates = 6, minLoop = 2,
                      maxLoop = 8, maxSentinels = 3, maxAmplitude = 4, maxHold = 6, maxHorizon = 120,
                      maxBudget = 40, digestLimit = 4096
    public let version: Int, id: String, columns: Int, rows: Int, route: [Int], gateIndices: [Int],
               gatePatterns: [[Int]], loop: Int, locked: [Int], sentinelPivots: [Int], sentinelAxes: [Int],
               sentinelAmplitudes: [Int], sentinelOffsets: [Int], sentinelDirections: [Int], hold: Int,
               horizon: Int, budget: Int, certifiedImpossible: Bool
    public init(...) throws(TimeLockLabyrinthError)            // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var grid: CellGrid                                  // rows × columns (valid after init)
    public var gateCount: Int, sentinelCount: Int
    public var freeGates: [Int]                                // gates not locked, in order
    public var startPatterns: LabyrinthPatterns                // the stored patterns
    public func startShuttle(_ sentinel: Int) -> ShuttleStep?  // nil outside 0 ..< sentinelCount
    public func corridor(_ sentinel: Int) -> [Int]             // its cells from offset −A to +A; [] out of range
    public func sentinelCell(_ sentinel: Int, offset: Int) -> Int?
}
public struct TimeLockLabyrinthError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id columns rows route routeStep routeRepeat loop gates patterns locked sentinels axes amplitudes
//       corridors offsets directions overlap hold horizon budget startContact startSolved, and encoding
//       (decode-only); reasonCode = "r3-g20.<code>"

public struct LabyrinthPatterns: Sendable, Hashable, Codable {
    public let gates: [[Int]]                                  // one list of 0/1 per gate, `loop` long
    public init(gates: [[Int]])
    public func isOpen(_ gate: Int, atTick tick: Int, loop: Int) -> Bool
        // gates[gate][RingTurns.wrapped(tick, count: loop)] == 1; false for a missing gate or slot or loop < 1
    public var line: String                                    // gates joined by "|", slots as digits
                                                               // (e.g. "0001|1000|0010")
}
public struct LabyrinthToggle: Sendable, Hashable, Codable {   // the puzzle's move
    public let gate: Int, slot: Int
    public init(gate: Int, slot: Int)
}
public struct LabyrinthTick: Sendable, Hashable {
    public let tick: Int
    public let routeIndex: Int                                 // the traveler's index on the route
    public let cells: [Int]                                    // traveler first, then every sentinel
    public let waited: Bool                                    // the traveler waited at a closed gate during the
                                                               // step that led to this tick (false at tick 0)
    public let contact: BodyContact?                           // BodyContact.first(previous:current:)
}
public enum LabyrinthJudgement: Sendable, Hashable {
    case escaped(tick: Int), caught(tick: Int, sentinel: Int), stranded, impossible
    public var canonicalText: String                           // escaped:15, caught:10:1, stranded, impossible
}
public struct LabyrinthReadout: Sendable, Equatable {
    public let ticks: [LabyrinthTick]                          // 0 … horizon, always the whole run
    public let judgement: LabyrinthJudgement                   // the physical judgement
}
public enum TimeLockLabyrinthRun {
    public static func steps(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> [[Int]]
                                                               // horizon + 1 rows: route index, then sentinel cells
    public static func readout(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> LabyrinthReadout
    public static func judge(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> LabyrinthJudgement
                                                               // impossible on a certified level, before the run
    public static func physicalJudge(_ level: TimeLockLabyrinthLevel,
                                     _ patterns: LabyrinthPatterns) -> LabyrinthJudgement
    public static func moves(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> [LabyrinthToggle]
        // every free gate in order, each slot 0 ..< loop in order
    public static func applied(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns,
                               _ toggle: LabyrinthToggle) -> LabyrinthPatterns?  // nil for a toggle not in moves
    public static func constraintCount(_ level: TimeLockLabyrinthLevel) -> Int   // 2
    public static func domainSizes(_ level: TimeLockLabyrinthLevel) -> [Int]     // 2 per free gate per slot
    public static func patterns(_ level: TimeLockLabyrinthLevel, values: [Int]) -> LabyrinthPatterns?
    public static func firstViolation(_ level: TimeLockLabyrinthLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: TimeLockLabyrinthLevel, prefix: [Int], constraint: Int) -> Bool
    public static func gateID(_ level: TimeLockLabyrinthLevel, gate: Int) -> String?    // g<k>, 0 … gates − 1
    public static func gate(_ level: TimeLockLabyrinthLevel, id: String) -> Int?       // canonical ids only
    public static func readoutHash(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> String
    public static func judgementDigest(_ level: TimeLockLabyrinthLevel) -> String?     // nil above 4,096
    public static func describe(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns, gate: Int) -> String
    public static func describe(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns, tick: Int) -> String
}

public enum TimeLockLabyrinthAction: Sendable, Hashable, Codable {
    case toggle(gate: String, slot: Int, tick: Int)            // gate id g<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownGate badSlot lockedGate budgetExhausted nothingToUndo
//   nothingToRedo
// Cue: shakeGate lockGate flashBudget none; Cue.init(reason:)
public struct TimeLockLabyrinthPlay: Sendable, Equatable {
    public init(level: TimeLockLabyrinthLevel)
    public let level
    public var patterns, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(LabyrinthJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: TimeLockLabyrinthAction) -> Result<TimeLockLabyrinthPlay.Outcome,
                                                                            ActionRejected>
}
public struct TimeLockLabyrinthPuzzle: PuzzleRules {           // rulesID "r03-g20-time-lock-labyrinth"
    public typealias State = LabyrinthPatterns
    public typealias Move = LabyrinthToggle
    public let level; public var start: LabyrinthPatterns
    // moves(in:) is TimeLockLabyrinthRun.moves; apply is applied; isSolved is physicalJudge is escaped;
    // the budget belongs to play
}
```

Play follows Pendulum Timeglass's play exactly in shape: a toggle costs one edit and records a snapshot (patterns and
edits) in `SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets
the start patterns with 0 edits spent as one undoable step; commit judges and ends the level when `escaped`
(`solved`) or `impossible`, otherwise records `failedCommit` and leaves play open.

## Constraint form

`prefix` holds raw values in `domainSizes(level)` order: per free gate in index order, per slot 0 ..< loop, 1 when
the gate is open in that slot. Locked gates are decided from the start with their stored patterns. A free gate is
decided once all its loop values are in the prefix and each is 0 or 1. `firstViolation` returns the smallest violated
constraint, nil when nothing fails:

- With every gate decided: the physical judgement; `caught` violates 1, `stranded` violates 0, `escaped` nothing.
- Otherwise the run is followed from tick 0 until the first tick t* at which the traveler stands at route index i
  with an undecided gate on i + 1 (the run up to t* is the same in every completion):
  - 1: a contact (shared cell or swap) at a tick ≤ t*;
  - 0: no contact by t*, and t* + (last − i) + hold > horizon.

On a full prefix it is nil exactly when `physicalJudge` is `escaped`. `violates(_:prefix:constraint:)` is true for
every constraint the prefix violates. `certifiedImpossible` is not a constraint. The model checked agreement with
brute force on every full assignment and soundness on every prefix of the fixture (12 variables, 4 solutions), the
three counterexamples (2, 2 and 3 variables; 0, 0 and 1 solutions) and five more fixed levels.

## Malformed patterns

`steps`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap: a missing gate or slot counts
as closed, extra gates and slots are ignored, and values other than 1 count as closed. `describe` gives "" for a gate
or tick out of range. Play and the puzzle only ever build well-formed patterns (locked gates as stored).

## Texts

- `LabyrinthJudgement.canonicalText`: `escaped:<a>`, `caught:<t>:<sentinel>`, `stranded`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(gate:)` names the gate, its route index and cell (column, row), whether it is locked and the slots in
  which it is open; `describe(tick:)` names the tick, the traveler's route index and cell, whether it waited, every
  sentinel's cell and any contact. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `grid <columns>x<rows> loop <L> hold <h> horizon <H>\n` +
  `route ` + the route cells joined by `,` + `\n` +
  `gates ` + per gate `<g>:<route index>` (+ `l` when locked) joined by `;` + `\n` +
  `sentinels ` + per sentinel `<j>:<pivot>,<axis>,<A>,<offset>,<direction>` joined by `;` + `\n` +
  `patterns <patterns line>\n` +
  `ticks ` + per tick 0 … horizon `<route index>@` + the cells (traveler, sentinels) joined by `,`, ticks joined by
  `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per pattern set
  `<line> <judge canonicalText>\n`, successors the `moves` of each applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the patterns line, the edits spent
  and the outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
