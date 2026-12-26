# Contract: Snowflake Foundry solver and replay (R03-G24-02)

As installed (reconciled 2026-12-26, T-R03G2402-031). Two new Core files in
`Packages/ExperiencesRound03/SnowflakeFoundry/Core` (`SnowflakeFoundrySolver.swift` 246 lines,
`SnowflakeFoundryReplay.swift` 138) and three new test files in `SnowflakeFoundry/CoreTests`
(`SnowflakeFoundrySolverTests.swift` 1,340, `SnowflakeFoundryReplayTests.swift` 921,
`SnowflakeFoundrySolverProbeTests.swift` 128), all five added by the solver commit `485d89b14` and unchanged since.
The first lines below compiled unchanged in the plan-time scratch trial and in the T-002 contract compile (research
§1), and the installed files carry them unchanged: `build` exit 0 with no compile fix (T-019), `documented-decls`
"public declarations: 136; undocumented: 0" (T-021). The line numbers below (`:n`) are the installed files'. Every
public and internal declaration carries `///` documentation with its range, cost and determinism. Imports: `import
VisualCoreMath` and `import VisualCoreSimulation` in both Core files; the three test files import `Foundation`,
`Testing`, `VisualCoreMath`, `VisualCoreSimulation` and `@testable import SnowflakeFoundryCore`. No VisualCore
declaration is added or changed: the solver calls the committed unit-cost
`CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` (`CheapestDialSearch.swift:106`) unchanged
(`vc-unchanged` exit 0, empty stat).

Agents as executed (file headers; the T-003 brief record): B wrote `SnowflakeFoundrySolver.swift`; C wrote
`SnowflakeFoundrySolverTests.swift`; D wrote `SnowflakeFoundryReplay.swift`, `SnowflakeFoundryReplayTests.swift` and
`SnowflakeFoundrySolverProbeTests.swift`; D was not split into D1 … D3, and A, a lift agent, was not used. The lead
installed the five files and wrote the one-line digest pin (`SnowflakeFoundryReplayTests.swift:187`) after the two
agreeing RECORD runs.

## SnowflakeFoundryCore (new public declarations; documented-decls 107 → 136)

```swift
// Core/SnowflakeFoundrySolver.swift (agent B)

public enum SnowflakeFoundrySolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int)        // outside 1 … 100,000,000
    case start(String)      // "board"
    public var reasonCode: String { "r3-g24.solver" }
}

public struct SnowflakeFoundryContrast: Sendable, Equatable {
    public let move: SnowflakeFoundryEdit
    public let reason: SnowflakeFoundryJudgement
    public init(move: SnowflakeFoundryEdit, reason: SnowflakeFoundryJudgement) {
}

public struct SnowflakeFoundryWitness: Sendable, Equatable {
    public let target: SnowflakeFoundryRule
    public let moves: [SnowflakeFoundryEdit]
    public let changedEntries: Int
    public let solutionCount: Int
    public let work: Int
    public let contrast: SnowflakeFoundryContrast?
    public let certificate: ProductRefutation?
    public let contradictsFlag: Bool
    public init(target: SnowflakeFoundryRule, moves: [SnowflakeFoundryEdit], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: SnowflakeFoundryContrast?, certificate: ProductRefutation?,
                contradictsFlag: Bool) {
    public var moveCount: Int { moves.count }
    public var isUnique: Bool { solutionCount == 1 }
}

public enum SnowflakeFoundrySolverResult: Sendable, Equatable {
    case solved(SnowflakeFoundryWitness)
    case trivial(SnowflakeFoundryWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?)
    case undecided(work: Int)
}

public enum SnowflakeFoundrySolver {
    public static let defaultBudget: Int = 2_000          // > the node bound 1,093 (doc states the bound)
    public static let maxBudget: Int = 100_000_000
    public static let certificateLimit: Int = 65_536
    public static func solve(_ level: SnowflakeFoundryLevel, start: SnowflakeFoundryRule? = nil,
                             budget: Int = defaultBudget) throws(SnowflakeFoundrySolverError)
        -> SnowflakeFoundrySolverResult {
}

extension SnowflakeFoundryPuzzle {                         // additive, in SnowflakeFoundrySolver.swift
    public func isBoard(_ state: SnowflakeFoundryRule) -> Bool {
}

// Core/SnowflakeFoundryReplay.swift (agent D)

public enum SnowflakeFoundryReplay {
    public static func digest(_ level: SnowflakeFoundryLevel, actions: [SnowflakeFoundryAction]) -> String {
    public static func actions(for witness: SnowflakeFoundryWitness,
                               in level: SnowflakeFoundryLevel) -> [SnowflakeFoundryAction] {
    public static func verify(_ level: SnowflakeFoundryLevel, witness: SnowflakeFoundryWitness) -> Bool {
    public static func verifyCertificate(_ level: SnowflakeFoundryLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
    public static func pipelineParts(_ witness: SnowflakeFoundryWitness)
        -> (solution: [SnowflakeFoundryEdit], shortest: Int, explored: Int) {
}
```

