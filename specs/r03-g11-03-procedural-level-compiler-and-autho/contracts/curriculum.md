# Contract: Sinewave Sculptor compiler and curriculum (R03-G11-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. Model
files: `StandingWaveGardenCompiler.swift`, `StandingWaveGardenCurriculum.swift`,
`StandingWaveGardenCurriculum+Authored.swift` and their tests (R03-G10-03).

## SinewaveSculptorCurriculum.swift (agent D)

```swift
public enum SculptorIdea: String, Sendable, Codable, CaseIterable {
    case amplitudeDial, phaseDial, void, twoDials, counterRotation, silence, threeDials, windowChain, fourHarmonics,
         practice
}
public struct SculptorRecipe: Sendable, Equatable {
    public let harmonics: [SinewaveSculptorLevel.Harmonic] // frequencies, start values and allowed lists
    public let windows: [SinewaveSculptorLevel.Box]        // in order
    public let voids: [SinewaveSculptorLevel.Box]          // sorted by (xLo, xHi, yLo, yHi)
    public let target: LoopSetting                         // every harmonic's target (fixed dials = start)
    public let slack: Int                                  // 0 … 10
    public let idea: SculptorIdea?
    public let note: String?                               // 1 … 80 characters
    public init(harmonics:windows:voids:target:slack:idea:note:)   // memberwise
    public var start: LoopSetting { get }                  // the harmonics' start values
}
public struct SculptorBandShape: Sendable, Equatable {
    public let name: String                       // 1 … 32 characters
    public let harmonics: ClosedRange<Int>        // within 2 … 6
    public let negative: Bool                     // negative frequencies allowed
    public let silence: Bool                      // 0 allowed in amplitude lists
    public let dials: ClosedRange<Int>            // within 1 … 12
    public let amplitudeList: ClosedRange<Int>    // within 2 … 9
    public let phaseList: ClosedRange<Int>        // within 2 … 8
    public let windows: ClosedRange<Int>          // within 1 … 8
    public let voids: ClosedRange<Int>            // within 0 … 8
    public let halfWidth: ClosedRange<Int>        // within 0 … 64
    public let ideas: Set<SculptorIdea>           // the ideas the band may use (data-model table)
    public let moves: ClosedRange<Int>            // within 1 … 32
    public let slack: Int                         // 0 … 10
    public let attempts: Int                      // 1 … 10,000
    public init(...)                              // memberwise
}
public struct SculptorCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [SculptorBandShape]; public let authored: [SculptorRecipe]
    public init(id:seed:shapes:authored:) throws(SculptorCurriculumError)   // checks in the order below
    public static let standard: SculptorCurriculumManifest  // id "sinewave-sculptor", seed 0x0000621364d4137a
}
public struct SculptorCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let authored: Bool; public let level: SinewaveSculptorLevel; public let target: LoopSetting
    public let moves: [SinewaveSculptorPuzzle.Move]; public let moveCount: Int
    public let changedVariables: Int; public let solutionCount: Int; public let work: Int
    public let contrast: SculptorContrast?; public let idea: SculptorIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                              // memberwise
}
public enum SculptorCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                 // "r3-g11.curriculum"
}
extension SculptorCurriculumError: CurriculumFillFailure {}
extension SculptorCurriculumError: CurriculumStoreFailure {}
public struct SinewaveSculptorCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "SinewaveSculptorCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [SculptorCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }             // CurriculumText.catalogDigest, lines below
    public func encoded() -> Data                 // CurriculumDocument with CanonicalJSON.encoder, then LF
    public static func decode(_ data: Data) throws(SculptorCurriculumError) -> SinewaveSculptorCurriculum
    public static func load() throws(SculptorCurriculumError) -> SinewaveSculptorCurriculum
}
```

`SculptorCurriculumManifest.standardAuthored` (internal static, agent E) lives in
`SinewaveSculptorCurriculum+Authored.swift` as an extension; `standard` reads it.

