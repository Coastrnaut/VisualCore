# Contract: solver and replay (R03-G01-02)

## HarmonicHelixField.swift (lead, internal addition)

```swift
extension HarmonicHelixField {
    /// Whether `spiral` passes its rings in order and touches no volume at every spin tick 0 … hold − 1.
    static func spiralHolds(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int]) -> Bool
}
```

## HarmonicHelixSolver.swift

```swift
public enum HarmonicHelixSolverError: Error, Sendable, Equatable {
    case budget(Int), start(String)
    public var reasonCode: String          // "r3-g01.solver"
}

public struct HelixContrast: Sendable, Equatable {
    public let move: HelixMove
    public let reason: HelixBlock
}

public struct HelixWitness: Sendable, Equatable {
    public let target: [Int]
    public let turns: [HelixMove]
    public let moves: Int
    public let solvingSettings: UInt64     // saturates at 1 << 62
    public let work: Int
    public let contrast: HelixContrast?    // nil only with noContrast == true
    public let noContrast: Bool
}

public enum HelixSolveResult: Sendable, Equatable {
    case solved(HelixWitness)
    case trivial(work: Int)                // the start setting already solves
    case unsolvable(work: Int)
    case undecided(work: Int)
}

public enum HarmonicHelixSolver {
    public static let defaultBudget = 1_000_000
    public static let maxBudget = 100_000_000
    public static func solve(_ level: HarmonicHelixLevel, start: [Int]? = nil,
                             budget: Int = defaultBudget) throws(HarmonicHelixSolverError) -> HelixSolveResult
}
```

Rules:

- **Validation.** The budget must be 1 … `maxBudget`. The start, which defaults to the dial starts, must have one entry
  per dial and every value must lie in 0 … steps − 1.
- **Per-spiral search** (clarifications 1, 2, 3 and 5):
  - Spirals are taken in index order. A spiral's dials are taken in dial order. Settings are enumerated in
    lexicographic order, with the first dial varying slowest.
  - One `spiralHolds` call is one unit of work.
  - Before a spiral is enumerated, a product of steps greater than the remaining budget gives `undecided`. An empty
    solving set gives `unsolvable`.
- **Trivial start.** When the start setting already solves (checked with the full `judge` first, as one unit of work
  for each spiral), the result is `trivial`.
- **Turns.** Witness turns are listed in dial order. Each dial's turns go the shorter way round; on an exact half they
  go +.
- **Contrast.** Candidates are tried from the target in dial order, +1 then −1. The first one whose full `judge` does
  not solve is the contrast. Its reason is `HarmonicHelixPlay`'s block rule applied to that judgement.

## HarmonicHelixReplay.swift

```swift
public enum HarmonicHelixReplay {
    /// SHA-256 hex over the lines: initial fingerprint, then the fingerprint after each action (accepted or rejected),
    /// each as 64 hex characters followed by LF.
    public static func digest(_ level: HarmonicHelixLevel, actions: [HarmonicHelixAction]) -> String
    /// Plays the witness turns at ticks 0, 1, 2, … then commits; true when the final status is solved.
    public static func verify(_ level: HarmonicHelixLevel, witness: HelixWitness) -> Bool
    /// The witness as turn actions plus a final commit, ticks 0, 1, 2, …
    public static func actions(for witness: HelixWitness) -> [HarmonicHelixAction]
}
```
