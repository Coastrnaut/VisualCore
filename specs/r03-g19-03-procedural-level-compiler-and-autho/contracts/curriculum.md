# Contract: the Pendulum Timeglass compiler and curriculum (R03-G19-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call (plain `catch`, then `error` is typed). Lines at most 120
characters. Reconciled with the installed code of 4d8d3413e on 2026-12-25 (T-R03G1903-038): every public declaration
below is the installed one, and the internal blocks list every internal declaration of the three source files. The game
module `PendulumTimeglassCore` is outside the VisualCore API baseline (`scripts/check_public_api.py` skips
`Packages/Experiences*`), and nothing is added to VisualCore, so `api` shows no baseline change; `documented-decls`
(`check_public_api.py --packages …/PendulumTimeglass --update`) checks the `///` of every public declaration (137 before
this feature, re-read at analyze; 210 after it, 0 undocumented, check `documented-decls`) and `documented-api` their
naming. Model files: the R03-G18-03 drafts (`WavefrontWeaverCompiler.swift`, `WavefrontWeaverCurriculum.swift`,
`WavefrontWeaverCurriculum+Authored.swift`, `WavefrontWeaverProbeTests.swift`) and the committed R03-G17-03 files
(`PhotonOrchardCompiler.swift`, `PhotonOrchardCurriculum.swift`, `PhotonOrchardCurriculum+Authored.swift`,
`PhotonOrchardProbeTests.swift` and their tests).

Name check (2026-12-25, `grep -rlw` over `Packages/` and `Apps/`, every file type): none of
`PendulumTimeglassCompiler`, `PendulumTimeglassCurriculum`, `TimeglassCurriculumManifest`, `TimeglassBandShape`,
`TimeglassRole`, `TimeglassRecipe`, `TimeglassIdea`, `TimeglassCurriculumEntry`, `TimeglassCurriculumError`,
`TimeglassCompilerFixtures`, `PendulumTimeglassCompilerTests`, `PendulumTimeglassCurriculumTests` or
`PendulumTimeglassProbeTests` exists (0 files each). The existing `TimeglassSchedule`, `TimeglassToggle`,
`TimeglassJudgement`, `TimeglassWitness`, `TimeglassContrast`, `TimeglassSolverResult` and the test enums
`TimeglassFixtures`, `TimeglassSolverFixtures` are reused, never redeclared.

## Committed signatures this feature calls (read at 1bc82161f, unchanged at f29d1526c)

