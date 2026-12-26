# Contract: block lifts, Time-Lock Labyrinth solver and replay (R03-G20-02, proposal)

Every declaration below is a proposal until built. Every public and internal declaration carries `///` documentation
with its range, cost and determinism. None of these names exists under `Packages/` (2026-12-25).

## VisualCoreSimulation (new public declarations; 17 API baseline lines)

```swift
// Sources/VisualCoreSimulation/BlockJudgementMemo.swift (agent A)

/// One kept judgement per whole-block depth for a judge that decides a prefix by its whole blocks only.
public struct BlockJudgementMemo: Sendable, Equatable {
    public let blockSize: Int                     // as given; < 1 means nothing is kept
    public let blocks: Int                        // max(0, given)
    public private(set) var runs: Int             // judge calls so far
    public init(blockSize: Int, blocks: Int)      // nothing kept, runs 0; O(min(blocks, 64))
    public var keptCount: Int { get }             // 0 … min(blocks, 64)
    /// Precondition (documented, not checked): the same deterministic judge on every call of one memo.
    public mutating func judge(_ prefix: [Int], using judge: (_ prefix: [Int]) -> Int?) -> Int?
}

// Sources/VisualCoreSimulation/BinaryBlockSearch.swift (agent B)

public struct BlockToggle: Sendable, Hashable {
    public let block: Int                         // entry / blockSize
    public let slot: Int                          // entry % blockSize
    public let opens: Bool                        // true: 0 → 1 (delta +1); false: 1 → 0
    public init(block: Int, slot: Int, opens: Bool)
}

public struct BinaryBlockOutcome: Sendable {      // not Equatable: CheapestDialOutcome is not
    public let dial: CheapestDialOutcome          // unchanged
    public let toggles: [BlockToggle]?            // nil exactly when dial.best is nil (or a step fails its guard)
    init(dial: CheapestDialOutcome, toggles: [BlockToggle]?)   // internal, as CheapestDialOutcome's
}

public enum BinaryBlockSearch {
    public static func run(blockSize: Int, blocks: Int, start: [Int], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> BinaryBlockOutcome?
}
```

### Behaviour

- `judge`: c = blockSize ≥ 1 ? prefix.count / blockSize : (no keep). If blockSize < 1, or c ≥ blocks, or c ≥ 64:
  `runs += 1`, return `judge(prefix)`. Else key = `Array(prefix.prefix(c · blockSize))`; equal kept key → return the
  kept judgement; otherwise `runs += 1`, j = `judge(prefix)` (the whole prefix), keep (key, j) at depth c, return j.
  Cost O(prefix) plus one judge call on a miss or a full vector. Never traps.
- `run`: nil, before any work and without calling `violated`, when blockSize < 1, blocks < 0, blocks · blockSize
  overflows (`multipliedReportingOverflow`), `start.count` ≠ blocks · blockSize, or a start value is not 0 or 1.
  Otherwise `CheapestDialSearch.run(sizes: [2] × n, start:, wraps: [false] × n, budget:, keepLimit:, violated:)`;
  its `ProductSearchError` is rethrown unchanged; its nil gives nil. Then for each step (e, d) of `dial.steps`:
  guard 0 ≤ e < n and d = ±1 (else `toggles` nil), `BlockToggle(block: e / blockSize, slot: e % blockSize, opens: d
  == 1)`. Cost: the shared search's O(work × entries) plus the closure's cost, plus O(n) for the shape checks and
  steps. Deterministic for a deterministic `violated`.

### Tests (VisualCoreSimulationTests; model `lift.py`)

| Case | Expected |
|---|---|
| 3 × 3 from `000\|111\|010`, budget 4,000,000, keep 65,536, memo | finished, work 701, judge runs 401 (701 without the memo), keptCount ≤ 3 at every node, 252 solutions, certificate 351 entries (dead ends 0: 50, 1: 49), best `001\|111\|010`, cost 1, toggles `[BlockToggle(block: 0, slot: 2, opens: true)]`; work, certificate and best equal to the plain judge |
| 3 × 3 from `100\|010\|001` | same counts, best = start, cost 0, toggles `[]` |
| budget 700 | unfinished, work 700, 400 judge runs, certificate nil, 252 solutions so far, best `001\|111\|010` |
| budget 701 | finished, as the first row |
| 0 blocks, start `[]` | finished, work 1, 1 judge run, 1 solution, keptCount 0, toggles `[]` |
| start of 8 entries; start with a value 2 | nil, judge never called |
| 13 blocks of 5 (65 entries of 0) | throws `ProductSearchError.variables(65)` |
| budget 0 (3 × 3) | throws `ProductSearchError.budget(0)` |
| memo alone | equal key reuses (runs unchanged), changed key replaces, full vector never kept, `blocks` 0 judges every call, `blockSize` 0 judges every call, two memos with equal history are `==` |

