# Contract: Color Vaults compiler and curriculum (R03-G16-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters. Everything here is a
proposal until built; names of internal helpers may change, public names may not without an analyze note. The game
module `ColorVaultsCore` is outside the VisualCore API baseline (as `InterferenceOrchardCore`), so these public
declarations change no baseline; `documented-api` checks their `///` docs. Model
files: `InterferenceOrchardCompiler.swift`, `InterferenceOrchardCurriculum.swift`,
`InterferenceOrchardCurriculum+Authored.swift`, `InterferenceOrchardProbeTests.swift` and their tests (R03-G15-03).

Name check (2026-12-25, `grep -rw` over every `*.swift` in `Packages/`): none of `ColorVaultsCompiler`,
`ColorVaultsCurriculum`, `VaultIdea`, `VaultRecipe`, `VaultBandShape`, `VaultCurriculumManifest`,
`VaultCurriculumEntry`, `VaultCurriculumError`, `ColorVaultsCompilerTests`, `ColorVaultsCurriculumTests` or
`ColorVaultsProbeTests` exists. The existing `VaultTarget` (a chamber's target) and `VaultSetting` are reused, never
redeclared; the recipe's chamber targets are a plain `[Int]` in the level's stored form for that reason.

## ColorVaultsCurriculum.swift (agent B)

```swift
public enum VaultIdea: String, Sendable, Codable, CaseIterable {
    case hue, wrap, nest, pinned, pair, shade, clash, leak, trio, crowd
}
public struct VaultRecipe: Sendable, Equatable {
    public let parents: [Int]                          // 2 … 12 chambers; parents[0] = −1, others earlier chambers
    public let source: Int                             // 0 … 11
    public let filterStarts: [Int]                     // one per chamber, 0 … 11 (0 for chamber 0 and width 0)
    public let filterWidths: [Int]                     // one per chamber, 0 … 6 (0 for chamber 0)
    public let pinned: [Int]                           // sorted gates; their start equals their target
    public let target: VaultSetting                    // the hidden target, one shift per chamber, entry 0 = 0
    public let targets: [Int]                          // one per chamber: −1 none, 0 … 11 a hue, 12 dark
    public let start: VaultSetting                     // the level's shifts
    public let slack: Int                              // 0 … 10
    public let idea: VaultIdea?
    public let note: String?                           // 1 … 80 characters
    public init(parents:source:filterStarts:filterWidths:pinned:target:targets:start:slack:idea:note:)  // memberwise
}
public struct VaultBandShape: Sendable, Equatable {
    public let name: String                            // 1 … 32 characters
    public let chambers: ClosedRange<Int>              // within 2 … 12
    public let turnable: Int                           // 1 … 4, at most chambers.lowerBound − 1
    public let widths: ClosedRange<Int>                // within 0 … 6
    public let targets: Int                            // drawn target count, 1 … 11
    public let mostTargets: Int                        // targets … 11 (the repair may add up to this)
    public let dark: Bool                              // dark targets may be drawn or added
    public let moves: ClosedRange<Int>                 // within 1 … 24
    public let slack: Int                              // 0 … 10
    public let ideas: Set<VaultIdea>
    public let attempts: Int                           // 1 … 10,000
    public init(name:chambers:turnable:widths:targets:mostTargets:dark:moves:slack:ideas:attempts:)
}
public struct VaultCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20, authoredPerBand = 2, bandCount = 5, maxNoteLength = 80, maxIDLength = 64
    public let id: String; public let seed: UInt64
    public let shapes: [VaultBandShape]; public let authored: [VaultRecipe]
    public init(id:seed:shapes:authored:) throws(VaultCurriculumError)
    public static let standard: VaultCurriculumManifest      // id "color-vaults", seed 0x0000cbccb57a181b
}
public struct VaultCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let slot: Int; public let attempt: Int      // filler position and accepted attempt; authored: 0/1, 0
    public let authored: Bool; public let level: ColorVaultsLevel; public let target: VaultSetting
    public let turns: [DialTurn]; public let moveCount: Int; public let solutionCount: Int; public let work: Int
    public let repairs: Int
    public let contrast: VaultContrast?; public let idea: VaultIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(index:band:world:tier:slot:attempt:authored:level:target:turns:moveCount:solutionCount:work:
                repairs:contrast:idea:note:palette:variety:)
}
public enum VaultCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                      // "r3-g16.curriculum"
}
extension VaultCurriculumError: CurriculumFillFailure {}
extension VaultCurriculumError: CurriculumStoreFailure {}
public struct ColorVaultsCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "ColorVaultsCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [VaultCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }                  // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(VaultCurriculumError) -> ColorVaultsCurriculum
    public static func load() throws(VaultCurriculumError) -> ColorVaultsCurriculum
}
```

Internal (used by agent A's compiler and both agents' tests through `@testable`): `keyID` "cv-key", `keyBudget` 60,
`standardSeed` 0x0000_cbcc_b57a_181b, `standardIdeas` (cumulative per band), `standardShapes` (the spec's band table,
names "first-light", "nested-glass", "twin-gates", "clash-vaults", "grand-vault"; attempts 2,000 each, tuned by the
lead from the probe), `shapeProblem`, `recipeProblem`, `digestLine`, `world(of:)`.
`VaultCurriculumManifest.standardAuthored` lives in `ColorVaultsCurriculum+Authored.swift` (agent B), written from the
spec's table with explicit types and plain initializer calls (no nested-closure literals).

Manifest checks in order: id slug of 1 … 64; `CurriculumManifestCheck.validate` with 5 shapes and 10 recipes; per shape
the first field out of range as reason (name, chambers, turnable, widths, targets, mostTargets, moves, slack, attempts);
per recipe: the level at `start` (id "cv-key", budget 60; reason the level's reason code, for example
"r3-g16.startSolved"); `target` of another length than the level's chambers, an entry outside 0 … 11 or entry 0 not 0
("target"; deliberately not `isBoard`, which would refuse a pinned mismatch as "target" and leave "pinned" unreachable,
as `InterferenceOrchardCurriculum.recipeProblem`); a target that `physicalJudge` does not solve on the built level
("target"); a pinned gate whose start differs from its target ("pinned"); start equal to target ("start"); slack
("slack"); idea nil ("idea"); note nil, empty or over 80 characters ("note"). The "start" check is unreachable for a
recipe whose target solves: such a start solves too, so the level refuses it first with "r3-g16.startSolved" (the tests
expect that code, as `InterferenceOrchardCurriculumTests` does for r3-g15). The twin test is not a manifest check: it
runs in the compiler's authored check (`.recipe(index:reason: "twin")`), so a counterexample manifest can be built and
compiled.

Stored form: spec clarify Q4. Digest line: `<final level fingerprint> <moveCount> <target.line>` over id "color-vaults".
Decode refusals, in order (`decodeCatalog`): unreadable bytes or a missing schema → `resource`; schema other than 1 →
`schema(n)`; a missing or mistyped field or a noncanonical seed → `resource`; per entry a level that
`ColorVaultsLevel.decode` refuses, an unknown idea, a row that is not [gate id of a turnable gate
(`ColorVaultsField.control(_:id:)` not pinned), ±1], a move count other than the rows' count, a target that is not a
board (`ColorVaultsPuzzle(level:).isBoard(_:)`, an instance method), a contrast reason other than the `canonicalText` of
the failing `physicalJudge` of the turned target, a witness that `ColorVaultsReplay.verify` refuses, a slot outside
0 ..< 20, a negative attempt or repair count, a world other than index / 10 + 1 or a tier other than the world →
`resource`; an entry count other than 100, an index other than the position or a band other than index / 20 →
`resource`; a stored digest that differs → `digest`.

## ColorVaultsCompiler.swift (agent A)

```swift
public enum ColorVaultsCompiler {
    public static let workBudget: Int = ColorVaultsSolver.defaultBudget       // 4,000,000
    public static let maxRepairs: Int = 8
    public static func level(from recipe: VaultRecipe, id: String,
                             budget: Int) throws(ColorVaultsError) -> ColorVaultsLevel
    public static func shown(_ recipe: VaultRecipe, _ setting: VaultSetting) -> [Int]
    public static func twin(_ recipe: VaultRecipe) -> VaultSetting?
    public static func generate(_ shape: VaultBandShape,
                                random: inout SeededRandom) -> Result<VaultRecipe, CurriculumRejection>
    public static func screen(_ recipe: VaultRecipe) -> VaultSetting?
    public static func repair(_ recipe: VaultRecipe, competitor: VaultSetting, mostTargets: Int, dark: Bool,
                              offset: Int) -> VaultRecipe?
    public static func accept(_ level: ColorVaultsLevel, target: VaultSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<VaultWitness, CurriculumRejection>
    public static func geometryKey(_ recipe: VaultRecipe) -> String
    public static func ideas(_ level: ColorVaultsLevel, witness: VaultWitness) -> Set<VaultIdea>
    public static func compile(_ manifest: VaultCurriculumManifest)
        throws(VaultCurriculumError) -> ColorVaultsCurriculum
    public static func compileBand(_ manifest: VaultCurriculumManifest,
                                   band: Int) throws(VaultCurriculumError) -> [VaultCurriculumEntry]
    public static func compileSlot(_ manifest: VaultCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(VaultCurriculumError) -> VaultCurriculumEntry
}
```

Rules:

- `level(from:id:budget:)` builds the level at `start` with the recipe's parents, source, filters, pins and chamber
  targets; the hidden target is not read. Throws the level's first refusal (`startSolved` when the start solves).
- `shown` gives, per chamber 0 … n − 1, the hue raw value where lit and 12 where dark: chamber 0 shows
  `HueStep(wrapping: source)` and is lit; chamber k shows hue[parent].adding(shift k) and is lit when its parent is
  lit and the hue is not `isOnArc(from: HueStep(wrapping: filterStarts[k]), width: filterWidths[k])`. A setting
  shorter than the chambers reads the recipe's start for the missing entries (as the field does); never traps. Tested
  equal to `ColorVaultsField.hues` and `lit` on every built level of the fixtures, the catalog and the probe drafts.
- `twin` is `CurriculumIdeas.firstTwin` over the turnable settings in the solver's entry order (pinned gates at their
  target), key `shown(…).dropFirst()`; nil when the target has no twin or the recipe is malformed (lengths differ).
