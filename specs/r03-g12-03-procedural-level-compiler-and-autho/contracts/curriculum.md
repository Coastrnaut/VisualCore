# Contract: Neon Mosaic Route compiler and curriculum (R03-G12-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. Model
files: `SinewaveSculptorCompiler.swift`, `SinewaveSculptorCurriculum.swift`,
`SinewaveSculptorCurriculum+Authored.swift` and their tests (R03-G11-03).

## NeonMosaicRouteCurriculum.swift (agent D)

```swift
public enum MosaicIdea: String, Sendable, Codable, CaseIterable {
    case swap, pin, wall, stride, echo, backward, bigBoard, crowd, maze, practice
}
public struct MosaicRecipe: Sendable, Equatable {
    public let rows: Int; public let columns: Int; public let walls: [Int]   // sorted
    public let delta: Int; public let source: Int
    public let target: MosaicArrangement            // one hue per open square, solves
    public let pinned: [Int]                        // sorted, holds the source
    public let start: MosaicArrangement             // the level's hues; pinned hues equal the target's
    public let slack: Int                           // 0 … 10
    public let idea: MosaicIdea?
    public let note: String?                        // 1 … 80 characters
    public init(rows:columns:walls:delta:source:target:pinned:start:slack:idea:note:)   // memberwise
}
public struct MosaicBoardSize: Sendable, Hashable { public let rows: Int; public let columns: Int; public init(...) }
public struct MosaicBandShape: Sendable, Equatable {
    public let name: String                       // 1 … 32 characters
    public let sizes: [MosaicBoardSize]           // 1 … 4 sizes, each 2 … 6
    public let walls: ClosedRange<Int>            // within 0 … 34
    public let deltas: [Int]                      // 1 … 11 values within 1 … 11, strictly ascending
    public let movable: ClosedRange<Int>          // within 2 … 34
    public let extraPins: ClosedRange<Int>        // within 0 … 34
    public let arrangements: Int                  // 1 … 1,000,000
    public let walk: ClosedRange<Int>             // within 1 … 60
    public let moves: ClosedRange<Int>            // within 1 … 50
    public let slack: Int                         // 0 … 10
    public let ideas: Set<MosaicIdea>             // the ideas the band may use (no practice)
    public let attempts: Int                      // 1 … 10,000
    public init(...)                              // memberwise
}
public struct MosaicCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [MosaicBandShape]; public let authored: [MosaicRecipe]
    public init(id:seed:shapes:authored:) throws(MosaicCurriculumError)   // checks in the order below
    public static let standard: MosaicCurriculumManifest  // id "neon-mosaic-route", seed 0x0000c20858c7204b
}
public struct MosaicCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let authored: Bool; public let level: NeonMosaicRouteLevel; public let target: MosaicArrangement
    public let swaps: [CellPair]; public let swapCount: Int; public let solutionCount: Int
    public let work: Int; public let states: Int
    public let contrast: MosaicContrast?; public let idea: MosaicIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                              // memberwise
}
public enum MosaicCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                 // "r3-g12.curriculum"
}
extension MosaicCurriculumError: CurriculumFillFailure {}
extension MosaicCurriculumError: CurriculumStoreFailure {}
public struct NeonMosaicRouteCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "NeonMosaicRouteCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [MosaicCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }             // CurriculumText.catalogDigest, lines below
    public func encoded() -> Data                 // CurriculumDocument with CanonicalJSON.encoder, then LF
    public static func decode(_ data: Data) throws(MosaicCurriculumError) -> NeonMosaicRouteCurriculum
    public static func load() throws(MosaicCurriculumError) -> NeonMosaicRouteCurriculum
}
```

The standard shapes are the spec's band table (names "first-light", "walls-and-strides", "echoes", "big-boards",
"mazes"; attempts 2,000 each). `MosaicCurriculumManifest.standardAuthored` (internal static, agent E) lives in
`NeonMosaicRouteCurriculum+Authored.swift` as an extension; `standard` reads it.

Manifest checks (in order; the first bad value throws): id slug (`manifest("id")`, `CurriculumText.isSlug`, 64);
then `CurriculumManifestCheck.validate` with bandCount 5 and authoredPerBand 2: 5 shapes (`manifest("shapes")`), 10
recipes (`manifest("authored")`); per shape (`shape(band:reason:)`, reason the field name): name, sizes, walls,
deltas, movable, extraPins, arrangements, walk, moves, slack, ideas (no `practice`), attempts; per recipe
(`recipe(index:reason:)`): the level initializer's checks on the start with id "nm-key" and budget 60 (reason the
refused field's reason code, for example "r3-g12.pinned"), a target of one hue per open square that
`physicalJudge` solves with every pinned hue equal to the start's and the same movable hue multiset ("target"), a
start other than the target ("start"), slack 0 … 10 ("slack"), an idea ("idea"), a note of 1 … 80 characters
("note").

