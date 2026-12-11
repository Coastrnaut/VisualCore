# Contract: Polar Waveglass compiler and curriculum (R03-G09-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note.

## PolarWaveglassCurriculum.swift (agent C)

```swift
public enum PolarIdea: String, Sendable, Codable, CaseIterable {
    case twistDial, amplitudeDial, petalDial, shard, twoModes, fixedLens, twinTwists, threeModes, fourModes, practice
}
public struct PolarRecipe: Sendable, Equatable {
    public let base: Int                          // 1 … 255
    public let lenses: [PolarWaveglassLevel.Lens] // petals, amplitude, twist are the start values
    public let gates: [PolarWaveglassLevel.Gate]  // strictly increasing spokes
    public let shards: [PolarWaveglassLevel.Shard]   // sorted by (sector, lo, hi)
    public let target: PolarSetting               // every lens's target value (fixed dials = start)
    public let slack: Int                         // 0 … 10
    public let idea: PolarIdea?
    public let note: String?                      // 1 … 80 characters
    public init(base:lenses:gates:shards:target:slack:idea:note:)   // memberwise
    public var start: PolarSetting { get }        // the lenses' start values
}
public struct PolarBandShape: Sendable, Equatable {
    public let name: String                       // 1 … 32 characters
    public let lenses: ClosedRange<Int>           // within 1 … 4
    public let dials: ClosedRange<Int>            // within 1 … 12, upper ≤ 3 · lenses.upper
    public let twistDials: Int                    // 0 … lenses.upper
    public let kinds: [PolarDial]                 // non-empty, distinct, in PolarDial order
    public let listSizes: ClosedRange<Int>        // within 2 … 6
    public let maxAmplitude: Int                  // 1 … 4
    public let shards: ClosedRange<Int>           // within 0 … 24
    public let halfWidth: ClosedRange<Int>        // within 0 … 16
    public let moves: ClosedRange<Int>            // within 1 … 32
    public let slack: Int                         // 0 … 10
    public let attempts: Int                      // 1 … 10,000
    public init(...)                              // memberwise
}
public struct PolarCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [PolarBandShape]; public let authored: [PolarRecipe]
    public init(id:seed:shapes:authored:) throws(PolarCurriculumError)   // checks in the order below
    public static let standard: PolarCurriculumManifest   // id "polar-waveglass", data-model table, 10 recipes
}
public struct PolarCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let authored: Bool; public let level: PolarWaveglassLevel; public let target: PolarSetting
    public let moves: [PolarWaveglassPuzzle.Move]; public let moveCount: Int
    public let changedVariables: Int; public let solutionCount: Int; public let work: Int
    public let contrast: PolarContrast?; public let idea: PolarIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                              // memberwise
}
public enum PolarCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                 // "r3-g09.curriculum"
}
extension PolarCurriculumError: CurriculumFillFailure {}
public struct PolarCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "PolarWaveglassCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [PolarCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }             // CurriculumText.catalogDigest, lines below
    public func encoded() -> Data                 // CurriculumDocument with CanonicalJSON.encoder, then LF
    public static func decode(_ data: Data) throws(PolarCurriculumError) -> PolarCurriculum
    public static func load() throws(PolarCurriculumError) -> PolarCurriculum   // CurriculumText.resourceData
}
```

`PolarCurriculumManifest.standardAuthored` (internal static, agent D) lives in
`PolarWaveglassCurriculum+Authored.swift` as an extension; `standard` reads it.

Manifest checks (in order; the first bad value throws): id slug (`manifest("id")`, `CurriculumText.isSlug`, 64);
then `CurriculumManifestCheck.validate` with bandCount 5 and authoredPerBand 2: 5 shapes (`manifest("shapes")`),
10 recipes (`manifest("authored")`); per shape (`shape(band:reason:)`, reason the field name): name, lenses, dials,
twistDials, kinds, listSizes, maxAmplitude, shards, halfWidth, moves, slack, attempts (`CurriculumText.isWithin`
their bounds); per recipe (`recipe(index:reason:)`): the level initializer's checks with id "pw-key" and budget 60
(reason the refused field's reason code, for example "r3-g09.window"), the target a board of the level
(`PolarWaveglassPuzzle.isBoard`) that `PolarWaveglassRim.judge` solves ("target"), the start other than the target
("start"), slack 0 … 10 ("slack"), an idea ("idea"), a note of 1 … 80 characters ("note").

Digest line: `<final level fingerprint> <moveCount> <target.line>` (for example "… 3 p=3;a=2;t=5"). Stored form and
decode order: as Phase Prism's (`PhasePrismCurriculum.swift` header): the document (`CurriculumDocument.decoded`:
unreadable → `resource`, schema → `schema(n)`, malformed field or seed → `resource`); per entry a level that
`PolarWaveglassLevel.decode` refuses (noncanonical included), an unknown idea, a move or contrast row that is not
[`PolarVariable(controlID:)` text, ±1], a reason text that does not parse as `gateMissed`, `crestOutsideWindow`,
`strayCrest` or `shardCrossed` with canonical integers, a move count other than the rows' count, a world other than
index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs → `digest`.

