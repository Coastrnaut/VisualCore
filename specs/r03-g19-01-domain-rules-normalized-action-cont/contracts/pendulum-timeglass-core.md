# Contract: PendulumTimeglassCore, ShuttleStep and BodyContact (R03-G19-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G19; signatures may gain
defaulted parameters only.

## VisualCoreMath (shared, game-free)

```swift
public struct ShuttleStep: Sendable, Hashable, Codable {       // ShuttleStep.swift
    /// A body that shuttles one step at a time between −amplitude and +amplitude (an exact triangle wave).
    public let amplitude: Int                                  // ≥ 1
    public let offset: Int                                     // −amplitude … +amplitude
    public let direction: Int                                  // +1 or −1; at an end it points inward
    /// Nil unless amplitude ≥ 1, |offset| ≤ amplitude, direction is ±1 and, at offset ±amplitude, points inward.
    public init?(amplitude: Int, offset: Int, direction: Int)
    /// One step: offset + direction; when the new offset is an end, the direction reverses. Total, O(1), no
    /// overflow (the offset never leaves −amplitude … +amplitude).
    public func stepped() -> ShuttleStep
}

public struct BodyContact: Sendable, Hashable, Codable {       // BodyContact.swift
    public let first: Int                                      // the lower body index
    public let second: Int                                     // the higher body index
    public let swapped: Bool                                   // true: they exchanged positions; false: they share one
    public init(first: Int, second: Int, swapped: Bool)
    /// The first contact among bodies on integer positions, pairs in order (0, 1), (0, 2), …, (1, 2), …: for each
    /// pair the shared-position test at `current`, then the swap test (previous[i] == current[j] and
    /// previous[j] == current[i]) when `previous` is given with the same count. Nil when no pair touches.
    public static func first(previous: [Int]?, current: [Int]) -> BodyContact?
}
```

## PendulumTimeglassCore

```swift
public struct PendulumTimeglassLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minWidth = 2, maxWidth = 24, maxPendulums = 4, maxAmplitude = 4, minLoop = 2, maxLoop = 8,
                      maxHorizon = 120, maxBudget = 40, digestLimit = 4096
    public let version: Int, id: String, width: Int, pivots: [Int], amplitudes: [Int], offsets: [Int],
               directions: [Int], marks: [Int], loop: Int, startHolds: [[Int]], locked: [Int], horizon: Int,
               window: [Int], budget: Int, certifiedImpossible: Bool
    public init(...) throws(PendulumTimeglassError)            // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(PendulumTimeglassError) -> PendulumTimeglassLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var pendulumCount: Int
    public var freePendulums: [Int]                            // pendulums not locked, in order
    public var startSchedule: TimeglassSchedule
    public func startShuttle(_ pendulum: Int) -> ShuttleStep?  // nil outside 0 ..< pendulumCount
}
public struct PendulumTimeglassError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id width pendulums amplitudes tracks offsets directions marks loop holds locked horizon window
//       budget startContact startSolved, and encoding (decode-only); reasonCode = "r3-g19.<code>"

public struct TimeglassSchedule: Sendable, Hashable, Codable {
    public let holds: [[Int]]                                  // one sorted, distinct list per slot
    public init(holds: [[Int]])
    public func isHeld(_ pendulum: Int, atTick tick: Int, loop: Int) -> Bool
        // pendulum in holds[RingTurns.wrapped(tick, count: loop)]; false for a missing slot or loop < 1
    public var line: String                                    // slots joined by "|", "-" for an empty slot,
                                                               // pendulums joined by "," (e.g. "-|-|2|1,2")
}
public struct TimeglassToggle: Sendable, Hashable, Codable {   // the puzzle's move
    public let pendulum: Int, slot: Int
    public init(pendulum: Int, slot: Int)
}
public struct TimeglassTick: Sendable, Hashable {
    public let tick: Int
    public let positions: [Int]                                // pivot + offset per pendulum
    public let held: [Bool]                                    // held during the step that led to this tick
                                                               // (all false at tick 0)
    public let contact: BodyContact?                           // BodyContact.first(previous:current:)
}
public enum TimeglassJudgement: Sendable, Hashable {
    case synced(tick: Int), contact(tick: Int, first: Int, second: Int), unsynced, impossible
    public var canonicalText: String                           // synced:11, contact:6:0,1, unsynced, impossible
}
public struct TimeglassReadout: Sendable, Equatable {
    public let ticks: [TimeglassTick]                          // 0 … horizon, always the whole run
    public let judgement: TimeglassJudgement                   // the physical judgement
}
public enum PendulumTimeglassRun {
    public static func positions(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> [[Int]]
                                                               // horizon + 1 rows; ShuttleStep per unheld step
    public static func readout(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> TimeglassReadout
    public static func judge(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> TimeglassJudgement
                                                               // impossible on a certified level, before the run
    public static func physicalJudge(_ level: PendulumTimeglassLevel,
                                     _ schedule: TimeglassSchedule) -> TimeglassJudgement
    public static func moves(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> [TimeglassToggle]
        // every free pendulum in order, each slot 0 ..< loop in order
    public static func applied(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule,
                               _ toggle: TimeglassToggle) -> TimeglassSchedule?  // nil for a toggle not in moves
    public static func constraintCount(_ level: PendulumTimeglassLevel) -> Int   // 2
    public static func domainSizes(_ level: PendulumTimeglassLevel) -> [Int]     // 2 per free pendulum per slot
    public static func schedule(_ level: PendulumTimeglassLevel, values: [Int]) -> TimeglassSchedule?
    public static func firstViolation(_ level: PendulumTimeglassLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: PendulumTimeglassLevel, prefix: [Int], constraint: Int) -> Bool
    public static func pendulumID(_ level: PendulumTimeglassLevel, pendulum: Int) -> String?  // p<k>, 0 … n − 1
    public static func pendulum(_ level: PendulumTimeglassLevel, id: String) -> Int?         // canonical ids only
    public static func readoutHash(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> String
    public static func judgementDigest(_ level: PendulumTimeglassLevel) -> String?  // nil above 4,096 schedules
    public static func describe(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule,
                                pendulum: Int) -> String
    public static func describe(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule, tick: Int) -> String
}

public enum PendulumTimeglassAction: Sendable, Hashable, Codable {
    case toggle(pendulum: String, slot: Int, tick: Int)       // pendulum id p<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownPendulum badSlot lockedPendulum budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakePendulum lockPendulum flashBudget none; Cue.init(reason:)
public struct PendulumTimeglassPlay: Sendable, Equatable {
    public init(level: PendulumTimeglassLevel)
    public let level
    public var schedule, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(TimeglassJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: PendulumTimeglassAction) -> Result<PendulumTimeglassPlay.Outcome,
                                                                            ActionRejected>
}
public struct PendulumTimeglassPuzzle: PuzzleRules {           // rulesID "r03-g19-pendulum-timeglass"
    public typealias State = TimeglassSchedule
    public typealias Move = TimeglassToggle
    public let level; public var start: TimeglassSchedule
    // moves(in:) is PendulumTimeglassRun.moves; apply is applied; isSolved is physicalJudge is synced;
    // the budget belongs to play
}
```

