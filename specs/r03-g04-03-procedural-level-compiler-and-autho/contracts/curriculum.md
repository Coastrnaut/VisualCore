# Contract: shared curriculum text, Harmonic Archipelago compiler and curriculum (R03-G04-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreSimulation/CurriculumText.swift (agent A, shared, game-free)

```swift
public enum CurriculumText {
    /// Whether `id` is 1 … maxLength Unicode scalars, each in [a-z0-9-]. O(length).
    public static func isSlug(_ id: String, maxLength: Int) -> Bool
    /// `value` as exactly 16 lowercase hex digits (leading zeros). O(1).
    public static func seedHex(_ value: UInt64) -> String
    /// The seed of a 16-character hex text: nil unless `text.utf8.count == 16` and `UInt64(text, radix: 16)` reads it
    /// (exactly the earlier games' rule). O(1).
    public static func seed(hex text: String) -> UInt64?
    /// `values` in decimal joined by ","; "" for none. O(n).
    public static func joined(_ values: [Int]) -> String
    /// `StableHash.sha256Hex` of the UTF-8 of "<id>\n" followed by each line and "\n". O(total length).
    public static func catalogDigest(id: String, lines: [String]) -> String
}
```

## HarmonicArchipelagoCurriculum.swift (agent C)

```swift
public enum ArchipelagoIdea: String, Sendable, Codable, CaseIterable {
    case oneBridge, tuneBack, sharedIsland, storm, clearance, overtone, drift, practice
}
public struct ArchipelagoRecipe: Sendable, Equatable {
    public let islands: [ArchipelagoIsland]       // startMode / startStep are the level's start
    public let bridges: [ArchipelagoBridge]
    public let stones: [ArchipelagoStone]
    public let volumes: [ArchipelagoVolume]
    public let clearance: Int
    public let drift: Int
    public let target: ArchipelagoSettings
    public let slack: Int
    public let idea: ArchipelagoIdea?
    public let note: String?                      // 1 … 80 characters
    public init(...)                              // memberwise
}
public struct ArchipelagoBandShape: Sendable, Equatable {
    public let name: String
    public let islands: Int                       // 2 … 8; bridges = islands − 1
    public let tuned: ClosedRange<Int>            // tuned islands, within 1 … islands
    public let modeCount: Int                     // 1 … 6 modes per tuned island
    public let stepCount: Int                     // 1, 4, 8 or 16 steps per tuned island
    public let stonesPerBridge: ClosedRange<Int>  // within 0 … 6
    public let volumes: ClosedRange<Int>          // within 0 … 16
    public let clearance: Bool                    // u/8 when true
    public let overtones: ClosedRange<Int>        // bridges with one fixed mode, within 0 … islands − 1
    public let drift: ClosedRange<Int>            // within 0 … 512
    public let segments: Int                      // 8, 16 or 32
    public let tunes: ClosedRange<Int>            // within 1 … 30
    public let slack: Int                         // 0 … 10
    public let attempts: Int                      // 1 … 10,000
    public init(...)                              // memberwise
}
public struct ArchipelagoCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public static let authoredPerBand = 2
    public let id: String; public let seed: UInt64; public let shapes: [ArchipelagoBandShape]
    public let authored: [ArchipelagoRecipe]
    public init(id:seed:shapes:authored:) throws(ArchipelagoCurriculumError)   // checks in the file header's order
    public static let standard: ArchipelagoCurriculumManifest   // id "harmonic-archipelago", spec table, 10 recipes
}
public struct ArchipelagoCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let level: HarmonicArchipelagoLevel
    public let target: ArchipelagoSettings; public let tunes: [HarmonicArchipelagoPuzzle.Move]
    public let tuneCount: Int; public let fewestMoves: Int; public let solvingSettings: Int
    public let contrast: ArchipelagoContrast?; public let idea: ArchipelagoIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                              // memberwise
}
public enum ArchipelagoCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String                 // "r3-g04.curriculum"
}
public struct ArchipelagoCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "HarmonicArchipelagoCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [ArchipelagoCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }             // spec clarification 4, via CurriculumText.catalogDigest
    public func encoded() -> Data                 // research D5
    public static func decode(_ data: Data) throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum
    public static func load() throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum   // Bundle.module
}
```

Manifest checks (in order): id slug ("id"); 5 shapes ("shapes"); 10 recipes ("authored"); per shape name 1 … 32,
islands, tuned, modeCount, stepCount, stonesPerBridge, volumes, overtones, drift, segments, the largest setting count
((modeCount · stepCount) ^ tuned.upperBound ≤ 65,536, "settings"), tunes, slack, attempts; per recipe the level
initializer's checks with id "ha-key" and budget 50 (reason the refused field), a setting count ≤ 65,536
("settings"), the target in range with fixed controls 0 ("target"), a start other than the target ("start"), slack,
an idea, a note.

## HarmonicArchipelagoCompiler.swift (agent B)

```swift
public enum HarmonicArchipelagoCompiler {
    public static let workBudget = 1_000_000
    public static let maxRepairs = 3
    public static let unit = 16_384               // research D2
    public static func level(from recipe: ArchipelagoRecipe, id: String,
                             budget: Int) throws(HarmonicArchipelagoError) -> HarmonicArchipelagoLevel
    public static func generate(_ shape: ArchipelagoBandShape, random: inout SeededRandom) -> ArchipelagoRecipe?
    public static func repair(_ recipe: ArchipelagoRecipe, shape: ArchipelagoBandShape) -> ArchipelagoRecipe
    public static func accept(_ level: HarmonicArchipelagoLevel, target: ArchipelagoSettings,
                              tunes: ClosedRange<Int>, slack: Int) -> Result<ArchipelagoWitness, CurriculumRejection>
    public static func geometryKey(_ level: HarmonicArchipelagoLevel) -> String   // id "ha-key", starts 0
    public static func ideas(_ level: HarmonicArchipelagoLevel,
                             witness: ArchipelagoWitness) -> Set<ArchipelagoIdea>
    public static func compile(_ manifest: ArchipelagoCurriculumManifest)
        throws(ArchipelagoCurriculumError) -> ArchipelagoCurriculum
    public static func compileBand(_ manifest: ArchipelagoCurriculumManifest,
                                   band: Int) throws(ArchipelagoCurriculumError) -> [ArchipelagoCurriculumEntry]
}
```

Rules: as Prism Symphony's compiler. The level budget is tunes + slack, capped at 50, so `level(from:id:budget:)` is
called twice per accepted candidate (budget 50 to solve, then the final budget and id). Authored levels use the same
checks with tunes 1 … 50; a failing authored recipe throws `.recipe(index:reason:)`. `compileBand` depends only on
the manifest and the band index, so `compile` equals the concatenation of its 5 bands and the variety plan; a
geometry key repeated across bands throws `exhausted` with `["duplicate": 1]`. The shared filler's `exhausted` maps
to `ArchipelagoCurriculumError.exhausted` with the same values.

## Adoptions (lead)

`HarmonicHelixCurriculum`, `RippleClockworkCurriculum` and `PrismSymphonyCurriculum` keep `isSlug`, `hex`, `joined`
and their digest as internal one-line forwards to `CurriculumText` (`isSlug(id, maxLength: <Level>.maxIDLength)`);
seed parsing calls `CurriculumText.seed(hex:)`. Public API, resources and pins unchanged.
