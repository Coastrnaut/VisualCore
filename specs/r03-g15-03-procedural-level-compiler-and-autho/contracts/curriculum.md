# Contract: Interference Orchard compiler and curriculum (R03-G15-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. Model
files: `SurfaceSonataCompiler.swift`, `SurfaceSonataCurriculum.swift`, `SurfaceSonataCurriculum+Authored.swift` and
their tests (R03-G14-03).

## InterferenceOrchardCurriculum.swift (agent D)

```swift
public enum OrchardIdea: String, Sendable, Codable, CaseIterable {
    case light, wrap, power, pinned, pair, dormant, scorch, wake, trio, crowd
}
public struct OrchardRecipe: Sendable, Equatable {
    public let width: Int; public let height: Int     // 1 … 8 each
    public let waveNumber: Int                         // 1 … 6
    public let lightThreshold: Int; public let scorchCap: Int   // 1 ≤ T ≤ S ≤ 192
    public let emitterCells: [[Int]]                   // 1 … 4 distinct [x, y]
    public let pinned: [Int]                           // sorted emitter indices; their start equals their target
    public let target: OrchardSetting                  // the hidden target, one (power, phase) per emitter
    public let spotCells: [[Int]]                      // 1 … 12 distinct [x, y], off the emitters
    public let growth: [Bool]                          // one per spot, at least one true
    public let start: OrchardSetting                   // the level's powers and phases
    public let slack: Int                              // 0 … 10
    public let idea: OrchardIdea?
    public let note: String?                           // 1 … 80 characters
    public init(...)                                   // memberwise
}
public struct OrchardBandShape: Sendable, Equatable {
    public let name: String                            // 1 … 32 characters
    public let sides: ClosedRange<Int>                 // within 1 … 8 (width and height drawn separately)
    public let emitters: ClosedRange<Int>              // within 1 … 4
    public let turnable: Int                           // 1 … 3, at most emitters.lowerBound
    public let waveNumbers: ClosedRange<Int>           // within 1 … 6
    public let spots: Int                              // drawn spot count, 1 … 12
    public let mostSpots: Int                          // spots … 12 (the repair may add up to this)
    public let dormant: Bool                           // dormant spots may be drawn or added
    public let powerShift: Int                         // 0 … 3, the start draw's power half width
    public let moves: ClosedRange<Int>                 // within 1 … 27
    public let slack: Int                              // 0 … 10
    public let ideas: Set<OrchardIdea>
    public let attempts: Int                           // 1 … 10,000
    public init(...)
}
public struct OrchardCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [OrchardBandShape]; public let authored: [OrchardRecipe]
    public init(id:seed:shapes:authored:) throws(OrchardCurriculumError)
    public static let standard: OrchardCurriculumManifest   // id "interference-orchard", seed 0x00003e65615476de
}
public struct OrchardCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let slot: Int; public let attempt: Int      // filler position and accepted attempt; authored: index, 0
    public let authored: Bool; public let level: InterferenceOrchardLevel; public let target: OrchardSetting
    public let turns: [DialTurn]; public let moveCount: Int; public let solutionCount: Int; public let work: Int
    public let repairs: Int
    public let contrast: OrchardContrast?; public let idea: OrchardIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
}
public enum OrchardCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                      // "r3-g15.curriculum"
}
extension OrchardCurriculumError: CurriculumFillFailure {}
extension OrchardCurriculumError: CurriculumStoreFailure {}
public struct InterferenceOrchardCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "InterferenceOrchardCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [OrchardCurriculumEntry]
    public let rejections: [String: Int]
    public var digest: String { get }                  // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(OrchardCurriculumError) -> InterferenceOrchardCurriculum
    public static func load() throws(OrchardCurriculumError) -> InterferenceOrchardCurriculum
}
```

The standard shapes are the spec's band table (names "first-light", "pinned-grove", "duet-grove", "scorch-grove",
"full-orchard"; attempts 2,000 each, tuned by the lead from the probe). `OrchardCurriculumManifest.standardAuthored`
lives in `InterferenceOrchardCurriculum+Authored.swift` (agent E).

Manifest checks in order: id slug; `CurriculumManifestCheck.validate` with 5 shapes and 10 recipes; per shape the
field name as reason; per recipe a turnable target power 0 ("silent"), the level initializer's checks (id "io-key",
budget 60; reason the level's reason code), a target that `physicalJudge` solves on the built level ("target"),
pinned start equal to target ("pinned"), start ≠ target ("start"), slack, idea, note.

Stored form: spec clarify Q4 plus `slot` and `attempt`. Digest line: `<final level fingerprint> <moveCount>
<target.line>`. Decode refusals: unreadable → `resource`; schema → `schema(n)`; a level the Codable initializer
refuses, an unknown idea, a turn or contrast row that is not a turnable dial id with direction ±1, a contrast reason
that is not the `physicalJudge` `canonicalText` of the turned target, a move count other than the rows' count, a
target not a setting of the level, a witness that does not verify, a wrong world or tier → `resource`; a stored digest
that differs → `digest`.

## InterferenceOrchardCompiler.swift (agent C)

