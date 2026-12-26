# Contract: the Wavefront Weaver compiler and curriculum (R03-G18-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call (plain `catch`, then `error` is typed). Lines at most 120
characters. Reconciled with the installed sources on 2026-12-25 (T-R03G1803-037; sources of fb8983bda): every public
declaration of the three source files and every internal name the tests call is given here as installed; a later
change to a public name needs an analyze note. The game module `WavefrontWeaverCore` is outside the VisualCore API
baseline (`scripts/check_public_api.py` skips `Packages/Experiences*`), and nothing is added to VisualCore, so `api`
shows no baseline change; `documented-decls` (`check_public_api.py --packages …/WavefrontWeaver --update`) checks the
`///` of every public declaration and `documented-api` their naming. Model files: `PhotonOrchardCompiler.swift`,
`PhotonOrchardCurriculum.swift`, `PhotonOrchardCurriculum+Authored.swift`, `PhotonOrchardProbeTests.swift` and their
tests (R03-G17-03).

Name check before implementation (2026-12-25, `grep -rlw` over `Packages/` and `Apps/`, every file type): none of
`WavefrontWeaverCompiler`, `WavefrontWeaverCurriculum`, `WeaveCurriculumManifest`, `WeaveBandShape`, `WeaveRole`,
`WeaveRecipe`, `WeaveIdea`, `WeaveCurriculumEntry`, `WeaveCurriculumError`, `WeaveCompilerFixtures`,
`WavefrontWeaverCompilerTests`, `WavefrontWeaverCurriculumTests` or `WavefrontWeaverProbeTests` exists (0 files each).
The existing `WeaveState`, `WeaveMove`, `WeaveWitness`, `WeaveContrast`, `WeaveJudgement` and the test enums
`WeaverFixtures`, `WeaveSolverFixtures` are reused, never redeclared.

## Committed signatures this feature calls (read at 62cfe12b2, unchanged at 0b36abcc3)

