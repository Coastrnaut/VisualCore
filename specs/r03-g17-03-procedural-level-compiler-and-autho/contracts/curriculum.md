# Contract: LatticeSymmetry and the Photon Orchard compiler and curriculum (R03-G17-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call (plain `catch`, then `error` is typed). Lines at most 120
characters. Everything here is a proposal until built; names of internal helpers may change, public names may not
without an analyze note. `LatticeSymmetry` is VisualCore API: `check_public_api.py --update` adds exactly the 7 lines
listed below to `docs/api/visualcore-public-api.txt`. The game module `PhotonOrchardCore` is outside the VisualCore
API baseline (`scripts/check_public_api.py` skips `Packages/Experiences*`), so its public declarations change no
baseline; `documented-decls` (`check_public_api.py --packages …/PhotonOrchard --update`) checks their `///` docs and
`documented-api` their naming (analyze F2). Model files: `GridSymmetry.swift` (R03-G12-03) for the lift;
`InterferenceOrchardCompiler.swift`, `InterferenceOrchardCurriculum.swift`,
`InterferenceOrchardCurriculum+Authored.swift`, `InterferenceOrchardProbeTests.swift` and their tests (R03-G15-03) for
the game files.

Name check (2026-12-25, `grep -rlw` over `Packages/` and `Apps/`, every file type): none of `LatticeSymmetry`,
`LatticeSymmetryTests`, `PhotonOrchardCompiler`, `PhotonOrchardCurriculum`, `PhotonCurriculumManifest`,
`PhotonBandShape`, `PhotonRecipe`, `PhotonIdea`, `PhotonCurriculumEntry`, `PhotonCurriculumError`,
`PhotonOrchardCompilerTests`, `PhotonOrchardCurriculumTests` or `PhotonOrchardProbeTests` exists (0 files each). The
existing `PhotonSetting`, `PhotonWitness`, `PhotonContrast` and the test enums `OrchardFixtures`,
`PhotonSolverFixtures` are reused, never redeclared.

## Committed signatures this feature calls (read at 6df995f81)

