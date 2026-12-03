# Contract: compiler and curriculum (R03-G02-03)

## RippleClockworkSolver.swift (lead, internal addition)

```swift
extension RippleClockworkSolver {
    /// The result of `solve` plus the number of solving settings whose cost equals the minimal cost (0 unless the
    /// result is `.solved` or `.trivial`). Same search, work and order as `solve`.
    static func solveDetailed(_ level: RippleClockworkLevel, start: ClockSettings? = nil,
                              budget: Int = defaultBudget) throws(ClockSolverError) -> (ClockSolveResult, Int)
}
```

## RippleClockworkCurriculum.swift (agent B)

```swift
public enum ClockIdea: String, Sendable, Codable, CaseIterable { case oneDial, nodeOrder, twoDials, volume, ratio,
    threeDials, twoRatios, practice }
public struct ClockVolumeSpec: Sendable, Equatable { public let tick: Int; public let offset: GridPoint
    public let axis: GridPoint; public let radius: Int; public init(...) }
public struct ClockRecipe: Sendable, Equatable {
    public let gears: [ClockGear]; public let dials: [PhaseDial]; public let ratios: [RatioSelector]
    public let target: ClockSettings; public let nodeTicks: [Int]; public let margin: Int
    public let volumes: [ClockVolumeSpec]; public let slack: Int; public let idea: ClockIdea?; public let note: String?
    public init(...)                                    // memberwise
}
public struct ClockBandShape: Sendable, Equatable {
    public let name: String; public let gears: ClosedRange<Int>; public let dials: Int; public let steps: [Int]
    public let selectors: Int; public let ratioChoices: Int; public let nodes: ClosedRange<Int>
    public let volumes: ClosedRange<Int>; public let moves: ClosedRange<Int>; public let slack: Int
    public let margin: Int; public let clearance: Int; public let attempts: Int
    public init(...)                                    // memberwise
}
public struct ClockCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public let id: String; public let seed: UInt64; public let shapes: [ClockBandShape]; public let authored: [ClockRecipe]
    public init(id:seed:shapes:authored:) throws(ClockCurriculumError)   // 5 shapes, 10 recipes, slug id
    public static let standard: ClockCurriculumManifest                // id "ripple-clockwork", the band table, 10 recipes
}
public struct ClockCurriculumEntry: Sendable, Equatable { index, band, level: RippleClockworkLevel,
    target: ClockSettings, moves: [ClockMove], moveCount, solvingSettings: UInt64, contrast: ClockContrast?,
    idea: ClockIdea?, note: String?, palette: String, variety: [String: Double] }
public enum ClockCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                       // "r3-g02.curriculum"
}
public struct ClockCurriculum: Sendable, Equatable {
    public static let schema = 1
    public let id: String; public let seed: UInt64; public let entries: [ClockCurriculumEntry]
    public let rejections: [String: Int]
    public var digest: String { get }                   // spec clarification 5
    public func encoded() -> Data                       // sorted keys, no whitespace, LF
    public static func decode(_ data: Data) throws(ClockCurriculumError) -> ClockCurriculum
    public static func load() throws(ClockCurriculumError) -> ClockCurriculum   // Bundle.module resource
    public init(id:seed:entries:rejections:)
}
```

## RippleClockworkCompiler.swift (agent A)

```swift
public enum RippleClockworkCompiler {
    public static let workBudget = 1_000_000
    /// The exact level of a recipe: node centres and radii from the target's hold ticks, volumes off the path
    /// (research D2).
    public static func level(from recipe: ClockRecipe, id: String, budget: Int) throws(RippleClockworkError) -> RippleClockworkLevel
    /// A random recipe within `shape`, drawing only from `random`; nil when no candidate fits.
    public static func generate(_ shape: ClockBandShape, random: inout SeededRandom) -> ClockRecipe?
    /// The acceptance checks in order (plan §Architecture); the rejection or the accepted witness.
    public static func accept(_ level: RippleClockworkLevel, target: ClockSettings, moves: ClosedRange<Int>,
                              slack: Int) -> Result<ClockWitness, ClockRejection>
    /// The geometry key: the fingerprint of the level with id "rc-key", every dial start 0 and every selector start 0.
    public static func geometryKey(_ level: RippleClockworkLevel) -> String
    /// The features a level uses (data model).
    public static func ideas(_ level: RippleClockworkLevel) -> Set<ClockIdea>
    /// Compiles the manifest (plan §Architecture), or one band of it for the per-band resource test.
    public static func compile(_ manifest: ClockCurriculumManifest) throws(ClockCurriculumError) -> ClockCurriculum
    public static func compileBand(_ manifest: ClockCurriculumManifest, band: Int) throws(ClockCurriculumError) -> [ClockCurriculumEntry]
}
public struct ClockRejection: Error, Sendable, Equatable { public let reason: String }
```

Rules: the level budget is minimal moves + slack, capped at 50, so `level(from:id:budget:)` is called twice per
accepted candidate (once with budget 50 to solve, once with the final budget and id). Authored levels use the same
checks with their band's move range widened to 1 … 50; a failing authored recipe throws `.recipe(index:reason:)`.
`compileBand` depends only on the manifest and the band index (seeds come from global level indices), so `compile`
equals the concatenation of its 5 bands and the variety plan.
