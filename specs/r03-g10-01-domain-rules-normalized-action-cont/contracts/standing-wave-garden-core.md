# Contract: StandingWaveGardenCore and IntervalModes (R03-G10-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G10; signatures may gain
defaulted parameters only.

## VisualCoreMath.IntervalModes (shared)

```swift
public enum IntervalModes {
    /// The 2 · halfTurnSteps entries round-half-even(scale · sin(π · k / halfTurnSteps)), k = 0 ..< 2h: entry
    /// (k − h/2) mod 2h of CyclicProfile.cosineTable(steps: 2h, scale:). halfTurnSteps even, 2 … 32,768; scale
    /// 1 … 2^20; nil outside.
    public static func sineTable(halfTurnSteps: Int, scale: Int) -> [Int]?
    /// round-half-away-from-zero(halfTurnSteps · mode · position / length) via GridPoint.roundedQuotient: the index of
    /// sin(π · mode · position / length) in a table of `sineTable(halfTurnSteps:scale:)`. Requires length ≥ 1,
    /// mode ≥ 0, 0 ≤ position ≤ length and halfTurnSteps ≥ 1; returns nil outside and when the product
    /// halfTurnSteps · mode · position overflows Int (checked with overflow-reporting multiplication).
    public static func phaseIndex(mode: Int, position: Int, length: Int, halfTurnSteps: Int) -> Int?
    /// table[phaseIndex(mode:position:length:halfTurnSteps: table.count / 2) mod table.count]; nil when the index is
    /// nil or the table is empty or of odd size.
    public static func sample(_ table: [Int], mode: Int, position: Int, length: Int) -> Int?
}
```

## StandingWaveGardenCore

```swift
public struct StandingWaveGardenLevel: Codable, Sendable, Hashable {
    public struct Wall: Codable, Sendable, Hashable { position, allowedPositions }
    public struct Bed: Codable, Sendable, Hashable { mode, allowedModes, amplitude }
    public struct Seed: Codable, Sendable, Hashable { position, lo, hi }
    public struct Thorn: Codable, Sendable, Hashable { seed, lo, hi }
    public static let schemaVersion = 1
    public static let halfTurnSteps = 24, tableScale = 16, maxSettings = 1_000_000
    public let version, id, width, walls, beds, seeds, thorns, budget, certifiedImpossible
    public init(...) throws(StandingWaveGardenError)       // validates in the order of plan.md
    public static func decode(_ data: Data) throws(StandingWaveGardenError) -> StandingWaveGardenLevel
    public func canonicalData() -> Data                     // CanonicalJSON
    public var fingerprint: String                          // StableHash.sha256Hex of canonicalData()
    public var startSetting: GardenSetting
    public var settingCount: Int
}
public struct StandingWaveGardenError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id width wallCount wall bedCount mode amplitude seedCount seedOrder window thornCount thorn budget
//       impossibleFlag settings, and encoding (decode-only: unreadable or non-canonical bytes);
//       reasonCode = "r3-g10.<code>"

public struct GardenSetting: Sendable, Hashable, Codable { walls: [Int]; modes: [Int]; var line: String }
public enum GardenDial: Sendable, Hashable, Codable { case mode(bed: Int), wall(index: Int)
    public var controlID: String                            // bed<j>.mode, wall<i>.position
    public init?(controlID: String) }                       // canonical integer index
public struct GardenBed: Sendable, Hashable { left, right, length, mode, amplitude }
public enum GardenPlace: Sendable, Hashable { case bed(Int), wall(Int) }
public struct GardenReadout: Sendable, Equatable { beds: [GardenBed]; places: [GardenPlace]; heights: [Int];
                                                   sweeps: [ClosedRange<Int>] }
public enum GardenJudgement: Sendable, Hashable { solved, seedOutsideSocket(seed:height:),
                                                  thornSnagged(thorn:low:high:), impossible }
public enum StandingWaveGardenField {
    public static let table: [Int]                          // IntervalModes.sineTable(halfTurnSteps: 24, scale: 16)!
    public static func beds(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> [GardenBed]
    public static func readout(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> GardenReadout
    public static func judge(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> GardenJudgement
                                                            // impossible on a certified level, before the field
    public static func physicalJudge(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> GardenJudgement
    public static func constraintCount(_ level: StandingWaveGardenLevel) -> Int   // seeds + thorns
    public static func setting(_ level: StandingWaveGardenLevel, values: [Int]) -> GardenSetting?
    public static func stepped(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, dial: GardenDial,
                               direction: Int) -> GardenSetting? // nil: bad direction, shape, fixed dial, wall stop
    public static func variables(_ level: StandingWaveGardenLevel) -> [GardenDial]  // adjustable, garden order
    public static func domain(_ level: StandingWaveGardenLevel, _ dial: GardenDial) -> [Int]
    public static func firstViolation(_ level: StandingWaveGardenLevel, prefix: [Int]) -> Int?  // constraint or nil
    public static func violates(_ level: StandingWaveGardenLevel, prefix: [Int], constraint: Int) -> Bool
    public static func dialSteps(_ level: StandingWaveGardenLevel, from: GardenSetting, to: GardenSetting) -> Int?
    public static func readoutHash(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> String
    public static func judgementDigest(_ level: StandingWaveGardenLevel) -> String?   // nil above 4,096 boards
    public static func describe(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, bed: Int) -> String
    public static func describe(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, seed: Int) -> String
    public static func describe(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, thorn: Int) -> String
}

public enum StandingWaveGardenAction: Sendable, Hashable, Codable {
    case step(control: String, direction: Int, tick: Int)   // control ids bed<j>.mode | wall<i>.position
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int; public var controlID: String
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownControl badDirection fixedDial wallStop budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeDial lockDial stopWall flashBudget none; Cue.init(reason:)
public struct StandingWaveGardenPlay: Sendable, Equatable {
    public init(level: StandingWaveGardenLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                    // nil before the first accepted action
    public enum Outcome { open, failedCommit(GardenJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: StandingWaveGardenAction)
        -> Result<StandingWaveGardenPlay.Outcome, ActionRejected>
}
public struct StandingWaveGardenPuzzle: PuzzleRules {        // rulesID "r03-g10-standing-wave-garden"
    public typealias State = GardenSetting
    public struct Move: Hashable, Sendable, Codable { dial: GardenDial; direction: Int }
    public let level; public var start: GardenSetting
}
```

`prefix` holds domain indices of the variables in `variables(level)` order (garden order), the shape
`ProductSearch.run` and `RefutationChecker.verify` take. Constraints are numbered: seed s is s (0 ..< seeds), thorn t
is `seeds + t`. On a partial prefix a seed is judged only when its place and its bed's mode are decided (research G4);
it then reports its socket (constraint s) or, if the socket holds, the first thorn on it that its rise brushes. On a
full prefix `firstViolation` returns the constraint of the judgement's first failure and nil exactly when the setting
solves, because `ProductSearch.run` counts a full prefix with no violation as a solution.
`violates(_:prefix:constraint:)` is true for every constraint `firstViolation` reports. `certifiedImpossible` is not a
constraint.

`dialSteps` counts mode steps on rings (`RingTurns.distance`) and wall steps as index differences (no wrap).
Rejections leave every field unchanged. `fingerprint` of play is the `CanonicalJSON` fingerprint of the level
fingerprint, the setting, moves and outcome, without the last tick (as in Polar Waveglass). Rejection checks run in the
order of spec §Invalid action: level ended, stale tick, unknown control, bad direction, fixed dial, wall stop, budget
exhausted.
