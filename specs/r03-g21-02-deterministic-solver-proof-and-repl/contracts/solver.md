# Contract: unit-cost lift, Phase Garden solver and replay (R03-G21-02)

Every declaration below is a proposal at plan time (2026-12-25). The declarations compiled in a scratch copy outside
the repository (research §1). Every public and internal declaration carries `///` documentation with its range, cost
and determinism.

## VisualCoreSimulation (1 new public declaration; 1 API baseline line)

`Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift` (agent A drafts in a scratch copy; the
lead installs). Edits, in this order and nothing else:

1. Lines 10 … 11 (`CheapestDialOutcome` doc), 22 … 23 (`bestCost` doc) and 27 … 28 (`steps` doc) reworded in place,
   two lines each, so no later line moves. The text compiled in the scratch copy (lines 10, 11, 22, 23, 27, 28):

   ```text
/// The result of ``CheapestDialSearch/run(sizes:start:wraps:budget:keepLimit:violated:)`` and of its unit-cost
/// overload: the shared search's outcome unchanged, and the cheapest solution kept with its moves from the start.
/// The total cost of ``best`` over the cost rows (ring or line distance from the start per entry, or 1 per changed
/// entry for the unit-cost overload, where it equals ``bestChanged``), ≥ 0; 0 when ``best`` is nil.
/// The moves from the start to ``best``, in index order: ``RingTurns/steps(from:to:sizes:wraps:)`` (±1 each, as
/// many as ``bestCost``), or one move per changed entry (unit cost); nil exactly when ``best`` is nil.
   ```

   (Lines 22, 23, 27 and 28 are indented four spaces in the file.) The file header (1 … 7) and the enum doc (42 … 43)
   may be reworded in place with the same line counts to name the overload; lines 45 … 82 (the ring-and-line
   overload's documentation and body) stay byte-identical to `f47afd6f0` (`dial-lines`).
2. The new overload appended after line 82, before the enum's closing brace (a blank line, then its doc from line 84;
   the file grows from 83 to 131 lines in the compiled draft):

```swift
    /// Searches every setting of `sizes` with ``ProductSearch/run(domainSizes:budget:keepLimit:violated:onSolution:)``
    /// and keeps the cheapest solution with ``CheapestSolution`` over unit cost rows: 0 for an entry's start index,
    /// 1 for every other index, so a setting costs the number of entries it changes (one move sets an entry to any
    /// index).
    ///
    /// Returns nil, before any work and without calling `violated`, exactly when the lengths differ, a size is below 1
    /// or a start index is outside 0 ..< size. Otherwise every solution the search finds is recorded into the keeper,
    /// and for a finished or unfinished search alike the outcome carries the keeper's best, its cost (equal to its
    /// changed count) and one move per changed entry in index order, with delta `best[index] − start[index]`.
    ///
    /// - Parameters: … (as the ring-and-line overload, without `wraps`)
    /// - Returns: the outcome, or nil for malformed dials.
    /// - Throws: the shared search's ``ProductSearchError`` unchanged (budget below 1, negative keep limit, more
    ///   than ``ProductSearch/maxVariables`` entries).
    /// - Complexity: the search's O(work × entries) plus the closure's cost, plus O(Σ sizes) for the rows and
    ///   O(entries) for the moves. Deterministic for a deterministic `violated`.
    public static func run(sizes: [Int], start: [Int], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> CheapestDialOutcome?
```