Installed in `SnowflakeFoundrySolver.swift` at `SnowflakeFoundrySolverError` :21 (`budget` :23, `start` :25,
`reasonCode` :28), `SnowflakeFoundryContrast` :34 (`move` :37, `reason` :39, init :42), `SnowflakeFoundryWitness` :53
(`target` :55, `moves` :57, `changedEntries` :59, `solutionCount` :61, `work` :63, `contrast` :65, `certificate` :67,
`contradictsFlag` :69, init :72, `moveCount` :86, `isUnique` :89), `SnowflakeFoundrySolverResult` :95 (`solved` :97,
`trivial` :99, `unsolvable` :102, `undecided` :105), `SnowflakeFoundrySolver` :111 (`defaultBudget` :114, `maxBudget`
:116, `certificateLimit` :118, `solve` :129) and the extension of `SnowflakeFoundryPuzzle` :230 (`isBoard` :236); in
`SnowflakeFoundryReplay.swift` at `SnowflakeFoundryReplay` :19 (`digest` :27, `actions` :39, `verify` :68,
`verifyCertificate` :96, `pipelineParts` :114). The installed files declare no public member beyond this list.

The first line of each declaration reads exactly as above, line breaks included (`solve`, the witness initializer,
`actions`, `verifyCertificate` and `pipelineParts` break after the shown text; `solve` breaks again before its return
type, because the one-line form would pass 120 characters): `check_public_api.py` keys a declaration by its first
line. The scan gives 31 lines but 29 new normalized lines (`public var reasonCode: String`,
`SnowflakeFoundryLevel.swift:81`, and `public static let maxBudget: Int`, `:180`, already exist in the module), so
107 → 136 (model `api.py`, which re-implements the script's normalization: first line cut at its body, comments and
the default values of `var` and `let` removed; the plan-time scratch compile printed 136; as run, `documented-decls`
"public declarations: 136; undocumented: 0" against `documented-decls-before` 107). The `case` lines and the
extension's opening line are not scanned; the `public func isBoard(_ state: SnowflakeFoundryRule) -> Bool {` line
inside it is, and it is one of the 29.

## Internal declarations (tests reach them through `@testable import`)

```swift
extension SnowflakeFoundrySolver {
    /// solve together with the search sizes and the shared step's raw outcome (nil when the shared step answered nil
    /// or refused). Range, refusals and cost as solve.
    static func searched(_ level: SnowflakeFoundryLevel, start: SnowflakeFoundryRule?, budget: Int)
        throws(SnowflakeFoundrySolverError)
        -> (result: SnowflakeFoundrySolverResult, sizes: [Int], outcome: CheapestDialOutcome?)
    /// The start value of each variable: origin.dials[freeDials[i]], free dials ascending (an index outside the rule,
    /// never on a board, reads 0). Cost O(6 · locked).
    static func startValues(_ level: SnowflakeFoundryLevel, _ origin: SnowflakeFoundryRule) -> [Int]
    /// The edit of variable `index` to `value`: dial freeDials[index]; nil for an index outside 0 ..< F.
    /// Cost O(6 · locked).
    static func move(_ level: SnowflakeFoundryLevel, index: Int, value: Int) -> SnowflakeFoundryEdit?
    /// PuzzleContrast.first over SnowflakeFoundryPuzzle with the physical judgement when it is not solved.
    static func contrast(_ level: SnowflakeFoundryLevel, target: SnowflakeFoundryRule) -> SnowflakeFoundryContrast?
}

extension SnowflakeFoundryReplay {   // members of the enum's body
    static func action(_ move: SnowflakeFoundryEdit, tick: Int) -> SnowflakeFoundryAction?
    private static func applyIgnoringResult(_ play: inout SnowflakeFoundryPlay, _ action: SnowflakeFoundryAction)
    private static func playFingerprint(_ play: SnowflakeFoundryPlay) -> String
}
```

Installed in `SnowflakeFoundrySolver.swift` in an `extension SnowflakeFoundrySolver` :136 at `searched` :141,
`startValues` :196, `move(_:index:value:)` :208 and `contrast` :217; in `SnowflakeFoundryReplay.swift` inside the
enum's body at `action` :122 and the two private helpers `applyIgnoringResult` :129 and `playFingerprint` :135. No
other internal or private declaration in either Core file. No `head += 1`, `prefix.append(0)`, `ProductSearch.run`
or `CheapestSolution(` in either Core file and no `BlockJudgementMemo` in the solver file, comments included
(`no-private-search` exit 0 listing both Core files, `no-judgement-memo` exit 0 listing the solver; T-020).

## Behaviour of the game API

- `solve` (:129 … 133): forwards to `searched(...).result` (`searched` :141 … 191). Budget outside 1 … `maxBudget` →
  `.budget(budget)`; `isBoard(start ?? level.startRule)` false → `.start("board")`; both before any node. Then
  `CheapestDialSearch.run(sizes: SnowflakeFoundryMould.domainSizes(level), start: startValues(level, origin), budget:,
  keepLimit: certificateLimit, violated: { SnowflakeFoundryMould.firstViolation(level, prefix: $0) })`; `.budget` from
  the shared step rethrows as `.budget(budget)`, any other refusal or a nil outcome → `undecided(work: 0)`. Unfinished →
  `undecided(work:)`; no best → `unsolvable(work:certificate:)`; `SnowflakeFoundryMould.rule(level, values: best)` must
  exist, its `physicalJudge` be `.solved` and `steps` non-nil, else `undecided(work:)`; a step whose index lies outside
  0 ..< F or whose `move(level, index:, value: startValues[index] + delta)` is nil → `undecided(work:)`. Witness:
  `changedEntries = bestChanged`, `solutionCount = search.solutionCount`, `work = search.work`, `contrast =
  contrast(level, target:)`, `certificate = search.refutation`, `contradictsFlag = level.certifiedImpossible`;
  `bestCost` 0 → `trivial`, else `solved`. The solver and replay files name neither `ProductSearch.run`,
  `CheapestSolution(`, `head += 1`, `prefix.append(0)` nor (the solver file) `BlockJudgementMemo`, not even in a comment
  (`no-private-search`, `no-judgement-memo`).
