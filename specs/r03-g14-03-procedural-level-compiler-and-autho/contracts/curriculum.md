# Contract: Surface Sonata compiler and curriculum (R03-G14-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. Model
files: `SpectrumGardenCompiler.swift`, `SpectrumGardenCurriculum.swift`, `SpectrumGardenCurriculum+Authored.swift`
and their tests (R03-G13-03).

## SurfaceSonataCurriculum.swift (agent D)

```swift
public enum SonataIdea: String, Sendable, Codable, CaseIterable {
    case settle, wrap, stop, pinned, pair, chorus, wide, teeter, trio, clash
}
public struct SonataRecipe: Sendable, Equatable {
    public let amplitudes: [Int]                    // 1 … 4 patches, each 1 … 4
    public let pinned: [Int]                        // sorted patch indices; their start equals their target
    public let target: SonataSetting                // the hidden target, one (frequency, phase) per patch
    public let beads: [Int]                         // ascending samples 0 … 23
    public let cradleStarts: [Int]                  // one per bead, 0 … 23
    public let cradleLengths: [Int]                 // one per bead, 1 … 6
    public let start: SonataSetting                 // the level's frequencies and phases
    public let slack: Int                           // 0 … 10
    public let idea: SonataIdea?
    public let note: String?                        // 1 … 80 characters
    public init(...)                                // memberwise
}
public struct SonataBandShape: Sendable, Equatable {
    public let name: String                         // 1 … 32 characters
    public let patches: ClosedRange<Int>            // within 1 … 4
    public let turnable: Int                        // 1 … 3, at most patches.lowerBound
    public let beads: Int                           // drawn bead count, 1 … 4
    public let mostBeads: Int                       // beads … 4 (the repair may add up to this)
    public let cradleLengths: ClosedRange<Int>      // within 1 … 6
    public let frequencyShift: Int                  // 0 … 3, the start draw's frequency half width
    public let moves: ClosedRange<Int>              // within 1 … 27
    public let slack: Int                           // 0 … 10
    public let ideas: Set<SonataIdea>
    public let attempts: Int                        // 1 … 10,000
    public init(...)
}
public struct SonataCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [SonataBandShape]; public let authored: [SonataRecipe]
    public init(id:seed:shapes:authored:) throws(SonataCurriculumError)
    public static let standard: SonataCurriculumManifest   // id "surface-sonata", seed 0x0000ee33507247b6
}
public struct SonataCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let slot: Int; public let attempt: Int   // generation position and accepted attempt; authored: own index, 0
    public let authored: Bool; public let level: SurfaceSonataLevel; public let target: SonataSetting
    public let turns: [DialTurn]; public let moveCount: Int; public let solutionCount: Int; public let work: Int
    public let repairs: Int
    public let contrast: SonataContrast?; public let idea: SonataIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
}
public enum SonataCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                   // "r3-g14.curriculum"
}
extension SonataCurriculumError: CurriculumFillFailure {}
extension SonataCurriculumError: CurriculumStoreFailure {}
public struct SurfaceSonataCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "SurfaceSonataCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [SonataCurriculumEntry]
    public let rejections: [String: Int]
    public var digest: String { get }               // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(SonataCurriculumError) -> SurfaceSonataCurriculum
    public static func load() throws(SonataCurriculumError) -> SurfaceSonataCurriculum
}
```

The standard shapes are the spec's band table (names "single-voice", "held-note", "duet", "wide-chord",
"full-sonata"; attempts 2,000 each, tuned by the lead from the probe). `SonataCurriculumManifest.standardAuthored`
lives in `SurfaceSonataCurriculum+Authored.swift` (agent E).

Manifest checks in order: id slug; `CurriculumManifestCheck.validate` with 5 shapes and 10 recipes; per shape the
field name as reason; per recipe the level initializer's checks (id "ss-key", budget 60; reason the level's reason
code), a target that `physicalJudge` solves on the built level ("target"), pinned start equal to target ("pinned"),
distinct turnable amplitudes ("twin"), start ≠ target ("start"), slack, idea, note.

Stored form: the clarify Q4 keys plus `slot` and `attempt` (research D5). Digest line: `<final level fingerprint>
<moveCount> <target.line>`. Decode refusals: unreadable → `resource`; schema → `schema(n)`; a level the Codable
initializer refuses, an unknown idea, a turn or contrast row that is not a turnable dial id with direction ±1, a
contrast reason that is not the `physicalJudge` `canonicalText` of the turned target, a move count other than the
rows' count, a target not a setting of the level, a witness that does not verify, a wrong world or tier → `resource`;
a stored digest that differs → `digest`.

## SurfaceSonataCompiler.swift (agent C)