```swift
// VisualCoreMath
public struct GridPoint: Sendable, Hashable, Codable { public let x: Int; public let y: Int; public let z: Int
    public init(x: Int, y: Int, z: Int) }
extension GridPoint { public func stepped(along axis: LatticeAxis) -> GridPoint?
    public func isInside(size: GridPoint) -> Bool }
public enum LatticeAxis: Int, Sendable, Hashable, Codable, CaseIterable {   // 0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z
    public var unit: GridPoint; public var opposite: LatticeAxis; public func turned(by direction: Int) -> LatticeAxis }
public struct HueStep { public init(wrapping value: Int); public func adding(_ transfer: Int) -> HueStep
    public let rawValue: Int }
public enum RingTurns { public static func distance(from: Int, to: Int, count: Int) -> Int }
// VisualCoreSimulation
public struct SeededRandom { public mutating func int(_ r: ClosedRange<Int>) -> Int }
public enum CurriculumAcceptance {
    public static func accept<Witness>(_ witness: Witness?, kind: CurriculumSolveKind,
        summary: (Witness) -> CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int, largestBudget: Int,
        replays: (Witness) -> Bool) -> Result<Witness, CurriculumRejection> }
public struct CurriculumSolveSummary { public init(kind: CurriculumSolveKind, certified: Bool?, unique: Bool,
    targetMatches: Bool?, moveCount: Int, hasContrast: Bool) }
public enum CurriculumBandAssembly {
    public static func assemble<Value: Sendable, Failure: CurriculumFillFailure>(band: Int, shapeCount: Int,
        perBand: Int, authored: Int, authoredCount: Int, attempts: Int, seed: UInt64, as failure: Failure.Type,
        check: (_ index: Int, _ seen: inout Set<String>) throws(Failure) -> Value,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>)
            -> Result<CurriculumCandidate<Value>, CurriculumRejection>)
        throws(Failure) -> CurriculumBandAssembled<Value>
    public static func joinBands<Entry, Failure: CurriculumFillFailure>(bandCount: Int, as failure: Failure.Type,
        band: (Int) throws(Failure) -> (entries: [Entry], rejections: [String: Int]),
        key: (Entry) -> String, position: (Entry) -> (band: Int, level: Int))
        throws(Failure) -> (entries: [Entry], rejections: [String: Int])   // repeat → .exhausted(…, ["duplicate": 1])
}
public enum CurriculumBandFiller {
    public static func fillOne<Value: Sendable, Failure: CurriculumFillFailure>(band: Int, perBand: Int,
        position: Int, attempts: Int, seed: UInt64, seen: Set<String>, as failure: Failure.Type,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>)
            -> Result<CurriculumCandidate<Value>, CurriculumRejection>) throws(Failure) -> CurriculumSlotFill<Value> }
public struct CurriculumCandidate<Value: Sendable> { public init(value: Value, order: Int, fingerprint: String,
    key: String) }
public enum CurriculumRepair { public static func repaired<Recipe>(_ recipe: Recipe, maxRounds: Int,
    probe: (Recipe) -> Result<CurriculumProbe, CurriculumRejection>,
    repair: (Recipe, _ competitor: [Int]) -> Recipe?) -> Result<Recipe, CurriculumRejection> }
public enum CurriculumProbe { case settled; case ambiguous(goal: [Int], solutions: [[Int]]) }
public enum CurriculumDraw {
    public static func start(target: [Int], sizes: [Int], halfWidths: [Int], moves: ClosedRange<Int>, tries: Int,
        random: inout SeededRandom, distance: ([Int]) -> Int?, solves: ([Int]) -> Bool) -> [Int]?
    public static func competitor(goal: [Int], solutions: [[Int]]) -> [Int]? }
public enum CurriculumIdeas {
    public static func isTaught<Idea: Hashable>(_ ideas: Set<Idea>, band: Int, introduction: (Idea) -> Int) -> Bool
    public static func firstTwin<Setting: Equatable, Key: Equatable>(_ settings: some Sequence<Setting>,
        target: Setting, key: (Setting) -> Key) -> Setting? }
public enum CurriculumManifestCheck { public static func validate<Shape, Recipe, Failure: CurriculumManifestFailure>(
    shapes: [Shape], authored: [Recipe], bandCount: Int, authoredPerBand: Int, as failure: Failure.Type,
    shapeProblem: (Shape) -> String?, recipeProblem: (Recipe) -> String?) throws(Failure) }
extension CurriculumDocument { public static func decodeCatalog<Catalog, Failure: CurriculumStoreFailure>(
    _ data: Data, schema: Int, as failure: Failure.Type, build: (CurriculumDocument<Entry>) throws(Failure) -> Catalog,
    digest: (Catalog) -> String) throws(Failure) -> Catalog }
public enum CurriculumText { public static func isSlug(_ id: String, maxLength: Int) -> Bool
    public static func catalogDigest<Entry>(id: String, entries: [Entry], line: (Entry) -> String) -> String
    public static func levelID(prefix: String, index: Int) -> String
    public static func isWithin(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool
    public static func resourceData(bundle: Bundle, name: String) -> Data? }
extension CanonicalJSON { public static func fingerprint<Value: Encodable>(_ value: Value) -> String
    public static func leastFingerprint<Value: Encodable>(_ images: [Value]) -> String? }   // nil only for []
public enum LevelVarietyPlanner { public static func planCurriculum(_ spec: VarietySpec, seed: UInt64, bands: Int,
    perBand: Int) -> [LevelVariety] }
// PhotonOrchardCore (R03-G17-01/02)
public struct PhotonOrchardLevel {
    public init(version: Int = 1, id: String, size: [Int], emitterCells: [[Int]], emitterDirections: [Int],
        emitterHues: [Int], prismCells: [[Int]], prismShifts: [Int], prismDirections: [Int], pinned: [Int] = [],
        fruitCells: [[Int]], fruitHues: [Int], leafCells: [[Int]] = [], budget: Int,
        certifiedImpossible: Bool = false) throws(PhotonOrchardError)
        // order: version, id, size, emitters, prisms, pinned, fruits, leaves, cells, budget, startSolved
    public static func decode(_ data: Data) throws(PhotonOrchardError) -> PhotonOrchardLevel
    public var latticeSize: GridPoint; public var turnablePrisms: [Int]; public var startSetting: PhotonSetting
    public var settingCount: Int; public var fingerprint: String; public func canonicalData() -> Data }
public struct PhotonOrchardError { public var reasonCode: String }                       // "r3-g17.<code>"
public struct PhotonSetting: Sendable, Hashable, Codable { public var directions: [Int]
    public init(directions: [Int]); public var line: String }
public enum PhotonOrchardField {
    public static let domainSize: Int                                                     // 6
    public static func trace(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, emitter: Int) -> BeamReadout
    public static func readout(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonReadout
    public static func physicalJudge(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonJudgement
    public static func prismID(_ level: PhotonOrchardLevel, control: Int) -> String?
    public static func control(_ level: PhotonOrchardLevel, id: String) -> Int?       // pinned prisms too
    public static func turned(_ level: PhotonOrchardLevel, _ setting: PhotonSetting,
        _ turn: DialTurn) -> PhotonSetting? }
public struct BeamReadout: Sendable, Hashable { public let emitter: Int; public let path: [GridPoint]
    public let hues: [HueStep]; public let finalHue: HueStep; public let end: BeamEnd }
public enum PhotonJudgement { case solved; case unripe(dark: [Int], bruised: [Int], lost: [Int]); case impossible
    public var canonicalText: String }
public struct PhotonOrchardPuzzle: PuzzleRules { public init(level: PhotonOrchardLevel)
    public func isBoard(_ state: PhotonSetting) -> Bool }                                // instance method
public enum PhotonOrchardSolver { public static let defaultBudget: Int                    // 4,000,000
    public static func solve(_ level: PhotonOrchardLevel, start: PhotonSetting? = nil,
        budget: Int = defaultBudget) throws(PhotonSolverError) -> PhotonSolverResult }
public enum PhotonSolverResult { case solved(PhotonWitness); case trivial(PhotonWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?); case undecided(work: Int) }
public struct PhotonWitness { public init(target: PhotonSetting, moves: [DialTurn], changedEntries: Int,
    solutionCount: Int, work: Int, contrast: PhotonContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) }
public struct PhotonContrast { public let move: DialTurn; public let reason: PhotonJudgement }
public enum PhotonOrchardReplay {
    public static func verify(_ level: PhotonOrchardLevel, witness: PhotonWitness) -> Bool
    public static func verifyCertificate(_ level: PhotonOrchardLevel,
        _ certificate: ProductRefutation) throws(RefutationError) -> Int }
```

