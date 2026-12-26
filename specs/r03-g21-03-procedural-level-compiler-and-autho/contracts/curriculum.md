# Contract: PhaseGardenCore curriculum and compiler (R03-G21-03)

Files: `PhaseGarden/Core/PhaseGardenCurriculum.swift` (agent B), `PhaseGardenCurriculum+Authored.swift` (agent C),
`PhaseGardenCompiler.swift` (agent D), all under `Packages/ExperiencesRound03/`. The signatures below compiled at
plan with stub bodies in a scratch copy (`swift build --build-tests`, exit 0, 0 warnings; research §Contract
compile). Every public declaration carries `///` docs naming range, determinism and cost; every file header names
the feature, its FR ids and this contract.

## The 70 public declarations (as `check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden` prints
them; 142 → 212)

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

Manifest checks, in order: `CurriculumManifestCheck` (id slug 1 … 64, 5 shapes, 10 recipes), then each shape
(`shapeProblem`: name 1 … 32 characters, flowers 2 … 3, loop 2 … 8, periods within 3 … 12, most stamina 0 … 6,
links within 0 … 12, hold within 0 … 6, sync within loop … 120, cap 1 … 120, pre-locks below the loop, most locks
≥ pre-locks, walk ≥ 1, moves ≥ 1, slack 0 … 10, attempts 1 … 10,000, ideas non-empty), then each recipe
(`recipeProblem`: band 0 … 4, positions 0, 1 in band order, note 1 … 80 characters, search 0 … 9,999). The first
bad value is named.

## Internal surface (module-internal; used by tests through `@testable import PhaseGardenCore`)

