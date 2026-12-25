# Contract: Pendulum Timeglass solver and replay (R03-G19-02, proposal)

Module `PendulumTimeglassCore`; imports `VisualCoreMath` and `VisualCoreSimulation`. Every public declaration
carries `///` documentation with its cost. None of these names exists under `Packages/` or `Apps/` (2026-12-25).

## New public declarations

```swift
// Core/PendulumTimeglassSolver.swift (agent A)

public enum TimeglassSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int)        // budget outside 1 … 100,000,000
    case start(String)      // "board": the start is not a board of the level
    public var reasonCode: String { "r3-g19.solver" }
}

public struct TimeglassContrast: Sendable, Equatable {
    public let move: TimeglassToggle
    public let reason: TimeglassJudgement
    public init(move: TimeglassToggle, reason: TimeglassJudgement)
}

public struct TimeglassWitness: Sendable, Equatable {
    public let target: TimeglassSchedule
    public let moves: [TimeglassToggle]
    public let changedEntries: Int
    public let solutionCount: Int
    public let work: Int
    public let contrast: TimeglassContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target: TimeglassSchedule, moves: [TimeglassToggle], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: TimeglassContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
    public var moveCount: Int { get }     // moves.count
    public var isUnique: Bool { get }     // solutionCount == 1
}

public enum TimeglassSolverResult: Sendable, Equatable {
    case solved(TimeglassWitness)
    case trivial(TimeglassWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum PendulumTimeglassSolver {
    public static let defaultBudget: Int = 4_000_000
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: PendulumTimeglassLevel, start: TimeglassSchedule? = nil,
                             budget: Int = defaultBudget) throws(TimeglassSolverError) -> TimeglassSolverResult
}

// Core/PendulumTimeglassPuzzle.swift (lead, additive)

extension PendulumTimeglassPuzzle {             // or a method in the struct body
    public func isBoard(_ state: TimeglassSchedule) -> Bool
}

// Core/PendulumTimeglassReplay.swift (agent B)

public enum PendulumTimeglassReplay {
    public static func digest(_ level: PendulumTimeglassLevel, actions: [PendulumTimeglassAction]) -> String
    public static func actions(for witness: TimeglassWitness,
                               in level: PendulumTimeglassLevel) -> [PendulumTimeglassAction]
    public static func verify(_ level: PendulumTimeglassLevel, witness: TimeglassWitness) -> Bool
    public static func verifyCertificate(_ level: PendulumTimeglassLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: TimeglassWitness)
        -> (solution: [TimeglassToggle], shortest: Int, explored: Int)
}
```

## Internal declarations (tests reach them through `@testable import`)

```swift
struct TimeglassJudgementMemo {                 // inside PendulumTimeglassSolver.swift
    init(level: PendulumTimeglassLevel)
    private(set) var runs: Int                  // firstViolation calls so far
    var keptCount: Int { get }                  // kept judgements, at most F (free pendulums); read by the tests
    mutating func judge(_ prefix: [Int]) -> Int?  // == PendulumTimeglassRun.firstViolation(level, prefix: prefix)
}

extension PendulumTimeglassSolver {
    static func searched(_ level: PendulumTimeglassLevel, start: TimeglassSchedule?, budget: Int)
        throws(TimeglassSolverError) -> (result: TimeglassSolverResult, timelineRuns: Int)
    static func contrast(_ level: PendulumTimeglassLevel, target: TimeglassSchedule) -> TimeglassContrast?
}
```

## Committed signatures called (read-only, unchanged)

