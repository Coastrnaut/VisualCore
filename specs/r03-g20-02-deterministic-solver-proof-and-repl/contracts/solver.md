# Contract: block lifts, Time-Lock Labyrinth solver and replay (R03-G20-02, as installed)

Every declaration below is installed and reconciled with the sources at T-032 (2026-12-25; `grep -n
"public\|internal\|static func\|static let"` over the files named in each block). Every public and internal
declaration carries `///` documentation with its range, cost and determinism.

## VisualCoreSimulation (new public declarations; 17 API baseline lines)

```swift
// Sources/VisualCoreSimulation/BlockJudgementMemo.swift (agent A)

/// One kept judgement per whole-block depth for a judge that decides a prefix by its whole blocks only.
public struct BlockJudgementMemo: Sendable, Equatable {
    public let blockSize: Int                     // as given; < 1 means nothing is kept
    public let blocks: Int                        // max(0, given)
    public private(set) var runs: Int             // judge calls so far
    private var keys: [[Int]?]                    // min(blocks, 64) slots, none when blockSize < 1
    private var judgements: [Int?]                // valid where keys holds a key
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

- `judge`: c = prefix.count / blockSize. If blockSize < 1, or c ≥ min(blocks, 64) (the kept slots): `runs += 1`,
  return `judge(prefix)`. Else key = `Array(prefix.prefix(c · blockSize))`; equal kept key → return the kept
  judgement; otherwise `runs += 1`, j = `judge(prefix)` (the whole prefix), keep (key, j) at depth c, return j. Cost
  O(prefix) plus one judge call on a miss, a full vector, a depth from 64 on or blockSize < 1. Never traps.
- `run`: nil, before any work and without calling `violated`, when blockSize < 1, blocks < 0, blocks · blockSize
  overflows (`multipliedReportingOverflow`), `start.count` ≠ blocks · blockSize, or a start value is not 0 or 1.
  Otherwise `CheapestDialSearch.run(sizes: [2] × n, start:, wraps: [false] × n, budget:, keepLimit:, violated:)`;
  its `ProductSearchError` is rethrown unchanged; its nil gives nil; nil `dial.steps` gives `toggles` nil. Then for
  each step (e, d) of `dial.steps`: guard 0 ≤ e < n and d = ±1 (else `toggles` nil), `BlockToggle(block: e /
  blockSize, slot: e % blockSize, opens: d == 1)`. Cost: the shared search's O(work × entries) plus the closure's
  cost, plus O(n) for the shape checks and steps. Deterministic for a deterministic `violated`.

### Tests (VisualCoreSimulationTests; model `lift.py`)

Suites `BlockJudgementMemoTests` (`@Suite("BlockJudgementMemo")`, 9 tests, file-private `syntheticJudgement` and
`fullVectors`) and `BinaryBlockSearchTests` (5 tests, file-private `toyJudge`, `ToyRun`, `toyRun`,
`certificateCounts`, `checkToggles`, `ToyRow`; `static let startA`, `startB`, `bestA`); `host-vc` ran 14 tests in
2 suites.

| Case | Expected |
|---|---|
| 3 × 3 from `000\|111\|010`, budget 4,000,000, keep 65,536, memo | finished, work 701, judge runs 401 (701 without the memo), keptCount ≤ 3 at every node, 252 solutions, certificate 351 entries (dead ends 0: 50, 1: 49), best `001\|111\|010`, cost 1, toggles `[BlockToggle(block: 0, slot: 2, opens: true)]`; work, certificate and best equal to the plain judge |
| 3 × 3 from `100\|010\|001` | same counts, best = start, cost 0, toggles `[]` |
| budget 700 | unfinished, work 700, 400 judge runs, certificate nil, 252 solutions so far, best `001\|111\|010` |
| budget 701 | finished, as the first row |
| 0 blocks, start `[]` | finished, work 1, 1 judge run, 1 solution, keptCount 0, toggles `[]` |
| start of 8 entries; start with a value 2; `blockSize` 0; `blocks` −1; `blocks` `Int.max` with `blockSize` 2 | nil, judge never called |
| 13 blocks of 5 (65 entries of 0) | throws `ProductSearchError.variables(65)` |
| budget 0 (3 × 3) | throws `ProductSearchError.budget(0)` |
| `BlockToggle` | equal parts are equal and hash alike; a different part differs |
| memo alone | equal key reuses (runs unchanged), changed key replaces, prefixes 0 … 9 equal the plain judge, full vector never kept, `keptCount` ≤ min(blocks, 64), `blocks` 0 and −3 judge every call (−3 reads 0), `blockSize` 0 and −1 judge every call and keep nothing, `blocks` 1,000 keeps at most 64 depths, two memos with equal history are `==` and differ after one more miss |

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
extension TimeLockLabyrinthPuzzle {
    public func isBoard(_ state: LabyrinthPatterns) -> Bool
}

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

The scan of these declarations gives 31 lines but 29 new normalized lines (`public static let maxBudget: Int` and
`public var reasonCode: String` already exist on the level and its error), so 120 → 149, confirmed by
`documented-decls` ("public declarations: 149; undocumented: 0", T-023).

## Internal declarations (tests reach them through `@testable import`)

```swift
extension TimeLockLabyrinthSolver {
    static func searched(_ level: TimeLockLabyrinthLevel, start: LabyrinthPatterns?, budget: Int)
        throws(LabyrinthSolverError) -> (result: LabyrinthSolverResult, timelineRuns: Int)
    static func contrast(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns) -> LabyrinthContrast?
}

