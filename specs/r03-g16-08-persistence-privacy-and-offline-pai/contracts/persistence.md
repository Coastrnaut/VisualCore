# Contract: Color Vaults persistence (R03-G16-08)

Proposals. CV stands for `Packages/ExperiencesRound03/ColorVaults`, VC for `Packages/VisualCore/Sources`. All types are
value types without clock, random source, network or device state.

## `CV/Core/ColorVaultsSolutions.swift` (new)

```swift
extension ColorVaultsAction: TraceableAction {
    /// Turn is a move; undo, redo, restart and commit are themselves.
    public var traceKind: TraceKind { get }
    /// The same action at `tick`.
    public func renumbered(tick: Int) -> ColorVaultsAction
    /// False: a check, failed or not, records nothing in the play's undo list (`ColorVaultsPlay.swift:236`).
    public static var commitEntersHistory: Bool { get }
}

/// A winning play: its turns since the last restart and the commit, ticks 1 … n.
public typealias VaultKeptSolution = KeptSolution<ColorVaultsAction>
/// The effective actions of the play since its last restart.
public typealias VaultTrace = ActionTrace<ColorVaultsAction>

public enum VaultSolutions {
    /// Whether `solution` replays on a fresh play of `level`: 1 … 64 actions, all accepted, solved with its moves.
    public static func verifies(_ solution: VaultKeptSolution, level: ColorVaultsLevel) -> Bool
    /// The solutions that still replay, sorted by level id, and the number dropped.
    public static func reconcile(_ kept: [VaultKeptSolution], catalog: ColorVaultsCurriculum)
        -> (kept: [VaultKeptSolution], dropped: Int)
}
```

The static requirement `commit(tick:)` is met by the enum case, as in Polar Waveglass.

## `CV/Core/ColorVaultsPlay.swift` (edit)

```swift
/// A play without its undo list: what a save holds and a restore checks.
public struct VaultPlayState: Hashable, Sendable {
    public var levelFingerprint: String
    public var setting: VaultSetting
    public var moves: Int
    /// The last accepted tick, or nil before the first accepted action.
    public var lastTick: Int?
    public var outcome: ColorVaultsPlay.Outcome
    public init(levelFingerprint: String, setting: VaultSetting, moves: Int, lastTick: Int?,
                outcome: ColorVaultsPlay.Outcome)
    /// SHA-256 of the canonical JSON of level fingerprint, shifts, moves and outcome text; never the tick.
    public var fingerprint: String { get }
}

extension ColorVaultsPlay {
    /// The play without its undo list.
    public var state: VaultPlayState { get }
    /// The verdict on a stored state of `level`. Checks in order: level fingerprint, setting, budget and moves rule,
    /// last tick (each `.invalidPlay`), then the outcome (`.statusMismatch`). Cost: O(chambers²). Never traps.
    public static func restoreCheck(level: ColorVaultsLevel, state: VaultPlayState) -> PlayRestoreCheck
    /// The play at `state` with an empty undo list, or nil unless `restoreCheck` gives `.valid`.
    public init?(level: ColorVaultsLevel, restoring state: VaultPlayState)
}

extension ColorVaultsPlay.Outcome {
    /// The outcome of its canonical text; nil for any other text (`parsed(o.canonicalText) == o`).
    public init?(canonicalText text: String)
}
extension VaultJudgement {
    /// The unmatched judgement of "unmatched:<rooms>:<rooms>:<walls>"; nil for any other text.
    static func unmatched(canonicalText text: String) -> VaultJudgement?   // internal
}
```

The initializer and the stored history are private to `ColorVaultsPlay.swift`, so the restoring initializer is written
in that file. The play's own `fingerprint` (`:191`) forwards to the state's and keeps its bytes.

**`restoreCheck` in detail**

1. `state.levelFingerprint == level.fingerprint`.
2. `ColorVaultsPuzzle(level:).isBoard(_:)` (`CV/Core/ColorVaultsPuzzle.swift:68`): one shift per chamber, each 0 … 11,
   chamber 0 at 0, pinned gates at their start. This comes before any subscript.
3. `PlayRestoreCheck.countersInRange(movesSpent:budget:lastTick:)` with `lastTick ?? 0`.
4. `RingTurns.holds(moves:sizes:distances:)` over `ColorVaultsField.variables(level)`: every size 12, every distance
   `RingTurns.distance(from:to:count:)` (`VC/VisualCoreMath/RingTurns.swift:24`, `:138`).
