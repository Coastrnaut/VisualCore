# Contract: shared search step, board rule, Sinewave Sculptor solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## CheapestDialSearch.swift (VisualCoreSimulation, new)

```swift
public struct CheapestDialOutcome: Sendable {
    public let search: ProductSearchOutcome          // the shared search's outcome, unchanged
    public let best: [Int]?                          // the kept index vector; nil when no solution was recorded
    public let bestCost: Int                         // Σ cost rows of best; 0 when best is nil
    public let bestChanged: Int                      // positions differing from start; 0 when best is nil
    public let steps: [(index: Int, delta: Int)]?    // RingTurns.steps(from: start, to: best, …); nil iff best nil
}
public enum CheapestDialSearch {
    /// Nil, before any work, exactly when RingTurns.costRows(from: start, sizes:, wraps:) is nil (unequal lengths,
    /// a size below 1, a start index outside 0 ..< size). Otherwise ProductSearch.run(domainSizes: sizes, budget:,
    /// keepLimit:, violated:) with every solution recorded into CheapestSolution(start:, costs: rows); for a finished
    /// or unfinished search alike, best/bestCost/bestChanged are the keeper's and steps the best vector's
    /// RingTurns.steps(from:to:sizes:wraps:). Rethrows ProductSearchError unchanged. Cost: the search's, plus
    /// O(Σ sizes) and O(Σ steps). Deterministic.
    public static func run(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> CheapestDialOutcome?
}
```

Baseline lines are added to `docs/api/visualcore-public-api.txt` by `scripts/check_public_api.py --update`.

## StandingWaveGardenSolver.swift (adoption, internal change only)

The body from the cost rows to the step list is replaced by one `CheapestDialSearch.run` call; nil maps to
`.start("board")`, an unfinished search to `.undecided(work:)`, no best to `.unsolvable(work:certificate:)`, and the
best's steps to the moves. Public declarations, errors, results and every test value are unchanged. The steps are now
computed before the target is judged again (the garden did it after); the result is the same, because the steps exist
exactly when a best exists, and a failed re-judgement still returns `undecided`.

## SinewaveSculptorPuzzle.swift (additive edit)

```swift
extension SinewaveSculptorPuzzle {
    /// Whether `state` is a setting the player can hold: exactly where
    /// SinewaveSculptorLoop.dialSteps(level, from: level.startSetting, to: state) is defined (one amplitude and one
    /// phase per harmonic, each in its allowed list, fixed dials at their level value). O(harmonics · |allowed|).
    /// Deterministic.
    public func isBoard(_ state: LoopSetting) -> Bool
}
```

## SinewaveSculptorSolver.swift

```swift
public enum SculptorSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g11.solver"
}
public struct SculptorContrast: Sendable, Equatable {
    public let move: SinewaveSculptorPuzzle.Move
    public let reason: LoopJudgement                   // missedWindow or voidTouched
    public init(move: SinewaveSculptorPuzzle.Move, reason: LoopJudgement)
}
public struct SculptorWitness: Sendable, Equatable {
    public let target: LoopSetting
    public let moves: [SinewaveSculptorPuzzle.Move]    // variables order; phases ring plan (+1 on tie), amplitudes line
    public var moveCount: Int { get }                  // moves.count
    public let changedVariables: Int
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: SculptorContrast?             // nil: no contrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: LoopSetting, moves: [SinewaveSculptorPuzzle.Move], changedVariables: Int,
                solutionCount: Int, work: Int, contrast: SculptorContrast?, certificate: ProductRefutation?,
                contradictsFlag: Bool)
}
public enum SculptorSolverResult: Sendable, Equatable {
    case solved(SculptorWitness), trivial(SculptorWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum SinewaveSculptorSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func solve(_ level: SinewaveSculptorLevel, start: LoopSetting? = nil,
                             budget: Int = defaultBudget) throws(SculptorSolverError) -> SculptorSolverResult
}
// internal, for tests (@testable): every constraint judged only at the full depth (plain enumeration).
extension SinewaveSculptorSolver {
    static func solve(_ level: SinewaveSculptorLevel, start: LoopSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(SculptorSolverError) -> SculptorSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search's `violated` is `SinewaveSculptorLoop.firstViolation(level,
prefix:)` (with `checkAtFullDepth`, nil for every prefix shorter than the variable count); the search, keeper, cost
rows and steps are `CheapestDialSearch.run` with `wraps` true for a phase; the contrast is `PuzzleContrast.first` with
`physicalJudge`. A refusal of the search other than its budget refusal maps to `.undecided(work: 0)`; a budget refusal
throws `.budget(budget)`.

## SinewaveSculptorReplay.swift

```swift
public enum SinewaveSculptorReplay {
    public static func digest(_ level: SinewaveSculptorLevel, actions: [SinewaveSculptorAction]) -> String
    public static func actions(for witness: SculptorWitness) -> [SinewaveSculptorAction]  // ticks 1 … n, commit n + 1
    public static func verify(_ level: SinewaveSculptorLevel, witness: SculptorWitness) -> Bool
    public static func verifyCertificate(_ level: SinewaveSculptorLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: SculptorWitness)
        -> (solution: [SinewaveSculptorPuzzle.Move], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `SinewaveSculptorPlay(level:)` with the play's `apply` (result ignored)
  and the play's `fingerprint`.
- **`actions`** makes `.step(control: move.dial.controlID, direction: move.direction, tick: i + 1)` for move i and
  `.commit(tick: n + 1)`.
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(SinewaveSculptorPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals `dialSteps(level, from: start, to: target)`, and the
  actions on a fresh play are all accepted with a commit ending `solved` (false past the budget or on a
  `certifiedImpossible` level).
- **`verifyCertificate`** requires domain sizes `domain(level, v).count` per variable (else `RefutationError.size`
  before any check), judges a dead end (prefix, c) with `SinewaveSculptorLoop.violates(level, prefix:, constraint:
  c)` (a prefix longer than the variable count is not violated), a solution as a full-length vector that
  `setting(_:values:)` builds and whose `firstViolation` is nil, and returns `RefutationChecker.verify`'s count.
