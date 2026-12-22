# Contract: SinewaveSculptorCore, GridBox2 and CyclicOrder (R03-G11-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G11; signatures may gain
defaulted parameters only.

## VisualCoreMath.GridBox2 (shared)

```swift
public struct GridBox2: Sendable, Hashable, Codable {
    /// The largest magnitude of any coordinate the box or a segment end may have: 2^30, so every cross product of the
    /// segment test stays below 2^62.
    public static let coordinateLimit = 1 << 30
    public let xLo: Int, xHi: Int, yLo: Int, yHi: Int
    /// nil unless xLo ≤ xHi, yLo ≤ yHi and every value lies within ±coordinateLimit.
    public init?(xLo: Int, xHi: Int, yLo: Int, yHi: Int)
    /// xLo ≤ x ≤ xHi and yLo ≤ y ≤ yHi (inclusive).
    public func contains(x: Int, y: Int) -> Bool
    /// True when the box meets the rectangle xRange × yRange (inclusive on every side).
    public func overlaps(xRange: ClosedRange<Int>, yRange: ClosedRange<Int>) -> Bool
    /// True when the closed segment from `from` to `to` meets the box: bounding boxes overlap and the four corners do
    /// not all lie strictly on one side of the segment's line. A degenerate segment is point containment. nil when an
    /// end lies beyond ±coordinateLimit.
    public func meetsSegment(from: (x: Int, y: Int), to: (x: Int, y: Int)) -> Bool?
}
```

`Codable` encodes the four fields; decoding re-validates and throws `DecodingError.dataCorrupted` on a bad box.

## VisualCoreMath.CyclicOrder (shared)

```swift
public struct CyclicOrderMatch: Sendable, Hashable {
    /// The first start, in sample order, from which every target is met; nil when none is.
    public let start: Int?
    /// The samples used by that start, one per target in target order; empty when `start` is nil.
    public let samples: [Int]
    /// The most targets any start meets in order (equal to the target count when `start` is set).
    public let best: Int
}
public enum CyclicOrder {
    /// The in-order match of `targets` ordered targets on a cycle of `count` samples by distinct samples: for each
    /// start s in 0 ..< count, sample (s + t) mod count for t in 0 ..< count meets the current target when
    /// `meets(sample, target)` holds, and then the next target is sought. Greedy earliest matching per start.
    /// count ≥ 1 and 0 ≤ targets; with targets = 0 the result is start 0, no samples, best 0; with targets > count
    /// no start can succeed. At most count² calls of `meets`.
    public static func match(count: Int, targets: Int, meets: (_ sample: Int, _ target: Int) -> Bool)
        -> CyclicOrderMatch
}
```

## SinewaveSculptorCore