extension TimeLockLabyrinthReplay {   // members of the enum's body
    static func action(_ move: LabyrinthToggle, in level: TimeLockLabyrinthLevel,
                       tick: Int) -> TimeLockLabyrinthAction?   // .toggle(gate: gateID, slot:, tick:); nil without id
    private static func applyIgnoringResult(_ play: inout TimeLockLabyrinthPlay, _ action: TimeLockLabyrinthAction)
    private static func playFingerprint(_ play: TimeLockLabyrinthPlay) -> String          // play.fingerprint
}
```

## Pendulum Timeglass after the migration (internal only; public API unchanged)

`PendulumTimeglassSolver.swift` has 299 lines after the migration (320 before): header 1 … 43 rewritten in place,
`searched` 174 … 235 (lines 174 … 178 byte-identical, guards at :176 and :178), `contrast` 246 … 257, the wrapper
269 … 299.

```swift
struct TimeglassJudgementMemo: Sendable {          // same name; line 269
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
TimeLockLabyrinthPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome; patterns
TimeLockLabyrinthAction: toggle(gate: String, slot: Int, tick: Int), undo(tick:), redo(tick:), restart(tick:),
                         commit(tick:)
TimeLockLabyrinthPuzzle(level:): start, moves(in:), apply(_:to:), isSolved(_:)
```

## Behaviour of the game API

- `solve`: forwards to `searched(...).result`. Budget outside 1 … `maxBudget` → `.budget(budget)`; `isBoard(start ??
  level.startPatterns)` false → `.start("board")`; both before any node. Then `BinaryBlockSearch.run` as in plan.md
  §Architecture; `.budget` from the shared step rethrows as `.budget(budget)`; any other error or nil →
  `undecided(work: 0)`. Unfinished → `undecided(work:)`; no best → `unsolvable(work:certificate:)`; `patterns(level,
  values: best)` must exist, its `physicalJudge` be `escaped` and `toggles` non-nil, else `undecided(work:)`; a toggle
  block outside the free gates → `undecided(work:)`. Witness: `changedEntries = dial.bestChanged`, `solutionCount =
  search.solutionCount`, `work = search.work`, `contrast = contrast(level, target:)`, `certificate =
  search.refutation`, `contradictsFlag = level.certifiedImpossible`; cost 0 → `trivial`.
- `isBoard`: as research S4. Cost O(gates · (loop + locked)).
- `contrast`: `PuzzleContrast.first(TimeLockLabyrinthPuzzle(level:), from: target, reason: { escaped ? nil : j })`;
  at most 48 judgements; not work.
- `digest`: `PuzzleReplay.digest(from: TimeLockLabyrinthPlay(level: level), actions: actions, apply:
  applyIgnoringResult, fingerprint: playFingerprint)` (the two private helpers: `_ = play.apply(action)` and
  `play.fingerprint`).
- `actions(for:in:)`: research S14, each toggle through the internal `action(_:in:tick:)`; any nil id gives `[]`.
- `verify`: true exactly when the target is a board, its `physicalJudge` is `escaped`, `moveCount` equals
  `changedEntries`, `PuzzleReplay.replayed(TimeLockLabyrinthPuzzle(level:), moves: witness.moves, from:
  level.startPatterns)` equals the target, `actions(for:in:)` has `moves.count + 1` entries, and a fresh play accepts
  every one of them and ends with outcome `solved` and patterns equal to the target.
- `verifyCertificate`: research S8.
- `pipelineParts`: `(witness.moves, witness.moveCount, witness.work)`.

## Tests: shared fixture API (agent C, used by agent D)

Internal, in `CoreTests/TimeLockLabyrinthSolverTests.swift`, in the style of `TimeglassSolverFixtures` (R03-G19-02).
The replay and probe tests call `cxFlag()`, `fxB2()`, `sf(_:)`, `smallLevels()`, `plainCount(_:)` and `rows()`
of agent C and no other of its names.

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
    typealias Level = TimeLockLabyrinthLevel
    typealias E = TimeLockLabyrinthError
    typealias F = LabyrinthFixtures
    static func cxFlag() throws(E) -> Level      // fingerprint e39f33b3… (the flag true)
    static func fxB2() throws(E) -> Level        // fingerprint 1576d67c…
    static func sfID(_ number: Int) -> String    // "r03-g20-sf-<nn>"
    static func make(_ number: Int, columns: Int, rows: Int, route: [Int], gates: [Int], loop: Int,
                     locked: Int? = nil, lockedPattern: [Int] = [], sentinels: [[Int]], hold: Int, horizon: Int,
                     budget: Int) throws(E) -> Level
    static func sf(_ n: Int) throws(E) -> Level                // n in 1 … 20; other n: preconditionFailure
    static func smallLevels() throws(E) -> [Level]             // the 31, table order
    static func plainCount(_ level: Level) -> Int              // F.plainJudge "escaped:…" over F.plainAllPatterns
    static let table: [String]                                 // the 31 rows, one ";"-separated line each
    static func rows() -> [LabyrinthModelRow]                  // the 31 rows of `table`, built in a loop
}
```

`plainCount` counts the pattern sets of `LabyrinthFixtures.plainAllPatterns` whose
`LabyrinthFixtures.plainJudge` (the physical judgement, which ignores the `certifiedImpossible` flag) reads
`escaped:<tick>`. It does not use `plainVerdict`, which reads `impossible` on a flagged level and would count 0 on
`r03-g20-cx-flag`, whose certificate proves 1 (research §Tuning); with `plainJudge` the count equals the solver's
solution count and the certificate's proven count on all 31 levels. The cx-flag fingerprint is
`e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99`; the model's
`c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51` is the hash of the same data with the flag false,
and the fixture test asserts both (the second on an unflagged copy).

Other test-side declarations:

```swift
// CoreTests/TimeLockLabyrinthReplayTests.swift (agent D)
enum LabyrinthReplayScript {
    static let table: [(kind: String, id: String, slot: Int, tick: Int)]     // the 21 rows
    static let actions: [TimeLockLabyrinthAction]                             // build()
    static func build() -> [TimeLockLabyrinthAction]
    static func actionFiveSlotTwo() -> [TimeLockLabyrinthAction]              // action 5 with g0 slot 2
}
private enum ReplayLevels { … }                  // every fixture load in do-catch; the file's only level source
@Suite struct TimeLockLabyrinthReplayTests {     // 17 tests
    static let pinnedReplayDigest: String = "892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b"
}
// CoreTests/TimeLockLabyrinthSolverTests.swift (agent C)
@Suite struct TimeLockLabyrinthSolverTests { … }  // 29 tests
// CoreTests/TimeLockLabyrinthSolverProbeTests.swift (agent D)
@Suite struct LabyrinthSolverProbeTests {        // 2 tests, non-failing
    static let wideBudget: Int = 100_000
    static func milliseconds(_ duration: Duration) -> Int64
}
```

Pins: R03-G20-01's suite evaluates 20 pins (11 `checkPin` call sites); this feature adds one, the replay digest,
read through the non-failing RECORD helper (while `pinnedReplayDigest` read "RECORD" it printed `PROBE replay-digest
<hex>` and passed). `host-core` and `host-core-r2` printed the same value, equal to the model's; it was written in
and `host-core-r3` passed comparing it. The `pin-set` check of T-034 (`grep -L 'pinnedReplayDigest: String =
"RECORD"'` on the replay test file, exit 0 when no "RECORD" pin is left) keeps "RECORD" out of a sealed gate. The
action-5 digest is a `!=` check against the main digest plus a print.