## PolarWaveglassCompiler.swift (agent B)

```swift
public enum PolarWaveglassCompiler {
    public static let workBudget: Int = 4_000_000        // PolarWaveglassSolver.defaultBudget
    public static func level(from recipe: PolarRecipe, id: String,
                             budget: Int) throws(PolarWaveglassError) -> PolarWaveglassLevel
    public static func generate(_ shape: PolarBandShape, random: inout SeededRandom) -> PolarRecipe?  // research D2
    public static func repair(_ recipe: PolarRecipe, competitor: PolarSetting,
                              maxShards: Int) -> PolarRecipe?                                         // research D3
    public static func accept(_ level: PolarWaveglassLevel, target: PolarSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<PolarWitness, CurriculumRejection>
    public static func geometryKey(_ level: PolarWaveglassLevel) -> String                // research D5
    public static func ideas(_ level: PolarWaveglassLevel) -> Set<PolarIdea>
    public static func compile(_ manifest: PolarCurriculumManifest) throws(PolarCurriculumError) -> PolarCurriculum
    public static func compileBand(_ manifest: PolarCurriculumManifest,
                                   band: Int) throws(PolarCurriculumError) -> [PolarCurriculumEntry]
}
```

Internal statics (tests use them through `@testable import`): `maxRepairs` 16, `keyID` "pw-key", `idPrefix` "pw",
`solveBudget` 60, `drawTries` 64, `startTries` 64, `twistOffset` 6, `twinRule(_:target:) -> String?` ("swap",
"crests"), `repaired(_:maxShards:) -> Result<PolarRecipe, CurriculumRejection>`, `domainVector(_:_:) -> [Int]?`,
`competitor(_:goal:solutions:) -> PolarSetting?` (forwarding to `CurriculumDraw.competitor`), `candidate`,
`checkAuthored`, `compileDetailed`, `introduction(of:) -> Int`, `isTaught(_:band:)`, `varietySpec`.

Rules:

- `level(from:id:budget:)` builds the level from the recipe's base, lenses (start values), gates and shards; the
  target is not read.
- `generate` draws as research D2 (64 crystal draws; then `CurriculumDraw.start` with 64 tries); nil when the shape
  does not fit the level ranges (before any draw), when 64 crystal draws each break a rule, or when no start fits.
  It sets `slack = shape.slack`, `idea = nil`, `note = nil`.
- `repair` returns the recipe with one window narrowed or one shard added (research D3), or nil when no separator
  exists: `competitor` equal to the target or not a board, identical radii and sweeps, or a needed shard at
  `maxShards` or already present.
- `accept`: board and `judge(target) == .solved` (`targetFails`); `PolarWaveglassSolver.solve(level, start: nil,
  budget: workBudget)` (a thrown `PolarSolverError` is `invalidLevel`); then `CurriculumAcceptance.verdict` with
  `CurriculumSolveSummary(kind:, certified: witness.certificate != nil, unique: witness.solutionCount == 1,
  targetMatches: witness.target == target, moveCount: witness.moveCount, hasContrast: witness.contrast != nil)`,
  `largestBudget: 60` and `replays` = `PolarWaveglassReplay.verify` on the level rebuilt with budget
  `witness.moveCount + slack` (`false` when the rebuild throws). Other kinds: the summary with that kind (the verdict
  reads nothing else).
- Candidate step: generate (`noCandidate`), build (`invalidLevel`), `repaired` with `maxShards =
  shape.shards.upperBound`, rebuild, accept, ideas (`untaught`), seen key or fingerprint (`duplicate`); the candidate
  is `CurriculumCandidate(value:, order: moveCount, fingerprint: "pw-key" level fingerprint, key: geometryKey)`.