```swift
// VisualCoreMath
public struct GridPoint { public init(x: Int, y: Int, z: Int) }
extension GridPoint { public func stepped(along axis: LatticeAxis) -> GridPoint?       // GridPoint+Lattice.swift:13
    public func isInside(size: GridPoint) -> Bool                                      // GridPoint+Lattice.swift:26
    public func manhattanDistance(to other: GridPoint) -> Int? }                       // GridPoint+Distance.swift:14
public enum LatticeAxis: Int, CaseIterable                    // 0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z
public struct LatticeSymmetry: Sendable, Hashable {           // LatticeSymmetry.swift:15
    public let permutation: [Int]; public let reversals: [Bool]
    public static let identity: LatticeSymmetry                                         // :38, the geometry key's
    public static func symmetries(of size: GridPoint) -> [LatticeSymmetry]             // :49, identity first
    public func image(of point: GridPoint, in size: GridPoint) -> GridPoint? }         // :74
extension CyclicProfile { public static func travelIndex(waveNumber: Int, distance: Int,
    offset: Int) -> Int? }                                                             // CyclicProfile+Travel.swift:18
extension RingTurns { public static func wrapped(_ value: Int, count: Int) -> Int }    // RingTurns.swift:53
extension RingTurns { public static func distance(from: Int, to: Int, count: Int) -> Int } // RingTurns.swift:24
public struct DialTurn { public init?(control: Int, direction: Int) }                  // DialTurn.swift:19
// VisualCoreSimulation
public struct SeededRandom: RandomNumberGenerator, Sendable, Equatable {               // SeededRandom.swift:23
    public init(seed: UInt64); public mutating func next() -> UInt64                   // :45
    public mutating func int(_ r: ClosedRange<Int>) -> Int }                           // :61, one draw per call
public enum SeedDerivation { public static func derive(_ seed: UInt64, index: UInt64) -> UInt64 }  // :31
public enum PuzzleWalk { public static func walk<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State,
    steps: Int, random: inout SeededRandom) -> [Rules.Move]? }                         // PuzzleWalk.swift:30
public enum PuzzleReplay { public static func replayed<Rules: PuzzleRules>(_ rules: Rules, moves: [Rules.Move],
    from start: Rules.State) -> Rules.State? }                                         // PuzzleReplay.swift:49
public enum PuzzleValidator { public static func certify<R: PuzzleRules>(_ level: PuzzleLevel<R>,
    rules: R) -> PuzzleCertificate }                                                   // PuzzleValidator.swift:26
public struct PuzzleLevel<Rules> { public init(rulesID: String, start: Rules.State, solution: [Rules.Move],
    uniqueness: PuzzleUniqueness = .none, budget: FairnessBudget, seed: UInt64? = nil) throws(PuzzleError) } // :35
public struct FairnessBudget { public init(minLength: Int = 1, maxLength: Int, maxBranching: Int = 64,
    nodeBudget: Int = 100_000) throws(PuzzleError); public static let maxNodes = 1_000_000 } // PuzzleRules.swift:53
public enum CurriculumAcceptance {
    public static func accept<Witness>(_ witness: Witness?, kind: CurriculumSolveKind,
        summary: (Witness) -> CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int, largestBudget: Int,
        replays: (Witness) -> Bool) -> Result<Witness, CurriculumRejection> }        // CurriculumAcceptance.swift:109
public struct CurriculumSolveSummary { public init(kind: CurriculumSolveKind, certified: Bool?, unique: Bool,
    targetMatches: Bool?, moveCount: Int, hasContrast: Bool) }                         // :35
public enum CurriculumBandAssembly {
    public static func assemble<Value: Sendable, Failure: CurriculumFillFailure>(band: Int, shapeCount: Int,
        perBand: Int, authored: Int, authoredCount: Int, attempts: Int, seed: UInt64, as failure: Failure.Type,
        check: (_ index: Int, _ seen: inout Set<String>) throws(Failure) -> Value,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>)
            -> Result<CurriculumCandidate<Value>, CurriculumRejection>)
        throws(Failure) -> CurriculumBandAssembled<Value>                             // CurriculumBandAssembly.swift:53
    public static func joinBands<Entry, Failure: CurriculumFillFailure>(bandCount: Int, as failure: Failure.Type,
        band: (Int) throws(Failure) -> (entries: [Entry], rejections: [String: Int]),
        key: (Entry) -> String, position: (Entry) -> (band: Int, level: Int))
        throws(Failure) -> (entries: [Entry], rejections: [String: Int]) }             // :95
public enum CurriculumBandFiller {
    public static func fillOne<Value: Sendable, Failure: CurriculumFillFailure>(band: Int, perBand: Int,
        position: Int, attempts: Int, seed: UInt64, seen: Set<String>, as failure: Failure.Type,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>)
            -> Result<CurriculumCandidate<Value>, CurriculumRejection>)
        throws(Failure) -> CurriculumSlotFill<Value> }       // CurriculumBandFiller.swift:221; level seed
                                                             // derive(seed, band · perBand + position), attempt k
                                                             // SeededRandom(derive(levelSeed, k))
public struct CurriculumCandidate<Value: Sendable> { public init(value: Value, order: Int, fingerprint: String,
    key: String) }                                                                      // :24
public struct CurriculumRejection { public let reason: String; public init(reason: String) }   // :33
public enum CurriculumRepair { public static func repaired<Recipe>(_ recipe: Recipe, maxRounds: Int,
    probe: (Recipe) -> Result<CurriculumProbe, CurriculumRejection>,
    repair: (Recipe, _ competitor: [Int]) -> Recipe?) -> Result<Recipe, CurriculumRejection> }  // CurriculumRepair:41
public enum CurriculumProbe { case settled; case ambiguous(goal: [Int], solutions: [[Int]]) }   // :9
public enum CurriculumDraw { public static func competitor(goal: [Int], solutions: [[Int]]) -> [Int]? } // :73
public enum CurriculumIdeas {
    public static func isTaught<Idea: Hashable>(_ ideas: Set<Idea>, band: Int,
        introduction: (Idea) -> Int) -> Bool                                           // CurriculumIdeas.swift:24
    public static func firstTwin<Setting: Equatable, Key: Equatable>(_ settings: some Sequence<Setting>,
        target: Setting, key: (Setting) -> Key) -> Setting? }                          // :45
public enum CurriculumManifestCheck { public static func validate<Shape, Recipe, Failure: CurriculumManifestFailure>(
    shapes: [Shape], authored: [Recipe], bandCount: Int, authoredPerBand: Int, as failure: Failure.Type,
    shapeProblem: (Shape) -> String?, recipeProblem: (Recipe) -> String?) throws(Failure) }    // :28
extension CurriculumDocument { public static func decodeCatalog<Catalog, Failure: CurriculumStoreFailure>(
    _ data: Data, schema: Int, as failure: Failure.Type, build: (CurriculumDocument<Entry>) throws(Failure) -> Catalog,
    digest: (Catalog) -> String) throws(Failure) -> Catalog }                          // CurriculumStore.swift:37
public struct CurriculumDocument<Entry: Codable & Sendable> { public init(schema: Int, id: String, seed: UInt64,
    entries: [Entry], rejections: [String: Int], digest: String)                       // CurriculumDocument.swift:41
    public var seedValue: UInt64; public func encoded(using encoder: JSONEncoder) -> Data }   // :52, :62
public indirect enum StoredJSONValue: Codable, Sendable, Equatable {                    // StoredJSONValue.swift:13
    public init(trustedJSON data: Data) }                                              // :66
public enum CurriculumText { public static func isSlug(_ id: String, maxLength: Int) -> Bool        // :18
    public static func canonicalInteger(_ part: Substring) -> Int?                                   // :33
    public static func catalogDigest<Entry>(id: String, entries: [Entry], line: (Entry) -> String) -> String // :83
    public static func levelID(prefix: String, index: Int) -> String                                // :95
    public static func isWithin(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool       // :103
    public static func resourceData(bundle: Bundle, name: String) -> Data? }                         // :111
public enum CanonicalJSON { public static func data<Value: Encodable>(_ value: Value) throws -> Data }   // :24
extension CanonicalJSON { public static var encoder: JSONEncoder                                     // :16
    public static func fingerprint<Value: Encodable>(_ value: Value) -> String                       // :33
    public static func leastFingerprint<Value: Encodable>(_ images: [Value]) -> String? }            // :51
public enum LevelVarietyPlanner { public static func planCurriculum(_ spec: VarietySpec, seed: UInt64, bands: Int,
    perBand: Int) -> [LevelVariety] }                                                  // LevelVariety.swift:215
public struct ProductRefutation { public let domainSizes: [Int]; public var solutions: [[Int]] }  // :21, :34
// WavefrontWeaverCore (R03-G18-01/02)
public struct WavefrontWeaverError: Error, ReasonCodedError { public let code: Code     // Level.swift:37, :74
    public var reasonCode: String }                                                    // "r3-g18.<code>", :85
public struct WeaveState: Sendable, Hashable, Codable { public let positions: [GridPoint]; public let phases: [Int]
    public init(positions: [GridPoint], phases: [Int]); public var line: String }      // Level.swift:94, :101, :109
public struct WavefrontWeaverLevel {
    public init(version: Int = 1, id: String, size: [Int], wavelength: Int, sourceCells: [[Int]],
        sourcePhases: [Int], anchored: [Int] = [], locked: [Int] = [], rockCells: [[Int]] = [],
        targetCells: [[Int]], forbiddenCells: [[Int]] = [], budget: Int,
        certifiedImpossible: Bool = false) throws(WavefrontWeaverError)                // Level.swift:186
    public static func decode(_ data: Data) throws(WavefrontWeaverError) -> WavefrontWeaverLevel   // :266
    public static let maxBudget: Int; public static let steps: Int                     // 60 (:142), 12 (:148)
    public static let maxSide: Int; public static let minCells: Int; public static let maxCells: Int // 4, 2, 64
    public static let maxSources: Int; public static let maxRocks: Int                 // 4, 16 (:128 … :136)
    public static let maxTargets: Int; public static let maxForbidden: Int             // 8, 8 (:138, :140)
    public static let wavelengths: [Int]                                               // [2, 3, 4, 6, 12] (:150)
    static func point(_ cell: [Int]) -> GridPoint                                      // :347, internal
    public var fingerprint: String; public func canonicalData() -> Data                // :256, :247
    public var latticeSize: GridPoint; public var waveNumber: Int; public var cells: [GridPoint]   // :284 … :297
    public func cellIndex(_ cell: GridPoint) -> Int?; public var startState: WeaveState            // :311, :334
    public func isRock(_ cell: GridPoint) -> Bool }                                    // :341
public struct WavefrontReadout { public var nodes: [GridPoint] }                       // Field.swift:100, :116
public enum WeaveJudgement: Hashable { case woven; case unwoven(missing: [Int], burning: [Int]); case impossible
    public var canonicalText: String }                                                 // Field.swift:126, :138
public enum WeaveMove: Hashable, Codable { case move(source: Int, axis: LatticeAxis); case turn(DialTurn) } // :154
public enum WavefrontWeaverField {
    public static func readout(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WavefrontReadout   // :195
    public static func physicalJudge(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WeaveJudgement // :224
    public static func moves(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> [WeaveMove]          // :246
    public static func applied(_ level: WavefrontWeaverLevel, _ state: WeaveState, _ move: WeaveMove) -> WeaveState?
    public static func domainSizes(_ level: WavefrontWeaverLevel) -> [Int]                               // :290
    public static func state(_ level: WavefrontWeaverLevel, values: [Int]) -> WeaveState?                // :306
    public static func sourceID(_ level: WavefrontWeaverLevel, source: Int) -> String?                   // :346
    public static func source(_ level: WavefrontWeaverLevel, id: String) -> Int? }                       // :354
public struct WavefrontWeaverPuzzle: PuzzleRules { public init(level: WavefrontWeaverLevel)   // Puzzle.swift:18, :32
    public let rulesID: String; public func moves(in state: WeaveState) -> [WeaveMove]      // :26, :42
    public func isBoard(_ state: WeaveState) -> Bool }                                  // :67, instance method
public enum WavefrontWeaverSolver { public static let defaultBudget: Int                // 4,000,000, Solver.swift:157
    public static func solve(_ level: WavefrontWeaverLevel, start: WeaveState? = nil,
        budget: Int = defaultBudget) throws(WeaveSolverError) -> WeaveSolverResult }   // :174
public enum WeaveSolverResult { case solved(WeaveWitness); case trivial(WeaveWitness)
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    case unsolvable(work: Int, certificate: ProductRefutation?); case undecided(work: Int) }   // :134
public struct WeaveWitness { public init(target: WeaveState, moves: [WeaveMove], solutionCount: Int, searchWork: Int,
    states: Int, contrast: WeaveContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)  // :110
    public var moveCount: Int; public var isUnique: Bool; public var work: Int }       // :124, :127, :130
public struct WeaveContrast { public let move: WeaveMove; public let reason: WeaveJudgement
    public init(move: WeaveMove, reason: WeaveJudgement) }                             // :66, :75
public enum WavefrontWeaverReplay {
    public static func actions(for witness: WeaveWitness, in level: WavefrontWeaverLevel)
        -> [WavefrontWeaverAction]                                                     // Replay.swift:61, ends .commit
    public static func verify(_ level: WavefrontWeaverLevel, witness: WeaveWitness) -> Bool              // :82
    public static func verifyCertificate(_ level: WavefrontWeaverLevel,
        _ certificate: ProductRefutation) throws(RefutationError) -> Int }             // :115
```