Manifest checks (in order; the first bad value throws): id slug (`manifest("id")`, `CurriculumText.isSlug`, 64);
then `CurriculumManifestCheck.validate` with bandCount 5 and authoredPerBand 2: 5 shapes (`manifest("shapes")`), 10
recipes (`manifest("authored")`); per shape (`shape(band:reason:)`, reason the field name): name, harmonics, dials,
amplitudeList, phaseList, windows, voids, halfWidth, ideas (no `practice`), moves, slack, attempts
(`CurriculumText.isWithin` their bounds); per recipe (`recipe(index:reason:)`): the level initializer's checks with id
"ss-key" and budget 60 (reason the refused field's reason code, for example "r3-g11.reach"), a target whose amplitudes
and phases lie in the allowed lists and that `SinewaveSculptorLoop.judge` solves ("target"), the start other than the
target ("start"), slack 0 … 10 ("slack"), an idea ("idea"), a note of 1 … 80 characters ("note").

Digest line: `<final level fingerprint> <moveCount> <target.line>`. Decode (`CurriculumDocument.decodeCatalog`):
unreadable → `resource`, schema → `schema(n)`, malformed field or seed → `resource`; per entry a level that the Codable
initializer refuses (noncanonical included), an unknown idea, a move or contrast row that is not [a control id that
`LoopDial(controlID:)` parses to a dial of `SinewaveSculptorLoop.variables(level)`, ±1], a reason text that does not
parse as a failing judgement's `canonicalText` with canonical integers (`missedWindow:<n>` or `voidTouched:<n>,<n>`;
"solved" and "impossible" are refused, a contrast being neither), a move count other than the rows' count, a witness
that does not verify, a world other than index / 10 + 1 or a tier other than the world → `resource`; a stored digest
that differs → `digest`.

## SinewaveSculptorCompiler.swift (agent C)

```swift
public enum SinewaveSculptorCompiler {
    public static let workBudget: Int = 4_000_000          // SinewaveSculptorSolver.defaultBudget
    public static func level(from recipe: SculptorRecipe, id: String,
                             budget: Int) throws(SinewaveSculptorError) -> SinewaveSculptorLevel
    public static func generate(_ shape: SculptorBandShape, random: inout SeededRandom) -> SculptorRecipe?  // D2, D3
    public static func twin(_ level: SinewaveSculptorLevel, target: LoopSetting) -> LoopSetting?             // D2
    public static func outcomeKey(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> [LoopPoint]     // D2
    public static func repair(_ recipe: SculptorRecipe, competitor: LoopSetting) -> SculptorRecipe?          // D4
    public static func accept(_ level: SinewaveSculptorLevel, target: LoopSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SculptorWitness, CurriculumRejection>
    public static func geometryKey(_ level: SinewaveSculptorLevel) -> String                                // D6
    public static func images(_ level: SinewaveSculptorLevel) -> [SinewaveSculptorLevel]                    // D6, 192
    public static func ideas(_ level: SinewaveSculptorLevel) -> Set<SculptorIdea>
    public static func compile(_ manifest: SculptorCurriculumManifest)
        throws(SculptorCurriculumError) -> SinewaveSculptorCurriculum
    public static func compileBand(_ manifest: SculptorCurriculumManifest,
                                   band: Int) throws(SculptorCurriculumError) -> [SculptorCurriculumEntry]
}
```

