# API contract: R02-G23-02 (additions to ErosionPainterCore)

```swift
extension ErosionPainterError { case generation(Int); case witness(String) }   // r02-g23.generation, .witness
extension ErosionPainterLevel {
    public let rainSites: [ErosionPainterCell]?                               // nil: clouds anywhere (feature 521)
    // public init gains `rainSites: [ErosionPainterCell]? = nil` (last parameter)
}
public struct ErosionPainterManifestEntry: Sendable, Hashable, Codable { public let number: Int
    public let plannedSeed: UInt64; public let band: Int; public let budget: Int; public let emphasis: String
    public let concept: String }
public enum ErosionPainterManifest { public static let entries: [ErosionPainterManifestEntry] }   // 100
public struct ErosionPainterDifficulty: Sendable, Hashable, Codable { public let witnessLength: Int
    public let canyonCells: Int; public let boardCells: Int; public let ridges: Int; public let basinCells: Int
    public let editableCells: Int; public let rainSites: Int; public let moveSpace: Int; public let searchedBelow: Int
    public let work: Int; public let nearestMiss: Int }
public struct ErosionPainterSolution: Sendable, Equatable { public let actions: [ErosionPainterAction]
    public let work: Int; public let countsByDepth: [Int]; public let nearestMissLoss: Int
    public let nearestMiss: ErosionPainterArrangement; public let nearestMissFailure: ErosionPainterFailure? }
public enum ErosionPainterSolver {
    public static let workBound: Int                                             // 20 000
    public static func loss(_ level: ErosionPainterLevel, _ report: ErosionPainterReport) -> Int
    public static func solve(_ level: ErosionPainterLevel, maxDepth: Int) -> ErosionPainterSolution? }
public struct ErosionPainterGeneratedLevel: Sendable, Equatable { public let entry: ErosionPainterManifestEntry
    public let level: ErosionPainterLevel; public let solution: ErosionPainterSolution
    public let difficulty: ErosionPainterDifficulty; public let skipped: Int }
public enum ErosionPainterGenerator {
    public static func generate(_ entry: ErosionPainterManifestEntry, previous: ErosionPainterLevel?)
        throws(ErosionPainterError) -> ErosionPainterGeneratedLevel
    public static func catalog() throws(ErosionPainterError) -> [ErosionPainterGeneratedLevel]
    public static func digest(_ levels: [ErosionPainterLevel]) -> String }
public struct ErosionPainterWitness: Sendable, Equatable, Codable {
    public static let schema: Int                                                // 1
    public init(generated: ErosionPainterGeneratedLevel)
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(ErosionPainterError) -> ErosionPainterWitness
    public func verify() throws(ErosionPainterError) }                         // replays the actions; .witness on mismatch
```
