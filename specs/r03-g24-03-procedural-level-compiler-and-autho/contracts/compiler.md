# Contract: SnowflakeFoundryCore curriculum and compiler (R03-G24-03)

Planned and installed on 2026-12-26; every name below was verified against the installed code. Modelled on Phase
Garden's installed curriculum (R03-G21-03,
`PhaseGardenCurriculum.swift`, `PhaseGardenCompiler.swift`), with Snowflake Foundry's rules and solver (R03-G24-01/02)
and the shared helpers of VisualCoreSimulation. Every declaration carries `///` docs; `check_documented_api.py` must
report 0 undocumented.

## Committed declarations this contract uses (verified by grep on 2026-12-26 at 970312632)

- `SnowflakeFoundryLevel` (`SnowflakeFoundryLevel.swift:164`): `init(version:id:mould:seedQ:seedR:ticks:dials:locked:
  targetQ:targetR:budget:certifiedImpossible:)` (:218), `fingerprint` (:302), `decode(_:)` (:312), `seeds` (:330),
  `target` (:336), `freeDials` (:342), `startRule` (:349); `SnowflakeFoundryError` codes incl. `startSolved` (:64),
  `reasonCode` "r3-g24.<code>" (:81); `SnowflakeFoundryRule` (:94, `line` :105), `SnowflakeFoundryEdit` (:116),
  `SnowflakeFoundryJudgement` (:132, `canonicalText` :144).
- `SnowflakeFoundryMould` (`SnowflakeFoundryMould.swift`): `moves` (:174), `applied` (:190), `physicalJudge` (:165),
  internal `growth` (:363), internal `growthJudgement(_:seeds:ticks:dials:target:)` (:407), internal
  `SnowflakeFoundryLattice(bounds:)` (:527; `cells`, `index`, `neighbours`).
- `SnowflakeFoundryPuzzle(level:)` (`SnowflakeFoundryPuzzle.swift:31`), `moves(in:)` (:40), `apply(_:to:)` (:47).
- `SnowflakeFoundrySolver.solve(_:start:budget:)` (`SnowflakeFoundrySolver.swift:129`), `defaultBudget` 2,000;
  `SnowflakeFoundryWitness` (:53; `target`, `moves`, `solutionCount`, `work`, `contrast`, `certificate`,
  `contradictsFlag`); `SnowflakeFoundryReplay.verify` (`SnowflakeFoundryReplay.swift:68`), `verifyCertificate` (:96).
