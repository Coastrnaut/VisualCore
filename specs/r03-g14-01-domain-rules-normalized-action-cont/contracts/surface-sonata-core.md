# Contract: SurfaceSonataCore, CyclicProfile.harmonicSum and CyclicProfile.descent (R03-G14-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G14; signatures may gain
defaulted parameters only.

## VisualCoreMath.CyclicProfile.harmonicSum (shared extension, CyclicProfile+Harmonics.swift)

```swift
extension CyclicProfile {
    /// The profile Σᵢ amplitudes[i] · table[(frequencies[i] · x + offsets[i]) mod n] at every x in 0 ..< n, n =
    /// table.count, the index wrapped by `RingTurns.wrapped` (negative offsets allowed). nil for an empty table,
    /// lists of unequal length or an overflow; an empty term list gives n zeros. Exact and deterministic; cost
    /// O(n · terms).
    public static func harmonicSum(table: [Int], amplitudes: [Int], frequencies: [Int], offsets: [Int]) -> [Int]?
}
```

## VisualCoreMath.CyclicProfile.descent and CyclicDescent (shared, CyclicProfile+Descent.swift)

```swift
/// The steepest strict descent of a marker on a closed integer profile.
public struct CyclicDescent: Sendable, Hashable {
    public let path: [Int]          // the start first, then every sample moved to; never empty
    public let teeters: Bool        // stopped where both neighbours are lower by the same amount
    public var rest: Int { get }    // path.last
}
extension CyclicProfile {
    /// From `start`, move to the strictly lower neighbour (index ± 1, wrapped), or to the lower of two lower
    /// neighbours; stop at rest when neither neighbour is strictly lower, or teetering when both are lower by the
    /// same amount. nil for fewer than 3 values or a start outside 0 ..< values.count. Each step strictly lowers the
    /// value, so the path has at most values.count entries. Deterministic; cost O(values.count).
    public static func descent(_ values: [Int], from start: Int) -> CyclicDescent?
}
```

## SurfaceSonataCore

```swift
public struct SurfaceSonataLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let samples = 24, maxPatches = 4, maxBeads = 4, maxTurnable = 3, maxBudget = 60
    public let version, id, amplitudes, frequencies, phases, pinned, beads, cradleStarts, cradleLengths, budget,
               certifiedImpossible
    public init(...) throws(SurfaceSonataError)              // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(SurfaceSonataError) -> SurfaceSonataLevel
    public func canonicalData() -> Data                      // CanonicalJSON
    public var fingerprint: String                           // StableHash.sha256Hex of canonicalData()
    public var turnablePatches: [Int]                        // patches not pinned, in order
    public var startSetting: SonataSetting
    public var settingCount: Int                             // 48^turnablePatches.count
    public func inCradle(bead: Int, sample: Int) -> Bool
}
public struct SurfaceSonataError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id patches amplitude frequency phase pinned beads cradle budget startSolved, and encoding
//       (decode-only); reasonCode = "r3-g14.<code>"

public struct SonataSetting: Sendable, Hashable, Codable { frequencies: [Int]; phases: [Int]; var line: String }
public struct SonataPatchReadout: Sendable, Hashable { amplitude, frequency, phase, isPinned }
public struct SonataBeadReadout: Sendable, Hashable { start, path: [Int], rest, cradleStart, cradleLength,
                                                     teeters, inCradle, colliding }
public struct SonataReadout: Sendable, Equatable { heights: [Int]; patches; beads }
public enum SonataJudgement: Sendable, Hashable { solved, unsettled(teetering: [Int], outside: [Int],
                                                  colliding: [Int]), impossible; canonicalText }
public enum SurfaceSonataMembrane {
    public static let table: [Int]                           // CyclicProfile.cosineTable(steps: 24, scale: 16)
    public static func heights(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> [Int]
    public static func rolls(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> [CyclicDescent]
    public static func readout(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> SonataReadout
    public static func judge(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> SonataJudgement
                                                             // impossible on a certified level, before the roll
    public static func physicalJudge(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> SonataJudgement
                                                             // the roll's judgement, ignoring the flag
    public static func turns(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> [DialTurn]
                                                             // per turnable patch k: (2k,+1) (2k,−1) (2k+1,+1)
                                                             // (2k+1,−1), a frequency turn past a stop left out
    public static func turned(_ level: SurfaceSonataLevel, _ setting: SonataSetting,
                              _ turn: DialTurn) -> SonataSetting?  // nil for a pinned or unknown patch or a stop
    public static func constraintCount(_ level: SurfaceSonataLevel) -> Int     // 3
    public static func variables(_ level: SurfaceSonataLevel) -> [Int]         // turnable patches, in order
    public static let domainSize: Int                                         // 48: value 12 · (f − 1) + φ
    public static func setting(_ level: SurfaceSonataLevel, values: [Int]) -> SonataSetting?
    public static func firstViolation(_ level: SurfaceSonataLevel, prefix: [Int]) -> Int?  // constraint or nil
    public static func violates(_ level: SurfaceSonataLevel, prefix: [Int], constraint: Int) -> Bool
    public static func dialID(_ level: SurfaceSonataLevel, control: Int) -> String?  // f<k> / p<k>
    public static func control(_ level: SurfaceSonataLevel, id: String) -> Int?      // canonical ids only
    public static func readoutHash(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> String
    public static func judgementDigest(_ level: SurfaceSonataLevel) -> String?  // nil above 4,096 settings
    public static func describe(_ level: SurfaceSonataLevel, _ setting: SonataSetting, bead: Int) -> String
    public static func describe(_ level: SurfaceSonataLevel, _ setting: SonataSetting, patch: Int) -> String
}

public enum SurfaceSonataAction: Sendable, Hashable, Codable {
    case turn(dial: String, direction: Int, tick: Int)       // dial id f<k> or p<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownDial badDirection pinnedPatch frequencyStop budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeDial lockDial bumpStop flashBudget none; Cue.init(reason:)
public struct SurfaceSonataPlay: Sendable, Equatable {
    public init(level: SurfaceSonataLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                    // nil before the first accepted action
    public enum Outcome { open, failedCommit(SonataJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: SurfaceSonataAction)
        -> Result<SurfaceSonataPlay.Outcome, ActionRejected>
}
public struct SurfaceSonataPuzzle: PuzzleRules {             // rulesID "r03-g14-surface-sonata"
    public typealias State = SonataSetting
    public typealias Move = DialTurn                         // the shared VisualCoreMath dial step
    public let level; public var start: SonataSetting
    // moves(in:) is turns(level, state); the budget belongs to play
}
```

`prefix` holds domain values 12 · (f − 1) + φ for the variables in `variables(level)` order, the shape
`ProductSearch.run` and `RefutationChecker.verify` take; a value outside 0 … 47 leaves its variable undecided. A prefix
shorter than the variable count is never refuted. On a full prefix `firstViolation` returns the smallest violated
constraint (0 teeter, 1 outside, 2 collision) and nil exactly when the setting solves, because `ProductSearch.run`
counts a full prefix with no violation as a solution. `violates(_:prefix:constraint:)` is true for every constraint
`firstViolation` reports. `certifiedImpossible` is not a constraint.

`SonataJudgement.canonicalText` is `solved`, `impossible` or `unsettled:<teetering>:<outside>:<colliding>`, each list
joined by `,` (an empty list is empty text, e.g. `unsettled::0:`). Rejections leave every field unchanged.
`fingerprint` of play is the `CanonicalJSON` fingerprint of the level fingerprint, the setting, the moves and the
outcome, without the last tick (as in Spectrum Garden). Rejection checks run in the order of spec §Replay, invalid
actions.
