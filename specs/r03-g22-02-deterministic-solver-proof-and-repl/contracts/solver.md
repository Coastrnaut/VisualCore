# Contract: Moire Observatory solver and replay (R03-G22-02)

Every declaration below reads as installed (T-015, 2026-12-26; solver commit `a6597104c`): `build` exit 0 with no
signature change against the tasks-time compile trial (tasks.md §Compile trial at tasks; research §1), and
`documented-decls` "public declarations: 146; undocumented: 0". Agent letters are tasks.md's and the file headers': B
the solver, C the solver tests and fixtures, D the replay, its tests and the probe (A, R03-G21-02's lift agent, is not
used). Every public and internal declaration carries `///` documentation with its range, cost and determinism. No
VisualCore declaration is added or changed: the solver calls the committed unit-cost
`CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` (`CheapestDialSearch.swift:106`) unchanged.

## MoireObservatoryCore (new public declarations; documented-decls 117 → 146)

```swift
// Core/MoireObservatorySolver.swift (agent B)

public enum MoireSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int)        // outside 1 … 100,000,000
    case start(String)      // "board"
    public var reasonCode: String { "r3-g22.solver" }
}

public struct MoireContrast: Sendable, Equatable {
    public let move: MoireDialEdit
    public let reason: MoireJudgement
    public init(move: MoireDialEdit, reason: MoireJudgement)
}

public struct MoireWitness: Sendable, Equatable {
    public let target: MoireSetting
    public let moves: [MoireDialEdit]
    public let changedEntries: Int
    public let solutionCount: Int
    public let work: Int
    public let contrast: MoireContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target: MoireSetting, moves: [MoireDialEdit], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: MoireContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
    public var moveCount: Int { get }     // moves.count
    public var isUnique: Bool { get }     // solutionCount == 1
}

public enum MoireSolverResult: Sendable, Equatable {
    case solved(MoireWitness)
    case trivial(MoireWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum MoireObservatorySolver {
    public static let defaultBudget: Int = 40_000       // ≥ the node bound 32,761 (doc states the bound)
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: MoireObservatoryLevel, start: MoireSetting? = nil,
                             budget: Int = defaultBudget) throws(MoireSolverError) -> MoireSolverResult
}

extension MoireObservatoryPuzzle {                      // additive, in MoireObservatorySolver.swift
    public func isBoard(_ state: MoireSetting) -> Bool
}

// Core/MoireObservatoryReplay.swift (agent D)

public enum MoireObservatoryReplay {
    public static func digest(_ level: MoireObservatoryLevel, actions: [MoireObservatoryAction]) -> String
    public static func actions(for witness: MoireWitness,
                               in level: MoireObservatoryLevel) -> [MoireObservatoryAction]
    public static func verify(_ level: MoireObservatoryLevel, witness: MoireWitness) -> Bool
    public static func verifyCertificate(_ level: MoireObservatoryLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: MoireWitness)
        -> (solution: [MoireDialEdit], shortest: Int, explored: Int)
}
```

The first line of each declaration must read exactly as above, line breaks included (`solve`, the `MoireWitness`
initializer, `actions`, `verifyCertificate` and `pipelineParts` break after the shown text): `check_public_api.py` keys
a declaration by its first line. The scan gives 31 lines but 29 new normalized lines (`public var reasonCode: String`,
`MoireObservatoryLevel.swift:83`, and `public static let maxBudget: Int`, `:201`, already exist in the module), so 117 →
146 (model `api.py`, which re-implements the script's normalization: first line cut at its body, comments and the
default values of `var` and `let` removed). The `case` lines and the extension's opening line are not scanned; the
`public func isBoard(_ state: MoireSetting) -> Bool` line inside it is, and it is one of the 29 (the tasks-time trial
counted it).

## Internal declarations (tests reach them through `@testable import`)

