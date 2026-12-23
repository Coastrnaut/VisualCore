# Contract: MoireObservatoryCore (R03-G22-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G22; signatures may gain
defaulted parameters only. No VisualCore declaration is added or changed. Every public type name starts with `Moire`
(checked against the twenty-one round-three cores on 2026-12-23: no collision).

```swift
public struct MoireObservatoryLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minSide = 2, maxSide = 12, minLayers = 2, maxLayers = 4, minPeriod = 2, maxPeriod = 6,
                      rotationCount = 8, maxTargets = 8, maxForbidden = 8, maxAllowance = 8, maxBudget = 40,
                      digestLimit = 4096
    public let version: Int, id: String, width: Int, height: Int, periods: [Int], rotations: [Int], offsets: [Int],
               locked: [Int], targetX: [Int], targetY: [Int], forbiddenX: [Int], forbiddenY: [Int],
               allowance: Int, budget: Int, certifiedImpossible: Bool
    public init(...) throws(MoireObservatoryError)            // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(MoireObservatoryError) -> MoireObservatoryLevel
    public func canonicalData() -> Data                       // CanonicalJSON
    public var fingerprint: String                            // StableHash.sha256Hex of canonicalData()
    public var layerCount: Int
    public var freeLayers: [Int]                              // layers not locked, in order
    public var targets: [MoirePoint], forbidden: [MoirePoint] // row-major, as stored
    public var startSetting: MoireSetting                     // the stored dials
}
public struct MoireObservatoryError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id sky layers periods rotations offsets locked targets forbidden allowance budget startSolved, and
//       encoding (decode-only); reasonCode = "r3-g22.<code>"

public struct MoirePoint: Sendable, Hashable, Codable, Comparable {   // Comparable: row-major (y, then x)
    public let x: Int, y: Int
    public init(x: Int, y: Int)
    public var text: String                                    // "x.y", e.g. "5.2"
}
public struct MoireSetting: Sendable, Hashable, Codable {     // the puzzle state
    public let rotations: [Int], offsets: [Int]
    public init(rotations: [Int], offsets: [Int])
    public var line: String                                    // per layer "<r>/<o>" joined by ",", e.g. "2/1,7/0,5/3"
}
public enum MoireDial: String, Sendable, Hashable, Codable { case rotation, offset }
public struct MoireDialEdit: Sendable, Hashable, Codable {    // the puzzle's move
    public let layer: Int, dial: MoireDial, value: Int
    public init(layer: Int, dial: MoireDial, value: Int)
}
public enum MoireJudgement: Sendable, Hashable {
    case solved(strays: Int), missing(MoirePoint), forbidden(MoirePoint), strays(count: Int), impossible
    public var canonicalText: String                           // solved:2, missing:5.2, forbidden:6.5, strays:3,
                                                               // impossible
}
public struct MoireReadout: Sendable, Equatable {
    public let lit: [[MoirePoint]]                             // per layer, row-major
    public let stars: [MoirePoint], strays: [MoirePoint]       // row-major
    public let judgement: MoireJudgement                       // the physical judgement
}
public enum MoireObservatorySky {
    public static let normals: [(a: Int, b: Int)]              // (1,0) (2,1) (1,1) (1,2) (0,1) (−1,2) (−1,1) (−2,1)
                                                               // tuples: compared pair by pair
    public static func lights(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int,
                              point: MoirePoint) -> Bool
    public static func lit(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int) -> [MoirePoint]
    public static func stars(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoirePoint]
    public static func readout(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> MoireReadout
    public static func judge(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> MoireJudgement
                                                               // impossible on a certified level
    public static func physicalJudge(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> MoireJudgement
    public static func moves(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoireDialEdit]
        // every free layer in order: rotations 0 … 7, then offsets 0 … p − 1, the current value skipped
    public static func applied(_ level: MoireObservatoryLevel, _ setting: MoireSetting,
                               _ edit: MoireDialEdit) -> MoireSetting?    // nil for an edit not in moves
                                                               // a rotation edit keeps the offset
    public static func constraintCount(_ level: MoireObservatoryLevel) -> Int   // 3
    public static func domainSizes(_ level: MoireObservatoryLevel) -> [Int]     // 8, p per free layer
    public static func setting(_ level: MoireObservatoryLevel, values: [Int]) -> MoireSetting?
    public static func firstViolation(_ level: MoireObservatoryLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: MoireObservatoryLevel, prefix: [Int], constraint: Int) -> Bool
    public static func layerID(_ level: MoireObservatoryLevel, layer: Int) -> String?   // l<k>, 0 … n − 1
    public static func layer(_ level: MoireObservatoryLevel, id: String) -> Int?        // canonical ids only
    public static func readoutHash(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> String
    public static func judgementDigest(_ level: MoireObservatoryLevel) -> String?      // nil above 4,096
    public static func describe(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int) -> String
    public static func describe(_ level: MoireObservatoryLevel, _ setting: MoireSetting,
                                point: MoirePoint) -> String
}

public enum MoireObservatoryAction: Sendable, Hashable, Codable {
    case setRotation(layer: String, value: Int, tick: Int)     // layer l<k>
    case setOffset(layer: String, value: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownLayer valueOutOfRange lockedLayer unchanged budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeDial lockDial flashBudget none; Cue.init(reason:)
public struct MoireObservatoryPlay: Sendable, Equatable {
    public init(level: MoireObservatoryLevel)
    public let level
    public var setting, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(MoireJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: MoireObservatoryAction) -> Result<MoireObservatoryPlay.Outcome, ActionRejected>
}
public struct MoireObservatoryPuzzle: PuzzleRules {           // rulesID "r03-g22-moire-observatory"
    public typealias State = MoireSetting
    public typealias Move = MoireDialEdit
    public let level; public var start: MoireSetting
    // moves(in:) is MoireObservatorySky.moves; apply is applied; isSolved is physicalJudge is solved;
    // the budget belongs to play
}
```

