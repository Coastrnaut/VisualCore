# Contract: AuroraGeodeCore solver and replay (R03-G23-02)

Proposals until installed. Two new Core files in `Packages/ExperiencesRound03/AuroraGeode/Core`; four new test files in
`AuroraGeode/CoreTests`. Every public declaration carries a `///` comment (cost and determinism where it computes).
The first lines below compiled unchanged in the plan-time scratch trial (research §1: 140 public declarations, 0
undocumented). Imports: `import VisualCoreMath` and `import VisualCoreSimulation` in both Core files; tests add
`import Testing` and `@testable import AuroraGeodeCore`.

## Core: `AuroraGeodeSolver.swift` (agent B)

### Public declarations (exact first lines; 26 public declaration lines as `check_public_api.py` counts them)

```swift
public enum AuroraGeodeSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int)
    case start(String)
    public var reasonCode: String { "r3-g23.solver" }
}

public struct AuroraGeodeContrast: Sendable, Equatable {
    public let move: AuroraGeodeEdit
    public let reason: AuroraGeodeJudgement
    public init(move: AuroraGeodeEdit, reason: AuroraGeodeJudgement) {
}

public struct AuroraGeodeWitness: Sendable, Equatable {
    public let target: AuroraGeodeSetting
    public let moves: [AuroraGeodeEdit]
    public let solutionCount: Int
    public let searchWork: Int
    public let states: Int
    public let contrast: AuroraGeodeContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target: AuroraGeodeSetting, moves: [AuroraGeodeEdit], solutionCount: Int, searchWork: Int,
                states: Int, contrast: AuroraGeodeContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
    public var moveCount: Int { moves.count }
    public var isUnique: Bool { solutionCount == 1 }
    public var work: Int { searchWork + states }
}

public enum AuroraGeodeSolverResult: Sendable, Equatable {
    case solved(AuroraGeodeWitness)
    case trivial(AuroraGeodeWitness)
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum AuroraGeodeSolver {
    public static let defaultBudget: Int = 1_000_000
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: AuroraGeodeLevel, start: AuroraGeodeSetting? = nil,
                             budget: Int = defaultBudget) throws(AuroraGeodeSolverError) -> AuroraGeodeSolverResult {
}

extension AuroraGeodePuzzle {
    public func isBoard(_ state: AuroraGeodeSetting) -> Bool {
}
```

`maxBudget` collides with `AuroraGeodeLevel.maxBudget` (40, `AuroraGeodeLevel.swift:179`) and `reasonCode` with
`AuroraGeodeError.reasonCode` (`:80`) in the name-based count, so the 32 public lines of both files (26 + 6; a
declaration wrapped over two lines counts once, by its first line) count as 30 new declarations: 110 → 140 (model
`api.py`; scratch `check_public_api.py --packages`). Enum cases are not counted.

### Internal declarations (exact first lines)

```swift
    static func searched(_ level: AuroraGeodeLevel, start: AuroraGeodeSetting?, budget: Int)
        throws(AuroraGeodeSolverError) -> (result: AuroraGeodeSolverResult, sizes: [Int],
                                           search: ProductSearchOutcome?, walk: ShortestPathOutcome<AuroraGeodePuzzle>?,
                                           walkBudget: Int?) {
    static func contrast(_ level: AuroraGeodeLevel, target: AuroraGeodeSetting) -> AuroraGeodeContrast? {
```

No private declaration. No `head += 1`, no `prefix.append(0)` and no `BlockJudgementMemo` anywhere in the file, comments
included (`no-private-search`, `no-judgement-memo`).

### Behaviour