5. `PlayRestoreCheck.tickIsPossible(_:movesSpent:isOpen:)` (lift L1).
6. `PlayRestoreCheck.status(_:playing:committed:)` with `.open` and `committedOutcome(level:setting:)` (`:265`).

**The outcome parser.** `open`, `solved`, `impossible`, or `failedCommit:unmatched:A:B:C`. Splitting at `:` with empty
parts kept must give exactly 5 parts. A and B are strictly ascending lists of canonical integers. C is a strictly
ascending list of pairs `lower-higher` with lower < higher. At least one list is not empty. Integers are read by
`CurriculumText.canonicalInteger` (no sign, no leading zero). A plain round trip of the text is not enough: `2-1` would
pass it. The parser knows no level; a room the level lacks is a well-formed text that the commit does not give.

## `CV/Scene/ColorVaultsSave.swift` (new)

```swift
/// The refusal-code prefix "r03-g16".
public enum VaultCodes: PuzzleCodePrefix { public static var codePrefix: String { get } }
public typealias VaultSaveRefusal = PuzzleSaveRefusal<VaultCodes>

/// The bundled catalog, loaded once per process (`BundledCatalogCache`).
enum VaultCatalogCache {
    static func catalog() throws(VaultCurriculumError) -> ColorVaultsCurriculum
    static func level(_ id: String, in catalog: ColorVaultsCurriculum) -> ColorVaultsLevel?
}

/// What the shared save and session need to know about Color Vaults.
public enum ColorVaultsGame: PuzzleSessionGame {
    public typealias Codes = VaultCodes
    public typealias Rules = VaultLevelRules
    public typealias Action = ColorVaultsAction
    public typealias Level = ColorVaultsLevel
    public typealias Catalog = ColorVaultsCurriculum
    public typealias Play = ColorVaultsPlay
    public typealias State = VaultPlayState
    public static var playKeys: Set<String> { get }   // aided, lastTick, moves, outcome, shifts
    public static func loadCatalog() throws -> ColorVaultsCurriculum
    public static func level(_ id: String, in catalog: ColorVaultsCurriculum) -> ColorVaultsLevel?
    public static func playObject(_ state: VaultPlayState, aided: Bool) -> [String: Any]
    public static func state(from object: [String: Any], level: ColorVaultsLevel)
        throws(VaultSaveRefusal) -> VaultPlayState
    public static func freshPlay(_ level: ColorVaultsLevel) -> ColorVaultsPlay
    public static func restoredPlay(_ level: ColorVaultsLevel, _ state: VaultPlayState) -> ColorVaultsPlay?
    public static func state(of play: ColorVaultsPlay) -> VaultPlayState
    public static func level(of play: ColorVaultsPlay) -> ColorVaultsLevel
    public static func verifies(_ solution: VaultKeptSolution, level: ColorVaultsLevel) -> Bool
    public static func reconcile(_ kept: [VaultKeptSolution], catalog: ColorVaultsCurriculum)
        -> (kept: [VaultKeptSolution], dropped: Int)
    public static func perform(_ action: ColorVaultsAction, on play: inout ColorVaultsPlay) -> PuzzleMoveResult
    public static func end(of state: VaultPlayState) -> PuzzleEnd?   // solved → solved, impossible → failed, else nil
    public static func movesSpent(_ state: VaultPlayState) -> Int
    public static func fingerprint(_ state: VaultPlayState) -> String
}

/// The saved state, payload schema 2.
public typealias ColorVaultsSave = PuzzleSave<ColorVaultsGame>
/// The watching mode's copy of a play.
public typealias VaultWatching = PuzzleWatching<ColorVaultsAction, ColorVaultsPlay>
```

The requirements are those of `PuzzleGame` (`VC/VisualCoreExperience/PuzzleSave.swift:31`) and `PuzzleSessionGame`
(`VC/VisualCoreExperience/PuzzleSession.swift:72`). `maxSaveBytes` is not declared: the shared default 65,536 holds.

**Reading the play object.** Mistyped `shifts` (`PuzzleSaveParts.integers`), `moves`, `outcome` or `lastTick`
(`PuzzleSaveParts.tick`, L1) → `damaged`. An unknown outcome text → `invalidPlay`. Then `restoreCheck` through
`VaultSaveRefusal.check`.

