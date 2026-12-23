# Contract: ColorVaultsCore, HueStep.isOnArc and DriveTree.adjacentPairs (R03-G16-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G16; signatures may gain
defaulted parameters only.

## VisualCoreMath (shared, game-free)

```swift
extension HueStep {                                           // HueStep+Arc.swift
    /// Whether self lies on the arc of `width` steps that starts at `start` and runs up the ring:
    /// (rawValue − start.rawValue) mod 12 < width. False for every width ≤ 0, true for every width ≥ 12. Cost O(1).
    public func isOnArc(from start: HueStep, width: Int) -> Bool
}
extension DriveTree {                                         // DriveTree+Adjacency.swift
    /// Every parent–child pair and every pair of nodes sharing a parent, as (lower, higher) node indices, sorted by
    /// lower then higher. Roots are never paired with each other. Deterministic; cost O(count²) at most.
    public func adjacentPairs() -> [(lower: Int, higher: Int)]
}
// Arrays of tuples are not Equatable: tests map the pairs to [[lower, higher]] before comparing.
```

## ColorVaultsCore

```swift
public enum VaultTarget: Sendable, Hashable { case none, hue(HueStep), dark
                                             init?(stored: Int); var stored: Int }   // −1, 0 … 11, 12
public struct ColorVaultsLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minChambers = 2, maxChambers = 12, maxDepth = 3, maxChildren = 3, maxTurnable = 4,
                      maxFilterWidth = 6, maxBudget = 60, darkTarget = 12, noTarget = -1, digestLimit = 4096
    public let version, id, parents: [Int], source, shifts: [Int], filterStarts: [Int], filterWidths: [Int],
               pinned: [Int], targets: [Int], budget, certifiedImpossible
    public init(...) throws(ColorVaultsError)                 // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(ColorVaultsError) -> ColorVaultsLevel
    public func canonicalData() -> Data                       // CanonicalJSON
    public var fingerprint: String                            // StableHash.sha256Hex of canonicalData()
    public var chamberCount: Int
    public var tree: DriveTree                                // parents (chamber 0 nil), every sign +1
    public var turnableGates: [Int]                           // chambers 1 … n − 1 not pinned, in order
    public var startSetting: VaultSetting
    public var settingCount: Int                              // 12^turnableGates.count
    public func target(of chamber: Int) -> VaultTarget
}
public struct ColorVaultsError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id chambers nesting source shift filter pinned targets budget startSolved, and encoding
//       (decode-only); reasonCode = "r3-g16.<code>"

public struct VaultSetting: Sendable, Hashable, Codable { shifts: [Int]; var line: String }
public struct VaultChamberReadout: Sendable, Hashable { parent: Int?; depth; hue: HueStep; glyph: HueGlyph;
                                                        isLit; target: VaultTarget; targetHolds: Bool? }
public struct VaultGateReadout: Sendable, Hashable { chamber; shift; filterStart; filterWidth; isPinned }
public struct VaultReadout: Sendable, Equatable { chambers; gates; clashes: [[Int]] }
public enum VaultJudgement: Sendable, Hashable { solved, unmatched(astray: [Int], leaks: [Int], clashes: [[Int]]),
                                                 impossible; canonicalText }
public enum ColorVaultsField {
    public static func walls(_ level: ColorVaultsLevel) -> [[Int]]           // tree.adjacentPairs() as [lower, higher]
    public static func hues(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [HueStep]
                                                              // hue[0] = source; hue[k] = hue[parent].adding(shift[k])
    public static func lit(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [Bool]
                                                              // lit[0]; lit[k] = lit[parent] && !hue[k].isOnArc(...)
    public static func readout(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> VaultReadout
    public static func judge(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> VaultJudgement
                                                              // impossible on a certified level, before the field
    public static func physicalJudge(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> VaultJudgement
    public static func turns(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [DialTurn]
                                                              // per turnable gate k in order: (k, +1), (k, −1)
    public static func turned(_ level: ColorVaultsLevel, _ setting: VaultSetting,
                              _ turn: DialTurn) -> VaultSetting?   // nil for a pinned or unknown gate
    public static func constraintCount(_ level: ColorVaultsLevel) -> Int      // 3
    public static func variables(_ level: ColorVaultsLevel) -> [Int]          // turnable gates, in order
    public static let domainSize: Int                                         // 12: the gate's shift
    public static func setting(_ level: ColorVaultsLevel, values: [Int]) -> VaultSetting?
    public static func firstViolation(_ level: ColorVaultsLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: ColorVaultsLevel, prefix: [Int], constraint: Int) -> Bool
    public static func gateID(_ level: ColorVaultsLevel, control: Int) -> String?  // g<k> for a chamber 1 … n − 1
    public static func control(_ level: ColorVaultsLevel, id: String) -> Int?      // canonical ids only
    public static func readoutHash(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> String
    public static func judgementDigest(_ level: ColorVaultsLevel) -> String?  // nil above 4,096 settings
    public static func describe(_ level: ColorVaultsLevel, _ setting: VaultSetting, chamber: Int) -> String
    public static func describe(_ level: ColorVaultsLevel, _ setting: VaultSetting, gate: Int) -> String
}

public enum ColorVaultsAction: Sendable, Hashable, Codable {
    case turn(gate: String, direction: Int, tick: Int)        // gate id g<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownGate badDirection pinnedGate budgetExhausted nothingToUndo
//   nothingToRedo
// Cue: shakeGate lockGate flashBudget none; Cue.init(reason:)
public struct ColorVaultsPlay: Sendable, Equatable {
    public init(level: ColorVaultsLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                     // nil before the first accepted action
    public enum Outcome { open, failedCommit(VaultJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: ColorVaultsAction) -> Result<ColorVaultsPlay.Outcome, ActionRejected>
}
public struct ColorVaultsPuzzle: PuzzleRules {                // rulesID "r03-g16-color-vaults"
    public typealias State = VaultSetting
    public typealias Move = DialTurn                          // control = the gate's chamber index
    public let level; public var start: VaultSetting
    // moves(in:) is turns(level, state); the budget belongs to play
}
```

