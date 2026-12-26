# Contract: PhaseGardenCore curriculum and compiler (R03-G21-03)

Files: `PhaseGarden/Core/PhaseGardenCurriculum.swift` (agent B), `PhaseGardenCurriculum+Authored.swift` (agent C),
`PhaseGardenCompiler.swift` (agent D), all under `Packages/ExperiencesRound03/`. The signatures below compiled at
plan with stub bodies in a scratch copy (`swift build --build-tests`, exit 0, 0 warnings; research §Contract
compile) and are installed as written (curriculum commit 2e2c62bfb, 2026-12-26; reconciled at T-050 from the
installed files): `documented-decls` "public declarations: 212; undocumented: 0", `documented-api` PASS,
`type-check-scan` with no long-expression warning naming a Phase Garden file. Every public declaration carries `///`
docs naming range, determinism and cost; every file header names the feature, its task and FR ids and this contract.

## The 70 public declarations (as `check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden` prints
them; 142 → 212, measured: `documented-decls-before` 142, `documented-decls` 212, every line below among the 212)

```text
public enum PhaseGardenCompiler
public enum PhaseGardenCurriculumError: ReasonCodedError, Sendable, Equatable
public enum PhaseGardenIdea: String, Sendable, Codable, CaseIterable
public func encoded() -> Data
public static func accept(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>,
public static func compile(_ manifest: PhaseGardenCurriculumManifest)
public static func compileBand(_ manifest: PhaseGardenCurriculumManifest,
public static func compileSlot(_ manifest: PhaseGardenCurriculumManifest, band: Int, slot: Int,
public static func decode(_ data: Data) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum
public static func geometryKey(_ level: PhaseGardenLevel) -> String
public static func ideas(_ level: PhaseGardenLevel, witness: BloomWitness) -> Set<PhaseGardenIdea>
public static func load() throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum
public init(band: Int, position: Int, idea: PhaseGardenIdea, note: String, search: Int)
public init(id: String, seed: UInt64, entries: [PhaseGardenCurriculumEntry], rejections: [String: Int])
public init(id: String, seed: UInt64, shapes: [PhaseGardenBandShape],
public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
public init(name: String, flowers: Int, loop: Int, periods: ClosedRange<Int>, mostStamina: Int,
public let attempt: Int
public let attempts: Int
public let authored: Bool
public let authored: [PhaseGardenRecipe]
public let band: Int
public let cap: Int
public let contrast: BloomContrast
public let entries: [PhaseGardenCurriculumEntry]
public let flowers: Int
public let hold: ClosedRange<Int>
public let idea: PhaseGardenIdea
public let idea: PhaseGardenIdea?
public let ideas: Set<PhaseGardenIdea>
public let index: Int
public let links: ClosedRange<Int>
public let mostLocked: Int
public let mostStamina: Int
public let moveCount: Int
public let moves: ClosedRange<Int>
public let name: String
public let note: String
public let note: String?
public let palette: String
public let periods: ClosedRange<Int>
public let position: Int
public let prelocked: ClosedRange<Int>
public let rejections: [String: Int]
public let repairs: Int
public let search: Int
public let seed: UInt64
public let shapes: [PhaseGardenBandShape]
public let slack: Int
public let sync: ClosedRange<Int>
public let tier: Int
public let variety: [String: Double]
public let walk: ClosedRange<Int>
public let world: Int
public static let authoredPerBand: Int
public static let bandCount: Int
public static let maxIDLength: Int
public static let maxNoteLength: Int
public static let maxRepairs: Int
public static let perBand: Int
public static let resourceName: String
public static let schema: Int
public static let standard: PhaseGardenCurriculumManifest
public static let workBudget: Int
public struct PhaseGardenBandShape: Sendable, Equatable
public struct PhaseGardenCurriculum: Sendable, Equatable
public struct PhaseGardenCurriculumEntry: Sendable, Equatable
public struct PhaseGardenCurriculumManifest: Sendable, Equatable
public struct PhaseGardenRecipe: Sendable, Equatable
public var digest: String
```