```swift
extension MoireObservatorySolver {
    /// solve together with the search sizes and the shared step's raw outcome (nil when the shared step answered nil
    /// or refused). Range, refusals and cost as solve.
    static func searched(_ level: MoireObservatoryLevel, start: MoireSetting?, budget: Int)
        throws(MoireSolverError) -> (result: MoireSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)
    /// The start value of each variable: for free layer q ascending, origin.rotations[freeLayers[q]] then
    /// origin.offsets[freeLayers[q]] (an index outside the setting, never on a board, reads 0).
    /// Cost O(layers · locked).
    static func startValues(_ level: MoireObservatoryLevel, _ origin: MoireSetting) -> [Int]
    /// The edit of variable `index` to start + delta: layer freeLayers[index / 2], dial .rotation for an even index,
    /// .offset for an odd one; nil for an index outside 0 ..< 2F. Cost O(layers · locked).
    static func move(_ level: MoireObservatoryLevel, index: Int, value: Int) -> MoireDialEdit?
    /// PuzzleContrast.first over MoireObservatoryPuzzle with the physical judgement when it is not solved.
    static func contrast(_ level: MoireObservatoryLevel, target: MoireSetting) -> MoireContrast?
}

extension MoireObservatoryReplay {   // members of the enum's body
    static func action(_ move: MoireDialEdit, in level: MoireObservatoryLevel, tick: Int) -> MoireObservatoryAction?
    private static func applyIgnoringResult(_ play: inout MoireObservatoryPlay, _ action: MoireObservatoryAction)
    private static func playFingerprint(_ play: MoireObservatoryPlay) -> String
}
```

## Behaviour of the game API

- `solve`: forwards to `searched(...).result`. Budget outside 1 … `maxBudget` → `.budget(budget)`; `isBoard(start ??
  level.startSetting)` false → `.start("board")`; both before any node. Then `CheapestDialSearch.run(sizes:
  MoireObservatorySky.domainSizes(level), start: startValues(level, origin), budget:, keepLimit: certificateLimit,
  violated: { MoireObservatorySky.firstViolation(level, prefix: $0) })`; `.budget` from the shared step rethrows as
  `.budget(budget)`, any other refusal or a nil outcome → `undecided(work: 0)`. Unfinished → `undecided(work:)`; no
  best → `unsolvable(work:certificate:)`; `MoireObservatorySky.setting(level, values: best)` must exist, its
  `physicalJudge` be `solved` and `steps` non-nil, else `undecided(work:)`; a step whose index lies outside 0 ..< 2F
  or whose `move(level, index:, value: startValues[index] + delta)` is nil → `undecided(work:)`. Witness:
  `changedEntries = bestChanged`, `solutionCount = search.solutionCount`, `work = search.work`, `contrast =
  contrast(level, target:)`, `certificate = search.refutation`, `contradictsFlag = level.certifiedImpossible`;
  `bestCost` 0 → `trivial`, else `solved`.
  The file names neither `BlockJudgementMemo` nor `CheapestSolution(`, not even in a comment (`no-judgement-memo`,
  `no-hand-composition`).
- `isBoard`: `state.rotations.count == level.layerCount` and `state.offsets.count == level.layerCount`; every
  rotation 0 ..< `MoireObservatoryLevel.rotationCount`; every offset 0 ..< `level.periods[layer]`; for every locked
  layer l (guarded 0 ≤ l < layerCount and l inside `level.rotations` and `level.offsets`), `state.rotations[l] ==
  level.rotations[l]` and `state.offsets[l] == level.offsets[l]`. Cost O(layers + locked).
- `contrast`: `PuzzleContrast.first(MoireObservatoryPuzzle(level:), from: target, reason: { solved ? nil : judgement
  })`; at most 48 judgements; not work.
- `digest`: `PuzzleReplay.digest(from: MoireObservatoryPlay(level:), actions:, apply: applyIgnoringResult,
  fingerprint: playFingerprint)`.
- `actions(for:in:)`: edit i → `.setRotation(layer: id, value: v, tick: i + 1)` or `.setOffset(layer: id, value: v,
  tick: i + 1)` with `id = MoireObservatorySky.layerID(level, layer:)`, then `.commit(tick: n + 1)`; any nil id gives
  `[]`.
