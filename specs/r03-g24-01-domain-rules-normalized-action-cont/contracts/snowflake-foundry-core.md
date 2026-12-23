# Contract: SnowflakeFoundryCore (R03-G24-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G24; signatures may gain
defaulted parameters only. Every type name starts with `SnowflakeFoundry` (checked against the twenty-three
round-three cores, both earlier rounds and VisualCore on 2026-12-23: no `Snowflake` name exists). The play types
`ActionRejected` and the nested `Outcome` follow Aurora Geode's names inside this module.

```swift
public struct SnowflakeFoundryLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let dialCount = 6, dialValues = 3, maxBound = 6, maxSeeds = 3, maxTicks = 8, maxCells = 127,
                      maxBudget = 40, digestLimit = 729
    public let version: Int, id: String, mould: [Int], seedQ: [Int], seedR: [Int], ticks: Int, dials: [Int],
               locked: [Int], targetQ: [Int], targetR: [Int], budget: Int, certifiedImpossible: Bool
    public init(...) throws(SnowflakeFoundryError)            // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel
    public func canonicalData() -> Data                        // CanonicalJSON
    public var fingerprint: String                             // StableHash.sha256Hex of canonicalData()
    public var seeds: [SnowflakeFoundryCell]                   // row-major
    public var target: [SnowflakeFoundryCell]                  // row-major
    public var freeDials: [Int]                                // dials 0 … 5 not locked, in order
    public var startRule: SnowflakeFoundryRule                 // the stored dials
}
public struct SnowflakeFoundryError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id mould seeds seedCells ticks dials locked target targetCells budget startSolved, and encoding
//       (decode-only); reasonCode = "r3-g24.<code>"

public struct SnowflakeFoundryCell: Sendable, Hashable, Codable, Comparable {   // < is row-major (r, then q)
    public let q: Int, r: Int
    public init(q: Int, r: Int)
    public var text: String                                    // "q.r", e.g. "1.-2"
    public func rotated() -> SnowflakeFoundryCell              // 60° about 0.0: (−r, q + r)
}
public struct SnowflakeFoundryRule: Sendable, Hashable, Codable {   // the puzzle state
    public let dials: [Int]
    public init(dials: [Int])
    public var line: String                                    // the dials as digits, e.g. "112021"
}
public struct SnowflakeFoundryEdit: Sendable, Hashable, Codable {   // the puzzle's move
    public let dial: Int, value: Int                           // dial 0 … 5, the new value 0 … 2
    public init(dial: Int, value: Int)
}
public enum SnowflakeFoundryJudgement: Sendable, Hashable {
    case solved, missing(SnowflakeFoundryCell), excess(SnowflakeFoundryCell), impossible
    public var canonicalText: String                           // solved, missing:1.-2, excess:0.-3, impossible
}
public struct SnowflakeFoundryReadout: Sendable, Equatable {
    public let cells: [SnowflakeFoundryCell]                   // mould cells, row-major
    public let frames: [[SnowflakeFoundryCell]]                // ice after ticks 0 … T, row-major
    public let target: [SnowflakeFoundryCell]
    public let judgement: SnowflakeFoundryJudgement            // the physical judgement
    public var finalIce: [SnowflakeFoundryCell]                // frames.last
}
public enum SnowflakeFoundryMould {
    public static let ring: [(dq: Int, dr: Int)]               // (1,0) (0,1) (−1,1) (−1,0) (0,−1) (1,−1)
    public static let normals: [(a: Int, b: Int)]              // (1,0) (1,1) (0,1) (−1,0) (−1,−1) (0,−1)
    public static func facets(_ level: SnowflakeFoundryLevel) -> [HalfSpace]    // n·(q, r) ≤ d + 1, c = 0
    public static func cells(_ level: SnowflakeFoundryLevel) -> [SnowflakeFoundryCell]   // row-major
    public static func contains(_ level: SnowflakeFoundryLevel, _ cell: SnowflakeFoundryCell) -> Bool
                                                               // HalfSpace.isStrictlyInside on facets(level)
    public static func neighbours(_ cell: SnowflakeFoundryCell) -> [SnowflakeFoundryCell]   // ring order
    public static func frames(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule)
        -> [[SnowflakeFoundryCell]]
    public static func readout(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryReadout
    public static func judge(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryJudgement
                                                               // impossible on a certified level
    public static func physicalJudge(_ level: SnowflakeFoundryLevel,
                                     _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryJudgement
    public static func moves(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> [SnowflakeFoundryEdit]
        // every free dial in order, values 0 … 2 with the current value skipped
    public static func applied(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule,
                               _ edit: SnowflakeFoundryEdit) -> SnowflakeFoundryRule?   // nil for an edit not in moves
    public static func constraintCount(_ level: SnowflakeFoundryLevel) -> Int          // 2
    public static func domainSizes(_ level: SnowflakeFoundryLevel) -> [Int]            // 3 per free dial
    public static func rule(_ level: SnowflakeFoundryLevel, values: [Int]) -> SnowflakeFoundryRule?
    public static func firstViolation(_ level: SnowflakeFoundryLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: SnowflakeFoundryLevel, prefix: [Int], constraint: Int) -> Bool
    public static func dialID(_ dial: Int) -> String?          // k1 … k6 for dials 0 … 5
    public static func dial(id: String) -> Int?                // canonical ids only
    public static func readoutHash(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> String
    public static func judgementDigest(_ level: SnowflakeFoundryLevel) -> String?     // nil above 729
    public static func describe(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule,
                                cell: SnowflakeFoundryCell) -> String
    public static func describe(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule, dial: Int) -> String
}

public enum SnowflakeFoundryAction: Sendable, Hashable, Codable {
    case set(dial: String, value: Int, tick: Int)              // dial k<n>
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownDial valueOutOfRange lockedDial unchanged budgetExhausted
//   nothingToUndo nothingToRedo
// Cue: shakeDial lockDial flashBudget none; Cue.init(reason:)
public struct SnowflakeFoundryPlay: Sendable, Equatable {
    public init(level: SnowflakeFoundryLevel)
    public let level
    public var rule, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                      // nil before the first accepted action
    public enum Outcome { open, failedCommit(SnowflakeFoundryJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: SnowflakeFoundryAction) -> Result<SnowflakeFoundryPlay.Outcome, ActionRejected>
}
public struct SnowflakeFoundryPuzzle: PuzzleRules {            // rulesID "r03-g24-snowflake-foundry"
    public typealias State = SnowflakeFoundryRule
    public typealias Move = SnowflakeFoundryEdit
    public let level; public var start: SnowflakeFoundryRule
    // moves(in:) is SnowflakeFoundryMould.moves; apply is applied; isSolved is physicalJudge is solved;
    // the budget belongs to play
}
```