```swift
public struct SinewaveSculptorLevel: Codable, Sendable, Hashable {
    public struct Harmonic: Codable, Sendable, Hashable {
        frequency, amplitude, allowedAmplitudes, phase, allowedPhases }
    public struct Box: Codable, Sendable, Hashable { xLo, xHi, yLo, yHi
        public var gridBox: GridBox2? }                    // nil only for a box the level refuses
    public static let schemaVersion = 1
    public static let sampleCount = 24, tableScale = 32, maxReach = 16, maxSettings = 1_000_000
    public let version, id, harmonics, windows, voids, budget, certifiedImpossible
    public init(...) throws(SinewaveSculptorError)          // validates in the order of plan.md
    public static func decode(_ data: Data) throws(SinewaveSculptorError) -> SinewaveSculptorLevel
    public func canonicalData() -> Data                     // CanonicalJSON
    public var fingerprint: String                          // StableHash.sha256Hex of canonicalData()
    public var startSetting: LoopSetting
    public var settingCount: Int
    public var reach: Int
}
public struct SinewaveSculptorError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id harmonicCount frequency amplitude phase reach windowCount window voidCount void budget
//       impossibleFlag settings, and encoding (decode-only); reasonCode = "r3-g11.<code>"

public struct LoopSetting: Sendable, Hashable, Codable { amplitudes: [Int]; phases: [Int]; var line: String }
public enum LoopDial: Sendable, Hashable, Codable { case amplitude(harmonic: Int), phase(harmonic: Int)
    public var controlID: String                            // harmonic<i>.amplitude, harmonic<i>.phase
    public init?(controlID: String) }                       // canonical integer index only
public struct LoopPoint: Sendable, Hashable, Codable { x: Int; y: Int }
public struct HarmonicReadout: Sendable, Hashable { frequency, amplitude, phase, isSilent }
public struct VoidContact: Sendable, Hashable { void: Int; edge: Int }
public struct LoopReadout: Sendable, Equatable { harmonics: [HarmonicReadout]; samples: [LoopPoint];
                                                 windowSamples: [Int]; windowsMet: Int; contacts: [VoidContact] }
public enum LoopJudgement: Sendable, Hashable { solved, missedWindow(window:), voidTouched(void:edge:), impossible }
public enum SinewaveSculptorLoop {
    public static let table: [Int]                          // CyclicProfile.cosineTable(steps: 24, scale: 32)!
    public static func samples(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> [LoopPoint]
    public static func readout(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> LoopReadout
    public static func judge(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> LoopJudgement
                                                            // impossible on a certified level, before the loop
    public static func physicalJudge(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> LoopJudgement
    public static func constraintCount(_ level: SinewaveSculptorLevel) -> Int   // 1 + voids
    public static func setting(_ level: SinewaveSculptorLevel, values: [Int]) -> LoopSetting?
    public static func stepped(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, dial: LoopDial,
                               direction: Int) -> LoopSetting? // nil: bad direction, shape, fixed dial, amplitude stop
    public static func variables(_ level: SinewaveSculptorLevel) -> [LoopDial]  // adjustable, harmonic order
    public static func domain(_ level: SinewaveSculptorLevel, _ dial: LoopDial) -> [Int]
    public static func firstViolation(_ level: SinewaveSculptorLevel, prefix: [Int]) -> Int?  // constraint or nil
    public static func violates(_ level: SinewaveSculptorLevel, prefix: [Int], constraint: Int) -> Bool
    public static func dialSteps(_ level: SinewaveSculptorLevel, from: LoopSetting, to: LoopSetting) -> Int?
    public static func readoutHash(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> String
    public static func judgementDigest(_ level: SinewaveSculptorLevel) -> String?   // nil above 4,096 settings
    public static func describe(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, harmonic: Int) -> String
    public static func describe(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, window: Int) -> String
    public static func describe(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, void: Int) -> String
}

public enum SinewaveSculptorAction: Sendable, Hashable, Codable {
    case step(control: String, direction: Int, tick: Int)   // control ids harmonic<i>.amplitude | harmonic<i>.phase
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int; public var controlID: String
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownControl badDirection fixedDial amplitudeStop budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeCharm lockCharm stopCharm flashBudget none; Cue.init(reason:)
public struct SinewaveSculptorPlay: Sendable, Equatable {
    public init(level: SinewaveSculptorLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                    // nil before the first accepted action
    public enum Outcome { open, failedCommit(LoopJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: SinewaveSculptorAction)
        -> Result<SinewaveSculptorPlay.Outcome, ActionRejected>
}
public struct SinewaveSculptorPuzzle: PuzzleRules {         // rulesID "r03-g11-sinewave-sculptor"
    public typealias State = LoopSetting
    public struct Move: Hashable, Sendable, Codable { dial: LoopDial; direction: Int }
    public let level; public var start: LoopSetting
}
```

`prefix` holds domain indices of the variables in `variables(level)` order (harmonic order, amplitude before phase),
the shape `ProductSearch.run` and `RefutationChecker.verify` take. Constraint 0 is the windows in order; constraint
1 + v is void v. On a partial prefix only constraint 0 is judged, over reach boxes (plan §Fail-closed paths, research
S4); on a full prefix `firstViolation` returns the constraint of the judgement's first failure and nil exactly when the
setting solves, because `ProductSearch.run` counts a full prefix with no violation as a solution.
`violates(_:prefix:constraint:)` is true for every constraint `firstViolation` reports. `certifiedImpossible` is not a
constraint.

`dialSteps` counts phase steps on rings (`RingTurns.distance`) and amplitude steps as index differences (no wrap).
Rejections leave every field unchanged. `fingerprint` of play is the `CanonicalJSON` fingerprint of the level
fingerprint, the setting, moves and outcome, without the last tick (as in Standing Wave Garden). Rejection checks run
in the order of spec §Replay, invalid actions: level ended, stale tick, unknown control, bad direction, fixed dial,
amplitude stop, budget exhausted.