```swift
// VisualCoreMath
public struct ShuttleStep: Sendable, Hashable, Codable {                               // ShuttleStep.swift:14
    public init?(amplitude: Int, offset: Int, direction: Int)                          // :28
    public func stepped() -> ShuttleStep }                                             // :44
public struct BodyContact: Sendable, Hashable, Codable { public let first: Int; public let second: Int
    public let swapped: Bool                                                           // BodyContact.swift:11 … :18
    public static func first(previous: [Int]?, current: [Int]) -> BodyContact? }      // :34
extension RingTurns { public static func wrapped(_ value: Int, count: Int) -> Int }    // RingTurns.swift:53
extension StableHash { public static func sha256Hex(_ message: [UInt8]) -> String }    // StableHash.swift:53
// VisualCoreSimulation
public protocol ReasonCodedError: Error { var reasonCode: String { get } }             // ReasonCodedError.swift:8
public struct SeededRandom: RandomNumberGenerator, Sendable, Equatable {               // SeededRandom.swift:23
    public init(seed: UInt64); public mutating func next() -> UInt64                   // :30, :45
    public mutating func int(_ r: ClosedRange<Int>) -> Int }                           // :61, one next() per call
public enum SeedDerivation { public static func derive(_ seed: UInt64, index: UInt64) -> UInt64 }  // :31
public enum PuzzleWalk { public static func walk<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State,
    steps: Int, random: inout SeededRandom) -> [Rules.Move]? }                         // PuzzleWalk.swift:30
public enum PuzzleReplay { public static func replayed<Rules: PuzzleRules>(_ rules: Rules, moves: [Rules.Move],
    from start: Rules.State) -> Rules.State? }                                         // PuzzleReplay.swift:49
public enum PuzzleValidator { public static func certify<R: PuzzleRules>(_ level: PuzzleLevel<R>,
    rules: R) -> PuzzleCertificate }                                                   // PuzzleValidator.swift:26
public struct PuzzleLevel<Rules> { public init(rulesID: String, start: Rules.State, solution: [Rules.Move],
    uniqueness: PuzzleUniqueness = .none, budget: FairnessBudget, seed: UInt64? = nil) throws(PuzzleError) }
                                                                                       // PuzzleLevel.swift:35
public struct FairnessBudget { public init(minLength: Int = 1, maxLength: Int, maxBranching: Int = 64,
    nodeBudget: Int = 100_000) throws(PuzzleError)                                     // PuzzleRules.swift:53
    public static let maxNodes = 1_000_000 }                                           // :38
public struct PuzzleCertificate { public let verdict: PuzzleVerdict; public let explored: Int
    public let shortest: Int?; public let solvedStates: Int }                          // PuzzleRules.swift:118 … :126
public enum CurriculumSolveKind: String { case solved, trivial, unsolvable, undecided } // CurriculumAcceptance.swift:8
public struct CurriculumSolveSummary { public init(kind: CurriculumSolveKind, certified: Bool?, unique: Bool,
    targetMatches: Bool?, moveCount: Int, hasContrast: Bool) }                         // :20, :35
public enum CurriculumAcceptance {
    public static func accept<Witness>(_ witness: Witness?, kind: CurriculumSolveKind,
        summary: (Witness) -> CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int, largestBudget: Int,
        replays: (Witness) -> Bool) -> Result<Witness, CurriculumRejection> }        // :109 (verdict order :66)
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
                                                             // SeededRandom(derive(levelSeed, k)); fill sorts by
                                                             // (order, fingerprint), :108
public struct CurriculumCandidate<Value: Sendable> { public init(value: Value, order: Int, fingerprint: String,
    key: String) }                                                                      // :13, :24
public struct CurriculumSlotFill<Value> { public let candidate; public let attempt: Int
    public let rejections: [String: Int] }                                             // :74
public struct CurriculumRejection { public let reason: String; public init(reason: String) }   // :33
public protocol CurriculumFillFailure: CurriculumManifestFailure {
    static func exhausted(band: Int, level: Int, rejections: [String: Int]) -> Self }  // :183
public enum CurriculumRepair { public static func repaired<Recipe>(_ recipe: Recipe, maxRounds: Int,
    probe: (Recipe) -> Result<CurriculumProbe, CurriculumRejection>,
    repair: (Recipe, _ competitor: [Int]) -> Recipe?) -> Result<Recipe, CurriculumRejection> }  // CurriculumRepair:41
public enum CurriculumProbe { case settled; case ambiguous(goal: [Int], solutions: [[Int]]) }   // :9
public enum CurriculumDraw { public static func competitor(goal: [Int], solutions: [[Int]]) -> [Int]? } // :73
public enum CurriculumIdeas { public static func isTaught<Idea: Hashable>(_ ideas: Set<Idea>, band: Int,
    introduction: (Idea) -> Int) -> Bool }                                             // CurriculumIdeas.swift:24
public protocol CurriculumManifestFailure: Error { static func manifest(_ field: String) -> Self
    static func shape(band: Int, reason: String) -> Self
    static func recipe(index: Int, reason: String) -> Self }                           // CurriculumManifestCheck:10
public enum CurriculumManifestCheck { public static func validate<Shape, Recipe, Failure: CurriculumManifestFailure>(
    shapes: [Shape], authored: [Recipe], bandCount: Int, authoredPerBand: Int, as failure: Failure.Type,
    shapeProblem: (Shape) -> String?, recipeProblem: (Recipe) -> String?) throws(Failure) }    // :28
public protocol CurriculumStoreFailure: Error { static var resource: Self { get }
    static func schema(_ found: Int) -> Self; static var digest: Self { get } }       // CurriculumStore.swift:11
extension CurriculumDocument { public static func decodeCatalog<Catalog, Failure: CurriculumStoreFailure>(
    _ data: Data, schema: Int, as failure: Failure.Type, build: (CurriculumDocument<Entry>) throws(Failure) -> Catalog,
    digest: (Catalog) -> String) throws(Failure) -> Catalog }                          // CurriculumStore.swift:37
public struct CurriculumDocument<Entry: Codable & Sendable> { public init(schema: Int, id: String, seed: UInt64,
    entries: [Entry], rejections: [String: Int], digest: String)                       // CurriculumDocument.swift:41
    public func encoded(using encoder: JSONEncoder) -> Data                            // :62, one trailing LF
    public static func decoded(_ data: Data, schema: Int) -> Result<…, CurriculumDocumentError> }  // :81
public enum CurriculumText { public static func isSlug(_ id: String, maxLength: Int) -> Bool        // :18
    public static func canonicalInteger(_ part: Substring) -> Int?                                   // :33
    public static func seedHex(_ value: UInt64) -> String                                            // :44
    public static func joined(_ values: [Int]) -> String                                             // :60
    public static func catalogDigest<Entry>(id: String, entries: [Entry], line: (Entry) -> String) -> String // :83
    public static func levelID(prefix: String, index: Int) -> String                                // :95
    public static func isWithin(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool       // :103
    public static func resourceData(bundle: Bundle, name: String) -> Data? }                         // :111
public enum CanonicalJSON { public static var encoder: JSONEncoder                                   // :16
    public static func data<Value: Encodable>(_ value: Value) throws -> Data                         // :24
    public static func fingerprint<Value: Encodable>(_ value: Value) -> String                       // :33
    public static func leastFingerprint<Value: Encodable>(_ images: [Value]) -> String? }            // :51
public indirect enum StoredJSONValue: Codable, Sendable, Equatable                     // StoredJSONValue.swift:13
public struct VarietySpec { public init(scope: String, palettes: [String],
    ranges: [VarietyRange]) throws(LevelVarietyError) }                                // LevelVariety.swift:46, :58
public struct VarietyRange { public init(name: String, lower: Double, upper: Double) throws(LevelVarietyError) } // :35
public struct LevelVariety { public let paletteID: String; public let values: [String: Double] }  // :77, :81, :83
public enum LevelVarietyPlanner { public static func planCurriculum(_ spec: VarietySpec, seed: UInt64, bands: Int,
    perBand: Int) -> [LevelVariety] }                                                  // LevelVariety.swift:215
public struct ProductRefutation { public let domainSizes: [Int]; public var solutions: [[Int]] }  // :21, :23, :34
// PendulumTimeglassCore (R03-G19-01/02)
public struct PendulumTimeglassError: Error, ReasonCodedError, Sendable, Hashable {    // Level.swift:38
    public enum Code: String { … startContact, startSolved, encoding }                 // :41 (18 codes)
    public let code: Code; public var reasonCode: String }                             // :81, :92 "r3-g19.<code>"
public struct TimeglassSchedule: Sendable, Hashable, Codable { public let holds: [[Int]]       // Level.swift:102
    public init(holds: [[Int]])                                                        // :107
    public func isHeld(_ pendulum: Int, atTick tick: Int, loop: Int) -> Bool           // :116
    public var line: String }                                                          // :125, "-|0|1,2"
public struct TimeglassToggle: Sendable, Hashable, Codable { public let pendulum: Int; public let slot: Int
    public init(pendulum: Int, slot: Int) }                                            // :136, :143
public struct PendulumTimeglassLevel: Codable, Sendable, Hashable {                    // :154
    public static let maxWidth: Int = 24; maxPendulums 4; maxAmplitude 4; maxLoop 8; maxHorizon 120
    public static let maxBudget: Int = 40                                              // :160 … :172
    public init(version: Int = 1, id: String, width: Int, pivots: [Int], amplitudes: [Int], offsets: [Int],
        directions: [Int], marks: [Int], loop: Int, startHolds: [[Int]], locked: [Int] = [], horizon: Int,
        window: [Int], budget: Int, certifiedImpossible: Bool = false) throws(PendulumTimeglassError)  // :214
    public func canonicalData() -> Data; public var fingerprint: String                // :278, :287
    public static func decode(_ data: Data) throws(PendulumTimeglassError) -> PendulumTimeglassLevel   // :297
    public var pendulumCount: Int; public var freePendulums: [Int]                     // :314, :320
    public var startSchedule: TimeglassSchedule                                        // :327
    public func startShuttle(_ pendulum: Int) -> ShuttleStep? }                        // :335
public enum TimeglassJudgement: Sendable, Hashable { case synced(tick: Int)
    case contact(tick: Int, first: Int, second: Int); case unsynced; case impossible   // Run.swift:74 … :83
    public var canonicalText: String }                                                 // :87
public enum PendulumTimeglassRun {                                                     // Run.swift:120
    public static func positions(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> [[Int]]   // :129
    public static func physicalJudge(_ level: PendulumTimeglassLevel,
        _ schedule: TimeglassSchedule) -> TimeglassJudgement                           // :162
    public static func moves(_ level: PendulumTimeglassLevel,
        _ schedule: TimeglassSchedule) -> [TimeglassToggle]                            // :171
    public static func applied(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule,
        _ toggle: TimeglassToggle) -> TimeglassSchedule?                               // :185
    public static func domainSizes(_ level: PendulumTimeglassLevel) -> [Int]           // :208
    public static func schedule(_ level: PendulumTimeglassLevel, values: [Int]) -> TimeglassSchedule?        // :217
    public static func pendulumID(_ level: PendulumTimeglassLevel, pendulum: Int) -> String?                 // :247
    public static func pendulum(_ level: PendulumTimeglassLevel, id: String) -> Int? }                       // :255
public struct PendulumTimeglassPuzzle: PuzzleRules {                                   // Puzzle.swift:17
    public init(level: PendulumTimeglassLevel)                                         // :31
    public let rulesID: String; public func moves(in state: TimeglassSchedule) -> [TimeglassToggle] // :25, :41
    public func apply(_ move: TimeglassToggle, to state: TimeglassSchedule) -> TimeglassSchedule?   // :48
    public func isBoard(_ state: TimeglassSchedule) -> Bool }                          // :67, instance method
public enum TimeglassSolverError: Error, ReasonCodedError { case budget(Int); case start(String) } // Solver.swift:48
public struct TimeglassContrast { public let move: TimeglassToggle; public let reason: TimeglassJudgement
    public init(move: TimeglassToggle, reason: TimeglassJudgement) }                   // :61, :70
public struct TimeglassWitness { public init(target: TimeglassSchedule, moves: [TimeglassToggle],
    changedEntries: Int, solutionCount: Int, work: Int, contrast: TimeglassContrast?,
    certificate: ProductRefutation?, contradictsFlag: Bool)                            // :78, :105
    public var moveCount: Int; public var isUnique: Bool }                             // :119, :122
public enum TimeglassSolverResult { case solved(TimeglassWitness); case trivial(TimeglassWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?); case undecided(work: Int) }  // :126 … :138
public enum PendulumTimeglassSolver { public static let defaultBudget: Int; public static let certificateLimit: Int
    public static func solve(_ level: PendulumTimeglassLevel, start: TimeglassSchedule? = nil,
        budget: Int = defaultBudget) throws(TimeglassSolverError) -> TimeglassSolverResult }  // :145, :149, :160
public enum PendulumTimeglassReplay {                                                  // Replay.swift:36
    public static func actions(for witness: TimeglassWitness,
        in level: PendulumTimeglassLevel) -> [PendulumTimeglassAction]                 // :57, ends .commit
    public static func verify(_ level: PendulumTimeglassLevel, witness: TimeglassWitness) -> Bool            // :81
    public static func verifyCertificate(_ level: PendulumTimeglassLevel,
        _ certificate: ProductRefutation) throws(RefutationError) -> Int }             // :113
public struct PendulumTimeglassPlay { public init(level: PendulumTimeglassLevel)       // Play.swift:110, :169
    public mutating func apply(_ action: PendulumTimeglassAction) -> Result<Outcome, ActionRejected> }       // :204
```