Play follows Aurora Geode's play exactly in shape: an edit costs one edit and records a snapshot (rule and edits) in
`SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets the start
rule with 0 edits spent as one undoable step; commit judges and ends the level when `solved` or `impossible`,
otherwise records `failedCommit` and leaves play open. The value check of `set` is 0 … 2; `valueOutOfRange` is
checked before `lockedDial`, and `unchanged` (a set to the current value) before `budgetExhausted` (spec §Replay,
invalid actions).

## Constraint form

`prefix` holds raw values 0 … 2 for the free dials in order. Locked dials keep their stored values; free dials beyond
the prefix are unknown. Growth runs three-valued (research S4). Constraints: 0 no target cell is missing (violated
when a target cell is surely empty after T ticks); 1 no excess cell (violated when a cell outside the target is
surely ice).

- A full prefix is exact: it violates constraint 0 exactly when `physicalJudge` reads `missing` or some target cell
  is empty, and constraint 1 exactly when some ice cell lies outside the target; `firstViolation` is then 0 for
  `missing`, 1 for `excess` and nil exactly for `solved`.
- A shorter prefix violates a constraint only when every completion does (soundness).

`violates(_:prefix:constraint:)` is true for every constraint the prefix violates; `firstViolation` returns the
smallest. `certifiedImpossible` is not a constraint. A prefix that is too long or holds a value outside 0 … 2
violates nothing (the search never builds one). The model checked agreement with brute force on every full
assignment and soundness on every prefix of all ten fixed levels.

## Malformed rules

`frames`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap: a dial missing from a short
rule or holding a value outside 0 … 2 acts as inert (0), extra dials are ignored. `describe` gives "" for a cell
outside the mould or a dial outside 0 … 5. Play and the puzzle only ever build well-formed rules (locked dials as
stored).

## Texts

- `SnowflakeFoundryJudgement.canonicalText`: `solved`, `missing:<q>.<r>`, `excess:<q>.<r>`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(cell:)` names the cell, whether it is a seed and a target cell, its count of mould neighbours, and the
  ticks at which it is ice (or "never"); `describe(dial:)` names the dial, its count, its value with its meaning
  (inert, freeze, thaw) and whether it is locked. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `mould <d0>,<d1>,<d2>,<d3>,<d4>,<d5>\n` +
  `seeds ` + seed texts joined by `;` + `\n` +
  `ticks <T>\n` +
  `rule <line>\n` +
  per tick t = 0 … T: `frame <t> ` + ice cell texts (row-major) joined by `;` + `\n` +
  `target ` + target cell texts joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
  Example (fixture start `100220`): `frame 0 0.0;1.1`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 729)`, one line per rule
  `<line> <physicalJudge canonicalText>\n`, successors the `moves` of each applied in order (research S7 says why the
  physical judgement).
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the rule line, the edits spent and
  the outcome text, without the last tick.
- **Canonical level bytes:** `CanonicalJSON` of the fields of data-model.md (keys sorted, no spaces, LF at the end):
  `budget`, `certifiedImpossible`, `dials`, `id`, `locked`, `mould`, `seedQ`, `seedR`, `targetQ`, `targetR`,
  `ticks`, `version`.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