The signature's first line must read exactly `    public static func run(sizes: [Int], start: [Int], budget: Int,
keepLimit: Int,` (one line in the file), so the baseline gains exactly the line
`VisualCoreSimulation | func | public static func run(sizes: [Int], start: [Int], budget: Int, keepLimit: Int,`.

### Behaviour

- Guards, before any work: `sizes.count == start.count`; for every entry `sizes[p] ≥ 1` and `0 ≤ start[p] <
  sizes[p]`; otherwise nil and `violated` is never called. Then rows `costs[p][v]` = (v == start[p] ? 0 : 1).
- `var keeper = CheapestSolution(start: start, costs: costs)`; `ProductSearch.run(domainSizes: sizes, budget:,
  keepLimit:, violated:, onSolution: { _ = keeper.record($0) })` with its `ProductSearchError` rethrown unchanged.
- No best → `CheapestDialOutcome(search:, best: nil, bestCost: 0, bestChanged: 0, steps: nil)`. Else steps: for p
  ascending where `best[p] ≠ start[p]`, `(index: p, delta: best[p] − start[p])`; `bestCost`, `bestChanged` the
  keeper's. Uses the existing internal initializer of `CheapestDialOutcome`; no new type, no `wraps`, no `RingTurns`.
- Copies no committed body: the ring-and-line overload gets its rows and steps from `RingTurns`, this one writes 0/1
  rows and changed-entry steps.

### Tests: `Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchUnitTests.swift` (agent A)

`@Suite struct CheapestDialSearchUnitTests`; file-private synthetic judge (constraint 0 checked first, then 1; data
model), a file-private hand composition (`ProductSearch.run` + `CheapestSolution` over 0/1 rows + changed entries),
plain loops (no nested closure literals in tables). Keep limit 65,536 and budget 4,000,000 unless stated.

| Case | Sizes / start / budget | Expected (model `lift.py`) |
|---|---|---|
| A | 5,5,5 / 432 | finished, work 131, 16 solutions, 105 entries (dead ends 0: 80, 1: 9), first solution entry 5 `014`, best `032`, cost 1 = changed 1, steps [(0, −4)] |
| A-line | the existing overload, `wraps` all false, 5,5,5 / 432 | same work, solutions and entries; best `424`, cost 3, changed 2, steps (1, −1), (2, +1), (2, +1) |
| B | 5,5,5 / 014 (a solution) | as A; best `014`, cost 0, steps `[]` |
| C | budget 130 | unfinished, work 130, 16 solutions, certificate nil, best `032`, cost 1, steps [(0, −4)] |
| D | budget 9 | unfinished, work 9, 1 solution, best `014`, cost 3, steps (0, −4), (1, −2), (2, +2) |
| E | budget 1 | unfinished, work 1, 0 solutions, best nil, steps nil |
| F | keep limit 10 | finished, work 131, 16 solutions, certificate nil, best `032`, cost 1 |
| G | 3,4,2,5 / 2310 | finished, work 104, 11 solutions, 77 entries (0: 56, 1: 10), best `1310`, cost 1, steps [(0, −1)] |
| H | none / none / budget 1, keep 1 | finished, work 1, 1 solution, 1 entry, best `[]`, cost 0, steps `[]` |
| malformed | `([5, 5], [0])`, `([5, 5], [0, 5])`, `([5, 5], [0, -1])`, `([5, 0], [0, 0])`, budget 10, keep 10 | nil each; a counting judge reads 0 calls |
| refusals | budget 0; 65 entries of size 1 (start all 0); keep limit −1 | `ProductSearchError.budget(0)`, `.variables(65)`, `.keepLimit(-1)` |
| sweep | sizes lists of length 0 … 3, sizes 1 … 4, every start (1,111 pairs) | outcome equal to the hand composition field by field (work, finished, solution count, refutation, best, bestCost, bestChanged, steps); bestCost == bestChanged == steps.count |
| small budgets | shapes `[1]`, `[2, 3]`, `[3, 1, 2]`, `[2, 2, 2, 2]`, budgets 1 … 8 | equal to the hand composition |

`CheapestDialSearchTests.swift` and `BinaryBlockSearchTests.swift` stay byte-identical (`dial-tests-unchanged`).

## PhaseGardenCore (new public declarations; documented-decls 113 → 142)

```swift
// Core/PhaseGardenSolver.swift (agent B)

public enum BloomSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int)        // outside 1 … 100,000,000
    case start(String)      // "board"
    public var reasonCode: String { "r3-g21.solver" }
}

public struct BloomContrast: Sendable, Equatable {
    public let move: GustEdit
    public let reason: BloomJudgement
    public init(move: GustEdit, reason: BloomJudgement)
}

