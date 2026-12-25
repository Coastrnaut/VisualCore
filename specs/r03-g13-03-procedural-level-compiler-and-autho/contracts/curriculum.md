# Contract: Spectrum Garden compiler and curriculum (R03-G13-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. Model
files: `NeonMosaicRouteCompiler.swift`, `NeonMosaicRouteCurriculum.swift`,
`NeonMosaicRouteCurriculum+Authored.swift` and their tests (R03-G12-03).

## SpectrumGardenCurriculum.swift (agent D)

```swift
public enum GardenIdea: String, Sendable, Codable, CaseIterable {
    case bloom, wrap, shared, stray, pane, pinned, triple, hub, aimed, crowd
}
public struct GardenRecipe: Sendable, Equatable {
    public let rows: Int; public let columns: Int
    public let lamps: [Int]; public let flowers: [Int]; public let pinned: [Int]   // sorted beds
    public let panes: [Int]                         // one transfer per pane, CellGrid.pairs order
    public let target: GardenSetting                // one hue per lamp; pinned lamps equal the start
    public let unmarkedBlooms: [Int]                // one per unmarked flower, flower order, each ≠ its target mix
    public let pattern: [Int]                       // marked flowers, sorted
    public let start: GardenSetting                 // the level's lampHues
    public let slack: Int                           // 0 … 10
    public let idea: GardenIdea?
    public let note: String?                        // 1 … 80 characters
    public init(...)                                // memberwise
    public func blooms() -> [Int]                   // marked = target mix, unmarked as stored, flower order
}
public struct GardenBoardSize: Sendable, Hashable { public let rows: Int; public let columns: Int; public init(...) }
public struct GardenBandShape: Sendable, Equatable {
    public let name: String                         // 1 … 32 characters
    public let sizes: [GardenBoardSize]             // 1 … 4 sizes, each 2 … 6
    public let turnable: ClosedRange<Int>           // within 1 … 5
    public let pinned: ClosedRange<Int>             // within 0 … 30
    public let flowers: ClosedRange<Int>            // within 1 … 30
    public let marked: ClosedRange<Int>             // within 1 … 30
    public let drawsTransfers: Bool
    public let moves: ClosedRange<Int>              // within 1 … 56
    public let slack: Int                           // 0 … 10
    public let ideas: Set<GardenIdea>
    public let attempts: Int                        // 1 … 10,000
    public init(...)
}
public struct GardenCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [GardenBandShape]; public let authored: [GardenRecipe]
    public init(id:seed:shapes:authored:) throws(GardenCurriculumError)
    public static let standard: GardenCurriculumManifest   // id "spectrum-garden", seed 0x00000d20d4eac3c6
}
public struct GardenCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let authored: Bool; public let level: SpectrumGardenLevel; public let target: GardenSetting
    public let turns: [DialTurn]; public let moveCount: Int; public let solutionCount: Int; public let work: Int
    public let contrast: GardenContrast?; public let idea: GardenIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
}
public enum GardenCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                   // "r3-g13.curriculum"
}
extension GardenCurriculumError: CurriculumFillFailure {}
extension GardenCurriculumError: CurriculumStoreFailure {}
public struct SpectrumGardenCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "SpectrumGardenCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [GardenCurriculumEntry]
    public let rejections: [String: Int]
    public var digest: String { get }               // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(GardenCurriculumError) -> SpectrumGardenCurriculum
    public static func load() throws(GardenCurriculumError) -> SpectrumGardenCurriculum
}
```

The standard shapes are the spec's band table (names "first-light", "shared-light", "glass-and-pins", "crowded-beds",
"full-garden"; attempts 2,000 each). `GardenCurriculumManifest.standardAuthored` lives in
`SpectrumGardenCurriculum+Authored.swift` (agent E).

Manifest checks in order: id slug; `CurriculumManifestCheck.validate` with 5 shapes and 10 recipes; per shape the
field name as reason; per recipe the level initializer's checks (with id "sg-key", budget 60; reason the level's
reason code), a target that `physicalJudge` solves on the built level with the recipe's blooms ("target"), pinned
start equal to target ("pinned"), unmarked blooms ≠ target mix ("bloom"), start ≠ target ("start"), slack, idea, note.

Digest line: `<final level fingerprint> <moveCount> <target.line>`. Decode refusals: unreadable → `resource`; schema →
`schema(n)`; a level the Codable initializer refuses, an unknown idea, a turn or contrast row that is not a turnable
lamp id with direction ±1, a contrast reason that is not the `physicalJudge` `canonicalText` of the turned target, a
move count other than the rows' count, a target not a setting of the level, a witness that does not verify, a wrong
world or tier → `resource`; a stored digest that differs → `digest`.

## SpectrumGardenCompiler.swift (agent C)

