# Contract: Geode Locksmith curriculum and compiler (R03-G25-03)

Proposed files under `Packages/ExperiencesRound03/GeodeLocksmith/Core/`: `GeodeLocksmithCurriculum.swift` and
`GeodeLocksmithCurriculum+Authored.swift`, `GeodeLocksmithCompiler.swift` (all agent A). Every signature below, public
and internal, compiled at analyze in a scratch copy with full bodies and real calls to the shared helpers, in debug and
release: 131 → 198 declarations by `check_public_api.py --packages`, 0 undocumented (research §Analyze compile).
Everything here is proposed until installed. This page is the frozen name list for the three agents; a changed name
goes through the lead.

## Public API (67 new declaration lines, 131 → 198)

```swift
public enum GeodeLocksmithIdea: String, Sendable, Codable, CaseIterable {
    case turn, shift, tilt, lock, pair, thin, shell, crowd, halfturn, hollow      // one case per line in source
}
public struct GeodeLocksmithBandShape: Sendable, Equatable {
    public init(name: String, rings: Int, crystals: [ClosedRange<Int>], offset: ClosedRange<Int>,
                prelocked: ClosedRange<Int>, mostLocked: Int, halfNormal: Int, halfOffset: Int, halfTurn: Int,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: Set<GeodeLocksmithIdea>)
}
public struct GeodeLocksmithRecipe: Sendable, Equatable {
    public init(band: Int, position: Int, idea: GeodeLocksmithIdea, note: String, search: Int)
}
public enum GeodeLocksmithCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)                                  // "id", "shapes", "authored"
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String { "r3-g25.curriculum" }
}
extension GeodeLocksmithCurriculumError: CurriculumFillFailure {}
extension GeodeLocksmithCurriculumError: CurriculumStoreFailure {}
public struct GeodeLocksmithCurriculumManifest: Sendable, Equatable {
    public static let perBand, authoredPerBand, bandCount, maxNoteLength, maxIDLength: Int     // 20, 2, 5, 80, 64
    public init(id: String, seed: UInt64, shapes: [GeodeLocksmithBandShape],
                authored: [GeodeLocksmithRecipe]) throws(GeodeLocksmithCurriculumError)
    public static let standard: GeodeLocksmithCurriculumManifest
}
public struct GeodeLocksmithCurriculumEntry: Sendable, Equatable {
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: GeodeLocksmithLevel, target: GeodeLocksmithState, moves: [GeodeLocksmithEdit],
                moveCount: Int, solutionCount: Int, work: Int, repairs: Int, contrast: GeodeLocksmithContrast,
                idea: GeodeLocksmithIdea?, note: String?, palette: String, variety: [String: Double])
}
public struct GeodeLocksmithCurriculum: Sendable, Equatable {
    public static let schema: Int                           // 1
    public static let resourceName: String                  // "GeodeLocksmithCurriculum"
    public init(id: String, seed: UInt64, entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int])
    public var digest: String { get }
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum
    public static func load() throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum
}
public enum GeodeLocksmithCompiler {
    public static let workBudget: Int                       // GeodeLocksmithSolver.defaultBudget, 20,000
    public static let maxRepairs: Int                       // 3
    public static func accept(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState, moves: ClosedRange<Int>,
                              slack: Int) -> Result<GeodeLocksmithWitness, CurriculumRejection>
    public static func geometryKey(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState) -> String
    public static func ideas(_ level: GeodeLocksmithLevel, witness: GeodeLocksmithWitness) -> Set<GeodeLocksmithIdea>
    public static func compile(_ manifest: GeodeLocksmithCurriculumManifest)
        throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum
    public static func compileBand(_ manifest: GeodeLocksmithCurriculumManifest,
                                   band: Int) throws(GeodeLocksmithCurriculumError) -> [GeodeLocksmithCurriculumEntry]
    public static func compileSlot(_ manifest: GeodeLocksmithCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(GeodeLocksmithCurriculumError)
        -> GeodeLocksmithCurriculumEntry
}
```

