# Contract: Moire Observatory compiler and curriculum (R03-G22-03)

Installed public surface (`d8ea3ce4c`, reconciled 2026-12-26) of the three `MoireObservatoryCore` files. Names follow
Phase Garden's installed curriculum (R03-G21-03 `contracts/curriculum.md`, 70 public declarations) with the
`MoireObservatory` prefix (plan A12). Every public declaration carries `///` with range, cost and determinism. The
gate adds 75 public declarations (146 before, 221 after, 0 undocumented: `documented-decls`); `build` is the compile
check in the repository. Committed declarations cited here were read on 2026-12-26 (plan §Technical Context). At
analyze every signature below was type-checked outside the repository against the committed `VisualCoreMath`,
`VisualCoreSimulation` and `MoireObservatoryCore` sources (Swift 6 mode, no error).

## `MoireObservatoryCurriculum.swift` (agent A)

```swift
/// The ten curriculum ideas (spec §Ideas), in band order; stored as the raw value.
public enum MoireObservatoryIdea: String, Sendable, Codable, CaseIterable {
    case turn, slide, trio, veil, lock, stray, wide, fine, quartet, cluster   // one case per line in source
    /// The 0-based band that introduces the idea (turn, slide 0; trio, veil 1; …; quartet, cluster 4).
    public var band: Int { get }
}

/// One band's draft and acceptance limits (spec §Band shapes, plan A4).
public struct MoireObservatoryBandShape: Sendable, Equatable {
    public let name: String                 // 1 … 32 characters
    public let layers: Int                  // 2 … 4
    public let prelocked: Int               // max(0, layers − 3) … layers − 1 (at most three free layers)
    public let mostLocked: Int              // prelocked … layers − 1
    public let sides: ClosedRange<Int>      // within 4 … 12 (both width and height)
    public let periods: ClosedRange<Int>    // within 3 … 6 (period 2 has no unaliased rotation)
    public let targets: ClosedRange<Int>    // within 1 … 8
    public let mostAllowance: Int           // 0 … 8
    public let mostForbidden: Int           // 0 … 8
    public let moves: ClosedRange<Int>     // within 1 … 40
    public let slack: Int                   // 0 … 10, moves.upperBound + slack ≤ 40
    public let attempts: Int                // 1 … 10,000
    public let ideas: [MoireObservatoryIdea] // the band's two ideas, non-empty; stated data: the idea gate reads
                                             // `MoireObservatoryIdea.band`, never this list
    public init(name: String, layers: Int, prelocked: Int, mostLocked: Int, sides: ClosedRange<Int>,
                periods: ClosedRange<Int>, targets: ClosedRange<Int>, mostAllowance: Int, mostForbidden: Int,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: [MoireObservatoryIdea])
}

/// One authored level: the band, its position (0 or 1), its idea tag, its note and the search index k.
public struct MoireObservatoryRecipe: Sendable, Equatable {
    public let band: Int, position: Int, idea: MoireObservatoryIdea, note: String, search: Int
    public init(band: Int, position: Int, idea: MoireObservatoryIdea, note: String, search: Int)
}

/// The compile input.
public struct MoireObservatoryCurriculumManifest: Sendable, Equatable {
    public static let bandCount: Int          // 5
    public static let perBand: Int            // 20
    public static let authoredPerBand: Int    // 2
    public static let maxNoteLength: Int      // 80
    public static let maxIDLength: Int        // 64
    public static let standard: MoireObservatoryCurriculumManifest   // in +Authored.swift (agent B)
    public let id: String, seed: UInt64, shapes: [MoireObservatoryBandShape], authored: [MoireObservatoryRecipe]
    public init(id: String, seed: UInt64, shapes: [MoireObservatoryBandShape],
                authored: [MoireObservatoryRecipe]) throws(MoireObservatoryCurriculumError)
}

/// One stored level of the catalog.
public struct MoireObservatoryCurriculumEntry: Sendable, Equatable {
    public let index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool
    public let idea: MoireObservatoryIdea?, note: String?
    public let level: MoireObservatoryLevel          // id mo-NNN, the drawn start, budget moves + slack
    public let target: MoireSetting                  // the hidden setting
    public let moves: [MoireDialEdit]                // the witness edits in order
    public let moveCount: Int, solutionCount: Int, work: Int, repairs: Int
    public let contrast: MoireContrast
    public let palette: String, variety: [String: Double]
    // Memberwise and unchecked. The ideas a level uses are not stored:
    // `MoireObservatoryCompiler.ideas(entry.level, witness: entry.moves)` computes them.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: MoireObservatoryLevel, target: MoireSetting, moves: [MoireDialEdit], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: MoireContrast, idea: MoireObservatoryIdea?,
                note: String?, palette: String, variety: [String: Double])
}

/// The 100-level catalog.
public struct MoireObservatoryCurriculum: Sendable, Equatable {
    public static let schema: Int                    // 1
    public static let resourceName: String           // "MoireObservatoryCurriculum"
    public let id: String, seed: UInt64, entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]
    public init(id: String, seed: UInt64, entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int])
    /// `CurriculumText.catalogDigest` over the id and one line per entry: "<fingerprint> <moveCount> <target.line>".
    public var digest: String { get }
    /// `CurriculumDocument.encoded(using: CanonicalJSON.encoder)` (sorted keys, no whitespace, one LF).
    public func encoded() -> Data
    /// The decode order of data-model.md §Decoder (S1 … S13); the first failure throws. A stored target line is read
    /// back only when its setting's `MoireSetting.line` equals it (the committed type has no parser).
    public static func decode(_ data: Data) throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
    /// `resourceBytes()` → `decode`; a missing resource throws `.resource`. No solve; at most 1.0 s (host, debug).
    public static func load() throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
}

/// The typed curriculum error, reason code "r3-g22.curriculum" (spec FR-R03G2203-012).
public enum MoireObservatoryCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)                                  // "id", "shapes", "authored"
    case shape(band: Int, reason: String)                  // the field name; from the compiler also "band", "position"
    // "band", "position", "note", "search"; from the compiler "idea" or the rejection's own reason, such as "strays"
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String { get }                  // "r3-g22.curriculum"
}
extension MoireObservatoryCurriculumError: CurriculumFillFailure {}    // manifest check, band filler and assembly
extension MoireObservatoryCurriculumError: CurriculumStoreFailure {}   // CurriculumDocument.decodeCatalog
```

