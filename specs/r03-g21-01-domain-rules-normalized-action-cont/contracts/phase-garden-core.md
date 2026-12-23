# Contract: PhaseGardenCore (R03-G21-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G21; signatures may gain
defaulted parameters only. No VisualCore declaration is added or changed.

```swift
public struct PhaseGardenLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minFlowers = 2, maxFlowers = 4, minPeriod = 3, maxPeriod = 12, maxStamina = 6, maxLinks = 12,
                      maxNudge = 3, minLoop = 2, maxLoop = 8, maxHold = 6, maxHorizon = 120, maxBudget = 40,
                      digestLimit = 4096
    public let version: Int, id: String, periods: [Int], phases: [Int], stamina: [Int], linkFrom: [Int],
               linkTo: [Int], linkNudge: [Int], loop: Int, gusts: [Int], locked: [Int], hold: Int, horizon: Int,
               budget: Int, certifiedImpossible: Bool
    public init(...) throws(PhaseGardenError)                  // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(PhaseGardenError) -> PhaseGardenLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var flowerCount: Int, linkCount: Int
    public var freeSlots: [Int]                                // slots not locked, in order
    public var startGusts: GustLoop                            // the stored loop
}
public struct PhaseGardenError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id flowers periods phases stamina links loop gusts locked hold horizon budget startSolved, and
//       encoding (decode-only); reasonCode = "r3-g21.<code>"

public struct GustLoop: Sendable, Hashable, Codable {
    public let values: [Int]                                   // one per slot: 0 calm, k a gust on flower k − 1
    public init(values: [Int])
    public func gust(atTick tick: Int) -> Int                  // values[RingTurns.wrapped(tick, count: count)];
                                                               // 0 for an empty loop
    public var line: String                                    // the values as digits, e.g. "020202"
}
public struct GardenEdit: Sendable, Hashable, Codable {        // the puzzle's move
    public let slot: Int, value: Int
    public init(slot: Int, value: Int)
}
public struct GardenTick: Sendable, Hashable {
    public let tick: Int
    public let phases: [Int]                                   // after the tick's resets
    public let bloomed: [Int]                                  // in bloom (cascade) order; [] at tick 0
    public let lone: [Int]                                     // lone counts after the tick
}
public enum GardenJudgement: Sendable, Hashable {
    case synced(tick: Int), wilted(tick: Int, flower: Int), unsynced, impossible
    public var canonicalText: String                           // synced:8, wilted:8:2, unsynced, impossible
}
public struct GardenReadout: Sendable, Equatable {
    public let ticks: [GardenTick]                             // 0 … horizon, always the whole run
    public let judgement: GardenJudgement                      // the physical judgement
}
public enum PhaseGardenRun {
    public static func ticks(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> [GardenTick]
    public static func readout(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> GardenReadout
    public static func judge(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> GardenJudgement
                                                               // impossible on a certified level, before the run
    public static func physicalJudge(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> GardenJudgement
    public static func moves(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> [GardenEdit]
        // every free slot in order, each value 0 … n in order, the current value skipped
    public static func applied(_ level: PhaseGardenLevel, _ gusts: GustLoop,
                               _ edit: GardenEdit) -> GustLoop?          // nil for an edit not in moves
    public static func constraintCount(_ level: PhaseGardenLevel) -> Int // 2
    public static func domainSizes(_ level: PhaseGardenLevel) -> [Int]   // n + 1 per free slot
    public static func gusts(_ level: PhaseGardenLevel, values: [Int]) -> GustLoop?
    public static func firstViolation(_ level: PhaseGardenLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: PhaseGardenLevel, prefix: [Int], constraint: Int) -> Bool
    public static func slotID(_ level: PhaseGardenLevel, slot: Int) -> String?       // s<k>, 0 … loop − 1
    public static func slot(_ level: PhaseGardenLevel, id: String) -> Int?          // canonical ids only
    public static func flowerID(_ level: PhaseGardenLevel, value: Int) -> String?   // calm for 0, f<k> for k + 1
    public static func value(_ level: PhaseGardenLevel, flowerID: String) -> Int?   // canonical ids only
    public static func readoutHash(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> String
    public static func judgementDigest(_ level: PhaseGardenLevel) -> String?        // nil above 4,096
    public static func describe(_ level: PhaseGardenLevel, _ gusts: GustLoop, flower: Int) -> String
    public static func describe(_ level: PhaseGardenLevel, _ gusts: GustLoop, tick: Int) -> String
}

public enum PhaseGardenAction: Sendable, Hashable, Codable {
    case setGust(slot: String, flower: String, tick: Int)      // slot s<k>; flower calm or f<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownSlot unknownFlower lockedSlot unchanged budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeSlot lockSlot flashBudget none; Cue.init(reason:)
public struct PhaseGardenPlay: Sendable, Equatable {
    public init(level: PhaseGardenLevel)
    public let level
    public var gusts, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(GardenJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: PhaseGardenAction) -> Result<PhaseGardenPlay.Outcome, ActionRejected>
}
public struct PhaseGardenPuzzle: PuzzleRules {                 // rulesID "r03-g21-phase-garden"
    public typealias State = GustLoop
    public typealias Move = GardenEdit
    public let level; public var start: GustLoop
    // moves(in:) is PhaseGardenRun.moves; apply is applied; isSolved is physicalJudge is synced;
    // the budget belongs to play
}
```