```swift
// VisualCoreSimulation/CheapestDialSearch.swift
public static func run(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int,
                       violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> CheapestDialOutcome?
// CheapestDialOutcome: search: ProductSearchOutcome, best: [Int]?, bestCost: Int, bestChanged: Int,
//                      steps: [(index: Int, delta: Int)]?
// VisualCoreSimulation/ProductRefutation.swift
// ProductSearchOutcome: work: Int, finished: Bool, solutionCount: Int, refutation: ProductRefutation?
// ProductSearchError: domain(index:), variables(Int), budget(Int), keepLimit(Int)
// ProductRefutation(domainSizes: [Int], entries: [RefutationEntry]); RefutationEntry: deadEnd(prefix:constraint:),
//                   solution([Int]); var solutions: [[Int]]
public static func verify(_ refutation: ProductRefutation,
                          violates: (_ prefix: [Int], _ constraint: Int) -> Bool,
                          solves: (_ setting: [Int]) -> Bool) throws(RefutationError) -> Int   // RefutationChecker
// RefutationError: size(String), gap(entry:), overlap(entry:), incomplete, notViolated(entry:), notSolved(entry:)
// VisualCoreSimulation/PuzzleContrast.swift
public static func first<Rules: PuzzleRules, Reason>(_ rules: Rules, from target: Rules.State,
                                                     reason: (Rules.State) -> Reason?)
    -> (move: Rules.Move, reason: Reason)?
// VisualCoreSimulation/PuzzleReplay.swift
public static func digest<Play, Action>(from start: Play, actions: [Action],
                                        apply: (inout Play, Action) -> Void,
                                        fingerprint: (Play) -> String) -> String
public static func replayed<Rules: PuzzleRules>(_ rules: Rules, moves: [Rules.Move],
                                                from start: Rules.State) -> Rules.State?
// VisualCoreSimulation/FingerprintChain.swift (through PuzzleReplay): append(_:), digest, static digest(_:)
// VisualCoreSimulation/PuzzleValidator.swift (tests)
public static func certify<R: PuzzleRules>(_ level: PuzzleLevel<R>, rules: R) -> PuzzleCertificate
// VisualCoreSimulation/LevelWitness.swift: LevelWitness<Rules>.solution, .shortest, .explored (shape only)

// PendulumTimeglassCore (R03-G19-01)
PendulumTimeglassRun.domainSizes(_ level:) -> [Int]
PendulumTimeglassRun.schedule(_ level:, values: [Int]) -> TimeglassSchedule?
PendulumTimeglassRun.constraintCount(_ level:) -> Int                         // 2
PendulumTimeglassRun.firstViolation(_ level:, prefix: [Int]) -> Int?
PendulumTimeglassRun.violates(_ level:, prefix: [Int], constraint: Int) -> Bool
PendulumTimeglassRun.judge(_ level:, _ schedule:) -> TimeglassJudgement
PendulumTimeglassRun.physicalJudge(_ level:, _ schedule:) -> TimeglassJudgement
PendulumTimeglassRun.moves(_ level:, _ schedule:) -> [TimeglassToggle]
PendulumTimeglassRun.applied(_ level:, _ schedule:, _ toggle:) -> TimeglassSchedule?
PendulumTimeglassRun.pendulumID(_ level:, pendulum: Int) -> String?
PendulumTimeglassRun.pendulum(_ level:, id: String) -> Int?
PendulumTimeglassLevel: loop, startHolds, locked, freePendulums, pendulumCount, startSchedule, budget,
                        certifiedImpossible, maxBudget (40), maxPendulums (4), minLoop (2), maxLoop (8)
PendulumTimeglassPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome
PendulumTimeglassAction: toggle(pendulum: String, slot: Int, tick: Int), undo(tick:), redo(tick:),
                         restart(tick:), commit(tick:)
PendulumTimeglassPuzzle(level:): start, moves(in:), apply(_:to:), isSolved(_:)
```

## Behaviour

- `solve`: `budget` outside 1 … `maxBudget` → `.budget(budget)`; then `PendulumTimeglassPuzzle(level:).isBoard(start
  ?? level.startSchedule)` false → `.start("board")`; both before any node. Then `CheapestDialSearch.run(sizes:
  domainSizes(level), start: entry vector of the board, wraps: all false, budget:, keepLimit: certificateLimit,
  violated: memo.judge)`. `.budget` from the shared step rethrows as `.budget(budget)`; any other error, or a nil
  outcome, → `undecided(work: 0)`. Unfinished → `undecided(work:)`; no best → `unsolvable(work:certificate:)`; the
  best vector's `schedule` must exist and `physicalJudge` be `synced`, else `undecided(work:)`; each step (e, ±1) →
  `TimeglassToggle(pendulum: freePendulums[e / loop], slot: e % loop)` (any other step → `undecided`). Witness:
  `changedEntries = bestChanged`, `solutionCount = search.solutionCount`, `work = search.work`, `contrast =
  contrast(level, target:)`, `certificate = search.refutation`, `contradictsFlag = level.certifiedImpossible`;
  `bestCost == 0` → `trivial`, else `solved`.
