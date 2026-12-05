# Contract: lifted curriculum helpers, Color Alchemy Spires compiler and curriculum (R03-G05-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreSimulation additions (agent A, shared, game-free)

```swift
// CurriculumText.swift (adds `import Foundation`)
extension CurriculumText {
    /// "<prefix>-" followed by index + 1 in decimal, left-padded with "0" to at least 3 digits ("cas-001";
    /// index 999 gives "cas-1000"). Exactly the earlier games' `levelID`. O(1).
    public static func levelID(prefix: String, index: Int) -> String
    /// Whether `range` lies inside `bounds` (lower ≥ bounds.lower and upper ≤ bounds.upper). O(1).
    public static func isWithin(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool
    /// The bytes of "<name>.json" in `bundle`, or nil when it is missing or unreadable. Reads the file once.
    public static func resourceData(bundle: Bundle, name: String) -> Data?
}
// LevelVariety.swift
extension LevelVarietyPlanner {
    /// `plan(spec, seeds:, bands:)` over bands · perBand levels with seed `SeedDerivation.derive(seed, index: i)` and
    /// band i / perBand for level i. Empty when bands or perBand is below 1. O(bands · perBand).
    public static func planCurriculum(_ spec: VarietySpec, seed: UInt64, bands: Int, perBand: Int) -> [LevelVariety]
}
// SeededRandom+Choice.swift (plan amendment A7, lead)
extension SeededRandom {
    /// The first `count` entries of a Fisher–Yates pass from the front of `values`: for i in 0 ..< taken, entry i is
    /// swapped with entry int(i … n − 1); taken = min(max(count, 0), n); no draw when count ≤ 0. Exactly the
    /// `partialShuffle` of Prism Symphony, Harmonic Archipelago and Color Alchemy Spires, which forward to it.
    /// O(taken).
    public mutating func partialShuffle<T>(_ values: [T], count: Int) -> [T]
}
```

## ColorAlchemySpiresCurriculum.swift (agent C)

```swift
public enum SpireIdea: String, Sendable, Codable, CaseIterable {
    case oneBeam, liftFirst, crossing, rock, fixedSpire, scarceTray, stacking, deepStack, wideBoard, practice
}
public struct SpireRecipe: Sendable, Equatable {
    public let rows: Int; public let columns: Int; public let heights: Int
    public let kinds: [SpireCellKind]            // rows · columns, row-major
    public let target: SpireStacks               // fixed spires' stacks as stored; rocks empty
    public let start: SpireStacks                // plinths' start; rocks and fixed spires as in target
    public let tray: [DiscKind]
    public let beams: [SpireBeam]
    public let slack: Int                        // 0 … 10
    public let idea: SpireIdea?
    public let note: String?                     // 1 … 80 characters
    public init(...)                             // memberwise
}
public struct SpireBandShape: Sendable, Equatable {
    public let name: String                      // 1 … 32 characters
    public let rows: Int; public let columns: Int; public let heights: Int   // level ranges
    public let kinds: Int                        // 1 … 6
    public let beams: ClosedRange<Int>           // within 1 … 12
    public let rowsOnly: Bool
    public let rocks: ClosedRange<Int>; public let fixed: ClosedRange<Int>  // rocks + fixed upper < rows · columns
    public let spare: ClosedRange<Int>           // within 0 … 1
    public let moves: ClosedRange<Int>           // within 1 … 30
    public let slack: Int                        // 0 … 10
    public let attempts: Int                     // 1 … 10,000
    public init(...)                             // memberwise
}
public struct SpireCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public static let authoredPerBand = 2
    public let id: String; public let seed: UInt64; public let shapes: [SpireBandShape]
    public let authored: [SpireRecipe]
    public init(id:seed:shapes:authored:) throws(SpireCurriculumError)   // checks in the file header's order
    public static let standard: SpireCurriculumManifest   // id "color-alchemy-spires", spec table, 10 recipes
}
public struct SpireCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let level: ColorAlchemySpiresLevel
    public let target: SpireStacks; public let moves: [SpireMove]; public let moveCount: Int
    public let changedPlinths: Int; public let solvingStackings: Int
    public let contrast: SpireContrast?; public let idea: SpireIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                             // memberwise
}
public enum SpireCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                // "r3-g05.curriculum"
}
public struct SpireCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "ColorAlchemySpiresCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [SpireCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }            // spec clarification 4, via CurriculumText.catalogDigest
    public func encoded() -> Data                // research D5
    public static func decode(_ data: Data) throws(SpireCurriculumError) -> SpireCurriculum
    public static func load() throws(SpireCurriculumError) -> SpireCurriculum   // CurriculumText.resourceData
}
```