- `generate` follows clarify Q2's draw order (the single source; not restated here) and returns the draft with
  `start = target` and the shape's slack (the start is drawn after the repair), or the first rejection: `twin`, `dark`,
  `crowded`; `invalidLevel` only for a shape the manifest check would refuse (turnable above chambers − 1).
- `screen` (research D3): the first turnable setting other than the target, in the solver's entry order, whose level
  the initializer refuses with `startSolved`; nil when none. The probe calls it only after the target check
  (`targetFails`, `invalidLevel`), so a nil from a malformed recipe never settles it.
- `repair`: clarify Q2; nil when the competitor is not a setting of the recipe, when the targets already number
  `mostTargets`, or when no inner chamber, scanned 1 … n − 1 from `offset` (wrapping), has no target, is allowed (dark
  only with `dark`) and shows something else under the competitor; else that chamber gets its shown value at the
  target (hue, or 12 dark).
- `accept`: `physicalJudge(target) == .solved` on the level (`targetFails`); `ColorVaultsSolver.solve(level, start: nil,
  budget: workBudget)` (a thrown `VaultSolverError` is `invalidLevel`); then `CurriculumAcceptance.accept` with the
  summary of the spec's clarification 4 (certified, unique, target match, moves, contrast), `largestBudget` 60 and
  `replays` = `ColorVaultsReplay.verify` on the level rebuilt with budget moves + slack, the flag kept (refused rebuild:
  `unverified`).
