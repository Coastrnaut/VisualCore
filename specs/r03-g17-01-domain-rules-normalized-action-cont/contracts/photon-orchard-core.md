# Contract: PhotonOrchardCore, LatticeAxis and the GridPoint lattice step (R03-G17-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G17; signatures may gain
defaulted parameters only.

## VisualCoreMath (shared, game-free)

```swift
public enum LatticeAxis: Int, Sendable, Hashable, Codable, CaseIterable {   // LatticeAxis.swift
    case plusX = 0, plusY, plusZ, minusX, minusY, minusZ
    public var unit: GridPoint                                 // (1,0,0) (0,1,0) (0,0,1) (−1,0,0) (0,−1,0) (0,0,−1)
    public var opposite: LatticeAxis                           // raw (r + 3) mod 6
    public func turned(by direction: Int) -> LatticeAxis       // RingTurns.stepped(rawValue, direction:, count: 6)
    public var name: String                                    // "+x" "+y" "+z" "-x" "-y" "-z"
}
extension GridPoint {                                          // GridPoint+Lattice.swift
    public func stepped(along axis: LatticeAxis) -> GridPoint? // nil when a coordinate would overflow Int
    public func isInside(size: GridPoint) -> Bool              // 0 ≤ x < size.x, 0 ≤ y < size.y, 0 ≤ z < size.z
}
```

## PhotonOrchardCore

```swift
public struct PhotonOrchardLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let maxSide = 5, minCells = 2, maxCells = 64, maxEmitters = 4, maxPrisms = 8, maxTurnable = 4,
                      maxFruits = 6, maxLeaves = 16, maxBudget = 60, digestLimit = 4096
    public let version, id, size: [Int], emitterCells: [[Int]], emitterDirections: [Int], emitterHues: [Int],
               prismCells: [[Int]], prismShifts: [Int], prismDirections: [Int], pinned: [Int],
               fruitCells: [[Int]], fruitHues: [Int], leafCells: [[Int]], budget, certifiedImpossible
    public init(...) throws(PhotonOrchardError)                // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(PhotonOrchardError) -> PhotonOrchardLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var latticeSize: GridPoint
    public var turnablePrisms: [Int]                           // prisms not pinned, in order
    public var startSetting: PhotonSetting
    public var settingCount: Int                               // 6^turnablePrisms.count
    public func object(at cell: GridPoint) -> PhotonObject?   // .emitter(i) .prism(i) .fruit(i) .leaf(i)
}
public struct PhotonOrchardError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id size emitters prisms pinned fruits leaves cells budget startSolved, and encoding (decode-only);
//       reasonCode = "r3-g17.<code>"

public enum PhotonObject: Sendable, Hashable { case emitter(Int), prism(Int), fruit(Int), leaf(Int) }
public struct PhotonSetting: Sendable, Hashable, Codable { directions: [Int]; var line: String }
public enum BeamEnd: Sendable, Hashable { case fruit(Int), out, leaf, emitter, loop; var isLost: Bool }
public struct BeamReadout: Sendable, Hashable { emitter; path: [GridPoint]; hues: [HueStep]; finalHue: HueStep;
                                                end: BeamEnd }
public enum FruitState: Sendable, Hashable { case ripe, dark, bruised }
public struct FruitReadout: Sendable, Hashable { target: HueStep; glyph: HueGlyph; arrivals: [HueStep];
                                                 state: FruitState }
public struct PrismReadout: Sendable, Hashable { direction: LatticeAxis; shift: Int; isPinned: Bool }
public struct PhotonReadout: Sendable, Equatable { beams; fruits; prisms }
public enum PhotonJudgement: Sendable, Hashable { solved, unripe(dark: [Int], bruised: [Int], lost: [Int]),
                                                   impossible; canonicalText }
public enum PhotonOrchardField {
    public static func trace(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, emitter: Int) -> BeamReadout
    public static func readout(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonReadout
    public static func judge(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonJudgement
                                                               // impossible on a certified level, before the field
    public static func physicalJudge(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonJudgement
    public static func turns(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> [DialTurn]
                                                               // per turnable prism k in order: (k, +1), (k, −1)
    public static func turned(_ level: PhotonOrchardLevel, _ setting: PhotonSetting,
                              _ turn: DialTurn) -> PhotonSetting?   // nil for a pinned or unknown prism
    public static func constraintCount(_ level: PhotonOrchardLevel) -> Int     // 3
    public static func variables(_ level: PhotonOrchardLevel) -> [Int]         // turnable prisms, in order
    public static let domainSize: Int                                          // 6: the prism's direction
    public static func setting(_ level: PhotonOrchardLevel, values: [Int]) -> PhotonSetting?
    public static func firstViolation(_ level: PhotonOrchardLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: PhotonOrchardLevel, prefix: [Int], constraint: Int) -> Bool
    public static func prismID(_ level: PhotonOrchardLevel, control: Int) -> String?  // p<k> for a prism 0 … n − 1
    public static func control(_ level: PhotonOrchardLevel, id: String) -> Int?       // canonical ids only
    public static func readoutHash(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> String
    public static func judgementDigest(_ level: PhotonOrchardLevel) -> String?  // nil above 4,096 settings
    public static func describe(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, fruit: Int) -> String
    public static func describe(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, prism: Int) -> String
    public static func describe(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, beam: Int) -> String
}

public enum PhotonOrchardAction: Sendable, Hashable, Codable {
    case turn(prism: String, direction: Int, tick: Int)       // prism id p<k>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownPrism badDirection pinnedPrism budgetExhausted nothingToUndo
//   nothingToRedo
// Cue: shakePrism lockPrism flashBudget none; Cue.init(reason:)
public struct PhotonOrchardPlay: Sendable, Equatable {
    public init(level: PhotonOrchardLevel)
    public let level
    public var setting, moves, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(PhotonJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: PhotonOrchardAction) -> Result<PhotonOrchardPlay.Outcome, ActionRejected>
}
public struct PhotonOrchardPuzzle: PuzzleRules {               // rulesID "r03-g17-photon-orchard"
    public typealias State = PhotonSetting
    public typealias Move = DialTurn                           // control = the prism index
    public let level; public var start: PhotonSetting
    // moves(in:) is turns(level, state); the budget belongs to play
}
```