## Constraint form

`prefix` holds shifts 0 … 11 for the variables in `variables(level)` order, the shape `ProductSearch.run` and
`RefutationChecker.verify` take; a value outside 0 … 11 leaves its variable undecided. A chamber is decided when every
turnable gate on its path from chamber 0 is decided. `firstViolation` judges decided chambers only and returns the
smallest violated constraint (0: a decided hue target not lit with its hue; 1: a decided dark target that is lit; 2:
two decided lit neighbours of equal hue), nil when nothing decided fails; on a full prefix it is nil exactly when the
setting solves. `violates(_:prefix:constraint:)` is true for every constraint the decided chambers violate.
`certifiedImpossible` is not a constraint.

## Texts

- `VaultJudgement.canonicalText`: `solved`, `impossible` or `unmatched:<astray>:<leaks>:<clashes>`, chamber lists
  joined by `,` and clashes as `<lower>-<higher>` joined by `,` (e.g. `unmatched:2,3,4,6:5:`).
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(chamber:)` names the chamber, its hue with `HueStep.name`, lit or dark, and its target and whether it
  holds; `describe(gate:)` names the gate, its shift, its filter arc and whether it is pinned. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `vault n<n> s<source>\n` +
  `chambers ` + per chamber `<i>:<parent or ->h<hue><l|d><target><holds>` joined by `;` (target `-` none, `h<n>`
  a hue, `x` dark; holds `+` or `!`, empty when there is no target) +
  `\n` + `gates ` + per gate `<k>:s<shift>f<start>w<width>` (+ `#` when pinned) joined by `;` + `\n` +
  `clashes ` + pairs `<lower>-<higher>` joined by `,` + `\n` + `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per setting
  `<line> <judge canonicalText>\n`, successors the `turns` of each setting applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the setting, the moves and the
  outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