public struct BloomWitness: Sendable, Equatable {
    public let target: GustLoop
    public let moves: [GustEdit]
    public let changedEntries: Int
    public let solutionCount: Int
    public let work: Int
    public let contrast: BloomContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target: GustLoop, moves: [GustEdit], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: BloomContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
    public var moveCount: Int { get }     // moves.count
    public var isUnique: Bool { get }     // solutionCount == 1
}

public enum BloomSolverResult: Sendable, Equatable {
    case solved(BloomWitness)
    case trivial(BloomWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum PhaseGardenSolver {
    public static let defaultBudget: Int = 500_000      // ≥ Σ 5^k, k = 0 … 8 = 488,281 (doc states the bound)
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: PhaseGardenLevel, start: GustLoop? = nil,
                             budget: Int = defaultBudget) throws(BloomSolverError) -> BloomSolverResult
}

extension PhaseGardenPuzzle {                           // additive, in PhaseGardenSolver.swift
    public func isBoard(_ state: GustLoop) -> Bool
}

// Core/PhaseGardenReplay.swift (agent D)

public enum PhaseGardenReplay {
    public static func digest(_ level: PhaseGardenLevel, actions: [PhaseGardenAction]) -> String
    public static func actions(for witness: BloomWitness, in level: PhaseGardenLevel) -> [PhaseGardenAction]
    public static func verify(_ level: PhaseGardenLevel, witness: BloomWitness) -> Bool
    public static func verifyCertificate(_ level: PhaseGardenLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: BloomWitness)
        -> (solution: [GustEdit], shortest: Int, explored: Int)
}
```

The scan of these declarations gives 31 lines but 29 new normalized lines (`public var reasonCode: String` and
`public static let maxBudget: Int` already exist in the module), so 113 → 142; the scan of the compiled drafts gave
exactly "public declarations: 142; undocumented: 0". The `case` lines are not scanned.

## Internal declarations (tests reach them through `@testable import`)

```swift
extension PhaseGardenSolver {
    /// solve together with the search sizes and the shared step's raw outcome (nil before the search or for a nil
    /// outcome). Range, refusals and cost as solve.
    static func searched(_ level: PhaseGardenLevel, start: GustLoop?, budget: Int)
        throws(BloomSolverError) -> (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)
    /// The start value of each variable: `origin.values[freeSlots[p]]`, p ascending. Range: a board. Cost O(F).
    static func startValues(_ level: PhaseGardenLevel, _ origin: GustLoop) -> [Int]
    /// PuzzleContrast.first over PhaseGardenPuzzle with the physical judgement when it is not synced.
    static func contrast(_ level: PhaseGardenLevel, target: GustLoop) -> BloomContrast?
}

extension PhaseGardenReplay {   // members of the enum's body
    static func action(_ move: GustEdit, in level: PhaseGardenLevel, tick: Int) -> PhaseGardenAction?
    private static func applyIgnoringResult(_ play: inout PhaseGardenPlay, _ action: PhaseGardenAction)
    private static func playFingerprint(_ play: PhaseGardenPlay) -> String
}
```

## Behaviour of the game API

- `solve`: forwards to `searched(...).result`. Budget outside 1 … `maxBudget` → `.budget(budget)`; `isBoard(start ??
  level.startGusts)` false → `.start("board")`; both before any node. Then `CheapestDialSearch.run(sizes:
  PhaseGardenRun.domainSizes(level), start: startValues(level, origin), budget:, keepLimit: certificateLimit,
  violated: { PhaseGardenRun.firstViolation(level, prefix: $0) })`; `.budget` from the shared step rethrows as
  `.budget(budget)`, any other refusal or a nil outcome → `undecided(work: 0)`. Unfinished → `undecided(work:)`; no
  best → `unsolvable(work:certificate:)`; `gusts(level, values: best)` must exist, its `physicalJudge` be `synced` and
  `steps` non-nil, else `undecided(work:)`; a step index outside 0 ..< F → `undecided(work:)`. Edits: `GustEdit(slot:
  freeSlots[p], value: startValues[p] + delta)`. Witness: `changedEntries = bestChanged`, `solutionCount =
  search.solutionCount`, `work = search.work`, `contrast = contrast(level, target:)`, `certificate =
  search.refutation`, `contradictsFlag = level.certifiedImpossible`; `bestCost` 0 → `trivial`, else `solved`.
  The file names no `BlockJudgementMemo`, not even in a comment (`no-judgement-memo`).
- `isBoard`: `state.values.count == level.loop`; every value 0 … `flowerCount`; for every locked slot s (guarded
  0 ≤ s < loop and s < `level.gusts.count`), `state.values[s] == level.gusts[s]`. Cost O(loop + locked).
- `contrast`: `PuzzleContrast.first(PhaseGardenPuzzle(level:), from: target, reason: { synced ? nil : judgement })`;
  at most 32 judgements; not work.
- `digest`: `PuzzleReplay.digest(from: PhaseGardenPlay(level:), actions:, apply: applyIgnoringResult, fingerprint:
  playFingerprint)`.
- `actions(for:in:)`: research S11; any nil id gives `[]`.
- `verify`: true exactly when the target is a board, its `physicalJudge` is `synced`, `moveCount == changedEntries`,
  `PuzzleReplay.replayed(PhaseGardenPuzzle(level:), moves: witness.moves, from: level.startGusts)` equals the target,
  `actions(for:in:)` has `moves.count + 1` entries, and a fresh play accepts every one and ends `solved` with
  `gusts == target`.
- `verifyCertificate`: research S8; the `.size` text names both size lists.
- `pipelineParts`: `(witness.moves, witness.moveCount, witness.work)`.

## Tests: shared fixture API (agent C, used by agent D)

Internal, in `CoreTests/PhaseGardenSolverTests.swift`. The replay and probe tests call `fxB2()`, `cxFlag()`,
`cxLine()`, `sf(_:)`, `smallLevels()`, `plainCount(_:)`, `rows()` and `wideAt20k` and no other of its names.

```swift
struct BloomModelRow: Sendable {                // one row of spec §Model predictions
    let id: String
    let kind: String                            // "solved" or "unsolvable" (from the level's start)
    let edits: [String]                         // "s<k> <flower>", free slot ascending
    let solutions: Int
    let work: Int                               // = timeline runs
    let entries: Int                            // certificate entries
    let deadEnds: [Int]                         // per constraint [c0, c1]
    let target: String?                         // loop line, nil when unsolvable
    let judgement: String?                      // "synced:<T>", nil when unsolvable
    let contrast: String?                       // "s<k> <flower> <judgement>"; nil for none
}

enum BloomSolverFixtures {
    typealias Level = PhaseGardenLevel
    typealias E = PhaseGardenError
    typealias F = PhaseGardenFixtures
    static func fxB2() throws(E) -> Level        // fingerprint d36bdda3…
    static func cxFlag() throws(E) -> Level      // fingerprint 23528a0f… (flag true)
    static func cxLine() throws(E) -> Level      // fingerprint b3c0ab02…
    static func sfID(_ number: Int) -> String    // "r03-g21-sf-<nn>"
    static func make(_ number: Int, periods: [Int], phases: [Int], stamina: [Int], links: [[Int]], loop: Int,
                     start: [Int], locked: [Int], hold: Int, horizon: Int, budget: Int,
                     flagged: Bool) throws(E) -> Level
    static func sf(_ n: Int) throws(E) -> Level                // n in 1 … 12; other n: preconditionFailure
    static func smallLevels() throws(E) -> [Level]             // the 24, table order
    static func plainCount(_ level: Level) -> Int              // IndependentGarden, physical, flag ignored
    static func plainReach(_ level: Level, from start: [Int]) -> [String: Int]
    static let table: [String]                                 // the 24 rows, one ";"-separated line each
    static func rows() -> [BloomModelRow]                      // built in a loop
    static let wideAt20k: (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)?  // once
}
```

Suites (names fixed; counts are set at implement):

- `@Suite struct PhaseGardenSolverTests` (agent C): the 24-row table (verdict, edits, solutions, work, entries,
  dead ends, target and its judgement, contrast); plain count and plain reach on the 24 (11,088 loops); budget
  boundaries (fx-small 1 / 5,032 / 5,033; quad 780 / 781; trio 336 / 337; cx-late 12 / 13; cx-wilt 3 / 4; wide
  20,000); the 7 refusals and the `02300` board; `defaultBudget` 500,000 ≥ the tree bound computed from `maxLoop`
  and `maxFlowers`; fx-small without a budget equal to 500,000; `searchBranchesOncePerLoopSlot`; the three
  counterexamples (the calm-read and start-read judges written in the test reach `unsolvable` after one node on 8
  and 9 of the 9 small fixed levels); the trivial starts (tight from `011` and `100`, locked from `02102`); the
  cannot-fire tests of plan §Reasons that cannot fire; the 12 seeded levels split 3 / 3 / 6; the board tests of
  `isBoard` (R03-G21-01's `PhaseGardenPuzzleTests.swift` stays unedited).
- `@Suite struct PhaseGardenReplayTests` (agent D): `static let pinnedReplayDigest: String = "RECORD"` (one line,
  exactly this text until the pin), the non-failing RECORD helper (prints `PROBE replay-digest <hex>`), the 22-action
  list row by row, the action-5 `f2` digest differs, the empty-list digest, `lockedSlotIsRefusedOnLocked`, witness
  actions and `verify` on every witness (fx-b2 refused at its third edit, cx-flag `impossible`), contrast commits on
  the 10 eligible levels, certificates proven (fx-small 68, cx-cascade 1, cx-wilt and cx-late 0, every small level's
  count) and the 6 tampered certificates, `PuzzleValidator.certify` on cx-cascade, sf-01, sf-10, sf-12 (explored 9,
  7, 4, 7; shortest = edit count; `.goal`, `maxLength` the level budget), `pipelineParts`.
- `@Suite struct PhaseGardenSolverProbeTests` (agent D; never fails): prints `PROBE replay-digest <hex>`, `PROBE
  replay-digest-action5-f2 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE wide-20k-ms
  <n>`, `PROBE wide-20k-work <n>`; `static let wideBudget: Int = 20_000`; `static func milliseconds(_:) -> Int64`.

Pins: R03-G21-01's suites evaluate 26 pins (9 `checkPin` call sites), unchanged. This feature adds one pin, the
replay digest, under the RECORD rule (plan §Compile and test plan rows 11 … 13 and 15); the action-5 digest is a
`!=` check against the main digest plus a print; the empty-list digest is compared with the start fingerprint's
chain computed in the test through `FingerprintChain`, plus a print.

## Committed signatures called (read-only, unchanged)

```swift
// VisualCoreSimulation
ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:) throws(ProductSearchError)
    -> ProductSearchOutcome   // work, finished, solutionCount, refutation
