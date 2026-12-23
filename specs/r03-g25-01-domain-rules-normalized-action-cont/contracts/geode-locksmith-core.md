# Contract: GeodeLocksmithCore (R03-G25-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G25; signatures may gain
defaulted parameters only. Every type name starts with `GeodeLocksmith` (checked against the twenty-four round-three
cores, both earlier rounds and VisualCore on 2026-12-23: no `Geode Locksmith`/`GeodeLocksmith` name exists; Aurora
Geode's types start with `AuroraGeode`). The play types `ActionRejected` and the nested `Outcome` follow Snowflake
Foundry's names inside this module.

## Shared (VisualCoreMath, new)

```swift
/// An axial hexagonal cell. Game-free; the lattice of Snowflake Foundry and Geode Locksmith.
public struct HexCell: Sendable, Hashable, Codable, Comparable {   // < is row-major (r, then q)
    public let q: Int, r: Int
    public init(q: Int, r: Int)
    public static let origin: HexCell                          // 0.0
    public static let directions: [HexCell]                    // (1,0) (0,1) (−1,1) (−1,0) (0,−1) (1,−1), 60° apart
    public var text: String                                    // "q.r", e.g. "1.-2"
    public var distance: Int                                   // from 0.0: max(|q|, |r|, |q + r|)
    public func rotated(by turns: Int = 1) -> HexCell          // sixth-turns about 0.0, (q, r) → (−r, q + r) each;
                                                               // turns wrapped modulo 6 (RingTurns.wrapped), any Int
    public func neighbours() -> [HexCell]                      // self + each direction, in direction order
    public static func ring(_ radius: Int) -> [HexCell]        // cells at that distance, row-major: [origin] for 0,
                                                               // 6·radius cells above, [] below 0
}
```

Range: |q|, |r| ≤ `Int.max / 4` (so q + r and the turns never overflow); `ring` is defined for radius ≤ 1,000 (the
cells are built, so larger radii are a caller error documented, not trapped). `Codable` keys are `q` and `r`.
`SnowflakeFoundryCell` becomes `public typealias SnowflakeFoundryCell = HexCell` (research S1): `init(q:r:)`, `text`,
`rotated()` and `<` keep their meaning, so Snowflake Foundry's pins do not change.

## Game kernel

```swift
public struct GeodeLocksmithLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minRings = 2, maxRings = 3, turnCount = 6, normalCount = 6, maxCells = 36, maxBudget = 40,
                      digestLimit = 9072
    public let version: Int, id: String, rings: Int, crystalQ: [Int], crystalR: [Int], turns: [Int],
               cutNormal: Int, cutOffset: Int, locked: [Int], targetQ: [Int], targetR: [Int], budget: Int,
               certifiedImpossible: Bool
    public init(...) throws(GeodeLocksmithError)               // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(GeodeLocksmithError) -> GeodeLocksmithLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var crystals: [HexCell]                             // all, row-major, at turn 0
    public func crystals(ring: Int) -> [HexCell]               // ring index 0 … R − 1, row-major; [] outside
    public var target: [HexCell]                               // row-major
    public var freeRings: [Int]                                // ring indices not locked, inside out
    public var startState: GeodeLocksmithState                 // the stored turns and cut
}
public struct GeodeLocksmithError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id rings crystals crystalCells turns cutNormal cutOffset locked target targetCells budget
//       startSolved, and encoding (decode-only); reasonCode = "r3-g25.<code>"

public struct GeodeLocksmithState: Sendable, Hashable, Codable {   // the puzzle state
    public let turns: [Int], cutNormal: Int, cutOffset: Int
    public init(turns: [Int], cutNormal: Int, cutOffset: Int)
    public var line: String                                    // "51/1/1", "20/5/-1"
}
public enum GeodeLocksmithEdit: Sendable, Hashable, Codable {   // the puzzle's move
    case turnRing(ring: Int, step: Int)                        // ring index 0 … R − 1, step +1 or −1
    case turnCut(step: Int)                                    // the normal, step +1 or −1
    case shiftCut(step: Int)                                   // the offset, step +1 or −1
}
public enum GeodeLocksmithJudgement: Sendable, Hashable {
    case solved, missing(HexCell), excess(HexCell), impossible
    public var canonicalText: String                           // solved, missing:2.-1, excess:-2.2, impossible
}
public struct GeodeLocksmithReadout: Sendable, Equatable {
    public let placed: [[HexCell]]                             // per ring index, row-major
    public let key: [HexCell]                                  // placed crystals on the cut's side, row-major
    public let target: [HexCell]
    public let judgement: GeodeLocksmithJudgement              // the physical judgement
}
public enum GeodeLocksmithGeode {
    public static let normals: [(a: Int, b: Int)]              // (1,0) (1,1) (0,1) (−1,0) (−1,−1) (0,−1)
    public static func cutPlane(normal: Int, offset: Int) -> HalfSpace?   // n·(q, r) ≤ offset + 1, c = 0;
                                                                          // nil for a normal outside 0 … 5
    public static func onCutSide(_ state: GeodeLocksmithState, _ cell: HexCell) -> Bool
                                                               // HalfSpace.isStrictlyInside on [cutPlane]
    public static func placed(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, ring: Int) -> [HexCell]
    public static func key(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [HexCell]
    public static func readout(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> GeodeLocksmithReadout
    public static func judge(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> GeodeLocksmithJudgement
                                                               // impossible on a certified level
    public static func physicalJudge(_ level: GeodeLocksmithLevel,
                                     _ state: GeodeLocksmithState) -> GeodeLocksmithJudgement
    public static func moves(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [GeodeLocksmithEdit]
        // free rings inside out (+1, −1), the normal (+1, −1), the offset (+1, −1) where it stays in −R … R
    public static func applied(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState,
                               _ edit: GeodeLocksmithEdit) -> GeodeLocksmithState?   // nil for an edit not in moves
    public static func constraintCount(_ level: GeodeLocksmithLevel) -> Int          // 2
    public static func domainSizes(_ level: GeodeLocksmithLevel) -> [Int]            // [6, 2R + 1] + 6 per free ring
    public static func state(_ level: GeodeLocksmithLevel, values: [Int]) -> GeodeLocksmithState?
    public static func firstViolation(_ level: GeodeLocksmithLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: GeodeLocksmithLevel, prefix: [Int], constraint: Int) -> Bool
    public static func ringID(_ ring: Int, rings: Int) -> String?   // g1 … gR for ring indices 0 … R − 1
    public static func ring(id: String, rings: Int) -> Int?    // canonical ids only
    public static func readoutHash(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String
    public static func judgementDigest(_ level: GeodeLocksmithLevel) -> String?     // nil above 9,072
    public static func describe(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, cell: HexCell) -> String
    public static func describe(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, ring: Int) -> String
    public static func describeCut(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String
}

public enum GeodeLocksmithAction: Sendable, Hashable, Codable {
    case turnRing(ring: String, step: Int, tick: Int)          // ring g<n>
    case turnCut(step: Int, tick: Int), shiftCut(step: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownRing stepOutOfRange lockedRing cutOutOfRange budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeRing lockRing bumpCut flashBudget none; Cue.init(reason:)
public struct GeodeLocksmithPlay: Sendable, Equatable {
    public init(level: GeodeLocksmithLevel)
    public let level
    public var state, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(GeodeLocksmithJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: GeodeLocksmithAction) -> Result<GeodeLocksmithPlay.Outcome, ActionRejected>
}
public struct GeodeLocksmithPuzzle: PuzzleRules {              // rulesID "r03-g25-geode-locksmith"
    public typealias State = GeodeLocksmithState
    public typealias Move = GeodeLocksmithEdit
    public let level; public var start: GeodeLocksmithState
    // moves(in:) is GeodeLocksmithGeode.moves; apply is applied; isSolved is physicalJudge is solved;
    // the budget belongs to play
}
```

Play follows Snowflake Foundry's play exactly in shape: an edit costs one edit and records a snapshot (state and
edits) in `SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets
the start state with 0 edits spent as one undoable step; commit judges and ends the level when `solved` or
`impossible`, otherwise records `failedCommit` and leaves play open. The step check of every edit action is +1 or −1
(`stepOutOfRange`, checked after `unknownRing` for ring turns); `lockedRing` follows it; `cutOutOfRange` (an offset
shift beyond −R or R) comes before `budgetExhausted` (spec §Replay, invalid actions). The ids `g1` … `gR` are
canonical only (`g01`, `G1`, `g0` and `g4` on an R = 3 level are unknown).

## Constraint form

`prefix` holds raw values: the cut's normal (0 … 5), its offset index (0 … 2R, offset = index − R), then the free
rings' turns inside out (0 … 5). Locked rings keep their stored turns; free rings beyond the prefix are unknown.
Constraints (research S4): 0 no target cell is missing; 1 no excess crystal.

- A prefix of length 0 or 1 violates nothing.
- With the cut fixed: constraint 0 is violated when a target cell is off the cut's side, or lies on a fixed ring
  (locked or assigned) whose placed crystals do not include it; constraint 1 when a fixed ring places a crystal on
  the cut's side outside the target.
- A full prefix is exact: `firstViolation` is 0 for `missing`, 1 for `excess` and nil exactly for `solved`.
- A shorter prefix violates a constraint only when every completion does (soundness).

`violates(_:prefix:constraint:)` is true for every constraint the prefix violates; `firstViolation` returns the
smallest. `certifiedImpossible` is not a constraint. A prefix that is too long or holds a value outside its domain
violates nothing (the search never builds one). The model checked agreement with brute force on every full
assignment and soundness on every prefix of all ten fixed levels.

## Malformed states

`placed`, `key`, `readout`, `judge`, `physicalJudge`, `readoutHash`, `onCutSide` and `describe` never trap: a turn
missing from a short state counts as 0, any turn is taken modulo 6, extra turns are ignored; a normal outside 0 … 5
puts no cell on the cut's side (an empty key). `describe` gives "" for a cell farther than R, the core, or a ring
outside 0 … R − 1. Play and the puzzle only ever build well-formed states (locked rings as stored).

## Texts

- `GeodeLocksmithJudgement.canonicalText`: `solved`, `missing:<q>.<r>`, `excess:<q>.<r>`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(cell:)` names the cell, its ring, whether a crystal sits there now (and which stored crystal it is),
  whether it is on the cut's side, in the key and in the target; `describe(ring:)` names the ring, its turn, its
  crystal count and whether it is locked; `describeCut` names the normal as a direction number and the offset.
  Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `rings <R>\n` +
  `crystals ` + stored crystal texts (row-major) joined by `;` + `\n` +
  `state <line>\n` +
  per ring index i = 0 … R − 1: `ring <i + 1> ` + placed crystal texts (row-major) joined by `;` + `\n` +
  `cut <normal> <offset>\n` +
  `key ` + key cell texts joined by `;` + `\n` +
  `target ` + target cell texts joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
  Example (fixture start `51/1/1`): `ring 2 -1.-1;2.0;0.2`, `key -1.-1;0.-1;-1.0`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 9072)`, one line per state
  `<line> <physicalJudge canonicalText>\n`, successors the `moves` of each applied in order (research S7 says why the
  physical judgement).
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the state line, the edits spent and
  the outcome text, without the last tick.
- **Canonical level bytes:** `CanonicalJSON` of the fields of data-model.md (keys sorted, no spaces, LF at the end):
  `budget`, `certifiedImpossible`, `crystalQ`, `crystalR`, `cutNormal`, `cutOffset`, `id`, `locked`, `rings`,
  `targetQ`, `targetR`, `turns`, `version`. Fixture: `{"budget":6,"certifiedImpossible":false,"crystalQ":[2,0,1,2,-2],`
  `"crystalR":[-2,-1,-1,0,1],"cutNormal":1,"cutOffset":1,"id":"r03-g25-fx-small","locked":[],"rings":2,`
  `"targetQ":[2,-2,-1,-1],"targetR":[-1,0,0,1],"turns":[5,1],"version":1}` and LF.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
