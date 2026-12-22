# Contract: persistence (R03-G09-08)

These are proposals until built. The order is: the shared change L1 (VisualCore) and its adopter Phase Prism, then
Polar Waveglass. Phase Prism changes only the body of its private `reachable`; its verdicts, bytes, digests, codes and
tests stay the same.

```swift
// VisualCoreMath — RingTurns.swift (edit, research D1 L1)
extension RingTurns {
    /// Whether independent rings of `sizes` (each ≥ 2), each at ring distance `distances[i]` (0 … size / 2) from its
    /// start, are reached by a walk of exactly `moves` ±1 steps: no ring → moves == 0; else d = Σ distances,
    /// moves ≥ d and (moves − d even, or some ring of odd size c with moves − d ≥ c − 2·distance). False for
    /// moves < 0, counts that differ, a size below 2 or a distance outside 0 … size / 2. O(rings).
    public static func holds(moves: Int, sizes: [Int], distances: [Int]) -> Bool
}
// Adopter: PhasePrismPlay.reachable(level:setting:moves:distance:) (private) → one call of holds.

// PolarWaveglassCore — PolarWaveglassSolutions.swift (new), PolarWaveglassPlay.swift (edit)
extension PolarWaveglassAction: TraceableAction             // step → move; commitEntersHistory false
public typealias PolarKeptSolution = KeptSolution<PolarWaveglassAction>
public typealias PolarTrace = ActionTrace<PolarWaveglassAction>
public enum PolarSolutions {
    public static func verifies(_ solution: PolarKeptSolution, level: PolarWaveglassLevel) -> Bool
    public static func reconcile(_ kept: [PolarKeptSolution], catalog: PolarCurriculum)
        -> (kept: [PolarKeptSolution], dropped: Int)
}
public struct PolarPlayState: Hashable, Sendable {
    public let levelFingerprint: String
    public let setting: PolarSetting
    public let moves: Int
    public let lastTick: Int?
    public let outcome: PolarWaveglassPlay.Outcome
    public init(levelFingerprint: String, setting: PolarSetting, moves: Int, lastTick: Int?,
                outcome: PolarWaveglassPlay.Outcome)
    public var fingerprint: String { get }                     // the play's fingerprint bytes
}
extension PolarWaveglassPlay {
    public var state: PolarPlayState { get }
    public static func restoreCheck(level: PolarWaveglassLevel, state: PolarPlayState)
        -> PlayRestoreCheck                                     // research D3
    public init?(level: PolarWaveglassLevel, restoring state: PolarPlayState)
}
extension PolarWaveglassPlay.Outcome {
    public init?(canonicalText: String)                         // exact inverse of canonicalText; nil otherwise
}

// PolarWaveglassScene — PolarWaveglassSave.swift, PolarWaveglassExperienceCore.swift (new)
public enum PolarCodes: PuzzleCodePrefix { public static var codePrefix: String }        // "r03-g09"
public typealias PolarSaveRefusal = PuzzleSaveRefusal<PolarCodes>
enum PolarCatalogCache { static func catalog() throws(PolarCurriculumError) -> PolarCurriculum
                         static func level(_ id: String, in catalog: PolarCurriculum) -> PolarWaveglassLevel? }
public enum PolarWaveglassGame: PuzzleSessionGame {         // play keys aided, amplitudes, lastTick, moves,
    …                                                           // outcome, petals, twists; no maxSaveBytes
}
public typealias PolarWaveglassSave = PuzzleSave<PolarWaveglassGame>
public typealias PolarWatching = PuzzleWatching<PolarWaveglassAction, PolarWaveglassPlay>
public struct PolarWaveglassExperienceCore: PuzzleExperienceCore {
    public static let digestDomain: String                     // "r03-g09.polar-waveglass.v2"
    public static let schemaVersion: Int                       // 2
    public static let levelNumbers: ClosedRange<Int>           // 1…100
    public static let actionIDs: [String]                      // 14 ids in declaration order (research D6)
    public static let displayName: String                      // "Polar Waveglass"
    public static let firstLevelID: String                     // "pw-001"
    public static var qualityTiers: Int { get }                // 4, the R03-G09-05 look table
    public private(set) var qualityTier: Int
}
```