## TimeLockLabyrinthCore (new public declarations; documented-decls 120 → 149)

```swift
// Core/TimeLockLabyrinthSolver.swift (agent C)

public enum LabyrinthSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int)        // outside 1 … 100,000,000
    case start(String)      // "board"
    public var reasonCode: String { "r3-g20.solver" }
}

public struct LabyrinthContrast: Sendable, Equatable {
    public let move: LabyrinthToggle
    public let reason: LabyrinthJudgement
    public init(move: LabyrinthToggle, reason: LabyrinthJudgement)
}

public struct LabyrinthWitness: Sendable, Equatable {
    public let target: LabyrinthPatterns
    public let moves: [LabyrinthToggle]
    public let changedEntries: Int
    public let solutionCount: Int
    public let work: Int
    public let contrast: LabyrinthContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target: LabyrinthPatterns, moves: [LabyrinthToggle], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: LabyrinthContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
    public var moveCount: Int { get }     // moves.count
    public var isUnique: Bool { get }     // solutionCount == 1
}

public enum LabyrinthSolverResult: Sendable, Equatable {
    case solved(LabyrinthWitness)
    case trivial(LabyrinthWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum TimeLockLabyrinthSolver {
    public static let defaultBudget: Int = 4_000_000
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: TimeLockLabyrinthLevel, start: LabyrinthPatterns? = nil,
                             budget: Int = defaultBudget) throws(LabyrinthSolverError) -> LabyrinthSolverResult
}

// Core/TimeLockLabyrinthPuzzle.swift (lead, additive extension in the same file, as PendulumTimeglassPuzzle's)
    public func isBoard(_ state: LabyrinthPatterns) -> Bool

// Core/TimeLockLabyrinthReplay.swift (agent D)

public enum TimeLockLabyrinthReplay {
    public static func digest(_ level: TimeLockLabyrinthLevel, actions: [TimeLockLabyrinthAction]) -> String
    public static func actions(for witness: LabyrinthWitness,
                               in level: TimeLockLabyrinthLevel) -> [TimeLockLabyrinthAction]
    public static func verify(_ level: TimeLockLabyrinthLevel, witness: LabyrinthWitness) -> Bool
    public static func verifyCertificate(_ level: TimeLockLabyrinthLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: LabyrinthWitness)
        -> (solution: [LabyrinthToggle], shortest: Int, explored: Int)
}
```

The scan of these stubs gives 31 declarations but 29 new normalized lines (`public static let maxBudget: Int` and
`public var reasonCode: String` already exist on the level and its error), so 120 → 149; re-read at implement.

## Internal declarations (tests reach them through `@testable import`)

```swift
extension TimeLockLabyrinthSolver {
    static func searched(_ level: TimeLockLabyrinthLevel, start: LabyrinthPatterns?, budget: Int)
        throws(LabyrinthSolverError) -> (result: LabyrinthSolverResult, timelineRuns: Int)
    static func contrast(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns) -> LabyrinthContrast?
}
```

## Pendulum Timeglass after the migration (internal only; public API unchanged)

```swift
struct TimeglassJudgementMemo: Sendable {          // same name; lines from 179 on
    let level: PendulumTimeglassLevel
    private var shared: BlockJudgementMemo         // BlockJudgementMemo(blockSize: level.loop, blocks: F)
    init(level: PendulumTimeglassLevel)
    var runs: Int { get }                          // shared.runs
    var keptCount: Int { get }                     // shared.keptCount
    mutating func judge(_ prefix: [Int]) -> Int?   // let level = self.level; shared.judge(prefix, using: {
                                                   //   PendulumTimeglassRun.firstViolation(level, prefix: $0) })
}
// searched: lines 174 … 178 byte-identical; then BinaryBlockSearch.run(blockSize: loop, blocks: free.count, start:,
// budget:, keepLimit: certificateLimit, violated: { memo.judge($0) }); BlockToggle(b, s, _) →
// TimeglassToggle(pendulum: free[b], slot: s) (b ≥ free.count → undecided(work:)).
```

## Committed signatures called (read-only, unchanged)