Play follows Phase Garden's play exactly in shape: an edit costs one edit and records a snapshot (setting and edits)
in `SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets the
start setting with 0 edits spent as one undoable step; commit judges and ends the level when `solved` (`solved`) or
`impossible`, otherwise records `failedCommit` and leaves play open. The value check of `setRotation` is 0 … 7, of
`setOffset` 0 … p − 1 of the named layer; `valueOutOfRange` is checked before `lockedLayer` (spec §Replay, invalid
actions).

## Constraint form

`prefix` holds raw values in `domainSizes(level)` order: per free layer in order, its rotation 0 … 7 then its offset
0 … p − 1. Locked layers are decided from the start with their stored values; a free layer is decided once both its
values are in the prefix. Constraints: 0 every target is a star; 1 no forbidden point is a star; 2 strays ≤
allowance.

- A full prefix violates each constraint whose condition fails on its setting; `firstViolation` is then 0, 1 or 2
  exactly for `missing`, `forbidden` or `strays`, and nil exactly when `physicalJudge` is `solved`.
- A shorter prefix violates only constraint 0, when some decided layer does not light some target.

`violates(_:prefix:constraint:)` is true for every constraint the prefix violates; `firstViolation` returns the
smallest. `certifiedImpossible` is not a constraint. A prefix that is too long or holds a value outside its domain
violates nothing (the search never builds one). The model checked agreement with brute force on every full assignment
and soundness on every prefix of the fixture (4 variables, 1 solution), the three counterexamples (2 variables each;
0 solutions) and five more fixed levels.

## Malformed settings

`lights`, `lit`, `stars`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap: a layer whose
rotation is outside 0 … 7 or whose index is missing from the setting lights no point, an offset is taken through
`RingTurns.wrapped`, extra entries are ignored. `describe` gives "" for a layer or point out of range. Play and the
puzzle only ever build well-formed settings (locked layers as stored).

## Texts

- `MoireJudgement.canonicalText`: `solved:<k>`, `missing:<x>.<y>`, `forbidden:<x>.<y>`, `strays:<k>`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(layer:)` names the layer, its period, rotation with its normal, offset, whether it is locked and how many
  sky points it lights; `describe(point:)` names the point, whether it is a target, forbidden, a star or a stray, and
  which layers light it. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `sky <width> <height> allowance <a>\n` +
  `layers ` + per layer `<i>:<period>,<rotation>,<offset>` joined by `;` + `\n` +
  `lit ` + per layer its lit points' texts joined by `,`, layers joined by `;` + `\n` +
  `stars ` + the stars' texts joined by `,` + `\n` +
  `strays ` + the strays' texts joined by `,` (empty when there is none) + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per setting
  `<line> <judge canonicalText>\n`, successors the `moves` of each applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the setting line, the edits spent
  and the outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