- Candidate: generate, offset `int(0 … n − 2)`, repaired (probe = target check + screen, at most `maxRepairs` rounds,
  rounds counted for `repairs`), n′ `int(shape.moves)` and `CurriculumDraw.start` (sizes 12, half widths 6, 64 tries,
  distance Σ `RingTurns.distance(from:to:count: 12)`, solves = refused with `startSolved`; nil `noCandidate`), build
  (`invalidLevel`), accept, moves == n′ (`turnsMismatch`, a guard that cannot fire for a unique level), ideas (`untaught`), seen (`duplicate`); order =
  moveCount, fingerprint = the "cv-key" level's at budget 60, key = `geometryKey`.
- Authored (`checkAuthored`): twin (`twin`), the "cv-key" level at budget 60 (its reason code), the repair loop with 0
  rounds (target fails: `targetFails`; a second solving setting: `ambiguous`), acceptance with moves 1 … 24 and the
  recipe's slack, the idea check against its band, the seen check; refused with `recipe(index:reason:)`; never
  checked against the band shape.
- `geometryKey` (clarify Q3; research D5): least fingerprint over the as-drawn and hue-reflected canonical trees; a
  gate of width 0 keys filter start 0 in both images after the transform. `CanonicalJSON.leastFingerprint` returns
  `String?`; it is unwrapped with `?? CanonicalJSON.fingerprint(image 0)` (never nil for 2 images; no force unwrap).