Multi-line declarations print their first line only (the tool's form). The count is of distinct normalized lines
(the tool keeps a set): a member whose line already exists among the 142 (for example `public let target: GustLoop`
of `BloomWitness`) is not counted again (analyze A22). The `PhaseGarden` prefix of the five curriculum types
(analyze A3, tasks O1) changes 19 of the 70 lines and no count: none of the prefixed names occurs among the 142.
Full forms:

```swift
public enum PhaseGardenIdea: String, Sendable, Codable, CaseIterable {
    case gust, lock, trio, stamina, pollen, cascade, hold, endurance, octave, swarm   // one case per line in source
}
public struct PhaseGardenBandShape: Sendable, Equatable {
    public init(name: String, flowers: Int, loop: Int, periods: ClosedRange<Int>, mostStamina: Int,
                links: ClosedRange<Int>, hold: ClosedRange<Int>, sync: ClosedRange<Int>, cap: Int,
                prelocked: ClosedRange<Int>, mostLocked: Int, walk: ClosedRange<Int>, moves: ClosedRange<Int>,
                slack: Int, attempts: Int, ideas: Set<PhaseGardenIdea>)
}
public struct PhaseGardenRecipe: Sendable, Equatable {
    public init(band: Int, position: Int, idea: PhaseGardenIdea, note: String, search: Int)
}
public enum PhaseGardenCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)                                   // "id", "shapes", "authored"
    case shape(band: Int, reason: String)                   // the first bad field
    case recipe(index: Int, reason: String)                 // the first bad field or check
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String { "r3-g21.curriculum" }
}
extension PhaseGardenCurriculumError: CurriculumFillFailure {}
extension PhaseGardenCurriculumError: CurriculumStoreFailure {}
public struct PhaseGardenCurriculumManifest: Sendable, Equatable {
    public init(id: String, seed: UInt64, shapes: [PhaseGardenBandShape],
                authored: [PhaseGardenRecipe]) throws(PhaseGardenCurriculumError)
}
public struct PhaseGardenCurriculumEntry: Sendable, Equatable {
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: PhaseGardenLevel, target: GustLoop, moves: [GustEdit], moveCount: Int, solutionCount: Int,
                work: Int, repairs: Int, contrast: BloomContrast, idea: PhaseGardenIdea?, note: String?,
                palette: String, variety: [String: Double])
    // slot: the generation position (0 or 1 authored, the filler position 2 … 19 generated; analyze A1);
    // attempt: the accepted attempt, or an authored recipe's search index k (analyze A17)
}
public struct PhaseGardenCurriculum: Sendable, Equatable {
    public init(id: String, seed: UInt64, entries: [PhaseGardenCurriculumEntry], rejections: [String: Int])
    public var digest: String                               // CurriculumText.catalogDigest over the digest lines
    public func encoded() -> Data                           // CurriculumDocument, CanonicalJSON, one trailing LF
    public static func decode(_ data: Data) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum
    public static func load() throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum
}
public enum PhaseGardenCompiler {
    public static let workBudget: Int                       // PhaseGardenSolver.defaultBudget, 500,000
    public static let maxRepairs: Int                       // 8
    public static func accept(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>,
                              slack: Int) -> Result<BloomWitness, CurriculumRejection>
    public static func geometryKey(_ level: PhaseGardenLevel) -> String
    public static func ideas(_ level: PhaseGardenLevel, witness: BloomWitness) -> Set<PhaseGardenIdea>
    public static func compile(_ manifest: PhaseGardenCurriculumManifest)
        throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum
    public static func compileBand(_ manifest: PhaseGardenCurriculumManifest,
                                   band: Int) throws(PhaseGardenCurriculumError) -> [PhaseGardenCurriculumEntry]
    public static func compileSlot(_ manifest: PhaseGardenCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry
}
```

Manifest checks, in order (as installed, `PhaseGardenCurriculum.swift` header): the id a lowercase slug of 1 … 64
characters (`manifest("id")`), then `CurriculumManifestCheck` (5 shapes `manifest("shapes")`, 10 recipes
`manifest("authored")`), then each shape (`shapeProblem`: name 1 … 32 characters, flowers 2 … 3, loop 2 … 8, periods
within 3 … 12, most stamina 0 … 6, links within 0 … 12 and at most n · (n − 1), hold within 0 … 6, sync within
loop … 120, cap 1 … 120, pre-locks within 0 … loop − 1, most locks within the pre-locks' upper bound … loop − 1, walk
within 1 … 40, moves within 1 … 40, slack 0 … 10, attempts 1 … 10,000, ideas non-empty), then each recipe
(`recipeProblem(_:index:)`: band 0 … 4 and equal to index / 2, position 0 … 1 and equal to index mod 2, note 1 … 80
characters, search 0 … 9,999). The first bad value is named (the field name as the reason).

## Internal surface (module-internal; used by tests through `@testable import PhaseGardenCore`)

As installed (T-050). Names marked † are not used by any test; everything else is used by at least one of the six
new test files.

```swift
extension PhaseGardenCurriculumManifest {
    static let keyID: String                                // "pg-key"
    static let keyBudget: Int                               // PhaseGardenLevel.maxBudget, 40
    static let maxNameLength: Int                           // 32
    static let attemptBounds: ClosedRange<Int>              // 1 ... 10_000
    static let flowerBounds, loopBounds, periodBounds, staminaBounds, linkBounds, holdBounds, tickBounds,
               editBounds, slackBounds, searchBounds: ClosedRange<Int>   // † 2...3, 2...8, 3...12, 0...6, 0...12,
                                                            // 0...6, 1...120, 1...40, 0...10, 0...9_999
    fileprivate static let standardID: String               // † "phase-garden" (also read by decode, same file)
    static let standardSeed: UInt64                         // 0x0000_d30d_11b5_683c
    private static let standardIdeas: [Set<PhaseGardenIdea>]   // † the ideas taught through each band
    static let standardShapes: [PhaseGardenBandShape]
    static let standardAuthored: [PhaseGardenRecipe]             // +Authored.swift
    static func shapeProblem(_ shape: PhaseGardenBandShape) -> String?
    static func recipeProblem(_ recipe: PhaseGardenRecipe) -> String?   // at its own index 2 · band + position
    static func recipeProblem(_ recipe: PhaseGardenRecipe, index: Int) -> String?   // † used by the initializer
}
extension PhaseGardenCurriculum {
    static let idPrefix: String                             // "pg"
    static func world(of index: Int) -> Int                 // index / 10 + 1
    static func band(of index: Int) -> Int                  // index / 20
    static func isAuthored(_ index: Int) -> Bool            // index mod 20 < 2
    static func digestLine(_ entry: PhaseGardenCurriculumEntry) -> String
    static func witness(_ entry: PhaseGardenCurriculumEntry) -> BloomWitness
    static func resourceBytes() throws(PhaseGardenCurriculumError) -> Data
    static func checkPositions(_ entries: [PhaseGardenCurriculumEntry]) throws(PhaseGardenCurriculumError)   // †
    struct Place { let index: Int; let band: Int; let id: String? }   // † one stored place (S3 … S5)
    static func checkPlaces(_ places: [Place]) throws(PhaseGardenCurriculumError)   // † S3 … S5
    static func storedID(_ level: StoredJSONValue) -> String?          // † the stored level's id, before decode
    static func target(_ line: String, level: PhaseGardenLevel) -> GustLoop?        // † S8
    static func contrast(move: GustEdit, reason: String, target: GustLoop,
                         level: PhaseGardenLevel) -> BloomContrast?                 // † the stored contrast
    struct StoredEdit, StoredContrast, StoredEntry          // † Codable rows; StoredEntry.entry() runs S6 … S11
}
extension PhaseGardenCompiler {
    typealias Manifest = PhaseGardenCurriculumManifest      // †
    static let trioFlowers, holdTicks, enduranceStamina, octaveLoop, swarmLinks: Int   // 3, 2, 2, 8, 3
    static let walkID: String                               // "pg-walk"
    static let authoredSeedBase: UInt64                     // 1_000
    static let probeSeedBase: UInt64                        // 0x2103 (seed derive(0x2103 ^ (band + 1), k))
    struct GardenSketch, BloomFacts, GardenDraft, EarliestSync, Settled, Repaired, KeyImage, Accepted
    // GardenSketch.with(phases:stamina:) (†) copies a sketch with new phases or stamina; KeyImage is Encodable;
    // Accepted is Sendable only, with placed(slot:attempt:) (†) giving its copy at a generation slot and attempt
    static func sketch(of level: PhaseGardenLevel) -> GardenSketch                  // † a level's fields as a sketch
    static func judge(_ sketch: GardenSketch, values: [Int], horizon: Int) -> BloomJudgement
    static func facts(_ sketch: GardenSketch, values: [Int], horizon: Int) -> BloomFacts
    static func run(_ sketch: GardenSketch, values: [Int],
                    horizon: Int) -> (judgement: BloomJudgement, facts: BloomFacts)
    static func aloneBlooms(period: Int, phase: Int, flower: Int, values: [Int], ticks: Int) -> [Int]
    static func loneCounts(_ sketch: GardenSketch, values: [Int], cap: Int, ticks: Int) -> [Int]
    static func draft(_ shape: PhaseGardenBandShape,
                      random: inout SeededRandom) -> Result<GardenDraft, CurriculumRejection>
    static func syncingPhases(_ capped: GardenSketch, draftLoop: [Int], sync: Int,
                              shape: PhaseGardenBandShape) -> [[Int]]   // † the kept phase combinations of a tick
    static func earliest(_ draft: GardenDraft, horizon: Int) -> EarliestSync?
    static func settle(_ draft: GardenDraft, shape: PhaseGardenBandShape,
                       random: inout SeededRandom) -> Result<Settled, CurriculumRejection>
    static func consistent(_ settled: Settled, locked: [Int]) -> [[Int]]   // † the ties agreeing with the locks
    static func probe(_ settled: Settled, locked: [Int]) -> Result<CurriculumProbe, CurriculumRejection>
    static func repair(_ settled: Settled, locked: [Int], competitor: [Int], mostLocked: Int) -> [Int]?
    static func repaired(_ settled: Settled, mostLocked: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection>
    static func build(_ settled: Settled, locked: [Int], start: [Int], id: String,
                      budget: Int) throws(PhaseGardenError) -> PhaseGardenLevel
    static func walkLevel(_ settled: Settled, locked: [Int]) -> PhaseGardenLevel?
    static func started(_ settled: Settled, locked: [Int], walk: ClosedRange<Int>,
                        random: inout SeededRandom) -> Result<[Int], CurriculumRejection>
    static func precheck(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>) -> CurriculumRejection?
    static func accept(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<BloomWitness, CurriculumRejection>
    static func finish(_ level: PhaseGardenLevel, target: GustLoop, shape: PhaseGardenBandShape, band: Int,
                       seen: Set<String>) -> Result<BloomWitness, CurriculumRejection>   // analyze A5
    static func keyImage(_ level: PhaseGardenLevel, relabeling: [Int]) -> KeyImage
    static func seenKeys(of entry: PhaseGardenCurriculumEntry) -> [String]
    static func introduction(of idea: PhaseGardenIdea) -> Int    // gust, lock 0; trio, stamina 1; ... octave, swarm 4
    static func isTaught(_ ideas: Set<PhaseGardenIdea>, band: Int) -> Bool
    static func candidate(_ shape: PhaseGardenBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection>
    static func checkAuthored(_ recipe: PhaseGardenRecipe, index: Int, manifest: PhaseGardenCurriculumManifest,
                              seen: inout Set<String>) throws(PhaseGardenCurriculumError) -> Accepted
    static func compile(_ manifest: PhaseGardenCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum
    static func compileDetailed(_ manifest: PhaseGardenCurriculumManifest, band: Int)   // †
        throws(PhaseGardenCurriculumError) -> (entries: [PhaseGardenCurriculumEntry], rejections: [String: Int])
    static func placed(_ entry: PhaseGardenCurriculumEntry, manifest: PhaseGardenCurriculumManifest,
                       index: Int) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry
    static func finalEntries(_ manifest: PhaseGardenCurriculumManifest, band: Int,   // †
                             ordered: [Accepted]) throws(PhaseGardenCurriculumError) -> [PhaseGardenCurriculumEntry]
    static func entry(_ manifest: PhaseGardenCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      idea: PhaseGardenIdea?, note: String?,
                      varieties: [LevelVariety]) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry
    static func varieties(_ manifest: PhaseGardenCurriculumManifest) -> [LevelVariety]
    static func rebuilt(_ level: PhaseGardenLevel, id: String, budget: Int) -> PhaseGardenLevel?
    static let varietySpec: VarietySpec                     // scope "r03-g21" (proposal, research D11)
    static func reject(_ reason: String) -> CurriculumRejection
}
```

`finish` (added at analyze, A5; compiled at T-033) takes the "pg-key" level (id `keyID`, budget `keyBudget`) and runs
the stages after the walk in the model's `finish` order (`compiler.py:264-302`): `precheck` (Hamming distance outside
the shape's moves → outOfBand), `accept(_:target:moves:slack:budget:)` with the shape's moves and slack, then
`ideas` → untaught unless `isTaught(_:band:)`, then the geometry key or the fingerprint in `seen` → duplicate.
`candidate` calls it after `build`; the tests call it for `pg-061`'s relabelings (untaught in band index 2,
duplicate in band index 3; `relabeledCopiesOfPg061AreUntaughtThenDuplicate`).