File names above are abbreviated `WavefrontWeaver<Name>.swift`. Test-side committed helpers: `WeaverFixtures`
(WavefrontWeaverTestFixtures.swift:41) with `checkPin` (:47, fails on "RECORD"; not used for the digest),
`plainJudge` (:280), `plainDepths` (:382), `cxWrap` (:89), `line` (:98), `state` (:174); `WeaveSolverFixtures`
(WavefrontWeaverSolverTests.swift:74) with `cxStrand` (:92), `cxFlag` (:99), `cxTight` (:106), `plainLimit` 65,536
(:82), `placements` (:205), `isSmall` (:215), `plainCount` (:233), `plainNearest` (:257), `step` (:269), `turn`
(:275), `texts` (:293), `contrastText` (:300), `run` (:306), `kind` (:324), `witness` (:335).

## WavefrontWeaverCurriculum.swift (agent B)

```swift
public enum WeaveIdea: String, Sendable, Codable, CaseIterable {
    case tune, slide, rock, detour, shadow, duet, depth, beacon, trio, stride
}
public enum WeaveRole: String, Sendable, Codable, CaseIterable {
    case glider = "g", dial = "d", free = "f", beacon = "b"
    public var isAnchored: Bool { get }                // dial, beacon
    public var isLocked: Bool { get }                  // glider, beacon
}
public struct WeaveRecipe: Sendable, Equatable {
    public let size: [Int]                             // 3 sides 1 … 4, 2 … 64 cells
    public let wavelength: Int                         // 2, 3, 4, 6 or 12
    public let anchored: [Int]; public let locked: [Int]          // sorted source indices
    public let rockCells: [[Int]]; public let targetCells: [[Int]]; public let forbiddenCells: [[Int]]
    public let target: WeaveState                      // the hidden placement: one cell and phase per source
    public let start: WeaveState                       // the level's sources (cells and phases)
    public let slack: Int                              // 0 … 10
    public let idea: WeaveIdea?
    public let note: String?                           // 1 … 80 characters
    public init(size: [Int], wavelength: Int, anchored: [Int], locked: [Int], rockCells: [[Int]],
                targetCells: [[Int]], forbiddenCells: [[Int]], target: WeaveState, start: WeaveState, slack: Int,
                idea: WeaveIdea? = nil, note: String? = nil)
}
public struct WeaveBandShape: Sendable, Equatable {
    public let name: String                            // 1 … 32 characters
    public let sizes: [[Int]]                          // non-empty, each a valid level size
    public let wavelengths: [Int]                      // non-empty, each of 2, 3, 4, 6, 12
    public let patterns: [[WeaveRole]]                 // non-empty, each 1 … 4 roles, not all beacons
    public let rocks: ClosedRange<Int>                 // within 0 … 16
    public let targets: ClosedRange<Int>               // within 1 … 8
    public let forbidden: ClosedRange<Int>             // within 0 … 8
    public let mostTargets: Int                        // targets.upperBound … 8 (the repair may add up to this)
    public let mostForbidden: Int                      // forbidden.upperBound … 8
    public let walk: ClosedRange<Int>                  // within 1 … 60
    public let moves: ClosedRange<Int>                 // within 1 … 12, upperBound ≤ walk.upperBound
    public let slack: Int                              // 0 … 10
    public let ideas: Set<WeaveIdea>
    public let attempts: Int                           // 1 … 10,000
    public init(name: String, sizes: [[Int]], wavelengths: [Int], patterns: [[WeaveRole]], rocks: ClosedRange<Int>,
                targets: ClosedRange<Int>, forbidden: ClosedRange<Int>, mostTargets: Int, mostForbidden: Int,
                walk: ClosedRange<Int>, moves: ClosedRange<Int>, slack: Int, ideas: Set<WeaveIdea>, attempts: Int)
}
public struct WeaveCurriculumManifest: Sendable, Equatable {
    public static let perBand: Int = 20
    public static let authoredPerBand: Int = 2
    public static let bandCount: Int = 5
    public static let maxNoteLength: Int = 80
    public static let maxIDLength: Int = 64
    public let id: String; public let seed: UInt64
    public let shapes: [WeaveBandShape]; public let authored: [WeaveRecipe]
    public init(id: String, seed: UInt64, shapes: [WeaveBandShape],
                authored: [WeaveRecipe]) throws(WeaveCurriculumError)
    public static let standard: WeaveCurriculumManifest       // "wavefront-weaver", 0x0000_48bc_147b_ed29
}
public struct WeaveCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let slot: Int; public let attempt: Int      // filler position and accepted attempt; authored: 0/1, 0
    public let authored: Bool; public let level: WavefrontWeaverLevel; public let target: WeaveState
    public let moves: [WeaveMove]; public let moveCount: Int; public let solutionCount: Int; public let work: Int
    public let repairs: Int
    public let contrast: WeaveContrast                 // required (W6)
    public let idea: WeaveIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: WavefrontWeaverLevel, target: WeaveState, moves: [WeaveMove], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: WeaveContrast, idea: WeaveIdea?,
                note: String?, palette: String, variety: [String: Double])
}
public enum WeaveCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String { get }              // "r3-g18.curriculum"
}
extension WeaveCurriculumError: CurriculumFillFailure {}
extension WeaveCurriculumError: CurriculumStoreFailure {}
public struct WavefrontWeaverCurriculum: Sendable, Equatable {
    public static let schema: Int = 1
    public static let resourceName: String = "WavefrontWeaverCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [WeaveCurriculumEntry]
    public let rejections: [String: Int]
    public init(id: String, seed: UInt64, entries: [WeaveCurriculumEntry], rejections: [String: Int])
    public var digest: String { get }                  // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum
    public static func load() throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum
}
```