- `solve` = `searched(…).result`. Order, each step only if the previous passed:
  1. `budget` outside 1 … `maxBudget` → throw `.budget(budget)`.
  2. `origin = start ?? level.startSetting`; `!AuroraGeodePuzzle(level: level).isBoard(origin)` → throw
     `.start("board")`.
  3. `sizes = AuroraGeodeCrystal.domainSizes(level)`; `search = try ProductSearch.run(domainSizes: sizes, budget:
     budget, keepLimit: certificateLimit, violated: { AuroraGeodeCrystal.firstViolation(level, prefix: $0) },
     onSolution: { _ in })`. A thrown `.budget` → throw `.budget(budget)`; any other refusal → `.undecided(work: 0)`
     with `search` nil.
  4. `!search.finished` → `.undecided(work: search.work)`; `search.solutionCount == 0` → `.unsolvable(work:
     search.work, certificate: search.refutation)`.
  5. `rest = budget − search.work`; `rest < 1` → `.undecided(work: search.work)` with `walk` and `walkBudget` nil.
  6. `walk = try PuzzleShortestPath.search(AuroraGeodePuzzle(level: level), from: origin, budget: rest, isGoal: {
     puzzle.isSolved($0) })`; a refusal → `.undecided(work: search.work)` with `walkBudget` = rest.
  7. `.found(moves, target, explored)`: `physicalJudge(level, target) != .solved` → `.undecided(work: search.work +
     explored)`; else a witness (`solutionCount` = search.solutionCount, `searchWork` = search.work, `states` =
     explored, `contrast` = `contrast(level, target:)`, `certificate` = search.refutation, `contradictsFlag` =
     `level.certifiedImpossible`); `moves.isEmpty` → `.trivial`, else `.solved`. `.exhausted(explored)` →
     `.stranded(solutionCount:, reachable: explored, work: search.work + explored, certificate:)`.
     `.unfinished(explored)` → `.undecided(work: search.work + explored)`.
- `contrast` = `PuzzleContrast.first(AuroraGeodePuzzle(level: level), from: target, reason: { physicalJudge ≠ .solved ?
  physicalJudge : nil })` mapped to `AuroraGeodeContrast`; nil when every listed move still solves.
- `isBoard`: `state.sources.count == level.sourceCount`; every aim in 0 ..< `AuroraGeodeLevel.compassCount`; every
  point `AuroraGeodeCrystal.isInterior(level, x:, y:)`; points pairwise distinct; every index in `level.locked` below
  the stored count equal to its stored source (`level.startSetting.sources`). O(n² + n · facets). Never traps.
- Pure and deterministic: no clock, no random source, no floating point, no global state. Thread-agnostic.

## Core: `AuroraGeodeReplay.swift` (agent D)

### Public declarations (exact first lines; 6 public declaration lines, with the enum)

```swift
public enum AuroraGeodeReplay {
    public static func digest(_ level: AuroraGeodeLevel, actions: [AuroraGeodeAction]) -> String {
    public static func actions(for witness: AuroraGeodeWitness, in level: AuroraGeodeLevel) -> [AuroraGeodeAction] {
    public static func verify(_ level: AuroraGeodeLevel, witness: AuroraGeodeWitness) -> Bool {
    public static func verifyCertificate(_ level: AuroraGeodeLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
    public static func pipelineParts(_ witness: AuroraGeodeWitness)
        -> (solution: [AuroraGeodeEdit], shortest: Int, explored: Int) {
}
```

### Internal and private declarations (exact first lines)

```swift
    static func action(_ move: AuroraGeodeEdit, in level: AuroraGeodeLevel, tick: Int) -> AuroraGeodeAction? {
    private static func applyIgnoringResult(_ play: inout AuroraGeodePlay, _ action: AuroraGeodeAction) {
    private static func playFingerprint(_ play: AuroraGeodePlay) -> String {
```

### Behaviour

- `digest` = `PuzzleReplay.digest(from: AuroraGeodePlay(level: level), actions: actions, apply:
  applyIgnoringResult, fingerprint: playFingerprint)`: n + 1 fingerprints for n actions (the start first); a rejected
  action leaves the play unchanged and its fingerprint is chained again.
- `actions(for:in:)`: edit i (0-based) → `.turn(source: id, aim: d, tick: i + 1)` or `.step(source: id, direction: d,
  tick: i + 1)` with `id = AuroraGeodeCrystal.sourceID(level, source:)`; then `.commit(tick: n + 1)`; `[]` when any id
  is nil.
