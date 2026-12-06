# Contract: DrumModes (VisualCoreMath) and BesselFountainCore (R03-G07-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath (shared, game-free)

```swift
// DrumModes.swift — radial modes of a circular membrane fixed at its rim, as a pinned integer table
public struct DrumTerm: Sendable, Hashable, Codable {
    public let mode: Int                                  // 1 … 5 (checked where used)
    public let level: Int                                 // signed amplitude in table units
    public init(mode: Int, level: Int)
}
public enum DrumModes {
    public static let ringCounts: [Int] = [8, 12, 16]
    public static let modeRange: ClosedRange<Int> = 1...5
    public static let scale = 1_024                       // D_R(n, 0) for every n
    public static let zeros: [Double]                     // j₀,₁ … j₀,₅ (2.404825557695773 …); renderer frequencies,
                                                          // never used by the integer table at run time
    public static func shape(rings: Int, mode: Int) -> [Int]?
                                                          // D_R(n, 0 … R) = round(1,024 · J₀(j₀,ₙ k / R)), half away
                                                          // from zero; nil for an unknown ring count or mode; O(R)
    public static func profile(rings: Int, terms: [DrumTerm]) -> [Int]?
                                                          // per ring Σ level · D_R(mode, k); nil if any term's mode
                                                          // or the ring count is unknown; O(R · terms); callers keep
                                                          // |level| · terms below Int.max / 1,024
    public static func peak(rings: Int, mode: Int, ring: Int) -> Int?
                                                          // |D_R(mode, ring)|; nil outside the table; O(1)
}
```

`DrumModes` and `DrumTerm` are named here for the documented-API check and get a row in
`Packages/VisualCore/README.md` and lines in `docs/api/visualcore-public-api.txt`.

## BesselFountainLevel.swift

```swift
public enum SlotKind: String, Sendable, Codable, CaseIterable { case fixed, amplitude, full }
public struct FountainSlot: Sendable, Equatable, Codable { kind: SlotKind, modes: [Int], mode: Int, level: Int }
public struct FountainCrown: Sendable, Equatable, Codable { ring: Int, low: Int, high: Int }
public struct FountainLid: Sendable, Equatable, Codable { first: Int, last: Int, ceiling: Int }
public enum BesselFountainError: ReasonCodedError, Sendable, Equatable {
    case schema(Int), id(String), rings(Int), limit(Int), pump(Int), slots(Int)
    case slot(index: Int, reason: String)                 // "kind", "count", "mode", "order", "start", "level"
    case noAdjustableSlot, startPump(Int)
    case crown(index: Int, reason: String)                // "count", "ring", "range", "window", "order", "duplicate"
    case lid(index: Int, reason: String)                  // "count", "ring", "span", "range", "order"
    case rim(String)                                      // "crown", "lid"
    case settings(Int), budget(Int), hold(Int), startRises, encoding(String)   // "unreadable", "noncanonical"
    public var reasonCode: String { get }                 // "r3-g07.<field>": schema, id, rings, limit, pump, slots,
                                                          // slot, adjustable, start-pump, crown, lid, rim, settings,
                                                          // budget, hold, start, encoding
}
public struct BesselFountainLevel: Sendable, Equatable {
    public static let schema = 1, hold = 6, maxIDLength = 64, maxSettings = 1_000_000, heightBound = 12_288
    public static let limitRange = 1...3, pumpRange = 1...12, slotRange = 1...4, lidLimit = 8, budgetRange = 1...60
    schema, id, rings, limit, pump, slots, crowns, lids, budget, hold, certifiedImpossible
    public init(id: String, rings: Int, limit: Int, pump: Int, slots: [FountainSlot], crowns: [FountainCrown],
                lids: [FountainLid], budget: Int, certifiedImpossible: Bool = false) throws(BesselFountainError)
                                                          // order of plan §Fail-closed
    public static func decode(_ data: Data) throws(BesselFountainError) -> BesselFountainLevel
    public func canonicalData() -> Data                   // CanonicalJSON
    public var fingerprint: String { get }                // StableHash.sha256Hex(Array(canonicalData()))
    public var startSetting: FountainSetting { get }
    public var adjustableSlots: [Int] { get }             // ascending
}
```

## BesselFountainBasin.swift