Digest line: `<final level fingerprint> <swapCount> <target.line>`. Decode (`CurriculumDocument.decodeCatalog`):
A stored contrast row must be a swap the puzzle allows at the target, and its reason must equal the
`physicalJudge` `canonicalText` of the swapped target (there is no judgement parser).
Unreadable → `resource`, schema → `schema(n)`, malformed field or seed → `resource`; per entry a level that the
Codable initializer refuses (noncanonical included), an unknown idea, a swap or contrast row that is not two square
ids of the level (`NeonMosaicRouteWave.square(_:id:)`) forming an allowed swap, a contrast reason that is not a
failing judgement's `canonicalText`, a swap count other than the rows' count, a target that is not a board of the
level, a witness that does not verify, a world other than index / 10 + 1 or a tier other than the world →
`resource`; a stored digest that differs → `digest`.

## NeonMosaicRouteCompiler.swift (agent C)

```swift
public enum NeonMosaicRouteCompiler {
    public static let workBudget: Int = 4_000_000           // NeonMosaicRouteSolver.defaultBudget
    public static func level(from recipe: MosaicRecipe, id: String,
                             budget: Int) throws(NeonMosaicRouteError) -> NeonMosaicRouteLevel
    public static func generate(_ shape: MosaicBandShape,
                                random: inout SeededRandom) -> Result<MosaicRecipe, CurriculumRejection>  // D2
    public static func route(_ grid: CellGrid, source: Int, length: Int, delta: Int,
                             random: inout SeededRandom) -> [Int]?                                         // D2
    public static func repair(_ recipe: MosaicRecipe, competitor: MosaicArrangement,
                              minimumMovable: Int) -> MosaicRecipe?                                        // D3
    public static func walked(_ recipe: MosaicRecipe, steps: Int,
                              random: inout SeededRandom) -> MosaicRecipe?                                 // G5
    public static func accept(_ level: NeonMosaicRouteLevel, target: MosaicArrangement, moves: ClosedRange<Int>,
                              slack: Int) -> Result<MosaicWitness, CurriculumRejection>
    public static func geometryKey(_ level: NeonMosaicRouteLevel, target: MosaicArrangement) -> String     // D4
    public static func images(_ level: NeonMosaicRouteLevel,
                              target: MosaicArrangement) -> [NeonMosaicRouteLevel]                         // D4
    public static func ideas(_ level: NeonMosaicRouteLevel) -> Set<MosaicIdea>
    public static func compile(_ manifest: MosaicCurriculumManifest)
        throws(MosaicCurriculumError) -> NeonMosaicRouteCurriculum
    public static func compileBand(_ manifest: MosaicCurriculumManifest,
                                   band: Int) throws(MosaicCurriculumError) -> [MosaicCurriculumEntry]
}
```

Internal statics (tests use them through `@testable import`), as built: `maxRepairs` 8, `routeSteps` 2,000, `keyID`
"nm-key", `idPrefix` "nm", `solveBudget` 60, `hueCount` 12; `keyLevel` (the recipe's or a level's target as the
"nm-key" level); route helpers `period`, `refuses`, `shuffledNeighbours`, `drawRegion`; `repaired(_:shape:maxRounds:)`
`-> Result<MosaicRecipe, CurriculumRejection>` (through `CurriculumRepair.repaired`), `probe`, `probeAnswer` (count 1
with a certificate is settled, more is ambiguous, no certificate `uncertified`, `solved` from a target start
`targetFails`, `stranded` and `unsolvable` `unsolvable`), `domainVector(_:_:) -> [Int]?` (through
`CurriculumDraw.indices`); `accept(_:target:moves:slack:budget:)`; `image(_:symmetry:shift:negated:)` and `keyText`;
`introduction(of:) -> Int`, `isTaught`; `Accepted` (recipe and witness), `candidate`, `checkAuthored`,
`compileDetailed`, `finalEntries`, `rebudgeted`, `varietySpec` (scope "r03-g12").

As built: `images` lists image k as symmetry k / 24 of `grid.symmetries`, shift (k / 2) mod 12, negated when k is
odd (image 0 the key level). A route expansion is one square joining the path (the source included); neighbours are
shuffled when a square joins. An entry's `work` is the witness's `searchWork` and `states` its `states`; the final
level is not solved again (the solver reads neither id nor budget). `noContrast` cannot occur for an accepted
candidate (one solution, a start other than the target: some swap from the target fails), and `uncertified` needs a
certificate over 65,536 entries, so both are tested through `probeAnswer` and fixed solver results.