Internal (used by agent A's compiler and the tests through `@testable`), as installed:

```swift
extension WeaveCurriculumManifest {
    static let keyID: String = "ww-key"; static let keyBudget: Int        // 60, WavefrontWeaverLevel.maxBudget
    static let maxNameLength: Int = 32
    static let sideBounds: ClosedRange<Int>; static let cellBounds: ClosedRange<Int>      // 1 … 4; 2 … 64
    static let allowedWavelengths: [Int]; static let patternBounds: ClosedRange<Int>      // level's list; 1 … 4
    static let rockBounds: ClosedRange<Int>; static let targetBounds: ClosedRange<Int>    // 0 … 16; 1 … 8
    static let forbiddenBounds: ClosedRange<Int>; static let walkBounds: ClosedRange<Int> // 0 … 8; 1 … 60
    static let moveBounds: ClosedRange<Int> = 1...12; static let slackBounds: ClosedRange<Int> = 0...10
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    static func isLevelSize(_ size: [Int]) -> Bool; static func isPattern(_ pattern: [WeaveRole]) -> Bool
    static func shapeProblem(_ shape: WeaveBandShape) -> String?
    static func recipeProblem(_ recipe: WeaveRecipe) -> String?
    static let standardSeed: UInt64 = 0x0000_48bc_147b_ed29
    static let standardIdeas: [Set<WeaveIdea>]                           // cumulative per band index
    static func pattern(_ letters: String) -> [WeaveRole]; static func patterns(_ list: [String]) -> [[WeaveRole]]
    static let standardShapes: [WeaveBandShape]
    static let standardAuthored: [WeaveRecipe]                           // +Authored.swift
    static func authoredState(_ cells: [[Int]], _ phases: [Int]) -> WeaveState   // +Authored.swift
}
extension WavefrontWeaverCurriculum {
    static let idPrefix: String = "ww"; static let maxRepairs: Int = 8   // W5
    static func world(of index: Int) -> Int; static func band(of index: Int) -> Int
    static func isAuthored(_ index: Int) -> Bool
    static func digestLine(_ entry: WeaveCurriculumEntry) -> String
    static func witness(_ entry: WeaveCurriculumEntry) -> WeaveWitness
    static func resourceBytes() throws(WeaveCurriculumError) -> Data
    static func checkPositions(_ entries: [WeaveCurriculumEntry]) throws(WeaveCurriculumError)
    static func move(source: String, kind: String, value: Int, level: WavefrontWeaverLevel) -> WeaveMove?
    static func hasLegalPairSwap(_ level: WavefrontWeaverLevel, target: WeaveState) -> Bool
    static func contrast(move: WeaveMove, reason: String, target: WeaveState,
                         level: WavefrontWeaverLevel) -> WeaveContrast?
    struct StoredMove: Codable, Sendable, Equatable {                    // unkeyed row [source, kind, value]
        let source: String; let kind: String; let value: Int
        init(source: String, kind: String, value: Int); init(_ move: WeaveMove, level: WavefrontWeaverLevel)
        func value(level: WavefrontWeaverLevel) -> WeaveMove? }
    struct StoredContrast: Codable, Sendable, Equatable { let move: StoredMove; let reason: String }
    struct StoredTarget: Codable, Sendable, Equatable { let cells: [[Int]]; let phases: [Int]
        init(_ state: WeaveState); var state: WeaveState }
    struct StoredEntry: Codable, Sendable {        // the entry's fields; level: StoredJSONValue,
        init(_ entry: WeaveCurriculumEntry)        // target: StoredTarget, moves: [StoredMove],
        func entry() throws(WeaveCurriculumError) -> WeaveCurriculumEntry }   // contrast: StoredContrast, idea: String?
}
```

`standardShapes` is the spec's band table, names "first-ripple", "stepping-stones", "two-voices", "deep-water",
"full-chorus", attempts 2,000 each, unchanged after the probe (research §Tuning). `witness(_:)` is the entry's witness
for `verify`: `searchWork: work`, `states: 0`, `certificate: nil`, `contradictsFlag: false`. `move(source:kind:value:
level:)` is decode check 3 with W1, `hasLegalPairSwap(_:target:)` check 5 (W3), `contrast(move:reason:target:level:)`
check 6 (W4). `WeaveCurriculumManifest.standardAuthored` lives in `WavefrontWeaverCurriculum+Authored.swift` (agent
B): the concatenation of five `private static func authoredBandOne()` … `authoredBandFive()`, written from the spec's
table (cells and phases as raw integers, target and start through `authoredState(_:_:)`) with explicit types and plain
initializer calls (no nested-closure literals).

### Manifest checks, in order (each reason reachable)

1. id a lowercase slug of 1 … 64 (`manifest("id")`; reachable: "Wavefront Weaver").
2. `CurriculumManifestCheck.validate` with 5 shapes (`manifest("shapes")`, 4 shapes) and 10 recipes
   (`manifest("authored")`, 9 recipes).
3. Per shape, in band order, the first field out of range (`shape(band:reason:)`): `name`, `sizes`, `wavelengths`,
   `patterns`, `rocks`, `targets`, `forbidden`, `mostTargets`, `mostForbidden`, `walk`, `moves`, `slack`, `attempts`
   (`ideas` take any value). Each is a single-field test with no earlier test implying it, so a shape that is valid
   but for one field reports that field (for example wavelength 5, pattern [beacon], walk 0 … 3, moves 1 … 4 with
   walk 1 … 3).
4. Per recipe (`recipe(index:reason:)`, `recipeProblem`):
   1. `start == target` → "start" (checked before the build, which would otherwise refuse it first with
      `startSolved`). Reachable: authored 1 with start (0,0,0) p10.
   2. The level at `start` through `WavefrontWeaverCompiler.level(from:id:budget:)`, id "ww-key", budget 60 → the
      level's `reasonCode` in its own order (version, id, size, wavelength, sources, anchored, locked, rocks, targets,
      forbidden, cells, budget, startSolved). Reachable: authored 1 with a rock on its target (2,0,0) →
      "r3-g18.cells"; the cx-corner recipe with start (1,0,0) p7 (another weaving placement) → "r3-g18.startSolved".
   3. `WavefrontWeaverPuzzle(level:).isBoard(target)` false (a count, a cell outside, on a rock or shared, a phase
      outside 0 … 11, an anchored source away from its start cell, a locked source away from its start phase) or
      `physicalJudge(level, target) != .woven` → "target". Reachable: authored 1 with target phase 12 (not a board);
      authored 3 with target phase 10 (its locked phase is 11); authored 1 with target phase 9 (a board, not woven).
   4. slack outside 0 … 10 → "slack" (authored 1 with slack 11).
   5. idea nil → "idea" (before the note).
   6. note nil, empty or over 80 characters → "note".
   The twin test and the probe are not manifest checks: they run in the compiler's authored check
   (`.recipe(index:reason: "twin")`, `"frozen"`, `"ambiguous"`), so the counterexample-1 manifest can be built and
   compiled (spec US5 scenario 3).