The installed `compile(_:onBand:)` reports each band's rejections after the band is assembled (`writeCurriculum`
times the bands with it); `compileSlot` refuses a band outside the manifest with `shape(band:reason: "band")`;
`placed(_:manifest:index:)` refuses an index outside the entry's band with `shape(band:reason: "position")`.

Rejection reasons (counts by reason in `exhausted` and the probe): blocked, ambiguous, walk, invalidLevel,
outOfBand, the `CurriculumAcceptance` verdicts (trivial, unsolvable, undecided, uncertified, targetFails, overBudget,
noContrast, unverified), untaught, duplicate.

## Package (`Packages/ExperiencesRound03/Package.swift`, lead)

The `PhaseGardenCore` target (`Package.swift:156-159`) gains one argument, as `WavefrontWeaverCore`'s:

```swift
                path: "PhaseGarden/Core",
                resources: [.copy("Resources/PhaseGardenCurriculum.json")]),
```

A `{}` bootstrap resource is in place before the first build (SwiftPM generates `Bundle.module` only for a target
with resources); `resource-write` replaces it.

## Tests (one agent per file; `@testable import PhaseGardenCore`; plain loops, explicit types)

As installed (curriculum commit 2e2c62bfb): 51 tests in 6 suites (24, 19, 1, 1, 4, 2); with the 114 tests in 8 suites
of R03-G21-01/02, `host-core-r3` "Test run with 165 tests in 14 suites" (27.1 s). A parameterized test counts once.

