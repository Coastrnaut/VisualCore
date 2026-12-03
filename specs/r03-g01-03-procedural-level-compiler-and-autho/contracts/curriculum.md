# Contract: compiler and curriculum (R03-G01-03)

## HarmonicHelixSolver.swift (lead, internal addition)

```swift
extension HarmonicHelixSolver {
    /// The result of `solve` plus, per spiral, the number of solving settings at that spiral's minimal distance
    /// (empty unless the result is `.solved`). Same enumeration, work and order as `solve`.
    static func solveDetailed(_ level: HarmonicHelixLevel, start: [Int]? = nil,
                              budget: Int = defaultBudget) throws(HarmonicHelixSolverError) -> (HelixSolveResult, [Int])
}
```

## HarmonicHelixCurriculum.swift (agent B)

```swift
public enum HelixIdea: String, Sendable, Codable, CaseIterable { case oneDial, ringOrder, twoDials, volume,
    twoSpirals, threeSpirals, spin, practice }
public struct HelixVolumeSpec: Sendable, Equatable { public let centre: GridPoint; public let radius: Int }
public struct HelixRecipe: Sendable, Equatable {
    public let spirals: [HelixSpiral]; public let dials: [HelixDial]; public let target: [Int]
    public let ringSamples: [[Int]]; public let ringMargin: Int; public let volumes: [HelixVolumeSpec]
    public let spin: Int; public let slack: Int; public let idea: HelixIdea?; public let note: String?
    public init(...)                                    // memberwise
}
public struct HelixBandShape: Sendable, Equatable {
    public let name: String; public let spirals: Int; public let dialsPerSpiral: ClosedRange<Int>
    public let steps: [Int]; public let maxSettingsPerSpiral: Int; public let ringsPerSpiral: ClosedRange<Int>
    public let volumes: ClosedRange<Int>; public let spin: ClosedRange<Int>; public let moves: ClosedRange<Int>
    public let slack: Int; public let harmonics: ClosedRange<Int>; public let samples: Int; public let attempts: Int
    public init(...)                                    // memberwise
}
public struct HelixCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public let id: String; public let seed: UInt64; public let shapes: [HelixBandShape]; public let authored: [HelixRecipe]
    public init(id:seed:shapes:authored:) throws(HelixCurriculumError)   // 5 shapes, 10 recipes, slug id
    public static let standard: HelixCurriculumManifest                // id "harmonic-helix", the band table, 10 recipes
}
public struct HelixCurriculumEntry: Sendable, Equatable { index, band, level: HarmonicHelixLevel, target, turns,
    moves, solvingSettings: UInt64, contrast: HelixContrast?, idea: HelixIdea?, note: String?, palette: String,
    variety: [String: Double] }
public enum HelixCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                       // "r3-g01.curriculum"
}
public struct HelixCurriculum: Sendable, Equatable {
    public static let schema = 1
    public let id: String; public let seed: UInt64; public let entries: [HelixCurriculumEntry]
    public let rejections: [String: Int]
    public var digest: String { get }                   // spec FR-010
    public func encoded() -> Data                       // sorted keys, no whitespace, LF
    public static func decode(_ data: Data) throws(HelixCurriculumError) -> HelixCurriculum
    public static func load() throws(HelixCurriculumError) -> HelixCurriculum   // Bundle.module resource
    public init(id:seed:entries:rejections:)
}
```

## HarmonicHelixCompiler.swift (agent A)

```swift
public enum HarmonicHelixCompiler {
    public static let workBudget = 1_000_000
    /// The exact level of a recipe: rings and radii from the target's samples (research D2), volumes as spheres.
    public static func level(from recipe: HelixRecipe, id: String, budget: Int) throws(HarmonicHelixError) -> HarmonicHelixLevel
    /// A random recipe within `shape`, drawing only from `random`; nil when no candidate fits.
    public static func generate(_ shape: HelixBandShape, random: inout SeededRandom) -> HelixRecipe?
    /// The acceptance checks in order (plan §Architecture); the rejection reason or the accepted witness.
    public static func accept(_ level: HarmonicHelixLevel, moves: ClosedRange<Int>) -> Result<HelixWitness, HelixRejection>
    /// The geometry key: the fingerprint of the level with id "hh-key" and every dial start 0.
    public static func geometryKey(_ level: HarmonicHelixLevel) -> String
    /// Compiles the manifest (plan §Architecture).
    public static func compile(_ manifest: HelixCurriculumManifest) throws(HelixCurriculumError) -> HelixCurriculum
}
public struct HelixRejection: Error, Sendable, Equatable { public let reason: String }
```

Rules: the level budget is minimal moves + slack, capped at 50, so `level(from:id:budget:)` is called twice per
accepted candidate (once with budget 50 to solve, once with the final budget and id). Authored levels use the same
checks with their band's move range widened to 1 … 50; a failing authored recipe throws `.recipe(index:reason:)`.