ProductSearchError            // domain(index:), variables(Int), budget(Int), keepLimit(Int)
CheapestSolution(start:costs:); mutating record(_:) -> Bool; best, bestCost, bestChanged
CheapestDialOutcome           // search, best, bestCost, bestChanged, steps; internal init (same module)
RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int
PuzzleContrast.first(_:from:reason:) -> (move: Rules.Move, reason: Reason)?
PuzzleReplay.digest(from:actions:apply:fingerprint:) -> String
PuzzleReplay.replayed(_:moves:from:) -> Rules.State?
PuzzleValidator.certify(_:rules:) -> PuzzleCertificate            // tests
// PhaseGardenCore (R03-G21-01)
PhaseGardenRun.domainSizes(_:) · gusts(_:values:) · constraintCount(_:) · firstViolation(_:prefix:)
PhaseGardenRun.violates(_:prefix:constraint:) · judge(_:_:) · physicalJudge(_:_:) · moves(_:_:) · applied(_:_:_:)
PhaseGardenRun.slotID(_:slot:) · slot(_:id:) · flowerID(_:value:) · value(_:flowerID:)
PhaseGardenLevel: gusts, locked, freeSlots, startGusts, flowerCount, loop, horizon, budget, certifiedImpossible,
                  maxLoop, maxFlowers, fingerprint
PhaseGardenPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome; gusts; edits
PhaseGardenAction: setGust(slot: String, flower: String, tick: Int), undo(tick:), redo(tick:), restart(tick:),
                   commit(tick:)
PhaseGardenPuzzle(level:): start, moves(in:), apply(_:to:), isSolved(_:)
```
