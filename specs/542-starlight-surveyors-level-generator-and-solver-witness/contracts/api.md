# API contract: R02-G25-02 (additions to StarlightSurveyorsCore)

Every public symbol carries `///` documentation; everything a consumer does not need is `internal` (the skip reasons,
the draw tries, the pass memo, the replay helper). Feature 541's public API is unchanged.

```swift
extension StarlightSurveyorsError { case generation(Int); case witness(String) }  // r02-g25.generation, .witness
public struct StarlightSurveyorsManifestEntry: Sendable, Hashable, Codable { public let number: Int
    public let plannedSeed: UInt64; public let band: Int; public let budget: Int; public let emphasis: String
    public let concept: String; public let keepOut: String
    public var witnessPath: String { get } }              // "docs/games/starlight-surveyors/levels/NNN.witness.json"
public enum StarlightSurveyorsManifest { public static let provenance: String
    public static let entries: [StarlightSurveyorsManifestEntry] }               // 100
public struct StarlightSurveyorsLoss: Sendable, Hashable, Codable, Comparable { public let unlocked: Int
    public let failing: Int; public let errors: [StarlightSurveyorsFraction]     // pair order; sum compared exactly
    public static func < (a: Self, b: Self) -> Bool }                           // unlocked, failing, error sum
public struct StarlightSurveyorsSolution: Sendable, Equatable { public let moves: [StarlightSurveyorsMove]
    public let actions: [StarlightSurveyorsAction]                              // the moves, then .commit
    public let work: Int; public let countsByDepth: [Int]; public let posesSettled: Int; public let passing: [Int]
    public let nearestMissLoss: StarlightSurveyorsLoss; public let nearestMiss: [StarlightSurveyorsMove]
    public let nearestMissFailure: StarlightSurveyorsFailure?
    public var length: Int { get } }                                            // turns and zooms in moves
public struct StarlightSurveyorsDifficulty: Sendable, Hashable, Codable { public let witnessLength: Int
    public let turns: Int; public let zooms: Int; public let checkpoints: Int; public let pairs: Int
    public let plainStars: Int; public let designatedStars: Int; public let brightStars: Int; public let lenses: Int
    public let smallestRadius: Int; public let turnable: Int; public let zoomSettings: Int; public let posesSettled: Int
    public let passing: [Int]; public let budgetSlack: Int; public let countsByDepth: [Int]; public let work: Int
    public let nearestMiss: StarlightSurveyorsLoss
    public init(level: StarlightSurveyorsLevel, solution: StarlightSurveyorsSolution) }
public enum StarlightSurveyorsSolver {
    public static let workBound: Int                                            // 486_031
    public static func passes(_ level: StarlightSurveyorsLevel, checkpoint: Int, pose: StarlightSurveyorsPose) -> Bool
    public static func loss(_ level: StarlightSurveyorsLevel, locked: Int,
        pose: StarlightSurveyorsPose) -> StarlightSurveyorsLoss
    public static func solve(_ level: StarlightSurveyorsLevel, maxDepth: Int) -> StarlightSurveyorsSolution?
    public static func actions(_ moves: [StarlightSurveyorsMove]) -> [StarlightSurveyorsAction] }
public struct StarlightSurveyorsBandProfile: Sendable, Hashable { /* turnable, zooms, checkpoints, pairs, plan,
    bright, plain, radius, near */ public static func band(_ band: Int) -> Self }
public struct StarlightSurveyorsGeneratedLevel: Sendable, Equatable {
    public let entry: StarlightSurveyorsManifestEntry; public let level: StarlightSurveyorsLevel
    public let solution: StarlightSurveyorsSolution; public let difficulty: StarlightSurveyorsDifficulty
    public let skipped: Int }
public enum StarlightSurveyorsGenerator {
    public static let candidateBound: Int                                       // 1_024
    public static func generate(_ entry: StarlightSurveyorsManifestEntry, previous: StarlightSurveyorsLevel?)
        throws(StarlightSurveyorsError) -> StarlightSurveyorsGeneratedLevel }
public enum StarlightSurveyorsCatalog {
    public static let catalogID: String                                         // "starlight-surveyors"
    public static func levels() throws(StarlightSurveyorsError) -> [StarlightSurveyorsGeneratedLevel]  // cached
    public static func digest(_ levels: [StarlightSurveyorsLevel]) -> String }
public struct StarlightSurveyorsWitness: Sendable, Equatable, Codable {
    public static let schema: Int                                               // 1
    public init(generated: StarlightSurveyorsGeneratedLevel)
    public static func canonicalText(_ position: StarlightSurveyorsPuzzle.Position) -> String
        // "pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s"
    public static func digest(_ position: StarlightSurveyorsPuzzle.Position) -> String       // 16 hex characters
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(StarlightSurveyorsError) -> StarlightSurveyorsWitness
    public func verify() throws(StarlightSurveyorsError) }                      // replays; .witness on mismatch
// Also public, Codable and Hashable: StarlightSurveyorsCounterexample, StarlightSurveyorsWitnessReport,
// StarlightSurveyorsWitnessCheckpoint, StarlightSurveyorsWitnessPair (fields as data-model.md).
```

The solver's moves are legal puzzle moves of `StarlightSurveyorsPuzzle` in order, so `PuzzleValidator` replays them;
`actions(_:)` maps `turn`, `zoom` and `lock` to the play actions of the same names and appends `.commit`. Public names
beyond this contract, if the implementation needs them, are added in the task that introduces them with a reason, as
features 531 and 541 did.

## Public names added beyond the contract (feature 542, T-R02G2502-002 … 006; listed by T-R02G2502-014)

- Memberwise `public init` of `StarlightSurveyorsLoss` (`unlocked:failing:errors:`), `StarlightSurveyorsSolution`,
  `StarlightSurveyorsDifficulty`, `StarlightSurveyorsGeneratedLevel`, `StarlightSurveyorsBandProfile`
  (`turnable:zooms:checkpoints:pairs:plan:bright:plain:radius:near:`, with its nine public fields) and
  `StarlightSurveyorsManifestEntry` (`number:plannedSeed:band:budget:emphasis:concept:keepOut:`): the solver, generator,
  witness and tests build expected values with them (the loss-order tests, the impossible-profile refusal, the edited
  witnesses), as feature 532's content types do.
- The public stored fields of `StarlightSurveyorsWitness` (`number`, `level`, `actions`, `digests`, `fingerprints`,
  `report`, `counterexample`, `difficulty`, `skipped`) with its `init(from:)` and `encode(to:)`, and the witness parts
  `StarlightSurveyorsCounterexample` (`depth`, `states`, `countsByDepth`, `nearestMiss`, `moves`, `failure`,
  `failureWords`), `StarlightSurveyorsWitnessPair` (`star`, `lens`, `camera`, `u`, `v`, `residual`, `error`),
  `StarlightSurveyorsWitnessCheckpoint` (`checkpoint`, `pose`, `pairs`) and `StarlightSurveyorsWitnessReport`
  (`checkpoints`, `outcome`): the stored form of clarification Q5, readable by the later renderer, the regression net of
  R02-G25-08 and the tests.