Stored form: spec Q8. Digest line: `<final level fingerprint> <moveCount> <target.line>` over id "wavefront-weaver".
Decode refusals, in order (`decodeCatalog`; spec "Stored catalog refusals"): unreadable bytes or a missing schema →
`resource`; schema other than 1 → `schema(n)`; a missing or mistyped field (W6: a missing `contrast`) or a
noncanonical seed → `resource`; per entry: (1) a level that `WavefrontWeaverLevel.decode` refuses, or a level id other
than `CurriculumText.levelID(prefix: "ww", index:)`; (2) an unknown idea; (3) a move row that names no source
(`WavefrontWeaverField.source(_:id:)`), a kind other than "move" or "turn", an axis outside 0 … 5 or a turn other than
+1 or −1; W1 a "move" row of an anchored source or a "turn" row of a locked source; (4) a move count other than the
rows' count; a target that is not a board (`isBoard`); W2 a target that `physicalJudge` does not weave; (5) W3 a target
with a legal pair swap (two movable sources both tunable or of equal phase); (6) a contrast whose row fails check 3 or
whose reason is not the `canonicalText` of `physicalJudge` after the move (`WavefrontWeaverField.applied`); W4 a
contrast that is not the target's first listed move (`WavefrontWeaverPuzzle.moves(in:)`); (7) a slot outside 0 ..< 20,
a negative attempt, a negative repair count, W5 a repair count above 8, a solution count other than 1; (8) a witness
that `WavefrontWeaverReplay.verify` refuses; (9) a world other than index / 10 + 1 or a tier other than the world →
`resource`. Then over the catalog: an entry count other than 100, an index other than the position, a band other than
index / 20, an `authored` other than (index mod 20 < 2), idea and note not present exactly when authored → `resource`;
last a stored digest that differs → `digest`.

## WavefrontWeaverCompiler.swift (agent A)

```swift
public enum WavefrontWeaverCompiler {
    public static let workBudget: Int = WavefrontWeaverSolver.defaultBudget    // 4,000,000
    public static let maxRepairs: Int = 8
    public static func level(from recipe: WeaveRecipe, id: String,
                             budget: Int) throws(WavefrontWeaverError) -> WavefrontWeaverLevel
    public static func generate(_ shape: WeaveBandShape,
                                random: inout SeededRandom) -> Result<WeaveRecipe, CurriculumRejection>
    public static func twin(_ recipe: WeaveRecipe) -> WeaveState?
    public static func repair(_ recipe: WeaveRecipe, competitor: WeaveState, mostTargets: Int,
                              mostForbidden: Int) -> WeaveRecipe?
    public static func accept(_ level: WavefrontWeaverLevel, target: WeaveState, moves: ClosedRange<Int>,
                              slack: Int) -> Result<WeaveWitness, CurriculumRejection>
    public static func geometryKey(_ recipe: WeaveRecipe) -> String
    public static func ideas(_ level: WavefrontWeaverLevel, witness: WeaveWitness) -> Set<WeaveIdea>
    public static func compile(_ manifest: WeaveCurriculumManifest)
        throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum
    public static func compileBand(_ manifest: WeaveCurriculumManifest,
                                   band: Int) throws(WeaveCurriculumError) -> [WeaveCurriculumEntry]
    public static func compileSlot(_ manifest: WeaveCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(WeaveCurriculumError) -> WeaveCurriculumEntry
}
```

Internal declarations, as installed (every name the tests call is listed):