## Constraint form

`prefix` holds raw directions 0 … 5 for the variables in `variables(level)` order, the shape `ProductSearch.run` and
`RefutationChecker.verify` take; a value outside 0 … 5 leaves its variable undecided. A beam is decided when its trace
ends without entering an undecided prism (pinned and decided prisms are followed). `firstViolation` judges decided
beams only and returns the smallest violated constraint (0: a decided lost beam; 1: a decided beam arriving at a fruit
with another hue than its target; 2: a dark fruit once every beam is decided), nil when nothing decided fails; on a
full prefix it is nil exactly when the setting solves. `violates(_:prefix:constraint:)` is true for every constraint
the decided beams violate. `certifiedImpossible` is not a constraint.

## Malformed settings

`trace`, `readout`, `judge`, `physicalJudge`, `readoutHash` and the `describe` functions never trap: a setting with
fewer directions than prisms takes the level's start direction for the missing ones, extra entries are dropped, and
every direction is wrapped modulo 6 (`RingTurns.wrapped`), so −1 reads as −z (5) and 13 as +y (1). An emitter index
outside the level gives an empty beam that ends `out`. Play and the puzzle only ever build well-formed settings.

## Texts

- `PhotonJudgement.canonicalText`: `solved`, `impossible` or `unripe:<dark>:<bruised>:<lost>`, index lists joined by
  `,` (e.g. `unripe:1:0:0`).
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `BeamEnd` text: `f<i>` for a fruit, else `out`, `leaf`, `emitter`, `loop`.
- `describe(fruit:)` names the fruit, its target hue with `HueStep.name`, its state and the arriving hues;
  `describe(prism:)` names the prism, its direction (`LatticeAxis.name`), its shift and whether it is pinned;
  `describe(beam:)` names the emitter, its end and its final hue. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `orchard <sx>,<sy>,<sz>\n` +
  `beams ` + per beam `<e>:<number of cells entered>><end text>h<final hue>` joined by `;` + `\n` +
  `fruits ` + per fruit `<i>:h<target><r|d|b>[<arriving hues joined by ,>]` joined by `;` + `\n` +
  `prisms ` + per prism `<i>:d<direction>s<shift>` (+ `#` when pinned) joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 4096)`, one line per setting
  `<line> <judge canonicalText>\n`, successors the `turns` of each setting applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the setting, the moves and the
  outcome text, without the last tick.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