```swift
// VisualCoreSimulation
CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:) throws(ProductSearchError)
    -> CheapestDialOutcome?   // search, best, bestCost, bestChanged, steps: [(index: Int, delta: Int)]?
ProductSearchOutcome          // work, finished, solutionCount, refutation
ProductSearchError            // domain(index:), variables(Int), budget(Int), keepLimit(Int)
ProductSearch.maxVariables    // 64
RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int
RefutationError               // size(String), gap(entry:), overlap(entry:), incomplete, notViolated(entry:),
                              // notSolved(entry:)
PuzzleContrast.first(_:from:reason:) -> (move: Rules.Move, reason: Reason)?
PuzzleReplay.digest(from:actions:apply:fingerprint:) -> String
PuzzleReplay.replayed(_:moves:from:) -> Rules.State?
PuzzleValidator.certify(_:rules:) -> PuzzleCertificate            // tests
// TimeLockLabyrinthCore (R03-G20-01)
TimeLockLabyrinthRun.domainSizes(_:) · patterns(_:values:) · constraintCount(_:) · firstViolation(_:prefix:)
TimeLockLabyrinthRun.violates(_:prefix:constraint:) · judge(_:_:) · physicalJudge(_:_:) · moves(_:_:) · applied(_:_:_:)
TimeLockLabyrinthRun.gateID(_:gate:) · gate(_:id:)
TimeLockLabyrinthLevel: gatePatterns, startPatterns, freeGates, locked, gateCount, loop, budget, certifiedImpossible
TimeLockLabyrinthPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome
TimeLockLabyrinthAction: toggle(gate: String, slot: Int, tick: Int), undo(tick:), redo(tick:), restart(tick:),
                         commit(tick:)
TimeLockLabyrinthPuzzle(level:): start, moves(in:), apply(_:to:), isSolved(_:)
```

## Behaviour of the game API

- `solve`: budget outside 1 … `maxBudget` → `.budget(budget)`; `isBoard(start ?? level.startPatterns)` false →
  `.start("board")`; both before any node. Then `BinaryBlockSearch.run` as in plan.md §Architecture; `.budget` from
  the shared step rethrows as `.budget(budget)`; any other error or nil → `undecided(work: 0)`. Unfinished →
  `undecided(work:)`; no best → `unsolvable(work:certificate:)`; `patterns(level, values: best)` must exist, its
  `physicalJudge` be `escaped` and `toggles` non-nil, else `undecided(work:)`. Witness: `changedEntries =
  dial.bestChanged`, `solutionCount = search.solutionCount`, `work = search.work`, `contrast = contrast(level,
  target:)`, `certificate = search.refutation`, `contradictsFlag = level.certifiedImpossible`; cost 0 → `trivial`.
- `isBoard`: as research S4. Cost O(gates · (loop + locked)).
- `contrast`: `PuzzleContrast.first(TimeLockLabyrinthPuzzle(level:), from: target, reason: { escaped ? nil : j })`;
  at most 48 judgements; not work.
- `digest`: `PuzzleReplay.digest(from: TimeLockLabyrinthPlay(level: level), actions: actions, apply: { play, action
  in _ = play.apply(action) }, fingerprint: { $0.fingerprint })`.
- `actions(for:in:)`: research S14.
- `verify`: true exactly when the target is a board, `PuzzleReplay.replayed(TimeLockLabyrinthPuzzle(level:), moves:
  witness.moves, from: level.startPatterns)` equals the target, its `physicalJudge` is `escaped`, `moveCount` equals
  `changedEntries`, and a fresh play accepts every action of `actions(for:in:)` and ends `solved`.
- `verifyCertificate`: research S8.
- `pipelineParts`: `(witness.moves, witness.moveCount, witness.work)`.

## Tests: shared fixture API (agent C, used by agent D)

Internal, in `CoreTests/TimeLockLabyrinthSolverTests.swift`, in the style of `TimeglassSolverFixtures` (R03-G19-02).
The replay and probe tests call these names and no others of agent C.

```swift
struct LabyrinthModelRow: Sendable {             // one row of spec §Model predictions
    let id: String
    let kind: String                             // "solved", "trivial", "unsolvable"
    let toggles: [String]                        // "g<k> s<slot>", entry order
    let solutions: Int
    let work: Int
    let runs: Int                                // timeline runs with the memo
    let entries: Int                             // certificate entries
    let deadEnds: [Int]?                         // per constraint; fixed and data-only levels
    let target: String?                          // physicalJudge text; fixed and data-only levels
    let contrast: String?                        // "g<k> s<slot> <judgement>"; nil for none
}

enum LabyrinthSolverFixtures {
    static func cxFlag() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel
    static func fxB2() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel
    static func sf(_ n: Int) throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel      // n in 1 … 20
    static func smallLevels() throws(TimeLockLabyrinthError) -> [TimeLockLabyrinthLevel]   // the 31, table order
    static func plainCount(_ level: TimeLockLabyrinthLevel) -> Int   // plainVerdict "escaped…" over plainAllPatterns
    static func rows() -> [LabyrinthModelRow]                         // the 31 rows, built in a loop
}
```

Pins: R03-G20-01's suite evaluates 20 pins (11 `checkPin` call sites); this feature adds one (the replay digest,
through the non-failing RECORD helper: while `pinnedReplayDigest` reads "RECORD" it prints `PROBE replay-digest <hex>`
and passes; written after two agreeing exit-0 host runs, then compared; `pin-set` keeps "RECORD" out of a sealed
gate). The action-5 digest is a `!=` check against the main digest plus a print.