## LatticeSymmetry.swift (agent C; VisualCoreMath)

```swift
public struct LatticeSymmetry: Sendable, Hashable {
    public let permutation: [Int]                      // a permutation of [0, 1, 2]
    public let reversals: [Bool]                       // 3 flags
    public static let identity: LatticeSymmetry        // ([0, 1, 2], [false, false, false])
    public static func symmetries(of size: GridPoint) -> [LatticeSymmetry]
    public func image(of point: GridPoint, in size: GridPoint) -> GridPoint?
    public func image(of axis: LatticeAxis) -> LatticeAxis
}
```

Rules (spec clarify Q1): no public initializer (a private `init(permutation:reversals:)`), so a non-permutation cannot
exist. `image(of:in:)` returns p′ with p′[j] = size[j] − 1 − p[π(j)] when `reversals[j]`, else p[π(j)]; nil when
`point.isInside(size:)` is false or size[π(j)] ≠ size[j] for some j. `image(of:)` for raw value r, i = r mod 3,
s = (r ≥ 3): the axis j with π(j) = i, raw value j + 3 when s XOR `reversals[j]`, else j. `symmetries(of:)`:
permutations 012, 021, 102, 120, 201, 210 that keep the box, each followed by masks m = 0 … 7 ascending
(m = 4 · rx + 2 · ry + rz); any size accepted. API baseline lines added (exactly 7, as the script normalizes):

```text
VisualCoreMath | struct | public struct LatticeSymmetry: Sendable, Hashable
VisualCoreMath | let | public let permutation: [Int]
VisualCoreMath | let | public let reversals: [Bool]
VisualCoreMath | let | public static let identity: LatticeSymmetry
VisualCoreMath | func | public static func symmetries(of size: GridPoint) -> [LatticeSymmetry]
VisualCoreMath | func | public func image(of point: GridPoint, in size: GridPoint) -> GridPoint?
VisualCoreMath | func | public func image(of axis: LatticeAxis) -> LatticeAxis
```

## PhotonOrchardCurriculum.swift (agent B)