Rules:

- `level(from:id:budget:)` builds the level from the recipe's start hues; the target is not read.
- `route` is the fork-aware randomized depth-first search of research D2 (neighbours shuffled per square, at most
  `routeSteps` expansions); nil when no route of `length` squares is found.
- `generate` draws as research D2 and returns the draft with `start = target`, `slack = shape.slack`, `idea = nil`,
  `note = nil`, or the first rejection (`noRoute`, `movable`, `space`, `targetFails`).
- `repair` returns the recipe with the first movable square (in `NeonMosaicRouteWave.variables` order) whose
  competitor hue differs from the target's added to the pins (sorted), or nil when none differs or fewer than
  `minimumMovable` movable squares would remain.
- `walked` returns the recipe with `start` = `PuzzleReplay.replayed` of `PuzzleWalk.walk` from the target over the
  repaired level's puzzle, or nil when the walk is nil.
- `accept`: `physicalJudge(target) == .solved` (`targetFails`); `NeonMosaicRouteSolver.solve(level, start: nil,
  budget: workBudget)` (a thrown `MosaicSolverError` is `invalidLevel`); kind `solved` with the witness, `trivial`,
  `unsolvable` (also for `stranded`) or `undecided` without; then `CurriculumAcceptance.accept` with the summary of
  spec clarification 4, `largestBudget: 60` and `replays` = `NeonMosaicRouteReplay.verify` on the level rebuilt with
  budget `witness.swapCount + slack` (`false` when the rebuild throws).
- Candidate step: generate, `repaired` (probe: the level with start = target, solved with `workBudget`; `trivial`
  with count 1 and a certificate is settled), walk length from `shape.walk` and `walked` (`walk`), build
  (`invalidLevel`), accept, ideas (`untaught` through `CurriculumIdeas.isTaught`), seen key or fingerprint
  (`duplicate`); the candidate is `CurriculumCandidate(value:, order: swapCount, fingerprint: "nm-key" level
  fingerprint, key: geometryKey)`.
- Authored: the same checks with moves 1 … 60, the recipe's own slack and no repair (more than one solving
  arrangement fails as `ambiguous`), the idea check against its band, and the seen check; a failure throws
  `.recipe(index:reason:)` with the rejection key.
- Assembly: `CurriculumBandAssembly.assemble(...)` per band; `finalEntries` rebuilds each level with id
  `CurriculumText.levelID(prefix: "nm", index:)` and budget `swapCount + slack`, and adds world, tier, palette and
  variety (`LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`); `compile` =
  `CurriculumBandAssembly.joinBands` over `compileDetailed` with `geometryKey`.

Idea use and introduction: spec "Ideas" and research D6. Geometry key: research D4; `images` returns the key level
itself first.

## Tests (one band per test case; agents C and D; the probe is the lead's)

- `NeonMosaicRouteCompilerTests` (agent C): the four spec counterexamples with the spec's numbers (1: the δ-6 snake
  forks at square 0 between 1 and 3, and `route` with δ 6 never returns a route with that adjacency; 2: 2 solutions,
  `repair` pins square 0, then 1 solution; 3: different fingerprints, equal geometry keys, 1 solution at 2 swaps
  each; 4: the 4-swap walk reaches a start the solver solves in 2 swaps to the target); every image of a level has
  the same solution count; generation determinism (same seed, same recipe); every generated target solves and every
  route is Hamiltonian over the open squares; the movable region is connected; `accept`'s pre-solve check and one case
  per verdict reason reachable from a real level; `ideas` for one level per idea.
- `NeonMosaicRouteCurriculumTests` (agent D): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1; brute force with `physicalJudge` and `certify`
  on every level of bands 1 … 4; fingerprints and keys distinct; authored first with their ideas and notes; ideas in
  order; swap counts non-decreasing within a band's generated levels and medians strictly rising; world and tier;
  digest pinned ("RECORD" first); resource equals a fresh compile per band (`VC_WRITE_CURRICULUM` writes it); another
  seed changes generated levels only; at least 6 manifest refusals; one exhausted band (attempts 1) with its index and
  counts; decode refusals (schema 2, digest, noncanonical level, bad swap row, bad world); seeds 0 and `UInt64.max`
  accepted; a quarter-turned copy of a square-board catalog level and a half-turned, reflected, hue-shifted and
  negated copy of a catalog level refused as `duplicate` (SC-R03G1203-003).
- `NeonMosaicRouteProbeTests` (lead): research D8.