```swift
public enum SpectrumGardenCompiler {
    public static let workBudget: Int = 4_000_000
    public static func level(from recipe: GardenRecipe, id: String,
                             budget: Int) throws(SpectrumGardenError) -> SpectrumGardenLevel
    public static func generate(_ shape: GardenBandShape,
                                random: inout SeededRandom) -> Result<GardenRecipe, CurriculumRejection>  // D2
    public static func isTwinFree(_ level: SpectrumGardenLevel) -> Bool     // ModularRank on the turnable columns
    public static func spine(_ level: SpectrumGardenLevel, order: [Int], count: Int) -> [Int]?             // C2
    public static func repair(_ recipe: GardenRecipe, competitor: GardenSetting,
                              aimed: Set<Int>) -> GardenRecipe?                                         // D3
    public static func accept(_ level: SpectrumGardenLevel, target: GardenSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<GardenWitness, CurriculumRejection>
    public static func excess(_ level: SpectrumGardenLevel, target: GardenSetting) -> [Int]                 // D4
    public static func geometryKey(_ level: SpectrumGardenLevel, target: GardenSetting) -> String           // D4
    public static func ideas(_ level: SpectrumGardenLevel, witness: GardenWitness,
                             repaired: Bool) -> Set<GardenIdea>
    public static func compile(_ manifest: GardenCurriculumManifest)
        throws(GardenCurriculumError) -> SpectrumGardenCurriculum
    public static func compileBand(_ manifest: GardenCurriculumManifest,
                                   band: Int) throws(GardenCurriculumError) -> [GardenCurriculumEntry]
}
```

Rules:

- `level(from:id:budget:)` builds the level from `start` as lampHues and `blooms()`; the target is not read.
- `generate` follows research D2 and returns the draft with `start = target` (the start is drawn after the repair),
  or the first rejection (`isolated`, `inert`, `twin`).
- `repair` aims the first unmarked flower not in `aimed`, in flower order, whose competitor mix differs from its
  target mix (bloom := competitor mix); nil when none.
- `accept`: `physicalJudge(target) == .solved` (`targetFails`); `solve(level, start: nil, budget: workBudget)` (a
  thrown error is `invalidLevel`); then `CurriculumAcceptance.accept` with the spec's summary, `largestBudget` 60 and
  `replays` = `SpectrumGardenReplay.verify` on the rebudgeted level.
- Candidate: generate, repaired (D3), n from `shape.moves` and `CurriculumDraw.start` (`noCandidate`), build
  (`invalidLevel`), accept, moves == n (`turnsMismatch`), ideas (`untaught`), seen (`duplicate`); order = moveCount,
  fingerprint = the "sg-key" level's, key = `geometryKey`.
- Authored: the same checks with moves 1 … 56, the recipe's slack, the repair loop (exactly 1 round for `aimed`, 0
  otherwise, else `.recipe(index:, reason: "repair")`), the idea check and the seen check.
- Assembly as in R03-G12-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "sg", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g13"); `compile` = `joinBands`.

## Tests (one band per test case)

- `SpectrumGardenCompilerTests` (agent C): the three spec counterexamples with the spec's numbers (1: `isTwinFree`
  false, 12 solutions, the solver reaches [2, 0] in 5; 2: equal geometry keys, different fingerprints, 1 solution at
  10 turns each; 3: 11 solutions before and after the aim, `repair` then returns nil → `ambiguous`); `isTwinFree`
  against `CurriculumIdeas.firstTwin` on 50 generated drafts; every image keeps the solution count; generation
  determinism; every generated spine gives 1 solution; `accept`'s checks; `ideas` for one level per idea.
- `SpectrumGardenCurriculumTests` (agent D): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1; brute force and `certify` on bands 1 … 4 and on
  4 band-5 levels; fingerprints and keys distinct; authored first with ideas and notes; ideas in order; moves
  non-decreasing per band and medians strictly rising; world and tier; digest pinned ("RECORD" first); resource equals
  a fresh compile per band; another seed changes generated levels only; at least 6 manifest refusals; one exhausted
  band; decode refusals; seeds 0 and `UInt64.max`; rotated, mirrored, gauged and negated copies refused as
  `duplicate` (SC-R03G1303-003).
- `SpectrumGardenProbeTests` (lead): research §Tuning.

## As built (T-R03G1303-033)

- Every public declaration above exists with these names and shapes (`SpectrumGardenCurriculum` also has a memberwise
  `init(id:seed:entries:rejections:)`, `GardenCurriculumEntry` a memberwise init).
- Internal statics as built: `SpectrumGardenCompiler.candidate`, `repaired`, `started`, `checkAuthored`,
  `compileDetailed`, `finalEntries`, `varietySpec` (scope "r03-g13"; palettes meadow, dawn, dusk, aurora, moonlight;
  ranges petalGlow, paneTint, lightPace) and `Accepted`; `GardenCurriculumManifest.standardAuthored`.
- Recipe checks in the order above; two of them cannot fire on their own: an unmarked bloom equal to its target mix
  makes the target fail first ("target"), and a start equal to the target is refused by the level itself
  (`r3-g13.startSolved`). Both guards stay; the refusal tests expect the reasons that fire first.
- Band 5's generated ideas exclude `aimed` (only authored level 9 teaches it, with its one repair round); generated
  levels need no repair (research §Tuning).
- `VC_WRITE_CURRICULUM=1` writes `Core/Resources/SpectrumGardenCurriculum.json` found from `#filePath`; any other value
  is the output path.