```swift
public enum PhotonIdea: String, Sendable, Codable, CaseIterable {
    case aim, wrap, tint, pinned, pair, leaf, lift, bruise, trio, grove
}
public struct PhotonRecipe: Sendable, Equatable {
    public let size: [Int]                             // 3 sides 1 … 5, 2 … 64 cells
    public let emitterCells: [[Int]]; public let emitterDirections: [Int]; public let emitterHues: [Int]
    public let prismCells: [[Int]]; public let prismShifts: [Int]
    public let pinned: [Int]                           // sorted prism indices; start = target there
    public let fruitCells: [[Int]]; public let fruitHues: [Int]
    public let leafCells: [[Int]]
    public let target: PhotonSetting                   // the hidden target, one direction 0 … 5 per prism
    public let start: PhotonSetting                    // the level's prism directions
    public let slack: Int                              // 0 … 10
    public let idea: PhotonIdea?
    public let note: String?                           // 1 … 80 characters
    public init(size: [Int], emitterCells: [[Int]], emitterDirections: [Int], emitterHues: [Int],
                prismCells: [[Int]], prismShifts: [Int], pinned: [Int], fruitCells: [[Int]], fruitHues: [Int],
                leafCells: [[Int]], target: PhotonSetting, start: PhotonSetting, slack: Int, idea: PhotonIdea?,
                note: String?)
}
public struct PhotonBandShape: Sendable, Equatable {
    public let name: String                            // 1 … 32 characters
    public let sizes: [[Int]]                          // non-empty, each a valid level size
    public let emitters: ClosedRange<Int>              // within 1 … 4
    public let bends: ClosedRange<Int>                 // within 1 … 8
    public let decoys: ClosedRange<Int>                // within 0 … 7; emitters.upper · bends.upper + decoys.upper ≤ 8
    public let foliage: ClosedRange<Int>               // within 0 … 16
    public let turnable: Int                           // 1 … 4
    public let shifts: Bool                            // prisms draw a hue shift (else shift 0, no draw)
    public let mostLeaves: Int                         // foliage.upperBound … 16 (the repair may add up to this)
    public let moves: ClosedRange<Int>                 // within 1 … 12
    public let slack: Int                              // 0 … 10
    public let ideas: Set<PhotonIdea>
    public let attempts: Int                           // 1 … 10,000
    public init(name: String, sizes: [[Int]], emitters: ClosedRange<Int>, bends: ClosedRange<Int>,
                decoys: ClosedRange<Int>, foliage: ClosedRange<Int>, turnable: Int, shifts: Bool, mostLeaves: Int,
                moves: ClosedRange<Int>, slack: Int, ideas: Set<PhotonIdea>, attempts: Int)
}
public struct PhotonCurriculumManifest: Sendable, Equatable {
    public static let perBand: Int = 20
    public static let authoredPerBand: Int = 2
    public static let bandCount: Int = 5
    public static let maxNoteLength: Int = 80
    public static let maxIDLength: Int = 64
    public let id: String; public let seed: UInt64
    public let shapes: [PhotonBandShape]; public let authored: [PhotonRecipe]
    public init(id: String, seed: UInt64, shapes: [PhotonBandShape],
                authored: [PhotonRecipe]) throws(PhotonCurriculumError)
    public static let standard: PhotonCurriculumManifest      // "photon-orchard", 0x0000_35b0_6521_2463
}
public struct PhotonCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let slot: Int; public let attempt: Int      // filler position and accepted attempt; authored: 0/1, 0
    public let authored: Bool; public let level: PhotonOrchardLevel; public let target: PhotonSetting
    public let turns: [DialTurn]; public let moveCount: Int; public let solutionCount: Int; public let work: Int
    public let repairs: Int
    public let contrast: PhotonContrast?; public let idea: PhotonIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: PhotonOrchardLevel, target: PhotonSetting, turns: [DialTurn], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: PhotonContrast?, idea: PhotonIdea?,
                note: String?, palette: String, variety: [String: Double])
}
public enum PhotonCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String { get }              // "r3-g17.curriculum"
}
extension PhotonCurriculumError: CurriculumFillFailure {}
extension PhotonCurriculumError: CurriculumStoreFailure {}
public struct PhotonOrchardCurriculum: Sendable, Equatable {
    public static let schema: Int = 1
    public static let resourceName: String = "PhotonOrchardCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [PhotonCurriculumEntry]
    public let rejections: [String: Int]
    public init(id: String, seed: UInt64, entries: [PhotonCurriculumEntry], rejections: [String: Int])
    public var digest: String { get }                  // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(PhotonCurriculumError) -> PhotonOrchardCurriculum
    public static func load() throws(PhotonCurriculumError) -> PhotonOrchardCurriculum
}
```