- `PhaseGardenCompilerTests.swift` (agent E), suite `PhaseGardenCompilerTests`, 24 tests:
  `fastJudgementEqualsThePhysicalJudgeAndTheTicks` (`run`, `judge`, `facts` against `physicalJudge` and the run's
  ticks on every loop of `smallGardens`), `aloneBloomsAndLoneCountsFollowTheRun`, `firstDraftsEqualTheModel(band:)`
  (the model's first drafts: bands 1 … 3 at position 2, attempt 0; bands 4 and 5 blocked before the draft; draw
  counts by generator equality), `draftsLieInsideTheirShape(band:)`, `counterEqualsAPlainEnumeration(range:)` over
  `GardenCounterRange.all` (7 cases; ties and T_min against `IndependentGarden`, the settle step; a draft without a
  carrier level, every loop syncing inside a horizon shorter than the loop, is asserted `blocked` with no draw, found
  at `host-core`: band index 3 k 10, band index 4 k 19 and 23), `walkLevelHoldsTheHiddenLoopOneTickShort(band:)`,
  `repairLocksTheFewestTiesLowestSlot(band:)`, `startedWalksThroughPuzzleWalkOneDrawPerStep(band:)`,
  `precheckAndAcceptReachTheirReasons`, `counterexampleOneNeedsThreeLocks` (fx-small: 68 loops, 3 locks),
  `counterexampleTwoIsAmbiguousAfterOneLock`, `counterexampleThreeFoldsBackWalksHomeOrIsFlagged` (3a/3b/3c:
  outOfBand, invalidLevel, unverified), `keyImagesMapEveryPartOfTheGeometry`,
  `geometryKeyIgnoresRelabelingsAndUnkeyedFields` (relabelings 102 and 210 of `pg-061`),
  `committedPinsAreUnchanged`, `authoredLevelsUseTheirIdeas`, `everyIdeaHasAConstructedCase`,
  `introductionAndTaughtFollowTheSharedGate`, `authoredRecipesAreCheckedAndRefusedOnTheIdeaRule` (recipe 0 at search
  0, 9, 17, 23, 27, 33 refused `recipe(index: 0, reason: "idea")`; spec FR-R03G2103-008),
  `relabeledCopiesOfPg061AreUntaughtThenDuplicate` (through `finish`: untaught in band index 2, duplicate in band
  index 3), `aKeyRepeatedAcrossBandsFailsTheJoin` (`CurriculumBandAssembly.joinBands`), `rejectNamesEveryReason`,
  `guardedReasonsNeverOccurOverSampledDrafts(band:)`, `storedCatalogRejectionsAreNamedReasons`.