- Authored: the same checks with moves 1 … 60, the recipe's own slack and no repair (a recipe with more than one
  solving setting fails as `ambiguous`), the idea check against its band, and the seen check;
  a failure throws `.recipe(index:reason:)` with the rejection key.
- Assembly: `CurriculumBandAssembly.assemble(band:shapeCount:perBand:authored:authoredCount:attempts:seed:
  as: PolarCurriculumError.self, check:candidate:)`; `finalEntries` rebuilds each level with id
  `CurriculumText.levelID(prefix: "pw", index:)` and budget `moveCount + slack`, and adds world, tier, palette and
  variety (`LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`). `compileBand` depends
  only on the manifest and the band index; `compile` is the concatenation of its 5 bands with summed rejections; a
  geometry key repeated across bands throws `exhausted` with `["duplicate": 1]`.

Idea use: `twistDial` a twist-adjustable lens; `amplitudeDial` an amplitude-adjustable lens; `petalDial` a
petal-adjustable lens; `shard` at least one shard; `twoModes` 2 or more lenses; `fixedLens` a lens with no adjustable
dial; `twinTwists` 2 or more twist-adjustable lenses; `threeModes` 3 or more lenses; `fourModes` 4 lenses.
Introduction (0-based band): `twistDial`, `amplitudeDial` 0; `petalDial`, `shard` 1; `twoModes`, `fixedLens` 2;
`twinTwists`, `threeModes` 3; `fourModes` 4 (and the `practice` tag).

Geometry key: research D5 (lenses sorted by canonical encoding, gates by spoke, shards by (sector, lo, hi); smallest
`CanonicalJSON.fingerprint` over the admitted rotations, each with and without the reflection).

## Tests (one band per test case; agents B and C; the probe is the lead's)

- `PolarWaveglassCompilerTests` (agent B): the three spec counterexamples as fixed levels (base 100): the swap twin
  refused by `twinRule` and, built anyway, solved with 2 settings and no separator (`ambiguous`), with fixed twists
  and with both twists free (2,304 settings); the window ladder (solution counts 1, 3, 5, 7 at w = 2, 3, 12, 16 and
  the 4-round repair to 146 … 159); the mirror twin (twist 21) separated by the sector-0 shard 164 … 169;
  generation determinism (same seed, same recipe and generator state); every twin rule and the crest rule; band 1
  never draws a petal dial; a repair that narrows, one that adds a shard, one with no separator; `accept`'s
  pre-solve checks and the summary mapping (one case per verdict reason reachable from a real level); the geometry
  key's invariance under lens and shard reorder, reflection and an admitted rotation, and its change under a moved
  gate window and under a rotation that is not admitted; `ideas` for one level per idea.
- `PolarWaveglassCurriculumTests` (agent C): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1; brute force and `certify` on levels of at most
  4,096 settings; fingerprints and keys distinct; authored first with their ideas and notes; ideas in order; move
  counts non-decreasing within a band's generated levels and medians strictly rising; world and tier; digest pinned
  ("RECORD" first); resource equals a fresh compile per band (`VC_WRITE_CURRICULUM` writes it); another seed changes
  generated levels only; at least 6 manifest refusals; one exhausted band (attempts 1) with its index and counts;
  decode refusals (schema 2, digest, noncanonical level, bad row, bad world); seeds 0 and `UInt64.max` accepted.
- `PolarWaveglassProbeTests` (lead): research D8.

## Internal statics as built (T-R03G0903-036, 2026-12-11)

- `PolarWaveglassCompiler`: `maxRepairs` 16, `keyID` "pw-key", `solveBudget` 60, `drawTries` 64, `startTries` 64,
  `twistOffset` 6 (the twist half width of the start draw), `maxCrests` 12, `petalCounts` [1, …, 6]; a thrown
  `PolarSolverError` in the candidate step or the repair is `invalidLevel`.
- `PolarCurriculumManifest`: `standardSeed` `0x5057_474C_4153_5332` (the ASCII bytes of "PWGLASS2", research
  §Tuning), `standardShapes` (the spec's band table, 2,000 attempts each), `standardAuthored` (10 recipes),
  `keyID` "pw-key" and `keyBudget` 60 for the recipe checks.
- The pinned digest `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b` (100,051 bytes).
- Authored recipes (`standardAuthored`) are checked by `checkAuthored` against moves 1 … 60, their own slack, the
  level rules, their band's ideas and the shared seen set, never against `PolarBandShape`; they are never repaired
  (research D9).