Internal parts (not public), in the form of Phase Garden's installed curriculum:

```swift
extension MoireObservatoryCurriculumManifest {
    static let keyID: String        // "mo-key"
    static let keyBudget: Int       // MoireObservatoryLevel.maxBudget (40)
    static func shapeProblem(_ shape: MoireObservatoryBandShape) -> String?
    static func recipeProblem(_ recipe: MoireObservatoryRecipe, index: Int) -> String?
}
extension MoireObservatoryCurriculum {
    static func digestLine(_ entry: MoireObservatoryCurriculumEntry) -> String
    /// The bundled bytes: `CurriculumText.resourceData(bundle: .module, name: resourceName)`, nil → `.resource`.
    /// The only use of `Bundle.module`; the tests compare these bytes.
    static func resourceBytes() throws(MoireObservatoryCurriculumError) -> Data
    /// The setting of a stored target line, or nil unless its `MoireSetting.line` equals the text and it is a board.
    static func target(_ line: String, level: MoireObservatoryLevel) -> MoireSetting?
    /// The stored witness for `MoireObservatoryReplay.verify`: no certificate, `contradictsFlag` false and
    /// `changedEntries` the number of dials in which target and start differ. Phase Garden passes the move count here;
    /// that form would accept a padded witness.
    static func witness(_ entry: MoireObservatoryCurriculumEntry) -> MoireWitness
    // move: MoireDialEdit, reason: String (`MoireJudgement.canonicalText`)
    struct StoredContrast: Codable, Sendable, Equatable
    struct StoredEntry: Codable, Sendable   // the keys of catalog-resource.md; idea: String?, level: StoredJSONValue
}
```