Play follows Time-Lock Labyrinth's play exactly in shape: an edit costs one edit and records a snapshot (gusts and
edits) in `SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets
the start loop with 0 edits spent as one undoable step; commit judges and ends the level when `synced` (`solved`) or
`impossible`, otherwise records `failedCommit` and leaves play open.

## Constraint form

`prefix` holds raw values in `domainSizes(level)` order: per free slot in order, the slot's gust 0 … n. Locked slots
are decided from the start with their stored values. `firstViolation` returns the smallest violated constraint, nil
when nothing fails:

- With every slot decided, or when the first tick using an undecided slot is at or after the horizon: the physical
  judgement; `wilted` violates 1, `unsynced` violates 0, `synced` nothing.
- Otherwise t* is the first tick t whose slot t mod loop is undecided; ticks 1 … t* are run with the real rules (they
  are the same in every completion):
  - 0: a sync at T ≤ t* with T + hold > horizon;
  - 1: a wilt at a tick ≤ t*;
  - nil: a sync whose hold ends by t* with no wilt;
  - 0: no sync by t*, and t* + 1 + hold > horizon.

On a full prefix it is nil exactly when `physicalJudge` is `synced`. `violates(_:prefix:constraint:)` is true for
every constraint the prefix violates. `certifiedImpossible` is not a constraint. A prefix that is too long or holds a
value outside 0 … n violates nothing (the search never builds one). The model checked agreement with brute force on
every full assignment and soundness on every prefix of the fixture (6 variables, 68 solutions), the three
counterexamples (2 variables each; 1, 0 and 0 solutions) and five more fixed levels.

## Malformed loops

`ticks`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap: a missing slot or a value
outside 1 … n counts as calm, extra slots are ignored. `describe` gives "" for a flower or tick out of range. Play and
the puzzle only ever build well-formed loops (locked slots as stored).

## Texts

- `GardenJudgement.canonicalText`: `synced:<T>`, `wilted:<t>:<flower>`, `unsynced`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(flower:)` names the flower, its cycle, start phase and stamina, its outgoing links with nudges and the
  slots that gust it; `describe(tick:)` names the tick, every flower's phase, the blooms in order, whether the bloom
  was shared, and every lone count against its stamina. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `garden <n> loop <L> hold <h> horizon <H>\n` +
  `flowers ` + per flower `<i>:<period>,<phase>,<stamina>` joined by `;` + `\n` +
  `links ` + per link `<from>><to>+<nudge>` joined by `;` (empty when there is none) + `\n` +
  `gusts <loop line>\n` +
  `ticks ` + per tick 0 … horizon the phases joined by `,`, `/`, the bloom list joined by `,`, `/`, the lone counts
  joined by `,`, ticks joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per loop
  `<line> <judge canonicalText>\n`, successors the `moves` of each applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the loop line, the edits spent and
  the outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
