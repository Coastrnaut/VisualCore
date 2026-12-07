# Contract: PhasePrismCore and QuarterTurnOptics (proposal)

## VisualCoreMath (shared)

```swift
public struct GaussianInt: Hashable, Sendable {
    public var re: Int; public var im: Int
    public init(_ re: Int, _ im: Int)
    public static func + (l: GaussianInt, r: GaussianInt) -> GaussianInt
    public static func - (l: GaussianInt, r: GaussianInt) -> GaussianInt
    public static func * (l: GaussianInt, r: GaussianInt) -> GaussianInt
    public func timesI(power: Int) -> GaussianInt          // power mod 4
    public var normSquared: Int { get }                    // re² + im²
}
public struct Coupling: Hashable, Sendable { public let lane: Int; public let phase: Int }
public struct OpticsReadout: Hashable, Sendable {
    public let lanes: Int; public let layers: Int
    public func numerator(layer: Int, lane: Int) -> Int    // layer 1 … layers
    public func denominator(layer: Int) -> Int             // 4^layer
    public func isFull(layer: Int, lane: Int) -> Bool
    public func isDark(layer: Int, lane: Int) -> Bool
}
public enum QuarterTurnOptics {
    public static func couple(_ a: GaussianInt, _ b: GaussianInt, phase: Int) -> (GaussianInt, GaussianInt)
    public static func propagate(lanes: Int, source: Int, layers: [[Coupling]]) -> OpticsReadout?  // nil when invalid
}
```

## PhasePrismCore

```swift
public struct PhasePrismLevel: Hashable, Sendable {                // fields of data-model.md; stored form via decode
    public static func decode(_ data: Data) throws(PhasePrismError) -> PhasePrismLevel
    public func canonicalData() -> Data
    public var fingerprint: String { get }               // StableHash.sha256Hex(Array(canonicalData()))
    public var startSetting: PrismSetting { get }
    public var settingCount: Int { get }                 // product of the adjustable domains
}
public struct PhasePrismError: ReasonCodedError, Equatable { public let reasonCode: String; public let detail: String }
public struct PrismSetting: Hashable, Sendable, Codable {
    public var phases: [Int]; public var harmonics: [Int]
    public var canonicalLine: String { get }             // one digest line
}
public enum PrismJudgement: Hashable, Sendable {
    case solved, beadDim(...), trapLit(...), impossible
    public var canonicalText: String { get }
}
public enum PhasePrismCrystal {
    public static func seenPhase(_ level: PhasePrismLevel, _ setting: PrismSetting, chamber: Int, packet: Int) -> Int
    public static func readout(_ level: PhasePrismLevel, _ setting: PrismSetting, packet: Int) -> OpticsReadout
    public static func judge(_ level: PhasePrismLevel, _ setting: PrismSetting) -> PrismJudgement
    public static func physicalJudge(_ level: PhasePrismLevel, _ setting: PrismSetting) -> PrismJudgement
    public static func variables(_ level: PhasePrismLevel) -> [PrismVariable]   // harmonics, then chambers
    public static func domain(_ level: PhasePrismLevel, _ variable: PrismVariable) -> [Int]
    public static func setting(_ level: PhasePrismLevel, values: [Int]) -> PrismSetting?     // domain indices
    public static func stepped(_ level: PhasePrismLevel, _ setting: PrismSetting, variable: PrismVariable,
                               direction: Int) -> PrismSetting?                          // RingTurns.stepped
    public static func dialSteps(_ level: PhasePrismLevel, from: PrismSetting, to: PrismSetting) -> Int?  // RingTurns
    // Search form: `prefix` holds domain indices of the first variables (ProductSearch.run's `violated`); the
    // constraint index is the packet index (RefutationChecker.verify's `violates`).
    public static func firstViolation(_ level: PhasePrismLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: PhasePrismLevel, prefix: [Int], constraint: Int) -> Bool
    public static func readoutHash(_ level: PhasePrismLevel, _ setting: PrismSetting) -> String
    public static func judgementDigest(_ level: PhasePrismLevel) -> String?
}
public enum PhasePrismAction: Hashable, Sendable {
    case phase(chamber: Int, direction: Int, tick: Int), harmonic(packet: Int, direction: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
}
public struct PrismRejection: Error, Sendable, Equatable {
    public let reason: PrismRejectReason; public let cue: PrismCue
}
// PrismRejectReason: levelEnded, staleTick, unknownControl, badDirection, fixedChamber, harmonicLocked,
//                    budgetExhausted, nothingToUndo, nothingToRedo.   PrismCue: shakeDial, lockDial, flashBudget, none.
public enum PrismOutcome: Hashable, Sendable {
    public var canonicalText: String { get }; public var hasEnded: Bool { get }
}
public struct PhasePrismPlay: Sendable, Equatable {
    public init(level: PhasePrismLevel)
    public mutating func apply(_ action: PhasePrismAction) -> Result<PrismPlayState, PrismRejection>
    public var state: PrismPlayState { get }
}
public struct PrismMove: Hashable, Sendable, Codable { public let variable: PrismVariable; public let direction: Int }
public struct PhasePrismPuzzle: PuzzleRules { /* init(level:); rulesID "r03-g08-phase-prism"; State = PrismSetting;
                                                Move = PrismMove */ }
```

Fail-closed: invalid data never yields a level; rejected actions never mutate; `propagate` returns nil for an
invalid lane, coupler overlap or phase outside the integers (phases are reduced mod 4, lanes are checked).

Convergence amendment (2026-12-06, T-R03G0801-024): the block above now shows the shipped names. The rejection is
`PrismRejection` with `PrismRejectReason` and `PrismCue` (it was `ActionRejected` with `Reason` and `Cue`), and
`PhasePrismPuzzle` is a struct with `init(level:)` and `PrismMove`. Members added during implementation are now
listed: `physicalJudge`, `setting(_:values:)`, `stepped`, `dialSteps` (T-022), `PrismJudgement.canonicalText`,
`PrismOutcome`, `PrismSetting.canonicalLine` and `PhasePrismLevel.settingCount`.
