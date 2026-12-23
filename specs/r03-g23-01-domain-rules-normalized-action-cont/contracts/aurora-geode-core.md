# Contract: AuroraGeodeCore and the shared ray query (R03-G23-01)

Every public declaration carries `///` docs. Names are binding for later features of R03-G23; signatures may gain
defaulted parameters only. Every game type name starts with `AuroraGeode` (checked against the twenty-two
round-three cores and both earlier rounds on 2026-12-23: no collision; `Aurora` alone is not used as a prefix
because Aurora Loom, Backwards Aurora and Microscopic Aurora exist).

## Shared: `VisualCoreMath/HalfSpace+Ray.swift` (new)

```swift
extension HalfSpace {
    /// Largest |x|, |y|, |z| of a point accepted by `firstExits`: 2³¹.
    public static let rayPointLimit: Int = 1 << 31
    /// Largest |x|, |y|, |z| of a direction accepted by `firstExits`: 2¹⁵.
    public static let rayDirectionLimit: Int = 1 << 15
    /// d − (a·x + b·y + c·z) at `point`, exact in Int128 for every Int point: > 0 strictly inside, 0 on the plane,
    /// < 0 outside.
    public func slack(at point: GridPoint) -> Int128
    /// True when every plane's slack at `point` is positive (true for an empty list).
    public static func isStrictlyInside(_ point: GridPoint, planes: [HalfSpace]) -> Bool
    /// The indices (ascending) of the planes that the ray point + t·direction, t > 0, meets first: among the planes
    /// with n·direction > 0, those with the least t = slack / (n·direction), compared exactly by cross-multiplication
    /// in Int128; several on a tie (a corner or an edge). [] when no plane has n·direction > 0, when the direction is
    /// zero, or when a coordinate is beyond `rayPointLimit` / `rayDirectionLimit` (fail closed).
    public static func firstExits(from point: GridPoint, along direction: GridPoint, planes: [HalfSpace]) -> [Int]
}
```

Tests (`VisualCoreMathTests/HalfSpaceRayTests.swift`, filter `HalfSpaceRayTests`): slack signs on, inside and
outside a plane; a unit square with a ray through a corner (two exits) and through an edge midpoint (one); a 3D box
ray through a vertex (three); ties between parallel planes (the nearer one only); planes facing away ignored; zero
direction and out-of-range coordinates give []; an independent brute-force comparison over Fractions written in the
test for every point of a 7 × 7 grid and every compass direction against a bevelled octagon.

## Game: `AuroraGeodeCore`