- Assembly as in R03-G15-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "cv", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g16"; proposal: palettes "prism", "amber", "glacier", "orchid",
  "ember"; ranges glassSheen 0.85 … 1.15, poolGlow 0.8 … 1.2, tubePulse 0.9 … 1.1); `compile` = `joinBands`
  with key `geometryKey(recipe(of: entry))` alone and position (entry.band, entry.index), as Interference Orchard.
  `compileSlot` runs one generated slot (2 … 19) through `CurriculumBandFiller.fillOne` with the given seen set and
  returns that slot's finished entry at its filler index; `placed(_:manifest:index:)` moves it to the stored index;
  the tests compare it with the stored entry field by field.
- Ideas: `hue` always; `wrap` a witness turn from shift 11 by +1 or from 0 by −1 (replayed from the level's start);
  `nest` a target on a chamber with a turnable gate among its strict ancestors other than chamber 0; `pinned` a pinned
  gate; `pair` 2 or more turnable gates; `shade` a dark target; `clash` a contrast judgement listing a clash; `leak` a
  contrast judgement listing a leak; `trio` 3 turnable gates; `crowd` 6 or more targets. Introduced (band indices
  0 … 4): `hue`, `wrap`; `nest`, `pinned`; `pair`, `shade`; `clash`, `leak`; `trio`, `crowd`.
- Internal, used by agent B's tests through `@testable`: `recipe(of:)` (a recipe from a stored entry: the level's
  fields, `target`, its idea, note and slack = budget − moveCount), `seenKeys(of:)` (key and "cv-key" fingerprint),
  `checkAuthored`, `candidate`, `placed`, `varieties`.

## Tests

- `ColorVaultsCompilerTests` (agent A): the three spec counterexamples with the spec's numbers (1: cx-still has 6
  solutions, cheapest shift 0 two turns away, work 13, certificate 12, contrast g1 −1 `unmatched::1:`; as a recipe
  with hidden target 3, `twin` gives shift 0, `screen` gives 0, `repair` nil, acceptance `ambiguous`; the width-2
  variant 2 solutions, twin 0; 2: `r03-g16-deep` 1 solution in 9 turns, `unverified` at budget 8, accepted at budget
  12 with band 3's moves and slack, `outOfBand` with band 1's; 3: `r03-g16-cx-flag` solved, 5 turns g1 −1,
  `contradictsFlag`, `unverified`, and accepted without the flag); `shown` against the field; `twin` and `screen`
  against the solver's count on 40 generated drafts per band; every key image keeps the solution count and moves;
  generation determinism; `twin`, `dark` and `crowded`; `repair`'s nil paths; `accept`'s checks; `ideas` for one
  level per idea.
- `ColorVaultsCurriculumTests` (agent B): 100 levels in band order; witnesses verify within budget and replay through
  the public play with a commit; certificates re-check to 1 and brute force and `certify` agree on all 100 (brute force:
  `VaultSolverFixtures.brute` over the plain judgement `VaultFixtures.plainJudge` finds exactly the stored target, which
  `physicalJudge` solves; `certify`: uniqueness `.goal`, `FairnessBudget(maxLength: 24)`, `.valid`, one solved state,
  shortest equal to the stored move count); fingerprints and keys distinct; authored first with ideas, notes, moves,
  work and certificates of the spec; ideas in order; moves non-decreasing per band and medians strictly rising; world
  and tier; digest pinned ("RECORD" first, through a non-failing path that prints `PROBE curriculum-digest <value>`, not
  `VaultFixtures.checkPin`, which fails on "RECORD") and the two authored digest lines of the model; resource equals a
  fresh compile (each band one case, one slot per band through `compileSlot`); another seed changes generated levels
  only (band 1 only); seeds 0 and `UInt64.max`; at least 6 manifest refusals; one exhausted band; authored cx-still
  refused `twin`; decode refusals (each of clarify Q4's, entry count, position and band included); authored 6
  hue-rotated, hue-reflected, relabelled and all three: `geometryKey` and "cv-key" `fingerprint` equalities checked
  directly; with a seen set holding authored 6's keys (`seenKeys(of:)`) `checkAuthored` refuses the hue-rotated and
  hue-reflected copies `duplicate` and the relabelled and all-three copies `untaught` (the idea gate comes first,
  amendment I1), their geometry key held (SC-R03G1603-003); every generated entry has moves = its ring distance n′,
  which is why `turnsMismatch` cannot fire for a level with one solution (T-R03G1603-036).
- `ColorVaultsProbeTests` (lead): research §Tuning; the write switch `VC_WRITE_CURRICULUM`.