`CurriculumManifestCheck.validate` passes a recipe without its index, so the manifest's initializer counts the calls
(Phase Garden's form). `StoredEntry.idea` is text, so an unknown tag is refused after S11, in the order of the spec.

Further internal members as installed: on the manifest `maxNameLength`, `maxFreeLayers`, `sideBounds`, `periodBounds`,
`slackBounds`, `maxAttempts` and, in `+Authored.swift`, `standardID`, `standardSeed`, `standardShapes` and
`standardAuthored`; on the curriculum `idPrefix`, `world(of:)` and `checkPlaces(_:)` (S3 … S5); on `StoredEntry`
`init(_:)`, `levelID` and `entry()` (S6 to the authored tag). The stored contrast is checked against
`MoireObservatorySolver.contrast(_:target:)`, the first breaking edit; it runs no search.

## `MoireObservatoryCurriculum+Authored.swift` (agent B)

`MoireObservatoryCurriculumManifest.standard`: id "moire-observatory", seed 0x0000_2882_fa55_8351, the five shapes of
data-model.md §Band shapes and the ten recipes of data-model.md §Authored (search 20, 19, 0, 6, 4, 7, 263, 0, 6, 7).
`standard` is built once in a `do`/`catch` whose failure is a `preconditionFailure`, behind a test that the manifest
checks pass; no `try!` is used.

## `MoireObservatoryCompiler.swift` (agent C)

```swift
public enum MoireObservatoryCompiler {
    public static let maxRepairs: Int     // 16 (CurriculumRepair maxRounds)
    public static let startTries: Int     // 32 (CurriculumDraw.start tries)
    public static let halfWidth: Int      // 1
    public static let mostVeils: Int      // 2 (the draft's veils: 0 … min(2, mostForbidden))
    public static let workBudget: Int     // MoireObservatorySolver.defaultBudget (40,000)
    /// The rotations of `period` that no other rotation aliases, ascending (3: [0, 4]; 4, 5: [0, 2, 4, 6]; 6: 0 … 7).
    public static func unaliasedRotations(period: Int) -> [Int]
    /// The revealing settings of the free layers, in odometer order (research D2): at most 8 dials per free layer, so
    /// at most 512 products for three free layers. Calls the internal form over `Draft(level)`.
    public static func revealing(_ level: MoireObservatoryLevel) -> [MoireSetting]
    /// The geometry key (research D12): least fingerprint of the eight images.
    public static func geometryKey(_ level: MoireObservatoryLevel) -> String
    /// The ideas a level and its witness use (spec §Ideas).
    public static func ideas(_ level: MoireObservatoryLevel, witness: [MoireDialEdit]) -> Set<MoireObservatoryIdea>
    /// The shared acceptance of a solved candidate (`CurriculumAcceptance.accept`, largest budget 40, replay verify).
    public static func accept(_ level: MoireObservatoryLevel, target: MoireSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<MoireWitness, CurriculumRejection>
    public static func compile(_ manifest: MoireObservatoryCurriculumManifest)
        throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
    public static func compileBand(_ manifest: MoireObservatoryCurriculumManifest,
                                   band: Int) throws(MoireObservatoryCurriculumError)
        -> [MoireObservatoryCurriculumEntry]
    public static func compileSlot(_ manifest: MoireObservatoryCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(MoireObservatoryCurriculumError)
        -> MoireObservatoryCurriculumEntry
}
```

Internal (not public), fixed by the analyze rulings on P1 and P2:

```swift
extension MoireObservatoryCompiler {
    /// A drawn sky: width, height, periods, locked (ascending), hidden (the hidden setting), anchor, targets and
    /// forbidden (row-major), allowance. `init(_ level:)` takes the start setting as `hidden` and the first target as
    /// `anchor`; `revealing` reads only the locked layers' dials of `hidden`.
    struct Draft: Sendable, Equatable
    struct Repaired: Sendable, Equatable      // draft: Draft, rounds: Int
    struct Accepted: Sendable                 // level, slack, witness, repairs, slot, attempt; placed(slot:attempt:)
    static func revealing(_ draft: Draft) -> [MoireSetting]
    static func draft(_ shape: MoireObservatoryBandShape,
                      random: inout SeededRandom) -> Result<Draft, CurriculumRejection>
    static func repair(_ draft: Draft, competitor: [Int], shape: MoireObservatoryBandShape) -> Draft?
    static func repaired(_ draft: Draft, shape: MoireObservatoryBandShape,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection>
    static func started(_ draft: Draft, shape: MoireObservatoryBandShape,
                        random: inout SeededRandom) -> Result<MoireSetting, CurriculumRejection>
    static func precheck(_ level: MoireObservatoryLevel, target: MoireSetting,
                         moves: ClosedRange<Int>) -> CurriculumRejection?
    static func accept(_ level: MoireObservatoryLevel, target: MoireSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<MoireWitness, CurriculumRejection>
    static func finish(_ level: MoireObservatoryLevel, target: MoireSetting, shape: MoireObservatoryBandShape,
                       band: Int, seen: Set<String>) -> Result<MoireWitness, CurriculumRejection>
    static func candidate(_ shape: MoireObservatoryBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection>
    static func checkAuthored(_ recipe: MoireObservatoryRecipe, index: Int,
                              manifest: MoireObservatoryCurriculumManifest,
                              seen: inout Set<String>) throws(MoireObservatoryCurriculumError) -> Accepted
    static func compile(_ manifest: MoireObservatoryCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
    static func compileDetailed(_ manifest: MoireObservatoryCurriculumManifest,
                                band: Int) throws(MoireObservatoryCurriculumError)
        -> (entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int])
    /// A `compileSlot` entry moved to its band-order index (id, world, tier and variety follow the index).
    static func placed(_ entry: MoireObservatoryCurriculumEntry, manifest: MoireObservatoryCurriculumManifest,
                       index: Int) throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculumEntry
    static func seenKeys(of entry: MoireObservatoryCurriculumEntry) -> [String]    // the key, the "mo-key" fingerprint
    static func rebuilt(_ level: MoireObservatoryLevel, id: String, budget: Int) -> MoireObservatoryLevel?
    /// Encodable; fields allowance, forbiddenX, forbiddenY, height, layers, targetX, targetY, width.
    struct KeyImage: Encodable, Equatable, Sendable
    static func keyImage(_ level: MoireObservatoryLevel, under symmetry: GridSymmetry) -> KeyImage
    static func imageDial(_ level: MoireObservatoryLevel, layer: Int,
                          under symmetry: GridSymmetry) -> (rotation: Int, offset: Int)
}
```

Further internal members as installed: the sky mask `MoireSkyMask` (three `UInt64` words), the idea thresholds
`trioLayers`, `wideSide`, `finePeriod`, `quartetLayers` and `clusterTargets`, `authoredSeedBase` (1,000),
`drawn(_:from:random:)`, `combinations(of:choosing:)`, `lightingOffset(rotation:period:point:)`,
`isAliased(_:_:period:)`, `changedDials(_:_:)`, `reject(_:)`, `images(_:of:under:)`, `swapsSides(_:)`,
`keyLevel(_:start:)`, `entry(band:index:accepted:recipe:varieties:)`, `varieties(_:)`, `varietySpec` and helpers of
`Draft`. `checkAuthored` is `@discardableResult`.

- **Start.** No level can hold the hidden setting as its start (`startSolved`), so `started` has no level to judge. The
  `solves` closure of `CurriculumDraw.start` asks whether the drawn vector is one of `revealing(draft)`, which equals
  `physicalJudge` on every setting (research D2). No level with id "mo-probe" exists in shipped code; the tests build
  that carrier.
- **Finish** takes a level, because the copies of SC-R03G2203-003 are levels: pre-check, accept, ideas, duplicate, in
  that order.
- **Reasons.** A candidate is refused with `strays`, `sparse`, `ambiguous`, `outOfBand`, `untaught`, `duplicate`, the
  shared acceptance's `trivial`, `unsolvable`, `undecided`, `uncertified`, `targetFails`, `overBudget`, `noContrast`,
  `unverified`, or `invalidLevel` when a level cannot be built. The last eight and `invalidLevel` are guards: no model
  run meets one. `checkAuthored` throws `recipe(index:reason:)` with that same reason, or "idea".
- **Attempts** of a band are its 18 generated levels plus its rejection counts; no function returns them. The write path
  prints them through `onBand`.
- `compileSlot` refuses a band outside the manifest (`shape(band:reason: "band")`) and a slot outside 2 … 19
  ("position"), as Phase Garden does. `compileBand` has no `seen`: `CurriculumBandAssembly.assemble` starts each band
  from an empty set and `joinBands` compares the bands.

The `accept` form is Phase Garden's (`PhaseGardenCompiler.swift:692`), with Moire's types; it builds a
`CurriculumSolveSummary` and calls `CurriculumAcceptance.accept` (`CurriculumAcceptance.swift:109`).

## Package (lead)

`Packages/ExperiencesRound03/Package.swift`, target `MoireObservatoryCore` (now lines 153 … 157): line 157 holds
`resources: [.copy("Resources/MoireObservatoryCurriculum.json")]` (the form of Phase Garden's line 168). No new
dependency, product or target.

## Tests (agents D … H)

| File | Suites and cases (installed) |
|---|---|
| `MoireObservatoryCompilerTests.swift` | the values of §Fixtures; alias pools; draft order on a fixed seed; veils dark; `revealing` = solver certificate on the carrier (first 50 attempts per band); repair tie order; start via `CurriculumDraw.start`; key invariance under the 8 symmetries and a layer relabeling, on mo-061 and on mo-081 (12 × 10, one lock); mo-061 copies (mirrorColumns, transpose) through `finish` with band 4's shape: band index 3 `duplicate`, band index 2 `untaught` (with band 3's shape `outOfBand`); cx1 (`ambiguous`), cx2, cx3 (`unverified`); manifest and recipe refusals |
| `MoireObservatoryCurriculumTests.swift` | stored = `load()`; `loadTimeIsPrinted` (`PROBE load seconds`, not asserted); `rangeIsUniqueAndProven(range:)` per band; medians 2 … 6; moves non-decreasing; ideas taught; authored tags and notes; world, tier; RECORD digest pin; owns `ProofRange` (5 cases), `modelDigest` and `pinnedDigest` |
| `MoireObservatoryCurriculumPinSetTests.swift` | no pin reads "RECORD"; the digest pin equals `MoireObservatoryCurriculumTests.modelDigest` (`ab7c5836…`), so `pin-set` fails on a differing catalog |
| `MoireObservatoryOracleTests.swift` | `PlainBits` count 1 and depth = moves on all 100; `IndependentSky` equal to `PlainBits` (anchored settings, start, target); full `IndependentSky` on levels ≤ 1,024 settings; `certify` by `OracleRange` (owned here, 22 cases of band-order positions); the 30 tampers, one parameterised case each, whose first failing check is shown by a second walk of the order (`CheckOrder`) |
| `MoireObservatoryProbeTests.swift` | CI mode (100 per band) and full mode (1,000; `VC_PROBE_FULL=1`); `writeCurriculum` (`VC_WRITE_CURRICULUM=1`) |
| `MoireObservatoryRecompileTests.swift` | `rangeRecompilesByteForByte(range:)`, one `RecompileRange` per band (owned here, 5 cases of filler slots; no split needed) |

**Anchored settings** (FR-R03G2203-006): of one level, every combination of the free layers' eight rotations, each with
the one offset that lights the level's first target; locked layers as stored. That is 8^f settings for f free layers,
at most 512 a level and 33,280 over the catalog (40 levels with two free layers, 60 with three). `IndependentSky` judges
each of them, and `PlainBits` must give the same answer.

## Fixtures (values of the lead's model; the Swift values are the evidence)

| Fixture | Data | Expected |
|---|---|---|
| Catalog | standard manifest | `ab7c58365f08c5a5e7cf9b1b94ab810ec2af23122f0ef899641db2e73a6fd26b` |
| First draft, band 1 (slot 2, attempt 0) | level seed `bf8550901cb239e8` | 4 × 4, periods 4, 3; rotations 6, 0; anchor (0, 2); offsets 2, 0; targets (3, 1), (0, 2); no forbidden point; 13 draft draws; accepted, 1 move, 21 draws |
| First draft, band 2 | `0f06e25b6c0a1b33` | `strays` after 11 draws |
| First draft, band 3 | `f17fcad17987f00d` | 8 × 7, periods 4, 4, 4, layer 2 locked; rotations 6, 0, 1; anchor (5, 6); offsets 3, 3, 0; targets (1, 2), (1, 6); forbidden (7, 1); allowance 2; 16 draws; `ambiguous` |
| First draft, band 4 | `3e387615caeaede9` | 12 × 11, periods 6, 3, 4; rotations 0, 0, 6; anchor (7, 9); offsets 5, 2, 2; targets (7, 1), (1, 3), (7, 5), (7, 9); forbidden (11, 6); allowance 1; 18 draft draws; `outOfBand` after 146 draws |
| First draft, band 5 | `b94f95ca8fe7e097` | 11 × 10, periods 5, 3, 5, 4, layer 3 locked; rotations 2, 0, 6, 0; anchor (4, 0); offsets 1, 2, 4, 0; targets (4, 0), (4, 5); forbidden (1, 1), (6, 4); allowance 0; 19 draws; `ambiguous` |
| Probe, 100 attempts, band 1 | seeds `derive(0x2203 ^ 1, k)` | accepted 27; ambiguous 45, strays 28; moves {1: 5, 2: 22} |
| Probe, 100 attempts, band 2 | `^ 2` | accepted 14; ambiguous 69, strays 17; moves {2: 4, 3: 10} |
| Probe, 100 attempts, band 3 | `^ 3` | accepted 12; ambiguous 68, sparse 12, strays 8; moves {4: 12} |
| Probe, 100 attempts, band 4 | `^ 4` | accepted 9; ambiguous 51, outOfBand 10, sparse 21, strays 9; moves {5: 9}; repair rounds {0: 7, 1: 2} |
| Probe, 100 attempts, band 5 | `^ 5` | accepted 3; ambiguous 52, sparse 45; moves {6: 3} |
| Unfillable band | band 1's attempts set to 1 | slot 2 accepted at attempt 0; `exhausted(band: 0, level: 3, rejections: ["strays": 1])` |
| Recipe 0, idea rule | search 3 instead of 20 | accepted candidate using turn and slide: `recipe(index: 0, reason: "idea")` |
| Recipe 0, refused candidate | search 0 instead of 20 | `recipe(index: 0, reason: "strays")` |
| Seed + 1 | seed `0x0000_2882_fa55_8352`, band 1, slot 2, empty seen set | accepted at attempt 1 (attempt 0 `strays`), 1 move, "mo-key" fingerprint `86c144c1404ac43a11ef612c67a3c45f8c4783d395d9bb552fb62a792535de5b`; the standard seed gives `5e06b152cc2ea6fe6360104d929873da9eed7eca686854bcdfd11abbaa84c02f` at attempt 0; recipe 0 is refused `strays`, so a whole compile throws |

Every accepted candidate of the full probe (1,000 attempts) has repair rounds {0: 275}, {0: 164}, {0: 138, 1: 8},
{0: 64, 1: 11}, {0: 36, 1: 2} and locks 0, 0, 1, 0, 1 in bands 1 … 5.