```swift
public struct AuroraGeodeLevel: Codable, Sendable, Hashable {
    public static let schemaVersion = 1
    public static let minSide = 4, maxSide = 10, maxSources = 4, compassCount = 8, bandCount = 3, maxBudget = 40,
                      digestLimit = 8192
    public let version: Int, id: String, width: Int, height: Int, cuts: [Int], sourceX: [Int], sourceY: [Int],
               aims: [Int], locked: [Int], targets: [Int], budget: Int, certifiedImpossible: Bool
    public init(...) throws(AuroraGeodeError)                // validates in the order of data-model.md
    public static func decode(_ data: Data) throws(AuroraGeodeError) -> AuroraGeodeLevel
    public func canonicalData() -> Data                       // CanonicalJSON
    public var fingerprint: String                            // StableHash.sha256Hex of canonicalData()
    public var sourceCount: Int
    public var freeSources: [Int]                             // sources not locked, in order
    public var startSetting: AuroraGeodeSetting               // the stored sources
}
public struct AuroraGeodeError: Error, ReasonCodedError { public let code: Code; public let detail: String }
// Code: version id size cuts sources aims positions collision locked targets budget startSolved, and encoding
//       (decode-only); reasonCode = "r3-g23.<code>"

public struct AuroraGeodeSource: Sendable, Hashable, Codable {
    public let x: Int, y: Int, aim: Int
    public init(x: Int, y: Int, aim: Int)
    public var text: String                                   // "x.y/aim", e.g. "3.3/2"
}
public struct AuroraGeodeSetting: Sendable, Hashable, Codable {   // the puzzle state
    public let sources: [AuroraGeodeSource]
    public init(sources: [AuroraGeodeSource])
    public var line: String                                   // source texts joined by ",", e.g. "3.3/2,3.1/5"
}
public enum AuroraGeodeEditKind: String, Sendable, Hashable, Codable { case turn, step }
public struct AuroraGeodeEdit: Sendable, Hashable, Codable {  // the puzzle's move
    public let source: Int, kind: AuroraGeodeEditKind, direction: Int   // turn: the new aim; step: the compass step
    public init(source: Int, kind: AuroraGeodeEditKind, direction: Int)
}
public enum AuroraGeodeJudgement: Sendable, Hashable {
    case solved, dark(facet: Int, band: Int), stray(facet: Int, band: Int), impossible
    public var canonicalText: String                          // solved, dark:4.1, stray:6.2, impossible
}
public struct AuroraGeodeReadout: Sendable, Equatable {
    public let facets: [Int]                                  // present facets, compass order
    public let exits: [[[Int]]]                               // per source, per band 0 … 2: exit facets (1 or 2)
    public let aurora: [Int]                                  // 8 masks by compass index (0 on absent facets)
    public let judgement: AuroraGeodeJudgement                // the physical judgement
}
public enum AuroraGeodeCrystal {
    public static let compass: [(dx: Int, dy: Int)]           // (1,0) (1,1) (0,1) (−1,1) (−1,0) (−1,−1) (0,−1) (1,−1)
    public static func facets(_ level: AuroraGeodeLevel) -> [(index: Int, plane: HalfSpace)]   // compass order
    public static func interior(_ level: AuroraGeodeLevel) -> [GridPoint]                     // row-major, z = 0
    public static func isInterior(_ level: AuroraGeodeLevel, x: Int, y: Int) -> Bool
    public static func exits(_ level: AuroraGeodeLevel, x: Int, y: Int, direction: Int) -> [Int]
        // compass indices of the facets met first (one, or two at a corner); [] for a direction outside 0 … 7
    public static func readout(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> AuroraGeodeReadout
    public static func aurora(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [Int]
    public static func judge(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> AuroraGeodeJudgement
                                                              // impossible on a certified level
    public static func physicalJudge(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> AuroraGeodeJudgement
    public static func moves(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [AuroraGeodeEdit]
        // every free source in order: turns to aims 0 … 7 (the current aim skipped), then steps along 0 … 7 to an
        // interior point no other source holds
    public static func applied(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting,
                               _ edit: AuroraGeodeEdit) -> AuroraGeodeSetting?   // nil for an edit not in moves
                                                              // a step keeps the aim
    public static func constraintCount(_ level: AuroraGeodeLevel) -> Int         // 3
    public static func domainSizes(_ level: AuroraGeodeLevel) -> [Int]           // 8, interior count per free source
    public static func setting(_ level: AuroraGeodeLevel, values: [Int]) -> AuroraGeodeSetting?
    public static func firstViolation(_ level: AuroraGeodeLevel, prefix: [Int]) -> Int?
    public static func violates(_ level: AuroraGeodeLevel, prefix: [Int], constraint: Int) -> Bool
    public static func sourceID(_ level: AuroraGeodeLevel, source: Int) -> String?   // s<k>, 0 … n − 1
    public static func source(_ level: AuroraGeodeLevel, id: String) -> Int?         // canonical ids only
    public static func readoutHash(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String
    public static func judgementDigest(_ level: AuroraGeodeLevel) -> String?        // nil above 8,192
    public static func describe(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, source: Int) -> String
    public static func describe(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, facet: Int) -> String
}

public enum AuroraGeodeAction: Sendable, Hashable, Codable {
    case turn(source: String, aim: Int, tick: Int)            // source s<k>
    case step(source: String, direction: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int
}
public struct ActionRejected: Error, Sendable, Hashable { reason: Reason; cue: Cue; init(reason:) }
// Reason, in check order: levelEnded staleTick unknownSource valueOutOfRange lockedSource unchanged outsideCrystal
//   occupied budgetExhausted nothingToUndo nothingToRedo
// Cue: shakeSource lockSource bumpFacet flashBudget none; Cue.init(reason:)
public struct AuroraGeodePlay: Sendable, Equatable {
    public init(level: AuroraGeodeLevel)
    public let level
    public var setting, edits, outcome, canUndo, canRedo, fingerprint
    public var tick: Int?                                     // nil before the first accepted action
    public enum Outcome { open, failedCommit(AuroraGeodeJudgement), solved, impossible; hasEnded, canonicalText }
    public mutating func apply(_ action: AuroraGeodeAction) -> Result<AuroraGeodePlay.Outcome, ActionRejected>
}
public struct AuroraGeodePuzzle: PuzzleRules {               // rulesID "r03-g23-aurora-geode"
    public typealias State = AuroraGeodeSetting
    public typealias Move = AuroraGeodeEdit
    public let level; public var start: AuroraGeodeSetting
    // moves(in:) is AuroraGeodeCrystal.moves; apply is applied; isSolved is physicalJudge is solved;
    // the budget belongs to play
}
```

