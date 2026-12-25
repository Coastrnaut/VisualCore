# Contract: Standing Wave Garden compiler and curriculum (R03-G10-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. Model
files: `PolarWaveglassCompiler.swift`, `PolarWaveglassCurriculum.swift`, `PolarWaveglassCurriculum+Authored.swift`
and their tests.

## StandingWaveGardenCurriculum.swift (agent D)

```swift
public enum GardenIdea: String, Sendable, Codable, CaseIterable {
    case wallDial, modeDial, thorn, trough, restingSeed, twoWalls, bedChange, twoModes, fourWalls, practice
}
public struct GardenRecipe: Sendable, Equatable {
    public let width: Int                                  // 8 … 96
    public let walls: [StandingWaveGardenLevel.Wall]       // start positions and allowed lists
    public let beds: [StandingWaveGardenLevel.Bed]         // start modes, allowed lists, amplitudes
    public let seeds: [StandingWaveGardenLevel.Seed]       // strictly increasing positions, sockets
    public let thorns: [StandingWaveGardenLevel.Thorn]     // sorted by (seed, lo, hi)
    public let target: GardenSetting                       // every wall's and bed's target (fixed dials = start)
    public let slack: Int                                  // 0 … 10
    public let idea: GardenIdea?
    public let note: String?                               // 1 … 80 characters
    public init(width:walls:beds:seeds:thorns:target:slack:idea:note:)   // memberwise
    public var start: GardenSetting { get }                // the walls' and beds' start values
}
public struct GardenBandShape: Sendable, Equatable {
    public let name: String                       // 1 … 32 characters
    public let walls: ClosedRange<Int>            // within 1 … 4
    public let widths: ClosedRange<Int>           // within 8 … 96
    public let dials: ClosedRange<Int>            // within 1 … 9
    public let wallDials: Int                     // 0 … walls.upper
    public let modeDials: Int                     // 0 … walls.upper + 1
    public let wallList: ClosedRange<Int>         // within 2 … 16
    public let modeList: ClosedRange<Int>         // within 2 … 6
    public let maxAmplitude: Int                  // 1 … 4
    public let seeds: ClosedRange<Int>            // within 1 … 12
    public let thorns: ClosedRange<Int>           // within 0 … 12
    public let halfWidth: ClosedRange<Int>        // within 0 … 16
    public let ideas: Set<GardenIdea>             // the ideas the band may use (data-model table)
    public let moves: ClosedRange<Int>            // within 1 … 32
    public let slack: Int                         // 0 … 10
    public let attempts: Int                      // 1 … 10,000
    public init(...)                              // memberwise
}
public struct GardenCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [GardenBandShape]; public let authored: [GardenRecipe]
    public init(id:seed:shapes:authored:) throws(GardenCurriculumError)   // checks in the order below
    public static let standard: GardenCurriculumManifest   // id "standing-wave-garden", data-model table, 10 recipes
}
public struct GardenCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let authored: Bool; public let level: StandingWaveGardenLevel; public let target: GardenSetting
    public let moves: [StandingWaveGardenPuzzle.Move]; public let moveCount: Int
    public let changedVariables: Int; public let solutionCount: Int; public let work: Int
    public let contrast: GardenContrast?; public let idea: GardenIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                              // memberwise
}
public enum GardenCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                 // "r3-g10.curriculum"
}
extension GardenCurriculumError: CurriculumFillFailure {}
extension GardenCurriculumError: CurriculumStoreFailure {}
public struct StandingWaveGardenCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "StandingWaveGardenCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [GardenCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }             // CurriculumText.catalogDigest, lines below
    public func encoded() -> Data                 // CurriculumDocument with CanonicalJSON.encoder, then LF
    public static func decode(_ data: Data) throws(GardenCurriculumError) -> StandingWaveGardenCurriculum
    public static func load() throws(GardenCurriculumError) -> StandingWaveGardenCurriculum
}
```

`GardenCurriculumManifest.standardAuthored` (internal static, agent E) lives in
`StandingWaveGardenCurriculum+Authored.swift` as an extension; `standard` reads it.

Manifest checks (in order; the first bad value throws): id slug (`manifest("id")`, `CurriculumText.isSlug`, 64);
then `CurriculumManifestCheck.validate` with bandCount 5 and authoredPerBand 2: 5 shapes (`manifest("shapes")`), 10
recipes (`manifest("authored")`); per shape (`shape(band:reason:)`, reason the field name): name, walls, widths,
dials, wallDials, modeDials, wallList, modeList, maxAmplitude, seeds, thorns, halfWidth, ideas (no `practice`),
moves, slack, attempts (`CurriculumText.isWithin` their bounds); per recipe (`recipe(index:reason:)`): the level
initializer's checks with id "swg-key" and budget 60 (reason the refused field's reason code, for example
"r3-g10.window"), the target a board of the level (`StandingWaveGardenPuzzle(level:).isBoard(_:)`) that
`StandingWaveGardenField.judge` solves ("target"), the start other than the target ("start"), slack 0 … 10
("slack"), an idea ("idea"), a note of 1 … 80 characters ("note").

