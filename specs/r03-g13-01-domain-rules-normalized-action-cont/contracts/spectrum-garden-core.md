# Contract: SpectrumGardenCore, CellGrid.pairs(between:and:) and DialTurn (R03-G13-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G13; signatures may gain
defaulted parameters only.

## VisualCoreMath.CellGrid.pairs(between:and:) (shared extension, CellGrid+Pairs.swift)

```swift
extension CellGrid {
    /// The pairs of `pairs` with one cell in `a` and the other in `b`, in `pairs` order (row-major, east before
    /// south), each kept as (smaller, larger). Cells of `a` or `b` outside the grid are ignored. With `a == b` it is
    /// the neighbour pairs inside one set. Deterministic; cost O(rows · columns).
    public func pairs(between a: Set<Int>, and b: Set<Int>) -> [CellPair]
}
```

## VisualCoreMath.DialTurn (shared, DialTurn.swift)

```swift
/// One step of an indexed dial: control `control` turned by `direction`, +1 or −1.
public struct DialTurn: Sendable, Hashable, Codable {
    public let control: Int
    public let direction: Int
    /// nil unless `direction` is +1 or −1; `control` is not checked (the game refuses a control it lacks).
    public init?(control: Int, direction: Int)
}
```

Decoding refuses a direction other than ±1 (`DecodingError.dataCorrupted`).

## SpectrumGardenCore

```swift
public struct SpectrumGardenLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let maxSide = 6, maxBudget = 60, maxTurnable = 5
    public let version, id, rows, columns, lamps, flowers, lampHues, pinned, blooms, pattern, panes, budget,
               certifiedImpossible
    public init(...) throws(SpectrumGardenError)            // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(SpectrumGardenError) -> SpectrumGardenLevel
    public func canonicalData() -> Data                     // CanonicalJSON
    public var fingerprint: String                          // StableHash.sha256Hex of canonicalData()
    public var grid: CellGrid
    public var paneList: [CellPair]                         // grid.pairs(between: lamps, and: flowers)
    public var turnableLamps: [Int]                         // lamps not pinned, row-major
    public var startSetting: GardenSetting
    public var settingCount: Int                            // 12^turnableLamps.count
}
public struct SpectrumGardenError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id size beds isolated hue pinned bloom pattern pane budget arrangements startSolved, and encoding
//       (decode-only); reasonCode = "r3-g13.<code>"

public struct GardenSetting: Sendable, Hashable, Codable { hues: [Int]; var line: String }
public enum GardenBedRole: String, Sendable, Hashable { lamp, flower, soil }
public struct GardenBedReadout: Sendable, Hashable { bed, role, hue: Int?, hueGlyph: HueGlyph?, isPinned,
                                                     bloom: Int?, bloomGlyph: HueGlyph?, mix: Int?,
                                                     mixGlyph: HueGlyph?, isMarked, isOpen }
public struct GardenPaneReadout: Sendable, Hashable { lamp, flower, transfer }
public struct GardenReadout: Sendable, Equatable { beds: [GardenBedReadout]; panes: [GardenPaneReadout] }
public enum GardenJudgement: Sendable, Hashable { solved, mismatched(closed: [Int], stray: [Int]), impossible;
                                                  canonicalText }
public enum SpectrumGardenLight {
    public static func mix(_ level: SpectrumGardenLevel, _ setting: GardenSetting, flower: Int) -> Int?
    public static func openFlowers(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> [Int]
    public static func readout(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> GardenReadout
    public static func judge(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> GardenJudgement
                                                            // impossible on a certified level, before the mix
    public static func physicalJudge(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> GardenJudgement
                                                            // the mix's judgement, ignoring the flag
    public static func turns(_ level: SpectrumGardenLevel) -> [DialTurn]
                                                            // control = lamp bed; turnable lamps row-major, +1, −1
    public static func turned(_ level: SpectrumGardenLevel, _ setting: GardenSetting,
                              _ turn: DialTurn) -> GardenSetting?   // nil unless a turnable lamp of the level
    public static func constraintCount(_ level: SpectrumGardenLevel) -> Int    // 2
    public static func variables(_ level: SpectrumGardenLevel) -> [Int]        // turnable lamp beds, row-major
    public static let domainSize: Int                                         // 12
    public static func setting(_ level: SpectrumGardenLevel, values: [Int]) -> GardenSetting?
    public static func firstViolation(_ level: SpectrumGardenLevel, prefix: [Int]) -> Int?  // constraint or nil
    public static func violates(_ level: SpectrumGardenLevel, prefix: [Int], constraint: Int) -> Bool
    public static func bedID(_ level: SpectrumGardenLevel, bed: Int) -> String?       // r<row>c<column>
    public static func bed(_ level: SpectrumGardenLevel, id: String) -> Int?          // canonical ids only
    public static func readoutHash(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> String
    public static func judgementDigest(_ level: SpectrumGardenLevel) -> String?  // nil above 4,096 settings
    public static func describe(_ level: SpectrumGardenLevel, _ setting: GardenSetting, bed: Int) -> String
}

public enum SpectrumGardenAction: Sendable, Hashable, Codable {
    case turn(lamp: String, direction: Int, tick: Int)      // lamp bed id r<row>c<column>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownLamp badDirection pinnedLamp budgetExhausted nothingToUndo
//   nothingToRedo
// Cue: shakeLamp lockLamp flashBudget none; Cue.init(reason:)
public struct SpectrumGardenPlay: Sendable, Equatable {
    public init(level: SpectrumGardenLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                    // nil before the first accepted action
    public enum Outcome { open, failedCommit(GardenJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: SpectrumGardenAction)
        -> Result<SpectrumGardenPlay.Outcome, ActionRejected>
}
public struct SpectrumGardenPuzzle: PuzzleRules {            // rulesID "r03-g13-spectrum-garden"
    public typealias State = GardenSetting
    public typealias Move = DialTurn                         // the shared VisualCoreMath dial step
    public let level; public var start: GardenSetting
    // moves(in:) is turns(level) in every state; the budget belongs to play (analyze amendment I2)
}
```

`prefix` holds domain indices (the hues themselves) for the variables in `variables(level)` order, the shape
`ProductSearch.run` and `RefutationChecker.verify` take. Constraint 0 refutes a decided marked flower that is closed;
constraint 1 a decided unmarked flower that blooms (plan §Fail-closed paths, research S4). On a full prefix
`firstViolation` returns nil exactly when the setting solves, because `ProductSearch.run` counts a full prefix with no
violation as a solution. `violates(_:prefix:constraint:)` is true for every constraint `firstViolation` reports.
`certifiedImpossible` is not a constraint.

`GardenJudgement.canonicalText` is `solved`, `impossible` or `mismatched:<closed joined by ,>:<stray joined by ,>`
(an empty list is empty text, e.g. `mismatched:1,5:`). Rejections leave every field unchanged. `fingerprint` of play
is the `CanonicalJSON` fingerprint of the level fingerprint, the setting, the moves and the outcome, without the last
tick (as in Neon Mosaic Route). Rejection checks run in the order of spec §Replay, invalid actions.
