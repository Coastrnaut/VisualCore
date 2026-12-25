# Contract: Wavefront Weaver solver and replay (R03-G18-02, proposal)

```swift
public enum WeaveSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int)        // budget outside 1 … 100,000,000
    case start(String)      // "board": the start is not a board of the level
    public var reasonCode: String { "r3-g18.solver" }
}

public struct WeaveContrast: Sendable, Equatable {
    public let move: WeaveMove
    public let reason: WeaveJudgement
    public init(move: WeaveMove, reason: WeaveJudgement)
}

public struct WeaveWitness: Sendable, Equatable {
    public let target: WeaveState
    public let moves: [WeaveMove]
    public let solutionCount: Int
    public let searchWork: Int
    public let states: Int
    public let contrast: WeaveContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target:moves:solutionCount:searchWork:states:contrast:certificate:contradictsFlag:)
    public var moveCount: Int { get }
    public var isUnique: Bool { get }
    public var work: Int { get }          // searchWork + states
}

public enum WeaveSolverResult: Sendable, Equatable {
    case solved(WeaveWitness)
    case trivial(WeaveWitness)
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum WavefrontWeaverSolver {
    public static let defaultBudget: Int = 4_000_000
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: WavefrontWeaverLevel, start: WeaveState? = nil,
                             budget: Int = defaultBudget) throws(WeaveSolverError) -> WeaveSolverResult
}

extension WavefrontWeaverPuzzle {
    public func isBoard(_ state: WeaveState) -> Bool
}

public enum WavefrontWeaverReplay {
    public static func digest(_ level: WavefrontWeaverLevel, actions: [WavefrontWeaverAction]) -> String
    public static func actions(for witness: WeaveWitness, in level: WavefrontWeaverLevel) -> [WavefrontWeaverAction]
    public static func verify(_ level: WavefrontWeaverLevel, witness: WeaveWitness) -> Bool
    public static func verifyCertificate(_ level: WavefrontWeaverLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: WeaveWitness) -> (solution: [WeaveMove], shortest: Int, explored: Int)
}
```

- `solve`: budget, then board, both before work; enumeration, then the walk (spec clarifications 1 … 6).
- `actions(for:in:)`: move i (1 … n) → `.move(source: sourceID, axis: axis.rawValue, tick: i)` or
  `.turn(source: sourceID, direction: ±1, tick: i)`; then `.commit(tick: n + 1)`.
  A `.turn(DialTurn)` move takes its source from `DialTurn.control` (the source index) and its direction from
  `DialTurn.direction`; the source id is `WavefrontWeaverField.sourceID(level, source:)`, and an unknown source (never
  on a board) gives an empty list, so `verify` is false.
- `verify`: the target is a board; `PuzzleReplay.replayed` of the moves from the level's start reaches it;
  `physicalJudge` of it is `woven`; the move count equals `moves.count`; the play over `actions(for:in:)` accepts every
  move and its commit is `solved` (so a witness over the budget or on a flagged level is false).
- `verifyCertificate`: `RefutationChecker.verify` with `violates` per named constraint; a solution is a full vector
  inside the domains with a state and no `firstViolation`; sizes other than `domainSizes(level)` are refused.
- `pipelineParts`: (moves, move count, work), the R03-F07 shape.