Internal (used by agent A's compiler and the tests through `@testable`): `keyID` "po-key", `keyBudget` 60,
`standardSeed` 0x0000_35b0_6521_2463, `standardIdeas` (cumulative per band), `standardShapes` (the spec's band table,
names "first-beam", "tinted-glass", "hedgerow", "canopy", "full-orchard"; attempts 2,000 each, tuned by the lead from
the probe), `shapeProblem`, `recipeProblem`, `digestLine`, `world(of:)`, `moveBounds` 1 … 12, `slackBounds` 0 … 10.
`PhotonCurriculumManifest.standardAuthored` lives in `PhotonOrchardCurriculum+Authored.swift` (agent B), written from
the spec's table (cells, directions and hues as raw integers, target and start as `PhotonSetting`) with explicit types
and plain initializer calls (no nested-closure literals).

### Manifest checks, in order (each reason reachable)

1. id a lowercase slug of 1 … 64 (`manifest("id")`).
2. `CurriculumManifestCheck.validate` with 5 shapes (`manifest("shapes")`) and 10 recipes (`manifest("authored")`).
3. Per shape, in band order, the first field out of range (`shape(band:reason:)`): `name`, `sizes`, `emitters`,
   `bends`, `decoys`, `foliage`, `turnable`, `mostLeaves`, `moves`, `slack`, `attempts` (`shifts` and `ideas` take
   any value). Each is a single-field test with no earlier test implying it, so a shape that is valid but for one
   field reports that field.
4. Per recipe (`recipe(index:reason:)`, `recipeProblem`):
   1. `start` equal to `target` (directions arrays equal) → "start". Checked before the build: built at such a start
      the level would refuse it first with `startSolved` (the target solves), which made "start" unreachable in the
      Interference Orchard order (R03-G16-03 analyze A1). Reachable: authored 1 with start [3].
   2. The level at `start` through `PhotonOrchardCompiler.level(from:id:budget:)`, id "po-key", budget 60 → the
      level's `reasonCode` in its own order (version, id, size, emitters, prisms, pinned, fruits, leaves, cells,
      budget, startSolved). Reachable: a leaf on a fruit's cell → "r3-g17.cells"; a start that is another solving
      setting (the cx-still recipe with start +x, target +y) → "r3-g17.startSolved".
   3. `target` with a direction count other than the level's prism count, or a direction outside 0 … 5 → "target";
      `PhotonOrchardField.physicalJudge(level, target) != .solved` → "target". Deliberately not `isBoard`, which also
      refuses a pinned prism away from its level direction and would make "pinned" unreachable (as
      `InterferenceOrchardCurriculum.recipeProblem`, R03-G16-03 analyze A2). Reachable: authored 3 with a 3-entry
      target; authored 3 with target [3, 0, 0, 5].
   4. A pinned prism whose level direction (the start's) differs from its target direction → "pinned". Reachable:
      authored 3 with start [1, 1, 0, 5] (pinned prism 1's start moved from +x to +y; the level builds, its start
      loses the beam out of the lattice at (0, 3, 0), and the target [4, 0, 0, 5] still solves under
      `physicalJudge`, which reads the target's direction for every prism).
   5. slack outside 0 … 10 → "slack" (authored 1 with slack 11).
   6. idea nil → "idea" (before the note, R03-G16-03 analyze A9).
   7. note nil, empty or over 80 characters → "note".
   The twin test is not a manifest check: it runs in the compiler's authored check (`.recipe(index:reason: "twin")`),
   so the counterexample-1 manifest can be built and compiled (spec US5 scenario 3).

Stored form: spec Q8. Digest line: `<final level fingerprint> <moveCount> <target.line>` over id "photon-orchard".
Decode refusals, in order (`decodeCatalog`; spec clarify Q4): unreadable bytes or a missing schema → `resource`;
schema other than 1 → `schema(n)`; a missing or mistyped field or a noncanonical seed → `resource`; per entry: (1) a
level that `PhotonOrchardLevel.decode` refuses, or a level id other than `CurriculumText.levelID(prefix: "po",
index:)`; (2) an unknown idea; (3) a turn row that does not name a prism (`control(_:id:)`) with direction +1 or −1,
or names a pinned prism (`level.pinned`); (4) a move count other than the rows' count; a target that is not a board
(`PhotonOrchardPuzzle(level:).isBoard(_:)`); (5) a turnable prism whose cell no beam's `path` enters in
`readout(level, target)`; (6) a contrast whose row fails check 3 or whose reason is not the `canonicalText` of the
failing `physicalJudge` of the turned target; (7) a slot outside 0 ..< 20, a negative attempt or repair count, a
solution count other than 1; (8) a witness that `PhotonOrchardReplay.verify` refuses; (9) a world other than
index / 10 + 1 or a tier other than the world → `resource`. Then over the catalog: an entry count other than 100, an
index other than the position, a band other than index / 20, an `authored` other than (index mod 20 < 2), idea and
note not present exactly when authored → `resource`; last a stored digest that differs → `digest`.

## PhotonOrchardCompiler.swift (agent A)

```swift
public enum PhotonOrchardCompiler {
    public static let workBudget: Int = PhotonOrchardSolver.defaultBudget    // 4,000,000
    public static let maxRepairs: Int = 8
    public static func level(from recipe: PhotonRecipe, id: String,
                             budget: Int) throws(PhotonOrchardError) -> PhotonOrchardLevel
    public static func generate(_ shape: PhotonBandShape,
                                random: inout SeededRandom) -> Result<PhotonRecipe, CurriculumRejection>
    public static func twin(_ recipe: PhotonRecipe) -> PhotonSetting?
    public static func screen(_ recipe: PhotonRecipe) -> PhotonSetting?
    public static func repair(_ recipe: PhotonRecipe, competitor: PhotonSetting,
                              mostLeaves: Int) -> PhotonRecipe?
    public static func accept(_ level: PhotonOrchardLevel, target: PhotonSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<PhotonWitness, CurriculumRejection>
    public static func geometryKey(_ recipe: PhotonRecipe) -> String
    public static func ideas(_ level: PhotonOrchardLevel, witness: PhotonWitness) -> Set<PhotonIdea>
    public static func compile(_ manifest: PhotonCurriculumManifest)
        throws(PhotonCurriculumError) -> PhotonOrchardCurriculum
    public static func compileBand(_ manifest: PhotonCurriculumManifest,
                                   band: Int) throws(PhotonCurriculumError) -> [PhotonCurriculumEntry]
    public static func compileSlot(_ manifest: PhotonCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(PhotonCurriculumError) -> PhotonCurriculumEntry
}
```

Rules:

- `level(from:id:budget:)` builds the level at `start` with the recipe's lists; the hidden target is not read. Throws
  the level's first refusal (`startSolved` when the start solves). An internal `build(_:setting:id:budget:)` builds at
  any full setting (the trace level, the screen, the start draw).
- `generate` follows spec clarify Q2 steps 1 … 5 (the single source of the draw order; not restated here) and returns
  the draft with `start = target` and the shape's slack (the start is drawn after the repair), or the first rejection:
  `blocked`, `loop`, `clash`, `sparse`, `targetFails`, `invalidLevel`, `twin`. An internal `draft(_:random:)` returns
  the recipe with its walk record (per beam: cells, hues, final hue, fruit) for the tests; `generate` is its recipe.
- Trace level (internal `traceLevel(_:)`, spec clarify Q3): the recipe's level ("po-key", 60) at the first turnable
  setting, in the solver's entry order (first turnable prism outermost, directions 0 … 5 ascending, pinned prisms at
  their target), that the initializer does not refuse; nil when every setting solves.
- `twin`: nil when the recipe is malformed (lengths differ) or has no twin; the trace level's absence returns the
  first turnable setting other than the target (every setting is a twin); else `CurriculumIdeas.firstTwin` over the
  turnable settings in entry order, key `PhotonOrchardField.readout(traceLevel, setting).beams`. Counterexample 1
  (cx-spare as a recipe, hidden target [3, 3, 2]) gives directions [0, 3, 2] (turnable values [0, 3]).
- `screen` (research D3): the first turnable setting other than the target, in entry order, whose level the
  initializer refuses with `startSolved`; nil when none. The probe calls it only after the target check
  (`targetFails`, `invalidLevel`), so a nil from a malformed recipe never settles it.
- `repair` (research D4): nil when the competitor is not a setting of the recipe, when the trace level is absent, when
  the leaves already number `mostLeaves`, or when no cell on the competitor's traced beams (emitter order, path order)
  is empty and unentered by every beam at the hidden target; else the recipe with that leaf appended to `leafCells`.
- `accept`: `physicalJudge(level, target) == .solved` (`targetFails`); `PhotonOrchardSolver.solve(level, start: nil,
  budget: workBudget)` (a thrown `PhotonSolverError` is `invalidLevel`); then `CurriculumAcceptance.accept` with the
  summary of spec Q4 (certified `witness.certificate != nil`, unique `solutionCount == 1`, target match, moves,
  contrast), `largestBudget` 60 and `replays` = `PhotonOrchardReplay.verify` on the level rebuilt with budget
  moves + slack, the flag kept (refused rebuild: `unverified`).
- Candidate (internal `candidate(_:band:random:seen:)`): generate, repaired (probe = target check + screen, at most
  `maxRepairs` rounds, rounds counted for `repairs`), n′ `int(shape.moves)` and `CurriculumDraw.start` (sizes 6, half
  widths 3, 64 tries, distance Σ `RingTurns.distance(from:to:count: 6)`, solves = refused with `startSolved`; nil
  `noCandidate`), build (`invalidLevel`), accept, moves == n′ (`turnsMismatch`), ideas (`untaught`), seen
  (`duplicate`); order = moveCount, fingerprint = the "po-key" level's at budget 60, key = `geometryKey`.
- Authored (internal `checkAuthored`): twin (`twin`, before any solve), the repair loop with 0 rounds (target fails:
  `targetFails`; a second solving setting: `ambiguous`), the "po-key" level at budget 60 (its reason code),
  acceptance with moves 1 … 12 and the recipe's slack, the idea check against its band (`untaught`), the seen check
  (`duplicate`); refused with `recipe(index:reason:)`; never checked against the band shape.
- `geometryKey` (spec clarify Q5; research D5): least fingerprint over every (symmetry, s, r) image; unwrapped with
  `?? CanonicalJSON.fingerprint(image 0)` (identity, s = 1, r = 0; no force unwrap).
- Assembly as R03-G15-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "po", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g17"; proposal: palettes "dawn", "verdant", "prism", "dusk",
  "aurora"; ranges fruitGlow 0.8 … 1.2, glassSheen 0.85 … 1.15, beamPulse 0.9 … 1.1); `compile` = `joinBands`
  (key `geometryKey` of the entry's recipe, position (band, index)). `compileSlot` runs one generated slot (2 … 19)
  through `CurriculumBandFiller.fillOne` with the given seen set and returns that slot's finished entry at its filler
  index; slot outside 2 … 19 → `.shape(band:reason: "position")`; `placed(_:manifest:index:)` moves it to the stored
  index.
- Ideas (spec §Ideas): `aim` always; `wrap` a witness turn from direction 5 by +1 or from 0 by −1 (replayed from the
  level's start); `tint` a beam that reaches its fruit at `witness.target` with a final hue other than its emitter's;
  `pinned` a pinned prism; `pair` 2 or more turnable prisms; `leaf` a leaf; `lift` a beam whose cells at the target
  (emitter cell included) change z; `bruise` a contrast judgement listing a bruised fruit; `trio` 3 turnable prisms;
  `grove` 3 or more emitters. Introduced (band indices 0 … 4): `aim`, `wrap`; `tint`, `pinned`; `pair`, `leaf`;
  `lift`, `bruise`; `trio`, `grove`.
- Internal, used by agent B's tests through `@testable`: `recipe(of:)` (a recipe from a stored entry: the level's
  lists, `target`, start = the level's directions, its idea, note and slack = budget − moveCount), `seenKeys(of:)`
  (key and "po-key" fingerprint), `checkAuthored`, `candidate`, `placed`, `varieties`, `draft`, `traceLevel`,
  `repaired(_:mostLeaves:)` (the recipe after the repair rounds through `CurriculumRepair.repaired` with `maxRepairs`
  and the rounds made) and `probe` (one round's target check and screen: `settled` or `ambiguous(goal:solutions:)`),
  as InterferenceOrchardCompiler.swift's `repaired` and `probe` (analyze F17).

## Tests

- `LatticeSymmetryTests` (agent C; `Packages/VisualCore/Tests/VisualCoreMathTests/`): the 14 sizes of spec clarify Q1
  (4 × 3 × 1, 5 × 4 × 1, 4 × 3 × 2, 5 × 4 × 3; 3 × 3 × 1, 4 × 4 × 1, 5 × 5 × 1, 3 × 3 × 2, 4 × 4 × 2, 4 × 4 × 3,
  2 × 3 × 2, 1 × 5 × 1; 3 × 3 × 3, 1 × 1 × 1): count 8, 16 or 48; `identity` first, fixing every cell and axis; the
  (permutation, mask) order (3 × 3 × 3 element 8 is (021, 0); 2 × 3 × 2 element 8 is (210, 0)); a bijection on the
  cells; nil outside the box and for an element of another box's list that does not keep this box (102 on 4 × 3 × 1);
  adjacency kept; `image(of: a.opposite) == image(of: a).opposite`; the 6 axis images pairwise distinct; closure of
  every ordered pair (on every cell and axis) within the list; distinct cell maps 8 of 16 on 3 × 3 × 1, 4 × 4 × 1 and
  5 × 5 × 1, 4 of 8 on 4 × 3 × 1 and 5 × 4 × 1. Expectations computed by plain loops in the test, never by the type.
- `PhotonOrchardCompilerTests` (agent A): the three spec counterexamples with the spec's numbers (1: cx-spare 6
  solutions, target [3, 3] two turns away (p1 −1 twice), work 43, certificate 36, contrast p1 +1 `unripe:0::0`; as a
  recipe with hidden target [3, 3, 2], `twin` [0, 3, 2], refused `twin` before any start on the authored path
  (`checkAuthored`, `compileBand`; generated drafts never have a twin, so `generate`'s twin branch is a guard);
  carried on: screen [0, 3, 2], `repair` nil, acceptance `ambiguous`; with prism 1 pinned, no trace level → `twin`;
  2: cx-still 3 solutions,
  target +y two turns away (p0 −1 twice), work 7, certificate 6, contrast p0 +1 `unripe:0::0`; as a recipe with hidden
  target +y the twin test passes, screen +x, `repair` nil, `ambiguous` in every band; 3: cx-flag solved, 1 solution,
  target −y, 3 turns p0 +1, work 7, certificate 6, contrast p0 +1 `unripe:1::1`, `contradictsFlag`, `unverified`;
  accepted without the flag with moves 1 … 12 and slack 3, `outOfBand` with band 1's moves 1 … 2; cx-tight
  `unverified` at budget 2); the walk equals `trace` beam for beam on 20 seeded drafts per standard shape; `twin`
  and `screen` against the solver's count on 20 drafts per band; every key image of authored 8 keeps 1 solution;
  generation determinism; `blocked`, `clash` and `sparse` reached; `repair`'s nil paths; `accept`'s checks; `ideas`
  for one level per idea; the small manifest (research D9): its compilation (catalog = bands, ids, budgets, worlds,
  slots, brute-force uniqueness, `compileSlot` per generated slot of its first band), its rejection report, the
  exhausted band `.exhausted(band: 0, level: 2, rejections:)` (counts sum to 5, keys within {blocked, sparse}), an
  authored refusal, and the cross-band duplicate `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])`.
- `PhotonOrchardCurriculumTests` (agent B): 100 levels in band order; witnesses verify within budget and replay
  through the public play with a commit; certificates re-check to 1; brute force `PhotonSolverFixtures.brute`
  (plain judgement `OrchardFixtures.plainJudge` over `OrchardFixtures.allSettings`) finds exactly the stored target,
  `physicalJudge` solves exactly that setting, and `certify` agrees (uniqueness `.goal`, `FairnessBudget(minLength:
  1, maxLength: max(moveCount, 3 · turnable + 4), maxBranching: 2 · turnable, nodeBudget: FairnessBudget.maxNodes)`,
  `.valid`, one solved state, shortest = moveCount, explored = settingCount) on all 100; every stored level's trace
  at its target ends every beam on a fruit holding its hue; fingerprints and keys distinct; authored first with
  ideas, notes, moves, budgets, contrasts, work and certificates of the spec; ideas in order; moves non-decreasing per
  band and medians strictly rising; world and tier; digest pinned ("RECORD" first, through a non-failing path that
  prints `PROBE curriculum-digest <value>`, not `OrchardFixtures.checkPin`) and the two authored digest lines of the
  model (po-001 begins `db83e4f68c9cafe60196`, ends " 1 3"; po-082 ends " 7 3,2,5"); authored 1's "po-key"
  fingerprint begins `090cc5f4917a1b90`; resource equals a fresh compile (each band one case, one slot per band
  through `compileSlot`); another seed changes generated levels only (band 1 only); seeds 0 and `UInt64.max`; at
  least 6 manifest refusals (each recipe reason above, with the inputs named there); one exhausted band; authored
  cx-spare refused `twin`; decode refusals (each of clarify Q4's, the five added checks on a copy whose digest was
  recomputed, entry count, position, band and authored flag included); authored 8 hue-rotated, hue-reflected,
  mirrored, axis-swapped, relisted and all five: `geometryKey` equal, "po-key" `fingerprint`s pairwise different (7),
  1 solution and 6 moves each, and each copy refused `duplicate` by `checkAuthored` with a seen set holding authored
  8's keys (`seenKeys(of:)`) (SC-R03G1703-003).
- `PhotonOrchardProbeTests` (lead): per standard band the candidate step until 20 acceptances or the attempts are
  spent, printing `PROBE <band> …` (attempts, acceptances, rejections, repairs, moves, work, certificate, trace-level
  builds, key time, seconds); every draft that reaches the trace level checked walk = trace (four equalities per beam,
  no decoy or leaf cell on any path, `physicalJudge` of the hidden target `solved`); asserts only that every band
  accepts at least one candidate; `writeCurriculum` compiles and writes the resource when `VC_WRITE_CURRICULUM` is
  set ("1" names the module resource), else does nothing.
