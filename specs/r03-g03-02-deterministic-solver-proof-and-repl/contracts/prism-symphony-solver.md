# Contract: ProductSearch, ProductRefutation, FingerprintChain (VisualCoreSimulation) and the Prism Symphony solver

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreSimulation/ProductRefutation.swift (shared, game-free)

```swift
public enum RefutationEntry: Sendable, Hashable, Codable {
    case deadEnd(prefix: [Int], constraint: Int)     // prefix assigns variables 0 ..< prefix.count
    case solution([Int])                             // a full setting
}
public struct ProductRefutation: Sendable, Equatable, Codable {
    public let domainSizes: [Int]                    // one per variable, each ≥ 1
    public let entries: [RefutationEntry]            // odometer order (last variable fastest, values ascending)
    public init(domainSizes: [Int], entries: [RefutationEntry])
    public var solutions: [[Int]] { get }
}
public enum ProductSearchError: Error, Sendable, Equatable {
    case domain(index: Int), variables(Int), budget(Int), keepLimit(Int)
    public var reasonCode: String                    // "vc.search.domain" … "vc.search.keepLimit"
}
public struct ProductSearchOutcome: Sendable, Equatable {
    public let work: Int                             // visited nodes (root and every single assignment), ≤ budget
    public let finished: Bool                        // false when the budget stopped the search
    public let solutionCount: Int                    // saturating at 2⁶²
    public let refutation: ProductRefutation?        // nil when unfinished or past keepLimit entries
}
public enum ProductSearch {
    public static let maxVariables = 64
    public static func run(domainSizes: [Int], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?,
                           onSolution: (_ setting: [Int]) -> Void) throws(ProductSearchError) -> ProductSearchOutcome
}
public enum RefutationError: Error, Sendable, Equatable {
    case size(String), gap(entry: Int), overlap(entry: Int), incomplete, notViolated(entry: Int), notSolved(entry: Int)
    public var reasonCode: String                    // "vc.refutation.size" … "vc.refutation.notSolved"
}
public enum RefutationChecker {
    /// Confirms the tiling (research D4) and each entry's judgement; returns the number of solutions.
    public static func verify(_ refutation: ProductRefutation,
                              violates: (_ prefix: [Int], _ constraint: Int) -> Bool,
                              solves: (_ setting: [Int]) -> Bool) throws(RefutationError) -> Int
}
```

`run` visits a node per prefix: it counts the node (stopping, unfinished, before the node that would exceed the
budget), asks `violated(prefix)`; a non-nil constraint records `deadEnd`; a full prefix records `solution` and calls
`onSolution`; otherwise it descends over values 0 ..< size ascending. Closures are non-escaping.

## VisualCoreSimulation/FingerprintChain.swift (shared)

```swift
public struct FingerprintChain: Sendable, Equatable {
    public init()
    public private(set) var count: Int                         // fingerprints appended
    public mutating func append(_ fingerprint: String)         // the fingerprint's UTF-8 bytes, then LF
    public var digest: String { get }                          // StableHash.sha256Hex of the bytes, 64 hex
    public static func digest(_ fingerprints: [String]) -> String
}
```

## PrismSymphonySolver.swift

```swift
public enum PrismSolverError: Error, Sendable, Equatable {
    case budget(Int), start(String)
    public var reasonCode: String                              // "r3-g03.solver"
}
public struct PrismContrast: Sendable, Equatable { public let move: PrismMove; public let block: PrismBlock }
public struct PrismWitness: Sendable, Equatable {
    public let target: PrismSettings
    public let turns: [PrismMove]                              // prism order, shorter direction, ±1 each
    public var turnCount: Int { get }
    public let fewestSets: Int
    public let solvingSettings: Int                            // saturating 2⁶²
    public var isUnique: Bool { get }                          // solvingSettings == 1
    public let work: Int
    public let contrast: PrismContrast?                        // nil: noContrast
    public let certificate: ProductRefutation?                 // nil past 65,536 entries
}
public enum PrismSolverResult: Sendable, Equatable {
    case solved(PrismWitness), trivial(PrismWitness), unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}
public enum PrismSymphonySolver {
    public static let defaultBudget = 1_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func constraintCount(_ level: PrismSymphonyLevel) -> Int
    public static func decisionDepths(_ level: PrismSymphonyLevel) -> [Int]   // per constraint (clarification 7 order)
    public static func solve(_ level: PrismSymphonyLevel, start: PrismSettings? = nil,
                             budget: Int = defaultBudget) throws(PrismSolverError) -> PrismSolverResult
}
// internal, for tests (@testable): the same search with every constraint checked only at the full depth
// (plain enumeration), so "propagating = plain" (SC-R03G0302-002) compares two runs of one code path's judgement.
extension PrismSymphonySolver {
    static func solve(_ level: PrismSymphonyLevel, start: PrismSettings?, budget: Int,
                      checkAtFullDepth: Bool) throws(PrismSolverError) -> PrismSolverResult
}
```

## PrismSymphonyReplay.swift

```swift
public enum PrismSymphonyReplay {
    public static func digest(_ level: PrismSymphonyLevel, actions: [PrismSymphonyAction]) -> String
    public static func turnActions(for witness: PrismWitness) -> [PrismSymphonyAction] // turns at ticks 0…, commit
    public static func setActions(_ level: PrismSymphonyLevel, witness: PrismWitness) -> [PrismSymphonyAction]
    public static func verify(_ level: PrismSymphonyLevel, witness: PrismWitness) -> Bool
    public static func verifyCertificate(_ level: PrismSymphonyLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: PrismWitness) -> (solution: [PrismMove], shortest: Int, explored: Int)
}
```

`turnActions` plays the witness turns (one move each) at ticks 0, 1, … and commits at the next tick; `setActions`
sets each prism whose target index differs from the level's start (prism order, one move each) and commits.
`verify` is true exactly when the turns are single ±1 moves whose count equals the turn distance from the level's
start settings to the target, the turns applied by `PrismSymphonyPuzzle.apply` reach the target, and the set actions,
played on a fresh play, are all accepted and the commit gives `solved` (so a target that needs more sets than the
budget gives false).