Play follows Moire Observatory's play exactly in shape: an edit costs one edit and records a snapshot (setting and
edits) in `SnapshotHistory`; undo restores the previous snapshot (refunding the edit), redo re-applies; restart sets
the start setting with 0 edits spent as one undoable step; commit judges and ends the level when `solved` or
`impossible`, otherwise records `failedCommit` and leaves play open. The value check of `turn` and `step` is 0 … 7;
`valueOutOfRange` is checked before `lockedSource`, `unchanged` (a turn to the current aim) before `outsideCrystal`
and `occupied` (a step's target point) (spec §Replay, invalid actions).

## Constraint form

`prefix` holds raw values in `domainSizes(level)` order: per free source in order, its aim 0 … 7 then its position
index 0 … interior count − 1 (into `interior(level)`). Locked sources are decided from the start with their stored
values; a free source is decided once both its values are in the prefix. Constraints: 0 no two sources share a
point; 1 every target band is received; 2 no band is received outside its facet's target.

- A full prefix violates each constraint whose condition fails on its setting; `firstViolation` is then 0 for a
  collision, else 1 or 2 exactly for `dark` or `stray`, and nil exactly when there is no collision and
  `physicalJudge` is `solved`.
- A shorter prefix violates constraint 0 when two decided sources share a point and constraint 2 when a decided
  source sends a band to a facet whose target lacks it; never constraint 1.

`violates(_:prefix:constraint:)` is true for every constraint the prefix violates; `firstViolation` returns the
smallest. `certifiedImpossible` is not a constraint. A prefix that is too long or holds a value outside its domain
violates nothing (the search never builds one). The model checked agreement with brute force on every full assignment
and soundness on every prefix of the fixture (4 variables, 2 solutions), the three counterexamples (0 solutions) and
five more fixed levels.

## Malformed settings

`exits`, `readout`, `aurora`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap: a source whose aim
is outside 0 … 7 sends no band, a source index missing from the setting sends none, extra sources are ignored, and a
source outside the crystal still sends its bands through `firstExits` (its slack may be negative). `describe` gives ""
for a source or facet out of range. Play and the puzzle only ever build well-formed settings (locked sources as
stored).

## Texts

- `AuroraGeodeJudgement.canonicalText`: `solved`, `dark:<facet>.<band>`, `stray:<facet>.<band>`, `impossible`.
- `Outcome.canonicalText`: `open`, `failedCommit:<judgement canonicalText>`, `solved`, `impossible`.
- `describe(source:)` names the source, its point, its aim with the compass name, whether it is locked and each band's
  exit facets (with "corner" when two); `describe(facet:)` names the facet, its compass name and plane, its target
  bands and the bands it receives and from which sources. Colour is never needed.
- **Readout hash:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text
  `crystal <W> <H> cuts <ne>,<nw>,<sw>,<se>\n` +
  `facets ` + per present facet `<k>:<a>,<b>,<d>` joined by `;` + `\n` +
  `sources ` + per source `<i>:<x>.<y>/<aim>` joined by `;` + `\n` +
  `bands ` + per source and band `<i>.<b>:<exit facets joined by +>` joined by `;` + `\n` +
  `aurora ` + per present facet `<k>:<mask>` joined by `;` + `\n` +
  `targets ` + per present facet `<k>:<target mask>` joined by `;` + `\n` +
  `judgement <physicalJudge canonicalText>\n`.
  Example (fixture solution `3.1/3,2.1/5`): `bands 0.0:2;0.1:2+4;0.2:5;1.0:5;1.1:5;1.2:5+6`.
- **Judgement digest:** `ReachableDigest.sha256(from: start, limit: 8192)`, one line per setting
  `<line> <judge canonicalText>\n`, successors the `moves` of each applied in order.
- **Play fingerprint:** the `CanonicalJSON` fingerprint of the level fingerprint, the setting line, the edits spent
  and the outcome text, without the last tick.
- **Canonical level bytes:** `CanonicalJSON` of the fields of data-model.md (keys sorted, no spaces, LF at the end):
  `aims`, `budget`, `certifiedImpossible`, `cuts`, `height`, `id`, `locked`, `sourceX`, `sourceY`, `targets`,
  `version`, `width`.
- Rejections leave every field unchanged; checks run in the order of spec §Replay, invalid actions.