```swift
public struct FountainSetting: Sendable, Hashable, Codable { public var slots: [DrumTerm] }
public enum FountainReason: Sendable, Hashable, Codable { case crownUnmet(ring: Int), lidContact(lid: Int, ring: Int) }
public struct FountainCrownState: Sendable, Hashable { crown: Int, height: Int, passed: Bool }
public struct FountainJudgement: Sendable, Equatable {
    heights: [Int], crowns: [FountainCrownState], lidContacts: [FountainReason], pumpUsed: Int, reason: FountainReason?
    public var rises: Bool { reason == nil }
}
public enum FountainViolationKind: Sendable, Hashable { case crown(ring: Int), lid(Int), pump }
public struct FountainViolation: Sendable, Hashable {
    kind: FountainViolationKind, constraint: Int          // crown i → i; lid l → crowns + l; pump → crowns + lids
}
public enum BesselFountainBasin {
    public static let digestLimit = 4_096
    public static func heights(_ level: BesselFountainLevel, setting: FountainSetting) -> [Int]
    public static func judge(_ level: BesselFountainLevel, setting: FountainSetting) -> FountainJudgement
    public static func domain(_ level: BesselFountainLevel, slot: Int) -> [DrumTerm]
                                                          // mode-major, then level −L … L; one term for fixed slots
    public static func bounds(_ level: BesselFountainLevel, assigned: [DrumTerm?]) -> [ClosedRange<Int>]
    public static func firstViolation(_ level: BesselFountainLevel, assigned: [DrumTerm?]) -> FountainViolation?
                                                          // sound; exact when nothing is nil
    public static func violates(_ level: BesselFountainLevel, assigned: [DrumTerm?], constraint: Int) -> Bool
    public static func assigned(_ level: BesselFountainLevel, prefix values: [Int]) -> [DrumTerm?]
                                                          // values index the adjustable slots' domains, in order
    public static func readoutHash(_ level: BesselFountainLevel, setting: FountainSetting) -> String
                                                          // rings 0 … R, each height as 2 bytes big-endian signed
    public static func judgementDigest(_ level: BesselFountainLevel) -> String?   // BFS over puzzle moves in move
                                                          // order; nil above 4,096 boards
    public static func describe(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int) -> String
                                     // kind, mode, level, and the fewest mode-dial steps from its start
                                     // (RingTurns.distance and plan over the allowed list)
    public static func describe(_ level: BesselFountainLevel, setting: FountainSetting, crown: Int) -> String
}
```

## BesselFountainPlay.swift

```swift
public enum FountainDial: String, Sendable, Codable { case mode, level }
public enum BesselFountainAction: Sendable, Equatable, Codable {
    case step(slot: Int, dial: FountainDial, direction: Int, control: String, tick: Int)
    case undo(control: String, tick: Int), redo(control: String, tick: Int)
    case restart(control: String, tick: Int), commit(control: String, tick: Int)
    public var tick: Int { get }
    public var control: String { get }
    public static func controlID(slot: Int, dial: FountainDial) -> String   // "slot.<s>.mode" | "slot.<s>.level"
}
public enum FountainRejectReason: String, Error, Sendable, Codable {   // Error: the failure of stepped's Result
    case levelEnded, staleTick, unknownControl, fixedSlot, modeLocked, badDirection, budgetExhausted, levelLimit,
         pumpOverrun, nothingToUndo, nothingToRedo
}
public enum FountainCue: String, Sendable, Codable {
    case shakeSlot, lockSlot, flashPump, flashBudget, none
    public init(reason: FountainRejectReason)          // the cue of spec §Invalid action for each reason
}
public struct ActionRejected: Error, Sendable, Equatable {
    public let reason: FountainRejectReason; public let cue: FountainCue
    public init(reason: FountainRejectReason, cue: FountainCue)
    public init(reason: FountainRejectReason)          // cue = FountainCue(reason:)
}
public enum FountainFailure: String, Sendable, Equatable { case noMovesLeft, impossible }
public enum FountainStatus: Sendable, Equatable {
    case playing, solved, blocked(FountainReason), failed(FountainFailure)
}
extension FountainStatus {
    public var canonicalText: String { get }  // playing | solved | blocked crownUnmet <r> | blocked lidContact <l> <r>
                                              // | failed noMovesLeft | failed impossible; covered by the fingerprint
}
public struct BesselFountainState: Sendable, Equatable {
    levelFingerprint, setting: FountainSetting, movesSpent, lastTick, status
    public var fingerprint: String { get }                // CanonicalJSON.fingerprint of the state without lastTick
}
public struct BesselFountainPlay: Sendable, Equatable {
    public let level: BesselFountainLevel
    public private(set) var state: BesselFountainState
    // undo and redo snapshots kept in a SnapshotHistory<BesselFountainState> (VisualCoreSimulation)
    public init(level: BesselFountainLevel)
    public var judgement: FountainJudgement { get }       // available after every step (status stays playing)
    public mutating func apply(_ action: BesselFountainAction) -> Result<BesselFountainState, ActionRejected>
    public static func committedStatus(level: BesselFountainLevel, setting: FountainSetting, movesSpent: Int)
        -> FountainStatus                                 // impossible, then solved, then noMovesLeft, then blocked
    public static func stepped(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int, dial: FountainDial,
                               direction: Int) -> Result<FountainSetting, FountainRejectReason>
                                                          // the one place for mode wrap, ±L and pump
}
```

## BesselFountainPuzzle.swift

```swift
public struct FountainMove: Sendable, Hashable, Codable { slot: Int, dial: FountainDial, direction: Int }
public struct BesselFountainPuzzle: PuzzleRules {
    public let rulesID = "r03-g07-bessel-fountain"
    public typealias State = FountainSetting
    public typealias Move = FountainMove
    public let level: BesselFountainLevel
    public init(level: BesselFountainLevel)
    public var start: FountainSetting { get }
    public func moves(in state: FountainSetting) -> [FountainMove]   // plan "FountainMove" order
    public func apply(_ move: FountainMove, to state: FountainSetting) -> FountainSetting?
                                                          // nil where BesselFountainPlay.stepped refuses
    public func isSolved(_ state: FountainSetting) -> Bool   // BesselFountainBasin.judge(…).rises
}
```

Fail-closed: every limit is checked at load. Actions validate in the order of FR-R03G0701-008 and return before any
mutation. The judge never traps on a loaded level; a setting of another length gives a non-rising judgement, never a
trap.