- `verify`, false at the first failing step, in order: `isBoard(target)`; `physicalJudge(level, target) == .solved`;
  `moveCount == moves.count` (structural; `moveCount` is computed, kept for R03-G18-02's shape); `PuzzleReplay.replayed(
  puzzle, moves:, from: level.startSetting) == target`; `actions(for:in:).count == moves.count + 1`; a fresh
  `AuroraGeodePlay(level:)` accepts every action and ends `outcome == .solved` with `setting == target`.
- `verifyCertificate`: `certificate.domainSizes != domainSizes(level)` → throw `.size("domain sizes … differ from the
  level's …")` before any entry; then `RefutationChecker.verify(certificate, violates: { prefix, c in prefix.count <=
  variables && AuroraGeodeCrystal.violates(level, prefix: prefix, constraint: c) }, solves: { values in
  setting(level, values:) != nil && firstViolation(level, prefix: values) == nil })`; returns the proven count. Never
  calls the solver or `judge`.
- `pipelineParts` = `(witness.moves, witness.moveCount, witness.work)`.

## Tests (agents C and D; 40 new tests in 4 suites; 110 in 9 suites with R03-G23-01's 70)

### Fixture API, `AuroraGeodeSolverTests.swift` (agent C; read by D's tests and the probe)

```swift
struct AuroraGeodeModelRow: Sendable, Equatable {
    let id: String
    let verdict: String
    let edits: Int?
    let solutions: Int
    let searchWork: Int
    let states: Int
    let entries: Int?
    let target: String?
    let witness: [String]
    let contrast: String?
    init?(line: String) {
}

enum AuroraGeodeSolverFixtures {
    typealias Level = AuroraGeodeLevel
    typealias E = AuroraGeodeError
    static func boxed() throws(E) -> Level {
    static func detour(budget: Int = 3) throws(E) -> Level {
    static func flag() throws(E) -> Level {
    static func worst() throws(E) -> Level {
    static func seeded() throws(E) -> [Level] {
    static func small() throws(E) -> [Level] {
    static let rowLines: [String] = [
    static func rows() -> [AuroraGeodeModelRow] {
    static func row(_ id: String) -> AuroraGeodeModelRow? {
    static func editText(_ level: Level, _ edit: AuroraGeodeEdit) -> String {
    static func plainCount(_ level: Level) -> Int {
    static func solved(_ level: Level) throws -> AuroraGeodeWitness? {
}
```

- `small()`: the 24 small levels in the spec's table order: fx-small, cx-opposite, cx-spill, cx-collide, solo,
  locked, plain, bevels, tight (from `AuroraGeodeFixtures`), boxed, detour, flag, then sf-01 … sf-12.
- `rowLines`: one `;`-separated line per small level and one for worst
  (`id;verdict;edits|-;solutions;searchWork;states;entries|-;target|-;witness edits joined by ,|-;contrast|-`),
  parsed in a loop (no nested closure literals). `editText` writes `s<k> turn <aim>` / `s<k> step <direction>`.
- `plainCount` = number of `AuroraGeodeFixtures.allSettings(level)` whose `AuroraGeodeReference.judgeText` is
  "solved" (every small level has one or two free sources; `allSettings` returns `[]` above two).
- `solved(_:)`: the witness of `solve(level)` when `solved` or `trivial`, else nil.
- Seeded and data-only literals: spec §Model predictions (data columns) and data-model.md §Test levels.

### `AuroraGeodeSolverTests` (agent C; 23 tests)

| # | Test | Asserts |
|---|---|---|
| 1 | `smallLevelTableMatchesTheModel` | the 24 rows: verdict, edits, solutions, search work, states, work, certificate entries, target, witness, contrast |
| 2 | `budgetBoundariesFollowTheSharedBudgetRule` | fx-small 1 / 792 / 793 / 2,365 undecided with those works and 2,366 solved; cx-collide 1,936 / 1,937; tight 83 / 84; cx-boxed 88 / 89; cx-detour 3,412 / 3,413 |
| 3 | `invalidRequestsAreRefusedBeforeAnyWork` | the 11 refusals of SC-R03G2302-003 with `reasonCode` "r3-g23.solver" |
| 4 | `lockedLevelSolvesFromAnAcceptedBoard` | `5.1/5,2.2/0` on locked: solved, s1 turn 2, s1 step 1, s1 step 2; work 161 + 89 = 250 |
| 5 | `omittedBudgetEqualsTheDefault` | `defaultBudget == 1_000_000`; fx-small without a budget equals with 1,000,000 (work 2,366) |
| 6 | `solvedStartGivesATrivialWitness` | fx-small from `3.1/3,2.1/5`: trivial, 0 edits, work 794, contrast s0 turn 0 `dark:2.0` |
| 7 | `solutionCountsEqualThePlainEnumeration` | `solutionCount` = `plainCount` on the 24 (each has one or two free sources, so `allSettings` lists its boards) |
| 8 | `witnessLengthsEqualTheBreadthFirstReach` | `moveCount` = the least `AuroraGeodeReference.reachable` depth of a solving setting; every small level but cx-boxed reaches all its settings; cx-boxed 8 of 48 |
| 9 | `fullVectorsAgreeWithThePhysicalJudgement` | on all 38,232 full vectors of the 24 (collisions included): `firstViolation` 0 exactly for a collision; on every other vector nil exactly when `physicalJudge` is solved, 1 when dark, 2 when stray (analyze A15) |
| 10 | `contrastIsTheFirstListedMoveOnEverySolvedLevel` | the 17 solved small levels (amendment P3) |
| 11 | `boxedCounterexampleIsStrandedNotUnsolvable` | stranded, 2 solutions, reachable 8, work 89, 72 entries (0: 24, 1: 39, 2: 7) that `verifyCertificate` accepts with count 2; `AuroraGeodeReference.reachable(boxed)` holds exactly the start and s0's 7 turns, none solving; the two solving settings have s0 aimed N (2) at `2.3` and `3.3` (spec counterexample 1; analyze A7) |
| 12 | `detourCounterexampleNeedsMoreEditsThanItsBudget` | solved, 4 edits (s0 step 0, s0 step 1, s0 step 2, s2 step 2) against budget 3, 6 solutions, work 1,921 + 1,492 = 3,413, contrast s0 turn 0 `stray:0.0`; the 4 edits played on `AuroraGeodePlay`: the first three accepted, the fourth refused `budgetExhausted`; the reach within 3 edits holds 667 settings, none solving; with `detour(budget: 4)` the witness verifies (spec counterexample 2; analyze A7) |
| 13 | `flagCounterexampleIsContradictedByAWitness` | 2 edits (s1 turn 2, s1 step 3), 1 solution, work 197, 152 entries, `contradictsFlag` true; the 2 edits and the commit played end `impossible`; the count of settings whose `AuroraGeodeReference.judgeText(_:_:certified:)` is "solved" is 0, the `judge`-based failure (spec counterexample 3; analyze A7) |
| 14 | `testLevelsLoadWithTheModelFingerprints` | boxed `4d617598…`, detour `f82980bb…`, flag `6ee0d60d…`, worst `3f91b099…`, sf-01 … sf-12 (full hashes) |
| 15 | `validatorAgreesOnWitnessLevels` | `PuzzleValidator.certify` explored: solo 152, locked 123, bevels 135, tight 13, sf-07 66, sf-10 51, sf-11 67 |
| 16 | `wideLevelIsUndecidedAtTenThousand` | `undecided(work: 10000)`; 397,550,497 = 1 + 592 · (1 + 89 + 7,764 + 663,684) > `maxBudget` |
| 17 | `sharedStepsNeverRefuseBeyondTheBudget` | cannot-fire rows 1 and 2: the 24 through `searched` at the default budget, nothing but `.budget` reaching the mapping and the raw `search` non-nil after a guard pass; `walkBudget` nil whenever rest < 1 (fx-small at 793: `undecided(work: 793)`, `walk` nil); wide (8 variables) through `searched` at budget 1,000 only: `undecided(work: 1000)`, `search` non-nil with `finished` false, `walk` nil (the shared budget rule, `ProductRefutation.swift:132`; analyze A10) |
| 18 | `everyTargetIsSolvedPhysically` | row 3 |
| 19 | `levelStartsAreNeverTrivial` | row 4: no result of the 24 is `trivial`; on the 24 and wide `physicalJudge` of the level's start is not solved (wide without a search; analyze A10) |
| 20 | `witnessesNeverEditALockedSourceAndReplay` | row 6 |
| 21 | `certificateEntriesStayInsideTheDomains` | rows 8 and 9 |
| 22 | `defaultBudgetDecidesTwoFreeSources` | row 10: 1 + 656 + 648 · 656 + 648 · 640 = 840,465 < 1,000,000 from public constants |
| 23 | `strandedIsNeverABudgetStop` | row 11: cx-boxed at 88 (`undecided`) and 89 (`stranded`, reachable 8 < rest) |

### `AuroraGeodeSolverWorstTests` (agent C, own file; 2 tests)

| # | Test | Asserts |
|---|---|---|
| 1 | `worstLevelIsUndecidedAtTheFallbackBudget` | one search at 10,000: `undecided(work: 10000)`; prints `PROBE worst-ms <n>` (`ContinuousClock` through `AuroraGeodeSolverProbeTests.milliseconds(_:)`, printed, never asserted) and `PROBE worst-work 10000` (the work read from the result; clarify Q3 fallback, amendment P1) |
| 2 | `worstLevelBoundsFollowByArithmetic` | no search: fingerprint, 81 interior points, domain sizes `[8, 81, 8, 81]`, 414,720 boards, 1 + 8 + 648 + 5,184 + 419,904 = 425,745 nodes, 419,904 > 65,536 entries (certificate nil), 840,465 < `defaultBudget` |

### `AuroraGeodeReplayTests` (agent D; 12 tests)

```swift
enum AuroraGeodeReplayScript {
    static func actions() -> [AuroraGeodeAction] {
    static let expected: [String] = [
}
struct AuroraGeodeReplayTests {
    static let pinnedReplayDigest: String = "RECORD"
```

| # | Test | Asserts |
|---|---|---|
| 1 | `replayListGivesTheModelReasonsAndCues` | the 24 actions on locked (spec §Replay): each result, reason and cue |
| 2 | `replayDigestIsPinned` | non-failing while "RECORD" (prints `PROBE replay-digest <hex>`), then equal to the pin |
| 3 | `variantAndEmptyDigestsMatchTheModel` | action 7 with aim 3 gives a digest different from the list's; the empty list's digest equals the `FingerprintChain` digest of the start fingerprint alone, computed in the test; the model values `07363ab5…` and `8eafab8e…` are printed beside them, not asserted, and `checkPin` is never used (the 24-action digest stays the only new pin; analyze A16) |
| 4 | `witnessDigestMatchesTheModel` | locked's 3 witness actions: all accepted, play `solved`; the digest equals the chain of the 4 fingerprints collected while replaying them (asserted); the model's `0dfb5c23…` is printed beside it, not pinned (spec US5 scenario 2; the 24-action digest stays the only new pin) |
| 5 | `digestIsAPureFunctionOfLevelAndActions` | two fresh digests equal; n + 1 chained fingerprints |
| 6 | `everyWitnessListsItsActionsAndVerifies` | n + 1 actions per witness; verify true on the 15 fitting unflagged solved levels (fixed fx-small, solo, locked, plain, bevels, tight; seeded sf-03, sf-04, sf-06 … sf-12), false on cx-detour and cx-flag (cannot-fire row 7) |
| 7 | `tamperedWitnessesDoNotVerify` | three copies of fx-small's witness, each with its precondition asserted: last edit dropped (`replayed` reaches `2.2/3,2.1/5`, the replay step); target `3.1/0,2.1/5` (`physicalJudge` `dark:2.0`, the judgement step); reorder s0 turn 3, s0 step 5, s0 step 7, s1 step 4 (`replayed` nil, the replay step); the order with s1's step 4 first verifies true (no tampering; amendment P2). cx-detour and cx-flag are tests 6 and 11 (analyze A16) |
| 8 | `certificatesProveTheirCounts` | every kept certificate of the 24 verifies and proves the solution count |
| 9 | `tamperedCertificatesAreRefused` | fx-small: remove 5 → `gap`; 30 as solution → `notSolved`; 160 as dead end → `notViolated`; 0 as constraint 1 → `notViolated`; 0 as solution → `size`; sizes `[8, 10, 8, 9]` → `size`; and the empty certificate → `incomplete` |
| 10 | `contrastCommitGivesTheContrastReason` | every contrast of the 17 solved small levels and of fx-small's trivial witness: reason = `physicalJudge` of the contrast setting, never `solved` or `impossible` (cannot-fire row 5; SC-R03G2302-005's 100%); the commit after witness and contrast on the 8 levels with witness + 1 ≤ budget, unflagged (fx-small, solo, locked, plain, bevels, sf-03, sf-06, sf-09) reports that reason; fx-small `failedCommit:dark:2.0` |
| 11 | `overBudgetAndFlaggedWitnessesFailInThePlay` | cx-detour's fourth edit `budgetExhausted`; cx-flag's commit `impossible` |
| 12 | `pipelinePartsCarryTheWitness` | fx-small: 4 edits, shortest 4, explored 2,366 |

### `AuroraGeodeSolverProbeTests` (agent D; 3 non-failing tests)

| # | Test | Prints |
|---|---|---|
| 1 | `printsReplayDigests` | `PROBE replay-digest <hex>`, `PROBE replay-digest-action7-a3 <hex>`, `PROBE replay-digest-empty <hex>` |
| 2 | `printsSmallFixtureTime` | `PROBE fx-small-ms <n>` |
| 3 | `printsWideTimeAndWork` | `PROBE wide-ms <n>`, `PROBE wide-work 10000` (budget 10,000) |

No worst search in the probe: `worst-ms` and `worst-work` come from the worst suite, and the `probe` row filters both
suites. Times are printed, never asserted.

The clock helper (analyze A3; R03-G22-02's executed form), the one conversion of both suites' printed times:

```swift
    static func milliseconds(_ duration: Duration) -> Int64 {
```

declared in `struct AuroraGeodeSolverProbeTests` (agent D): whole milliseconds of `duration` (seconds · 1,000 plus
attoseconds / 10¹⁵, truncated toward zero); `AuroraGeodeSolverWorstTests` (agent C) calls it as
`AuroraGeodeSolverProbeTests.milliseconds(_:)`. Internal test code, so the 140 public declarations are unchanged.

## Committed test fixtures (R03-G23-01, read-only; call forms)

`AuroraGeodeTestFixtures.swift`:

- `func checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation: SourceLocation =
  #_sourceLocation)` :36 — records an Issue on "RECORD" (:40); never used for the new pin.
- `enum AuroraGeodeFixtures` :46 (typealiases `Level`, `E`): `static func fxSmall() throws(E) -> Level` :56,
  `cxOpposite()` :63, `cxSpill()` :70, `cxCollide()` :77, `solo()` :87, `locked()` :95, `plain()` :102, `bevels()`
  :109, `wide()` :117, `tight()` :125, `all()` :131 (the ten); `static func variant(_ level: Level, targets: [Int]? =
  nil, start: AuroraGeodeSetting? = nil) throws(E) -> Level` :138; `static func allSettings(_ level: Level,
  collisions: Bool = false) -> [AuroraGeodeSetting]` :158 (`[]` above two free sources); `static func setting(_ line:
  String) -> AuroraGeodeSetting` :196.
- `struct AuroraGeodeLCG` :212: `init(seed: UInt64)` :217, `mutating func next(_ bound: Int) -> Int` :222.
- `enum AuroraGeodeReference` :230: `judgeText(_:_:) -> String` :339 (physical), `judgeText(_:_:certified:)` :360,
  `line(_:) -> String` :365, `successors(_:_:) -> [AuroraGeodeSetting]` :417, `reachable(_:) -> [AuroraGeodeSetting:
  Int]` :447 (from the stored start),
  `shortestCount(_:to:) -> Int` :465.

## Committed signatures used (VisualCoreSimulation, unchanged)

- `ProductSearch.run(domainSizes: [Int], budget: Int, keepLimit: Int, violated: ([Int]) -> Int?, onSolution: ([Int])
  -> Void) throws(ProductSearchError) -> ProductSearchOutcome` (`ProductRefutation.swift:104`); outcome `work`,
  `finished`, `solutionCount`, `refutation` (`:67`).
- `PuzzleShortestPath.search<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, budget: Int, isGoal:
  (Rules.State) -> Bool) throws(ShortestPathError) -> ShortestPathOutcome<Rules>` (`PuzzleShortestPath.swift:63`).
- `PuzzleContrast.first(_:from:reason:)` (`PuzzleContrast.swift:22`); `PuzzleReplay.digest(from:actions:apply:
  fingerprint:)` (`PuzzleReplay.swift:24`), `replayed(_:moves:from:)` (`:49`); `RefutationChecker.verify(_:violates:
  solves:) throws(RefutationError) -> Int` (`ProductRefutation.swift:211`); `PuzzleValidator.certify(_:rules:)`
  (`PuzzleValidator.swift:26`); `PuzzleLevel.init(rulesID:start:solution:uniqueness:budget:seed:)`
  (`PuzzleLevel.swift:35`); `FairnessBudget.init(minLength:maxLength:maxBranching:nodeBudget:)`
  (`PuzzleRules.swift:53`).

## Frozen names (handed to every agent)

`AuroraGeodeSolverError`, `AuroraGeodeContrast`, `AuroraGeodeWitness`, `AuroraGeodeSolverResult`,
`AuroraGeodeSolver`, `isBoard`, `searched`, `contrast`, `AuroraGeodeReplay`, `action(_:in:tick:)`,
`AuroraGeodeModelRow`, `AuroraGeodeSolverFixtures`, `AuroraGeodeReplayScript`, `pinnedReplayDigest`,
`replayDigestIsPinned`, `milliseconds(_:)` (in `AuroraGeodeSolverProbeTests`), the four suite names and every test name
above. All free of a whole-word match under `Packages/` on 2026-12-26 (research §0); `milliseconds` is a member name
used by other games' probe suites and is always called qualified.