- VisualCoreSimulation: `SeededRandom`, `SeedDerivation.derive` (`SeedDerivation.swift:31`), `PuzzleWalk.walk`
  (`PuzzleWalk.swift:30`), `CurriculumRepair.repaired` (`CurriculumRepair.swift:41`), `CurriculumProbe` (:9),
  `CurriculumDraw.competitor` (`CurriculumDraw.swift:73`), `CurriculumAcceptance.accept` (`CurriculumAcceptance.swift`
  extension; `verdict` :66), `CurriculumBandAssembly.assemble` (:53) and `joinBands` (:95),
  `CurriculumBandFiller.fillOne` (:156), `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28),
  `CurriculumText.isSlug` (:18), `catalogDigest` (:72), `levelID` (:95), `CurriculumDocument` (:24),
  `CurriculumDocument.decodeCatalog` (`CurriculumStore.swift:37`), `CanonicalJSON.leastFingerprint`
  (`CanonicalJSON.swift:51`), `LevelVarietyPlanner.planCurriculum` (`LevelVariety.swift:215`),
  `PuzzleValidator.certify` (`PuzzleValidator.swift:26`).
- VisualCoreMath: `HexCell` (`rotated(by:)` :59), `RingTurns.wrapped(_:count:)`, and `HexSymmetry` (contract
  `hex-symmetry.md`; Branch A installs it, Branch B finds it installed).

## Public declarations

69 new lines, 136 → 205 by `check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry`: counted at
analyze on a stub of this contract that compiled against the shared helpers. `documented-decls` reads the final count.

```swift
public enum SnowflakeFoundryIdea: String, Sendable, Codable, CaseIterable {
    case lock, freeze, twin, thaw, facet, crowd, long, trio, wide, hexad   // one case per line in source
}
public struct SnowflakeFoundryBandShape: Sendable, Equatable {
    public init(name: String, bounds: ClosedRange<Int>, regular: Bool, seeds: ClosedRange<Int>,
                ticks: ClosedRange<Int>, growth: Int, prelocked: [Int], mostLocked: Int, walk: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: [SnowflakeFoundryIdea])
    public let name: String; public let bounds: ClosedRange<Int>; public let regular: Bool
    public let seeds: ClosedRange<Int>; public let ticks: ClosedRange<Int>; public let growth: Int
    public let prelocked: [Int]; public let mostLocked: Int; public let walk: ClosedRange<Int>
    public let moves: ClosedRange<Int>; public let slack: Int; public let attempts: Int
    public let ideas: [SnowflakeFoundryIdea]
}
public struct SnowflakeFoundryRecipe: Sendable, Equatable {
    public init(band: Int, position: Int, idea: SnowflakeFoundryIdea, note: String, search: Int)
    public let band: Int; public let position: Int; public let idea: SnowflakeFoundryIdea
    public let note: String; public let search: Int
}
public enum SnowflakeFoundryCurriculumError: ReasonCodedError, Sendable, Equatable, CurriculumFillFailure,
                                             CurriculumStoreFailure {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String          // "r3-g24.curriculum"
}
public struct SnowflakeFoundryCurriculumManifest: Sendable, Equatable {
    public static let perBand: Int          // 20
    public static let authoredPerBand: Int  // 2
    public static let bandCount: Int        // 5
    public static let maxNoteLength: Int    // 80
    public static let maxIDLength: Int      // 64
    public static let maxRepairs: Int       // 5
    public static let keyID: String         // "sf-key"
    public static let walkID: String        // "sf-walk"
    public init(id: String, seed: UInt64, shapes: [SnowflakeFoundryBandShape],
                authored: [SnowflakeFoundryRecipe]) throws(SnowflakeFoundryCurriculumError)
    public let id: String; public let seed: UInt64
    public let shapes: [SnowflakeFoundryBandShape]; public let authored: [SnowflakeFoundryRecipe]
    public static let standard: SnowflakeFoundryCurriculumManifest   // "snowflake-foundry", 0x0000_9189_efbd_1b22
}
public struct SnowflakeFoundryCurriculumEntry: Sendable, Equatable {
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                idea: SnowflakeFoundryIdea?, note: String?, level: SnowflakeFoundryLevel,
                target: SnowflakeFoundryRule, moves: [SnowflakeFoundryEdit], ideas: Set<SnowflakeFoundryIdea>,
                contrast: SnowflakeFoundryContrast, repairs: Int, solutionCount: Int, work: Int, palette: String,
                variety: [String: Double])
    // one `public let` per parameter; `moveCount` is `moves.count` (public var)
}
public struct SnowflakeFoundryCurriculum: Sendable, Equatable {
    public static let schema: Int           // 1
    public static let resourceName: String  // "SnowflakeFoundryCurriculum"
    public init(id: String, seed: UInt64, entries: [SnowflakeFoundryCurriculumEntry], rejections: [String: Int])
    public let id: String; public let seed: UInt64
    public let entries: [SnowflakeFoundryCurriculumEntry]; public let rejections: [String: Int]
    public var digest: String
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculum
    public static func load() throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculum
}
public enum SnowflakeFoundryCompiler {
    public static func compile(_ manifest: SnowflakeFoundryCurriculumManifest)
        throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculum
    public static func compileBand(_ manifest: SnowflakeFoundryCurriculumManifest, band: Int)
        throws(SnowflakeFoundryCurriculumError)
        -> (entries: [SnowflakeFoundryCurriculumEntry], rejections: [String: Int])
    public static func compileSlot(_ manifest: SnowflakeFoundryCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(SnowflakeFoundryCurriculumError)
        -> SnowflakeFoundryCurriculumEntry
    public static func accept(_ level: SnowflakeFoundryLevel, target: SnowflakeFoundryRule, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SnowflakeFoundryWitness, CurriculumRejection>
    public static func geometryKey(_ level: SnowflakeFoundryLevel) -> String
    public static func ideas(_ level: SnowflakeFoundryLevel,
                             witness: SnowflakeFoundryWitness) -> Set<SnowflakeFoundryIdea>
}
```

The prefix `SnowflakeFoundry` on every type keeps the names apart from the other games (R03-G21-03 analyze A3).
`SnowflakeFoundryContrast` is the committed solver type; `public let target: SnowflakeFoundryRule` and similar lines
that already exist among the 136 are not counted again (the tool keeps a set).

## Standard manifest (`SnowflakeFoundryCurriculumManifest.standard`, shapes and recipes, in `+Authored`; agent C)

Shapes exactly as spec §Band shapes (no narrowing; research D6): name, bounds, regular, seeds, ticks, growth, prelocked,
mostLocked, walk, moves, slack, attempts, ideas:

| Band | Name | Bounds | Regular | Seeds | Ticks | Growth | Prelocked | Most | Walk | Moves | Slack | Attempts | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | first-frost | 2…3 | true | 1…1 | 1…3 | 3 | [3, 4, 5] | 5 | 1…2 | 1…2 | 4 | 2,000 | lock, freeze |
| 1 | twin-seeds | 2…4 | true | 1…2 | 2…4 | 4 | [3, 4, 5] | 4 | 2…3 | 2…3 | 4 | 2,000 | twin, thaw |
| 2 | facet-walls | 2…4 | false | 1…2 | 3…5 | 5 | [5] | 3 | 3…4 | 3…4 | 3 | 4,000 | facet, crowd |
| 3 | long-growth | 3…4 | false | 1…3 | 4…7 | 6 | [5] | 2 | 4…5 | 4…5 | 3 | 6,000 | long, trio |
| 4 | full-dendrite | 3…6 | false | 1…3 | 4…8 | 8 | [] | 1 | 5…6 | 5…6 | 2 | 10,000 | wide, hexad |

Authored recipes (index = 2 · band + position; search from the model, research D6; notes ≤ 80 characters, each true
of its level; sf-042's note replaced, open point O1):

| Index | Id | Band | Pos | Idea | Search | Note |
|---|---|---|---|---|---|---|
| 0 | sf-001 | 0 | 0 | lock | 7 | A locked dial cannot change: turn a free one to inert. |
| 1 | sf-002 | 0 | 1 | freeze | 0 | Set a dial to freeze so frost spreads where that many neighbours touch. |
| 2 | sf-021 | 1 | 0 | twin | 67 | Two seeds now: their frost meets and counts more neighbours. |
| 3 | sf-022 | 1 | 1 | thaw | 9 | A thaw dial melts grown ice back; seeds never melt. |
| 4 | sf-041 | 2 | 0 | facet | 28 | The mould is uneven: its walls stop the frost on some sides first. |
| 5 | sf-042 | 2 | 1 | crowd | 8 | The four-neighbour dial is free now: crowded cells can freeze or thaw. |
| 6 | sf-061 | 3 | 0 | long | 39 | Six ticks or more: early choices echo through a longer growth. |
| 7 | sf-062 | 3 | 1 | trio | 31 | Three seeds grow at once; find the one rule all three obey. |
| 8 | sf-081 | 4 | 0 | wide | 36 | A wide mould gives long arms room to branch. |
| 9 | sf-082 | 4 | 1 | hexad | 12 | The sixth dial is free: a cell ringed by ice can freeze or thaw. |

## Manifest checks (in order; the first bad value throws)

Id a slug of 1 … 64 characters (`manifest("id")`); `CurriculumManifestCheck` with 5 bands and 2 recipes per band
(`manifest("shapes")`, `manifest("authored")`); per shape (`shape(band:reason:)`, reason the field name): name 1 … 32
characters; bounds within 1 … 6; seeds within 1 … 3; ticks within 1 … 8; growth 0 … 126; prelocked sorted, distinct,
within 0 … 5, at most 5; mostLocked within prelocked.count … 5; walk within 1 … 12; moves within 1 … 6; slack 0 … 10;
attempts 1 … 10,000; ideas non-empty. Per recipe (`recipe(index:reason:)`): band = index / 2, position = index mod 2,
note 1 … 80 characters, search 0 … 9,999. The compiler's authored check refuses `recipe(index:reason:)` with the
candidate's rejection reason, or with "idea" when the level does not use the recipe's idea or, at position 0, uses the
idea of the band's position-1 recipe. Moves end at 6 and slack at 10, so every budget is at most 16 and needs no check
against the level's 40.

**Refusals outside the manifest.** `compileBand` and `compileSlot` with a band outside 0 … 4 throw
`shape(band:reason: "band")`; `compileSlot` with a slot outside 2 … 19 and `placed` with an index outside the entry's
band throw `shape(band:reason: "position")`; `authoredEntry` with an index outside the recipes throws
`recipe(index:reason: "band")`. Each has a test. `placed` also throws `manifest("variety")` without a variety record and
`recipe(index:reason: "invalidLevel")` for a refused level, and `entry` throws "invalidLevel" or "noContrast"; the
standard manifest reaches none of these three.

## Internal surface (module-internal; tests use `@testable import SnowflakeFoundryCore`)

```swift
struct SnowflakeFoundryDraft: Sendable, Equatable {        // research D3 steps 1 … 6
    let bounds: [Int]; let seeds: [HexCell]; let ticks: Int; let hidden: [Int]; let target: [HexCell]
}
extension SnowflakeFoundryCompiler {
    struct Repaired: Sendable, Equatable { let locked: [Int]; let rounds: Int }
    struct Accepted: Sendable {                      // one accepted level before the band is ordered
        let level: SnowflakeFoundryLevel             // the "sf-key" level (budget 40, walked start)
        let slack: Int; let witness: SnowflakeFoundryWitness; let ideas: Set<SnowflakeFoundryIdea>
        let repairs: Int; let slot: Int; let attempt: Int
        func placed(slot: Int, attempt: Int) -> Accepted
    }
    static func draft(_ shape: SnowflakeFoundryBandShape, random: inout SeededRandom)
        -> Result<SnowflakeFoundryDraft, CurriculumRejection>                       // "mould", "bare"
    static func solvingRules(_ draft: SnowflakeFoundryDraft, locked: [Int]) -> [[Int]]   // odometer order
    static func repaired(_ draft: SnowflakeFoundryDraft, shape: SnowflakeFoundryBandShape)
        -> Result<Repaired, CurriculumRejection>                                    // CurriculumRepair; "ambiguous"
    static func walkLevel(_ draft: SnowflakeFoundryDraft, locked: [Int]) -> SnowflakeFoundryLevel?   // "sf-walk"
    static func started(_ draft: SnowflakeFoundryDraft, locked: [Int], shape: SnowflakeFoundryBandShape,
                        random: inout SeededRandom) -> Result<SnowflakeFoundryRule, CurriculumRejection> // "walk"
    static func keyLevel(_ draft: SnowflakeFoundryDraft, locked: [Int], start: SnowflakeFoundryRule)
        -> Result<SnowflakeFoundryLevel, CurriculumRejection>                       // "sf-key"; "invalidLevel"
    static func finish(_ level: SnowflakeFoundryLevel, target: SnowflakeFoundryRule,
                       shape: SnowflakeFoundryBandShape, band: Int, seen: Set<String>)
        -> Result<SnowflakeFoundryWitness, CurriculumRejection>   // outOfBand, acceptance, untaught, duplicate
    static func candidate(_ shape: SnowflakeFoundryBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection>
    static func introduction(of idea: SnowflakeFoundryIdea) -> Int                  // the band index that introduces it
    static func keyImages(_ level: SnowflakeFoundryLevel) -> [SnowflakeFoundryKeyImage]   // 12, canonical translation
    static func seenKeys(of level: SnowflakeFoundryLevel) -> (key: String, fingerprint: String)
    @discardableResult
    static func checkAuthored(_ recipe: SnowflakeFoundryRecipe, index: Int,
                              manifest: SnowflakeFoundryCurriculumManifest,
                              seen: inout Set<String>) throws(SnowflakeFoundryCurriculumError) -> Accepted
    static func authoredEntry(_ manifest: SnowflakeFoundryCurriculumManifest, index: Int, seen: Set<String>)
        throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculumEntry      // recipe `index` at its search
    static func entry(_ manifest: SnowflakeFoundryCurriculumManifest, index: Int, accepted: Accepted,
                      recipe: SnowflakeFoundryRecipe?) throws(SnowflakeFoundryCurriculumError)
        -> SnowflakeFoundryCurriculumEntry
    static func rebuilt(_ level: SnowflakeFoundryLevel, id: String, budget: Int) -> SnowflakeFoundryLevel?
    static func placed(_ entry: SnowflakeFoundryCurriculumEntry, manifest: SnowflakeFoundryCurriculumManifest,
                       index: Int) throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculumEntry
}
extension SnowflakeFoundryCurriculum {
    static func resourceBytes() throws(SnowflakeFoundryCurriculumError) -> Data      // the bundled bytes; `resource`
    static func hasDistinctKeys(_ entries: [SnowflakeFoundryCurriculumEntry]) -> Bool    // step S14
}
struct SnowflakeFoundryKeyImage: Encodable, Equatable, Sendable {
    let bounds: [Int]; let seeds: [HexCell]; let ticks: Int; let target: [HexCell]; let locked: [[Int]]
}
```

`solvingRules` calls `SnowflakeFoundryMould.growthJudgement` with a `SnowflakeFoundryLattice` built once per draft
(level-free; research D2). `repaired` forwards to `CurriculumRepair.repaired(maxRounds: maxRepairs)`, which returns
only the recipe, so the repair closure counts the rounds for `Repaired`: the probe filters the draft's solving rules
(counted once with the prelocked dials) by the current locks and answers `.settled` at one or
`.ambiguous(goal:solutions:)` with the values of the dials free after the prelocks, ascending; the repair returns nil
at `mostLocked`, else the locks plus the dial of research D3 step 7. `compileSlot` finalizes its entry at the filler
index 20 · band + slot (id, world, tier and variety of that index), because the final index depends on the sort of the
whole band; `placed` gives it the index of the stored catalog (as Phase Garden's compiler does). `keyLevel` builds the
"sf-key" level (id `keyID`, start, locks, target, budget 40) and `finish` runs the later stages on it, so `candidate`
keeps the model's order: draft, repair, walk, `invalidLevel`, `outOfBand`, acceptance, `untaught`, `duplicate`. The
candidate's value is an `Accepted` with slot and attempt 0, its `order` the move count and its `fingerprint` the
"sf-key" level's.

How the shared helpers are called (as in Phase Garden's compiler; checked at analyze by the compiled stub):

- `compileBand` passes `CurriculumBandAssembly.assemble` two closures of value type `Accepted`: the check calls
  `checkAuthored` with the helper's `inout` seen set, and the candidate closure counts the attempts of its slot and
  stamps an accepted value with `placed(slot:attempt:)`, since the helper returns only values and rejections.
- `checkAuthored` runs `candidate` at the recipe's search seed, applies the "idea" rule, inserts key and fingerprint
  into `seen` and returns the value with slot = position and attempt = search. `authoredEntry` calls it on its own copy
  of `seen` and builds the entry at index 20 · band + position.
- `compileSlot` uses `CurriculumBandFiller.fillOne`, whose result names the attempt. `joinBands` compares one key per
  entry: the geometry key is enough, because levels with one "sf-key" fingerprint also share their key.
- `introduction(of:)` gives lock and freeze 0, twin and thaw 1, facet and crowd 2, long and trio 3, wide and hexad 4.
  `CurriculumIdeas.isTaught` reads it, not the shapes' `ideas`, which are the band's label; a test holds the two equal
  for the standard manifest.
- `decode` calls `hasDistinctKeys`, so the load fallback of `catalog-resource.md` moves one call and no code.

## Tests (one agent per file; Swift Testing; plain loops and explicit types; no wall-clock assert)

"Band 1 … 5" counts from 1 as the spec does; "band index 0 … 4" and the ranges `ProofRange` and `RecompileRange` count
from 0 as the code does.

- `SnowflakeFoundryCompilerTests.swift` (agent E): draw order on hand-built `SeededRandom` states (the first drafts of
  research D3, `PROBE compiler-first-draft`); every draw taken for a one-value range; the counter equals a plain
  enumeration through `SnowflakeFoundryMould.physicalJudge` on carrier levels for 200 seeded non-`bare` drafts in
  seven cases (45 each in bands 1 … 3, 23 and 22 in band 4, 20 in band 5 as two cases of ten). The carrier has no lock
  and start `000000`, which
  grows nothing and so never solves: no draft is skipped. `physicalJudge` builds a lattice per call, which costs about
  as much as 9 … 11 ticks of growth (analyze, research D8), so band 5's 14,580 calls take about 8 s serial, 4 s per
  case; a case above 10 s serial is halved by draft range; the repair's choice and tie rule; the walk carrier is valid
  for every non-`bare` draft; the stage order (`invalidLevel` through `keyLevel`; `outOfBand`, `ambiguous`, `untaught`
  and `duplicate` through `finish`; `unsolvable` and `unverified` through `accept`; one case each; `mould` through a
  hand-built shape with bounds 1 … 6, since no standard shape reaches it; the other acceptance reasons and their order
  are tested in VisualCore's `CurriculumAcceptance` suite); the key over the 12 canonical images (every one of
  fx-small's 156 symmetric and translated copies, built in the test, keeps the key; one changed target cell, tick or
  locked value changes it); ideas on the fixtures; the three counterexamples of the spec (research D7) including two
  copies of `sf-061` (`duplicate` in band 4, `untaught` in band 3) and both flagged cases (`unsolvable`,
  `unverified`).
- `SnowflakeFoundryCurriculumTests.swift` (agent F): manifest checks (at least 6 invalid manifests or recipes, one per
  reason class); an unfillable band (attempts 1 on band index 4) makes `compile` throw `exhausted(band: 4, level: 82,
  rejections: ["bare": 1])` (model: that slot's first attempt is `bare`) and no partial catalog; 100 entries, ids,
  bands, authored order, tags and notes ≤ 80; ideas taught; generated moves non-decreasing, medians 1 … 5; the proofs
  per `ProofRange` (solve, `verifyCertificate` = 1, `verify`); the digest under the RECORD rule; `load()` re-encodes
  to the stored bytes (the comparison with a fresh compile is the recompile ranges', since a whole compile takes about
  33 s serial); the stored rejections total the sum of the generated entries' `attempt` (model: 1,082 = ambiguous 116
  + bare 751 + invalidLevel 4 + outOfBand 189 + untaught 22), as no recompile range returns them; the 28 tampers of
  `catalog-resource.md`, one parameterized case per tamper. `SnowflakeFoundryCurriculumPinSetTests.swift` (agent F):
  fails while any pin reads "RECORD"; runs last.
- `SnowflakeFoundryOracleTests.swift` (agent G): per `ProofRange` (band indices 0 … 3 whole, 4 in five ranges:
  0 … 4, 5 … 9, 10 … 14, 15 … 16, 17 … 19):
  `plainCount` = 1, `breadthFirst` depth = moves, `PuzzleValidator.certify` with depth = moves (one solved state,
  shortest = moves), explored ≤ 729 (the budget of `breadthFirst`); prints `PROBE oracle-seconds` and `PROBE
  oracle-explored-max` beside the model's (687 for band 5).
- `SnowflakeFoundryCurriculumProbeTests.swift` (agent H): CI-mode and full-mode probe (research D9; full mode in the
  13 attempt ranges of its table, one case per range, each against its own model row), the write path
  `writeCurriculum` (returns at once without `VC_WRITE_CURRICULUM=1`), `compileSecondsRelease` (prints only; its body
  compiles only outside `#if DEBUG`, so a debug host, simulator or CI run never compiles the whole catalog), and
  `loadSeconds` (one timed `load()`, prints `PROBE load-seconds`, asserts only that it succeeds; it returns at once
  under `VC_PROBE_FULL=1`, because `probe-full` runs on the `{}` bootstrap, where `load()` throws).
- `SnowflakeFoundryRecompileTests.swift` (agent I; the range table is the lead's): nine `RecompileRange` cases
  (band indices 0 … 3 one each; 4 {a0, a1, 2 … 7}, {8 … 11}, {12 … 14}, {15 … 17}, {18 … 19}), each recompiling its
  slots through `compileSlot` (authored a0, a1 through `authoredEntry`) with the stored seen set (the authored entries
  and the entries of lower `slot`), moving the result with `placed` to the stored entry's index and comparing canonical
  entry bytes; prints `PROBE recompile`. Two more tests: `compileBandReturnsTheStoredBand` and
  `placesOutsideTheCatalogAreRefused`.

## Package (`Packages/ExperiencesRound03/Package.swift`, lead)

`SnowflakeFoundryCore` gains `resources: [.copy("Resources/SnowflakeFoundryCurriculum.json")]`, as every other
round-three curriculum has it (`Package.swift:160`; the target has none today, `Package.swift:126-129`); added in the
working tree with a `{}` bootstrap resource before the first build (SwiftPM generates `Bundle.module` only for a
target with resources), committed with the curriculum. No XcodeGen change: no app target links `SnowflakeFoundryCore`
before X-R03-G24.
