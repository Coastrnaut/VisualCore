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

## Public names beyond this contract (feature 522, T-R02G2302-002 … 007)

The implementation exposes these additional public names; each is documented in the source:

- `ErosionPainterLevel.isRainSite(_:)` and `rainSiteCounts`: the play's and puzzle's cloud rule and the rain-site range.
- `ErosionPainterBandProfile` (with `band(_:)` and its initializer): the measured band profiles (research R4), read by
  the generator tests and later features.
- `ErosionPainterGenerator.catalogID` ("erosion-painter"), `candidateBound` (4 096), `floor` (0) and `ceiling` (40):
  the digest id, the candidate bound and the generated height range, named once for the tests.
- `ErosionPainterManifest.provenance` and `ErosionPainterManifestEntry`'s memberwise initializer.
- `ErosionPainterSolution.length` and its initializer; `ErosionPainterDifficulty.init(level:solution:)`.
- `ErosionPainterWitnessReport` (with `Ledger`, the canyon and ridge entries, `drainCode(_:)` and
  `catchments(_:outlets:)`) and `ErosionPainterCounterexample`: the witness file's terminal erosion report and
  counterexample as typed values; `ErosionPainterWitness`'s stored fields, `canonicalText(arrangement:spent:)` and
  `digest(arrangement:spent:)`, the per-action state digest.

The solver and the generator's probe judge arrangements with the internal `ErosionPainterJudge` (flat arrays, the same
rules as `ErosionPainterErosion.report`, proved equal by `ErosionPainterJudgeTests`); every reported plan is replayed
through the play, whose report must equal the kernel's. `ErosionPainterWitness.verify()` regenerates the accepted
candidate without a previous level: the candidate draw does not depend on the previous level, only the neighbour
rule's skip does, and the neighbour rule is checked by the catalog tests over the whole catalog.
