# Contract: PolarWaveglassCore and CyclicProfile (R03-G09-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G09; signatures may gain
defaulted parameters only.

## VisualCoreMath.CyclicProfile (shared)

```swift
public enum CyclicProfile {
    /// round-half-even(scale · c / 2^30), c the Q30 cosine of HarmonicKernel.sinCos at phase round(m · 65,536 / steps),
    /// for m in 0 ..< steps; within 1/2 + scale · 2^-26 of scale · cos(2π · phase / 65,536).
    /// steps 1 … 65,536, scale 1 … 2^20; nil outside.
    public static func cosineTable(steps: Int, scale: Int) -> [Int]?
    /// Indices i with values[i] > values[i − 1] and values[i] > values[i + 1] (mod count), ascending;
    /// [] below 3 values.
    public static func crests(_ values: [Int]) -> [Int]
    /// min … max of values[segment] and values[(segment + 1) mod count]; nil for an empty list or a bad segment.
    public static func sweep(_ values: [Int], segment: Int) -> ClosedRange<Int>?
    /// Whether two closed ranges share a value.
    public static func meets(_ a: ClosedRange<Int>, _ b: ClosedRange<Int>) -> Bool
}
```

## PolarWaveglassCore

```swift
public struct PolarWaveglassLevel: Codable, Sendable, Hashable {
    public struct Lens: Codable, Sendable, Hashable { petals, allowedPetals, amplitude, allowedAmplitudes, twist,
                                                      twistAdjustable }
    public struct Gate: Codable, Sendable, Hashable { spoke, lo, hi }
    public struct Shard: Codable, Sendable, Hashable { sector, lo, hi }
    public static let schemaVersion = 1
    public static let spokes = 24, tableScale = 16, maxSettings = 1_000_000
    public let version, id, base, lenses, gates, shards, budget, certifiedImpossible
    public init(...) throws(PolarWaveglassError)          // validates in the order of plan.md
    public static func decode(_ data: Data) throws(PolarWaveglassError) -> PolarWaveglassLevel
    public func canonicalData() -> Data                    // CanonicalJSON
    public var fingerprint: String                         // StableHash.sha256Hex of canonicalData()
    public var startSetting: PolarSetting
    public var settingCount: Int
}
public struct PolarWaveglassError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id base lensCount petals amplitude twist allowed gateCount gateOrder window shardCount shard radius
//       budget impossibleFlag settings, and encoding (decode-only: unreadable or non-canonical bytes);
//       reasonCode = "r3-g09.<code>"

public struct PolarSetting: Sendable, Hashable, Codable { petals, amplitudes, twists; var line: String }
public enum PolarDial: String, Sendable, Hashable, Codable, CaseIterable { case petals, amplitude, twist }
public struct PolarVariable: Sendable, Hashable, Codable { lens: Int; dial: PolarDial; var controlID: String
    public init?(controlID: String) }                     // lens<i>.<dial>, canonical integer i
public struct PolarReadout: Sendable, Equatable { radii: [Int]; crests: [Int]; sweeps: [ClosedRange<Int>] }
public enum PolarJudgement: Sendable, Hashable { solved, gateMissed(gate:), crestOutsideWindow(gate:radius:),
                                                 strayCrest(spoke:radius:), shardCrossed(shard:low:high:),
                                                 impossible }
public enum PolarWaveglassRim {
    public static let table: [Int]                         // CyclicProfile.cosineTable(steps: 24, scale: 16)!
    public static func radii(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> [Int]
    public static func readout(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> PolarReadout
    public static func judge(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> PolarJudgement
                                                           // impossible on a certified level, before the rim
    public static func physicalJudge(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> PolarJudgement
    public static func constraintCount(_ level: PolarWaveglassLevel) -> Int    // gates + 1 + shards
    public static func setting(_ level: PolarWaveglassLevel, values: [Int]) -> PolarSetting?
    public static func stepped(_ level: PolarWaveglassLevel, _ setting: PolarSetting, variable: PolarVariable,
                               direction: Int) -> PolarSetting?   // nil: bad direction, shape, fixed dial or value
    public static func variables(_ level: PolarWaveglassLevel) -> [PolarVariable]
    public static func domain(_ level: PolarWaveglassLevel, _ variable: PolarVariable) -> [Int]
    public static func firstViolation(_ level: PolarWaveglassLevel, prefix: [Int]) -> Int?    // constraint or nil
    public static func violates(_ level: PolarWaveglassLevel, prefix: [Int], constraint: Int) -> Bool
    public static func dialSteps(_ level: PolarWaveglassLevel, from: PolarSetting, to: PolarSetting) -> Int?
    public static func readoutHash(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> String
    public static func judgementDigest(_ level: PolarWaveglassLevel) -> String?                // nil above 4,096
    public static func describe(_ level: PolarWaveglassLevel, _ setting: PolarSetting, lens: Int) -> String
    public static func describe(_ level: PolarWaveglassLevel, _ setting: PolarSetting, gate: Int) -> String
    public static func describe(_ level: PolarWaveglassLevel, _ setting: PolarSetting, shard: Int) -> String
}

public enum PolarWaveglassAction: Sendable, Hashable, Codable {
    case step(control: String, direction: Int, tick: Int)   // control ids lens<i>.petals|amplitude|twist
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int; public var controlID: String
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownControl badDirection fixedDial budgetExhausted nothingToUndo
//   nothingToRedo
// Cue: shakeDial lockDial flashBudget none; Cue.init(reason:)
public struct PolarWaveglassPlay: Sendable, Equatable {
    public init(level: PolarWaveglassLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                   // nil before the first accepted action
    public enum Outcome { open, failedCommit(PolarJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: PolarWaveglassAction) -> Result<PolarWaveglassPlay.Outcome, ActionRejected>
}
public struct PolarWaveglassPuzzle: PuzzleRules {           // rulesID "r03-g09-polar-waveglass"
    public typealias State = PolarSetting
    public struct Move: Hashable, Sendable, Codable { variable: PolarVariable; direction: Int }
    public let level; public var start: PolarSetting
}
```

`prefix` holds domain indices of the variables in `variables(level)` order, the shape `ProductSearch.run` and
`RefutationChecker.verify` take. Constraints are numbered: gate g is g (0 ..< gates), the stray-crest rule is
`gates`, shard s is `gates + 1 + s`. On a partial prefix only gate constraints can be reported (a gate whose radius
interval misses its window). On a full prefix `firstViolation` returns the constraint of the judgement's first
failure (a missed gate or a crest outside its window → that gate; a stray crest → `gates`; a crossed shard → its
constraint) and nil exactly when the setting solves, because `ProductSearch.run` counts a full prefix with no
violation as a solution. `violates(_:prefix:constraint:)` is true for every constraint `firstViolation` reports.
`certifiedImpossible` is not a constraint.

Rejections leave every field unchanged. `fingerprint` of play is the `CanonicalJSON` fingerprint of the level
fingerprint, the setting, moves and outcome, without the last tick (as in Phase Prism). Rejection checks run in
the order of spec §Invalid
action: level ended, stale tick, unknown control, bad direction, fixed dial, budget exhausted.