Digest line: `<final level fingerprint> <moveCount> <target.line>` (for example "… 3 w=9,17;m=3,1,2"). Decode
(`CurriculumDocument.decodeCatalog`): unreadable → `resource`, schema → `schema(n)`, malformed field or seed →
`resource`; per entry a level that `StandingWaveGardenLevel.decode` refuses (noncanonical included), an unknown
idea, a move or contrast row that is not [`GardenDial(controlID:)` text, ±1], a reason text that does not parse as
`seedOutsideSocket` or `thornSnagged` with canonical integers, a move count other than the rows' count, a world other
than index / 10 + 1 or a tier other than the world → `resource`; a stored digest that differs → `digest`.

## StandingWaveGardenCompiler.swift (agent C)

```swift
public enum StandingWaveGardenCompiler {
    public static let workBudget: Int = 4_000_000          // StandingWaveGardenSolver.defaultBudget
    public static func level(from recipe: GardenRecipe, id: String,
                             budget: Int) throws(StandingWaveGardenError) -> StandingWaveGardenLevel
    public static func generate(_ shape: GardenBandShape, random: inout SeededRandom) -> GardenRecipe?  // D2, D3
    public static func twin(_ level: StandingWaveGardenLevel, target: GardenSetting) -> GardenSetting?  // D2
    public static func repair(_ recipe: GardenRecipe, competitor: GardenSetting) -> GardenRecipe?       // D4
    public static func accept(_ level: StandingWaveGardenLevel, target: GardenSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<GardenWitness, CurriculumRejection>
    public static func geometryKey(_ level: StandingWaveGardenLevel) -> String                         // D6
    public static func mirror(_ level: StandingWaveGardenLevel) -> StandingWaveGardenLevel?            // D6, exact only
    public static func ideas(_ level: StandingWaveGardenLevel) -> Set<GardenIdea>
    public static func compile(_ manifest: GardenCurriculumManifest)
        throws(GardenCurriculumError) -> StandingWaveGardenCurriculum
    public static func compileBand(_ manifest: GardenCurriculumManifest,
                                   band: Int) throws(GardenCurriculumError) -> [GardenCurriculumEntry]
}
```