```swift
typealias Level = WavefrontWeaverLevel; typealias Field = WavefrontWeaverField
typealias Manifest = WeaveCurriculumManifest
static let keyID: String                    // "ww-key"
static let idPrefix: String                 // "ww"
static let solveBudget: Int                 // 60, the "ww-key" budget
static let authoredMoves: ClosedRange<Int>  // 1 … 12
static let ring: Int                        // 12, WavefrontWeaverLevel.steps
static let overflowArrival: Int             // 6, never a node
static let duetSources: Int                 // 2
static let trioSources: Int                 // 3
static func build(_ recipe: WeaveRecipe, state: WeaveState, id: String,
                  budget: Int) throws(WavefrontWeaverError) -> WavefrontWeaverLevel
static func copy(_ recipe: WeaveRecipe, targetCells: [[Int]]? = nil, forbiddenCells: [[Int]]? = nil,
                 start: WeaveState? = nil) -> WeaveRecipe
static func recipe(of entry: WeaveCurriculumEntry) -> WeaveRecipe
static func isWellFormed(_ recipe: WeaveRecipe) -> Bool
static func boxOf(_ size: [Int]) -> GridPoint                          // (0, 0, 0) unless 3 sides
static func cellIndex(_ cell: GridPoint, in size: GridPoint) -> Int?
static func stored(_ point: GridPoint) -> [Int]
static func point(_ cell: [Int]) -> GridPoint?
static func points(_ list: [[Int]]) -> Set<GridPoint>
static func isFullState(_ recipe: WeaveRecipe, _ state: WeaveState) -> Bool
static func goal(_ recipe: WeaveRecipe) -> [Int]?                     // domain vector of the hidden placement
static func state(_ recipe: WeaveRecipe, values: [Int]) -> WeaveState?
static func cells(of size: GridPoint) -> [GridPoint]                  // x fastest
static func nodes(_ size: GridPoint, wavelength: Int, state: WeaveState) -> [GridPoint]
static func draft(_ shape: WeaveBandShape, random: inout SeededRandom) -> Result<WeaveRecipe, CurriculumRejection>
static func pairSwaps(_ recipe: WeaveRecipe) -> [WeaveState]
static func firstMove(_ recipe: WeaveRecipe) -> WeaveMove?
static func probeStart(_ recipe: WeaveRecipe) -> WeaveState?
static func probeLevel(_ recipe: WeaveRecipe) -> Result<WavefrontWeaverLevel, CurriculumRejection>
static func probe(_ recipe: WeaveRecipe) -> Result<CurriculumProbe, CurriculumRejection>
struct Repaired: Sendable { let recipe: WeaveRecipe; let rounds: Int }
static func repaired(_ recipe: WeaveRecipe, mostTargets: Int, mostForbidden: Int,
                     maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection>
static func started(_ recipe: WeaveRecipe, walk: ClosedRange<Int>,
                    random: inout SeededRandom) -> Result<WeaveRecipe, CurriculumRejection>
static func accept(_ level: WavefrontWeaverLevel, target: WeaveState, moves: ClosedRange<Int>, slack: Int,
                   budget: Int) -> Result<WeaveWitness, CurriculumRejection>
struct KeyImage: Encodable, Equatable, Sendable    // forbidden, rocks, size, sources, targets, wavelength
static func keyImage(_ recipe: WeaveRecipe, symmetry: LatticeSymmetry) -> KeyImage
static func mappedPoint(_ point: GridPoint, symmetry: LatticeSymmetry, box: GridPoint) -> [Int]
static func mappedCell(_ cell: [Int], symmetry: LatticeSymmetry, box: GridPoint) -> [Int]
static func sortedRows(_ rows: [[Int]]) -> [[Int]]
static func entry(_ list: [Int], _ index: Int) -> Int                  // 0 outside the list
static func seenKeys(of entry: WeaveCurriculumEntry) -> [String]       // key and "ww-key" fingerprint
static func introduction(of idea: WeaveIdea) -> Int
static func isTaught(_ ideas: Set<WeaveIdea>, band: Int) -> Bool
struct Accepted: Sendable { let recipe: WeaveRecipe; let witness: WeaveWitness; let repairs: Int; let slot: Int
                            let attempt: Int
                            func placed(slot: Int, attempt: Int) -> Accepted }
static func compile(_ manifest: WeaveCurriculumManifest,
                    onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
    throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum
static func compileDetailed(_ manifest: WeaveCurriculumManifest, band: Int)
    throws(WeaveCurriculumError) -> (entries: [WeaveCurriculumEntry], rejections: [String: Int])
@discardableResult
static func checkAuthored(_ recipe: WeaveRecipe, index: Int, band: Int,
                          seen: inout Set<String>) throws(WeaveCurriculumError) -> Accepted
static func candidate(_ shape: WeaveBandShape, band: Int, random: inout SeededRandom,
                      seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection>
static func placed(_ entry: WeaveCurriculumEntry, manifest: WeaveCurriculumManifest,
                   index: Int) throws(WeaveCurriculumError) -> WeaveCurriculumEntry
static func finalEntries(_ manifest: WeaveCurriculumManifest, band: Int,
                         ordered: [Accepted]) throws(WeaveCurriculumError) -> [WeaveCurriculumEntry]
static func entry(_ manifest: WeaveCurriculumManifest, band: Int, index: Int, accepted: Accepted, authored: Bool,
                  varieties: [LevelVariety]) throws(WeaveCurriculumError) -> WeaveCurriculumEntry
static func varieties(_ manifest: WeaveCurriculumManifest) -> [LevelVariety]
static func rebudgeted(_ level: WavefrontWeaverLevel, budget: Int) -> WavefrontWeaverLevel?
static let varietySpec: VarietySpec
static func reject(_ reason: String) -> CurriculumRejection
```

Rules:

- `level(from:id:budget:)` builds the level at `start` with the recipe's lists (sourceCells and sourcePhases from
  `start`); the hidden placement is not read. Throws the level's first refusal (`startSolved` when the start weaves).
  `build(_:state:id:budget:)` builds at any state (the probe level, the walked start).
- `draft` follows spec clarify Q2 steps 1 … 5 and details 1 … 3 (the single source of the draw order; not restated
  here): the draft has start = target and the shape's slack, or `blocked`. Hidden phases are
  `RingTurns.wrapped(−(12 / λ) · d(s, t₀), count: 12)`, residues 0 … 11. `generate` = `draft` + the twin test
  (`twin`); the twin test draws nothing.
