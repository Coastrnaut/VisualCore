# Contract: shared band filler, Prism Symphony compiler and curriculum (R03-G03-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreSimulation/CurriculumBandFiller.swift (agent A, shared, game-free)

```swift
public struct CurriculumCandidate<Value: Sendable>: Sendable {
    public let value: Value
    public let order: Int                 // the first sort value (moves or turns)
    public let fingerprint: String        // the second sort value; joins `seen`
    public let key: String                // the geometry key; joins `seen`
    public init(value: Value, order: Int, fingerprint: String, key: String)
}
public struct CurriculumRejection: Error, Sendable, Equatable {
    public let reason: String
    public init(reason: String)
}
public enum CurriculumFillError: Error, Sendable, Equatable {
    case shape(String)                                      // "band" < 0, "perBand" < 1, "authored" outside 0 … perBand
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    public var reasonCode: String                           // "vc.curriculum.shape", "vc.curriculum.exhausted"
}
public struct CurriculumBandFill<Value: Sendable>: Sendable {
    public let generated: [CurriculumCandidate<Value>]      // sorted by (order, fingerprint)
    public let rejections: [String: Int]                    // summed over the band's generated levels
    public let seen: Set<String>                            // the input set plus every accepted key and fingerprint
}
public enum CurriculumBandFiller {
    /// Fills the generated positions `authored ..< perBand` of band `band` (global index band · perBand + position):
    /// level seed `SeedDerivation.derive(seed, index:)`, attempt k with `SeededRandom(seed: derive(levelSeed,
    /// index: k))` for k in 0 ..< max(0, attempts); the first accepted candidate ends the attempts.
    public static func fill<Value: Sendable>(
        band: Int, perBand: Int, authored: Int, attempts: Int, seed: UInt64, seen: Set<String>,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(CurriculumFillError) -> CurriculumBandFill<Value>
}
```

## PrismSymphonyCurriculum.swift (agent C)

```swift
public enum PrismIdea: String, Sendable, Codable, CaseIterable {
    case oneChord, turnBack, twoChords, sharedPrism, neighbours, fixedRoot, newChords, practice
}
public struct PrismRecipe: Sendable, Equatable {
    public let prisms: [SpectralPrism]          // `start` is the level's start index
    public let voices: [SpectralVoice]
    public let junctions: [ChordJunction]
    public let neighbours: [NeighbourPair]
    public let target: PrismSettings
    public let slack: Int
    public let idea: PrismIdea?
    public let note: String?                    // ≤ 80 characters
    public init(...)                            // memberwise
}
public struct PrismBandShape: Sendable, Equatable {
    public let name: String
    public let adjustable: Int                  // adjustable prisms
    public let listLengths: [Int]               // allowed-list lengths to draw from (band 5: [5, 6])
    public let fixed: ClosedRange<Int>
    public let shared: ClosedRange<Int>         // prisms on two voices
    public let junctions: ClosedRange<Int>
    public let kinds: [ChordKind]               // taught kinds, in `ChordKind.allCases` order
    public let fixedRoots: ClosedRange<Int>
    public let pairs: ClosedRange<Int>          // listed neighbour pairs
    public let turns: ClosedRange<Int>
    public let slack: Int
    public let attempts: Int
    public init(...)                            // memberwise
}
public struct PrismCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public static let authoredPerBand = 2
    public let id: String; public let seed: UInt64; public let shapes: [PrismBandShape]
    public let authored: [PrismRecipe]
    public init(id:seed:shapes:authored:) throws(PrismCurriculumError)   // slug id, 5 shapes, 10 recipes, ranges
    public static let standard: PrismCurriculumManifest                 // id "prism-symphony", spec table, 10 recipes
}
public struct PrismCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let level: PrismSymphonyLevel
    public let target: PrismSettings; public let turns: [PrismMove]; public let turnCount: Int
    public let fewestSets: Int; public let solvingSettings: Int; public let contrast: PrismContrast?
    public let idea: PrismIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                            // memberwise
}
public enum PrismCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String               // "r3-g03.curriculum"
}
public struct PrismCurriculum: Sendable, Equatable {
    public static let schema = 1
    public let id: String; public let seed: UInt64; public let entries: [PrismCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }           // spec clarification 4
    public func encoded() -> Data               // sorted keys, no whitespace, LF (research D5)
    public static func decode(_ data: Data) throws(PrismCurriculumError) -> PrismCurriculum
    public static func load() throws(PrismCurriculumError) -> PrismCurriculum   // Bundle.module resource
}
```

## PrismSymphonyCompiler.swift (agent B)

```swift
public enum PrismSymphonyCompiler {
    public static let workBudget = 1_000_000
    public static let maxRepairs = 3
    /// The exact level of a recipe (its prisms, voices, junctions and pairs) with `id` and `budget`.
    public static func level(from recipe: PrismRecipe, id: String,
                             budget: Int) throws(PrismSymphonyError) -> PrismSymphonyLevel
    /// A random recipe within `shape` (research D2), drawing only from `random`; nil when no candidate fits.
    public static func generate(_ shape: PrismBandShape, random: inout SeededRandom) -> PrismRecipe?
    /// The recipe with at most `maxRepairs` added pairs or roots that cut extra solutions (research D3).
    public static func repair(_ recipe: PrismRecipe, shape: PrismBandShape) -> PrismRecipe
    /// The acceptance checks in order (plan §Architecture); the rejection or the accepted witness.
    public static func accept(_ level: PrismSymphonyLevel, target: PrismSettings, turns: ClosedRange<Int>,
                              slack: Int) -> Result<PrismWitness, CurriculumRejection>
    /// The fingerprint of the level with id "ps-key" and every start index 0.
    public static func geometryKey(_ level: PrismSymphonyLevel) -> String
    /// The ideas a level and its witness use (spec clarification 3).
    public static func ideas(_ level: PrismSymphonyLevel, witness: PrismWitness) -> Set<PrismIdea>
    public static func compile(_ manifest: PrismCurriculumManifest) throws(PrismCurriculumError) -> PrismCurriculum
    public static func compileBand(_ manifest: PrismCurriculumManifest,
                                   band: Int) throws(PrismCurriculumError) -> [PrismCurriculumEntry]
}
```

Rules: the level budget is turns + slack, capped at 50, so `level(from:id:budget:)` is called twice per accepted
candidate (budget 50 to solve, then the final budget and id). Authored levels use the same checks with turns
1 … 50; a failing authored recipe throws `.recipe(index:reason:)`. `compileBand` depends only on the manifest and the
band index, so `compile` equals the concatenation of its 5 bands and the variety plan; a geometry key repeated across
bands throws `exhausted` with `["duplicate": 1]`. The shared filler's `exhausted` maps to
`PrismCurriculumError.exhausted` with the same values.

## RippleClockworkCompiler.swift (lead, adoption)

`compileDetailed` calls `CurriculumBandFiller.fill` with its existing `candidate` (order = move count) and maps
`CurriculumFillError.exhausted` to `ClockCurriculumError.exhausted`; public API, resource and pins unchanged.