Manifest checks (in order): id slug ("id", `CurriculumText.isSlug` with the level's 64); 5 shapes ("shapes"); 10
recipes ("authored"); per shape name, rows, columns, heights, kinds, beams, rocks and fixed (their uppers below the
cell count), spare, moves, slack, attempts (each `CurriculumText.isWithin` its bounds); per recipe the level
initializer's checks with id "cas-key" and budget 50 (reason the refused field's reason code), the target a board of
the level whose judge solves ("target"), the start other than the target ("start"), slack, an idea, a note.

## ColorAlchemySpiresCompiler.swift (agent B)

```swift
public enum ColorAlchemySpiresCompiler {
    public static let workBudget = 1_000_000
    public static let maxRepairs = 3
    public static func level(from recipe: SpireRecipe, id: String,
                             budget: Int) throws(ColorAlchemySpiresError) -> ColorAlchemySpiresLevel
    public static func arrival(_ recipe: SpireRecipe, beam: SpireBeam) -> HueStep   // the target's trace (D2.4)
    public static func generate(_ shape: SpireBandShape, random: inout SeededRandom) -> SpireRecipe?   // research D2
    public static func repair(_ recipe: SpireRecipe, competitor: SpireStacks) -> SpireRecipe?          // research D3
    public static func accept(_ level: ColorAlchemySpiresLevel, target: SpireStacks, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SpireWitness, CurriculumRejection>
    public static func geometryKey(_ level: ColorAlchemySpiresLevel) -> String     // id "cas-key", plinths empty
    public static func ideas(_ level: ColorAlchemySpiresLevel, witness: SpireWitness) -> Set<SpireIdea>
    public static func compile(_ manifest: SpireCurriculumManifest) throws(SpireCurriculumError) -> SpireCurriculum
    public static func compileBand(_ manifest: SpireCurriculumManifest,
                                   band: Int) throws(SpireCurriculumError) -> [SpireCurriculumEntry]
}
```

Rules: as Harmonic Archipelago's compiler. `repair` returns nil when no change of research D3 applies. The level
budget is moves + slack, capped at 50, so `level(from:id:budget:)` is called twice per accepted candidate (budget 50
to solve, then the final budget and id). `accept` checks, in order: the judge solves the target (`targetFails`), the
solver's kind (`trivial`, `unsolvable`, `undecided`), a certificate (`uncertified`), one solving stacking
(`ambiguous`), the moves range (`outOfBand`), moves + slack ≤ 50 (`overBudget`), a contrast (`noContrast`),
`ColorAlchemySpiresReplay.verify` on the level with its final budget (`unverified`); the filler's seen set gives
`duplicate`, and an idea not introduced by the band gives `untaught`. Authored levels use the same checks with moves
1 … 50; a failing authored recipe throws `.recipe(index:reason:)`. `compileBand` depends only on the manifest and the
band index, so `compile` equals the concatenation of its 5 bands and the variety plan; a geometry key repeated across
bands throws `exhausted` with `["duplicate": 1]`. The shared filler's `exhausted` maps to
`SpireCurriculumError.exhausted` with the same values.

## Adoptions (agents D and E)

`HarmonicHelixCompiler`/`Curriculum` and `RippleClockworkCompiler`/`Curriculum` (agent D), `PrismSymphonyCompiler`/
`Curriculum` and `HarmonicArchipelagoCompiler`/`Curriculum` (agent E) keep `within`, `levelID`, `plannedVariety`
and `resourceData` as internal one-line forwards to the shared helpers (Harmonic Helix's inline id and plan call them
directly). Public API, resources and pins unchanged.