Play follows Wavefront Weaver's play exactly in shape: a toggle costs one edit and records a snapshot (schedule and
edits) in `SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets
the start schedule with 0 edits spent as one undoable step; commit judges and ends the level when `synced`
(`solved`) or `impossible`, otherwise records `failedCommit` and leaves play open.

## Constraint form

`prefix` holds raw values in `domainSizes(level)` order: per free pendulum in index order, per slot 0 ..< loop, 1
when the pendulum is held in that slot. Locked pendulums are decided from the start with their start holds. A free
pendulum is decided once all its loop values are in the prefix and each is 0 or 1. The run of the decided pendulums
uses only their own holds (a pendulum's run never depends on another's). `firstViolation` returns the smallest
violated constraint, nil when nothing decided fails:

- 0: a decided pendulum that stands on its mark at no tick of the window;
- 1: scanning ticks 0 … horizon, a contact among decided pendulums (shared position or swap) comes before any window
  tick at which every decided pendulum stands on its mark, or no such tick exists.

On a full prefix it is nil exactly when `physicalJudge` is `synced`. `violates(_:prefix:constraint:)` is true for
every constraint the decided pendulums violate. `certifiedImpossible` is not a constraint. The model checked
agreement with brute force and prefix soundness on every prefix of every full assignment of the fixture (12
variables, 1 solution) and the three counterexamples (4, 2 and 4 variables; 0, 0 and 1 solutions).

## Malformed schedules

`positions`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap: a schedule with fewer slots
than the loop treats the missing slots as empty, extra slots are ignored, and pendulum indices outside 0 ..< n are
ignored. `describe` gives "" for a pendulum or tick out of range. Play and the puzzle only ever build well-formed
schedules (sorted, distinct, locked pendulums' holds as at the start).

## Texts

- `TimeglassJudgement.canonicalText`: `synced:<t>`, `contact:<t>:<i>,<j>`, `unsynced`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(pendulum:)` names the pendulum, its pivot, amplitude, mark, whether it is locked and the slots that hold
  it; `describe(tick:)` names the tick, every bob's position, which are held, which stand on their marks and any
  contact. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `line <width> loop <L> horizon <H> window <a>,<b>\n` +
  `pendulums ` + per pendulum `<k>:<pivot>,<A>,<offset>,<direction>m<mark>` (+ `l` when locked) joined by `;` + `\n` +
  `holds <schedule line>\n` +
  `ticks ` + per tick 0 … horizon the positions joined by `,`, ticks joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per schedule
  `<line> <judge canonicalText>\n`, successors the `moves` of each schedule applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the schedule line, the edits spent
  and the outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
