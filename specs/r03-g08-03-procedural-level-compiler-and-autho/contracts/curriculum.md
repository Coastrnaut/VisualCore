# Contract: shared acceptance verdict, Phase Prism compiler and curriculum (R03-G08-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call. Lines at most 120 characters.

## VisualCoreSimulation addition (agent A, shared, game-free)

```swift
// CurriculumAcceptance.swift
/// The kind of a solver's answer for one curriculum candidate.
public enum CurriculumSolveKind: String, Sendable, Equatable, CaseIterable {
    case solved, trivial, unsolvable, undecided
}
/// A game-free summary of one solve: what the acceptance verdict needs and nothing else.
public struct CurriculumSolveSummary: Sendable, Equatable {
    public let kind: CurriculumSolveKind
    public let certified: Bool?          // nil: the game does not check for a certificate
    public let unique: Bool              // exactly one solving setting
    public let targetMatches: Bool?      // nil: the game does not compare the witness target
    public let moveCount: Int            // the witness's moves, turns or steps
    public let hasContrast: Bool
    public init(kind:certified:unique:targetMatches:moveCount:hasContrast:)   // memberwise
}
/// The acceptance verdict the curriculum compilers shared (research D1).
public enum CurriculumAcceptance {
    public static func verdict(_ summary: CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int,
                               largestBudget: Int, replays: () -> Bool) -> CurriculumRejection?
}
```

Order, the first failure returned as `CurriculumRejection(reason:)`: kind `trivial` → "trivial", `unsolvable` →
"unsolvable", `undecided` → "undecided"; `certified == false` → "uncertified"; `!unique` → "ambiguous";
`targetMatches == false` → "targetFails"; `!moves.contains(moveCount)` → "outOfBand"; `moveCount + slack >
largestBudget` → "overBudget"; `!hasContrast` → "noContrast"; `!replays()` → "unverified"; else nil. `replays` is
called at most once and only when every earlier check passed; for a kind other than `solved` no later field is read.
Tests: each reason and its precedence over every later one, both nil skips, the replay closure not called on an
earlier failure (a counter), the boundaries of `moves` and of the budget sum, determinism.

## Adoptions (agents D and E)

`ColorAlchemySpiresCompiler`, `HarmonicArchipelagoCompiler`, `PrismSymphonyCompiler` (agent D, `targetMatches:
nil`) and `GradientLocksmithCompiler`, `BesselFountainCompiler` (agent E, every check): inside `accept`, the chain
after the solver's result becomes one `CurriculumAcceptance.verdict` call whose summary is built from the game's
result and witness, and whose `replays` closure is the game's existing rebudget-and-verify expression. The pre-solve
checks (`targetFails` on the judgement; a thrown solver error, which four adopters map to `undecided` and Bessel
Fountain to `invalidLevel`) stay as they are. Public API,
resources, error cases, rejection totals and pins unchanged. Ripple Clockwork and Harmonic Helix keep their chains
(research D1).

## PhasePrismCurriculum.swift (agent C)

```swift
public enum PrismIdea: String, Sendable, Codable, CaseIterable {
    case beads, turnBack, trap, fixedChamber, harmonicDial, arm, twoPackets, sharedChamber, wideCrystal, practice
}
public struct PrismRecipe: Sendable, Equatable {
    public let lanes: Int                // 2 … 6
    public let layers: Int               // 1 … 8
    public let chambers: [PrismChamber]  // `phase` is the start phase
    public let packets: [PrismPacket]    // `harmonic` is the start harmonic; beads included
    public let traps: [PrismFacet]       // sorted by (layer, lane)
    public let target: PrismSetting      // every chamber's and packet's target value (fixed ones = start)
    public let slack: Int                // 0 … 10
    public let idea: PrismIdea?
    public let note: String?             // 1 … 80 characters
    public init(...)                     // memberwise
    public var start: PrismSetting { get }   // the chambers' and packets' start values (added in implementation)
}
public struct PrismBandShape: Sendable, Equatable {
    public let name: String              // 1 … 32 characters
    public let lanes: ClosedRange<Int>   // within 2 … 6
    public let layers: ClosedRange<Int>  // within 1 … 8
    public let packets: ClosedRange<Int> // within 1 … 3
    public let dials: ClosedRange<Int>   // adjustable packets, within 0 … 3 (upper ≤ packets.upper)
    public let dialSize: ClosedRange<Int>   // allowed-list sizes of a dial, within 2 … 4
    public let adjustable: ClosedRange<Int> // within 1 … 8
    public let fixed: ClosedRange<Int>   // within 0 … 16
    public let maxArm: Int               // 0 or 3
    public let beads: ClosedRange<Int>   // per packet, within 1 … 8
    public let traps: ClosedRange<Int>   // within 0 … 12
    public let moves: ClosedRange<Int>   // within 1 … 32
    public let slack: Int                // 0 … 10
    public let attempts: Int             // 1 … 10,000
    public init(...)                     // memberwise
}
public struct PrismCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public static let authoredPerBand = 2
    public static let bandCount = 5, maxNoteLength = 80, maxIDLength = 64   // added in implementation
    public let id: String; public let seed: UInt64; public let shapes: [PrismBandShape]
    public let authored: [PrismRecipe]
    public init(id:seed:shapes:authored:) throws(PrismCurriculumError)   // checks in the order below
    public static let standard: PrismCurriculumManifest   // id "phase-prism", spec table, 10 recipes
}
public struct PrismCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let level: PhasePrismLevel
    public let target: PrismSetting; public let moves: [PrismMove]; public let moveCount: Int
    public let changedVariables: Int; public let solutionCount: Int
    public let contrast: PrismContrast?; public let idea: PrismIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                     // memberwise
}
public enum PrismCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String        // "r3-g08.curriculum"
}
extension PrismCurriculumError: CurriculumFillFailure {}
public struct PrismCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "PhasePrismCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [PrismCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }    // spec clarification 4, CurriculumText.catalogDigest
    public func encoded() -> Data        // CurriculumDocument with CanonicalJSON.encoder (research D5)
    public static func decode(_ data: Data) throws(PrismCurriculumError) -> PrismCurriculum
    public static func load() throws(PrismCurriculumError) -> PrismCurriculum   // CurriculumText.resourceData
}
```

