# Contract: solver and replay (R03-G02-02)

## RippleClockworkSolver.swift (agent A)

```swift
public enum ClockSolverError: Error, Sendable, Equatable {
    case budget(Int)                       // outside 1 … 100,000,000
    case start(String)                     // wrong shape or a value out of range (which)
    public var reasonCode: String          // "r3-g02.solver"
}

public struct ClockContrast: Sendable, Equatable {
    public let move: ClockMove             // a puzzle move from the target
    public let reason: ClockBlock          // the block a commit would give
}

public struct ClockWitness: Sendable, Equatable {
    public let target: ClockSettings
    public let moves: [ClockMove]          // dials then selectors, ±1 each, shorter direction
    public var moveCount: Int { moves.count }
    public let solvingSettings: UInt64     // saturates at 1 << 62
    public let work: Int                   // visited search nodes
    public let contrast: ClockContrast?    // nil exactly when noContrast
    public let noContrast: Bool
}

public enum ClockSolveResult: Sendable, Equatable {
    case solved(ClockWitness)
    case trivial(ClockWitness)             // the start already solves; moves empty
    case unsolvable(work: Int)
    case undecided(work: Int)
}

public enum RippleClockworkSolver {
    public static let defaultBudget: Int = 1_000_000
    public static let maxBudget: Int = 100_000_000
    public static func solve(_ level: RippleClockworkLevel, start: ClockSettings? = nil,
                             budget: Int = defaultBudget) throws(ClockSolverError) -> ClockSolveResult
    /// The move cost from `start` to `target`: Σ dial circular distance + Σ selector |index difference|.
    public static func cost(_ level: RippleClockworkLevel, from start: ClockSettings, to target: ClockSettings) -> Int
}
```

Rules:

- **Validation.** Budget 1 … `maxBudget`; `start` (default `level.startSettings`) has one step per dial in
  0 … steps − 1 and one index per selector within its list.
- **Search** (clarifications 1 and 2): gears in level order; within a gear its dial steps 0 … steps − 1 (outer) then
  its selector indices 0 … count − 1 (inner); one node per assignment of a gear (a gear without controls is one node).
  A node is pruned when for some node n and tick t of n's hold window (n.tick + h mod 512, h 0 … 4) the partial
  position P (the rounded `RippleClockworkField.position` of the gears assigned so far, with their effective phase and
  ratio) satisfies |P − n.centre|² > (n.radius + R)², R = Σ unassigned (radius + |lift| + 1) + 2. Complete settings are
  judged with `RippleClockworkField.judge`.
- **Choice.** Among solving settings: minimal `cost`, then the lexicographically smallest control vector (dial steps
  in dial order, then ratio indices in selector order).
- **Moves** (clarification 3): per dial with d = (target − start) mod steps, d ≤ steps − d gives d moves of +1, else
  steps − d moves of −1; per selector, |Δ| moves of sign Δ.
- **Contrast** (clarification 4): `RippleClockworkPuzzle(level:).moves(in: target)` in order, skipping a nil `apply`;
  the first whose `judge` is not solved; reason `RippleClockworkPlay.block(of:in:)`.
- **Budget:** when the node count would exceed `budget`, return `.undecided(work: budget)` at once.

## RippleClockworkReplay.swift (agent B)

```swift
public enum RippleClockworkReplay {
    /// SHA-256 hex over: the initial state fingerprint, then the fingerprint after each action (accepted or
    /// rejected), each as 64 hex characters followed by LF.
    public static func digest(_ level: RippleClockworkLevel, actions: [RippleClockworkAction]) -> String
    /// The witness moves as actions at ticks 0, 1, 2, … (dial moves `turn`, selector moves `shift`) plus a commit at
    /// the next tick.
    public static func actions(for witness: ClockWitness, in level: RippleClockworkLevel) -> [RippleClockworkAction]
    /// Plays `actions(for:in:)` from the level's start settings (a witness solved from another start is checked by
    /// the solver tests, not here); true when every action is accepted, the final status is solved, the final settings
    /// equal the witness's target and the moves spent equal its move count (target check added at implement,
    /// 2026-12-03).
    public static func verify(_ level: RippleClockworkLevel, witness: ClockWitness) -> Bool
}
```