- `contrast`: `PuzzleContrast.first(PendulumTimeglassPuzzle(level:), from: target, reason: { physicalJudge(level, $0)
  is synced ? nil : that judgement })`; not counted as work; at most 32 judgements.
- `isBoard`: `holds.count == loop`; each list strictly ascending; every index in 0 ..< pendulumCount; for each locked
  pendulum p and slot s, `holds[s].contains(p) == startHolds[s].contains(p)`. Cost O(loop · pendulums).
- `digest`: `PuzzleReplay.digest(from: PendulumTimeglassPlay(level: level), actions: actions, apply: { play, action
  in _ = play.apply(action) }, fingerprint: { $0.fingerprint })`.
- `actions(for:in:)`: toggle i (0-based) → `.toggle(pendulum: pendulumID(level, pendulum: k), slot: s, tick: i +
  1)`; then `.commit(tick: n + 1)`; any toggle whose id is nil → `[]`.
- `verify`: true exactly when the target is a board, `PuzzleReplay.replayed(PendulumTimeglassPuzzle(level:), moves:
  witness.moves, from: level.startSchedule)` equals the target, `physicalJudge(target)` is `synced`, `moveCount`
  equals `moves.count`, and a fresh play accepts every action of `actions(for:in:)` and ends `solved` (so a witness
  past the level budget, or on a `certifiedImpossible` level, is false).
- `verifyCertificate`: `certificate.domainSizes != domainSizes(level)` → `RefutationError.size(_:)` (detail text
  naming both size lists, as Photon Orchard's checker) before any entry; else `RefutationChecker.verify(certificate,
  violates:, solves:)` with `violates` = prefix at most the entry count long and `violates(level, prefix:,
  constraint:)`, and `solves` = a full vector of 0s and 1s whose `schedule(level, values:)` exists and whose
  `physicalJudge` is `synced` (never `firstViolation`, never `judge`).
- `pipelineParts`: `(witness.moves, witness.moveCount, witness.work)`, the R03-F07 shape.

## Tests: shared fixture API (agent A, used by agent B)

Internal, in `CoreTests/PendulumTimeglassSolverTests.swift`, in the style of `WeaveSolverFixtures` (R03-G18-02) and
`TimeglassFixtures` (R03-G19-01: levels as `static func … throws(PendulumTimeglassError) -> PendulumTimeglassLevel`
through the level initializer). The replay tests call these names and no others of agent A.

```swift
struct TimeglassModelRow: Sendable {            // file scope; one row of spec §Model predictions
    let id: String
    let kind: String                            // "solved", "trivial", "unsolvable"
    let toggles: [String]                       // "p<k> s<slot>", entry order; empty without a witness
    let solutions: Int
    let work: Int
    let entries: Int                            // certificate entries
    let deadEnds: [Int]?                        // per constraint; nil except on the nine fixed levels
    let target: String?                         // physicalJudge text; nil except on the nine fixed levels
    let contrast: String?                       // "p<k> s<slot> <judgement>"; nil for none
}

enum TimeglassSolverFixtures {
    typealias E = PendulumTimeglassError
    static func cxFlag() throws(PendulumTimeglassError) -> PendulumTimeglassLevel
    static func cxStill() throws(PendulumTimeglassError) -> PendulumTimeglassLevel
    static func sf(_ n: Int) throws(PendulumTimeglassError) -> PendulumTimeglassLevel   // n in 1 … 20
    static func smallLevels() throws(PendulumTimeglassError) -> [PendulumTimeglassLevel] // the 31, table order
    static func plainCount(_ level: PendulumTimeglassLevel) -> Int   // plainJudge "synced:…" over plainAllSchedules
    static func rows() -> [TimeglassModelRow]                        // the 31 rows, built in a loop
}
```

Pins: the R03-G19-01 suite has 16 hash pins plus the explored count (17 `checkPin` calls); this feature adds one
(the replay digest). The action-5 digest is a `!=` check against the main digest plus a print, never `checkPin`.