File names above are abbreviated `PendulumTimeglass<Name>.swift`. Test-side committed helpers: `TimeglassFixtures`
(PendulumTimeglassTestFixtures.swift:37) with `checkPin` (:43, fails on "RECORD"; not used for the digest), `fxSmall`
(:57), `fxSolution` (:64), `cxAfter` (:86), `tight` (:135), `schedule` (:152), `plainPositions` (:188), `plainJudge`
(:238), `plainAllSchedules` (:324), `plainDepths` (:390); `TimeglassSolverFixtures`
(PendulumTimeglassSolverTests.swift:61) with `cxFlag` (:71), `cxStill` (:80), `plainCount` (:206), `values` (:221),
`plainNearestDepth` (:249). Call forms (part of the frozen name list, tasks T-021): `fxSmall`, `cxAfter`, `tight`,
`cxFlag` and `cxStill` are `static func … () throws(PendulumTimeglassError) -> PendulumTimeglassLevel` (called `try
TimeglassFixtures.cxAfter()`); `fxSolution` is a `static let` schedule; `plainPositions(_:_:)` returns `[[Int]]`,
`plainCount(_:)` `Int`, `plainNearestDepth(_:)` `Int?` (compared with `Optional(moveCount)`), and
`TimeglassSolverFixtures.values(_:_:)` a non-optional `[Int]` (the compiler's level-free `values(_:_:)` is `[Int]?`).

## PendulumTimeglassCurriculum.swift (agent B)

```swift
public enum TimeglassIdea: String, Sendable, Codable, CaseIterable {
    case hold, release, lock, dodge, duet, window, trio, reach, quartet, cycle
}
public enum TimeglassRole: String, Sendable, Codable, CaseIterable {
    case free = "f", locked = "l"
    public var isLocked: Bool { get }
}
public struct TimeglassRecipe: Sendable, Equatable {
    public let width: Int                              // 2 … 24
    public let pivots: [Int]; public let amplitudes: [Int]; public let offsets: [Int]
    public let directions: [Int]; public let marks: [Int]          // 1 … 4 pendulums, index order
    public let loop: Int                               // 2 … 8
    public let window: [Int]                           // [first, last]; the level's horizon is `last`
    public let locked: [Int]                           // sorted pendulum indices, never every pendulum
    public let hidden: TimeglassSchedule               // the hidden schedule (locked pendulums' holds are level data)
    public let start: TimeglassSchedule                // the level's start holds
    public let slack: Int                              // 0 … 10
    public let idea: TimeglassIdea?
    public let note: String?                           // 1 … 80 characters
    public init(width: Int, pivots: [Int], amplitudes: [Int], offsets: [Int], directions: [Int], marks: [Int],
                loop: Int, window: [Int], locked: [Int], hidden: TimeglassSchedule, start: TimeglassSchedule,
                slack: Int, idea: TimeglassIdea? = nil, note: String? = nil)
}
public struct TimeglassBandShape: Sendable, Equatable {
    public let name: String                            // 1 … 32 characters
    public let patterns: [[TimeglassRole]]             // non-empty, each 1 … 4 roles with a `free`
    public let loops: [Int]                            // non-empty, each 2 … 8
    public let amplitudes: ClosedRange<Int>            // within 1 … 4
    public let overlap: ClosedRange<Int>               // within 0 … 2
    public let margin: ClosedRange<Int>                // within 0 … 4
    public let ticks: ClosedRange<Int>                 // within 1 … 120, lowerBound ≥ the largest loop
    public let before: ClosedRange<Int>                // within 0 … 4 (spec: upperBound ≤ ticks.lowerBound)
    public let after: ClosedRange<Int>                 // within 0 … 4 (spec: ticks.upperBound + upper ≤ 120)
    public let mostLocked: Int                         // 0 … 3 (the repair may lock up to this many in all)
    public let walk: ClosedRange<Int>                  // within 1 … 40
    public let moves: ClosedRange<Int>                 // within 1 … 12, upperBound ≤ walk.upperBound
    public let slack: Int                              // 0 … 10
    public let ideas: Set<TimeglassIdea>
    public let attempts: Int                           // 1 … 10,000
    public init(name: String, patterns: [[TimeglassRole]], loops: [Int], amplitudes: ClosedRange<Int>,
                overlap: ClosedRange<Int>, margin: ClosedRange<Int>, ticks: ClosedRange<Int>,
                before: ClosedRange<Int>, after: ClosedRange<Int>, mostLocked: Int, walk: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, ideas: Set<TimeglassIdea>, attempts: Int)
}
public struct TimeglassCurriculumManifest: Sendable, Equatable {
    public static let perBand: Int = 20
    public static let authoredPerBand: Int = 2
    public static let bandCount: Int = 5
    public static let maxNoteLength: Int = 80
    public static let maxIDLength: Int = 64
    public let id: String; public let seed: UInt64
    public let shapes: [TimeglassBandShape]; public let authored: [TimeglassRecipe]
    public init(id: String, seed: UInt64, shapes: [TimeglassBandShape],
                authored: [TimeglassRecipe]) throws(TimeglassCurriculumError)
    public static let standard: TimeglassCurriculumManifest     // "pendulum-timeglass", 0x0000_0a0f_b0d5_3eea
}
public struct TimeglassCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let world: Int; public let tier: Int
    public let slot: Int; public let attempt: Int      // filler position and accepted attempt; authored: 0/1, 0
    public let authored: Bool; public let level: PendulumTimeglassLevel; public let target: TimeglassSchedule
    public let moves: [TimeglassToggle]; public let moveCount: Int; public let solutionCount: Int
    public let work: Int; public let repairs: Int
    public let contrast: TimeglassContrast             // required (P6)
    public let idea: TimeglassIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: PendulumTimeglassLevel, target: TimeglassSchedule, moves: [TimeglassToggle], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: TimeglassContrast, idea: TimeglassIdea?,
                note: String?, palette: String, variety: [String: Double])
}
public enum TimeglassCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String { get }              // "r3-g19.curriculum"
}
extension TimeglassCurriculumError: CurriculumFillFailure {}
extension TimeglassCurriculumError: CurriculumStoreFailure {}
public struct PendulumTimeglassCurriculum: Sendable, Equatable {
    public static let schema: Int = 1
    public static let resourceName: String = "PendulumTimeglassCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [TimeglassCurriculumEntry]
    public let rejections: [String: Int]
    public init(id: String, seed: UInt64, entries: [TimeglassCurriculumEntry], rejections: [String: Int])
    public var digest: String { get }                  // CurriculumText.catalogDigest
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum
    public static func load() throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum
}
```

Internal (used by agent A's compiler and the tests through `@testable`), as installed:

```swift
extension TimeglassCurriculumManifest {
    static let keyID: String = "pt-key"
    static let keyBudget: Int = PendulumTimeglassLevel.maxBudget          // 40
    static let maxNameLength: Int = 32
    static let patternBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxPendulums      // 1 … 4
    static let loopBounds: ClosedRange<Int> = PendulumTimeglassLevel.minLoop...PendulumTimeglassLevel.maxLoop  // 2 … 8
    static let amplitudeBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxAmplitude    // 1 … 4
    static let overlapBounds: ClosedRange<Int> = 0...2
    static let marginBounds: ClosedRange<Int> = 0...4
    static let tickBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxHorizon           // 1 … 120
    static let wideningBounds: ClosedRange<Int> = 0...4                    // `before` and `after`
    static let lockedBounds: ClosedRange<Int> = 0...3
    static let walkBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxBudget            // 1 … 40
    static let moveBounds: ClosedRange<Int> = 1...12
    static let slackBounds: ClosedRange<Int> = 0...10
    static let attemptBounds: ClosedRange<Int> = 1...10_000
    static func isPattern(_ pattern: [TimeglassRole]) -> Bool
    static func shapeProblem(_ shape: TimeglassBandShape) -> String?
    static func recipeProblem(_ recipe: TimeglassRecipe) -> String?
    static let standardSeed: UInt64 = 0x0000_0a0f_b0d5_3eea
    static let standardIdeas: [Set<TimeglassIdea>]                       // cumulative per band
    static func pattern(_ letters: String) -> [TimeglassRole]
    static func patterns(_ list: [String]) -> [[TimeglassRole]]
    static let standardShapes: [TimeglassBandShape]                      // the spec's band table, attempts 2,000 each
    // PendulumTimeglassCurriculum+Authored.swift
    static let standardAuthored: [TimeglassRecipe]                       // the spec's 10 recipes, in written order
    static func authoredRecipe(width: Int, rows: [[Int]], loop: Int, window: [Int], locked: [Int], hidden: [[Int]],
                               start: [[Int]], slack: Int, idea: TimeglassIdea, note: String) -> TimeglassRecipe
}
extension PendulumTimeglassCurriculum {
    static let idPrefix: String = "pt"
    static let maxRepairs: Int = 8                     // P5; the same value as PendulumTimeglassCompiler.maxRepairs
    static func world(of index: Int) -> Int
    static func band(of index: Int) -> Int
    static func isAuthored(_ index: Int) -> Bool
    static func digestLine(_ entry: TimeglassCurriculumEntry) -> String
    static func witness(_ entry: TimeglassCurriculumEntry) -> TimeglassWitness
    static func resourceBytes() throws(TimeglassCurriculumError) -> Data
    static func checkPositions(_ entries: [TimeglassCurriculumEntry]) throws(TimeglassCurriculumError)
    static func toggle(pendulum: String, slot: Int, level: PendulumTimeglassLevel) -> TimeglassToggle?     // D7, P1
    static func differences(_ level: PendulumTimeglassLevel, from start: TimeglassSchedule,
                            to target: TimeglassSchedule) -> [TimeglassToggle]                         // D9, P3
    static func contrast(move: TimeglassToggle, reason: String, target: TimeglassSchedule,
                         level: PendulumTimeglassLevel) -> TimeglassContrast?                         // D10, P4
    struct StoredMove: Codable, Sendable, Equatable {  // unkeyed row ["p<k>", slot]
        let pendulum: String; let slot: Int
        init(pendulum: String, slot: Int); init(_ toggle: TimeglassToggle, level: PendulumTimeglassLevel)
        func value(level: PendulumTimeglassLevel) -> TimeglassToggle? }                              // `toggle`
    struct StoredContrast: Codable, Sendable, Equatable { let move: StoredMove; let reason: String }
    struct StoredEntry: Codable, Sendable {            // the stored fields of spec Q8
        init(_ entry: TimeglassCurriculumEntry)
        func entry() throws(TimeglassCurriculumError) -> TimeglassCurriculumEntry }                  // D5 … D13
}
```

`witness(_:)` is the entry's witness for `verify` (`changedEntries: moveCount`, `solutionCount`, `work`,
`contrast`, `certificate: nil`, `contradictsFlag: false`). The tests call `resourceBytes()` (byte comparison with a
canonical re-encoding), `idPrefix`, `digestLine`, `witness(_:)`, `StoredMove`, `StoredContrast` and the three
stored-text helpers; `checkPositions` is reached only through `decode`. The manifest
bounds are the spec's §Input schema; `standardAuthored` is written with explicit types and plain initializer calls
(no nested-closure literals). `maxRepairs` is declared both here (internal, the decoder's P5 bound) and in the
compiler (public, the repair loop's default); both are 8, and a later change may alias the internal one to the
public one.

### Manifest checks, in order (each reason reachable)

1. id a lowercase slug of 1 … 64 (`manifest("id")`; reachable: "Pendulum Timeglass").
2. `CurriculumManifestCheck.validate` with 5 shapes (`manifest("shapes")`, 4 shapes) and 10 recipes
   (`manifest("authored")`, 9 recipes).
3. Per shape, in band order, the first field out of range (`shape(band:reason:)`): `name`, `patterns`, `loops`,
   `amplitudes`, `overlap`, `margin`, `ticks`, `before`, `after`, `mostLocked`, `walk`, `moves`, `slack`, `attempts`
   (`ideas` take any value). Each is a single-field test with no earlier test implying it, so a shape that is valid
   but for one field reports that field (for example a pattern "ll", loop 9, amplitudes 0 … 2, ticks 1 … 3 with loop
   4, walk 0 … 3, moves 1 … 4 with walk 1 … 3; with the window bounds of spec §Input schema also before 0 … 4 with
   ticks 3 … 9 → `before`, after 0 … 4 with ticks 4 … 118 → `after`).
4. Per recipe (`recipe(index:reason:)`, `recipeProblem`):
   1. `start == hidden` → "start" (checked before the build, which would otherwise refuse it first with
      `startSolved`). Reachable: authored 1 with start "0|0".
   2. The level at `start` through `PendulumTimeglassCompiler.level(from:id:budget:)`, id "pt-key", budget 40 → the
      level's `reasonCode` in its own order (version, id, width, pendulums, amplitudes, tracks, offsets, directions,
      marks, loop, holds, locked, horizon, window, budget, startContact, startSolved). Reachable: authored 1 with width
      25 → "r3-g19.width"; a recipe whose start differs from the hidden schedule but synchronizes →
      "r3-g19.startSolved" (`cxSlotRecipe` with start "-|-|0", which synchronizes at tick 4 like its hidden "-|0|-";
      picked on the model at tasks time, re-checked at analyze).
   3. `PendulumTimeglassPuzzle(level:).isBoard(hidden)` false (a slot count other than `loop`, an unsorted or
      repeated slot list, an index of no pendulum, a locked pendulum held other than at its start holds) or
      `physicalJudge(level, hidden)` not synced → "target". Reachable: authored 1 with hidden of three slots;
      authored 3 with the locked p1's hold removed from slot 3 (hidden "0,1|0|0|0" instead of "0,1|0|0|0,1", start
      "0,1|-|0|1" unchanged); a board that does not synchronize (authored 1 with hidden "0|-", `unsynced` on the model;
      "-|0" is the other unsynced board, "-|-" its start, "0|0" its hidden schedule, synced:10; re-checked at analyze).
   4. slack outside 0 … 10 → "slack" (authored 1 with slack 11).
   5. idea nil → "idea" (before the note).
   6. note nil, empty or over 80 characters → "note".
   The probe is not a manifest check: it runs in the compiler's authored check (`.recipe(index:reason:
   "ambiguous")`, `"uncertified"`, `"invalidLevel"`), so the counterexample-1 manifest can be built and compiled
   (spec US5 scenario 3).

Stored form: spec Q8. Digest line: `<final level fingerprint> <moveCount> <target.line>` over id "pendulum-timeglass".
Decode refusals, in order (`decodeCatalog`; spec "Stored catalog refusals" D1 … D17): unreadable bytes or a missing
schema → `resource` (D1); schema other than 1 → `schema(n)` (D2); a missing or mistyped field (P6: a missing
`contrast`) (D3) or a noncanonical seed (D4) → `resource`; per entry: (D5) a level that `PendulumTimeglassLevel.decode`
refuses after the stored object is re-encoded with `CanonicalJSON`, or a level id other than
`CurriculumText.levelID(prefix: "pt", index:)`; (D6) an unknown idea; (D7) a move row that names no pendulum
(`PendulumTimeglassRun.pendulum(_:id:)`) or a slot outside 0 ..< loop; P1 a row of a locked pendulum; (D8) a move
count other than the rows' count; a target that is not a board (`isBoard`); P2 a target that `physicalJudge` does not
synchronize; (D9) P3 rows other than exactly the toggles of `PendulumTimeglassRun.moves(level, start)` whose entry
differs between the start and the target, in that order; (D10) a contrast whose row fails D7 or whose reason is not
the `canonicalText` of `physicalJudge` after the toggle (`PendulumTimeglassRun.applied`) or whose toggled schedule
synchronizes; P4 a contrast that is not
the target's first listed toggle (`PendulumTimeglassPuzzle.moves(in:)`); (D11) a slot outside 0 ..< 20, a negative
attempt, a negative repair count, P5 a repair count above 8, a solution count other than 1; (D12) a witness that
`PendulumTimeglassReplay.verify` refuses; (D13) a world other than index / 10 + 1 or a tier other than the world →
`resource`. Then over the catalog (`checkPositions`): (D14) an entry count other than 100, (D15) an index other than
the position or a band other than index / 20, (D16) an `authored` other than (index mod 20 < 2), idea and note not
present exactly when authored → `resource`; last (D17) a stored digest that differs → `digest`.

## PendulumTimeglassCompiler.swift (agent A)

```swift
public enum PendulumTimeglassCompiler {
    public static let workBudget: Int = PendulumTimeglassSolver.defaultBudget   // 4,000,000
    public static let maxRepairs: Int = 8
    public static func level(from recipe: TimeglassRecipe, id: String,
                             budget: Int) throws(PendulumTimeglassError) -> PendulumTimeglassLevel
    public static func generate(_ shape: TimeglassBandShape,
                                random: inout SeededRandom) -> Result<TimeglassRecipe, CurriculumRejection>
    public static func repair(_ recipe: TimeglassRecipe, competitor: TimeglassSchedule,
                              mostLocked: Int) -> TimeglassRecipe?
    public static func accept(_ level: PendulumTimeglassLevel, target: TimeglassSchedule, moves: ClosedRange<Int>,
                              slack: Int) -> Result<TimeglassWitness, CurriculumRejection>
    public static func geometryKey(_ recipe: TimeglassRecipe) -> String
    public static func ideas(_ level: PendulumTimeglassLevel, witness: TimeglassWitness) -> Set<TimeglassIdea>
    public static func compile(_ manifest: TimeglassCurriculumManifest)
        throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum
    public static func compileBand(_ manifest: TimeglassCurriculumManifest,
                                   band: Int) throws(TimeglassCurriculumError) -> [TimeglassCurriculumEntry]
    public static func compileSlot(_ manifest: TimeglassCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(TimeglassCurriculumError) -> TimeglassCurriculumEntry
}
```

Internal declarations, as installed:

```swift
// No key or bound constants of its own (analyze M5): the compiler reads TimeglassCurriculumManifest.keyID ("pt-key"),
// keyBudget (40), moveBounds (1 … 12) and PendulumTimeglassCurriculum.idPrefix ("pt"), all declared by agent B.
typealias Level = PendulumTimeglassLevel; typealias Run = PendulumTimeglassRun
typealias Manifest = TimeglassCurriculumManifest
static let duetPendulums: Int = 2; static let trioPendulums: Int = 3; static let quartetPendulums: Int = 4
static let reachAmplitude: Int = 3; static let cycleLoop: Int = 5      // the idea thresholds of spec §Ideas
static let holdClasses: Int = 4                                        // none, 0 ..< r, r ..< loop, every slot
static func build(_ recipe: TimeglassRecipe, start: TimeglassSchedule, id: String,
                  budget: Int) throws(PendulumTimeglassError) -> PendulumTimeglassLevel
static func copy(_ recipe: TimeglassRecipe, window: [Int]? = nil, locked: [Int]? = nil,
                 start: TimeglassSchedule? = nil) -> TimeglassRecipe
static func recipe(of entry: TimeglassCurriculumEntry) -> TimeglassRecipe
static func isWellFormed(_ recipe: TimeglassRecipe) -> Bool
static func freePendulums(_ recipe: TimeglassRecipe) -> [Int]
static func values(_ recipe: TimeglassRecipe, _ schedule: TimeglassSchedule) -> [Int]?   // domainSizes order
static func goal(_ recipe: TimeglassRecipe) -> [Int]?                                     // values of `hidden`
static func schedule(_ recipe: TimeglassRecipe, values: [Int]) -> TimeglassSchedule?
static func draftPositions(pivots: [Int], amplitudes: [Int], offsets: [Int], directions: [Int], loop: Int,
                           schedule: TimeglassSchedule, through last: Int) -> [[Int]]?    // rows 0 … last
static func draftJudge(_ recipe: TimeglassRecipe, _ schedule: TimeglassSchedule) -> TimeglassJudgement
static func syncTick(_ recipe: TimeglassRecipe, _ schedule: TimeglassSchedule) -> Int?
static func draft(_ shape: TimeglassBandShape,
                  random: inout SeededRandom) -> Result<TimeglassRecipe, CurriculumRejection>
static func firstToggle(_ recipe: TimeglassRecipe) -> TimeglassToggle?
static func probeStart(_ recipe: TimeglassRecipe) -> TimeglassSchedule?
enum ProbeLevel: Sendable { case built(PendulumTimeglassLevel); case synchronizing(TimeglassSchedule) }
static func probeLevel(_ recipe: TimeglassRecipe) -> Result<ProbeLevel, CurriculumRejection>
static func probe(_ recipe: TimeglassRecipe) -> Result<CurriculumProbe, CurriculumRejection>
struct Repaired: Sendable { let recipe: TimeglassRecipe; let rounds: Int; let kinds: [String] }
static func repaired(_ recipe: TimeglassRecipe, mostLocked: Int,
                     maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection>
static func started(_ recipe: TimeglassRecipe, walk: ClosedRange<Int>,
                    random: inout SeededRandom) -> Result<TimeglassRecipe, CurriculumRejection>
static func accept(_ level: PendulumTimeglassLevel, target: TimeglassSchedule, moves: ClosedRange<Int>, slack: Int,
                   budget: Int) -> Result<TimeglassWitness, CurriculumRejection>
struct KeyImage: Encodable, Equatable, Sendable { let loop: Int; let pendulums: [[Int]]; let width: Int
                                                 let window: [Int] }
static func keyImage(_ recipe: TimeglassRecipe, mirrored: Bool) -> KeyImage
static func entry(_ list: [Int], _ index: Int) -> Int                       // list[index], 0 outside the list
static func seenKeys(of entry: TimeglassCurriculumEntry) -> [String]       // key and "pt-key" fingerprint
static func introduction(of idea: TimeglassIdea) -> Int
static func isTaught(_ ideas: Set<TimeglassIdea>, band: Int) -> Bool
struct Accepted: Sendable { let recipe: TimeglassRecipe; let witness: TimeglassWitness; let repairs: Int
                            let slot: Int; let attempt: Int
                            func placed(slot: Int, attempt: Int) -> Accepted }
static func compile(_ manifest: TimeglassCurriculumManifest,
                    onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
    throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum
static func compileDetailed(_ manifest: TimeglassCurriculumManifest, band: Int)
    throws(TimeglassCurriculumError) -> (entries: [TimeglassCurriculumEntry], rejections: [String: Int])
@discardableResult
static func checkAuthored(_ recipe: TimeglassRecipe, index: Int, band: Int,
                          seen: inout Set<String>) throws(TimeglassCurriculumError) -> Accepted
static func candidate(_ shape: TimeglassBandShape, band: Int, random: inout SeededRandom,
                      seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection>
static func placed(_ entry: TimeglassCurriculumEntry, manifest: TimeglassCurriculumManifest,
                   index: Int) throws(TimeglassCurriculumError) -> TimeglassCurriculumEntry
static func finalEntries(_ manifest: TimeglassCurriculumManifest, band: Int,
                         ordered: [Accepted]) throws(TimeglassCurriculumError) -> [TimeglassCurriculumEntry]
static func entry(_ manifest: TimeglassCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                  authored: Bool, varieties: [LevelVariety]) throws(TimeglassCurriculumError)
    -> TimeglassCurriculumEntry
static func varieties(_ manifest: TimeglassCurriculumManifest) -> [LevelVariety]
static func rebudgeted(_ level: PendulumTimeglassLevel, budget: Int) -> PendulumTimeglassLevel?
static let varietySpec: VarietySpec
static func reject(_ reason: String) -> CurriculumRejection
```

Rules:

- `level(from:id:budget:)` builds the level at `start` with the recipe's lists (horizon = window last, startHolds =
  `start.holds`); the hidden schedule is not read. Throws the level's first refusal (`startSolved` when the start
  synchronizes). `build(_:start:id:budget:)` builds at any start (the probe level, the walked start).
- `draft` follows spec clarify "Draws of one attempt" 1 … 8 (the single source of the draw order; not restated
  here): the draft has start = hidden and the shape's slack, or `blocked` or `clash`. `generate` = `draft`. A shape
  the manifest check refuses gives `invalidLevel`: an empty pattern or loop list or an amplitude below 1 before any
  draw, an empty pattern, a loop below 1 or a negative tick after the first three draws (a guard no checked manifest
  reaches; no test asserts it at reconcile).
- `draftPositions`: nil when a pendulum's values form no `ShuttleStep` or the lists differ in length; else rows 0 …
  `last`, row 0 the pivots plus offsets, then per tick t each pendulum k with `!schedule.isHeld(k, atTick: t, loop:)`
  steps once. `draftJudge`: over `draftPositions(…, through: window[1])`, scanning t = 0 … window[1]:
  `BodyContact.first(previous: row t − 1 (nil at 0), current: row t)` → `.contact(t, first, second)`; else window[0] ≤
  t and every bob on its mark → `.synced(t)`; else `.unsynced` at the end. `syncTick` reads `.synced(t)`.
- `firstToggle`: `TimeglassToggle(pendulum: freePendulums(recipe).first, slot: 0)`; nil without a free pendulum.
  `probeStart`: the hidden schedule with that toggle applied (slot list kept sorted). `probeLevel`: the "pt-key" level
  at budget 40 at `probeStart` → `.built`; a `startSolved` refusal → `.synchronizing(probeStart)`; any other refusal
  → `invalidLevel`. `probe` (one round, spec Q2 step 7): `.synchronizing(s)` → `ambiguous(goal: goal(recipe),
  solutions: [values(recipe, s)])` (either vector nil → `invalidLevel`, unreachable for a well-formed draft);
  `.built(level)` → `solve(level, start: recipe.hidden)` (thrown: `invalidLevel`); `trivial` with a certificate and
  `solutionCount == 1` → `settled`; `trivial` with more → `ambiguous(goal: goal(recipe), solutions:
  certificate.solutions)`; `trivial` without certificate → `uncertified`; `solved` → `targetFails`; `unsolvable` →
  `unsolvable`; `undecided` → `undecided`.
- `repair` (research D5): nil when the competitor is not a full schedule of the recipe (`values` nil) or equals the
  hidden schedule, or when either does not synchronize under `draftJudge`; else by c against h: window first c + 1,
  window last c − 1, or a lock of the first free pendulum whose holds differ (while `locked.count < mostLocked` and
  `freePendulums.count ≥ 2`); else nil. `repaired` reads the competitor vector with `schedule(_:values:)`, counts the
  rounds and records each round's kind ("first", "last", "lock") for the probe's report.
- `started`: `int(walk)`; `PuzzleWalk.walk(PendulumTimeglassPuzzle(level: probeLevel), from: hidden, steps: n,
  random:)` (nil → `walk`); `PuzzleReplay.replayed` (nil → `walk`, unreachable); the recipe with that start. The
  probe level here is always `.built` (a settled probe built it; `.synchronizing` gives `invalidLevel`). A walk may
  return to the hidden schedule: `started` succeeds and the candidate's level at that start is refused `startSolved`,
  so the attempt is `invalidLevel` (catalog index 31, attempt 1: p1 s2, p1 s1, p1 s2, p1 s1; probe band index 1,
  k 156).
- `accept` (research D7): `physicalJudge(level, target)` synced (`targetFails`);
  `PendulumTimeglassSolver.solve(level, start: nil, budget: workBudget)` (thrown: `invalidLevel`); then
  `CurriculumAcceptance.accept` with the summary of spec Q4, `largestBudget` 40 and `replays` = `verify` on
  `rebudgeted(level, budget: moveCount + slack)` (nil: `unverified`). The internal overload takes `budget:` (tests:
  0 and 1).
- Candidate (internal `candidate(_:band:random:seen:)`): generate, repaired (`shape.mostLocked`, rounds counted for
  `repairs`), started (`shape.walk`), level at the start ("pt-key", 40; `invalidLevel`), accept (`shape.moves`,
  `shape.slack`), ideas (`untaught`), seen (`duplicate`); order = moveCount, fingerprint = the "pt-key" level's at
  budget 40, key = `geometryKey`.
- Authored (internal `checkAuthored`): the repair loop with 0 rounds (`invalidLevel`, the probe's reasons, a second
  synchronizing schedule `ambiguous`), the "pt-key" level at budget 40 (its reason code), acceptance with moves 1 …
  12 and the recipe's slack, the idea check against its band (`untaught`), the seen check (`duplicate`); refused
  with `recipe(index:reason:)`; never checked against the band shape.
- `geometryKey` (spec clarify Q5; research D8): `CanonicalJSON.leastFingerprint([keyImage(r, mirrored: false),
  keyImage(r, mirrored: true)]) ?? CanonicalJSON.fingerprint(keyImage(r, mirrored: false))` (no force unwrap).
- Assembly as R03-G17/G18-03: `CurriculumBandAssembly.assemble` per band, `finalEntries` with ids
  `CurriculumText.levelID(prefix: "pt", index:)`, budget moves + slack, world, tier, palette and variety
  (`LevelVarietyPlanner.planCurriculum`, scope "r03-g19"; installed: palettes "brass", "sandglass", "twilight",
  "nocturne", "aurora"; ranges ghostGlow 0.8 … 1.2, echoOpacity 0.85 … 1.15, swingPace 0.9 … 1.1); `compile(_:)` =
  `compile(_:onBand:)` with a no-op = `joinBands` (key `geometryKey` of the entry's recipe, position (band, index)),
  `onBand` called after each band. `compileSlot` runs one generated slot (2 … 19) through
  `CurriculumBandFiller.fillOne` with the given seen set and returns that slot's finished entry at its filler index;
  slot outside 2 … 19 → `.shape(band:reason: "position")`; `placed(_:manifest:index:)` moves it to the stored index.
- Ideas (spec §Ideas): `hold` a witness toggle whose pendulum is absent from that slot of the level's start; `release`
  one whose pendulum is present; `lock` a locked pendulum; `dodge` `physicalJudge(level, level.startSchedule)` is a
  contact; `duet` 2 or more free pendulums; `window` window[1] > window[0]; `trio` 3 or more pendulums; `reach` an
  amplitude of 3 or more; `quartet` 4 pendulums; `cycle` loop ≥ 5. Introduced (band indices 0 … 4): `hold`,
  `release`; `lock`, `dodge`; `duet`, `window`; `trio`, `reach`; `quartet`, `cycle`.

## Tests

- `PendulumTimeglassCompilerTests` (agent A), with `enum TimeglassCompilerFixtures` (research D11): `smallManifest` and
  `smallShapes` (key-disjoint classes), `exhaustedShape` (pattern "ff", loop 2, A 4 … 4, overlap 0 … 0, margin 4 … 4,
  ticks 2 … 4, attempts 5), `crossBandManifest` (`smallManifest` with authored index 8 replaced by the line mirror of
  authored index 2, tagged `lock` with its own note), `cxSlotRecipe` (spec counterexample 1 with start "0|0|-", slack 4,
  idea `hold`, its own note), `cxStillRecipe` (`cx-still`'s data with hidden "-|0"), `firstDrafts` (five
  `TimeglassFirstDraft` rows of spec "Model predictions": band, level seed, draft and attempt draws, width, loop,
  pendulum rows, locked, window, hidden line, the verdict and, for bands 1 and 5, moves and repairs; the attempt seed is
  derived), `seededDrafts(band:)` (20 per standard shape from `derive(derive(0x5EED_1903, index: UInt64(1 + b)), index:
  UInt64(i))`), `repairSeeds` (three `TimeglassRepairSeed` rows: band, attempt, kind, window and locked after the round;
  the accepted window-first, window-last and lock seeds of research D5), `mirrored(_:)` and `relisted(_:)` (the line
  mirror and the reversed pendulum order of a recipe, as `g1903/dup.py`; "both" is `relisted(mirrored(r))`, the two
  commute) and `advanced(seed:draws:)` (a fresh generator after n `next()` calls). Each is a `static let` or `static
  func` exactly as the frozen name list of tasks.md states; B's tests and the probe reference them and never redefine
  them. Cases: the level of a recipe; the five first drafts (recipe fields, draws by generator equality, verdict through
  `candidate`; hard model values); `draftPositions` equal to `PendulumTimeglassRun.positions(probeLevel, hidden)` on the
  shared ticks and to `TimeglassFixtures.plainPositions` on the seeded drafts; `draftJudge` equal to `physicalJudge` for
  the hidden schedule and every certificate solution; `goal` and `schedule(_:values:)` against the run's
  `schedule(_:values:)`; `firstToggle` equal to the run's first listed toggle; the three counterexamples with the spec's
  numbers (1: cx-slot probe `trivial`, 2 solutions "-|-|0" and "-|0|-", work 15, 8 certificate entries, competitor tick
  4 = hidden tick 4, `repair` nil, `ambiguous` in every band and as an authored recipe `recipe(index:reason:
  "ambiguous")`; 2: the band-1 clash draft with its positions at ticks 0 … 6 and the contact on 5 at tick 6; 3: the
  outOfBand draft (index 24, attempt 4, start "0,1|0|0,1"), cx-flag solved in 2 toggles, target "1|0", count 1,
  `contradictsFlag` → `unverified`, unflagged at budget 40 `outOfBand` against 3 … 5, cx-tight `unverified` at its
  budget 1 and `outOfBand` at 40); cx-still as a recipe: probe start "0|0" synchronizes, `ambiguous`; each reason of
  research D14 reached by its named fixture or asserted absent; the three repair kinds on their seeds; `accept`'s
  checks; `ideas` for one level per idea; both key images of authored 7 keep 1 solution and 4 moves; the key ignores the
  mirror and relisting and sees a moved mark or window; the small manifest (its compilation band by band: ids, budgets,
  worlds, slots, uniqueness by `plainCount`, `compileSlot` per generated slot of its first band); the exhausted band
  `.exhausted(band: 0, level: 2, rejections: ["blocked": 5])`; an authored refusal per compiler reason (`ambiguous`,
  `invalidLevel`, `untaught`, `duplicate`); the cross-band duplicate `.exhausted(band: 4, level: 80, rejections:
  ["duplicate": 1])`; the candidate step reports only named reasons; the bound per (pattern, loop) of `standardShapes`
  (2^(free · loop) ≤ 32,768).
- `PendulumTimeglassCurriculumTests` (agent B): 100 levels in band order; on all 100, from the stored resource decoded
  once: the witness verifies within the budget and replays through the public play with a commit; a fresh solve gives
  `solved`, count 1, the stored moves and target; its certificate re-checks to 1 (`verifyCertificate`);
  `TimeglassSolverFixtures.plainCount` is 1; `plainNearestDepth` equals the move count; `certify` agrees (uniqueness
  `.goal`, `FairnessBudget(minLength: 1, maxLength: moveCount, maxBranching: 32, nodeBudget:
  FairnessBudget.maxNodes)`, `.valid`, `solvedStates == 1`, `shortest == moveCount`); the hidden schedule
  synchronizes; `draftPositions` of the recipe equals the level's positions (SC-R03G1903-009); the contrast is the
  first listed toggle with its judgement; fingerprints ("pt-key" at 40 and stored) and keys distinct; authored first
  with ideas (tag among them), notes, moves, budgets, witnesses, contrasts, work and certificates of the spec; ideas
  in order; moves non-decreasing per band and medians strictly rising; world and tier; digest pinned
  (`digestIsPinned`: "RECORD" until two agreeing host runs, through a non-failing helper that prints `PROBE
  curriculum-digest <value>`, not `TimeglassFixtures.checkPin`; installed pin
  1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b, equal to the model);
  authored 1's "pt-key" fingerprint begins `d0348ab8d7025097552e`, authored 7's `f7543b6da48172052fc4`, pt-001's
  stored fingerprint `98291b89a05141fc915f` and its line ends " 2 0|0" (hard); pt-003's line start, pt-100's line end
  and the slot-2 attempts printed against the model (`PROBE curriculum-model …`, not asserted); the resource equals a
  fresh compile (each band one parameterized case through `compileBand`, printing `PROBE curriculum-compile-seconds
  <s> band <b>`; one slot per band through `compileSlot`); another seed changes generated levels only (band index 0
  only); seeds 0 and `UInt64.max` (band index 0); at least 6 manifest refusals (each reason above, with the inputs
  named there); one unfillable band through `compile` of the small manifest (no partial catalog); authored cx-slot
  refused `ambiguous`; decode refusals D1 … D17 (36 tampers: the spec's 30 of SC-R03G1903-007 and one per sub-check the
  spec names without a tamper: D1 the `schema` key removed, D10 a contrast row ["p4", 0], D11 `attempt` −1 and `repairs`
  −1, D13 tier 2, D16 an idea on pt-003; the P1 tamper takes the first stored entry with a locked pendulum and a
  move row, pt-021 (authored 3, p1 locked: its ["p0", 1] as ["p1", 1]; printed `PROBE curriculum-p1-entry`); P1 … P6
  each on a tampered copy whose digest was recomputed and which differs
  from the stored bytes only in the intended field, its untampered sibling decoding); authored 7 mirrored, relisted and
  both: `geometryKey` equal, "pt-key" `fingerprint`s pairwise different (4), 1 solution and 4 moves each, and each copy
  refused `duplicate` by `checkAuthored` in band index 3 with a seen set holding authored 7's keys (`seenKeys(of:)`) and
  `untaught` in band index 2 (SC-R03G1903-003).
- `PendulumTimeglassProbeTests` (lead; research D16): per standard band (parameterized 0 … 4) the candidate step from
  the spec's grounding seeds until 20 acceptances (CI; check `probe`) or exactly 1,000 attempts (`VC_PROBE_FULL=1`;
  check `probe-full`), printing
  `PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n> …] moves=[<n>:<count> …] median=…
  repairs=[<n>:<count> …] repairsMax=… repairKinds=[first:<n> last:<n> lock:<n>] probeStartSynced=… workMedian=…
  workMax=… certificateMax=… drafts=… positionsChecked=… judgeChecked=… firstToggleChecked=… goalChecked=…
  walkChecked=… keyImages=… keySeconds=… seconds=…` as each band finishes, with the model figure beside it; every
  draft checked: `draftPositions` against the probe level's positions and `plainPositions`, `draftJudge` against
  `physicalJudge` (hidden schedule and, when ambiguous, the competitor), `firstToggle` and `goal` against the run;
  asserts only that every band accepts at least one candidate, that the checks agree and that no unreachable reason
  of research D14 occurs; `writeCurriculum` compiles through `compile(_:onBand:)` (printing `PROBE compile band <b>
  seconds=<s>`), prints the digest, `PROBE curriculum-model-digest equal|differ`, every digest line and the byte
  count, and writes the resource when `VC_WRITE_CURRICULUM` is set ("1" names the module resource), else does
  nothing.
