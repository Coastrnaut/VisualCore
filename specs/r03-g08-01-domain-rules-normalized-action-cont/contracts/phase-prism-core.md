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
public struct PhasePrismLevel: Codable, Hashable, Sendable {      // fields of data-model.md
    public static func decode(_ data: Data) throws(PhasePrismError) -> PhasePrismLevel
    public func canonicalData() -> Data
    public var fingerprint: String { get }               // StableHash.sha256Hex(Array(canonicalData()))
    public var startSetting: PrismSetting { get }
}
public struct PhasePrismError: ReasonCodedError, Equatable { public let reasonCode: String; public let detail: String }
public struct PrismSetting: Hashable, Sendable { public var phases: [Int]; public var harmonics: [Int] }
public enum PrismJudgement: Hashable, Sendable { case solved, beadDim(...), trapLit(...), impossible }
public enum PhasePrismCrystal {
    public static func seenPhase(_ level: PhasePrismLevel, _ setting: PrismSetting, chamber: Int, packet: Int) -> Int
    public static func readout(_ level: PhasePrismLevel, _ setting: PrismSetting, packet: Int) -> OpticsReadout
    public static func judge(_ level: PhasePrismLevel, _ setting: PrismSetting) -> PrismJudgement
    public static func variables(_ level: PhasePrismLevel) -> [PrismVariable]   // harmonics, then chambers
    public static func domain(_ level: PhasePrismLevel, _ variable: PrismVariable) -> [Int]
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
public struct ActionRejected: Error, Hashable, Sendable { public let reason: Reason; public let cue: Cue }
// Reason: levelEnded, staleTick, unknownControl, fixedChamber, harmonicLocked, badDirection, budgetExhausted,
//         nothingToUndo, nothingToRedo.   Cue: shakeDial, lockDial, flashBudget, none.
public struct PhasePrismPlay: Sendable {
    public init(level: PhasePrismLevel)
    public mutating func apply(_ action: PhasePrismAction) -> Result<PrismPlayState, ActionRejected>
    public var state: PrismPlayState { get }
}
public enum PhasePrismPuzzle: PuzzleRules { /* rulesID "r03-g08-phase-prism"; State = PrismSetting;
                                               Move = PrismMove(variable, direction) */ }
```

Fail-closed: invalid data never yields a level; rejected actions never mutate; `propagate` returns nil for an
invalid lane, coupler overlap or phase outside the integers (phases are reduced mod 4, lanes are checked).
