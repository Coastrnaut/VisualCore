# Contract: Geode Locksmith solver and replay (R03-G25-02)

Every declaration below is a proposal until installed. The two Core files were compiled at plan time in a scratch copy
outside the repository with every public and internal declaration of this contract and full bodies (research §1:
"Build complete!", the committed 70 tests green with the files compiled in, "public declarations: 131; undocumented:
0", every model row of the 26 levels reproduced; scratch, not evidence). Agent letters: B the solver, C the solver
tests and fixtures, D the replay, its tests and the probe (A, a lift agent, is not used). Every public and internal
declaration carries `///` documentation with its range, cost and determinism (the installed text may be longer than
the summaries below; the first lines may not change). No VisualCore declaration is added or changed: the solver calls
the committed rings-and-lines `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`
(`CheapestDialSearch.swift:68`) unchanged.

## GeodeLocksmithCore (new public declarations; documented-decls 102 → 131)

```swift
// Core/GeodeLocksmithSolver.swift (agent B)

/// A refused solve request; nothing was computed. Cost: O(1). Deterministic.
public enum GeodeLocksmithSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``GeodeLocksmithSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start state is refused: "board" when it is not a board of the level.
    case start(String)
    /// The stable reason code of every solver refusal: "r3-g25.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g25.solver" }
}

/// One puzzle edit from a witness target after which the lock no longer opens, and the judgement it earns.
public struct GeodeLocksmithContrast: Sendable, Equatable {
    /// The edit from the target (one of ``GeodeLocksmithPuzzle/moves(in:)``).
    public let move: GeodeLocksmithEdit
    /// ``GeodeLocksmithGeode/physicalJudge(_:_:)`` of the edited state: `missing` or `excess`.
    public let reason: GeodeLocksmithJudgement
    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: GeodeLocksmithEdit, reason: GeodeLocksmithJudgement) {
}

/// The proof that a state opens the lock, reached from a start in the fewest edits.
public struct GeodeLocksmithWitness: Sendable, Equatable {
    /// The solving state nearest the start in edits (ties: fewer changed entries, then the first in odometer order).
    public let target: GeodeLocksmithState
    /// The ±1 edits from the start to the target: the normal's, then the offset's, then each free ring inside out.
    public let moves: [GeodeLocksmithEdit]
    /// The search variables in which the target differs from the start, 0 … 5.
    public let changedEntries: Int
    /// The solving states over the free coordinates, 1 … 9,072.
    public let solutionCount: Int
    /// The visited search nodes, 1 … the budget (at most 10,885 for a valid level).
    public let work: Int
    /// The first edit from the target whose state does not solve, with its judgement; nil when none.
    public let contrast: GeodeLocksmithContrast?
    /// The refutation certificate of the whole space; nil past ``GeodeLocksmithSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it.
    public let contradictsFlag: Bool
    /// A witness of the given values (not checked; tests build tampered copies). Exact; cost O(moves).
    public init(target: GeodeLocksmithState, moves: [GeodeLocksmithEdit], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: GeodeLocksmithContrast?, certificate: ProductRefutation?,
                contradictsFlag: Bool) {
    /// The number of edits, 0 … 18 (the ring-and-line distance from the start). Cost: O(1).
    public var moveCount: Int { moves.count }
    /// True when exactly one state of the free coordinates solves (`solutionCount` == 1). Cost: O(1).
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic; cost O(1) per stored member.
public enum GeodeLocksmithSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving state nearest in edits.
    case solved(GeodeLocksmithWitness)
    /// The start already solves (only from a start other than the level's); the witness has no edits.
    case trivial(GeodeLocksmithWitness)
    /// No state solves; `work` is the visited node count and `certificate` the refutation.
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the budget ran out first, or a never-expected failure (cannot-fire rows 1 and 6).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Geode Locksmith levels. Every member is a pure function of its arguments.
public enum GeodeLocksmithSolver {
    /// The default work budget: 20,000 visited search nodes (bound 10,885 for three free rings; clarify Q15).
    public static let defaultBudget: Int = 20_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries kept: 65,536 (a valid level needs at most 9,072).
    public static let certificateLimit: Int = 65_536
    /// Solves `level` from `start` (default: the level's `startState`) within `budget` visited search nodes.
    /// - Throws: ``GeodeLocksmithSolverError/budget(_:)`` then ``GeodeLocksmithSolverError/start(_:)``, before any
    ///   node. - Complexity: at most 10,885 nodes for a valid level, each one `firstViolation` (at most 36 · 36
    ///   cell tests), plus at most 10 judgements for the contrast. Deterministic on every platform.
    public static func solve(_ level: GeodeLocksmithLevel, start: GeodeLocksmithState? = nil,
                             budget: Int = defaultBudget) throws(GeodeLocksmithSolverError)
        -> GeodeLocksmithSolverResult {
}

extension GeodeLocksmithPuzzle {                         // additive, in GeodeLocksmithSolver.swift
    /// Whether `state` is a board of this level: R turns 0 … 5, every locked ring at its stored turn, a normal
    /// 0 … 5 and an offset −R … R. Cost O(R + locked); never traps.
    public func isBoard(_ state: GeodeLocksmithState) -> Bool {
}

// Core/GeodeLocksmithReplay.swift (agent D)

/// Replay digests, witness actions and the public witness and certificate checks of Geode Locksmith.
public enum GeodeLocksmithReplay {
    /// The shared ``PuzzleReplay`` digest of the play's fingerprint before the first action and after each action
    /// (`actions.count + 1` fingerprints; refusals chain the unchanged fingerprint). 64 lowercase hex digits.
    public static func digest(_ level: GeodeLocksmithLevel, actions: [GeodeLocksmithAction]) -> String {
    /// The play actions of `witness`: edit i on tick i + 1 (ring ids `g<k>`), then the commit on tick n + 1; empty
    /// when a ring edit names no ring of `level`.
    public static func actions(for witness: GeodeLocksmithWitness,
                               in level: GeodeLocksmithLevel) -> [GeodeLocksmithAction] {
    /// Whether `witness` solves `level` under the public rules from the level's start state (§Behaviour, six steps,
    /// the first failing one deciding). Never calls the solver.
    public static func verify(_ level: GeodeLocksmithLevel, witness: GeodeLocksmithWitness) -> Bool {
    /// Re-verifies `certificate` from the level alone and returns the proven solution count.
    /// - Throws: the first ``RefutationError`` (`size` before any entry, then `gap`, `overlap`, `incomplete`,
    ///   `notViolated`, `notSolved`).
    public static func verifyCertificate(_ level: GeodeLocksmithLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
    /// The parts R03-F07's shared pipeline takes from a witness: its edits, their count and its work.
    public static func pipelineParts(_ witness: GeodeLocksmithWitness)
        -> (solution: [GeodeLocksmithEdit], shortest: Int, explored: Int) {
}
```

The first line of each declaration must read exactly as above, line breaks included (`solve`, the witness
initializer, `actions`, `verifyCertificate` and `pipelineParts` break after the shown text; `solve` breaks again before
its return type, because the one-line form would pass 120 characters): `check_public_api.py` keys a declaration by its
first line. The scan gives 31 lines but 29 new normalized lines (`public var reasonCode: String`,
`GeodeLocksmithLevel.swift:85`, and `public static let maxBudget: Int`, `:180`, already exist in the module), so
102 → 131 (model `api.py`, which re-implements the script's normalization: first line cut at its body, comments and
the default values of `var` and `let` removed; the plan-time scratch compile printed 131). The `case` lines and the
extension's opening line are not scanned; the `public func isBoard(_ state: GeodeLocksmithState) -> Bool {` line
inside it is, and it is one of the 29.

## Internal declarations (tests reach them through `@testable import`)

```swift
extension GeodeLocksmithSolver {
    /// solve together with the search sizes and the shared step's raw outcome (nil when the shared step answered nil
    /// or refused). Range, refusals and cost as solve.
    static func searched(_ level: GeodeLocksmithLevel, start: GeodeLocksmithState?, budget: Int)
        throws(GeodeLocksmithSolverError)
        -> (result: GeodeLocksmithSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)
    /// The search vector of `state`: [normal, offset + R, then the turn of each free ring inside out] (a turn missing
    /// from a short state reads 0; never on a board). Cost O(R · locked).
    static func startValues(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [Int]
    /// Per variable, whether it wraps: true for the normal and every free ring, false for the offset line.
    static func wraps(_ level: GeodeLocksmithLevel) -> [Bool]
    /// The puzzle edit of a shared step on variable `index` by `step`: 0 the normal, 1 the offset, 2 + i free ring i;
    /// nil for an index outside the variables or a step other than ±1. Cost O(R · locked).
    static func move(_ level: GeodeLocksmithLevel, index: Int, step: Int) -> GeodeLocksmithEdit?
    /// The edit count from `from` to `to`: the shared ring-and-line cost rows of from's vector summed at to's vector;
    /// nil unless both are boards. Equals the breadth-first distance. Cost O(R + Σ sizes).
    static func editDistance(_ level: GeodeLocksmithLevel, from: GeodeLocksmithState,
                             to: GeodeLocksmithState) -> Int?
    /// PuzzleContrast.first over GeodeLocksmithPuzzle with the physical judgement when it is not solved.
    static func contrast(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState) -> GeodeLocksmithContrast?
}

extension GeodeLocksmithReplay {   // members of the enum's body
    static func action(_ move: GeodeLocksmithEdit, in level: GeodeLocksmithLevel, tick: Int) -> GeodeLocksmithAction?
    private static func applyIgnoringResult(_ play: inout GeodeLocksmithPlay, _ action: GeodeLocksmithAction)
    private static func playFingerprint(_ play: GeodeLocksmithPlay) -> String
}
```

## Behaviour of the game API

- `solve`: forwards to `searched(...).result`. Budget outside 1 … `maxBudget` → `.budget(budget)`; `isBoard(start ??
  level.startState)` false → `.start("board")`; both before any node. Then `CheapestDialSearch.run(sizes:
  GeodeLocksmithGeode.domainSizes(level), start: startValues(level, origin), wraps: wraps(level), budget:, keepLimit:
  certificateLimit, violated: { GeodeLocksmithGeode.firstViolation(level, prefix: $0) })`; `.budget` from the shared
  step rethrows as `.budget(budget)`, any other refusal or a nil outcome → `undecided(work: 0)`. Unfinished →
  `undecided(work:)`; no best → `unsolvable(work:certificate:)`; `GeodeLocksmithGeode.state(level, values: best)`
  must exist, its `physicalJudge` be `.solved` and `steps` non-nil, else `undecided(work:)`; a step whose
  `move(level, index:, step:)` is nil → `undecided(work:)`. Witness: `changedEntries = bestChanged`, `solutionCount =
  search.solutionCount`, `work = search.work`, `contrast = contrast(level, target:)`, `certificate =
  search.refutation`, `contradictsFlag = level.certifiedImpossible`; `bestCost` 0 → `trivial`, else `solved`. The
  solver and replay files name neither `ProductSearch.run`, `CheapestSolution(`, `head += 1`, `prefix.append(0)` nor
  (the solver file) `BlockJudgementMemo`, not even in a comment (`no-private-search`, `no-judgement-memo`).
- `isBoard`: `state.turns.count == level.rings` (and `level.turns.count == level.rings`, true for a checked level);
  every turn 0 ..< `turnCount` (6); a normal 0 ..< `normalCount` (6); an offset −R … R; for every locked ring r,
  0 ≤ r < R and `state.turns[r] == level.turns[r]`: a locked index outside 0 ..< R gives false, never a trap
  (analyze A3; a loaded level never holds one, `GeodeLocksmithLevel.swift:428 … 430`; the geode's `violations` skips
  such a ring, `GeodeLocksmithGeode.swift:413`, but the board check fails closed). Cost O(R + locked). Free rings may
  hold any turn.
- `contrast`: `PuzzleContrast.first(GeodeLocksmithPuzzle(level:), from: target, reason: { physicalJudge == .solved ?
  nil : judgement })`; at most 10 judgements; not work. On all 18 solvable model levels it is the first listed move.
- `digest`: `PuzzleReplay.digest(from: GeodeLocksmithPlay(level:), actions:, apply: applyIgnoringResult, fingerprint:
  playFingerprint)`.
- `actions(for:in:)`: edit i → `.turnCut(step:tick: i + 1)`, `.shiftCut(step:tick: i + 1)` or `.turnRing(ring: id,
  step:, tick: i + 1)` with `id = GeodeLocksmithGeode.ringID(ring, rings: level.rings)`, then `.commit(tick: n + 1)`;
  any nil id gives `[]`. fx-small: turnCut(+1, t1), turnRing(g1, −1, t2), turnRing(g2, +1, t3), turnRing(g2, +1, t4),
  commit(t5).
- `verify`: true exactly when (1) the target is a board, (2) its `physicalJudge` is `.solved`, (3) `moveCount` equals
  `GeodeLocksmithSolver.editDistance(level, from: level.startState, to: target)`, (4)
  `PuzzleReplay.replayed(GeodeLocksmithPuzzle(level:), moves: witness.moves, from: level.startState)` equals the
  target, (5) `actions(for:in:)` has `moves.count + 1` entries, and (6) a fresh play accepts every one and ends
  `.solved` with `state == target`, checked in that order, the first failing step deciding. False for a witness past
  the level budget (the play refuses edit budget + 1 with `budgetExhausted`; cx-short, step 6), on a
  `certifiedImpossible` level (the commit ends `impossible`; cx-flag, step 6) and for a trivial witness (0 edits
  against a distance of at least 1 from the level's start, which never solves; step 3). The three tampered fx-small
  witnesses of `tamperedWitnessesDoNotVerify` (each a copy of the fx-small witness with one field changed) are false at
  these steps: the last edit (g2+) dropped, at step 3 (3 edits against distance 4; `PuzzleReplay.replayed` reaches
  `42/2/1`); the target one edit off (`53/2/1`, the contrast state), at step 2, `missing:-1.1`; the first edit swapped
  to cut− (4 edits, distance 4 kept), at step 4, `PuzzleReplay.replayed` reaching `43/0/1`. The doc comment of
  `verify` names these steps.
- `verifyCertificate`: domain sizes first (`.size` naming both size lists before any entry), then
  `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` (false for a prefix longer than the
  variables) for dead ends and, for solutions, `state(level, values:)` non-nil with `firstViolation` nil; returns the
  proven count. Never the solver or `judge`; `certifiedImpossible` plays no part.
- `pipelineParts`: `(witness.moves, witness.moveCount, witness.work)`.

## Tests: shared fixture API (agent C, used by agent D)

Internal, in `CoreTests/GeodeLocksmithSolverTests.swift`. The replay tests call `cxShort()`, `cxFlag()`, `sd(_:)`
and `modelLevels()` (through their `ReplayLevels`, analyze A10), `plainCount(_:)`, `editText(_:)` and `rows()`; the
probe suite calls only `worst()` (and reads `GeodeLocksmithReplayScript` and `GeodeLocksmithFixtures.fxSmall()`,
`locked()` and `deep()`).

```swift
struct GeodeLocksmithModelRow: Sendable {      // one row of spec §Model predictions and the model's solver table
    let id: String
    let kind: String                            // "solved" or "unsolvable" (from the level's start)
    let edits: [String]                         // "cut±", "shift±", "g<k>±" in the shared steps' order; [] unsolvable
    let budget: Int                             // the level's edit budget
    let changed: Int                            // changed entries (0 when unsolvable)
    let solutions: Int
    let work: Int                               // = nodes
    let entries: Int                            // certificate entries
    let deadEnds: [Int]                         // per constraint [c0, c1]
    let start: String                           // start state line
    let startJudgement: String                  // physicalJudge canonical text of the start
    let target: String?                         // state line, nil when unsolvable
    let contrast: String?                       // "<edit> <judgement>", nil when unsolvable
    let explored: Int?                          // breadth-first states discovered up to the target, nil when unsolvable
    let reach: Int                              // 6 · (2R + 1) · 6^free states over the free coordinates
    let verifies: Bool                          // GeodeLocksmithReplay.verify of the witness (false when unsolvable)
    let flagged: Bool
}

enum GeodeLocksmithSolverFixtures {
    typealias Level = GeodeLocksmithLevel
    typealias E = GeodeLocksmithError
    typealias F = GeodeLocksmithFixtures
    static func cxPinned() throws(E) -> Level     // locked's data, both rings locked, flagged; fingerprint 74f00464…
    static func cxShort() throws(E) -> Level      // fx-small's data, budget 3; b249cc15…
    static func cxFlag() throws(E) -> Level       // locked's data, flagged; 4beb07fb…
    static func worst() throws(E) -> Level        // R 3, 30 crystals, start 000/0/-3, 18-cell target; 539d8d2e…
    static func sdID(_ number: Int) -> String     // "r03-g25-sd-<nn>"
    static func make(_ number: Int, rings: Int, crystals: String, start: String, locked: [Int], budget: Int,
                     flagged: Bool, target: String) throws(E) -> Level   // through F.level
    static func sd(_ n: Int) throws(E) -> Level   // n in 1 … 12; other n: preconditionFailure
    static func modelLevels() throws(E) -> [Level]   // the 26: ten fixed, four data-only, twelve seeded (table order)
    static func plainCount(_ level: Level) -> Int    // F.allStates whose GeodeLocksmithPlain.judgeText is "solved"
    static func breadthFirst(_ level: Level) -> (length: Int, target: GeodeLocksmithState, explored: Int)?
        // PuzzleShortestPath.search over GeodeLocksmithPuzzle from the start, budget 9,072, isGoal isSolved;
        // nil when exhausted or refused
    static func wholeTree(_ level: Level) -> Int     // 1 + Σ_k Π_(j<k) sizes[j] (1,297 or 10,885 at most)
    static func editText(_ edit: GeodeLocksmithEdit) -> String   // "cut+", "shift-", "g<ring + 1>+" …
    static let table: [String]                       // the 26 rows, one ";"-separated line each
    static func rows() -> [GeodeLocksmithModelRow]   // built in a loop
}
```

Line format of `table` (frozen at analyze, A2): the 17 fields in the struct's order, separated by `;`; `id` the full
level id; `kind` `solved` or `unsolvable`; `edits` the `editText` values joined by `,`, written with ASCII `+` and `-`
(`cut+`, `cut-`, `shift+`, `shift-`, `g<k>+`, `g<k>-`; the spec's tables print `−` for reading); `budget`, `changed`,
`solutions`, `work`, `entries` and `reach` decimal integers without separators; `changed` 0 when unsolvable;
`deadEnds` written `c0,c1`; `start` and `target` state lines as `GeodeLocksmithState.line` writes them (`51/1/1`,
`000/0/-3`); `startJudgement` the canonical text; `contrast` the `editText` of the move, one space and the canonical
text of the reason; `explored` the breadth-first discovered count; `verifies` and `flagged` `true` or `false`; `-`
for an empty edit list and for a nil `target`, `contrast` or `explored`. `init?(line:)` is nil unless the line has 17
fields and every number parses. The 26 lines are data-model.md §Model rows (analyze A1); fx-small's:

| Format | Example (fx-small) |
|---|---|
| `id;kind;edits;budget;changed;solutions;work;entries;c0,c1;start;startJudgement;target;contrast;explored;reach;verifies;flagged` | `r03-g25-fx-small;solved;cut+,g1-,g2+,g2+;6;3;1;145;120;111,8;51/1/1;missing:2.-1;43/2/1;g1+ missing:-1.1;191;1080;true;false` |

Two further levels (frozen at analyze, A4), each through `GeodeLocksmithFixtures.level` (`:70`, the checking
initializer) inside a do-catch that records an issue; C's fixture API above is unchanged:

- C, inside solver test 14 only (the one level of the solver test file outside `GeodeLocksmithSolverFixtures`): the
  lock-free copy of `r03-g25-locked`, `level("locked-free", rings: 2, crystals: "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2",
  start: "00/2/0", target: "2.-2 1.-1 -2.2 0.2", budget: 5)` (locked's literals, `:122 … 125`, with no lock and no
  flag; id `r03-g25-locked-free`): solved at `10/4/0` by cut+ cut+ g1+, work 91, 1 solution (the model's lock-blind
  search of cx-pinned).
- D, in the private `ReplayLevels` of the replay test file: `fxSmallBudgetFour()`, `level("fx-small-b4", rings: 2,
  crystals: "2.-2 0.-1 1.-1 2.0 -2.1", start: "51/1/1", target: "2.-1 -2.0 -1.0 -1.1", budget: 4)` (fx-small's
  literals, `:85 … 88`, with budget 4; id `r03-g25-fx-small-b4`), for replay test 8.

Internal, in `CoreTests/GeodeLocksmithReplayTests.swift` (agent D), used by the replay tests and the probe suite:

```swift
enum GeodeLocksmithReplayScript {
    static let table: [String]                       // the 27 rows of spec §Model predictions on r03-g25-locked:
                                                     // kind, ring id, step, tick, expected ("ok" or the
                                                     // ActionRejected.Reason raw value), cue raw value ("" when
                                                     // accepted), state line, edits, outcome text
    static let actions: [GeodeLocksmithAction]       // the 27 actions, built once in a loop from table (= build())
    static func fields(_ row: String) -> [String]    // the ";"-separated fields of a row, empty fields kept
    static func build() -> [GeodeLocksmithAction]    // the loop; an unparsable number becomes −1
    static func actionFifteenV2() -> [GeodeLocksmithAction]   // actions with row 15's step +1 replaced by −1
}
```

The replay test file also holds a private `enum ReplayLevels` (one loader per level it reads, each call inside a
do-catch that records an issue), the only place in that file that names `GeodeLocksmithSolverFixtures` and
`GeodeLocksmithFixtures` levels: `GeodeLocksmithFixtures.fxSmall()`, `locked()`; `GeodeLocksmithSolverFixtures`
`cxShort()`, `cxFlag()`, `sd(_:)`, `modelLevels()`; and `fxSmallBudgetFour()` (above; analyze A4, A10).

Suites (names fixed; 30 + 16 + 4 = 50 new tests; with R03-G25-01's 70 in 5, "120 tests in 8 suites" expected in
`host-core` ×3, `core-27` and `core-26`):

- `@Suite struct GeodeLocksmithSolverTests` (agent C; 30 tests):
  1. `dataOnlyFixturesMatchTheModel`: the four data-only fingerprints and the twelve seeded ones (full 64-hex values
     from the model output).
  2. `modelTableHoldsOnEveryLevel`: the 26 rows (verdict, edits in order, changed entries, solutions, work, entries,
     dead ends per constraint, start judgement, target, contrast).
  3. `seededLevelsSplitThreeThreeSix`: unsolvable sd-09, -10, -11; unique sd-01, -03, -12; several the other six.
  4. `solutionCountEqualsThePlainCount`: 26 levels, 41 solving states in all (SC-R03G2502-002).
  5. `witnessEditsEqualTheBreadthFirstDistance` (cannot-fire 11): on the 18 solvable levels `breadthFirst` gives the
     same length; discovered up to the target fx-small 191, solo 52, locked 31, plain 305, deep 1,218, wide 1,294,
     tight 5, cx-short 191, cx-flag 31, sd-01 164, -02 245, -03 7,994, -04 474, -05 282, -06 20, -07 5,635, -08 36,
     -12 4,419; the same target on all 18 is asserted as an observation on these levels, not a rule (Q14; tie rules
     differ in general; SC-R03G2502-001).
  6. `everyStateIsReachable` (cannot-fire 2): a walk with no goal ends `exhausted(6 · (2R + 1) · 6^free)` on each of
     the 26; 79,806 states.
  7. `witnessesAreLegalEditsAndReplay` (cannot-fire 8): edits in the shared order (normal, offset, free rings inside
     out), each ±1, each among `GeodeLocksmithPuzzle.moves(in:)` of the state it is applied to (no locked ring, the
     offset inside −R … R), `PuzzleReplay.replayed` from the start reaches the target (FR-R03G2502-004).
  8. `fxSmallIsSolvedInFourEdits`: User Story 1 scenario 1 (`43/2/1`, cut+ g1− g2+ g2+, 3 changed, work 145, 120
     entries, `verify` true).
  9. `tightKeepsTheNearerOfTwoSolutions`: `12/0/1` by g2− although `12/0/0` solves, 2 solutions, work 169.
  10. `trivialStartsKeepTheWholeSearch`: locked from `10/4/0` (trivial, 0 edits, work 49, contrast g1+
      `excess:1.0`); locked from `10/2/0` solved by cut+ cut+ (work 49).
  11. `honestImpossibleLevelsAreUnsolvable`: cx-mass work 121, 100 entries (100, 0); cx-shape 121, 100 (44, 56);
      cx-cleave 97, 80 (20, 60); sd-09 91, 75 (66, 9); sd-10 193, 160 (84, 76); sd-11 253, 210 (102, 108); worst
      3,145, 2,622 (30, 2,592).
  12. `counterexampleOneCleaveNeedsACertificate`: cx-cleave `unsolvable(work: 97)` with 80 entries while the plain
      count visits all 1,080 states to say 0; 120 of them read `excess`.
  13. `counterexampleTwoWitnessFitsTheSearchNotTheLevel`: cx-short `solved` with fx-small's 4 edits, work 145; at
      search budget 144 `undecided(work: 144)`, at 145 `solved` (the play side is replay test 8).
  14. `counterexampleThreeALockedRingIsNoVariable`: the lock-free copy of locked's data (`r03-g25-locked-free`,
      analyze A4) solved at `10/4/0` by cut+ cut+ g1+ (work 91, 1 solution); cx-pinned `unsolvable(work: 37)`, 30
      entries (30, 0) over 30 states, sizes [6, 5]; start `10/4/0` refused `.start("board")` on cx-pinned while
      `physicalJudge` of it is `.solved`; the play refuses g1+ with `lockedRing`.
  15. `counterexampleFlagIsContradicted`: cx-flag solved in 3 edits, `contradictsFlag` true; a search written in the
      test that judges full vectors with `judge` (the shared overload with that closure) finds 0 solutions.
  16. `unitCostKeepsAFartherTarget`: the unit-cost overload with the same `violated` keeps sd-02 `04/3/0`, sd-04
      `350/0/0`, sd-08 `01/1/-1` (edit distances 6, 7, 5; 3 changed entries each) where the solver keeps `34/3/0`,
      `350/5/0`, `04/2/-1` (5, 6, 3; counterexample 2).
  17. `budgetBoundaries`: 52 boundaries (W − 1 `undecided(work: W − 1)` and W equal to the default result on all 26
      levels), SC-R03G2502-003.
  18. `defaultBudgetDecidesEveryLevel` (cannot-fire 4): `defaultBudget` 20,000, `maxBudget` 100,000,000 (not the
      level's 40), `certificateLimit` 65,536; the bound 10,885 computed in a loop from `maxRings`, `turnCount` and
      `normalCount`; fx-small without a budget equals 20,000 (work 145); worst 3,145.
  19. `refusalsCarryTheSolverReason`: the 10 refused requests of spec §Model predictions (budget 0, 100,000,001,
      budget 0 with a 1-turn start → `.budget`; 1 turn, 3 turns, turn 6, turn −1, normal 6, offset 3 on fx-small,
      `01/2/0` on locked → `.start("board")`), each with reason code `r3-g25.solver`; the 3 accepted (locked from
      `10/2/0` solved in 2 edits, budget 1 `undecided(work: 1)`, budget 100,000,000 solved with work 145).
  20. `boardRuleAcceptsBoardsAndRefusesTheRest`: every start and target; all 1,080 states of fx-small
      (`F.allStates`); `10/2/0` on locked; the 7 non-board starts refused.
  21. `workNeverExceedsTheNodeBound`: sizes = `domainSizes` (2 … 5 entries); work = 1 + Σ next size over live proper
      prefixes (counted in the test with `firstViolation`) ≤ `wholeTree` ≤ 10,885 on the 26.
  22. `fullVectorJudgementAgreesWithThePhysicalJudge`: 79,806 full vectors: `firstViolation` nil exactly when
      `physicalJudge` is `.solved`, constraint 0 for `missing`, 1 for `excess`, and `GeodeLocksmithPlain.judgeText`
      equal to the canonical text (cannot-fire 6, with test 28).
  23. `prefixJudgementIsSoundOnEveryProperPrefix`: 15,968 proper prefixes (the empty one included); every refuted one
      has no solving completion (by the plain list), 0 disagreements (User Story 2 scenario 3).
  24. `sharedSearchNeverRefusesBeyondTheBudget` (cannot-fire 1).
  25. `certificatesAreAlwaysKept` (cannot-fire 3).
  26. `certificateEntriesStayInsideTheDomains` (cannot-fire 10).
  27. `levelStartsAreNeverTrivial` (cannot-fire 5).
  28. `everyTargetIsSolvedPhysically` (cannot-fire 6): 18 solvable levels.
  29. `everyContrastEqualsItsRow`: 18 contrasts, each the first listed move.
  30. `theOffsetIsALine`: wide starts at offset 3 = R, its moves list no shift+, and its witness slides −1 twice;
      sd-04 starts at −3 = −R and slides +1 three times; sd-05 turns g1 three times +1 (a tie at half a ring).
- `@Suite struct GeodeLocksmithReplayTests` (agent D; 16 tests): `static let pinnedReplayDigest: String = "RECORD"`
  (one line; written in by the lead after `host-core` and `host-core-r2` printed it identically) and `static let
  modelReplayDigest: String = "ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e"` (printed, never
  asserted):
  1. `certificatesProveTheModelAndPlainCounts`: the 26 (8 prove 0; sd-05 proves 12 with 150 entries).
  2. `tamperedFxSmallCertificatesAreRefused`: entry 5 removed `gap(entry: 5)`; solution 50 as a dead end of
     constraint 0 `notViolated(entry: 50)`; entry 0 as a solution `size("setting")`; entry 0 as constraint 1
     `notViolated(entry: 0)`; the last entry dropped `incomplete`; no entry `incomplete`; entry 8 as a solution
     `notSolved(entry: 8)`; domain sizes `[6, 5, 6]` `.size` before any entry.
  3. `contrastCommitGivesTheContrastReason` (cannot-fire 7): on each of the 18 contrasts the reason equals
     `physicalJudge` of the contrast state and is neither `solved` nor `impossible`; on the 11 eligible levels
     (witness + 1 within the budget, not flagged: fx-small, solo, locked, plain, deep, wide, sd-04, sd-05, sd-06,
     sd-07, sd-12; the set computed in a loop and its count asserted 11) the commit after witness and contrast reports
     `failedCommit:` + the contrast's reason.
  4. `lockedContrastCommit`: `failedCommit:excess:1.0` (User Story 4 scenario 2).
  5. `witnessActionsAreEditsThenCommit`: locked: 4 actions (cut+, cut+, g1+, commit), all accepted, `solved`; the
     digest equals the chain of its 5 collected fingerprints; model `26fc2c3c…` printed; fx-small's 5 actions as
     §Behaviour.
  6. `everyWitnessListsItsActionsAndVerifies` (cannot-fire 9): n + 1 actions per witness; 18 witnesses, 16 verify
     (all but cx-short and cx-flag).
  7. `tamperedWitnessesDoNotVerify`: the three fx-small copies of §Behaviour `verify`, each precondition asserted.
  8. `witnessBeyondTheBudgetDoesNotVerify`: cx-short plays ok, ok, ok, `budgetExhausted`, ok and ends
     `failedCommit:missing:2.-1` at `42/2/1`; `verify` false; `ReplayLevels.fxSmallBudgetFour()` (fx-small's data
     with budget 4; analyze A4) verifies.
  9. `flaggedLevelDoesNotVerify`: cx-flag's play ends `impossible` while `PuzzleReplay.replayed` reaches the target.
  10. `trivialWitnessDoesNotVerify`: locked's trivial witness from `10/4/0` is false at the edit-count step (0 edits,
      distance 3 from the level's start).
  11. `actionListIsAsStated`: the 27 rows, all 9 refusal reasons with their cues (`shakeRing` for unknownRing and
      stepOutOfRange, `lockRing` for lockedRing, `bumpCut` for cutOutOfRange, `flashBudget` for budgetExhausted,
      `none` otherwise).
  12. `replayDigestIsPinned`: the non-failing pin helper: prints `RECORD replay-digest <hex>` and `RECORD
      replay-digest-model <hex>` on every run, before and after the pin, and passes while the pin reads "RECORD"
      (analyze A5); asserts 64 lowercase hex characters, compares with the pin once it holds a digest; its doc
      comment states the rule, not the pin's state.
  13. `digestEqualsTheChainOfCollectedFingerprints`: 28 fingerprints; refusals repeat the previous one; the empty
      list equals the start fingerprint's chain (model `157f6a5d…`).
  14. `digestChangesWithActionFifteen`: `actionFifteenV2()` digest differs (model `39a9eed1…`, printed; ends at
      `40/4/0`, open).
  15. `certifyAgreesWithWitnesses`: `PuzzleValidator.certify` (uniqueness `.goal`, `FairnessBudget(minLength: 1,
      maxLength: level.budget)`) on fx-small, solo, locked, plain, deep, wide, sd-01, sd-03, sd-12: valid, shortest
      4, 3, 3, 5, 5, 6, 4, 10, 9, one solved state, explored 671, 133, 143, 980, 5,785, 8,094, 201, 8,161, 7,315
      (asserted, amendment A2).
  16. `pipelinePartsCarryMovesCountAndWork`: every witness: (moves, moveCount, work).
- `@Suite struct GeodeLocksmithSolverProbeTests` (agent D; never fails; 4 tests: `replayDigests`,
  `fxSmallAtTheDefaultBudget`, `deepAtTheDefaultBudget`, `worstAtTheDefaultBudget`): the sole owner of the eight
  `PROBE` lines, each printed exactly once per run: `PROBE replay-digest <hex>`, `PROBE replay-digest-action15-v2
  <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE deep-ms <n>`, `PROBE deep-work <n>`
  (model 211), `PROBE worst-ms <n>`, `PROBE worst-work <n>` (model 3,145); `static func milliseconds(_ duration:
  Duration) -> Int64` (whole milliseconds, truncated); `static func work(_ result: GeodeLocksmithSolverResult) -> Int`
  (the work of any result kind, the witness's for `solved` and `trivial`); `ContinuousClock` is the only clock of the
  feature; a thrown error is printed as `PROBE error <text>`. No other suite prints a line starting `PROBE `.

Pins: R03-G25-01's suites evaluate 29 pins, unchanged. This feature adds one pin, the replay digest, under the RECORD
rule (plan §Compile and test plan rows 11 … 13 and 25); the action-15 digest is a `!=` check against the main digest
plus a print; the empty-list digest is compared with the start fingerprint's chain computed in the test through
`FingerprintChain`, plus a print.

## Committed signatures called (read-only, unchanged)

```swift
// VisualCoreSimulation
CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:) throws(ProductSearchError)
    -> CheapestDialOutcome?                                        // CheapestDialSearch.swift:68
CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)    // :106, unit cost; solver test 16 only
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
// VisualCoreMath
RingTurns.costRows(from:sizes:wraps:) -> [[Int]]?                                // RingTurns.swift:173
// GeodeLocksmithCore (R03-G25-01)
GeodeLocksmithGeode.domainSizes(_:) · state(_:values:) · firstViolation(_:prefix:) · violates(_:prefix:constraint:)
GeodeLocksmithGeode.physicalJudge(_:_:) · judge(_:_:) · moves(_:_:) · applied(_:_:_:) · ringID(_:rings:) ·
                    ring(id:rings:) · key(_:_:)
GeodeLocksmithLevel: rings, crystalQ, crystalR, turns, cutNormal, cutOffset, locked, targetQ, targetR, budget,
                     certifiedImpossible, fingerprint, freeRings, startState, maxRings, turnCount, normalCount;
                     init(version:id:rings:crystalQ:crystalR:turns:cutNormal:cutOffset:locked:targetQ:targetR:budget:
                     certifiedImpossible:) throws(GeodeLocksmithError)
GeodeLocksmithState(turns:cutNormal:cutOffset:) · line;  GeodeLocksmithEdit: turnRing(ring:step:), turnCut(step:),
                     shiftCut(step:);  GeodeLocksmithJudgement (Hashable): solved, missing(cell), excess(cell),
                     impossible; canonicalText
GeodeLocksmithPlay(level:); mutating apply(_:) -> Result<Outcome, ActionRejected>; fingerprint; outcome; state;
                     edits; Outcome.canonicalText
GeodeLocksmithAction: turnRing(ring: String, step: Int, tick: Int), turnCut(step:tick:), shiftCut(step:tick:),
                      undo(tick:), redo(tick:), restart(tick:), commit(tick:)
ActionRejected: reason (Reason, 9 cases), cue (Cue: shakeRing, lockRing, bumpCut, flashBudget, none)
GeodeLocksmithPuzzle(level:): rulesID, start, moves(in:), apply(_:to:), isSolved(_:)
```

## Committed test fixtures called (read-only, unchanged; `CoreTests/GeodeLocksmithTestFixtures.swift`)

Frozen call forms, read from the file at `a59f998c5` (2026-12-26). All are internal to the test target.

```swift
// :30, a free function at file scope; returns nothing; records an Issue (:34) while `pinned` is "RECORD", so it is
// never used for the new replay pin
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation)
enum GeodeLocksmithFixtures {                                                          // :40
    static func columns(_ cells: [HexCell]) -> (q: [Int], r: [Int])                    // :46
    static func cells(_ text: String) -> [HexCell]                                     // :57, "q.r q.r …"
    static func level(_ name: String, rings: Int, crystals: String, start: String, locked: [Int] = [],
                      target: String, budget: Int, certified: Bool = false) throws(E) -> Level
                                                                       // :70, id "r03-g25-" + name
    static func fxSmall() throws(GeodeLocksmithError) -> GeodeLocksmithLevel           // :85
    static func cxMass() throws(GeodeLocksmithError) -> GeodeLocksmithLevel            // :92
    static func cxShape() throws(GeodeLocksmithError) -> GeodeLocksmithLevel           // :99
    static func cxCleave() throws(GeodeLocksmithError) -> GeodeLocksmithLevel          // :106
    static func solo() throws(GeodeLocksmithError) -> GeodeLocksmithLevel              // :115
    static func locked() throws(GeodeLocksmithError) -> GeodeLocksmithLevel            // :122
    static func plain() throws(GeodeLocksmithError) -> GeodeLocksmithLevel             // :129
    static func deep() throws(GeodeLocksmithError) -> GeodeLocksmithLevel              // :136
    static func wide() throws(GeodeLocksmithError) -> GeodeLocksmithLevel              // :144
    static func tight() throws(GeodeLocksmithError) -> GeodeLocksmithLevel             // :152
    static func all() throws(GeodeLocksmithError) -> [GeodeLocksmithLevel]             // :158, the ten
    static func variant(_ level: Level, target: [HexCell], start: State) throws(E) -> Level   // :165, id + "-v"
    static func allStates(_ level: Level) -> [State]                                   // :179, 6·(2R+1)·6^free
    static func state(_ line: String) -> State                                         // :211, "51/1/1"
}
struct GeodeLocksmithLCG { init(seed: UInt64 = 1); mutating func next(below bound: Int) -> Int }  // :224, :229, :234
enum GeodeLocksmithPlain {                                                             // :244
    static func placed(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, ring: Int) -> [HexCell]  // :283
    static func key(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [HexCell]               // :309
    static func judgeText(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String  // :324, physical
}
```

`GeodeLocksmithPlain.judgeText(…)` is the physical judgement text (`solved`, `missing:q.r` or `excess:q.r`, never
`impossible`), written without `HalfSpace`, `RingTurns` or `GeodeLocksmithGeode`.