Manifest checks (in order): id slug ("id", `CurriculumText.isSlug`, 64); 5 shapes ("shapes"); 10 recipes
("authored"); per shape: name, lanes, layers, packets, dials (upper ≤ packets.upper), dialSize, adjustable, fixed,
maxArm (0 or 3), beads, traps, moves, slack, attempts (`CurriculumText.isWithin` their bounds); per recipe: the level
initializer's checks with id "pp-key" and budget 60 (reason the refused field's reason code), the target a board of
the level (`PhasePrismPuzzle.isBoard`) that the judgement solves ("target"), the start other than the target
("start"), slack, an idea, a note. Decoding re-checks every level with `PhasePrismLevel.decode` and the digest.

## PhasePrismCompiler.swift (agent B)

```swift
public enum PhasePrismCompiler {
    public static let workBudget = 4_000_000
    public static func level(from recipe: PrismRecipe, id: String,
                             budget: Int) throws(PhasePrismError) -> PhasePrismLevel
    public static func generate(_ shape: PrismBandShape, random: inout SeededRandom) -> PrismRecipe?   // research D2
    public static func repair(_ recipe: PrismRecipe, competitor: PrismSetting) -> PrismRecipe?        // research D3
    public static func accept(_ level: PhasePrismLevel, target: PrismSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<PrismWitness, CurriculumRejection>
    public static func geometryKey(_ level: PhasePrismLevel) -> String                 // research D4, mirror included
    public static func ideas(_ level: PhasePrismLevel, witness: PrismWitness) -> Set<PrismIdea>
    public static func compile(_ manifest: PrismCurriculumManifest) throws(PrismCurriculumError) -> PrismCurriculum
    public static func compileBand(_ manifest: PrismCurriculumManifest,
                                   band: Int) throws(PrismCurriculumError) -> [PrismCurriculumEntry]
}
```

Rules: as Bessel Fountain's compiler. `generate` draws the crystal, the target, the beads and the traps under the
twin exclusion of research D2 and then the start (at most 64 draws: phase offsets −2 … 2, harmonic offsets
−⌊|allowed| / 2⌋ … ⌊|allowed| / 2⌋, skipping the target and settings that already solve, the first whose
`PhasePrismCrystal.dialSteps` to the target lies in `shape.moves`); nil when no draw fits. `repair` returns the
recipe with one added bead or trap (research D3) or nil when no facet separates the competitor. The level budget is
moves + slack, capped at 60, so `level(from:id:budget:)` is called twice per accepted candidate (budget 60 to solve,
then the final budget and id). `accept`: the target is a board and the judgement solves it (`targetFails`), then
`PhasePrismSolver.solve(level, budget: workBudget)` (a thrown `PrismSolverError` is `invalidLevel`), then
`CurriculumAcceptance.verdict` with every check, its replay `PhasePrismReplay.verify` on the level with its final
budget. The candidate closure repairs while the solver reports more than one solving setting (at most 16 rounds;
`repair` nil → `ambiguous`), then rejects `untaught` when an idea is not introduced by the band, then `duplicate`
when the fingerprint or the geometry key is already in the filler's `seen` set. A `generate` nil is `noCandidate`, a
refused level `invalidLevel`. Authored levels use the same checks with moves 1 … 60, the idea check included; a
failing authored recipe throws `.recipe(index:reason:)`. The band is assembled by `CurriculumBandAssembly.assemble`
with `as: PrismCurriculumError.self`. `compileBand` depends only on the manifest and the band index, so `compile`
equals the concatenation of its 5 bands and the variety plan; a geometry key repeated across bands throws
`exhausted` with `["duplicate": 1]`.

Geometry key: research D4. Idea use: spec "Ideas" (`beads` always; `turnBack` a witness move of direction −1; `trap`
≥ 1 trap; `fixedChamber` a fixed chamber; `harmonicDial` an adjustable packet; `arm` a chamber with arm ≠ 0;
`twoPackets` ≥ 2 packets; `sharedChamber` a chamber that receives light from 2 packets at the target; `wideCrystal`
6 lanes, ≥ 7 layers or 3 packets). Introduction: band 1 `beads`, `turnBack`; band 2 `trap`, `fixedChamber`; band 3
`harmonicDial`, `arm`; band 4 `twoPackets`, `sharedChamber`; band 5 `wideCrystal` (and the `practice` tag).

## Tests (agents B and C; one band per test case)

- `PhasePrismCompilerTests`: the three spec counterexamples (stacked chambers, dark dial, mirror twin) as fixed
  crystals; generation determinism; every twin-exclusion rule; a repair that adds a bead, one that adds a trap and one
  that finds no facet; `accept`'s pre-solve checks; the geometry key's invariance under reorder and mirror.
- `PhasePrismCurriculumTests`: 100 levels in band order; witnesses verify within budget; certificates re-check to 1;
  brute force and `certify` on levels of at most 4,096 settings; fingerprints and keys distinct; authored first with
  their ideas; ideas in order; move medians strictly rising; digest pinned; resource equals a fresh compile per band;
  at least 6 refusals; one exhausted band; decode refusals (schema, digest, noncanonical level).