- `PhaseGardenCurriculumTests.swift` (agent F), suite `PhaseGardenCurriculumTests`, 19 tests:
  `standardManifestMatchesTheSpec`, `catalogHoldsOneHundredGardensInBandOrder`, `levelsFitTheirBandShapes`,
  `witnessesVerifyWithinTheirBudgets`, `varietyWorldAndTier`, `generatedMovesRise`, `digestIsPinned` (RECORD rule,
  through the non-failing `checkDigestPin(_:pinned:model:)` of research D9, never `checkPin`), `digestFollowsTheSpec`,
  `resourceIsCanonicalAndRoundTrips`, `varietyIsOutsideTheDigest`, `firstBandCompilesIdenticallyTwice`,
  `otherSeedChangesFirstBand` (seed + 1: recipe 0 refused `blocked`, generation slot 2 another level; analyze A2),
  `rangeIsUniqueAndProven(range:)` over `proofRanges` (8 cases), `keysAndFingerprintsAreDistinct`,
  `authoredLevelsOpenEachBand`, `ideasAreTaughtBeforeUse`, `manifestRefusalsNameTheFirstBadValue` (T-029, analyze
  A12), `storedTreeReencodesExactly`, `tamperedCatalogsAreRefusedInOrder` (`tamperCount` 30, `tampers(_:)`: one
  "bytes" tamper and at least one per S1 … S13, in S-order).