```swift
public enum SurfaceSonataCompiler {
    public static let workBudget: Int = 4_000_000
    public static let maxRepairs: Int = 8
    public static func level(from recipe: SonataRecipe, id: String,
                             budget: Int) throws(SurfaceSonataError) -> SurfaceSonataLevel
    public static func generate(_ shape: SonataBandShape,
                                random: inout SeededRandom) -> Result<SonataRecipe, CurriculumRejection>
    public static func rests(_ recipe: SonataRecipe, _ setting: SonataSetting) -> [Int?]   // CyclicProfile.rests
    public static func screen(_ recipe: SonataRecipe) -> SonataSetting?                    // research D3
    public static func repair(_ recipe: SonataRecipe, competitor: SonataSetting,
                              mostBeads: Int, offset: Int) -> SonataRecipe?
    public static func accept(_ level: SurfaceSonataLevel, target: SonataSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SonataWitness, CurriculumRejection>
    public static func geometryKey(_ recipe: SonataRecipe) -> String                       // clarify Q3
    public static func ideas(_ level: SurfaceSonataLevel, witness: SonataWitness) -> Set<SonataIdea>
    public static func compile(_ manifest: SonataCurriculumManifest)
        throws(SonataCurriculumError) -> SurfaceSonataCurriculum
    public static func compileBand(_ manifest: SonataCurriculumManifest,
                                   band: Int) throws(SonataCurriculumError) -> [SonataCurriculumEntry]
    public static func compileSlot(_ manifest: SonataCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(SonataCurriculumError) -> SonataCurriculumEntry
}
```

Rules:

- `level(from:id:budget:)` builds the level from `start` with the recipe's amplitudes, pins, beads and cradles; the
  target is not read.
- `generate` follows spec clarification 2 steps 1 … 5 and returns the draft with `start = target` (the start is drawn
  after the repair), or the first rejection (`twin`, `crowded`). It draws, in order: P from `shape.patches`, the m
  turnable amplitudes as a Fisher–Yates prefix of [1, 2, 3, 4], each pinned amplitude, per patch frequency and phase,
  then per bead its start (uniform over the remaining settled, unused-rest samples), then per bead a length and a
  window offset in 0 ..< length (the rest at offset `o` from the cradle start).
- `screen` enumerates every turnable setting in the solver's entry order and returns the first solving setting other
  than the target (judged on precomputed height tables with the same descent, cradle, collision and teeter rule as
  `physicalJudge`), or nil. As built (T-R03G1403-027) it keeps prefix sums of the pinned patches and the outer
  turnable patches and recomputes them only from the lowest changed position, so the innermost step costs 24
  additions plus the bead descents.
- Start distance: `CurriculumDraw.start` wraps every index modulo its size, so the distance closure measures the
  frequency line distance of the wrapped draw and the phase ring distance (spec edge case).
- `repair`: clarification 2 step 6; `offset` is drawn once per candidate before the repair loop.
- `accept`: `physicalJudge(target) == .solved` (`targetFails`); `solve(level, start: nil, budget: workBudget)` (a
  thrown error is `invalidLevel`); then `CurriculumAcceptance.accept` with the spec's summary, `largestBudget` 60 and
  `replays` = `SurfaceSonataReplay.verify` on the rebudgeted level.
- Candidate: generate, repaired (probe = screen), n from `shape.moves` and `CurriculumDraw.start` (`noCandidate`),
  build (`invalidLevel`), accept, moves == n (`turnsMismatch`), ideas (`untaught`), seen (`duplicate`); order =
  moveCount, fingerprint = the "ss-key" level's, key = `geometryKey`.
- Authored: the same checks with moves 1 … 27, the recipe's slack, the repair loop with 0 rounds (an authored level is
  unique as written, else `.recipe(index:, reason: "ambiguous")`), the idea check and the seen check.
- Assembly as in R03-G13-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "ss", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g14"); `compile` = `joinBands`. `compileSlot` runs one generated
  slot through `CurriculumBandFiller.fillOne` with the given seen set and returns that slot's finished entry at its
  filler index (band · 20 + slot): its final index follows only from sorting the whole band, so the tests compare it
  with the stored entry field by field except index, id, world, tier, palette and variety. As built, `compileDetailed`
  keeps `CurriculumBandAssembly.assemble` and records slot and attempt from the filler's documented call order (a
  test checks them against `fillOne`); internal `placed(_:manifest:index:)` moves an entry to a stored index and
  `seenKeys(of:)` gives an entry's geometry key and "ss-key" fingerprint.

## Tests

- `SurfaceSonataCompilerTests` (agent C): the three spec counterexamples with the spec's numbers (1: the recipe is
  refused `twin`; the level has 2 solutions; 2: equal geometry keys, different fingerprints, 1 solution at 5 turns
  each; 3: `screen` finds a competitor, `repair` returns nil → `ambiguous`; the level has 25 solutions); `screen`
  against the solver's count on 40 generated drafts per turnable count; every key image keeps the solution count;
  generation determinism; `crowded`; `accept`'s checks; `ideas` for one level per idea.
- `SurfaceSonataCurriculumTests` (agent D): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1 (band 5 one case per level); brute force and
  `certify` on bands 1 … 4 and on 4 band-5 levels; fingerprints and keys distinct; authored first with ideas and
  notes; ideas in order; moves non-decreasing per band and medians strictly rising; world and tier; digest pinned
  ("RECORD" first); resource equals a fresh compile (bands 1 … 4 one case each, band 5 one case per slot through
  `compileSlot` with the stored earlier slots' keys and fingerprints); another seed changes generated levels only
  (band 1 only); at least 6 manifest refusals; one exhausted band; decode refusals; seeds 0 and `UInt64.max`;
  reflected, reordered and both copies refused as `duplicate` (SC-R03G1403-003).
- `SurfaceSonataProbeTests` (lead): research §Tuning.