- `verify`: true exactly when the target is a board, its `physicalJudge` is `solved`, `moveCount == changedEntries`,
  `PuzzleReplay.replayed(MoireObservatoryPuzzle(level:), moves: witness.moves, from: level.startSetting)` equals the
  target, `actions(for:in:)` has `moves.count + 1` entries, and a fresh play accepts every one and ends `solved` with
  `setting == target`, checked in that order, the first failing step deciding. False for a witness past the level
  budget (the play refuses edit budget + 1 with `budgetExhausted`), on a `certifiedImpossible` level (the commit ends
  `impossible`) and for a trivial witness (0 edits: the replay comparison, because a level's start never solves). The
  three tampered fx-small witnesses of `tamperedWitnessesDoNotVerify` (each a copy of the fx-small witness with one
  field changed; every other field as solved) are false at these steps: a dropped edit (the last edit l2 o1 removed and
  `changedEntries` 3, so the count agrees) at the replay comparison, `PuzzleReplay.replayed` reaching `2/1,0/1,2/3`,
  not the target; a target one edit off (target `2/1,1/1,2/1`, the contrast setting) at the physical judgement,
  `missing:5.2`; a changed count (`changedEntries` 5 with the 4 edits) at `moveCount == changedEntries`. The doc
  comment of `verify` names these steps (tasks T-009).
- `verifyCertificate`: domain sizes first (`.size` naming both size lists before any entry), then
  `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends and, for solutions,
  `setting(level, values:)` non-nil with `physicalJudge` `solved`; returns the proven count.
- `pipelineParts`: `(witness.moves, witness.moveCount, witness.work)`.

## Tests: shared fixture API (agent C, used by agent D)

Internal, in `CoreTests/MoireObservatorySolverTests.swift`. The replay tests call `fxB3()`, `cxFlag()`, `sf(_:)`,
`smallLevels()`, `plainCount(_:)` and `rows()`; the probe suite calls none of them (it reads `MoireReplayScript` and
`MoireObservatoryFixtures.fxSmall()` and `wide()` and `MoireSolverFixtures.worst()`).

```swift
struct MoireModelRow: Sendable {               // one row of spec §Model predictions
    let id: String
    let kind: String                           // "solved" or "unsolvable" (from the level's start)
    let edits: [String]                        // "l<k> r<v>" / "l<k> o<v>", variable order
    let solutions: Int
    let work: Int                              // = sky judgements
    let bound: Int                             // node bound of the free layers
    let entries: Int                           // certificate entries
    let deadEnds: [Int]                        // per constraint [c0, c1, c2]
    let target: String?                        // setting line, nil when unsolvable
    let judgement: String?                     // "solved:<k>", nil when unsolvable
    let contrast: String?                      // "l<k> r<v> <judgement>"; nil for none
}

enum MoireSolverFixtures {
    typealias Level = MoireObservatoryLevel
    typealias E = MoireObservatoryError
    typealias F = MoireObservatoryFixtures
    static func fxB3() throws(E) -> Level        // fingerprint 1652acc2…
    static func cxFlag() throws(E) -> Level      // fingerprint ffed223f… (flag true)
    static func cxRing() throws(E) -> Level      // fingerprint d9cbf271…
    static func worst() throws(E) -> Level       // fingerprint 01dd7b1c…
    static func sfID(_ number: Int) -> String    // "r03-g22-sf-<nn>"
    static func make(_ number: Int, width: Int, height: Int, periods: [Int], rotations: [Int], offsets: [Int],
                     locked: [Int], targets: [Int], forbidden: [Int], allowance: Int, budget: Int,
                     flagged: Bool) throws(E) -> Level          // points as flat [x, y, …] pairs
    static func sf(_ n: Int) throws(E) -> Level                // n in 1 … 12; other n: preconditionFailure
    static func smallLevels() throws(E) -> [Level]             // the 24, table order
    static func plainCount(_ level: Level) -> Int              // IndependentSky, physical, flag ignored
    static func nodeBound(_ level: Level) -> Int               // 1 + Σ 8^k · 8 · (1 + p_(k+1))
    static func wholeTree(_ level: Level) -> Int               // 1 + Σ running products of domainSizes
    static let table: [String]                                 // the 24 rows, one ";"-separated line each
    static func rows() -> [MoireModelRow]                      // built in a loop
}
```

Internal, in `CoreTests/MoireObservatoryReplayTests.swift` (agent D), used by the replay tests and the probe suite:

```swift
enum MoireReplayScript {
    static let table: [String]                      // the 22 rows of spec §Model predictions: kind (setRotation,
                                                    // setOffset, undo, redo, restart, commit), layer id, value,
                                                    // tick, expected ("ok" or the ActionRejected.Reason raw value),
                                                    // cue, setting line, edits, outcome canonical text
    static let actions: [MoireObservatoryAction]    // the 22 actions, built once in a loop from table (= build())
    static func fields(_ row: String) -> [String]   // the ";"-separated fields of a row, empty fields kept
    static func build() -> [MoireObservatoryAction] // the loop; an unparsable number becomes −1
    static func actionSevenR4() -> [MoireObservatoryAction]   // actions with row 7's value 0 replaced by 4
}
```

The replay test file also holds `private enum ReplayLevels` (`loaded(_:_:)`, `small()`, `smallAndWide()`, `rows()`
keyed by id, and one loader per level it reads: `fxSmall()`, `cxParity()`, `cxForbidden()`, `cxStrays()`, `locked()`,
`wide()`, `tight()`, `fxB3()`, `cxFlag()`, `sf(_:)`), the only place in that file that names `MoireSolverFixtures` and
`MoireObservatoryFixtures` levels, each call inside a do-catch that records an issue.

Suites (names fixed; 28 + 16 + 4 = 48 new tests as installed; with R03-G22-01's 69 in 5, "117 tests in 8 suites" as
logged by `host-core`, `host-core-r2`, `host-core-r3`, `core-27` and `core-26`, 2026-12-26):

- `@Suite struct MoireObservatorySolverTests` (agent C; 28 tests): `dataOnlyFixturesMatchTheModel` (four fingerprints;
  every sf level builds with its model fingerprint), `modelTableHoldsOnEveryLevel` (the 24 rows),
  `seededLevelsSplitThreeThreeSix` (unsolvable sf-01, -07, -09; unique sf-10, -11, -12; several the other six),
  `solutionCountEqualsThePlainCount` (24), `editCountEqualsThePlainReach` (24), `witnessesApplyEditByEditToTheirTarget`,
  `fxSmallIsSolvedInFourEdits`, `lockedKeepsItsLockedLayers` (1 edit, l2 rotation 0, target `4/2,5/0,0/1`),
  `honestImpossibleLevelsAreUnsolvable` (cx-parity work 1 and 1 entry, cx-forbidden and cx-strays work 25 and 16
  entries), `tiesKeepTheFirstVectorInOdometerOrder` (pair keeps `3/2,1/0` over `3/2,7/0`),
  `counterexampleOneHalfDecidedJudgeCutsTheSolution` (the half-decided judge, the start-read judge and the
  forbidden-on-prefix judge written in the test from the public sky: fx-small `unsolvable` after 42, 1 and 1 nodes; 5 of
  the 6 solvable small fixed levels wrong; the start-read judge ends all nine at the root),
  `counterexampleTwoFlagIsContradicted` (cx-flag), `counterexampleThreeAnEditIsOneDialChange` (cx-ring; the committed
  ring-and-line overload with all `wraps` true keeps `0/2,4/0`, 2 edits, cost 2), `budgetBoundaries` (fx-small 1, 352,
  353; trio 176, 177; cx-forbidden 24, 25; wide 1,344, 1,345), `worstLevelAttainsTheNodeBound` (its own test: 32,760
  `undecided(work: 32,760)`; the default budget `unsolvable`, work 32,761 = node bound, 27,496 entries with dead ends 0:
  23,400 and 2: 4,096, raw outcome non-nil, not trivial; the certificate is counted, never passed to `verifyCertificate`
  (spec SC-R03G2202-004); its own duration printed, 7,095 / 6,530 / 4,048 ms in the three host-core runs, so the
  clarify fallback of plan §The worst level did not apply), `defaultsCoverTheNodeBound`
  (`MoireObservatorySolver.defaultBudget` 40,000, `MoireObservatorySolver.maxBudget` 100,000,000 (not the level's
  `maxBudget` 40), `certificateLimit` 65,536; the bound 32,761 computed in a loop from
  `MoireObservatoryLevel.maxLayers`, `maxPeriod` and `rotationCount`; fx-small without a budget equals 40,000, work
  353), `refusalsCarryTheSolverReason` (the 9 invalid requests of SC-R03G2202-003),
  `boardRuleAcceptsBoardsAndRefusesTheRest` (every start and target, all 768 settings of fx-small, `4/2,5/0,3/4` on
  locked; the 6 non-board starts refused), `workNeverExceedsTheNodeBound` (sizes = `domainSizes`, 2 … 8 entries; work ≤
  bound ≤ tree on the 24 and wide; equal to the bound on 16 of these 25 and to the tree on 10, counted in a loop and
  printed; worst is the 17th, in its own test), `everySettingIsReachableSoNoStrandedResult` (11,896),
  `fullVectorJudgementAgreesWithThePhysicalSky` (11,896), `sharedSearchNeverRefusesBeyondTheBudget`,
  `certificateEntriesStayInsideTheDomains`, `levelStartsAreNeverTrivial`, `everyContrastEqualsItsRow`,
  `contrastSkipsASolvingNeighbour` (sf-05: each of the seven l0 rotations 1 … 7 asserted `solved`, contrast l0 o1
  `missing:0.0`; sf-06: l0 r0 asserted `solved:2`, contrast l0 r1 `missing:4.2`), `trivialStartsKeepTheTree` (fx-small
  from `2/1,0/1,2/1`, tight from `1/0,2/3`, pair from `3/2,1/0`, locked from `4/2,5/0,0/1`: 0 edits, target equal to the
  start, the work of the level's own search, the contrasts of spec §Edge cases; no reach is computed:
  `IndependentSky.reachable` and `shortestCount` start from the stored start only and `variant(_:start:)` refuses a
  solving start, so 0 edits is checked as target == start, minimal by definition),
  `witnessesNeverEditALockedLayerAndCountTheirChanges`.
- `@Suite struct MoireObservatoryReplayTests` (agent D; 16 tests): `static let pinnedReplayDigest: String =
  "12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0"` (one line; written in by the lead after
  `host-core` and `host-core-r2` printed it identically) and `static let modelReplayDigest` (the same value, printed,
  never asserted); `certificatesProveTheModelAndPlainCounts` (the 24), `namedCertificates`
  (fx-small 1 with 272 entries, wide 36 with 1,066, cx-parity, cx-forbidden, cx-strays 0 with 1, 16, 16),
  `tamperedFxSmallCertificatesAreRefused` (the 6 of SC-R03G2202-004: `gap(entry: 5)`, `notSolved(entry: 1)`,
  `notViolated(entry: 10)`, `notViolated(entry: 0)`, entry 0 as a solution `.size`, domain sizes 8 per variable
  `.size`; an empty certificate `incomplete`), `contrastCommitGivesTheContrastReason` (19 contrasts; the 12 eligible
  levels, the set computed in a loop and its count asserted 12; every other contrast's reason equals `physicalJudge`;
  wide's contrast l0 r0 `missing:2.3`), `fxSmallContrastCommit`
  (`failedCommit:missing:5.2`), `witnessActionsAreEditsThenCommit` (fx-small: 5 actions, all accepted, `solved`, the
  digest equal to the chain of its 6 collected fingerprints; model `e6b6ed95…` printed),
  `everyWitnessListsItsActionsAndVerifies` (n + 1 actions; `verify` true for every witness within its budget on an
  unflagged level: 19 witnesses, 17 verify, all but fx-b3 and cx-flag), `tamperedWitnessesDoNotVerify` (three fx-small
  copies, each `verify` false, each precondition asserted: the dropped edit replays to `2/1,0/1,2/3`, the moved target
  judges `missing:5.2`, the changed count 5 differs from the 4 edits; §Behaviour `verify`),
  `witnessBeyondTheBudgetDoesNotVerify`
  (fx-b3, fourth edit `budgetExhausted`), `flaggedLevelDoesNotVerify` (cx-flag `impossible`, while
  `PuzzleReplay.replayed` still reaches the target), `actionListIsAsStated` (22 rows, all 9 refusal reasons with their
  cues, `lockedLayer` on l0 included), `replayDigestIsPinned` (the non-failing pin helper: prints `PROBE
  replay-digest <hex>` and `PROBE replay-digest-model <hex>`, compares with the pin once it holds a digest),
  `digestEqualsTheChainOfCollectedFingerprints` (23 fingerprints; the empty list equals the start fingerprint's
  chain), `digestChangesWithActionSeven`,
  `certifyAgreesWithWitnesses` (fx-small, locked, sf-10, sf-11, sf-12: valid, shortest 4, 1, 4, 1, 4, explored 768,
  40, 1,280, 12, 768), `pipelinePartsCarryMovesCountAndWork` (fx-small: 4 edits, 4, 353).
- `@Suite struct MoireObservatorySolverProbeTests` (agent D; never fails; 4 tests: `replayDigests`,
  `fxSmallAtTheDefaultBudget`, `wideAtTheDefaultBudget`, `worstAtTheDefaultBudget`): prints exactly once each `PROBE
  replay-digest <hex>`, `PROBE replay-digest-action7-r4 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms
  <n>`, `PROBE wide-ms <n>`, `PROBE wide-work <n>` (model 1,345), `PROBE worst-ms <n>`, `PROBE worst-work <n>` (model
  32,761); `static func milliseconds(_ duration: Duration) -> Int64` (whole milliseconds, truncated);
  `static func work(_ result: MoireSolverResult) -> Int` (the work of any result kind, the witness's for `solved` and
  `trivial`); `ContinuousClock` is the only clock of the feature (read here and for the printed duration of
  `worstLevelAttainsTheNodeBound`); a thrown error is printed as `PROBE error <text>`.

Pins: R03-G22-01's suites evaluate 24 pins at 9 `checkPin` call sites, unchanged. This feature adds one pin, the
replay digest, under the RECORD rule (plan §Compile and test plan rows 11 … 13 and 15): pinned 2026-12-26 to
`12dd59bc…` (equal to the model) after `host-core` and `host-core-r2` agreed, compared by `host-core-r3`; the
action-7 digest is a `!=` check against the main digest plus a print; the empty-list digest is compared with the
start fingerprint's chain computed in the test through `FingerprintChain`, plus a print.

## Committed signatures called (read-only, unchanged)

```swift
// VisualCoreSimulation
CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:) throws(ProductSearchError)
    -> CheapestDialOutcome?                                        // CheapestDialSearch.swift:106
CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)   // :68, counterexample 3 test only
ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:) throws(ProductSearchError)
    -> ProductSearchOutcome                     // ProductRefutation.swift:104, counterexample 2 test only
CheapestDialOutcome            // :14; search, best, bestCost, bestChanged, steps: [(index: Int, delta: Int)]?
ProductSearchOutcome           // work, finished, solutionCount, refutation (Equatable)
ProductSearchError             // domain(index:), variables(Int), budget(Int), keepLimit(Int)
ProductRefutation              // domainSizes, entries: deadEnd(prefix:constraint:) / solution(_:)
RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int      // ProductRefutation.swift:211
PuzzleContrast.first(_:from:reason:) -> (move: Rules.Move, reason: Reason)?      // PuzzleContrast.swift:22
PuzzleReplay.digest(from:actions:apply:fingerprint:) -> String                   // PuzzleReplay.swift:24
PuzzleReplay.replayed(_:moves:from:) -> Rules.State?                             // :49
PuzzleValidator.certify(_:rules:) -> PuzzleCertificate                           // tests; PuzzleValidator.swift:26
FairnessBudget(minLength:maxLength:)                                    // tests; PuzzleRules.swift:53
PuzzleLevel(rulesID:start:solution:uniqueness:budget:)                  // tests; PuzzleLevel.swift:35
FingerprintChain                                                                 // tests; FingerprintChain.swift:8
// MoireObservatoryCore (R03-G22-01)
MoireObservatorySky.domainSizes(_:) · setting(_:values:) · firstViolation(_:prefix:) · violates(_:prefix:constraint:)
MoireObservatorySky.physicalJudge(_:_:) · judge(_:_:) · moves(_:_:) · applied(_:_:_:) · layerID(_:layer:)
MoireObservatoryLevel: periods, rotations, offsets, locked, freeLayers, layerCount, startSetting, budget,
                       certifiedImpossible, fingerprint, rotationCount, maxLayers, maxPeriod
MoireObservatoryPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome; setting;
                       edits
MoireObservatoryAction: setRotation(layer: String, value: Int, tick: Int), setOffset(layer: String, value: Int,
                        tick: Int), undo(tick:), redo(tick:), restart(tick:), commit(tick:)
MoireObservatoryPuzzle(level:): start, moves(in:), apply(_:to:), isSolved(_:)
```

## Committed test fixtures called (read-only, unchanged; `CoreTests/MoireObservatoryTestFixtures.swift`)

Frozen call forms, read from the file at `2234da195` (2026-12-26). All are internal to the test target.

```swift
// :38, a free function at file scope; returns nothing; records an Issue (:42) while `pinned` is "RECORD", so it is
// never used for the new replay pin
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation)
enum MoireObservatoryFixtures {                                                      // :48
    static func fxSmall() throws(MoireObservatoryError) -> MoireObservatoryLevel        // :57
    static func cxParity() throws(MoireObservatoryError) -> MoireObservatoryLevel       // :65
    static func cxForbidden() throws(MoireObservatoryError) -> MoireObservatoryLevel    // :72
    static func cxStrays() throws(MoireObservatoryError) -> MoireObservatoryLevel       // :80
    static func pair() throws(MoireObservatoryError) -> MoireObservatoryLevel           // :89
    static func trio() throws(MoireObservatoryError) -> MoireObservatoryLevel           // :97
    static func quad() throws(MoireObservatoryError) -> MoireObservatoryLevel           // :106
    static func locked() throws(MoireObservatoryError) -> MoireObservatoryLevel         // :115
    static func wide() throws(MoireObservatoryError) -> MoireObservatoryLevel           // :124
    static func tight() throws(MoireObservatoryError) -> MoireObservatoryLevel          // :133
    static func all() throws(MoireObservatoryError) -> [MoireObservatoryLevel]          // :140, the ten
    static func variant(_ level: MoireObservatoryLevel, targets: [MoirePoint]? = nil,
                        forbidden: [MoirePoint]? = nil, allowance: Int? = nil,
                        start: MoireSetting? = nil) -> MoireObservatoryLevel?            // :147
}
struct LCG { init(seed: UInt64); mutating func next(_ bound: Int) -> Int }          // :173, :178, :183
enum IndependentSky {                                                               // :189
    static func judgement(_ level: MoireObservatoryLevel, _ setting: MoireSetting, strayFirst: Bool = false,
                          targets: [MoirePoint]? = nil, forbidden: [MoirePoint]? = nil,
                          allowance: Int? = nil) -> String                          // :237
    static func allSettings(_ level: MoireObservatoryLevel) -> [MoireSetting]       // :270
    static func successors(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoireSetting]   // :298
    static func reachable(_ level: MoireObservatoryLevel) -> [MoireSetting: Int]    // :320, from the stored start
    static func shortestCount(_ level: MoireObservatoryLevel, to target: MoireSetting) -> Int   // :338
    static func setting(_ line: String) -> MoireSetting                             // :362
}
```

`IndependentSky.judgement(…)` is the physical judgement text (`solved:k`, `missing:x.y`, `forbidden:x.y` or
`strays:k`, never `impossible`).