- `PhaseGardenCurriculumPinSetTests.swift` (agent F), suite `PhaseGardenCurriculumPinSetTests`, 1 test
  `noDigestIsRecord`: no pin of this gate reads "RECORD".
- `PhaseGardenOracleTests.swift` (agent G), suite `PhaseGardenOracleTests`, 1 test
  `plainOraclesAndCertifyAgree(range:)` over `PhaseGardenCurriculumTests.proofRanges` (8 cases): `plainCount` 1,
  `plainReach` depth = moves, `certify` one solved state with shortest = moves; prints `PROBE oracle-seconds … proof
  - oracle <t>` and `PROBE oracle-explored-max <n> model <m>`.
- `PhaseGardenProbeTests.swift` (agent H draft, the lead's from T-033), suite `PhaseGardenProbeTests`, 4 tests:
  `probe(band:)` over `cases` (`GardenProbeCase`; CI mode 5 cases of 100 attempts, full mode `VC_PROBE_FULL=1` 7 cases
  of 1,000 attempts, band indices 3 and 4 in two ranges of 500), `probeListsEveryPromisedField`,
  `unfillableBandIsExhausted` (the standard manifest with band index 0's attempts 1, so `compile` throws
  `exhausted(band: 0, level: 2, rejections: ["blocked": 1])`; analyze A6, tasks O7) and `writeCurriculum`
  (`VC_WRITE_CURRICULUM=1` only; else it returns at once).
- `PhaseGardenRecompileTests.swift` (agent I), suite `PhaseGardenRecompileTests`, 2 tests:
  `rangeRecompilesByteForByte(range:)` over the 16 `RecompileRange` cases of `ranges` (research D7, fixed by
  `recompile-measure`) and `tableCoversEveryEntryOnce`.

Test-side fixtures, as installed (each owned by one file):

- `enum GardenCompilerFixtures` (`PhaseGardenCompilerTests.swift:41`, E's file only): `advanced(seed:draws:) ->
  SeededRandom`, `probeSeed(band:attempt:) -> UInt64` (`derive(0x2103 ^ (band + 1), attempt)`), `inverse(_:)`,
  `relabeledValues(_:relabeling:)`, `sortedRows(_:)`, `relabeled(_:relabeling:) throws(PhaseGardenError) ->
  PhaseGardenLevel` and `smallGardens() throws(PhaseGardenError) -> [PhaseGardenLevel]` (r03-g21-fx-small,
  -cx-cascade, -pair, -trio, -quad, -locked). Beside it `GardenFirstDraft` (:126, one first draft of the model),
  `GardenCounterRange` (:154; `all`: bands 0 … 2 attempts 0…39, bands 3 and 4 in 0…19 and 20…39; "band b attempts
  x…y") and `GardenSettledCase` (:172).
- `ProofRange` {band, slots: ClosedRange<Int>} (`PhaseGardenCurriculumTests.swift:49`; "band b slots x…y") and
  `PhaseGardenCurriculumTests.proofRanges`: (0, 0…19), (1, 0…19), (2, 0…19), (3, 0…19), (4, 0…4), (4, 5…9),
  (4, 10…14), (4, 15…19); `stored` (the resource decoded once per process, a `Result<PhaseGardenCurriculum,
  PhaseGardenCurriculumError>`), `pinnedDigest` and `modelDigest` (both 4bc24892…), `checkDigestPin(_:pinned:model:)`.
- `GardenProbeCase` {band, first, last, isWhole} (`PhaseGardenProbeTests.swift:50`; "band b attempts x…y").
- `RecompileRange` {band, authored: [Int], slots: ClosedRange<Int>?, attempts: AttemptPart?}
  (`PhaseGardenRecompileTests.swift:34`; "band b part <label>", label "whole", "a0-s2…19", "a1", "s8", "s19-k1of2"
  …), `AttemptPart` {index, count} with `bounds(accepted:)` (part p of n covers p · (a + 1) / n … (p + 1) · (a + 1) / n
  − 1 of the stored entry's accepted attempt a) and `isLast`; `PhaseGardenRecompileTests.ranges` (16 cases):
  bands 0 … 2 whole; band 3 {authored 0, slots 2…19}, {authored 1}; band 4 {authored 0, slots 2…4}, {slots 5…7},
  {authored 1}, {8}, {9}, {10…14}, {15…16}, {17}, {18}, {19, part 1 of 2: attempts 0…645}, {19, part 2 of 2:
  646…1292}; `modelLastSlotAttempt` 1,292 (printed beside the stored attempt, 1,292); `countsRuns`
  (`VC_RECOMPILE_RUNS=1`; else "runs -", the lead's decision: no doubled counter run).

The plan's 14 cases became 16 at `recompile-measure` (T-037): {band 4, authored 0, slots 2…7} (9.69 s serial) and
{slots 8…9} (10.94 s) were split into {authored 0, slots 2…4} and {slots 5…7}, and {8} and {9}; the other cases are
as planned. The seen set of a slot case is the band's stored authored entries and stored generated entries of lower
`slot`, keys and fingerprints through `seenKeys(of:)`. A `ProofRange` slot is a band-order position (index mod 20); a
`RecompileRange` slot is a generation slot, the stored entry whose `slot` field equals it (analyze A1). The 30 tamper
fixtures each change one field of the decoded `StoredJSONValue` tree (at least one per refusal S1 … S13; the list
of T-029, analyze A7) and re-encode canonically.

Existing fixtures reused, never copied: `BloomSolverFixtures.plainCount(_:)` (`PhaseGardenSolverTests.swift:180`),
`plainReach(_:from:)` (:191), `IndependentGarden` (`PhaseGardenTestFixtures.swift:162`, `allLoops` :246, `line`
:271), `checkPin(_:_:_:)` (`PhaseGardenTestFixtures.swift:38`).

Probe line formats: plan §Probe lines.