- `nodes(_:wavelength:state:)`: every cell of the box in `cells(of:)` order whose arrival from every source is 0, the
  arrival `RingTurns.wrapped(CyclicProfile.travelIndex(waveNumber:distance:offset:), count: 12)` over
  `manhattanDistance(to:)` (the field's `readCell` rule); rocks included. Equal to `WavefrontWeaverField.readout(level,
  state).nodes` for any level of that size and wavelength (tests).
- `twin`: nil when the recipe is malformed or has no twin; else `CurriculumIdeas.firstTwin(pairSwaps(recipe), target:
  recipe.target, key: nodes(…))`. Counterexample 1 (cx-pair as a recipe) gives the swap of (0, 1).
- `firstMove` (clarify detail 4): the first source in order with a move: if movable, its first `LatticeAxis` step to a
  cell inside the box holding no rock and no source; else, if tunable, its turn +1; nil when none (`frozen`).
  `probeLevel`: `frozen` when no first move; the "ww-key" level at budget 60 at `probeStart` (`invalidLevel` when
  refused). `probe` (one round, spec Q2 step 7): `solve(probeLevel, start: recipe.target, budget: workBudget)`
  (thrown: `invalidLevel`); `trivial` with a certificate and `solutionCount == 1` → `settled`; `trivial` with more →
  `ambiguous(goal: goal(recipe), solutions: certificate.solutions)` (`goal` nil: `invalidLevel`, unreachable);
  `trivial` without certificate → `uncertified`; `solved` → `targetFails`; `unsolvable` or `stranded` →
  `unsolvable`; `undecided` → `undecided`.
- `repair` (research D5): nil when the competitor is not a full state of the recipe or equals the hidden placement;
  else the first separating target (while targets < `mostTargets`), else the first separating forbidden cell (while
  forbidden < `mostForbidden`), appended at the end of its list; else nil. `repaired` reads the competitor vector with
  `WavefrontWeaverField.state(probeLevel, values:)` and counts the rounds.
- `started`: `int(walk)`, then `probeLevel` (its refusal returned as is); `PuzzleWalk.walk(WavefrontWeaverPuzzle(level:
  probeLevel), from: target, steps: n, random:)` (nil → `walk`); `PuzzleReplay.replayed` (nil → `walk`,
  unreachable); the recipe with that start.
- `accept` (research D7): `physicalJudge(level, target) == .woven` (`targetFails`); `WavefrontWeaverSolver.solve(level,
  start: nil, budget: workBudget)` (thrown: `invalidLevel`); `stranded` → `stranded`; then
  `CurriculumAcceptance.accept` with the summary of spec Q4, `largestBudget` 60 and `replays` = `verify` on
  `rebudgeted(level, budget: moveCount + slack)` (nil: `unverified`).
- Candidate (internal `candidate(_:band:random:seen:)`): generate, repaired (`shape.mostTargets`,
  `shape.mostForbidden`, rounds counted for `repairs`), started (`shape.walk`), level at the start ("ww-key", 60;
  `invalidLevel`), accept (`shape.moves`, `shape.slack`), ideas (`untaught`), seen (`duplicate`); order = moveCount,
  fingerprint = the "ww-key" level's at budget 60, key = `geometryKey`.
- Authored (internal `checkAuthored`): twin (`twin`, before any solve), the repair loop with 0 rounds (`frozen`,
  `invalidLevel`, the probe's reasons, a second weaving placement `ambiguous`), the "ww-key" level at budget 60 (its
  reason code), acceptance with moves 1 … 12 and the recipe's slack, the idea check against its band (`untaught`), the
  seen check (`duplicate`); refused with `recipe(index:reason:)`; never checked against the band shape.
- `geometryKey` (spec clarify Q5; research D8): least fingerprint over every `LatticeSymmetry` image of the hidden
  placement; unwrapped with `?? CanonicalJSON.fingerprint(identity image)` (no force unwrap).
- Assembly as R03-G17-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "ww", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g18"; `varietySpec`: palettes "shallows", "lagoon", "twilight",
  "abyss", "aurora"; ranges nodeGlow 0.8 … 1.2, shellOpacity 0.85 … 1.15, wavePace 0.9 … 1.1); `compile(_:)` =
  `compile(_:onBand:)` with a no-op = `joinBands` (key `geometryKey` of the entry's recipe, position (band, index)),
  `onBand` called after each band. `compileSlot` runs one generated slot (2 … 19) through
  `CurriculumBandFiller.fillOne` with the given seen set and returns that slot's finished entry at its filler index;
  slot outside 2 … 19 → `.shape(band:reason: "position")`; a band outside the manifest → `.shape(band:reason:
  "band")` (also `compileBand`); `placed(_:manifest:index:)` moves it to the stored index (an index outside the
  entry's band → "position"). `entry(_:band:index:accepted:authored:varieties:)` builds one entry: a refused final
  level → `recipe(index:reason:)` with its reason code, no contrast → "noContrast", no variety →
  `manifest("variety")` (none reachable for an accepted value).
- Ideas (spec §Ideas): `tune` a witness turn; `slide` a witness move; `rock` a rock; `detour` a source whose witness
  step count ("move" rows only, turns not counted) exceeds `manhattanDistance` from its start cell
  (`level.startState`) to its hidden cell (`witness.target`); `shadow` a forbidden cell; `duet` 2 or more
  non-beacon sources; `depth` size z ≥ 2; `beacon` a source both anchored and locked; `trio` 3 or more sources;
  `stride` λ below 12. Introduced (band indices 0 … 4):
  `tune`, `slide`; `rock`, `detour`; `shadow`, `duet`; `depth`, `beacon`; `trio`, `stride`.

## Tests

- `WavefrontWeaverCompilerTests` (agent A), with `enum WeaveCompilerFixtures` (research D11): `smallManifest(shapes:
  authored:)` (both optional: the small shapes and the standard authored recipes) and `smallShapes` (key-disjoint
  classes), `smallCatalog`, `exhaustedShape` (3 × 3 × 1, pattern "ff", attempts 5) and `exhaustedShapes`,
  `crossBandManifest()` with `mirroredRock`, `cxPairRecipe` (spec counterexample 1), `cxCornerRecipe` (2),
  `cxStrandRecipe` (3, hidden (2,0,0) p0), the levels `cxPair()` and `cxCorner()`, `draftGenerator(band:index:)`,
  `probeGenerator(band:attempt:)`, the plain node list `plainNodes(_:wavelength:state:)`,
  `firstDrafts` (the five rows of spec "Model predictions": band, level seed, attempt seed, draft and attempt draws,
  the drafted recipe, the verdict and, for band 1, moves 2, repairs 0, line "3,1,0p10"), `relabelTwinAny(_:)` (every
  permutation allowed by anchors and locks, key the node list), `advanced(seed:draws:)` (a fresh generator after n
  `next()` calls). Cases: the level of a recipe; the five first drafts (recipe fields, phases, draws by generator
  equality, verdict through `candidate`; hard model values); `nodes` equal to the field's readout on 20 drafts per
  standard shape; the twin rule against `relabelTwinAny` on the same drafts; `firstMove` equal to
  `WavefrontWeaverField.moves(probeLevel, hidden).first`; the three counterexamples with the spec's numbers (1: solve
  of cx-pair `solved`, 2 solutions, 1 move s0 Y, enumeration work 28, 4 states, certificate 25, contrast s0 x
  `unwoven:0:`; as a recipe `twin` = the (0, 1) swap, refused `twin` before any probe; carried on: probe counts 2,
  competitor the relabeling, `repair` nil, `ambiguous`; 2: cx-corner `solved`, 16 solutions, 6 moves, work 209, 82
  states, certificate 192, contrast s0 X `unwoven:0:`; as a recipe twin nil, probe counts 16, competitor (1,0,0) p7
  with the same node set, `repair` nil with 8 and 8 allowed, `ambiguous` in every band; 3: cx-strand `stranded(1, 1,
  5)` with a 3-entry certificate → `accept` `stranded`; as a recipe `frozen`; cx-flag solved in 1 turn (s0 −1, count
  1, work 16, certificate 12, `contradictsFlag`) → `unverified`; unflagged accepted with moves 1 … 12 and slack 4;
  cx-tight (4 turns s0 +1, work 21) `unverified` through `accept(cxTight, target:, moves: 1...12, slack: -1)` (the
  replay at its budget 3) and `outOfBand` at budget 60 against moves 1 … 2); `blocked` and `walk` reached;
  `repair`'s nil paths and one target and one forbidden repair; `accept`'s checks; `ideas` for one level per idea;
  every key image of authored 8 keeps 1 solution and 5 moves; the key ignores symmetries and relisting and sees a
  moved target; the small manifest
  (its compilation band by band: ids, budgets, worlds, slots, uniqueness by `plainCount`, `compileSlot` per
  generated slot of its first band); the exhausted band `.exhausted(band: 0, level: 2, rejections: ["twin": 5])`; an
  authored refusal per compiler reason (`twin`, `frozen`, `ambiguous`, `untaught`, `duplicate`); the cross-band
  duplicate `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])`; the candidate step reports only named
  reasons; the three stage guards (T-R03G1803-040): `draft` on a shape with `sizes: []` or `patterns: []` is
  `invalidLevel` with the generator unchanged and the manifest refuses that shape (`sizes`, `patterns`), `goal` is
  non-nil for every seeded draft (20 per standard shape) whose probe level builds, and every successful `started`
  walk of those drafts replays (`PuzzleReplay.replayed` from the hidden placement equals the walked start).
- `WavefrontWeaverCurriculumTests` (agent B): 100 levels in band order; on all 100, from the stored resource decoded
  once: the witness verifies within the budget and replays through the public play with a commit; a fresh solve gives
  `solved`, count 1, the stored moves and target; its certificate re-checks to 1 (`verifyCertificate`);
  `WeaveSolverFixtures.plainCount` is 1; `plainNearest` depth equals the move count; `certify` agrees (uniqueness
  `.goal`, `FairnessBudget(minLength: 1, maxLength: moveCount, maxBranching: 32, nodeBudget:
  FairnessBudget.maxNodes)`, `.valid`, `solvedStates == 1`, `shortest == moveCount`); the hidden placement weaves and
  has no legal pair swap and no `relabelTwinAny` twin; the contrast is the first listed move with its judgement;
  fingerprints ("ww-key" at 60 and stored) and keys distinct; authored first with ideas, notes, moves, budgets,
  witnesses, contrasts, work and certificates of the spec; ideas in order; moves non-decreasing per band and medians
  strictly rising; world and tier; digest pinned to 83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842
  (`pinnedDigest`, pinned after `resource-write` and two agreeing host runs; `host-core-r3` passed with it; the
  test prints `PROBE curriculum-digest <value>`, would skip the comparison only while the pin read "RECORD", and
  never uses `WeaverFixtures.checkPin`); authored 1's "ww-key" fingerprint begins
  `35eaada716dc60ffed7c`, authored 8's `65a704ee12e564980658`, ww-001's stored fingerprint `92ba12905b07cc131bc4` and
  its line ends " 1 0,0,0p10" (hard); ww-082 is authored 10 (no draw) and its line end " 8 1,1,1p10;3,3,0p0;0,3,0p2"
  is asserted (hard); ww-003's line start and the slot-2 attempts printed against the model (`PROBE curriculum-model
  …`, not asserted); the resource equals a fresh compile (each band one
  parameterized case through `compileBand`, printing `PROBE curriculum-compile-seconds <s> band <b>`; one slot per band
  through `compileSlot`); another seed changes generated levels only (band index 0 only); seeds 0 and `UInt64.max`
  (band index 0); at least 6 manifest refusals (each reason above, with the inputs named there); one unfillable band
  through `compile` of the small manifest (no partial catalog); authored cx-pair refused `twin`; decode refusals (each
  of the spec's, W1 … W6 each on a tampered copy whose digest was recomputed and which differs from the stored bytes
  only in the intended field, its untampered sibling decoding; entry count, position, band and authored flag
  included); authored 8 mirrored, axis-swapped, layer-flipped, relisted and all four: `geometryKey` equal, "ww-key"
  `fingerprint`s pairwise different (6), 1 solution and 5 moves each, and each copy refused `duplicate` by
  `checkAuthored` in band index 3 with a seen set holding authored 8's keys (`seenKeys(of:)`) and `untaught` in band
  index 1 (SC-R03G1803-003).
- `WavefrontWeaverProbeTests` (lead; research D16): per standard band (parameterized 0 … 4) the candidate step from
  the spec's grounding seeds until 20 acceptances or 1,000 attempts (CI and every `host-core*` run) or exactly 1,000
  attempts (`VC_PROBE_FULL=1`), printing as each band finishes `PROBE band <b> <name> attempts=… accepted=…
  rejected=[<reason>:<n> …] moves=[<n>:<count> …] movesRange=… median=… repairs=[<n>:<count> …] repairsMax=…
  workMedian=… workMax=… certificateMax=… drafts=… twinChecked=… nodesChecked=… firstMoveChecked=… noFirstMove=…
  wovenChecked=… walkChecked=… keys=… keyImages=… keySeconds=… seconds=… model=[…]` (T-R03G1803-008's field list
  as installed); every oracle runs on the candidate loop's own drafts (a copied generator through the stages
  `generate`, `repaired`, `started`, the "ww-key" level, `accept`, `ideas`, equal to `candidate`'s reason or value):
  `twin` against `relabelTwinAny`, `nodes` against `readout(probeLevel, …).nodes` (hidden placement and, when
  ambiguous, the competitor), `firstMove` against the field's first listed move (none: `firstMove` and `probeStart`
  nil), `goal` non-nil once the probe level builds, the hidden placement still woven after the repair, and per
  accepted level the witness target, the walk bound and the per-source turn, step and `detour` rule; asserts only
  that every band accepts at least one candidate and that the checks agree; `writeCurriculum` compiles through
  `compile(_:onBand:)` (printing `PROBE compile band <b> seconds=<s> attempts=… rejections=[…]`), prints the digest,
  `PROBE curriculum-model-digest equal|differ`, every digest line (`PROBE curriculum-line <index> <line>`), the
  slot-2 attempts, ww-003's line start and ww-082's line end beside the model's, the entry count, the rejection
  totals and the byte count, and writes the canonical bytes when `VC_WRITE_CURRICULUM` is set ("1" names the module
  resource, any other value is an output path), else does nothing.