- `isBoard` (:236 … 245): `state.dials.count == SnowflakeFoundryLevel.dialCount` (6); every value 0 ..< `dialValues`
  (3); for every locked dial d, `state.dials[d] == level.dials[d]`; a locked d outside 0 ..< 6 or not below
  `level.dials.count` gives false, never a trap (as `MoireObservatorySolver.swift:302 … 305`; analyze A11). Cost O(6 +
  locked). Free dials may hold any value 0 … 2.
- `contrast` (:217 … 226): `PuzzleContrast.first(SnowflakeFoundryPuzzle(level:), from: target, reason: { physicalJudge
  == .solved ? nil : judgement })`; at most 12 judgements; not work. On all 19 solvable model levels it is the first
  listed move (the first free dial set to its lowest other value).
- `digest` (`SnowflakeFoundryReplay.swift:27 … 31`): `PuzzleReplay.digest(from: SnowflakeFoundryPlay(level:),
  actions:, apply: applyIgnoringResult, fingerprint: playFingerprint)`.
- `actions(for:in:)` (:39 … 49, through `action` :122 … 125): edit i → `.set(dial: id, value: v, tick: i + 1)` with `id
  = SnowflakeFoundryMould.dialID(dial)` (`k1` … `k6`), then `.commit(tick: n + 1)`; any nil id gives `[]`. `level` is
  accepted for symmetry with the other games and not read (dial ids need no level).