Every initializer parameter of the value types is a stored `public let` of the same name and type. `///` docs on every
public declaration give range, determinism and cost. The key and the ideas take the target because the committed level
does not store the hidden state.

## Manifest checks, in order (first bad value named)

The id a slug of 1 … 64 characters (`manifest("id")`); `CurriculumManifestCheck.validate` (5 shapes, 10 recipes);
each shape by `shapeProblem`; each recipe by `recipeProblem(_:index:)`.

- Shape: `name` 1 … 32 characters; `rings` 2 … 3; `crystals` one range per ring, each within 1 … 6 · (ring + 1);
  `offset` within −R … R − 1 (at offset R every crystal is on the cut's side, so no draft is unique); `prelocked`
  within 0 … R − 1; `mostLocked` from the pre-locks' upper bound to R − 1; `halfNormal` 0 … 3; `halfOffset` 0 … R;
  `halfTurn` 0 … 3; `moves` within 1 … 40; `slack` 0 … 10; `attempts` 1 … 10,000; `ideas` not empty.
- Recipe: `band` 0 … 4 and index / 2; `position` 0 … 1 and index mod 2; `note` 1 … 80 characters; `search` 0 … 9,999.

**Reason texts.** A manifest, shape or recipe refusal carries the field's name as written above and nothing else:
"id", "shapes", "authored"; "name", "rings", "crystals", "offset", "prelocked", "mostLocked", "halfNormal",
"halfOffset", "halfTurn", "moves", "slack", "attempts", "ideas"; "band", "position", "note", "search". They are 20.

**Compile-time refusals outside the manifest.** `compileBand` and `compileSlot` with a band outside 0 … 4 throw
`shape(band:reason: "band")`; `compileSlot` with a slot outside 2 … 19 throws `shape(band:reason: "position")`. `entry`
throws `shape(band:reason:)` with "invalidLevel" (no level at the stored budget), "noContrast" or "position" (no
variety record at the index). `placed` throws "position" or "invalidLevel" the same way. The standard manifest reaches
none of them; only the first two have a test.

## Internal surface (`@testable`; used by the agents' tests)

```swift
extension GeodeLocksmithCurriculumManifest {
    static let standardID: String                           // "geode-locksmith"
    static let keyID: String                                // "gl-key"
    static let keyBudget: Int                               // GeodeLocksmithLevel.maxBudget, 40
    static let standardSeed: UInt64                         // 0x0000_8d2e_a7af_d36b
    static let standardShapes: [GeodeLocksmithBandShape]    // spec §Band shapes
    static let standardAuthored: [GeodeLocksmithRecipe]     // +Authored.swift, spec §Authored levels
    static func shapeProblem(_ shape: GeodeLocksmithBandShape) -> String?
    static func recipeProblem(_ recipe: GeodeLocksmithRecipe, index: Int) -> String?
}
extension GeodeLocksmithCurriculum {
    static let idPrefix: String                             // "gl"
    static func digestLine(_ entry: GeodeLocksmithCurriculumEntry) -> String
    static func witness(_ entry: GeodeLocksmithCurriculumEntry) -> GeodeLocksmithWitness      // no certificate
    static func resourceBytes() throws(GeodeLocksmithCurriculumError) -> Data
    static func checkPlaces(_ stored: [StoredEntry]) throws(GeodeLocksmithCurriculumError)    // S3 … S5
    static func target(_ line: String, level: GeodeLocksmithLevel) -> GeodeLocksmithState?    // S8, strict text
    static func isProven(_ entries: [GeodeLocksmithCurriculumEntry]) -> Bool   // verify of each entry, then S12
    struct StoredEdit: Codable, Sendable, Equatable {
        let kind: String                                    // "ring", "cut", "shift"
        let ring, step: Int
        init(_ edit: GeodeLocksmithEdit)
        var edit: GeodeLocksmithEdit? { get }               // nil: no edit
    }
    struct StoredContrast: Codable, Sendable, Equatable { let move: StoredEdit; let reason: String }
    struct StoredEntry: Codable, Sendable {                 // the keys of contracts/catalog-resource.md §Document
        let index, band, world, tier, slot, attempt, moveCount, solutionCount, work, repairs: Int
        let authored: Bool
        let level: StoredJSONValue
        let target, palette: String
        let moves: [StoredEdit]
        let contrast: StoredContrast
        let idea, note: String?
        let variety: [String: Double]
        init(_ entry: GeodeLocksmithCurriculumEntry)
        func entry() throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculumEntry   // S6 … S11, contrast
    }
}
extension GeodeLocksmithCompiler {
    struct GeodeDraft: Sendable, Equatable {
        let rings: Int
        let crystals: [HexCell]                             // row-major
        let hidden: GeodeLocksmithState
        let target: [HexCell]
        let prelocked: [Int]
    }
    struct Repaired: Sendable, Equatable { let locked: [Int]; let rounds: Int }
    struct KeyImage: Encodable, Equatable, Sendable {
        let rings: [[[Int]]]                                // per ring the sorted [q, r] pairs
        let locked: [Int]
        let target: [[Int]]
        let normal, offset: Int
    }
    struct Accepted: Sendable, Equatable {
        let level: GeodeLocksmithLevel                      // "gl-key" at budget 40
        let slack: Int
        let witness: GeodeLocksmithWitness
        let repairs, slot, attempt: Int
        func placed(slot: Int, attempt: Int) -> Accepted
    }
    static let startTries: Int                              // 16
    static let authoredSeedBase: UInt64                     // 1_000
    static let probeSeedBase: UInt64                        // 0x2503: attempt k of band b draws from
                                                            // derive(0x2503 ^ (b + 1), k)
    static func draft(_ shape: GeodeLocksmithBandShape,
                      random: inout SeededRandom) -> Result<GeodeDraft, CurriculumRejection>
    static func openings(_ draft: GeodeDraft, locked: [Int]) -> [[Int]]        // the exact counter
    static func repaired(_ draft: GeodeDraft, mostLocked: Int) -> Result<Repaired, CurriculumRejection>
    static func started(_ draft: GeodeDraft, locked: [Int], shape: GeodeLocksmithBandShape,
                        random: inout SeededRandom) -> GeodeLocksmithState?    // nil: noStart
    static func build(_ draft: GeodeDraft, locked: [Int], start: GeodeLocksmithState, id: String,
                      budget: Int) throws(GeodeLocksmithError) -> GeodeLocksmithLevel
    static func finish(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState, shape: GeodeLocksmithBandShape,
                       band: Int, seen: Set<String>) -> Result<GeodeLocksmithWitness, CurriculumRejection>
    static func normalImage(_ index: Int, under symmetry: HexSymmetry) -> Int
    static func keyImage(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState,
                         symmetry: HexSymmetry) -> KeyImage
    static func seenKeys(of entry: GeodeLocksmithCurriculumEntry) -> [String]  // key, "gl-key" fingerprint
    static func introduction(of idea: GeodeLocksmithIdea) -> Int               // 0 … 4
    static func candidate(_ shape: GeodeLocksmithBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection>
    @discardableResult
    static func checkAuthored(_ recipe: GeodeLocksmithRecipe, index: Int, manifest: GeodeLocksmithCurriculumManifest,
                              seen: inout Set<String>) throws(GeodeLocksmithCurriculumError) -> Accepted
    static func compile(_ manifest: GeodeLocksmithCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum
    static func compileDetailed(_ manifest: GeodeLocksmithCurriculumManifest, band: Int)
        throws(GeodeLocksmithCurriculumError) -> (entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int])
    static func varieties(_ manifest: GeodeLocksmithCurriculumManifest) -> [LevelVariety]     // 100 records
    static func entry(_ manifest: GeodeLocksmithCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      idea: GeodeLocksmithIdea?, note: String?, varieties: [LevelVariety])
        throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculumEntry
    static func placed(_ entry: GeodeLocksmithCurriculumEntry, manifest: GeodeLocksmithCurriculumManifest,
                       index: Int) throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculumEntry
    static func rebuilt(_ level: GeodeLocksmithLevel, id: String, budget: Int) -> GeodeLocksmithLevel?
    static let varietySpec: VarietySpec                     // scope "r03-g25", spec clarify Q5
}
```

The test files share these types and names:

```swift
struct ProbeRange: Sendable, Equatable, CustomTestStringConvertible {
    let band: Int                                           // band index 0 … 4
    let attempts: Int                                       // CI mode 100, 100, 100, 40, 40; full mode 1,000 each
    let expected: [String: Int]?                            // "accepted" and every rejection count; nil in CI mode
}
struct RecompileRange: Sendable, Equatable, CustomTestStringConvertible {
    let band: Int                                           // band index 0 … 4
    let authored: [Int]                                     // authored positions, a subset of [0, 1]
    let slots: ClosedRange<Int>                             // generation slots within 2 … 19
}
extension GeodeLocksmithCurriculumTests {
    static let stored: Result<GeodeLocksmithCurriculum, GeodeLocksmithCurriculumError>        // decoded once
    static let modelDigest: String                          // "e18d068d…", 64 digits
    static let pinnedDigest: String                         // "RECORD" until the lead writes it
    static func checkDigest(_ actual: String, pinned: String)          // prints; fails only against a written pin
}
```

The seven recompile ranges: band indices 0, 1 and 2 with [0, 1] and slots 2 … 19; band indices 3 and 4 each with [0, 1]
and slots 2 … 10, and with [] and slots 11 … 19.

Three facts the bodies depend on. The shared repair loop returns only the recipe, so the closure of `repaired` counts
the rounds itself and keeps the last openings. `candidate` does not know its slot or attempt: the filler does, and
`placed(slot:attempt:)` writes them. `accept` passes `certified: certificate != nil` and largest budget `keyBudget`.

## Draw order (normative; every range is drawn, also a range of one value)

| Step | Draws | Range |
|---|---|---|
| 1 | per ring index 0 … R − 1: the crystal count, then that many cells | `crystals[ring]`; index into the ring's unused cells, `HexCell.ring(ring + 1)` order |
| 2 | per ring: the hidden turn | 0 … 5 |
| 3 | the hidden normal | 0 … 5 |
| 4 | the hidden offset | `offset` |
| 5 | the pre-lock count, then that many rings | `prelocked`; index into the unlocked rings ascending |
| 6 | the start, after the repair (which draws nothing) | `CurriculumDraw.start`: per try one shift per variable, normal, offset, free rings inside out |

An empty target is refused `invalidLevel` after step 5. The first drafts of slot 2, attempt 0 take 14, 12, 16, 23 and
25 draws in bands 1 … 5; the compiler tests compare them field by field:

| Band | Crystals (row-major) | Hidden | Target | Draws |
|---|---|---|---|---|
| 1 | 1.-2 2.-2 -1.-1 1.-1 2.-1 1.0 0.1 | 33/1/1 | 0.-1 -1.0 -2.1 -1.1 -2.2 -1.2 | 14 |
| 2 | 2.-2 0.-1 -1.0 1.1 -1.2 | 34/0/0 | -2.0 0.1 | 12 |
| 3 | 0.-2 1.-2 -1.0 1.0 2.0 -1.1 0.1 1.1 -2.2 | 25/4/0 | 2.-2 1.-1 2.-1 -1.1 0.2 | 16 |
| 4 | 0.-3 2.-3 3.-3 -1.-1 0.-1 2.-1 -2.0 1.0 0.1 -3.2 -1.2 -2.3 -1.3 0.3 | 430/2/0 | 0.-3 2.-3 3.-3 1.-2 0.-1 1.-1 2.0 | 23 |
| 5 | 0.-3 3.-3 1.-2 2.-2 1.-1 2.-1 1.0 2.0 3.0 -3.1 -1.1 2.1 -2.2 -3.3 -2.3 -1.3 | 252/5/2 | -1.-2 0.-2 1.-2 2.-2 -2.-1 -1.-1 0.-1 3.0 -1.1 0.1 -3.2 0.2 -3.3 0.3 | 25 |

## Counter, repair, start

- `openings`: the odometer over [normal 6, offset 2R + 1, free rings 6 each], the last variable fastest; a state opens
  when `GeodeLocksmithGeode.keyCells(rings:crystals:state:)` (:374) judged by `judgement(key:target:)` (:386) is
  `.solved`. Vectors are domain indices (offset index = offset + R), locked rings at their hidden turns.
  The plain oracle needs a level, and a level refuses a solved start, so its **carrier** starts at turns 0, normal 0,
  offset R: there every crystal is on the cut's side, so the key holds all crystals and is unsolved unless the target
  holds all of them. In that case the carrier starts at offset −R, where not every crystal is in the key. Such drafts
  are common: 6, 5, 1, 1 and 1 of the first 45, 45, 45, 16 and 16. The start does not enter the count.
- `repaired`: `CurriculumRepair.repaired` with `maxRounds` 3; the probe is `.settled` at one opening, else
  `.ambiguous(goal: hidden vector, solutions: openings)`. The repair returns nil when the locks reached `mostLocked`,
  fewer than two rings are free or the competitor agrees with the hidden turns on every free ring; else it locks the
  free ring where they differ that leaves the fewest openings, the inner ring on a tie.
- `started`: half widths [halfNormal, halfOffset, halfTurn for each free ring]; the distance is the sum over
  `RingTurns.costRows(from: hidden vector, sizes:, wraps: [true, false, true …])`; the offset index wraps in the draw
  and is measured as a line, exactly as the shared draw and the model do.

## `finish`, in order

`accept` (`GeodeLocksmithSolver.solve` at `workBudget`, then `CurriculumAcceptance.accept` with `certified`, `unique`,
`targetMatches`, the band's moves, slack, largest budget 40, and `GeodeLocksmithReplay.verify` on the level rebuilt at
budget moves + slack) → `untaught` (`CurriculumIdeas.isTaught`) → `duplicate` (key or "gl-key" fingerprint in `seen`).

Rejection reasons: invalidLevel, ambiguous, noStart, trivial, unsolvable, undecided, uncertified, targetFails,
outOfBand, overBudget, noContrast, unverified, untaught, duplicate. Seen in the model's 5,000 probe attempts: ambiguous,
untaught, invalidLevel, noStart only. Constructed cases reach `unsolvable` (cx-cleave), `unverified` (cx-flag),
`targetFails` (another target), `outOfBand` (another range), `overBudget` (a slack above 40 − moves) and `duplicate`.
Four reasons cannot occur and are asserted absent with their argument: `trivial` (a level refuses a solved start),
`undecided` (at most 10,885 nodes against 20,000), `uncertified` (at most 9,072 entries against 65,536) and
`noContrast` (uniqueness is checked first, and every edit from a unique target fails to open).

## Geometry key

`CanonicalJSON.leastFingerprint` over `HexSymmetry.all`. Image g: every ring's crystals placed at the target
(`GeodeLocksmithGeode.placed`), mapped by `g.apply` and sorted row-major; the locked ring indices; the target cells
mapped and sorted; the target normal by `normalImage`; the target offset. `normalImage` is the index in
`GeodeLocksmithGeode.normals` of `g.formImage` of that normal (n + turns, or 2 − n + turns when mirrored, mod 6).

## Authored check

`candidate` at `derive(derive(S, 1000 + index), search)` with the band's seen set. A rejection gives
`recipe(index:reason:)` with that reason; a level without the recipe's idea, or at position 0 with the band's second
idea (the idea of the band's position-1 recipe), gives `recipe(index:reason: "idea")`. Cases from the model (its
`authored_refusals.py`): recipe 6 at search 0 (shell with crowd) and recipe 9 at search 0 (no hollow ring) give "idea";
recipe 2 at 0 "untaught" and at 3 "ambiguous".

## Tests (one owner per file; plain loops, explicit types)

| File (`GeodeLocksmith/CoreTests/`) | Owner | Content |
|---|---|---|
| `GeodeLocksmithCompilerTests.swift` | B | `hexSymmetryHasTheContractSignatures` (typed references to the nine members, contract hex-symmetry.md §Proof of the signatures); first drafts of all bands; drafts inside their shape; draw counts by generator equality; `openings` against `allStates` with `GeodeLocksmithPlain.judgeText` on sampled drafts and on the committed fixtures; repair choice and tie; start distance; counterexamples 1, 1b, 2, 3a, 3b, 3c, 3d; the ten reachable rejection reasons (four from drawn attempts, six constructed) and the four excluded ones; key images against a hand-written map, key invariance under all twelve images and under a re-based ring; gl-041 turned by 2 and mirrored, through `finish` with band index 2's shape: `duplicate` at band index 2, `untaught` at band index 1; with band index 1's own shape `outOfBand` (4 moves); ideas, one constructed case each; authored refusals; `compileSlot` with band 5, slot 1 and slot 20 |
| `GeodeLocksmithProbeTests.swift` | B | `probe(range:)` (in full mode its counts asserted equal to the model's row), `writeCurriculum`, `probeCompileTimeOfTheCatalog`, `unfillableBandIsExhausted` (band index 0 with one attempt: `exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])`) |
| `GeodeLocksmithCurriculumTests.swift` | C | counts, order, medians, shapes, witnesses, worlds, tiers, variety, manifest refusals (each of the 20 named fields: 3 manifest, 13 shape, 4 recipe), the standard recipes' ideas equal to §Ideas in order and each shape's ideas equal to `introduction(of:)` ≤ band, the ideas of all 100 levels taught, the authored tags with position 0's missing idea, and the facts the ten notes state (which ring turns, the locked inner ring, 2 crystals in the key, 3 rings, 14 crystals with 9 in the key, the half turn, the inner ring outside the target cut and inside the start cut), digest pin, round trip, 34 tampers, `loadTimeIsPrinted` (`PROBE load`, not asserted), the seed and the rejection sum, `rangeIsUniqueAndProven(band:)`, distinct keys and fingerprints |
| `GeodeLocksmithOracleTests.swift` | C | per band: `plainCount` 1, `breadthFirst` length = moves and end state = the stored target, `certify` one solved state, shortest = moves |
| `GeodeLocksmithRecompileTests.swift` | C | the seven `RecompileRange` cases byte for byte: `compileSlot` for slots 2 … 19, `checkAuthored` and `entry` for positions 0 and 1; one slot compiled twice; the table covers every entry once |
| `GeodeLocksmithCurriculumPinSetTests.swift` | C | no pin of this gate reads "RECORD"; the digest pin equals the model's `e18d068d…` |

Reused, never copied: `GeodeLocksmithFixtures` (GeodeLocksmithTestFixtures.swift:40, `allStates`), `GeodeLocksmithPlain`
(:244), `GeodeLocksmithSolverFixtures.plainCount` and `breadthFirst` (GeodeLocksmithSolverTests.swift:94). The digest
pin uses a non-failing RECORD helper in `GeodeLocksmithCurriculumTests`, not `checkPin`
(GeodeLocksmithTestFixtures.swift:30), which records an Issue while a pin reads "RECORD".
