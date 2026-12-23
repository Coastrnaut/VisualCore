# Contract: InterferenceOrchardCore, CyclicProfile.weightedSum and GridPoint.manhattanDistance (R03-G15-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G15; signatures may gain
defaulted parameters only.

## VisualCoreMath (shared, game-free)

```swift
extension CyclicProfile {                                     // CyclicProfile+WeightedSum.swift
    /// Σᵢ weights[i] · table[indices[i] mod n], n = table.count, each index wrapped by `RingTurns.wrapped` (negative
    /// indices allowed). nil for an empty table, lists of unequal length or an overflow; empty lists give 0. Terms
    /// added in list order. Exact and deterministic; cost O(terms).
    public static func weightedSum(table: [Int], weights: [Int], indices: [Int]) -> Int?
}
extension GridPoint {                                         // GridPoint+Distance.swift
    /// |x − other.x| + |y − other.y| + |z − other.z|; nil when a difference or the sum overflows. Symmetric, 0 only
    /// for equal points. Cost O(1).
    public func manhattanDistance(to other: GridPoint) -> Int?
}
```

## InterferenceOrchardCore

```swift
public struct InterferenceOrchardLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let maxSide = 8, maxEmitters = 4, maxTurnable = 3, maxSpots = 12, maxWaveNumber = 6,
                      maxIntensityBound = 192, maxBudget = 60, phaseSteps = 12, powerStops = 4, tableSteps = 24
    public let version, id, width, height, emitterCells: [[Int]], powers, phases, pinned, spotCells: [[Int]],
               growth: [Bool], waveNumber, lightThreshold, scorchCap, budget, certifiedImpossible
    public init(...) throws(InterferenceOrchardError)         // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(InterferenceOrchardError) -> InterferenceOrchardLevel
    public func canonicalData() -> Data                       // CanonicalJSON
    public var fingerprint: String                            // StableHash.sha256Hex of canonicalData()
    public var turnableEmitters: [Int]                        // emitters not pinned, in order
    public var startSetting: OrchardSetting
    public var settingCount: Int                              // 48^turnableEmitters.count
    public func emitterPoint(_ emitter: Int) -> GridPoint     // z 0
    public func spotPoint(_ spot: Int) -> GridPoint
}
public struct InterferenceOrchardError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id grid emitters power phase pinned spots waveNumber thresholds budget startSolved, and encoding
//       (decode-only); reasonCode = "r3-g15.<code>"

public struct OrchardSetting: Sendable, Hashable, Codable { powers: [Int]; phases: [Int]; var line: String }
public struct OrchardEmitterReadout: Sendable, Hashable { cell: GridPoint; power; phase; isPinned }
// a readout cell is GridPoint(x: pair[0], y: pair[1], z: 0) of the stored pair
public enum OrchardSpotState: String, Sendable, Hashable { case scorched, lit, dark }
public struct OrchardSpotReadout: Sendable, Hashable { cell: GridPoint; isGrowth; distances: [Int];
                                                       contributions: [Int]; intensity; state }
public struct OrchardReadout: Sendable, Equatable { emitters; spots }
public enum OrchardJudgement: Sendable, Hashable { solved, unripe(scorched: [Int], unlit: [Int], woken: [Int]),
                                                   impossible; canonicalText }
public enum InterferenceOrchardField {
    public static let table: [Int]                            // CyclicProfile.cosineTable(steps: 24, scale: 16)
    public static func distance(_ level: InterferenceOrchardLevel, emitter: Int, spot: Int) -> Int
    public static func contribution(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting,
                                    emitter: Int, spot: Int) -> Int   // p · C[(k · d + 2φ) mod 24]
    public static func intensities(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> [Int]
                                                              // weightedSum(C, powers, k · d + 2φ) per spot
    public static func readout(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> OrchardReadout
    public static func judge(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> OrchardJudgement
                                                              // impossible on a certified level, before the sum
    public static func physicalJudge(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> OrchardJudgement
    public static func turns(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> [DialTurn]
                                                              // per turnable emitter k: (2k,+1) (2k,−1) (2k+1,+1)
                                                              // (2k+1,−1), a power turn past a stop left out
    public static func turned(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting,
                              _ turn: DialTurn) -> OrchardSetting?   // nil for a pinned or unknown emitter or a stop
    public static func constraintCount(_ level: InterferenceOrchardLevel) -> Int      // 3
    public static func variables(_ level: InterferenceOrchardLevel) -> [Int]          // turnable emitters, in order
    public static let domainSize: Int                                                // 48: value 12 · power + phase
    public static func setting(_ level: InterferenceOrchardLevel, values: [Int]) -> OrchardSetting?
    public static func firstViolation(_ level: InterferenceOrchardLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: InterferenceOrchardLevel, prefix: [Int], constraint: Int) -> Bool
    public static func dialID(_ level: InterferenceOrchardLevel, control: Int) -> String?  // a<k> / p<k>
    public static func control(_ level: InterferenceOrchardLevel, id: String) -> Int?      // canonical ids only
    public static func readoutHash(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> String
    public static func judgementDigest(_ level: InterferenceOrchardLevel) -> String?  // nil above 4,096 settings
    public static func describe(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting, spot: Int) -> String
    public static func describe(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting, emitter: Int) -> String
}

public enum InterferenceOrchardAction: Sendable, Hashable, Codable {
    case turn(dial: String, direction: Int, tick: Int)        // dial id a<k> or p<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownDial badDirection pinnedEmitter powerStop budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeDial lockDial bumpStop flashBudget none; Cue.init(reason:)
public struct InterferenceOrchardPlay: Sendable, Equatable {
    public init(level: InterferenceOrchardLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                     // nil before the first accepted action
    public enum Outcome { open, failedCommit(OrchardJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: InterferenceOrchardAction)
        -> Result<InterferenceOrchardPlay.Outcome, ActionRejected>
}
public struct InterferenceOrchardPuzzle: PuzzleRules {        // rulesID "r03-g15-interference-orchard"
    public typealias State = OrchardSetting
    public typealias Move = DialTurn
    public let level; public var start: OrchardSetting
    // moves(in:) is turns(level, state); the budget belongs to play
}
```

## Constraint form

`prefix` holds domain values 12 · power + phase for the variables in `variables(level)` order, the shape
`ProductSearch.run` and `RefutationChecker.verify` take; a value outside 0 … 47 leaves its variable undecided. A prefix
shorter than the variable count is never refuted. On a full prefix `firstViolation` returns the smallest violated
constraint (0 scorched, 1 unlit, 2 woken) and nil exactly when the setting solves. `violates(_:prefix:constraint:)` is
true for every constraint the full setting violates. `certifiedImpossible` is not a constraint.

## Texts

- `OrchardJudgement.canonicalText`: `solved`, `impossible` or `unripe:<scorched>:<unlit>:<woken>`, each list joined by
  `,` (e.g. `unripe:0:1:`).
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `orchard <w>x<h> k<k> t<T> s<S>\n` +
  `emitters ` + per emitter `<i>:<x>,<y>a<power>p<phase>` (+ `#` when pinned) joined by `;` + `\n` +
  `spots ` + per spot `<i>:<x>,<y><g|d>=<intensity>[<contributions joined by ,>]<state: s|l|d>` joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per setting
  `<line> <judge canonicalText>\n`, successors the `turns` of each setting applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the setting, the moves and the
  outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