- `verify` (:68 … 83; doc :51 … 67): true exactly when the target is a board, its `physicalJudge` is `.solved`,
  `moveCount == changedEntries`, `PuzzleReplay.replayed(SnowflakeFoundryPuzzle(level:), moves: witness.moves, from:
  level.startRule)` equals the target, `actions(for:in:)` has `moves.count + 1` entries, and a fresh play accepts every
  one and ends `.solved` with `rule == target`, checked in that order, the first failing step deciding. False for a
  witness past the level budget (the play refuses edit budget + 1 with `budgetExhausted`; cx-short), on a
  `certifiedImpossible` level (the commit ends `impossible`; cx-flag) and for a trivial witness (0 edits: the replay
  comparison, because a level's start never solves). The three tampered fx-small witnesses of
  `tamperedWitnessesDoNotVerify` (each a copy of the fx-small witness with one field changed) are false at these steps:
  a dropped edit (the last edit k6→1 removed and `changedEntries` 3) at the replay comparison, `PuzzleReplay.replayed`
  reaching `112020`, not the target; a target one edit off (target `012021`, the contrast rule) at the physical
  judgement, `missing:1.-3`; a changed count (`changedEntries` 5 with the 4 edits) at `moveCount == changedEntries`. The
  doc comment of `verify` names these steps.
- `verifyCertificate` (:96 … 110): domain sizes first (`.size` naming both size lists before any entry, :99 … 101),
  then `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends and, for solutions,
  `rule(level, values:)` non-nil with `physicalJudge` `.solved`; returns the proven count. Never the solver, `judge`
  or `firstViolation`; `certifiedImpossible` plays no part.
- `pipelineParts` (:114 … 117): `(witness.moves, witness.moveCount, witness.work)`.

## Tests: shared fixture API (agent C, used by agent D)

Internal, in `CoreTests/SnowflakeFoundrySolverTests.swift`. As installed the replay tests call `cxShort()`, `cxFlag()`,
`modelLevels()`, `plainCount(_:)`, `editText(_:)` and `rows()` (the plan's list also named `worst()` and `sf(_:)`; the
replay file reaches those levels only through `modelLevels()`); the probe suite calls only `worst()` (and reads
`SnowflakeFoundryReplayScript` and `SnowflakeFoundryFixtures.fxSmall()`, `locked()` and `wide()`).

```swift
struct SnowflakeFoundryModelRow: Sendable {     // one row of spec §Model predictions and the model's solver table
    let id: String
    let kind: String                            // "solved" or "unsolvable" (from the level's start)
    let edits: [String]                         // "k<n>-><v>", dial order; [] when unsolvable
    let budget: Int                             // the level's edit budget
    let solutions: Int
    let work: Int                               // = three-valued growths = nodes
    let entries: Int                            // certificate entries
    let deadEnds: [Int]                         // per constraint [c0, c1]
    let start: String                           // start rule line
    let startJudgement: String                  // physicalJudge canonical text of the start
    let target: String?                         // rule line, nil when unsolvable
    let contrast: String?                       // "k<n>-><v> <judgement>", nil when unsolvable
    let explored: Int?                          // breadth-first rules discovered up to the target, nil when unsolvable
    let reach: Int                              // 3^F rules over the free dials
    let verifies: Bool                          // SnowflakeFoundryReplay.verify of the witness (false when unsolvable)
    let flagged: Bool
    init?(line: String)                         // nil unless 16 fields and every number parses
}

enum SnowflakeFoundrySolverFixtures {
    typealias Level = SnowflakeFoundryLevel
    typealias E = SnowflakeFoundryError
    typealias F = SnowflakeFoundryFixtures
    typealias Cell = SnowflakeFoundryCell
    static func cxPinned() throws(E) -> Level     // tight's data, dial 5 locked, flagged; fingerprint 95faa7f6…
    static func cxShort() throws(E) -> Level      // fx-small's data, budget 3; 1fad8986…
    static func cxFlag() throws(E) -> Level       // locked's data, flagged; 02cbfc86…
    static func worst() throws(E) -> Level        // mould 1,1,1,1,1,1, seed 1.0, 7 ticks, start 111111; 2457ce1a…
    static func sfID(_ number: Int) -> String     // "r03-g24-sf-<nn>"
    static func make(_ number: Int, mould: [Int], seeds: String, ticks: Int, start: [Int], locked: [Int],
                     budget: Int, flagged: Bool, target: String) throws(E) -> Level   // cells "q.r q.r …" via
                                                                                     // F.cells, sorted row-major
    static func sf(_ n: Int) throws(E) -> Level   // n in 1 … 12; other n: preconditionFailure
    static func modelLevels() throws(E) -> [Level]   // the 26: ten fixed, four data-only, twelve seeded (table order)
    static func plainCount(_ level: Level) -> Int    // F.allRules whose SnowflakeFoundryPlain.judgeText is "solved"
    static func breadthFirst(_ level: Level) -> (length: Int, target: SnowflakeFoundryRule, explored: Int)?
        // PuzzleShortestPath.search over SnowflakeFoundryPuzzle from the start, budget 729, isGoal isSolved;
        // nil when exhausted or refused
    static func wholeTree(_ level: Level) -> Int     // 1 + Σ 3^k, k = 1 … F (1,093 for six free dials)
    static func editText(_ edit: SnowflakeFoundryEdit) -> String   // "k<dial + 1>-><value>"
    static let table: [String]                       // the 26 rows, one ";"-separated line each
    private static let tableText: String             // the 26 lines as one multi-line literal, split into table
    static func rows() -> [SnowflakeFoundryModelRow] // built in a loop
}
```

Installed in `SnowflakeFoundrySolverTests.swift` at `SnowflakeFoundryModelRow` :22 (fields :24 … :54 in the order
above, `init?(line:)` :57) and `SnowflakeFoundrySolverFixtures` :93 (typealiases :94 … :97, `cxPinned` :100,
`cxShort` :108, `cxFlag` :115, `worst` :123, `sfID` :129, `make` :134, `sf` :144, `modelLevels` :195, `plainCount`
:206, `breadthFirst` :215, `wholeTree` :231, `editText` :242, `table` :247, the private `tableText` :250 (a trailing
backslash continues a line; the member the plan's list did not name), `rows` :287). `make` builds the seeds and the
target through `F.columns(F.cells(text).sorted())`.

Line format of `table` (frozen at analyze, A4; installed unchanged at :250 … :284): the 16 fields in the struct's order,
separated by `;`; `id` the full level id; `kind` `solved` or `unsolvable`; `edits` the `editText` values joined by `,`;
`deadEnds` written `c0,c1`; `start` and `target` six-digit rule lines; `startJudgement` the canonical text; `contrast`
`k<n>-><v> <judgement>`; `explored` the breadth-first discovered count; `verifies` and `flagged` `true` or `false`; `-`
for an empty edit list and for a nil `target`, `contrast` or `explored`. `init?(line:)` is nil unless the line has 16
fields and every number parses. The 26 lines are data-model.md §Model rows; fx-small's:

| Format | Example (fx-small) |
|---|---|
| `id;kind;edits;budget;solutions;work;entries;c0,c1;start;startJudgement;target;contrast;explored;reach;verifies;flagged` | `r03-g24-fx-small;solved;k2->1,k3->2,k4->0,k6->1;6;1;25;17;10,6;100220;missing:1.-2;112021;k1->0 missing:1.-3;408;729;true;false` |

Internal, in `CoreTests/SnowflakeFoundryReplayTests.swift` (agent D), used by the replay tests and the probe suite:

```swift
enum SnowflakeFoundryReplayScript {
    static let table: [String]                       // the 22 rows of spec §Model predictions on r03-g24-locked: kind
                                                     // (set, undo, redo, restart, commit), dial id, value, tick,
                                                     // expected ("ok" or the ActionRejected.Reason raw value), cue
                                                     // raw value ("" when accepted), rule line, edits, outcome text
    static let actions: [SnowflakeFoundryAction]     // the 22 actions, built once in a loop from table (= build())
    static func fields(_ row: String) -> [String]    // the ";"-separated fields of a row, empty fields kept
    static func build() -> [SnowflakeFoundryAction]  // the loop; an unparsable number becomes −1
    static func actionSevenV2() -> [SnowflakeFoundryAction]   // actions with row 7's value 0 replaced by 2
}
```

Installed in `SnowflakeFoundryReplayTests.swift` at `SnowflakeFoundryReplayScript` :47 (`table` :52, `actions` :78,
`fields` :81, `build` :90, `actionSevenV2` :110); `build` skips a row that does not have 9 fields.

The replay test file also holds a private `enum ReplayLevels` (:122; one loader per level it reads, each call inside a
do-catch that records an issue), the only place in that file that names `SnowflakeFoundrySolverFixtures` and
`SnowflakeFoundryFixtures` levels: `loaded(_:_:)` :126, `models()` :136 (the 26 of `modelLevels()`), `model(_:)` :146
(one of them by id), `fxSmall()` :152, `locked()` :153, `cxShort()` :154, `cxFlag()` :155 and `fxSmallBudgetFour()`
:159, which builds fx-small's fields with budget 4 (id `r03-g24-fx-small-b4`) through the level initializer, for
replay test 8 (analyze A5); C's fixture API is unchanged.

Suite-internal helpers (internal static members of the suites, not used across files). `SnowflakeFoundrySolverTests`
(:299): typealiases :300 … :311; `struct Case` :314 (level, row, default-budget result); `fingerprints` :327 (the 16
full fingerprints of test 1); `breadthFirstExplored` :347; `impossibleRows` :355; `model()` :364; `cases()` :384;
`solve` :391; `refusal` :401; `searched` :411; `witness` :422; `work` :430; `certificate` :440; `deadEnds` :449;
`texts` :458; `contrastText` :465; `rule` :471; `values` :478; `find` :485; `fields` :492; `distance` :497; `replays`
:504. `SnowflakeFoundryReplayTests` (:169): typealiases :170 … :181; `pinnedReplayDigest` :187; `modelReplayDigest`
:190; `modelWitnessDigest` :193 (`425de14c…`); `modelActionSevenDigest` :196 (`00b2a043…`); `modelEmptyDigest` :199
(`3b2e75fd…`); `refusedActions` :202 (rows 1, 2, 3, 4, 5, 6, 8, 13, 22); `outcome` :208; `witness` :228; `refusal`
:233; `proven` :243; `rebuilt` :253; `rule` :260; `texts` :267; `deadEndSplit` :274; `differingEntries` :283;
`holdsDigest` :292; `isPlaceholderWord` :299; `kind` :308; `played` :316; `playWithContrast` :325; `fingerprints`
:341; `rows` :352. The three model digests other than the main one are printed beside the computed value, never
asserted; every log of the target printed each equal to its model (`replay witness-digest`, `replay empty-digest`,
`replay action7-v2-digest`, five logs).

Suites (names fixed; 28 + 16 + 4 = 48 new tests; with R03-G24-01's 71 in 5, "Test run with 119 tests in 8 suites
passed" as logged in `host-core`, `host-core-r2`, `host-core-r3`, `core-27` and `core-26`; `probe` alone "4 tests in
1 suite"; the numbers below are the contract's order, `(:n)` the installed `@Test` line):

- `@Suite struct SnowflakeFoundrySolverTests` (:299; agent C; 28 tests):
  1. `dataOnlyFixturesMatchTheModel` (:515): the four data-only fingerprints and the twelve seeded ones (full 64-hex
     values from the model output).
  2. `modelTableHoldsOnEveryLevel` (:544): the 26 rows (verdict, edits, solutions, work, entries, dead ends per
     constraint, start judgement, target, contrast).
  3. `seededLevelsSplitThreeThreeSix` (:595): unsolvable sf-02, -07, -09; unique sf-10, -11, -12; several the other six.
  4. `solutionCountEqualsThePlainCount` (:623): 26 levels, 628 solving rules in all (SC-R03G2402-002).
  5. `editCountEqualsTheBreadthFirstDistance` (:643): on the 19 solvable levels `breadthFirst` gives the same length and
     the same target; discovered up to the target fx-small 408, solo 114, locked 11, plain 114, thaw 115, wide 496,
     tight 12, cx-short 408, cx-flag 11, worst 2, sf-01 2, -03 3, -04 35, -05 3, -06 3, -08 3, -10 68, -11 10, -12 7
     (clarify Q14; SC-R03G2402-001).
  6. `everyRuleIsReachable` (:1063; cannot-fire 2): a walk with no goal ends `exhausted(3^F)` on each of the 26; 10,620
     rules.
  7. `witnessesEditFreeDialsOnceAndReplay` (:663; cannot-fire 8): edits in ascending dial order, each a free dial once,
     `PuzzleReplay.replayed` from the start reaches the target (FR-R03G2402-004).
  8. `fxSmallIsSolvedInFourEdits` (:692): User Story 1 scenario 1.
  9. `tightKeepsTheNearerOfTwoSolutions` (:719): `110220` by k6→0 although `111220` solves, 2 solutions, work 37.
  10. `trivialStartsKeepTheWholeSearch` (:751): locked from `100102` (trivial, 0 edits, work 13, contrast k3→1
      `excess:0.3`); locked from `100202` solved by k4→1 (work 13).
  11. `honestImpossibleLevelsAreUnsolvable` (:1091): cx-symmetry work 10, 7 entries (2, 5); cx-reach work 1, 1 entry
      (the root, constraint 0); cx-twins work 25, 17 entries (8, 9); sf-02 work 4, 3 entries; sf-07 work 4, 3 entries;
      sf-09 work 7, 5 entries.
  12. `counterexampleOneTwinsNeedACertificate` (:1124): cx-twins `unsolvable(work: 25)` while the plain count visits all
      729 rules to say 0.
  13. `counterexampleTwoWitnessFitsTheSearchNotTheLevel` (:1145): cx-short `solved` with fx-small's 4 edits, work 25; at
      search budget 24 `undecided(work: 24)`, at 25 `solved` (the play side is replay test 8).
  14. `counterexampleThreeALockedDialIsNoVariable` (:1172): tight (no lock) solved by k6→0, work 37, 2 solutions;
      cx-pinned `unsolvable(work: 19)`, 13 entries (8, 5) over 243 rules; start `110220` refused `.start("board")` on
      cx-pinned while `physicalJudge` of it is `.solved`; the play refuses k6→0 with `lockedDial`.
  15. `counterexampleFlagIsContradicted` (:1212): cx-flag solved in 2 edits, `contradictsFlag` true; a search written in
      the test that judges full vectors with `judge` (the shared overload with that closure) finds 0 solutions.
  16. `budgetBoundaries` (:786): 51 boundaries (W − 1 `undecided(work: W − 1)` and W equal to the default result on 25
      levels; W = 1 on cx-reach), SC-R03G2402-003.
  17. `defaultBudgetDecidesEveryLevel` (:815; cannot-fire 4): `defaultBudget` 2,000, `maxBudget` 100,000,000 (not the
      level's 40), `certificateLimit` 65,536; the bound 1,093 computed in a loop from `dialCount` and `dialValues`;
      fx-small without a budget equals 2,000 (work 25); worst 898.
  18. `refusalsCarryTheSolverReason` (:861): the 9 refused requests of spec §Model predictions (budget 0, 100,000,001,
      budget 0 with 5 dials → `.budget`; 5 dials, 7 dials, value 3, value −1 on fx-small, `001202` and `111202` on
      locked → `.start("board")`), each with reason code `r3-g24.solver`; the 3 accepted (locked from `100202` solved in
      1 edit, budget 1 `undecided(work: 1)`, budget 100,000,000 solved with work 25).
  19. `boardRuleAcceptsBoardsAndRefusesTheRest` (:908): every start and target; all 729 rules of fx-small; `100202` on
      locked; the 6 non-board starts refused.
  20. `workNeverExceedsTheNodeBound` (:939): sizes = `domainSizes` (1 … 6 entries of 3); work = 1 + 3 · L (L the live
      proper prefixes, counted in the test with `firstViolation`) ≤ `wholeTree` ≤ 1,093 on the 26.
  21. `fullVectorJudgementAgreesWithThePhysicalJudge` (:968): 10,620 full vectors: `firstViolation` nil exactly when
      `physicalJudge` is `.solved`, constraint 0 for `missing`, 1 for `excess`, and `SnowflakeFoundryPlain.judgeText`
      equal to the canonical text (cannot-fire 6, with test 27).
  22. `prefixJudgementIsSoundOnEveryProperPrefix` (:994): 5,297 proper prefixes; every refuted one has no solving
      completion (by the plain list), 0 disagreements (User Story 2 scenario 3).
  23. `sharedSearchNeverRefusesBeyondTheBudget` (:1025; cannot-fire 1).
  24. `certificatesAreAlwaysKept` (:1262; cannot-fire 3).
  25. `certificateEntriesStayInsideTheDomains` (:1279; cannot-fire 10).
  26. `levelStartsAreNeverTrivial` (:1040; cannot-fire 5).
  27. `everyTargetIsSolvedPhysically` (:1048; cannot-fire 6): 19 solvable levels.
  28. `everyContrastEqualsItsRow` (:1307): 19 contrasts, each the first listed move.
- `@Suite struct SnowflakeFoundryReplayTests` (:169; agent D; 16 tests): `static let pinnedReplayDigest: String =
  "b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106"` (:187; one line; drafted as "RECORD" and
  written in by the lead after `host-core` and `host-core-r2` printed it identically) and `static let
  modelReplayDigest: String = "b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106"` (:190; printed,
  never asserted):
  1. `certificatesProveTheModelAndPlainCounts` (:361): the 26 (7 prove 0; worst proves 486 with 599 entries).
  2. `tamperedFxSmallCertificatesAreRefused` (:399): entry 5 removed `gap(entry: 5)`; solution 9 as a dead end of
     constraint 0 `notViolated(entry: 9)`; entry 0 as a solution `size("setting")`; entry 0 as constraint 1
     `notViolated(entry: 0)`; the last entry dropped `incomplete`; no entry `incomplete`; entry 8 as a solution
     `notSolved(entry: 8)`; domain sizes `[3, 3, 3, 3, 3]` `.size` before any entry.
  3. `contrastCommitGivesTheContrastReason` (:487; cannot-fire 7): on each of the 19 contrasts the reason equals
     `physicalJudge` of the contrast rule and is neither `solved` nor `impossible`; on the 12 eligible levels (witness +
     1 within the budget, not flagged: fx-small, solo, locked, plain, thaw, wide, worst, sf-05, sf-06, sf-08, sf-10,
     sf-12; the set computed in a loop and its count asserted 12) the commit after witness and contrast reports
     `failedCommit:` + the contrast's reason.
  4. `lockedContrastCommit` (:529): `failedCommit:excess:0.3` (User Story 4 scenario 2).
  5. `witnessActionsAreEditsThenCommit` (:550): locked: 3 actions, all accepted, `solved`; the digest equals the chain
     of its 4 collected fingerprints; model `425de14c…` printed.
  6. `everyWitnessListsItsActionsAndVerifies` (:574; cannot-fire 9): n + 1 actions per witness; 19 witnesses, 17 verify
     (all but cx-short and cx-flag).
  7. `tamperedWitnessesDoNotVerify` (:611): the three fx-small copies of §Behaviour `verify`, each precondition
     asserted.
  8. `witnessBeyondTheBudgetDoesNotVerify` (:647): cx-short plays ok, ok, ok, `budgetExhausted`, ok and ends
     `failedCommit:missing:0.2`; `verify` false; `ReplayLevels.fxSmallBudgetFour()` verifies.
  9. `flaggedLevelDoesNotVerify` (:678): cx-flag's play ends `impossible` while `PuzzleReplay.replayed` reaches the
     target.
  10. `trivialWitnessDoesNotVerify` (:697): locked's trivial witness from `100102` is false at the replay step.
  11. `actionListIsAsStated` (:718): the 22 rows, all 9 refusal reasons with their cues (`shakeDial` for unknownDial and
      valueOutOfRange, `lockDial` for lockedDial, `flashBudget` for budgetExhausted, `none` otherwise).
  12. `replayDigestIsPinned` (:786): the non-failing pin helper: prints `RECORD replay-digest <hex>` and `RECORD
      replay-digest-model <hex>` on every run, before and after the pin (analyze A3), asserts 64 lowercase hex
      characters, compares with the pin whenever it holds a digest (`holdsDigest` :292), and otherwise asserts the
      pin is the placeholder word, capital letters only (`isPlaceholderWord` :299), so a partial digest fails; its
      doc comment (:781 … 785) states the rule, not the pin's state.
  13. `digestEqualsTheChainOfCollectedFingerprints` (:805): 23 fingerprints; refusals repeat the previous one; the empty
      list equals the start fingerprint's chain (model `3b2e75fd…`).
  14. `digestChangesWithActionSeven` (:845): `actionSevenV2()` digest differs (model `00b2a043…`, printed).
  15. `certifyAgreesWithWitnesses` (:864): `PuzzleValidator.certify` (uniqueness `.goal`, `FairnessBudget(minLength: 1,
      maxLength: level.budget)`) on fx-small, solo, locked, thaw, wide, sf-10, sf-11, sf-12: valid, shortest 4, 3, 2,
      3, 5, 2, 2, 2, one solved state, explored 729, 665, 65, 665, 729, 233, 33, 9.
  16. `pipelinePartsCarryMovesCountAndWork` (:900): every witness: (moves, moveCount, work).
- `@Suite struct SnowflakeFoundrySolverProbeTests` (:25; agent D; never fails; 4 tests: `replayDigests` :45,
  `fxSmallAtTheDefaultBudget` :64, `wideAtTheDefaultBudget` :85, `worstAtTheDefaultBudget` :108): the sole owner of the
  eight `PROBE` lines, each printed exactly once per run: `PROBE replay-digest <hex>`, `PROBE replay-digest-action7-v2
  <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE wide-ms <n>`, `PROBE wide-work <n>` (model
  79), `PROBE worst-ms <n>`, `PROBE worst-work <n>` (model 898); `static func milliseconds(_ duration: Duration) ->
  Int64` (:28; whole milliseconds, truncated); `static func work(_ result: SnowflakeFoundrySolverResult) -> Int` (:35;
  the work of any result kind, the witness's for `solved` and `trivial`); `ContinuousClock` is the only clock of the
  feature; a thrown error is printed as `PROBE error <text>`. No other suite prints a line starting `PROBE `. As logged,
  every run of the target and the `probe` run printed the eight lines once each, `wide-work 79` and `worst-work 898`
  (research §Tuning has the times).

Pins: R03-G24-01's suites evaluate 28 pins, unchanged. This feature adds one pin, the replay digest, under the RECORD
rule (plan §Compile and test plan rows 11 … 13 and 25), held since the solver commit (`b014f566…`, equal to the model's;
`pin-set` runs at the close); the action-7 digest is a `!=` check against the main digest plus a print; the empty-list
digest is compared with the start fingerprint's chain computed in the test through `FingerprintChain`, plus a print.

## Committed signatures called (read-only, unchanged)

```swift
// VisualCoreSimulation
CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:) throws(ProductSearchError)
    -> CheapestDialOutcome?                                        // CheapestDialSearch.swift:106