```swift
public enum InterferenceOrchardCompiler {
    public static let workBudget: Int = 4_000_000
    public static let maxRepairs: Int = 8
    public static func level(from recipe: OrchardRecipe, id: String,
                             budget: Int) throws(InterferenceOrchardError) -> InterferenceOrchardLevel
    public static func intensity(_ recipe: OrchardRecipe, _ setting: OrchardSetting, at cell: [Int]) -> Int
    public static func generate(_ shape: OrchardBandShape,
                                random: inout SeededRandom) -> Result<OrchardRecipe, CurriculumRejection>
    public static func screen(_ recipe: OrchardRecipe) -> OrchardSetting?          // research D3
    public static func repair(_ recipe: OrchardRecipe, competitor: OrchardSetting, mostSpots: Int,
                              dormant: Bool, offset: Int) -> OrchardRecipe?
    public static func accept(_ level: InterferenceOrchardLevel, target: OrchardSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<OrchardWitness, CurriculumRejection>
    public static func geometryKey(_ recipe: OrchardRecipe) -> String              // clarify Q3
    public static func ideas(_ level: InterferenceOrchardLevel, witness: OrchardWitness) -> Set<OrchardIdea>
    public static func compile(_ manifest: OrchardCurriculumManifest)
        throws(OrchardCurriculumError) -> InterferenceOrchardCurriculum
    public static func compileBand(_ manifest: OrchardCurriculumManifest,
                                   band: Int) throws(OrchardCurriculumError) -> [OrchardCurriculumEntry]
    public static func compileSlot(_ manifest: OrchardCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(OrchardCurriculumError) -> OrchardCurriculumEntry
}
```

Rules:

- `level(from:id:budget:)` builds the level from `start` with the recipe's grid, cells, pins, spots, growth, wave
  number and thresholds; the target is not read.
- `intensity` is `CyclicProfile.weightedSum(table: InterferenceOrchardField.table, weights: powers, indices:
  (k · d + 2 · phase) mod 24 per emitter)` with d the Manhattan distance to `cell`; it equals
  `InterferenceOrchardField.intensities` at every spot of a built level (tested).
- `generate` follows spec clarify Q2's draw order and returns the draft with `start = target` (the start is drawn
  after the repair), or the first rejection (`silent` never for a draw, `dark`, `crowded`).
- `screen` enumerates every turnable setting in the solver's entry order and returns the first solving setting other
  than the target (the `physicalJudge` rule on precomputed intensity tables at the spots), or nil.
- Start distance: `CurriculumDraw.start` wraps every index modulo its size, so the distance closure measures the power
  line distance of the wrapped draw and the phase ring distance (research D8).
- `repair`: spec clarification 2 step 5; `offset` is drawn once per candidate before the repair loop; a new spot keeps
  the spots in row order (y, then x) with its growth flag.
- `accept`: `physicalJudge(target) == .solved` (`targetFails`); `solve(level, start: nil, budget: workBudget)` (a
  thrown error is `invalidLevel`); then `CurriculumAcceptance.accept` with the spec's summary, `largestBudget` 60 and
  `replays` = `InterferenceOrchardReplay.verify` on the rebudgeted level.
- Candidate: generate, offset, repaired (probe = screen), n from `shape.moves` and `CurriculumDraw.start`
  (`noCandidate`), build (`invalidLevel`), accept, moves == n (`turnsMismatch`), ideas (`untaught`), seen
  (`duplicate`); order = moveCount, fingerprint = the "io-key" level's, key = `geometryKey`.
- Authored: the same checks with moves 1 … 27, the recipe's slack, the repair loop with 0 rounds (an authored level is
  unique as written, else `.recipe(index:, reason: "ambiguous")`), the idea check and the seen check.
- Assembly as in R03-G14-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "io", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g15"); `compile` = `joinBands`. `compileSlot` runs one generated
  slot through `CurriculumBandFiller.fillOne` with the given seen set and returns that slot's finished entry at its
  filler index; the tests compare it with the stored entry field by field except index, id, world, tier, palette and
  variety.
- Ideas: `light` always; `wrap` a witness phase turn from 11 by +1 or from 0 by −1 (replayed from the level's start);
  `power` a witness power turn; `pinned` a pinned emitter; `pair` 2 or more turnable emitters; `dormant` a dormant
  spot; `scorch` a contrast judgement listing a scorched spot; `wake` a contrast judgement listing a woken spot; `trio`
  3 turnable emitters; `crowd` 6 or more spots.

## Tests

- `InterferenceOrchardCompilerTests` (agent C): the three spec counterexamples with the spec's numbers (1: the
  `r03-g15-cx-off` level has 12 solutions and a recipe with a turnable target power 0 is refused `silent`; 2: equal
  geometry keys, different fingerprints, 1 solution at 5 turns each; 3: `screen` finds the competitor powers [1, 1]
  phases [8, 11], `repair` returns nil → `ambiguous`; the 7-spot level has 2 solutions, the cheapest 9 turns away);
  `intensity` against the field; `screen` against the solver's count on 40 generated drafts per turnable count; every
  key image keeps the solution count; generation determinism; `dark` and `crowded`; `accept`'s checks; `ideas` for one
  level per idea.
- `InterferenceOrchardCurriculumTests` (agent D): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1 (band 5 one case per level); brute force and
  `certify` on bands 1 … 4 and on 4 band-5 levels; fingerprints and keys distinct; authored first with ideas and
  notes; ideas in order; moves non-decreasing per band and medians strictly rising; world and tier; digest pinned
  ("RECORD" first); resource equals a fresh compile (bands 1 … 4 one case each, band 5 one case per slot through
  `compileSlot`); another seed changes generated levels only (band 1 only); at least 6 manifest refusals; one
  exhausted band; decode refusals; seeds 0 and `UInt64.max`; mirrored, shifted, reordered and all-three copies
  refused as `duplicate` (SC-R03G1503-003).
- `InterferenceOrchardProbeTests` (lead): research §Tuning.