**Refusal order (shared, `PuzzleSave.swift`):** `tooLarge`; `damaged` (not an object, wrong keys, level not a text);
`unknownLevel`; `damaged` progress; `lockedLevel`; `damaged` play keys or `aided`; the play object above; the kept
list's form; the settings; `badSolution` in strict reading only.

## `CV/Scene/ColorVaultsExperienceCore.swift` (new)

```swift
/// Color Vaults on the shared experience contract. State and rules are `PuzzleSession<ColorVaultsGame>`.
public struct ColorVaultsExperienceCore: PuzzleExperienceCore {
    public typealias Game = ColorVaultsGame
    public static let digestDomain: String            // "r03-g16.color-vaults.v2"
    public static let schemaVersion: Int              // ColorVaultsSave.schema (2)
    public static let levelNumbers: ClosedRange<Int>  // 1...100
    public static let gateRange: ClosedRange<Int>     // 1...11
    public static let directionRange: ClosedRange<Int> // -1...1
    public static let actionIDs: [String]             // the 14 ids below
    public static let displayName: String             // "Color Vaults"
    public static let firstLevelID: String            // "cv-001"
    public static var recordsGuide: Bool { get }      // true (lift L2)
    public var session: PuzzleSession<ColorVaultsGame>
    public private(set) var qualityTier: Int          // 0
    public init(session: PuzzleSession<ColorVaultsGame>)
    public static var gameControls: [ExperienceControl] { get }   // vault.turn [gateRange, directionRange]
    /// `vault.turn` [k, d] → `.turn(gate: "g<k>", direction: d, tick:)`; the four play controls; else nil.
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> ColorVaultsAction?
    public static var qualityTiers: Int { get }       // 4
    /// Clamps to 0 … 3. Not saved, not in the digest.
    public mutating func setQualityTier(_ tier: Int)
}
```

**Controls, in order (14):** `vault.turn`; `play.undo`, `play.redo`, `play.restart`, `play.commit`, `level.open`,
`hint.next`, `watch.start`, `watch.step`, `watch.stop`, `settings.tutorial`, `settings.clues`; `guide.card`,
`guide.step` [0 … 4].

**Codes:** the play's `r03-g16.<reason>`; the session's `.locked`, `.not-whole`, `.watching`, `.no-solution`,
`.watch-end`; the save's `r03-g16.save.<case>`.

## Bytes

Canonical JSON: sorted keys, no whitespace, no trailing LF. A fresh save (244 bytes, model):

```text
{"kept":[],"level":"cv-001","play":{"aided":false,"lastTick":null,"moves":0,"outcome":"open","shifts":[0,0]},
"progress":{"cards":[],"last":null,"schema":1,"solved":[],"tutorialStep":0,"unaided":[]},
"settings":{"clues":"system","tutorial":true}}
```

(one line in the file; broken here for reading). Actions: `{"turn":{"direction":1,"gate":"g1","tick":1}}` and
`{"commit":{"tick":4}}`.

## Layers of a bad kept solution

- `ColorVaultsSave.decode` (strict): refused as `badSolution`.
- `ColorVaultsExperienceCore.restore`: the solution is dropped and counted, the level stays solved. The same holds for a
  solution of an unsolved level, a second one of a level, and one with 0 or more than 64 actions or negative moves.
- An entry whose form is wrong (keys, types, an unknown action) is `damaged` in both readings.
- `ExperienceEngine.restore`: `snapshot.state-mismatch`, because the digest covers the kept list
  (`VC/VisualCoreExperience/ExperienceEngine.swift:367-370`). Unchanged by this gate.

## Printed lines and pin tests

- `PROBE save-digest <state> <sha256>` and `PROBE state-digest <state> <sha256>`, 14 each, names as in data-model.md.
- `PROBE save-size built=<bytes> bound=<bytes> limit=65536` and `PROBE save-time milliseconds=<number>`.
- `PROBE completion solved=100 kept=100 replayed=100`.
- `PROBE persist-still <name> sha256=<sha256>`, four lines, iOS only.

The tests `theSaveDigestPinsAreWellFormed` and `theStateDigestPinsAreWellFormed` fail while a pin is still a
placeholder; run-check row 27 skips them by the end of their names.