CheapestDialOutcome      // :14; search, best, bestCost, bestChanged, steps: [(index: Int, delta: Int)]? (not Equatable)
ProductSearchOutcome           // work, finished, solutionCount, refutation (Equatable)  ProductRefutation.swift:67
ProductSearchError             // domain(index:), variables(Int), budget(Int), keepLimit(Int)  :44
ProductRefutation(domainSizes:entries:)  // :21; entries RefutationEntry.deadEnd(prefix:constraint:) / solution(_:)
RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int      // ProductRefutation.swift:211
RefutationError                // size(String), gap(entry:), overlap(entry:), incomplete, notViolated(entry:),
                               // notSolved(entry:)  :166
PuzzleContrast.first(_:from:reason:) -> (move: Rules.Move, reason: Reason)?      // PuzzleContrast.swift:22
PuzzleReplay.digest(from:actions:apply:fingerprint:) -> String                   // PuzzleReplay.swift:24
PuzzleReplay.replayed(_:moves:from:) -> Rules.State?                             // :49
PuzzleShortestPath.search(_:from:budget:isGoal:) throws(ShortestPathError)
    -> ShortestPathOutcome<Rules>          // tests; PuzzleShortestPath.swift:63; found / exhausted / unfinished :27
PuzzleValidator.certify(_:rules:) -> PuzzleCertificate                           // tests; PuzzleValidator.swift:26
FairnessBudget(minLength:maxLength:maxBranching:nodeBudget:) throws(PuzzleError) // tests; PuzzleRules.swift:53
PuzzleLevel(rulesID:start:solution:uniqueness:budget:seed:) throws(PuzzleError)  // tests; PuzzleLevel.swift:35
FingerprintChain() · append(_:) · digest                                         // tests; FingerprintChain.swift:8
// SnowflakeFoundryCore (R03-G24-01)
SnowflakeFoundryMould.domainSizes(_:) · rule(_:values:) · firstViolation(_:prefix:) · violates(_:prefix:constraint:)
SnowflakeFoundryMould.physicalJudge(_:_:) · judge(_:_:) · moves(_:_:) · applied(_:_:_:) · dialID(_:) · dial(id:)
SnowflakeFoundryLevel: dials, locked, freeDials, startRule, budget, certifiedImpossible, fingerprint, dialCount,
                       dialValues, mould, seedQ, seedR, ticks, targetQ, targetR; init(version:id:mould:seedQ:seedR:
                       ticks:dials:locked:targetQ:targetR:budget:certifiedImpossible:) throws(SnowflakeFoundryError)
