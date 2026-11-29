# API contract: R02-G24-02 (additions to CrystalQuarryCore)

```swift
extension CrystalQuarryError { case generation(Int); case witness(String) }    // r02-g24.generation, .witness
public struct CrystalQuarryManifestEntry: Sendable, Hashable, Codable { public let number: Int
    public let plannedSeed: UInt64; public let band: Int; public let budget: Int; public let emphasis: String
    public let concept: String }
public enum CrystalQuarryManifest { public static let provenance: String
    public static let entries: [CrystalQuarryManifestEntry] }                  // 100
public struct CrystalQuarrySolution: Sendable, Equatable { public let moves: [CrystalQuarryMove]
    public let actions: [CrystalQuarryAction]                                  // selects, splits, lifts, then .commit
    public let work: Int; public let countsByDepth: [Int]; public let nearestMissLoss: Int
    public let nearestMiss: CrystalQuarryPlan; public let nearestMissFailure: CrystalQuarryFailure?
    public var length: Int { get } }                                           // moves.count
public struct CrystalQuarryDifficulty: Sendable, Hashable, Codable { public let witnessLength: Int
    public let latticeCells: Int; public let chunks: Int; public let planes: Int; public let gemNodes: Int
    public let targets: Int; public let criticalNodes: Int; public let criticalSeams: Int; public let energySlack: Int
    public let moveSpace: Int; public let searchedBelow: Int; public let work: Int; public let nearestMiss: Int
    public init(level: CrystalQuarryLevel, solution: CrystalQuarrySolution) }
public enum CrystalQuarrySolver {
    public static let workBound: Int                                             // 50 000
    public static func loss(_ level: CrystalQuarryLevel, _ report: CrystalQuarryReport) -> Int
    public static func solve(_ level: CrystalQuarryLevel, maxDepth: Int) -> CrystalQuarrySolution? }
public struct CrystalQuarryBandProfile: Sendable, Hashable { /* width, height, seeds, planes, plan, targets,
    otherNodes, energySlack, criticalNodeChance, criticalSeamChance */ public static func band(_ band: Int) -> Self }
public struct CrystalQuarryGeneratedLevel: Sendable, Equatable { public let entry: CrystalQuarryManifestEntry
    public let level: CrystalQuarryLevel; public let solution: CrystalQuarrySolution
    public let difficulty: CrystalQuarryDifficulty; public let skipped: Int }
public enum CrystalQuarryGenerator {
    public static let candidateBound: Int                                        // 1 024
    public static func generate(_ entry: CrystalQuarryManifestEntry, previous: CrystalQuarryLevel?)
        throws(CrystalQuarryError) -> CrystalQuarryGeneratedLevel }
public enum CrystalQuarryCatalog {
    public static let catalogID: String                                          // "crystal-quarry"
    public static func levels() throws(CrystalQuarryError) -> [CrystalQuarryGeneratedLevel]   // cached per process
    public static func digest(_ levels: [CrystalQuarryLevel]) -> String }
public struct CrystalQuarryWitness: Sendable, Equatable, Codable {
    public static let schema: Int                                                // 1
    public init(generated: CrystalQuarryGeneratedLevel)
    public static func digest(plan: CrystalQuarryPlan, selected: CrystalQuarryPlane, spent: Int) -> String
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(CrystalQuarryError) -> CrystalQuarryWitness
    public func verify() throws(CrystalQuarryError) }                         // replays the actions; .witness on mismatch
```