```swift
extension PhaseGardenCurriculumManifest {
    static let keyID: String                                // "pg-key"
    static let keyBudget: Int                               // PhaseGardenLevel.maxBudget, 40
    static let maxNameLength: Int                           // 32
    static let attemptBounds: ClosedRange<Int>              // 1 ... 10_000
    static let standardSeed: UInt64                         // 0x0000_d30d_11b5_683c
    static let standardShapes: [PhaseGardenBandShape]
    static let standardAuthored: [PhaseGardenRecipe]             // +Authored.swift
    static func shapeProblem(_ shape: PhaseGardenBandShape) -> String?
    static func recipeProblem(_ recipe: PhaseGardenRecipe) -> String?
}
extension PhaseGardenCurriculum {
    static let idPrefix: String                             // "pg"
    static func world(of index: Int) -> Int                 // index / 10 + 1
    static func band(of index: Int) -> Int                  // index / 20
    static func isAuthored(_ index: Int) -> Bool            // index mod 20 < 2
    static func digestLine(_ entry: PhaseGardenCurriculumEntry) -> String
    static func witness(_ entry: PhaseGardenCurriculumEntry) -> BloomWitness
    static func resourceBytes() throws(PhaseGardenCurriculumError) -> Data
    static func checkPositions(_ entries: [PhaseGardenCurriculumEntry]) throws(PhaseGardenCurriculumError)
    struct StoredEdit, StoredContrast, StoredEntry          // Codable rows of the resource
}
extension PhaseGardenCompiler {
    static let trioFlowers, holdTicks, enduranceStamina, octaveLoop, swarmLinks: Int   // 3, 2, 2, 8, 3
    static let walkID: String                               // "pg-walk"
    static let authoredSeedBase: UInt64                     // 1_000
    static let probeSeedBase: UInt64                        // 0x2103 (seed derive(0x2103 ^ (band + 1), k))
    struct GardenSketch, BloomFacts, GardenDraft, EarliestSync, Settled, Repaired, KeyImage, Accepted
    static func judge(_ sketch: GardenSketch, values: [Int], horizon: Int) -> BloomJudgement
    static func facts(_ sketch: GardenSketch, values: [Int], horizon: Int) -> BloomFacts
    static func run(_ sketch: GardenSketch, values: [Int],
                    horizon: Int) -> (judgement: BloomJudgement, facts: BloomFacts)
    static func aloneBlooms(period: Int, phase: Int, flower: Int, values: [Int], ticks: Int) -> [Int]
    static func loneCounts(_ sketch: GardenSketch, values: [Int], cap: Int, ticks: Int) -> [Int]
    static func draft(_ shape: PhaseGardenBandShape,
                      random: inout SeededRandom) -> Result<GardenDraft, CurriculumRejection>
    static func earliest(_ draft: GardenDraft, horizon: Int) -> EarliestSync?
    static func settle(_ draft: GardenDraft, shape: PhaseGardenBandShape,
                       random: inout SeededRandom) -> Result<Settled, CurriculumRejection>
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
    static func compileDetailed(_ manifest: PhaseGardenCurriculumManifest, band: Int)
        throws(PhaseGardenCurriculumError) -> (entries: [PhaseGardenCurriculumEntry], rejections: [String: Int])
    static func placed(_ entry: PhaseGardenCurriculumEntry, manifest: PhaseGardenCurriculumManifest,
                       index: Int) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry
    static func finalEntries(_ manifest: PhaseGardenCurriculumManifest, band: Int,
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
duplicate in band index 3).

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

- `PhaseGardenCompilerTests.swift` (agent E), suite `PhaseGardenCompilerTests`: the fast judge equals `physicalJudge`
  on every loop of 6 fixture gardens; the draft draw order on the model's first drafts (bands 1 … 3 at position 2,
  attempt 0; bands 4 and 5 blocked before the draft); counter ties and T_min against a plain enumeration; the repair
  picks the fewest-ties, lowest slot; the walk level's horizon; counterexamples 1 (fx-small: 68 loops, 3 locks), 2
  (band 1, index 2, attempt 3: ambiguous) and 3a/3b/3c (outOfBand, invalidLevel, unverified); the key equal under
  relabelings 102 and 210 of `pg-061`, refused through `finish` as `duplicate` in band 4 and `untaught` in band 3;
  the ideas table; each position-0 authored level lacks its band's second idea and each position-1 level
  uses it (spec FR-R03G2103-008), and a recipe moved to a search index whose level breaks the rule is refused
  `recipe(index:reason: "idea")`.
- `PhaseGardenCurriculumTests.swift` (agent F), suite `PhaseGardenCurriculumTests`: the resource decodes and equals
  the pinned digest (RECORD rule, through the non-failing RECORD helper of research D9, never `checkPin`); 100
  entries, 20 per band, ids, authored positions and notes; n ≤ 3 everywhere and n = 3 in bands 2 … 5; moves
  non-decreasing per band, medians 1 … 5; ideas taught; keys and fingerprints distinct; the manifest checks (at
  least 6 invalid manifests or recipes, each naming its first bad value; T-029, analyze A12);
  `rangeIsUniqueAndProven(range:)` over `ProofRange` (8 cases); 30 tampers refused in S-order; the encode–decode round
  trip byte equal.
- `PhaseGardenCurriculumPinSetTests.swift` (agent F), suite `PhaseGardenCurriculumPinSetTests`: no pin of this
  gate reads "RECORD".
- `PhaseGardenOracleTests.swift` (agent G), suite `PhaseGardenOracleTests`: `plainOraclesAndCertifyAgree(range:)`
  over `ProofRange` (8 cases): `plainCount` 1, `plainReach` depth = moves, `certify` one solved state with
  shortest = moves; prints `PROBE oracle-seconds`.
- `PhaseGardenProbeTests.swift` (agent H), suite `PhaseGardenProbeTests`: `probe(band:)` in CI mode, 100 attempts
  per band; full mode 1,000 (bands 4 and 5 in two ranges of 500); `writeCurriculum` (env-gated); one unfillable
  band refused `exhausted` with its counts: the standard manifest with band index 0's attempts 1 (the authored
  recipes need no attempt; slot 2's attempt 0 is the model's first draft of band 1, `blocked`, out.txt:150), so
  `compile` throws `exhausted(band: 0, level: 2, rejections: ["blocked": 1])` (analyze A6, tasks O7).
- `PhaseGardenRecompileTests.swift` (agent I), suite `PhaseGardenRecompileTests`:
  `rangeRecompilesByteForByte(range:)` over the 14 `RecompileRange` cases of research D7.

Fixtures: `ProofRange` {band, slots}: (0, 0…19), (1, 0…19), (2, 0…19), (3, 0…19), (4, 0…4), (4, 5…9), (4, 10…14),
(4, 15…19). `RecompileRange` {band, authored, slots, attempts}: (0, [0, 1], 2…19, all), (1, …), (2, …) whole;
(3, [0], 2…19), (3, [1], none); (4, [0], 2…7), (4, [1], none), (4, [], 8…9), (4, [], 10…14), (4, [], 15…16),
(4, [], 17…17), (4, [], 18…18), (4, [], 19, 0…645), (4, [], 19, 646…1292). Attempt bounds of the last two are the
model's (slot 19 accepted at attempt 1292); they are re-read from the stored entry's `attempt` at implement. The
seen set of a slot case is the band's stored authored entries and stored generated entries of lower `slot`, keys
and fingerprints through `seenKeys(of:)`. A `ProofRange` slot is a band-order position (index mod 20); a
`RecompileRange` slot is a generation slot, the stored entry whose `slot` field equals it (analyze A1). The 30 tamper
fixtures each change one field of the decoded `StoredJSONValue` tree (at least one per refusal S1 … S13; the list
of T-029, analyze A7) and re-encode canonically.

Existing fixtures reused, never copied: `BloomSolverFixtures.plainCount(_:)` (`PhaseGardenSolverTests.swift:180`),
`plainReach(_:from:)` (:191), `IndependentGarden` (`PhaseGardenTestFixtures.swift:162`, `allLoops` :246, `line`
:271), `checkPin(_:_:_:)` (`PhaseGardenTestFixtures.swift:38`).

Probe line formats: plan §Probe lines.