Internal statics (tests use them through `@testable import`): `maxRepairs` 16, `maxVoids` 8, `keyID` "ss-key",
`idPrefix` "ss", `solveBudget` 60, `drawTries` 64, `startTries` 64, `enumerationLimit` 4,096, `repaired(_:band:)` (the
band's `SculptorBandShape`, since a shape tells whether voids are allowed) `-> Result<SculptorRecipe,
CurriculumRejection>` (through `CurriculumRepair.repaired`), `domainVector(_:_:) -> [Int]?`
(through `CurriculumDraw.indices`), `settings(_:) -> [LoopSetting]` (odometer order), `meetsTarget(_:_:_:) -> Bool`
(a box against the target's 24 closed edges), `candidate`, `checkAuthored`, `compileDetailed`, `introduction(of:) ->
Int`, `varietySpec`.

Rules:

- `level(from:id:budget:)` builds the level from the recipe's harmonics, windows and voids (start values); the target
  is not read.
- `generate` draws as research D2 and D3 (64 drafts; then `CurriculumDraw.start` with 64 tries, wrapping indices);
  nil when the shape does not fit the level ranges (before any draw), when 64 drafts each break a rule, or when no
  start fits. It sets `slack = shape.slack`, `idea = nil`, `note = nil`.
- `outcomeKey` is the lexicographically least of the 24 rotations of `SinewaveSculptorLoop.samples` (points compared
  by (x, y)); `twin` = `CurriculumIdeas.firstTwin(settings(level), target:, key: outcomeKey)`.
- `repair` returns the recipe with a point void at the competitor's first sample that meets no target edge added and
  the voids re-sorted, or nil when the competitor equals the target, has the target's outcome key, has no such sample,
  or the recipe already holds 8 voids.
- `accept`: `judge(target) == .solved` (`targetFails`); `SinewaveSculptorSolver.solve(level, start: nil, budget:
  workBudget)` (a thrown `SculptorSolverError` is `invalidLevel`); then `CurriculumAcceptance.accept` with the witness
  of `.solved` (nil for the other kinds), the summary of clarify Q2, `largestBudget: 60` and `replays` =
  `SinewaveSculptorReplay.verify` on the level rebuilt with budget `witness.moveCount + slack` (`false` when the
  rebuild throws).
- Candidate step: generate (`noCandidate`), build (`invalidLevel`), `repaired` (bands whose shape allows no void
  reject at the first ambiguous probe), rebuild, accept, ideas (`untaught` through `CurriculumIdeas.isTaught`), seen
  key or fingerprint (`duplicate`); the candidate is `CurriculumCandidate(value:, order: moveCount, fingerprint:
  "ss-key" level fingerprint, key: geometryKey)`.
- Authored: the same checks with moves 1 … 60, the recipe's own slack and no repair (a recipe with more than one
  solving setting fails as `ambiguous`), the idea check against its band, and the seen check; a failure throws
  `.recipe(index:reason:)` with the rejection key.
- Assembly: `CurriculumBandAssembly.assemble(...)` per band; `finalEntries` rebuilds each level with id
  `CurriculumText.levelID(prefix: "ss", index:)` and budget `moveCount + slack`, and adds world, tier, palette and
  variety (`LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`); `compile` =
  `CurriculumBandAssembly.joinBands` over `compileDetailed` with `geometryKey`.

Idea use: `amplitudeDial` an adjustable amplitude; `phaseDial` an adjustable phase; `void` at least one void;
`twoDials` 2 or more adjustable dials; `counterRotation` a negative frequency; `silence` an allowed amplitude list
holding 0; `threeDials` 3 or more adjustable dials; `windowChain` 5 or more windows; `fourHarmonics` 4 or more
harmonics. Introduction (0-based band): `amplitudeDial`, `phaseDial` 0; `void`, `twoDials` 1; `counterRotation`,
`silence` 2; `threeDials`, `windowChain` 3; `fourHarmonics` 4 (and the `practice` tag).

Geometry key: research D6 (`CanonicalJSON.leastFingerprint` over the key text of the 192 `images`, harmonics sorted by
frequency, voids sorted, windows in order). `images` returns the level itself first.

## Tests (one band per test case; agents C and D; the probe is the lead's)

- `SinewaveSculptorCompilerTests` (agent C): the three spec counterexamples as fixed levels with the spec's numbers
  (1: the two settings' samples renumbered by one, 2 solutions with point windows, `trivial` from (1, 2), `twin`
  finds (6, 2; 1, 2); 2: identical samples at amplitude 0, 2 solutions, `twin` finds the phase-4 setting; 3: 1
  solution at 4 steps, its quarter-turn image 1 solution (6, 3; 8, 11) at 4 steps, different fingerprints, equal
  geometry keys); every image of a level agrees setting by setting under the maps of D6; generation determinism
  (same seed, same recipe); `generate` never returns a draft with a twin; band 1 draws no void; every aimed void
  refutes a setting the windows alone accept and meets no target edge; `accept`'s pre-solve check and one case per
  verdict reason reachable from a real level; the key's invariance under void reorder, a quarter turn, the reflection
  and a renumbering; `ideas` for one level per idea.
- `SinewaveSculptorCurriculumTests` (agent D): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1; brute force with `physicalJudge` and `certify`
  on every level; fingerprints and keys distinct; authored first with their ideas and notes; ideas in order; move
  counts non-decreasing within a band's generated levels and medians strictly rising; world and tier; digest pinned
  ("RECORD" first); resource equals a fresh compile per band (`VC_WRITE_CURRICULUM` writes it); another seed changes
  generated levels only; at least 6 manifest refusals; one exhausted band (attempts 1) with its index and counts;
  decode refusals (schema 2, digest, noncanonical level, bad row, bad world); seeds 0 and `UInt64.max` accepted; a
  quarter-turned, reflected, renumbered and void-reordered copy of a catalog level refused as `duplicate`.
- `SinewaveSculptorProbeTests` (lead): research D8.
