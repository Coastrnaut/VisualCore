# Contract: unit-cost lift, Phase Garden solver and replay (R03-G21-02)

Every declaration below was a proposal at plan time (2026-12-25) and is written here as installed (reconciled
2026-12-25, T-R03G2102-030): the lift in `73db5de29`, the solver, replay and tests in `dac6032f9`, the probe in
`8138390e6`. The declarations first compiled in a scratch copy outside the repository (research §1). Every public and
internal declaration carries `///` documentation with its range, cost and determinism (documented declarations
142 / 0 undocumented as installed).

## VisualCoreSimulation (1 new public declaration; 1 API baseline line)

`Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift` (agent A drafted in a scratch copy; the
lead installed it in `73db5de29`; 133 lines as installed). Edits, in this order and nothing else:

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

   (Lines 22, 23, 27 and 28 are indented four spaces in the file.) As installed, the file header lines 6 … 7 and the
   enum doc (42 … 43) were reworded in place with the same line counts to name the overload; lines 45 … 82 (the
   ring-and-line overload's documentation and body) are byte-identical to `f47afd6f0` (`dial-lines`, exit 0).
2. The new overload appended after line 82, before the enum's closing brace (a blank line 83, then its doc 84 … 105,
   signature 106 … 107, body to 132, closing brace 133; the file grew from 83 to 133 lines as installed, 131 in the
   compiled draft, which abbreviated the parameter list):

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
    /// - Parameters:
    ///   - sizes: the domain size of each entry, ≥ 1, at most ``ProductSearch/maxVariables`` entries.
    ///   - start: the start domain index of each entry, in 0 ..< `sizes[v]`.
    ///   - budget: the most search nodes to visit, ≥ 1.
    ///   - keepLimit: the most certificate entries to keep, ≥ 0.
    ///   - violated: the first violated constraint of a prefix of domain indices, or nil; called once per visited
    ///     node, never escaping.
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
As installed it is baseline line 5,074; the baseline holds 6,513 lines, and `api` printed "public declarations:
6512" (exit 0).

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