Internal statics (tests use them through `@testable import`): `maxRepairs` 16, `keyID` "swg-key", `idPrefix` "swg",
`solveBudget` 60, `drawTries` 64, `startTries` 64, `minimumBed` 4, `thornReach` 4, `repaired(_:) ->
Result<GardenRecipe, CurriculumRejection>` (through `CurriculumRepair.repaired`), `domainVector(_:_:) -> [Int]?`
(through `CurriculumDraw.indices`), `heights(_:_:) -> [Int]` (the field's readout), `candidate`, `checkAuthored`,
`compileDetailed`, `introduction(of:) -> Int`, `isTaught(_:band:)`, `varietySpec`.

Rules:

- `level(from:id:budget:)` builds the level from the recipe's width, walls, beds, seeds and thorns (start values);
  the target is not read.
- `generate` draws as research D2 and D3 (64 drafts; then `CurriculumDraw.start` with 64 tries, wrapping indices);
  nil when the shape does not fit the level ranges (before any draw), when 64 drafts each break a rule, or when no
  start fits. It sets `slack = shape.slack`, `idea = nil`, `note = nil`.
- `twin` returns the first setting (odometer order over the domains) other than `target` whose heights equal the
  target's, or nil.
- `repair` returns the recipe with the socket of the lowest seed whose competitor height differs narrowed to exclude
  it, or nil when the competitor equals the target, is not a board, or gives the target's heights.
- `accept`: board and `judge(target) == .solved` (`targetFails`); `StandingWaveGardenSolver.solve(level, start: nil,
  budget: workBudget)` (a thrown `GardenSolverError` is `invalidLevel`); then `CurriculumAcceptance.accept` with the
  witness of `.solved` (nil for the other kinds), the summary of clarify Q2, `largestBudget: 60` and `replays` =
  `StandingWaveGardenReplay.verify` on the level rebuilt with budget `witness.moveCount + slack` (`false` when the
  rebuild throws).
- Candidate step: generate (`noCandidate`), build (`invalidLevel`), `repaired`, rebuild, accept, ideas (`untaught`:
  an idea outside the band's taught set), seen key or fingerprint (`duplicate`); the candidate is
  `CurriculumCandidate(value:, order: moveCount, fingerprint: "swg-key" level fingerprint, key: geometryKey)`.
- Authored: the same checks with moves 1 … 60, the recipe's own slack and no repair (a recipe with more than one
  solving setting fails as `ambiguous`), the idea check against its band, and the seen check; a failure throws
  `.recipe(index:reason:)` with the rejection key.
- Assembly: `CurriculumBandAssembly.assemble(...)` per band; `finalEntries` rebuilds each level with id
  `CurriculumText.levelID(prefix: "swg", index:)` and budget `moveCount + slack`, and adds world, tier, palette and
  variety (`LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`); `compile` =
  `CurriculumBandAssembly.joinBands` over `compileDetailed` with `geometryKey`.

Idea use: `wallDial` an adjustable wall; `modeDial` an adjustable mode; `thorn` at least one thorn; `trough` a seed
whose socket has hi < 0; `restingSeed` a seed whose socket has lo ≤ 0 ≤ hi; `twoWalls` 2 or more adjustable walls;
`bedChange` a seed whose position lies within the first … last allowed positions of an adjustable wall; `twoModes`
2 or more adjustable modes; `fourWalls` 4 walls. Introduction (0-based band): `wallDial`, `modeDial` 0; `thorn`,
`trough` 1; `restingSeed`, `twoWalls` 2; `bedChange`, `twoModes` 3; `fourWalls` 4 (and the `practice` tag).

Geometry key: research D6 (`CanonicalJSON.leastFingerprint` over the key text of the level and, when `mirror` is not
nil, of its mirror; thorns sorted by (seed, lo, hi)). `mirror` returns nil unless every allowed mode of every bed has
one parity across the level and every setting's height vector maps exactly.

## Tests (one band per test case; agents C and D; the probe is the lead's)

- `StandingWaveGardenCompilerTests` (agent C): the three spec counterexamples as fixed levels with the spec's numbers
  (1a: 5 settings all (8, 8), trivial from 18, `twin` not nil, `repair` nil; 1b: 2 of 9 solve, `twin` finds (6; 5, 2);
  2: the solution counts per w for `fx-small` and the repair rounds 1, 3, 6, 7 at w 4, 6, 8, 16 with the final
  sockets of the spec; 3: 1 solution, the naive mirror 0, `mirror` nil, distinct keys); generation determinism (same
  seed, same recipe); `generate` never returns a draft with a twin; band 1 draws no thorn and no seed inside a wall's
  span; aimed thorns refute a setting the sockets alone accept; `accept`'s pre-solve checks and one case per verdict
  reason reachable from a real level; the geometry key's invariance under thorn reorder and an exact mirror; `ideas`
  for one level per idea.
- `StandingWaveGardenCurriculumTests` (agent D): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1; brute force with `physicalJudge` and `certify`
  on every level; fingerprints and keys distinct; authored first with their ideas and notes; ideas in order; move
  counts non-decreasing within a band's generated levels and medians strictly rising; world and tier; digest pinned
  ("RECORD" first); resource equals a fresh compile per band (`VC_WRITE_CURRICULUM` writes it); another seed changes
  generated levels only; at least 6 manifest refusals; one exhausted band (attempts 1) with its index and counts;
  decode refusals (schema 2, digest, noncanonical level, bad row, bad world); seeds 0 and `UInt64.max` accepted.
- `StandingWaveGardenProbeTests` (lead): research D8.

## As built (T-R03G1003-034, 2026-12-25)

- `StandingWaveGardenCompiler` internal statics: `maxRepairs` 16, `idPrefix` "swg", `drawTries` 64, `startTries` 64,
  `minimumBed` 4, `thornReach` 4, `enumerationLimit` 4,096 (a draft above it is redrawn; `mirror` returns nil above
  it, so the key then holds the level alone), and the shape bounds `maxDials` 9, `maxWallList` 16, `maxHalfWidth` 16,
  `maxMoves` 32 that `generate` re-checks before any draw. `keyID` and `solveBudget` read the manifest's `keyID`
  "swg-key" and `keyBudget` 60. `varietySpec` (scope "r03-g10"): palettes meadow, tidewater, dusk, coral, frost;
  ripple 0.85 … 1.15, glow 0.8 … 1.2, seedSize 0.9 … 1.1.
- An internal `accept(_:target:moves:slack:budget:)` overload lets a test force a solver error (budget 0 →
  `invalidLevel`); the public `accept` passes `workBudget`. `finalEntries` re-solves the rebuilt level so the stored
  `work` is the final level's. `repair` narrows with min(hi, c − 1) or max(lo, c + 1) for the competitor height c.
- `mirror` returns nil for modes of both parities, for an image the level rules refuse and when enumeration shows the
  image inexact; even-mode images negate sockets and thorn bands. A mirror twin can therefore show another idea
  (a negated socket becomes a trough), so the curriculum tests check it against the last band.
- `GardenCurriculumManifest`: `standardSeed` `0x5357_4741_5244_4E31` ("SWGARDN1", research §Tuning),
  `standardShapes` (the data-model table, 2,000 attempts each), `standardAuthored` (10 recipes, checked by
  `checkAuthored` against moves 1 … 60, their own slack, their band's ideas and the seen set, never against the band
  shape: the band-2 trough and band-3 resting-seed recipes have no thorn); a stored contrast or thorn row with a
  negative integer is parsed by an internal `signedInteger` ("-" and a canonical positive number, never "-0").
- The pinned digest `1f954616c5667de765ec9e6b0573be93b16ce2d7c859553aaf1d6a2fa98d0b5b` (94,328 bytes).
