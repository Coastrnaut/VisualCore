# Contract: persistence (R03-G08-08)

These are proposals until built. The order is: the shared change L1 (VisualCore) and its six adopters, then Phase
Prism. The adopters change only the body of `perform(_:on:)`; their bytes, digests, codes and tests stay the same.

```swift
// VisualCoreExperience — PuzzleSession.swift (edit, research D1 L1)
extension PuzzleMoveResult {
    /// A refusal → .rejected(reason(failure)); a carried-out action whose traceKind is .commit →
    /// .committed(solved: solved(state)); any other carried-out action → .moved.
    public init<Action: TraceableAction, State, Failure: Error>(
        _ action: Action, _ result: Result<State, Failure>,
        reason: (Failure) -> String, solved: (State) -> Bool)
}
// Adopters (perform body only): BesselFountainSave, GradientLocksmithSave, ColorAlchemySpiresSave,
// PrismSymphonySave, RippleClockworkSave, HarmonicArchipelagoSave.

// PhasePrismCore — PhasePrismSolutions.swift (new), PhasePrismPlay.swift (edit)
extension PhasePrismAction: TraceableAction                 // phase and harmonic turns → move; commit(tick:) → .commit
public typealias PrismKeptSolution = KeptSolution<PhasePrismAction>
public typealias PrismTrace = ActionTrace<PhasePrismAction>
public enum PrismSolutions {
    public static func verifies(_ solution: PrismKeptSolution, level: PhasePrismLevel) -> Bool
    public static func reconcile(_ kept: [PrismKeptSolution], catalog: PrismCurriculum)
        -> (kept: [PrismKeptSolution], dropped: Int)
}
extension PhasePrismPlay {
    public static func restoreCheck(level: PhasePrismLevel, state: PrismPlayState)
        -> PlayRestoreCheck                                     // research D3 (with the parity condition)
    public init?(level: PhasePrismLevel, restoring state: PrismPlayState)
}
extension PrismPlayState {
    public init(level: PhasePrismLevel, setting: PrismSetting, moves: Int, lastTick: Int, outcome: PrismOutcome)
                                                                // public form of the internal memberwise init
}
extension PrismOutcome {
    public init?(canonicalText: String)                         // exact inverse of canonicalText; nil otherwise
}
extension PrismJudgement {
    public init?(canonicalText: String)                         // exact inverse of canonicalText; nil otherwise
}

// PhasePrismScene — PhasePrismSave.swift, PhasePrismExperienceCore.swift (new)
public enum PrismCodes: PuzzleCodePrefix { public static var codePrefix: String }        // "r03-g08"
public typealias PrismSaveRefusal = PuzzleSaveRefusal<PrismCodes>
enum PrismCatalogCache { static func catalog() throws(PrismCurriculumError) -> PrismCurriculum
                         static func level(_ id: String, in catalog: PrismCurriculum) -> PhasePrismLevel? }
public enum PhasePrismGame: PuzzleSessionGame {             // play keys aided, harmonics, lastTick, moves, outcome,
    …                                                           // phases; no maxSaveBytes (shared 65,536)
}
public typealias PhasePrismSave = PuzzleSave<PhasePrismGame>
public typealias PrismWatching = PuzzleWatching<PhasePrismAction, PhasePrismPlay>
public struct PhasePrismExperienceCore: PuzzleExperienceCore {
    public static let digestDomain: String                     // "r03-g08.phase-prism.v2"
    public static let schemaVersion: Int                       // 2
    public static let levelNumbers: ClosedRange<Int>           // 1…100
    public static let actionIDs: [String]                      // the ids in declaration order (research D6)
    public static let displayName: String                      // "Phase Prism"
    public static let firstLevelID: String                     // "pp-001"
    public static var qualityTiers: Int { get }                // 4, the R03-G08-05 look table
    public private(set) var qualityTier: Int
}
```