`@Suite struct CheapestDialSearchUnitTests` (11 tests as installed, 397 lines; `host-vc` 24 tests in 3 suites with the
8 of `CheapestDialSearchTests` and the 5 of `BinaryBlockSearchTests`); file-private synthetic judge `unitJudge(_:
entryCount:)` (constraint 0 checked first, then 1; data model), a file-private hand composition
`unitHandCompose(sizes:start:budget:keepLimit:)` into `UnitHandOutcome` (`ProductSearch.run` + `CheapestSolution`
over 0/1 rows + changed entries), and the private helpers `unitShared`, `flatSteps`, `unitAgrees`, `unitCompare`,
`unitSizeLists`, `unitStartLists`, `deadEndCounts`, `unitRun` and `unitRefusal`; plain loops (no nested closure
literals in tables). Keep limit 65,536 and budget 4,000,000 unless stated (`unitRun`'s defaults). The tests, as
installed: `caseAFindsTheOneChangeSolution`, `caseALineKeepsTheLineDistanceSolution`, `caseBKeepsASolvedStart`,
`casesCDEStopAtTheBudget`, `caseFDropsTheCertificatePastTheKeepLimit`, `caseGMixedSizes`, `caseHNoEntries`,
`malformedDialsGiveNilWithoutCallingTheJudge`, `searchRefusalsAreRethrownUnchanged`,
`sweepAgreesWithTheHandComposition`, `smallBudgetsAgreeWithTheHandComposition`.

`CheapestDialOutcome` is `Sendable` only, not `Equatable` (its `steps` is `[(index: Int, delta: Int)]?`, and tuples
are not `Equatable`), so every comparison of two outcomes, in this suite and in the Phase Garden tests, is field by
field: `search` with `==` (`ProductSearchOutcome` is `Equatable`: work, finished, solution count, refutation),
`best`, `bestCost` and `bestChanged` with `==`, and `steps` element by element (or mapped to `[[index, delta]]`),
nil kept distinct from `[]`. No `Equatable` conformance is added to the outcome (no declaration line changes).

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
// Core/PhaseGardenSolver.swift (agent B; 277 lines as installed)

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

// Core/PhaseGardenReplay.swift (agent D; 161 lines as installed)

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
exactly "public declarations: 142; undocumented: 0", and so did the installed sources (`documented-decls`, exit 0).
The `case` lines are not scanned.

## Internal declarations (tests reach them through `@testable import`)

```swift
extension PhaseGardenSolver {
    /// solve together with the search sizes and the shared step's raw outcome (nil when the shared step answered nil
    /// or refused). Range, refusals and cost as solve.
    static func searched(_ level: PhaseGardenLevel, start: GustLoop?, budget: Int)
        throws(BloomSolverError) -> (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)
    /// The start value of each variable: `origin.values[freeSlots[p]]`, p ascending (a slot outside the loop,
    /// never on a board, reads 0). Range: a board. Cost O(loop · locked) for the free slots, then O(F).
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

Internal, in `CoreTests/PhaseGardenSolverTests.swift` (1,131 lines as installed). As installed, the replay tests call
`fxB2()`, `cxFlag()`, `sf(_:)`, `smallLevels()`, `plainCount(_:)` and `rows()` and no other of its names; the probe
suite calls none of them (it reads `BloomReplayScript` and `PhaseGardenFixtures.fxSmall()` and `wide()` and runs
its own one timed wide search); `cxLine()` and `wideAt20k` are read only inside the solver suite.
`wideAt20k` is `try? PhaseGardenSolver.searched(try PhaseGardenFixtures.wide(), start: nil, budget: 20_000)`; every
test that reads it (four as installed: `budgetBoundaries`, `searchBranchesOncePerLoopSlot`,
`sharedSearchNeverRefusesBeyondTheBudget`, `levelStartsAreNeverTrivial`) records an Issue first when it is nil, so no
wide assertion passes vacuously. `plainReach(_:from:)` takes a full loop (`level.gusts` for the level's start, locked
slots included) and returns, keyed by `IndependentGarden.line` of the full loop, the fewest single edits to every loop
it reaches.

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
    private static func triples(_ flat: [Int]) -> [[Int]]      // links from flat (from, to, nudge) triples
    static func sf(_ n: Int) throws(E) -> Level                // n in 1 … 12; other n: preconditionFailure
    static func smallLevels() throws(E) -> [Level]             // the 24, table order
    static func plainCount(_ level: Level) -> Int              // IndependentGarden, physical, flag ignored
    static func plainReach(_ level: Level, from start: [Int]) -> [String: Int]
    static let table: [String]                                 // the 24 rows, one ";"-separated line each
    static func rows() -> [BloomModelRow]                      // built in a loop
    static let wideAt20k: (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)?  // once
}
```

Internal, in `CoreTests/PhaseGardenReplayTests.swift` (agent D; 991 lines as installed), used by the replay tests and
the probe suite (which calls `actions` and `actionFiveF2()` only):

```swift
enum BloomReplayScript {
    static let table: [String]                      // the 22 rows of spec §Model predictions, one ";"-separated
                                                    // line each: kind (setGust, undo, redo, restart, commit), slot
                                                    // id, flower id ("" unless setGust), tick, expected result ("ok"
                                                    // or the ActionRejected.Reason raw value), loop line, edits,
                                                    // outcome canonical text after the action
    static let actions: [PhaseGardenAction]         // the 22 actions, built once in a loop from table (= build())
    static func fields(_ row: String) -> [String]   // the 8 ";"-separated fields of a row, empty fields kept
    static func build() -> [PhaseGardenAction]      // the loop; an unparsable tick becomes −1 (refused staleTick)
    static func actionFiveF2() -> [PhaseGardenAction]   // actions with row 5's flower "f1" replaced by "f2"
}

private enum ReplayLevels {                         // every fixture call in a do-catch that records an Issue
    static func loaded(_ label: String, _ make: () throws -> PhaseGardenLevel) -> PhaseGardenLevel?
    static func small() -> [PhaseGardenLevel]       // smallLevels(), or [] after an Issue
    static func rows() -> [String: BloomModelRow]   // rows() keyed by id
    // fxSmall(), cxCascade(), cxWilt(), cxLate(), locked(), tight(), fxB2(), cxFlag(), sf(_:): optional wrappers
}
```

Suites as installed (names fixed; 27 + 17 + 3 = 47 new tests; `host-core-r3` 114 tests in 8 suites with
R03-G21-01's 67 in 5):

- `@Suite struct PhaseGardenSolverTests` (agent C; 27 tests): the 24-row table (verdict, edits, solutions, work,
  entries, dead ends, target and its judgement, contrast); plain count and plain reach on the 24 (11,088 loops); budget
  boundaries (fx-small 1 / 5,032 / 5,033; quad 780 / 781; trio 336 / 337; cx-late 12 / 13; cx-wilt 3 / 4; wide
  20,000); the 7 refusals and the `02300` board; `defaultBudget` 500,000 ≥ the tree bound computed from `maxLoop`
  and `maxFlowers`; fx-small without a budget equal to 500,000; `searchBranchesOncePerLoopSlot`; the three
  counterexamples (the calm-read and start-read judges written in the test reach `unsolvable` after one node on 8
  and 9 of the 9 small fixed levels); the trivial starts (tight from `011` and `100`, locked from `02102`); the
  cannot-fire tests of plan §Reasons that cannot fire; the 12 seeded levels split 3 / 3 / 6; the board tests of
  `isBoard` (R03-G21-01's `PhaseGardenPuzzleTests.swift` stays unedited).
  Its tests: `dataOnlyFixturesMatchTheModel`, `modelTableHoldsOnEveryLevel`, `seededLevelsSplitThreeThreeSix`,
  `solutionCountEqualsThePlainCount`, `editCountEqualsThePlainReach`, `witnessesApplyEditByEditToTheirTarget`,
  `fxSmallIsSolvedInThreeEdits`, `lockedKeepsItsLockedSlots`, `honestImpossibleLevelsAreUnsolvable`,
  `tiesKeepTheFirstVectorInOdometerOrder`, `counterexampleOneWrongJudgesStopAfterOneNode`,
  `counterexampleTwoFlagIsContradicted`, `counterexampleThreeAnEditIsOneSlotChange`, `budgetBoundaries`,
  `defaultsCoverTheWholeTree`, `refusalsCarryTheSolverReason`, `boardRuleAcceptsBoardsAndRefusesTheRest`,
  `searchBranchesOncePerLoopSlot`, `everyLoopIsReachableSoNoStrandedResult`,
  `fullVectorJudgementAgreesWithThePhysicalRun`, `sharedSearchNeverRefusesBeyondTheBudget`,
  `certificateEntriesStayInsideTheDomains`, `levelStartsAreNeverTrivial`, `everyContrastEqualsItsRow`,
  `contrastSkipsASyncingNeighbour`, `trivialStartsKeepTheTree`, `witnessesNeverEditALockedSlotAndCountTheirChanges`.
- `@Suite struct PhaseGardenReplayTests` (agent D; 17 tests): `static let pinnedReplayDigest: String =
  "b552787b…"` as installed (one line; it read `"RECORD"` until the two agreeing RECORD runs, then the lead wrote the
  digest in, `pin-set` exit 0) and `static let modelReplayDigest` (the model's digest, printed, never asserted); the
  non-failing RECORD helper `replayDigestIsPinned` (prints `PROBE replay-digest <hex>`, compares with the pin), the
  22-action list row by row from `BloomReplayScript.table` (`actionListIsAsStated`), the action-5 `f2` digest differs
  (`digestChangesWithActionFive`), the empty-list digest and the chain of collected fingerprints
  (`digestEqualsTheChainOfCollectedFingerprints`), `lockedSlotIsRefusedOnLocked`, witness
  actions and `verify` on every witness (fx-b2 refused at its third edit, cx-flag `impossible`), contrast commits on
  the 10 eligible levels, certificates proven (fx-small 68, cx-cascade 1, cx-wilt and cx-late 0, every small level's
  count) and the 6 tampered certificates, `PuzzleValidator.certify` on cx-cascade, sf-01, sf-10, sf-12 (explored 9,
  7, 4, 7; shortest = edit count; `.goal`, `maxLength` the level budget), `pipelineParts`. Its tests:
  `certificatesProveTheModelAndPlainCounts`, `namedCertificates`, `tamperedFxSmallCertificatesAreRefused`,
  `contrastCommitGivesTheContrastReason`, `fxSmallContrastCommit`, `witnessActionsAreEditsThenCommit`,
  `everyWitnessListsItsActionsAndVerifies`, `tamperedWitnessesDoNotVerify`, `witnessBeyondTheBudgetDoesNotVerify`,
  `flaggedLevelDoesNotVerify`, `actionListIsAsStated`, `lockedSlotIsRefusedOnLocked`, `replayDigestIsPinned`,
  `digestEqualsTheChainOfCollectedFingerprints`, `digestChangesWithActionFive`, `certifyAgreesWithWitnesses`,
  `pipelinePartsCarryMovesCountAndWork`.
- `@Suite struct PhaseGardenSolverProbeTests` (agent D; never fails; 3 tests, 100 lines as installed:
  `replayDigests`, `fxSmallAtTheDefaultBudget`, `wideAtTwentyThousand`): prints `PROBE replay-digest <hex>`
  (`BloomReplayScript.actions`), `PROBE replay-digest-action5-f2 <hex>` (`BloomReplayScript.actionFiveF2()`), `PROBE
  replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE wide-20k-ms <n>`, `PROBE wide-20k-work <n>`; `static
  let wideBudget: Int = 20_000`; `static func milliseconds(_:) -> Int64`; `static func work(_:) -> Int` (the work of a
  result). As installed it printed the pinned digest, `wide-20k-ms 12540` and `wide-20k-work 20000` (`probe`, exit 0).

Pins: R03-G21-01's suites evaluate 26 pins (9 `checkPin` call sites), unchanged. This feature adds one pin, the
replay digest, under the RECORD rule (plan §Compile and test plan rows 11 … 13 and 15; as installed pinned to
`b552787b…`, the model's value, after `host-core` and `host-core-r2` agreed); the action-5 digest is a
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

## Committed test fixtures called (read-only, unchanged; `CoreTests/PhaseGardenTestFixtures.swift`)

Frozen call forms, read from the file at `9f8ebf63c` (analyze, 2026-12-25). All are internal to the test target.

```swift
// :38, a free function at file scope (not a member of PhaseGardenFixtures); returns nothing; records an Issue
// while `pinned` is "RECORD", so it is never used for the new replay pin
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation)
enum PhaseGardenFixtures {                                                    // :49
    static func fxSmall() throws(PhaseGardenError) -> PhaseGardenLevel           // :58
    static func cxCascade() throws(PhaseGardenError) -> PhaseGardenLevel         // :66
    static func cxWilt() throws(PhaseGardenError) -> PhaseGardenLevel            // :73
    static func cxLate() throws(PhaseGardenError) -> PhaseGardenLevel            // :81
    static func pair() throws(PhaseGardenError) -> PhaseGardenLevel              // :91
    static func trio() throws(PhaseGardenError) -> PhaseGardenLevel              // :98
    static func quad() throws(PhaseGardenError) -> PhaseGardenLevel              // :106
    static func locked() throws(PhaseGardenError) -> PhaseGardenLevel            // :115
    static func wide() throws(PhaseGardenError) -> PhaseGardenLevel              // :124
    static func tight() throws(PhaseGardenError) -> PhaseGardenLevel             // :133
    static func all() throws(PhaseGardenError) -> [PhaseGardenLevel]             // :139, the ten
}
struct LCG { init(seed: UInt64); mutating func next(_ bound: Int) -> Int }      // :145
enum IndependentGarden {                   // :162
    struct Tick: Equatable { let phases: [Int]; let bloomedSet: [Int]; let lone: [Int] }
    static func run(_ level: PhaseGardenLevel, _ values: [Int], cascade: Bool = true, carry: Bool = false,
                    hold: Int? = nil, stamina: [Int]? = nil) -> (ticks: [Tick], judgement: String)   // :180
    static func verdict(_ ticks: [Tick], flowers n: Int, hold: Int, horizon: Int,
                        stamina: [Int]) -> String                                  // :224
    static func allLoops(_ level: PhaseGardenLevel) -> [[Int]]                     // :246, full loops
    static func line(_ values: [Int]) -> String                                    // :271
}
```

`IndependentGarden.run(…).judgement` is the physical judgement text (`synced:T`, `wilted:t:i` or `unsynced`, never
`impossible`); `verdict` is called with the labels `flowers:`, `hold:`, `horizon:`, `stamina:` (first argument
unlabelled).