SnowflakeFoundryRule(dials:) · line;  SnowflakeFoundryEdit(dial:value:);  SnowflakeFoundryJudgement (Hashable):
                       solved, missing(cell), excess(cell), impossible; canonicalText
SnowflakeFoundryPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome; rule;
                       edits; Outcome.canonicalText
SnowflakeFoundryAction: set(dial: String, value: Int, tick: Int), undo(tick:), redo(tick:), restart(tick:),
                        commit(tick:)
ActionRejected: reason (Reason, 9 cases), cue (Cue: shakeDial, lockDial, flashBudget, none)
SnowflakeFoundryPuzzle(level:): rulesID, start, moves(in:), apply(_:to:), isSolved(_:)
```

## Committed test fixtures called (read-only, unchanged; `CoreTests/SnowflakeFoundryTestFixtures.swift`)

Frozen call forms, read from the file at `42c42e4b7` (2026-12-26). All are internal to the test target.

```swift
// :30, a free function at file scope; returns nothing; records an Issue (:34) while `pinned` is "RECORD", so it is
// never used for the new replay pin
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation)
enum SnowflakeFoundryFixtures {                                                        // :40
    static let fixtureMould: [Int]                                                     // :46, [2, 3, 3, 2, 3, 3]
    static func columns(_ cells: [Cell]) -> (q: [Int], r: [Int])                       // :49
    static func cells(_ text: String) -> [Cell]                                        // :60, "q.r q.r …"
    static func fxSmall() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel       // :86
    static func cxSymmetry() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel    // :95
    static func cxReach() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel       // :102
    static func cxTwins() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel       // :110
    static func solo() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel         // :120
    static func locked() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel        // :128
    static func plain() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel         // :135
    static func thaw() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel          // :142
    static func wide() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel          // :149
    static func tight() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel         // :156
    static func all() throws(SnowflakeFoundryError) -> [SnowflakeFoundryLevel]         // :162, the ten
    static func variant(_ level: Level, target: [Cell], start: [Int],
                        ticks: Int? = nil) throws(E) -> Level                          // :169, id + "-v", flag false
    static func allRules(_ level: Level) -> [SnowflakeFoundryRule]                     // :179, 3^F, by line
}
struct SnowflakeFoundryLCG { init(seed: UInt64 = 1); mutating func next(below bound: Int) -> Int }  // :205, :210, :215
enum SnowflakeFoundryPlain {                                                           // :224
    static func cells(_ level: SnowflakeFoundryLevel) -> [Cell]                        // :261
    static func frames(_ level: SnowflakeFoundryLevel, _ dials: [Int]) -> [[Cell]]     // :305
    static func finalIce(mould: [Int], seeds: [Cell], ticks: Int, dials: [Int]) -> [Cell]   // :300
    static func judgeText(_ level: SnowflakeFoundryLevel, _ dials: [Int]) -> String    // :311, physical, flag ignored
}
```

`SnowflakeFoundryPlain.judgeText(…)` is the physical judgement text (`solved`, `missing:q.r` or `excess:q.r`, never
`impossible`), written without `HalfSpace`, `RingTurns` or `SnowflakeFoundryMould`.
