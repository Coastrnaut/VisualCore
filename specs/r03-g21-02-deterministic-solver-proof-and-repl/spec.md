# Feature Specification: R03-G21-02 — Phase Garden: deterministic solver, proof and replay

**Feature Branch**: `r03-g21-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G21-02 (migration ledger, game feature of experience R03-G21) · FR-R03G2102-###,
SC-R03G2102-###, T-R03G2102-###

**Input**: the archived R03-G21-02 `/speckit-specify` prompt (round3.md line 22558) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: state[k+1] = F(state[k], actions[k]), a snapshot every 120 ticks and a hash
of the canonical state. Solver basis: "bounded time-expanded search with cycle memoization". Product intent: "Bring
three time-shifted flowers into bloom at the same instant."

Canonical overrides:

- **Packaging (ADR-0009).** Phase Garden is experience R03-G21 (`r03-g21.phase-garden`, premium) inside the one
  VisualCore app. This feature extends `PhaseGardenCore` in `Packages/ExperiencesRound03` (R03-G21-01, pass
  2026-12-25; ledger revision `a318bc856`, the HEAD when `record` ran (R03-G14-01's seal commit), recorded by
  `2ba888512`; the last commit under `PhaseGarden/` is `9f8ebf63c`) and adds no app target,
  bundle identifier, XcodeGen scheme or store listing. Entitlement is the shared premium purchase (UA-F08) through the
  shared purchase controller; nothing here unlocks or gates a level. Levels and their curriculum are R03-G21-03's work;
  this feature works on any valid level, including the ten fixed levels of R03-G21-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No install, launch or test on a physical device
  before ImplementationLock-100; any later device observation of this solver is tagged for after it.
- **Faster gates.** Started on 2026-12-25 beside R03-G20-02's record (converged, `78d7baeff`) and R03-G16-04's plan;
  nothing here depends on their open tasks. R03-G16-04 moves Color Vaults from CI group c to group d at its implement
  (§Lessons, CI group c). This feature edits `.github/workflows/ci.yml` only if its `ci-mirror-c` exceeds 459 s,
  and then only by the group move of §Lessons (CI group c).
- **Shared features used (all committed, read on 2026-12-25):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in VisualCoreSimulation;
    `ProductRefutation.swift:80`, `:104`, `:195`, `:211`; `FingerprintChain.swift:8`): the search, its certificate and
    its checker, and the chain under the replay digest. `ProductSearch` accepts up to 64 variables (`maxVariables`,
    `:82`); a Phase Garden level has at most 8 (one per free slot).
  - R03-G07-02 (`CheapestSolution.swift:12`, `record` at `:62`; `PuzzleContrast.swift:22`): the keeper of the cheapest
    solution (least cost, then fewest changed positions, the first of a tie) and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`, `CheapestDialSearch.swift:68`,
    and `CheapestDialOutcome`, `:14`): the search-and-keep step over rings and lines, which this feature extends with a
    unit-cost overload (clarify C1).
  - R03-G06-02 (`PuzzleReplay.swift:24` `digest`, `:49` `replayed`): the replay digest of a play and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness.swift:58`, `LevelPipeline`) and R02-F23 (`PuzzleValidator.certify`,
    `PuzzleValidator.swift:26`): the witness is shaped so R03-G21-03 can store it, and small levels are checked
    independently through `PhaseGardenPuzzle`.
  - R03-G20-02 (`TimeLockLabyrinthSolver`, `TimeLockLabyrinthReplay`; converged 2026-12-25) and R03-G19-02
    (`PendulumTimeglassSolver`, pass 2026-12-25): the solver, replay, checker and probe shapes this feature follows.
  - R03-G21-01: the level (`PhaseGardenLevel`, `GustLoop`, `GustEdit`, `freeSlots`, `startGusts`, `maxBudget` 40;
    `PhaseGardenLevel.swift:94`, `:124`, `:168`, `:330`, `:337`), the run (`PhaseGardenRun.domainSizes` `:207`,
    `gusts(_:values:)` `:216`, `constraintCount` 2 `:199`, `firstViolation(_:prefix:)` `:231`,
    `violates(_:prefix:constraint:)` `:241`, `judge` `:154`, `physicalJudge` `:163`, `moves` `:172`, `applied` `:188`,
    `slotID` `:248`, `slot(_:id:)` `:256`, `flowerID` `:265`, `value(_:flowerID:)` `:274`; all in
    `PhaseGardenRun.swift`), the play (`PhaseGardenPlay`, `PhaseGardenAction`, `ActionRejected`, `Outcome`,
    `fingerprint`; `PhaseGardenPlay.swift:31`, `:53`, `:114`, `:192`, `:208`) and the puzzle contract
    (`PhaseGardenPuzzle`, `Move` = `GustEdit`, `PhaseGardenPuzzle.swift:16`).
- **Reuse (owner ruling of 2026-12-03, CLAUDE.md rule 13).** Every piece above is used unchanged, and **one step is
  lifted** into VisualCoreSimulation (clarify C1): the unit-cost overload
  `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)`. It runs `ProductSearch.run` with the caller's
  `violated` and keeps every solution in a `CheapestSolution` whose cost rows are 0 for an entry's start index and 1
  for every other index, so the kept cost is the number of changed entries, and it lists one step per changed entry.
  Phase Garden is its first user (the run's `firstViolation` as `violated`; the free slots as entries); R03-G22-02
  (Moire Observatory, where one edit sets a dial to any of 8 rotations or any offset) is its second. The judgement the
  search needs exists in the run: `firstViolation` is sound on prefixes and exact on full vectors (R03-G21-01, decision
  8). No committed step fits as it stands: the ring-and-line `CheapestDialSearch.run` prices a change by its ring or
  line distance (`RingTurns.costRows`, `:70`), which is not an edit count here (counterexample 3), and
  `BinaryBlockSearch.run` (`BinaryBlockSearch.swift:78`) accepts two-valued entries only (`:83`), while a slot here has
  3 … 5 values. Six committed solvers compose `ProductSearch` and `CheapestSolution` with their own distance rows
  (for example `GradientLocksmithSolver.swift:202 … 220`); none uses 0/1 rows over more than 2 values, so the
  overload copies no committed body, and the ring-and-line overload and its 8 call sites stay unchanged bit for bit.
- **The archived basis, made concrete.** "Time-expanded": every candidate loop is judged by one run of the timeline,
  ticks 0 … horizon (at most 120, one snapshot window of the source's state model). "Cycle memoization": a gust at tick
  t is the loop's slot t mod loop (`RingTurns.wrapped`, `PhaseGardenRun.swift:406`), so the search branches once per
  slot, one decision per residue class covering every tick of the horizon, never per tick: (n + 1)^F loops instead of
  (n + 1)^horizon gust sequences (on `r03-g21-wide` 5⁸ = 390,625 instead of 5¹²⁰). And the edit graph's cycles (every
  edit can be undone, edits on different slots commute) collapse into the product: each loop is one setting of the
  free slots, visited at most once in odometer order, so no visited set is kept. "Bounded": one work budget counted in
  visited search nodes; the largest valid level has 8 free slots of 5 values, at most Σ 5^k (k = 0 … 8) = 488,281
  nodes, so the default budget of 500,000 decides every valid level (clarify Q7, C2). The
  tests assert the one-decision-per-slot shape and the absence of a judgement memo (clarify C5).
- **Why not a breadth-first walk, and why no `stranded` result.** An edit sets one free slot to any other value
  (`PhaseGardenRun.moves`, `:172`), so the fewest edits to a loop is the number of free slots in which it differs from
  the start, exactly the cost the keeper minimises, and every loop is reachable from every other (R03-G21-01: all 4,096
  loops of the fixture are reachable). A breadth-first walk (`PuzzleShortestPath`) would store every loop for the same
  answer, and a result "solutions exist but none is reachable" cannot arise (§Impossible states, row 1).

## Lessons applied up front

Taken from the prior solver gates (R03-G17-02 … R03-G20-02) and from R03-G21-01's own record:

- **Predict from the committed code, not from a plan.** The model below transcribes the committed `violations`
  (`PhaseGardenRun.swift:481 … 509`: undecided free slots read calm, one whole run, then the scan through the first
  undecided tick) and reproduces all 26 pinned values of `PhaseGardenCoreTests` before predicting anything, including
  the product search's work 5,033 and dead ends `1:3707` on fx-small (§Model predictions).
- **A reason that cannot fire is recorded with its argument and asserted.** §Impossible states holds the table: each
  row names the reason, why it cannot fire and the test that will assert it.
- **The RECORD helper is non-failing.** R03-G21-01's `checkPin` records an Issue for a "RECORD" pin
  (`PhaseGardenTestFixtures.swift:38 … 46`), so it cannot serve a first run that must exit 0. The new replay tests get
  their own helper that, while the pin reads "RECORD", prints `PROBE replay-digest <hex>` and passes; the value is
  written in only after two agreeing exit-0 host runs, then compared on every run (`pin-set`).
- **The probe prints every promised field.** A separate non-failing probe suite prints `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action5-f2 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`,
  `PROBE wide-20k-ms <n>` and `PROBE wide-20k-work <n>` (FR-R03G2102-010); the record checks each line is present.
- **Run-check argv are argument lists only.** No `bash -c`, no `python3 -c`, no pipes (R03-G20-02's
  `timeglass-lines` in that form was refused as evidence). The pin check is `git grep --no-index -L
  'pinnedReplayDigest: String = "RECORD"' -- <PhaseGardenReplayTests.swift>`, which lists the file and exits 0
  exactly when the pin is set. Not `grep -L`: the run-check resolves `/usr/bin/grep` (BSD grep 2.6.0), which exits 1
  when it lists a file and 0 when it lists none (measured 2026-12-25), so a set pin would record a failing check.
- **Install windows.** VisualCore changes (clarify C1), so the lift is installed first, in its own commit: the
  overload and its doc text in `CheapestDialSearch.swift`, the new `CheapestDialSearchUnitTests.swift`, the one new
  line of `docs/api/visualcore-public-api.txt` and the `Packages/VisualCore/README.md` row. That commit is pushed
  with its baseline line, never before it. It is installed only while no chain compiles any package (`pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing), since every round-three package builds
  VisualCore. R03-G16-04's own VisualCoreScenes lift (`Mesh.sectorRing`, +1 baseline line) was committed first, in
  `90691537f`, so its window is closed and this lift lands second: `--update` adds only this gate's line to a
  baseline that already holds R03-G16-04's (6,511 declarations and 6,512 file lines before, 6,512 and 6,513 after;
  read 2026-12-25 at checklist). The new Phase Garden files follow in a second window, into `PhaseGarden/Core` and
  `PhaseGarden/CoreTests` (existing target paths; `Package.swift` unchanged), and no R03-G21-01 file is edited
  (`isBoard` lives in an extension in the new solver file; `g2101-unchanged`). The existing overload keeps its
  lines: the doc edits of `CheapestDialOutcome` are made in place with the same line count, and the new overload is
  appended after the existing one, so lines 45 … 82 (the existing overload's documentation and body) stay
  byte-identical at the same numbers (`dial-lines`).
- **Documented declarations, exact counts.** `check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden`
  reports `public declarations: 113; undocumented: 0` today (read 2026-12-25). The proposed public surface adds 29
  distinct baseline lines (31 declarations, of which `public var reasonCode: String` and `public static let
  maxBudget: Int` already exist as lines and collapse), so `documented-decls` expects 142 and 0 undocumented (plan
  re-reads it). Every internal declaration carries `///` with its cost too. The lift adds exactly 1 line to the
  VisualCore API baseline, by landing order second after R03-G16-04's `Mesh.sectorRing` line (`90691537f`): 6,511
  declarations (6,512 file lines) before, 6,512 declarations (6,513 file lines) after (clarify C1), documented like
  its neighbours (`documented-api-sim`).
- **No wall-clock assertion.** Times are printed as probes and measured locally; CI runners are slower.
- **Measured before choosing a test budget.** A debug host build of the committed run and the shared `ProductSearch`
  (a scratch copy outside the repository, 2026-12-25, two runs) took 130 … 172 ms for fx-small's 5,033 nodes, 3.8 …
  3.9 s for `r03-g21-wide`'s first 20,000 nodes and 18.6 … 19.1 s for its first 100,000. A whole default-budget search
  of `r03-g21-wide` (488,281 nodes) is therefore about 90 s in a debug build, by arithmetic, so it is a model-only
  figure and the tests search wide at 20,000 nodes only (clarify Q12, C4).
- **CI group c.** `PhaseGarden` is in the `round03-host-tests` group c filter (`.github/workflows/ci.yml:312`, job
  limit 45 minutes). The local mirror of group c last took 384.0 s of its 540 s limit (`R03-G20-02.ci-mirror-c`,
  383.97 s), in which the Phase Garden bundle (67 tests, 5 suites) took 2.8 s. The mirror runs bundles one after
  another and the suites of one bundle in parallel, so the new suites add about the time of the slowest (the solver
  suite, about 7 … 9 s with its 3.9 s wide search): about 388 … 395 s, re-measured at implement (`ci-mirror-c`).
  Above 432 s (80 %) the record notes a warning for the next group-c gate. One rule for `ci.yml` (spec, research
  S14, plan and tasks T-025 alike): no edit unless `ci-mirror-c` exceeds 459 s (85 %); then the heaviest
  stored-curriculum game of group c moves to group d rather than a test being shortened, as plan §CI group timing
  says (own `ci.yml` hunk, dated comment naming the seconds, one writer of `ci.yml` at a time, then `ci-mirror-d`
  and the next free `ci-mirror-c-rN`). R03-G16-04's move of Color Vaults to group d lowers group c further; whichever
  implement lands second re-measures.

## Product meaning

For any level, the solver answers whether the gust loop can be edited so that every flower blooms on one tick and the
garden holds that sync for the level's hold with no flower wilting. If it can, it returns:

- the loop a player reaches with the fewest edits, and the edits themselves;
- how many loops sync the garden, and whether the syncing loop is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other loop syncs. The second is one tempting wrong edit from the solution that the run
rejects, with its reason: a flower wilts (a tick and a flower) or the garden never syncs in time. Replaying any list of
actions gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q1: What are the search variables and their values? → A: `PhaseGardenRun.domainSizes(level)` (`:207`): one variable
  per free slot in ascending slot order, each with n + 1 values (0 calm, k a gust on flower k − 1). A level has 2 … 4
  flowers and 1 … 8 free slots, so 1 … 8 variables of 3 … 5 values. A full vector becomes a loop through
  `PhaseGardenRun.gusts(level, values:)` (`:216`), locked slots at their stored values. The start vector is read from
  a board: variable p is the start's value of free slot p.
- Q2: What are the constraints, and how does a branch end? → A: The run's own numbering (R03-G21-01, decision 8):
  constraint 0 the garden can no longer sync with its hold by the horizon, 1 a wilt on the part of the run already
  fixed (`constraintCount` 2). `violated(prefix)` is `firstViolation(level, prefix:)` on every node, the root included.
  The committed form reads undecided free slots as calm, runs the whole timeline once, and scans ticks 1 … t*, t* the
  first tick whose slot is undecided (`:497 … 508`); with every slot decided, or t* at or past the horizon, the whole
  physical judgement decides. So a dead end never cuts a solution, and on a full vector the result is nil exactly when
  `physicalJudge` is `synced`. The judgement is the physical one (`certifiedImpossible` plays no part), so the search
  proves or disproves the flag.
- Q3: Which cost does the witness minimise? → A: The **edit count**: the number of free slots whose value differs from
  the start. The lifted unit-cost `CheapestDialSearch.run` (clarify C1) gives `CheapestSolution` the cost rows
  `costs[p][v]` = 0 when v is the start value of variable p, else 1, so the kept cost equals the changed count, and
  ties go to the first vector in odometer order, as the keeper keeps them.
  The tests check the count against an independent breadth-first count and a plain enumeration, and on small unique
  levels against `PuzzleValidator`.
- Q4: In which order are the witness edits listed? → A: Free slot ascending, one `GustEdit(slot: s, value: v)` per
  changed slot with v the target's value (the overload's steps in index order: entry p becomes slot `freeSlots[p]` and
  v the start value plus the step's delta). Edits on different slots commute, so every order reaches the target; slot
  order is fixed so witnesses compare byte for byte. The puzzle accepts every one. On `r03-g21-fx-small` this is s1,
  s3 and s5 to `f1` (target `020202`), the same three edits as R03-G21-01's play witness, in the same order.
- Q5: What is the proof? → A: The shared `ProductRefutation` over the variable domains (n + 1 each). The checker's
  judgements come from the run's public rules only: "does this prefix violate constraint c" is `violates(level,
  prefix:, constraint: c)`; "is this full vector solved" is `gusts(level, values:)` existing and `physicalJudge`
  `synced`. The domain sizes must equal `domainSizes(level)`, checked before any entry. The certificate is kept up to
  65,536 entries; past that the result keeps its verdict and counts, and `certificate: nil` says the proof was not
  kept.
- Q6: Which wrong edit is the rejection case? → A: `PuzzleContrast.first(PhaseGardenPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the edited loop when it is not `synced`: the first move of the
  puzzle's fixed order (free slots ascending, values 0 … n ascending, the current value skipped) whose loop does not
  sync, with that judgement (`wilted:<t>:<i>` or `unsynced`). A neighbouring loop may sync too, so the first listed
  move is not always the contrast (`r03-g21-sf-06`, `r03-g21-tight` from `011`); the contrast is nil when every move
  from the target still syncs.
- Q7: What are the results, the work and the budget? → A: Work is the search's nodes (the root and every single
  assignment). `undecided(work:)` when the search does not finish; `unsolvable(work:certificate:)` when it finishes
  with no solution; otherwise the kept loop is judged again by `physicalJudge` and the result is `trivial(witness)` with
  0 edits or `solved(witness)`. The budget is 1 … 100,000,000 nodes, default 500,000: the largest valid level (8 free
  slots of 5 values) has 488,281 nodes in its whole tree, so a default solve is never `undecided`; a smaller budget
  serves the tests and hint queries. There is no `stranded` result (§Impossible states, row 1).
- Q8: Which start loops does the solver accept? → A: Exactly the boards of the level, by a new public
  `PhaseGardenPuzzle.isBoard(_:)` (proposal; in an extension in the new solver file, so R03-G21-01's files are not
  edited): exactly `loop` values, each 0 … n, and every locked slot holding its stored value. The play's loop and
  every loop the puzzle reaches from the start are boards. The budget is checked first (`.budget(n)`), then the board
  (`.start("board")`), both before any work. Verification always starts from the level's start loop; a solve from
  another start serves queries only, such as hints.
- Q9: What are the public names and errors? → A: Mirroring R03-G20-02 (proposal; every name grepped across
  `Packages/` on 2026-12-25 with no match; `GardenWitness`, `GardenContrast`, `GardenSolverError` and
  `GardenSolverResult` exist in other games, so the `Bloom` prefix of R03-G21-01's result types is used instead):
  - `PhaseGardenSolver.solve(_:start:budget:) throws(BloomSolverError) -> BloomSolverResult`, with `defaultBudget`
    500,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `BloomSolverError.budget(Int)` and `.start(String)`, reason code `r3-g21.solver`, budget checked first;
  - `BloomSolverResult`: `solved(BloomWitness)`, `trivial(BloomWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `BloomWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `BloomContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `PhaseGardenReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`, `verifyCertificate(_:_:)`
    and `pipelineParts(_:)`;
  - `PhaseGardenPuzzle.isBoard(_:)`.
- Q10: How are witness edits played, given the edit budget and the impossibility flag? → A:
  `PhaseGardenReplay.actions(for:in:)` turns edit i (0-based) into `.setGust(slot: slotID(level, slot: s), flower:
  flowerID(level, value: v), tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the
  level budget and the level is not `certifiedImpossible`; past the budget the play refuses edit n + 1 with
  `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both
  cases, while the puzzle check (`PuzzleReplay.replayed` reaching the target, `physicalJudge` synced) still runs.
  `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q11: How is the replay digest formed, which actions are pinned, and what does the probe print? → A:
  `PuzzleReplay.digest(from: PhaseGardenPlay(level:), actions:, apply:, fingerprint:)`, each action applied with its
  result ignored and the play's `fingerprint` (`PhaseGardenPlay.swift:192`: `CanonicalJSON.fingerprint` of the level
  fingerprint, the loop line, the edits and the outcome text; never the tick) hashed before the first action and
  after each one (SHA-256 lowercase hex). The pinned list is the 22 actions of §Model predictions on
  `r03-g21-fx-small` (8 of the 9 refusal reasons; fx-small locks no slot). `lockedSlot` is shown by a separate check
  on `r03-g21-locked`: `setGust` s1 to `f0` at tick 0 is refused with cue `lockSlot` and the fingerprint is
  unchanged. The non-failing probe prints the fields of §Lessons; the pins follow the RECORD rule.
- Q12: Which budgets do the tests use for `r03-g21-wide`, and what stays model-only? → A: The tests and the probe
  search wide only at 20,000 nodes (`undecided(work: 20,000)`, about 3.9 s in a debug host build, having met 2,480
  syncing loops). Its default-budget result (`solved`, 1 edit `s7 f0`, target `00000001`, `synced:28`, 45,198
  solutions, work 488,281, certificate nil past 65,536 entries, contrast `s0 f0` `wilted:43:3`) is a model-only figure;
  its cost is bounded in the record by arithmetic (about 24 times the probe's 20,000-node time) instead of measured.
  `defaultBudget` itself is asserted cheaply: its value, the 488,281-node arithmetic, and fx-small solved without a
  budget equal to fx-small solved with 500,000 (work 5,033).
- Q13: Is anything memoized beyond the product order, and why not? → A: No judgement memo. Two candidates were
  checked against the committed code and rejected:
  - **`BlockJudgementMemo`** (R03-G20-02's lift) needs a judge that reads whole blocks only. The committed
    `violations` reads every decided slot up to t*, and t* advances with every assigned variable (t* is the first
    undecided slot, `:497 … 500`), so the only block size that is sound is 1, and with it no two nodes share a key:
    the model counts 0 hits in 13,166 nodes over the 24 small levels. It would add a type and cost without saving a
    run.
  - **A run-state memo** (cache the garden at tick t* per depth, or detect a repeated state at loop boundaries) would
    be a second run and a second judgement beside `firstViolation` and `physicalJudge`, a duplicate under §Rejection
    as a duplicate; the lone counts only grow, so a repeated state is also rare before a run is decided.
  Each node therefore costs one committed run (at most 120 ticks of 4 growth steps, 4 blooms and 12 pushes); the
  timeline runs equal the work.
- Q14: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence,
  the level catalog, renderer fallback paths and D3 resource caps belong to R03-G21-03 … 10 and the device campaign;
  this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the certificate
  limit. The 120-tick snapshot of the source needs no snapshot here: a run is recomputed from the level and the loop
  in at most 120 ticks (R03-G21-01).

### Session 2026-12-25

Clarify; five decisions recorded autonomously under the owner's standing delegation, numbered C1 … C5 in the order below
(the four points of §Open points, then the meaning of "cycle memoization"). Read first (read-only, at commit
`f47afd6f0`): `PhaseGardenRun.domainSizes` (`:207`), `violations` (`:481 … 509`, the first undecided tick at `:497 …
500`) and the gust lookup `RingTurns.wrapped` (`:406`); `CheapestDialSearch.run` (`CheapestDialSearch.swift:68 … 82`),
`RingTurns.distance` (`RingTurns.swift:24 … 28`), `ProductSearch.run`'s contract "called once per visited node"
(`ProductRefutation.swift:99`) and `BlockJudgementMemo` (`BlockJudgementMemo.swift:6 … 22`); the cost rows and
`defaultBudget` of every committed round-three solver; the move contracts of the committed R03-G22-01 … R03-G25-01
games; the seeded-level sections of the R03-G17-02 … R03-G20-02 specs. C1 was first drafted as a deferral and then
decided by the lead as a lift in this gate (below). The g2102 model gained `lift.py` for it and was rerun twice with
agreeing output; the prediction digest is re-recorded in §Model predictions, every earlier value unchanged. The
once-per-slot figures of C5 come from the same model modules.

- Q: Does VisualCore gain a lift in this gate, and which one? → A: Yes. The unit-cost search ("setting an entry to any
  other index costs 1") is lifted into VisualCoreSimulation as an additive overload of `CheapestDialSearch.run`. Phase
  Garden is its first user and Moire Observatory (R03-G22-02) its second. Lead decision of 2026-12-25 under the
  owner's reuse ruling of 2026-12-03: a helper that another experience will need is planned at plan time as a
  VisualCore change in the same gate. Facts:
  - **No committed solver uses unit cost on more than 2 values.** The six that compose `ProductSearch` and
    `CheapestSolution` pass distance rows: `RingTurns.distance` (`HarmonicArchipelagoSolver.swift:203 … 209`,
    `GradientLocksmithSolver.swift:202 … 208`), `RingTurns.costRows` (`PolarWaveglassSolver.swift:185`), ring
    distances in Phase Prism, `BoundedStacks.distance` (`ColorAlchemySpiresSolver.swift:206 … 216`), ring plus level
    steps (`BesselFountainSolver.swift:262 … 266`). The two binary games use `BinaryBlockSearch`.
  - **Moire Observatory will need it.** In R03-G22-01 one edit sets a dial to any value (`MoireDialEdit`,
    `MoireObservatoryLevel.swift:156`; rotations 0 … 7 and offsets, `MoireObservatoryPuzzle.swift:38 … 40`).
  - **Snowflake Foundry does not.** Its dials have 3 values (`SnowflakeFoundryLevel.swift:116`), and on a ring of 3
    every change has `RingTurns.distance` 1 (`RingTurns.swift:24 … 28`), so the existing overload already counts its
    edits.

  The lift (proposal; `run(sizes:start:budget:keepLimit:violated:)` grepped across `Packages/` with no match):
  - **Signature**, appended in `CheapestDialSearch.swift` after the existing overload:
    `public static func run(sizes: [Int], start: [Int], budget: Int, keepLimit: Int,` / `violated: (_ prefix: [Int])
    -> Int?) throws(ProductSearchError) -> CheapestDialOutcome?`.
  - **`///` docs:** "Searches every setting of `sizes` with ProductSearch.run and keeps the cheapest solution with
    CheapestSolution over unit cost rows: 0 for an entry's start index, 1 for every other index, so a setting costs
    the number of entries it changes (one move sets an entry to any index)." It returns nil, before any work and
    without calling `violated`, exactly when the lengths differ, a size is below 1 or a start index is outside
    0 ..< size. Otherwise it rethrows `ProductSearchError` unchanged (domain, variables, budget, keep limit). The
    complexity and determinism notes are as for the ring-and-line overload.
  - **Outcome:** the existing `CheapestDialOutcome`, no new type. `search`, `best` and `bestChanged` mean what they
    mean today. `bestCost` equals `bestChanged`, the edit count. `steps` holds one step per changed entry, in index
    order, with `delta = best[index] − start[index]` (any non-zero value, not ±1), so `start[index] + delta` is the
    new index and `steps.count` equals `bestChanged`; `steps` is nil exactly when `best` is nil. The doc comments of
    `CheapestDialOutcome`, `bestCost` and `steps` are reworded in place, with the same line count, to name both
    overloads. No declaration line changes.
  - **Unchanged:** the ring-and-line overload's signature, documentation and body (lines 45 … 82, `dial-lines`), its
    tests (`CheapestDialSearchTests.swift`, `BinaryBlockSearchTests.swift`, `dial-tests-unchanged`) and its 8 call
    sites (seven round-three solvers and `BinaryBlockSearch.swift:87`), so every existing caller keeps its behaviour
    bit for bit.
  - **API baseline:** exactly 1 new line, `VisualCoreSimulation | func | public static func run(sizes: [Int], start:
    [Int], budget: Int, keepLimit: Int,`. R03-G16-04's lift line landed first (`90691537f`), so the file goes from
    6,512 to 6,513 lines (6,511 to 6,512 declarations; plan §Install windows).
  - **Tests:** a new `CheapestDialSearchUnitTests.swift` in VisualCoreSimulationTests pins the synthetic table of
    §Model predictions (`lift.py`). A sweep over small shapes compares the overload with a hand composition of
    `ProductSearch` and `CheapestSolution` over 0/1 rows, as `CheapestDialSearchTests` does for rings and lines.
  - **README:** the R03-G11-02 entry of the VisualCoreSimulation row of `Packages/VisualCore/README.md` gains "and,
    from R03-G21-02, its unit-cost overload (any change costs 1; one step per changed entry), used by Phase Garden".
  - **Phase Garden use:** the solver calls the overload with `domainSizes(level)`, the start's free-slot values,
    the budget, `certificateLimit` and `firstViolation`. It maps a budget refusal to `.budget` (already checked
    first) and a nil outcome or any other refusal to `undecided(work: 0)` (cannot fire, §Impossible states row 3).
    It turns step (p, d) into `GustEdit(slot: freeSlots[p], value: start + d)`.

  The model's overload agrees with its hand-composed solver on 24 of 24 test levels (work, solution count,
  certificate, best vector and edits) and on wide at 20,000 nodes. Rejected:
  - a cost-mode enum (`.ring`, `.line`, `.unit`): it either replaces `wraps:` (8 call sites no longer compile) or
    sits beside it as a second parameter that contradicts `wraps`;
  - a `costs:` overload taking caller rows: `steps` has no meaning for arbitrary rows, and neither user needs other
    rows;
  - a sibling type such as `CheapestEditSearch` with its own outcome: several new baseline lines repeating
    `CheapestDialOutcome`'s fields;
  - the first draft's deferral to R03-G22-02: Moire would copy the composition before the lift, against the reuse
    ruling;
  - bending the ring-and-line overload: counterexample 3 gives a 2-edit witness where 1 edit suffices.

  Testable:
  - the synthetic table and the sweep (`host-vc`, `vc-27`, `vc-26`);
  - `dial-lines` and `dial-tests-unchanged`;
  - `api`, exactly 1 new baseline line;
  - Phase Garden's edit count equal to the breadth-first count on 24 of 24 levels (SC-R03G2102-001);
  - counterexample 3.
- Q: Which default work budget: 500,000 or the 4,000,000 that many round-three solvers use? → A: 500,000. Of the 20
  committed round-three solvers, 13 default to 4,000,000, 6 to 1,000,000 and 1 to 2,000,000. Most document a whole-tree
  bound in the `defaultBudget` comment and take a round figure above it, often far above it: Photon Orchard 4,000,000
  for at most 1,555 nodes (`PhotonOrchardSolver.swift:141 … 143`), Color Vaults 4,000,000 for 22,621
  (`ColorVaultsSolver.swift:141 … 143`), Spectrum Garden 4,000,000 and Gradient Locksmith 1,000,000 for the same 271,453
  (`SpectrumGardenSolver.swift:139 … 141`, `GradientLocksmithSolver.swift:132 … 134`), Bessel Fountain 2,000,000 for
  1,500,000 (`BesselFountainSolver.swift:135 … 137`). So the shared rule is "a default at or above the whole tree,
  stated in its comment", not one figure. A Phase Garden level has at most `maxLoop` 8 free slots
  (`PhaseGardenLevel.swift:162`) of `maxFlowers` + 1 = 5 values (`:148`). Its whole tree therefore has at most Σ 5^k (k
  = 0 … 8) = 488,281 nodes, and 500,000 is the smallest round figure above that. Every valid level is decided at either
  default, with the same result and work, so the figure changes no behaviour. 500,000 keeps `defaultBudget` close to
  what a level can need, so any later raise of the level limits fails the bound test below and forces a recorded update
  of the default. Rejected: 4,000,000 (the majority figure, but 8 times any level's tree, so it states nothing about
  Phase Garden levels); 1,000,000 (as sound, further from the bound). Testable: the solver tests assert that
  `defaultBudget` is 500,000 and at least the tree bound computed from `PhaseGardenLevel.maxLoop` and `maxFlowers`, and
  that fx-small solved without a budget equals fx-small solved with 500,000 (work 5,033).
- Q: How many seeded levels: twelve (3 unsolvable, 3 unique, 6 several) or twenty? → A: Twelve, as in §Model
  predictions (seed 2102, 37 draws). R03-G17-02 … R03-G20-02 each used 20 (R03-G20-02 with the quota 4 / 4 / 12),
  and none of those specs records a reason for the number. The seeded set exists for an independent check by
  enumeration and breadth-first count. Twelve covers every result kind at least three times: 3 flagged unsolvable
  levels that prove their flags (sf-03, sf-04, sf-05), 3 unique levels that join cx-cascade for the validator (sf-01,
  sf-10, sf-12), a contrast that skips a still-syncing move (sf-06), a locked slot (sf-04, sf-07, sf-08, sf-10),
  1 … 5 free slots and horizons 9 … 37. Rejected: twenty (it changes the model, the seeded literals and the
  prediction digest and adds no result kind; with a total seeded work of 1,493 nodes, speed is no reason either way).
  Testable: the 12 literal rows of §Model predictions, of which the tests count 3 with no solution, 3 with exactly
  one and 6 with more.
- Q: At which budget do the tests and the probe search `r03-g21-wide`: 20,000 or 100,000 nodes? → A: 20,000. Both
  budgets end `undecided`, so neither proves more than the other about wide. The boundary property is proved exactly
  at fx-small 5,032 / 5,033 and the other pairs of SC-R03G2102-003. Measured in a debug host build of the committed
  code (§Lessons): 3.8 … 3.9 s at 20,000 nodes, 18.6 … 19.1 s at 100,000. At 100,000 the solver suite would reach
  about 22 … 24 s locally, close to the 30 s limit per class, about three times that on CI runners, and about 15 s
  more in group c's 540 s mirror. Rejected: 100,000 (it follows R03-G20-02's figure, where 100,000 nodes were 50,183
  timeline runs, but here every node is one run). Testable: wide at 20,000 is `undecided(work: 20,000)`; the probe
  prints `PROBE wide-20k-ms` and `PROBE wide-20k-work 20000`; the solver class stays under 30 s locally (measured,
  not asserted).
- Q: What does the archived "cycle memoization" mean here, and how is it tested? → A: **One decision per loop slot**: a
  gust at tick t is the loop's slot t mod loop (`PhaseGardenRun.swift:406`), so the search has one variable per free
  slot (`domainSizes`, `:207`): at most `loop` ≤ 8 variables whatever the horizon (≤ 120). Each loop is visited at most
  once, in odometer order, so the work is at most the whole tree Σ (n + 1)^k (k = 0 … F). Nothing else is memoized: no
  visited set, no run-state cache, no judgement memo (clarify Q13). `BlockJudgementMemo` is rejected because its key is
  a prefix cut to whole blocks. It is sound only when the judge reads whole blocks, and the committed `violations` reads
  every decided slot up to the first undecided tick (`:497 … 500`), so the only sound block size is 1. At block size 1
  no two nodes share a key: 0 hits in the 13,166 nodes of the 24 small levels (the model). Testable: a new test
  `searchBranchesOncePerLoopSlot` asserts that on 24 of 24 small levels and on wide the variable count equals the
  free-slot count (1 … 6 on the 24, with horizons 6 … 48; 8 on wide). It also asserts the work is at most the whole tree
  (wide at 20,000 below 488,281). The count of levels whose work equals the whole tree, 14 of the 24 (for example quad
  781 and cx-line 341), is model-only: derived from §Model predictions by arithmetic, to be confirmed by this test.
  The run-check `no-judgement-memo` (`git grep --no-index -L BlockJudgementMemo -- <PhaseGardenSolver.swift>`)
  lists the file and exits 0 exactly when the solver does not name the memo, so the file does not name it in a
  comment either.
  Rejected: a per-tick search ((n + 1)^horizon sequences, 5¹²⁰ on wide); the block memo (0 hits for its cost); a
  run-state memo (a second run beside the committed rules, §Rejection as a duplicate).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the free slots and
returns the target loop, the edit list of minimal length from the start, and the number of syncing loops. A checker
replays the edits through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G21-03) and the hints (R03-G21-07) need a proven solution for every level.

**Independent Test**: on every R03-G21-01 fixed level but `r03-g21-wide`, the three data-only levels and the 12 seeded
levels, every witness within the level budget replays to `solved`, and its edit count and solution count equal a plain
enumeration of every loop judged with the public judgement and an independent breadth-first count.

**Acceptance Scenarios**:

1. **Given** `r03-g21-fx-small` (4,096 loops, budget 6, start `010101` `wilted:8:2`), **When** the solver runs,
   **Then** the result is `solved` with target `020202` (`synced:8`), the edits s1, s3, s5 to `f1`, 68 solutions,
   work 5,033, and the edits, played and committed, end in `solved`.
2. **Given** `r03-g21-locked` (slots 1 and 3 locked; 16 solutions), **When** the solver runs, **Then** it returns
   `solved` with 1 edit (s0 to `calm`; target `02102`, `synced:2`), the locked slots untouched.
3. **Given** a level with no syncing loop (`r03-g21-cx-wilt`, `r03-g21-cx-late`), **Then** the solver returns
   `unsolvable` with the work spent and a certificate, never a wrong witness.

### User Story 2 - The search is bounded, prunes soundly and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. A prefix whose fixed part of the
run already fails ends its branch; every full loop that is visited is judged exactly. A search that would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level, hide a solution or hang the
compiler.

**Independent Test**: budget cases on the fixed levels; refusals of invalid input.

**Acceptance Scenarios**:

1. **Given** `r03-g21-fx-small` and budget 5,032, **When** it is solved, **Then** the result is
   `undecided(work: 5,032)`; with budget 5,033 it is `solved` with work 5,033; with budget 1 `undecided(work: 1)`.
2. **Given** `r03-g21-quad` and budget 780, **Then** `undecided(work: 780)`; with 781 `solved` (3 edits, 9
   solutions). `r03-g21-trio` is `undecided` at 336 and `solved` at 337; `r03-g21-cx-late` is `undecided` at 12 and
   `unsolvable` at 13; `r03-g21-cx-wilt` is `undecided` at 3 and `unsolvable` at 4.
3. **Given** `r03-g21-wide` (8 free slots, 390,625 loops) and budget 20,000, **Then** `undecided(work: 20,000)`.
4. **Given** budget 0, budget 100,000,001 or a start that is not a board, **When** the solver is called, **Then** it
   throws `BloomSolverError` with reason code `r3-g21.solver` before any work (budget checked first).
5. **Given** any of the 24 small levels or `r03-g21-wide`, **Then** the search has one variable per free loop slot
   (1 … 6 on the 24, whose horizons run 6 … 48; 8 on wide), never one per tick, and its work is at most the whole tree
   Σ (n + 1)^k (k = 0 … F), below it on wide at 20,000 (clarify C5). The model predicts it equal on 14 of the 24
   (for example quad 781, cx-line 341) and below it on the other 10 (model-only; confirmed by the test).
6. **Given** the level limits (at most 8 free slots of 5 values), **Then** the default budget, 500,000, is at least
   their whole tree of 488,281 nodes (clarify C2).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: the checker accepts every certificate of the small levels and refuses tampered ones.

**Acceptance Scenarios**:

1. **Given** `r03-g21-cx-wilt` and `r03-g21-cx-late` (both `certifiedImpossible`), **When** they are solved, **Then**
   each is `unsolvable` and its certificate (3 and 9 entries) proves count 0, so both flags are honest.
2. **Given** `r03-g21-cx-cascade` (one syncing loop), **When** its certificate (9 entries) is checked, **Then** it
   proves 1; fx-small's (3,775 entries) proves 68.
3. **Given** fx-small's certificate with entry 5 removed, the full-vector dead end at entry 3 relabelled a solution,
   solution entry 170 relabelled a dead end of constraint 1, or dead end 0 relabelled constraint 0, **Then** the
   checker refuses it (`gap(entry: 5)`, `notSolved(entry: 3)`, `notViolated(entry: 170)`, `notViolated(entry: 0)`).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting edit from the witness target. The run judges it as not syncing
and the solver gives the reason a commit would report, so that tests and hints can show "this nearly brings every
flower into bloom together, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness edits + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast loop.

**Acceptance Scenarios**:

1. **Given** fx-small's witness, **When** the contrast is read, **Then** it is s0 to `f0` with `wilted:8:2`, and the
   play's commit after witness and contrast is `failedCommit:wilted:8:2`.
2. **Given** `r03-g21-sf-06` (target `0211`), **Then** the contrast skips s0 to `f0` (`1211` still syncs) and is s0
   to `f1` with `wilted:3:0`; `r03-g21-tight`'s contrast is s0 to `calm` with `unsynced`.
3. **Given** `r03-g21-tight` solved from the start `011` (a syncing loop), **Then** the result is `trivial` with 0
   edits and the contrast skips s0 to `f0` (`111`, `synced:4`) and is s0 to `f1` with `wilted:7:1`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: a pinned digest of a fixed 22-action list on `r03-g21-fx-small`.

**Acceptance Scenarios**:

1. **Given** the 22-action list of §Model predictions, **When** it is replayed, **Then** each action's acceptance or
   refusal, loop, edits and outcome equal the list and the digest equals the pinned value on host, iOS 27.2 and iOS
   26.5; action 5 with `f2` instead of `f1` changes it.

### Edge Cases

- **The start already syncs:** R03-G21-01 refuses such a level at load (`r3-g21.startSolved`,
  `PhaseGardenLevel.swift:245`), so `trivial` arises only when the solver is given another start (a hint query from a
  syncing loop). The result then has 0 edits and a contrast when one exists (`r03-g21-tight` from `011`: s0 to `f1`,
  `wilted:7:1`; from `100`: s0 to `calm`, `unsynced`; `r03-g21-locked` from `02102`: s0 to `f0`, `wilted:1:0`).
- **Ties:** every value costs 0 or 1, so the edit count is the changed count and ties go to the first vector in
  odometer order (`r03-g21-tight`: `100` and `101` are both 1 edit away and sync; `100` is kept).
- **Pruning never cuts a solution:** a slot whose tick is past t* is never judged, whatever the start run shows
  (counterexample 1).
- **A dial distance is not an edit count:** setting a slot from `f2` to `calm` is one edit, not three steps
  (counterexample 3).
- **A locked slot:** it is decided at the root with its stored value, never edited, and a start that changes it is
  not a board; a start that changes only free slots is (`r03-g21-locked` from `02300` is accepted).
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true (counterexample 2).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the edit after the
  budget with `budgetExhausted`, so the witness checker returns false and R03-G21-03 must give such a level a larger
  budget or refuse it. `r03-g21-fx-b2` (a data-only test literal, never a curriculum level: fx-small's data with
  budget 2) is such a level: its witness has 3 edits and the play refuses the third. `r03-g21-tight` (budget 1) is the
  opposite boundary: its 1-edit witness fits and its contrast is not playable after it.
- **A huge level:** `r03-g21-wide` (8 free slots of 5 values; no prefix of it is a dead end, so the search visits its
  whole tree) is `undecided` at the test budget of 20,000 nodes, the only budget at which a test or probe searches it;
  at the default budget it is `solved` after 488,281 nodes, a model-only figure (clarify Q12, C4).
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2102-001**: The solver MUST search the variables of `domainSizes` depth first in variable order with values
  in ascending order (odometer order), through the lifted unit-cost `CheapestDialSearch.run` (clarify C1), which runs
  the shared `ProductSearch.run` with the run's `firstViolation` as the dead-end judge and records every solution
  into the shared `CheapestSolution` over 0/1 cost rows (clarify Q1, Q3).
- **FR-R03G2102-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a decided failure, judges every full vector it reaches with the committed rule, and counts every syncing
  loop. It MUST call no second judgement or run beside the run's public rules (clarify Q2, Q13). It MUST branch once
  per free loop slot (one variable per free slot, never one per tick) and visit each loop at most once, keeping no
  visited set, run-state cache or judgement memo, so its work is at most the whole tree Σ (n + 1)^k (clarify C5).
- **FR-R03G2102-003**: The witness MUST minimise the edit count from the start (the number of free slots whose value
  differs), with ties broken by the first vector in odometer order.
- **FR-R03G2102-004**: The witness MUST list its edits as puzzle moves in free-slot order, one `GustEdit(slot:value:)`
  per changed slot, and every edit MUST be accepted by `PhaseGardenPuzzle.apply`, ending at the target.
- **FR-R03G2102-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  single assignment), and MUST return `undecided(work:)` with the work spent when the budget runs out first. The
  default budget MUST be 500,000 and MUST decide every valid level: it is at least the whole tree of the level limits
  (8 free slots of 5 values, 488,281 nodes; clarify C2).
- **FR-R03G2102-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:certificate:)` or
  `undecided(work:)`; the witness carries the target, edits, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag`, and the target is judged again by `physicalJudge` before it is returned.
- **FR-R03G2102-007**: The puzzle MUST expose the board rule of clarify Q8 (`PhaseGardenPuzzle.isBoard`): exactly
  `loop` values, each 0 … n, every locked slot its stored value; the solver MUST refuse a start that is not a board
  before any work, after the budget check.
- **FR-R03G2102-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first move whose loop does not sync, with its physical judgement), or nil when every move
  still syncs.
- **FR-R03G2102-009**: A witness checker MUST re-verify a witness from the level's start loop using only the public
  rules: the target is a board, the move count equals the changed entries, the puzzle accepts every edit and reaches
  the target, `physicalJudge` is `synced`, and the play over the witness actions plus a commit ends `solved` exactly
  when the edits fit the level budget and the level is not `certifiedImpossible`. A certificate checker MUST
  re-verify a certificate from the level alone (domain sizes first, then the shared `RefutationChecker` with
  `violates` and the physical judgement) and return the proven count.
- **FR-R03G2102-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is unchanged), so a
  list of n actions chains n + 1 fingerprints; a non-failing probe MUST print `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action5-f2 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`,
  `PROBE wide-20k-ms <n>` and `PROBE wide-20k-work <n>`.
- **FR-R03G2102-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g21.solver`); no input traps.
- **FR-R03G2102-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on the small unique levels of SC-R03G2102-007 (valid, shortest equal to
  the edit count, one solved state).
- **FR-R03G2102-013**: VisualCoreSimulation MUST provide the unit-cost overload
  `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` of clarify C1. It MUST return nil before any work,
  without calling `violated`, for malformed dials (unequal lengths, a size below 1, a start index outside its
  domain). It MUST rethrow the shared search's refusals unchanged. It MUST keep the solution with the fewest changed
  entries, the first in odometer order of a tie, with `bestCost` equal to `bestChanged`. It MUST list one step per
  changed entry in index order, with delta `best − start`, or nil exactly when no solution is kept. The ring-and-line
  overload, its tests and its callers MUST stay unchanged, and the API baseline MUST gain exactly that one line.

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `PhaseGardenLevel` | any valid level (R03-G21-01) |
| `start` | `GustLoop?` | a board of the level (FR-R03G2102-007); nil means the level's start loop |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 500,000 |
| `actions` (replay) | `[PhaseGardenAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `BloomWitness` | checked against the level's start loop only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes equal `domainSizes(level)` (n + 1 per free slot) |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, and the same inputs give the same result and the same certificate on every platform.
- Every public and internal declaration carries `///` documentation with its cost; `documented-decls` for the Phase
  Garden module goes from 113 to 142 public declarations with 0 undocumented (§Lessons). The VisualCore API baseline
  gains exactly 1 line, the unit-cost overload (clarify C1), documented like its neighbours.
- Memory: one prefix of at most 8 entries, the kept solution and at most 65,536 certificate entries; no state set and
  no judgement memo are stored. By arithmetic (an entry of at most 8 `Int`, about 150 bytes with overhead) the
  certificate stays under about 10 MB in the worst case; the largest certificate of the tests is fx-small's 3,775
  entries. Measured on the host only; device memory waits for the device campaign after ImplementationLock-100.
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  the entitlement stays the shared premium purchase (UA-F08) and no level is unlocked or gated here; original code
  over textbook depth-first enumeration with refutation, no third-party source or asset.
- Every test class runs in under 30 seconds locally (measured as a probe, not asserted); `r03-g21-wide` is searched in
  the tests and the probe only with a budget of 20,000 (clarify C4: the solver class about 7 … 9 s in a debug build,
  where 100,000 nodes would bring it to about 22 … 24 s).

### Key Entities

- **Witness**: the target loop, the edits, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle edit from the target and the judgement it earns (`wilted` or `unsynced`).
- **Certificate**: the shared refutation over the slot domains (n + 1 per free slot); its checker judges dead ends by
  `violates` and solutions by `physicalJudge`.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

Each criterion is a measurable outcome; **Evidence** names the oracle or runtime that proves it.

- **SC-R03G2102-001**: On 24 of 24 decidable test levels (every R03-G21-01 fixed level but `r03-g21-wide`, the three
  data-only levels and the 12 seeded levels, each at most 4,096 loops) the verdict, edit count, solution count, work
  and certificate size equal the predicted values, and the edit count equals the fewest edits of an exhaustive reach
  from the start; the 12 seeded levels split 3 with no syncing loop, 3 with exactly one and 6 with more (clarify C3).
  **Evidence:** the independent model (§Model predictions and its prediction digest); a breadth-first count in the
  tests (`host-core`).
- **SC-R03G2102-002**: On 24 of 24 of those levels the solution count equals the number of syncing loops.
  **Evidence:** a plain enumeration of every loop with the physical judgement, in the tests and in the model.
- **SC-R03G2102-003**: The work budget is honoured at 12 of 12 boundaries (fx-small 1, 5,032 and 5,033; quad 780 and
  781; trio 336 and 337; cx-late 12 and 13; cx-wilt 3 and 4; wide 20,000) with the reported work equal to the counted
  nodes; 7 of 7 invalid requests are refused before any work, the budget first (budgets 0 and 100,000,001; 5 non-board
  starts: fx-small with 5 values, with 7 values, with a value 4, with a value −1, `r03-g21-locked` with s1 changed);
  `02300` on `r03-g21-locked` is accepted as a board; a solve without a budget equals one with 500,000 on fx-small
  (work 5,033), and the default covers the 488,281-node whole tree of the largest valid level (clarify C2). On 25 of
  25 levels (those 24 and wide) the search makes one decision per free loop slot, never one per tick, and its work
  is at most the whole tree (equal on 14 of the 24 by the model; model-only until the test confirms it); the solver
  keeps no judgement memo (clarify C5).
  **Evidence:** the solver tests (`host-core`, `searchBranchesOncePerLoopSlot`); the `no-judgement-memo` run-check;
  the model.
- **SC-R03G2102-004**: 100% of the certificates of those levels are accepted and prove the predicted count; 6 of 6
  corrupted certificates are refused with the stated reason (the 4 tampered certificates of User Story 3; entry 252, a
  prefix of 5 entries, relabelled a solution, `.size`; domain sizes 5 per variable instead of 4, `.size`, before any
  entry). **Evidence:** the shared certificate checker judging with the run's public rules only; the model's checker.
- **SC-R03G2102-005**: 100% of the reported contrasts carry the reason the physical run gives their loops; on 10 of 10
  eligible fixtures (fx-small, cx-cascade, pair, trio, quad, locked, cx-line, sf-06, sf-08, sf-10) a commit after the
  witness and the contrast reports exactly that reason; 2 of 2 skip cases (sf-06 at its target, tight from `011`)
  skip the still-syncing first move. **Evidence:** the play in the tests; the model.
- **SC-R03G2102-006**: The replay digest of the fixed 22-action list is identical on 3 of 3 runtimes and equals the
  pinned value, written in only after two agreeing exit-0 host runs (RECORD rule); 1 changed action changes it; the
  probe prints every promised field; the locked-slot refusal on `r03-g21-locked` (s1 to `f0` at tick 0, `lockedSlot`,
  cue `lockSlot`) leaves the fingerprint unchanged. **Evidence:** the host (`host-core`, `probe`), the iOS 27.2
  simulator (`core-27`) and the iOS 26.5 simulator (`core-26`).
- **SC-R03G2102-007**: On 4 of 4 small unique levels whose witness fits the budget and that are not flagged
  (`r03-g21-cx-cascade`, `r03-g21-sf-01`, `r03-g21-sf-10`, `r03-g21-sf-12`) an independent exhaustive check agrees
  with the solver: valid, shortest equal to the edit count, one solved state. **Evidence:** `PuzzleValidator.certify`
  (uniqueness `.goal`, `maxLength` the level budget).
- **SC-R03G2102-008**: 3 of 3 counterexamples are reported exactly as written; 26 of 26 R03-G21-01 pinned values (ten
  level fingerprints, two readout hashes, nine judgement digests, the play-script chain, the fx-small search work and
  dead ends and the two validator explored counts) are unchanged; R03-G21-01's 10 source and test files are
  byte-identical. **Evidence:** the counterexample tests, the 26 values that 9 `checkPin` call sites of
  `PhaseGardenCoreTests` evaluate (`host-core`), and `g2101-unchanged`.
- **SC-R03G2102-009**: The lifted unit-cost search reproduces 100% of the predicted synthetic values of §Model
  predictions: 9 cases (A … H, A-line through the existing overload), 4 malformed starts nil with the judge never
  called, and 3 refusals. It agrees with a hand composition on every shape of its sweep and with the Phase Garden search
  on 24 of 24 test levels. The ring-and-line search keeps its documentation, body and tests byte-identical, so its 8
  call sites behave bit for bit as before, and the API baseline gains exactly 1 line. **Evidence:** `host-vc`, `vc-27`,
  `vc-26`, `dial-lines`, `dial-tests-unchanged`, `api`, `documented-api-sim`, `reference-1`, `reference-2`; the model's
  `lift.py`.

## Model predictions

An independent Python model was built on 2026-12-25 for this specify step (`run_all.py` with `rules.py`, `levels.py`,
`search.py`, `solver.py`, `gen.py`, `pins.py`, `report.py`, `cx.py`, `replay.py`, `wide.py` and, from clarify C1,
`lift.py`; runnable as
`VC_REPO=<repo> python3 run_all.py` from any directory; kept with the lead's private scripts, never committed). Its
rules were written from the rule text of R03-G21-01 (decisions 1 … 8) and the committed `violations`; before use it
reproduces all 26 pinned values of `PhaseGardenCoreTests`, read from the committed test files: the ten level
fingerprints, both readout hashes (`790d7c7b…`, `4630d7a1…`), the nine judgement digests, the 77-action play-script
chain `dd36c994…`, the fx-small search's work 5,033 and dead ends `1:3707`, and the validator's explored counts 694 and
4,096. Its constraint form agrees with the physical judgement on all 11,088 full vectors of the 24 small levels and is
sound on all 3,681 of their proper prefixes. The solver model transcribes `ProductSearch.run` (the budget checked, the
work counted and the prefix judged on every node, the root included), `CheapestSolution`'s keep rule over 0/1 rows,
the contrast order and `RefutationChecker.verify` (size pass, tiling, judgements); its counts agree with a plain
enumeration and with a breadth-first walk on all 24 small levels, and its certificates prove their counts. Edits are
written `s<k> <flower>` (`calm` or `f<i>`); dead ends by constraint (0 unsynced, 1 wilt); loops as lines. Prediction
digest of the whole model output: `f346dcd0fdb531694d4564ff147b33318d7def8b648d6690b5a4d5f5fdda89aa` (two agreeing runs
after clarify; the output before `lift.py` is unchanged, and the specify digest `32b7328b…` covered it alone).

| Level | Verdict | Edits / budget | Solutions | Work = timeline runs | Certificate entries (dead ends) | Target (judgement) | Witness edits | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g21-fx-small` | solved | 3 / 6 | 68 | 5,033 | 3,775 (1: 3,707) | `020202` (`synced:8`) | s1 f1, s3 f1, s5 f1 | s0 f0, `wilted:8:2` |
| `r03-g21-cx-cascade` | solved | 2 / 3 | 1 | 13 | 9 (1: 8) | `22` (`synced:3`) | s0 f1, s1 f1 | s0 calm, `wilted:3:0` |
| `r03-g21-cx-wilt` | unsolvable | — / 3 | 0 | 4 | 3 (1: 3) | — | — | — |
| `r03-g21-cx-late` | unsolvable | — / 3 | 0 | 13 | 9 (0: 3, 1: 6) | — | — | — |
| `r03-g21-pair` | solved | 2 / 4 | 2 | 40 | 27 (1: 25) | `220` (`synced:5`) | s1 f1, s2 calm | s0 calm, `wilted:5:0` |
| `r03-g21-trio` | solved | 2 / 6 | 3 | 337 | 253 (1: 250) | `1110` (`synced:6`) | s1 f0, s2 f0 | s0 calm, `wilted:6:1` |
| `r03-g21-quad` | solved | 3 / 8 | 9 | 781 | 625 (1: 616) | `0202` (`synced:8`) | s0 calm, s1 f1, s3 f1 | s0 f0, `wilted:6:2` |
| `r03-g21-locked` | solved | 1 / 6 | 16 | 25 | 19 (1: 3) | `02102` (`synced:2`) | s0 calm | s0 f0, `wilted:1:0` |
| `r03-g21-wide` (default, model only) | solved | 1 / 40 | 45,198 | 488,281 | nil (past 65,536) | `00000001` (`synced:28`) | s7 f0 | s0 f0, `wilted:43:3` |
| `r03-g21-tight` | solved | 1 / 1 | 5 | 40 | 27 (0: 6, 1: 16) | `100` (`synced:4`) | s2 calm | s0 calm, `unsynced` |
| `r03-g21-fx-b2` (data-only) | solved | 3 / 2 | 68 | 5,033 | 3,775 (1: 3,707) | as fx-small | as fx-small | as fx-small |
| `r03-g21-cx-flag` (data-only) | solved | 2 / 3 | 1 | 13 | 9 (1: 8) | `22` (`synced:3`) | s0 f1, s1 f1 | s0 calm, `wilted:3:0` |
| `r03-g21-cx-line` (data-only) | solved | 1 / 2 | 45 | 341 | 256 (1: 211) | `0012` (`synced:7`) | s0 calm | s0 f0, `wilted:7:0` |

Every witness within its budget replays through the play to `solved`; `r03-g21-fx-b2`'s third edit is refused
(`budgetExhausted`) and `r03-g21-cx-flag`'s commit ends `impossible`. On every fixture with witness + 1 ≤ budget that is
not flagged the play's commit after the contrast reports the contrast's reason. Both flagged R03-G21-01 fixtures are
proven honest (count 0). Budget boundaries pinned by the tests: fx-small 5,032 / 5,033 and 1, quad 780 / 781, trio
336 / 337, cx-late 12 / 13 (`unsolvable` at 13 with its 9-entry certificate), cx-wilt 3 / 4. `r03-g21-wide` at the
test budget of 20,000 nodes is `undecided(work: 20,000)` after 20,000 timeline runs and 2,480 syncing loops met. The
pruning is the constraint form at work: fx-small is decided in 5,033 nodes against the 5,461 of a plain tree of four
values over six slots; wilts there come late (tick 8 after a loop of 6), so most of its dead ends are full vectors.
Data-only fingerprints (model): fx-b2 `d36bdda38f8e4acb608d342f8b016336e6c05d4345655609687d9ad94f8c65a5`, cx-flag
`23528a0f4ecec147e207c20969761fc0681bbf372b3e68a1d69efc8ec4afb9e8` (flag true), cx-line
`b3c0ab02f77e39e2bb66743c99322bb7fd104bfd651589e9a24d1bcdaad86eea`.

**Tampered certificates (fx-small, 3,775 entries; entries 0 … 3 are the full-vector dead ends `000000` … `000003` by
constraint 1; the first solution is entry 170; entry 252 is the first dead end shorter than a full vector, a prefix of
5 entries):** entry 5 removed → `gap(entry: 5)`; entry 3 relabelled a solution → `notSolved(entry: 3)`; solution 170
relabelled a dead end of constraint 1 → `notViolated(entry: 170)`; entry 0 relabelled constraint 0 →
`notViolated(entry: 0)`; entry 252 relabelled a solution → `.size` (the size pass runs before the judgements); domain
sizes 5 per variable → `.size`, before any entry.

**Unit-cost lift (`lift.py`, clarify C1).** The model transcribes the proposed overload: nil for malformed dials,
the shared search over the caller's `violated`, the keeper over 0/1 rows, one step per changed entry. Synthetic judge:
constraint 0 is a full vector whose sum is not a multiple of 5, constraint 1 is two neighbouring decided entries that
are equal, otherwise nil. Keep limit 65,536 and an unbounded budget unless stated. Vectors are written as lines and
steps as (entry, delta).

| Case | Sizes / start / budget | Work, finished | Solutions | Certificate (dead ends) | Best, cost = changed | Steps |
|---|---|---|---|---|---|---|
| A | 5,5,5 / 432 | 131, yes | 16 | 105 (0: 80, 1: 9) | `032`, 1 | (0, −4) |
| A-line (the existing overload, `wraps` all false) | 5,5,5 / 432 | 131, yes | 16 | 105 (0: 80, 1: 9) | `424`, cost 3, 2 changed | (1, −1), (2, +1), (2, +1) (single line moves) |
| B | 5,5,5 / 014 (a solution) | 131, yes | 16 | 105 | `014`, 0 | none (empty) |
| C | 5,5,5 / 432 / budget 130 | 130, no | 16 | nil | `032`, 1 | (0, −4) |
| D | 5,5,5 / 432 / budget 9 | 9, no | 1 | nil | `014`, 3 | (0, −4), (1, −2), (2, +2) |
| E | 5,5,5 / 432 / budget 1 | 1, no | 0 | nil | none | nil |
| F | 5,5,5 / 432 / keep limit 10 | 131, yes | 16 | nil | `032`, 1 | (0, −4) |
| G | 3,4,2,5 / 2310 | 104, yes | 11 | 77 (0: 56, 1: 10) | `1310`, 1 | (0, −1) |
| H | none / none / budget 1, keep 1 | 1, yes | 1 | 1 | empty, 0 | none (empty) |

Case A's first solution is certificate entry 5 (`014`). Malformed dials return nil with the judge never called:
sizes 5,5 with start `0` (lengths differ), with start 0,5, with start 0,−1, and sizes 5,0 with start 0,0. Refusals
are rethrown unchanged: budget 0 → `budget(0)`, 65 entries of size 1 → `variables(65)`, keep limit −1 →
`keepLimit(-1)`. On the Phase Garden levels the overload over `firstViolation` agrees with the hand-composed solver on
24 of 24 test levels (work, solution count, certificate, best vector and edits) and on `r03-g21-wide` at 20,000 nodes
(unfinished, 2,480 solutions, best `00000001`).

**Seeded small levels** `r03-g21-sf-01` … `-12` (seed 2102, R03-G21-01's test LCG; 2 … 3 flowers of cycle 3 … 10,
phases below the cycle, stamina 0 … 2, each ordered flower pair linked with chance 1/3 and nudge 1 … 3, loop 2 … 5,
one locked slot with chance 1/3, hold 0 … 4, horizon loop + 4 … loop + 33; drawn in order and kept while valid, at most
1,024 loops and their kind under the quota 3 unsolvable, 3 unique, 6 several; 37 draws; budget = witness edits +
0 … 2, or 1 … 6 for an unsolvable level, which is flagged `certifiedImpossible`; every level valid under R03-G21-01).
Data: cycles C, start phases P, stamina st, links `from>to+nudge`, loop L, start loop, locked slots, hold, horizon H,
budget b. The tests hold the literals.

| Level | Data | Result |
|---|---|---|
| `r03-g21-sf-01` | C 5,5,8 P 4,3,1 st 1,2,0 links 0>2+1 L2 start 12 hold 0 H16 b1 | solved 1 (s0 calm); 1 sol; work 21; 16 entries; `synced:6`; contrast s0 f0 `wilted:5:0` |
| `r03-g21-sf-02` | C 10,5,9 P 4,1,2 st 0,1,1 links 2>1+3 L5 start 21032 hold 1 H9 b1 | solved 1 (s1 calm); 173 sol; work 1,093; 820 entries; `synced:6`; contrast s0 f0 `wilted:5:0` |
| `r03-g21-sf-03` | C 8,9,7 P 3,7,0 st 1,2,0 links 1>2+1 2>0+1 L2 start 10 hold 0 H30 b2 flagged | unsolvable; work 21; 16 entries; proves 0 |
| `r03-g21-sf-04` | C 5,10,10 P 1,3,0 st 0,0,1 links 1>0+1 L2 start 02 locked 1 hold 1 H10 b6 flagged | unsolvable; work 5; 4 entries; proves 0 |
| `r03-g21-sf-05` | C 9,8,3 P 7,1,1 st 1,0,0 links 2>1+1 L3 start 121 hold 1 H15 b5 flagged | unsolvable; work 17; 13 entries; proves 0 |
| `r03-g21-sf-06` | C 6,4 P 2,0 st 0,1 no links L4 start 2211 hold 2 H37 b3 | solved 1 (s0 calm); 33 sol; work 91; 61 entries; `synced:3`; contrast s0 f1 `wilted:3:0` (skips s0 f0) |
| `r03-g21-sf-07` | C 4,7 P 3,3 st 2,0 links 0>1+2 L5 start 11001 locked 2 hold 2 H19 b1 | solved 1 (s0 f1); 27 sol; work 49; 33 entries; `synced:1`; contrast s0 calm `wilted:2:1` |
| `r03-g21-sf-08` | C 6,7,6 P 2,1,0 st 0,1,0 links 1>0+1 1>2+3 L5 start 10032 locked 3 hold 1 H20 b4 | solved 2 (s0 f1, s2 f1); 28 sol; work 109; 82 entries; `synced:4`; contrast s0 calm `wilted:4:0` |
| `r03-g21-sf-09` | C 3,7 P 2,1 st 2,2 no links L3 start 011 hold 2 H16 b1 | solved 1 (s1 calm); 8 sol; work 40; 27 entries; `synced:6`; contrast s0 f0 `wilted:5:0` |
| `r03-g21-sf-10` | C 9,7,8 P 3,3,5 st 0,0,0 links 2>0+3 L2 start 30 locked 1 hold 3 H20 b3 | solved 1 (s0 f1); 1 sol; work 5; 4 entries; `synced:3`; contrast s0 calm `wilted:3:0` |
| `r03-g21-sf-11` | C 6,8,4 P 4,4,2 st 1,1,1 links 1>2+2 2>1+1 L2 start 32 hold 3 H26 b1 | solved 1 (s0 calm); 5 sol; work 21; 16 entries; `synced:2`; contrast s0 f0 `wilted:5:0` |
| `r03-g21-sf-12` | C 10,6,9 P 6,4,5 st 2,2,1 links 2>1+1 L2 start 21 hold 2 H26 b1 | solved 1 (s1 f1); 1 sol; work 21; 16 entries; `synced:4`; contrast s0 calm `wilted:10:1` |

**Replay list on fx-small** (budget 6, start `010101`; the model's digest
`b552787b86d8df327510e2f0df53e98e28f9241595d201961afbcca5ff731ff7` is pinned only after two agreeing host runs; action 5
with `f2` gives `8af9bbfa721a6a1c9dc1636a2ce819aa84d41069949d13ee161f0d8c19b092ef`; the empty list gives the start
fingerprint's chain `c72331baec6cc99d74c9cb43272eafab067a303bff62d2388c842c1ecd4fe5a2`):

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo |
| 2 | redo t0 | nothingToRedo |
| 3 | setGust s6 f1 t1 | unknownSlot (cue shakeSlot) |
| 4 | setGust s1 f3 t1 | unknownFlower (cue shakeSlot) |
| 5 | setGust s1 f1 t1 | accepted, 1 edit (`020101`) |
| 6 | setGust s3 f1 t1 | staleTick |
| 7 | commit t2 | failedCommit `wilted:8:2`, 1 edit |
| 8 | setGust s1 f1 t3 | unchanged |
| 9 | setGust s3 f1 t3 | accepted, 2 edits (`020201`) |
| 10 | setGust s5 f1 t4 | accepted, 3 edits: the witness target (`020202`, `synced:8`), not committed |
| 11 – 13 | setGust s0 f0 t5, s0 calm t6, s0 f0 t7 | accepted, 4, 5, 6 edits (`120202` after 11 and 13, `020202` after 12) |
| 14 | setGust s0 calm t8 | budgetExhausted (cue flashBudget) |
| 15 | undo t9 | 5 edits, the target |
| 16 | redo t10 | 6 edits, the contrast loop `120202` |
| 17 | commit t11 | failedCommit `wilted:8:2` (the contrast's reason) |
| 18 | undo t12 | 5 edits, the target |
| 19 | restart t13 | 0 edits, the start |
| 20 | undo t14 | 5 edits, the target |
| 21 | commit t15 | solved |
| 22 | setGust s0 f0 t16 | levelEnded |

fx-small locks no slot, so `lockedSlot` is shown on `r03-g21-locked` (s1 to `f0` at tick 0 is refused with cue
`lockSlot`, the fingerprint unchanged).

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (the loop line, the edits, the outcome and the level fingerprint; not the tick), pinned on
  the host and both simulators, so it is equal across process launches. The archived "snapshot every 120 ticks" is met
  by the run itself: a horizon is at most 120 ticks and is recomputed from the level and the loop.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G21-01's nine typed rejections and cues (`levelEnded`, `staleTick`, `unknownSlot`, `unknownFlower`,
  `lockedSlot`, `unchanged`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`; `PhaseGardenPlay.swift:55 … 96`);
  the replay digest records the unchanged state after each one.
- **Impossible states:** a start that is not a board (not `loop` values, a value outside 0 … n, a locked slot
  changed) is refused before any work. The following cannot occur; each row gives its argument and the test that will
  assert it (names proposed):

| # | Cannot occur | Argument | Asserting test |
|---|---|---|---|
| 1 | a `stranded` solver result (solutions exist, none reachable) | an edit sets any free slot to any other value, so every board reaches every other | `everyLoopIsReachableSoNoStrandedResult`: breadth-first reach of all (n + 1)^F loops on the 24 small levels (11,088 loops) |
| 2 | a kept target that `physicalJudge` does not sync | `firstViolation` on a full vector is nil exactly when `physicalJudge` is `synced` (R03-G21-01); if it failed, the answer is `undecided(work: 0)`, never a wrong witness | `fullVectorJudgementAgreesWithThePhysicalRun` (11,088 vectors) |
| 3 | a nil outcome of the unit-cost search, or a refusal of the shared search other than its budget (`domain`, `variables`, `keepLimit`) | sizes are n + 1 ≥ 3, the start is a board (values 0 … n), at most 8 ≤ 64 variables, keep limit 65,536 ≥ 0 | `sharedSearchNeverRefusesBeyondTheBudget` (wide at 20,000 and all 24 levels; nothing but `.budget` reaches the error mapping and no outcome is nil) |
| 4 | a solution the keeper refuses, so a solvable level has no best | every solution is a full vector inside its domains and the unit rows have n + 1 entries per variable | the same test: `best` is non-nil exactly when the solution count is above 0; the lift's own tests (cases A … H) |
| 5 | a contrast reason `synced` or `impossible` | `PuzzleContrast` takes only non-nil reasons and the reason is `physicalJudge`, which never says `impossible` | `contrastCommitGivesTheContrastReason` over every contrast |
| 6 | a witness edit of a locked slot, or more edits than changed slots | locked slots are not variables; one edit per changed variable | `witnessesNeverEditALockedSlotAndCountTheirChanges` |
| 7 | `slotID` or `flowerID` nil in `actions(for:in:)` | the target is a board: slots 0 … loop − 1, values 0 … n | `everyWitnessListsItsActionsAndVerifies` (n + 1 actions per witness) |
| 8 | `lockedSlot` in the fx-small replay | fx-small locks no slot | `actionListIsAsStated`; `lockedSlotIsRefusedOnLocked` shows it on `r03-g21-locked` |
| 9 | the no-violation branch of `violations` for a prefix longer than the variables or with a value outside 0 … n | `ProductSearch` builds only prefixes of at most F entries inside their domains | `certificateEntriesStayInsideTheDomains` (every entry of every kept certificate) |
| 10 | `trivial` from a level's own start | the loader refuses a syncing start (`startSolved`) | `levelStartsAreNeverTrivial` (all 24 levels plus wide at 20,000 never return `trivial`) |

- **UI behaviour:** none in this feature. Hints (R03-G21-07) will use the witness and the contrast. No shader, touch
  or accessibility surface exists here: GLSL3 portability belongs to R03-G21-05 and the shader regression to
  R03-G21-09, touch to R03-G21-06, VoiceOver, Dynamic Type and Reduce Motion to R03-G21-07, and the system
  accessibility audits to the device campaign.
- **Code-only art acceptance:** this feature adds no renderer or UI change and draws nothing. Actual screenshots
  captured from the GL renderer, never mockups, start with the game's visual gates, the scene compiler and the GLSL
  look (R03-G21-04 and R03-G21-05), as code-only procedural art (the archived "overlapping spectral petal states form
  temporal mandalas"); the solver only supplies their witnesses.
- **Limits:** default work budget 500,000 nodes, maximum 100,000,000; certificates up to 65,536 entries; at most 8
  variables per search; every test class runs in under 30 seconds locally (measured, not asserted).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every loop on 2026-12-25; the tests repeat them.

1. **Pruning waits for the first undecided slot.** `r03-g21-fx-small` (R03-G21-01's certified fixture; 4,096 loops):
   its start run is `wilted:8:2`, and the loop with every free slot calm, `000000`, is `wilted:8:2` too; the committed
   root judgement violates nothing, because t* = 0 (slot 0 is undecided) and 0 + 1 + 4 ≤ 24. A solver that judged
   every prefix by the whole run with undecided slots read calm, or read as the start's values, would end after one
   node and report `unsolvable`; the start-read judge does so on all 9 small fixed levels, the calm-read judge on 8 of
   them. The solver must return `solved` in 3 edits (s1, s3, s5 to `f1`; 68 solutions, work 5,033, 3,775 certificate
   entries) with contrast s0 to `f0`, `wilted:8:2`.
2. **A dishonest impossibility flag.** `r03-g21-cx-flag` (data-only; 9 loops): the data of `r03-g21-cx-cascade` with
   `certifiedImpossible` true (model fingerprint `23528a0f…`). The play's commit after the witness says `impossible`,
   but the physical search must return `solved` in 2 edits (s0, s1 to `f1`, `synced:3`; 1 solution, work 13, 9
   certificate entries) with `contradictsFlag` true and `verify` false, so that R03-G21-03 refuses the level. A solver
   that trusted the flag, or judged full vectors with `judge` instead of `physicalJudge`, would report `unsolvable`
   (work 13). Its honest twins `r03-g21-cx-wilt` (every loop `wilted:1:1`; the root's 3 children are dead ends) and
   `r03-g21-cx-late` (every loop too late or wilted) return `unsolvable` with 3- and 9-entry certificates that the
   checker accepts with count 0.
3. **An edit is one change of a slot, not a number of dial steps.** `r03-g21-cx-line` (data-only, a model draw; cycles
   4, 8, 4, phases 1, 0, 1, stamina 2, 1, 2, links (0, 2, 1) and (1, 0, 1), loop 4, start `3012` `wilted:8:2`, hold 3,
   horizon 17, budget 2; 256 loops, 45 syncing; valid under R03-G21-01, fingerprint `b3c0ab02…`). The solver must
   return `solved` in 1 edit (s0 to `calm`, target `0012`, `synced:7`; work 341, 256 certificate entries) with contrast
   s0 to `f0`, `wilted:7:0`. The lifted `CheapestDialSearch` with lines (`wraps` false) prices `3 → 0` as 3 steps and
   keeps `2011` instead (2 edits, s0 to `f1` and s3 to `f0`, 2 steps), a witness one edit longer than the minimum; with
   rings the price is again not an edit count. The fewest edits equal the breadth-first count (1) only with 0/1 rows.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `PhaseGardenCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop or
  breadth-first loop beside the shared pieces, or a private copy of `CheapestDialSearch.run` or `BinaryBlockSearch.run`;
- it would add a second judgement, run, bloom rule or decided-slot rule beside the run's `firstViolation`,
  `violates`, `physicalJudge`, `moves` and `applied`, or a judgement memo beside the committed constraint form;
- a shared step already computes the cheapest product setting under 0/1 cost rows with its edits, in which case the
  solver uses it instead of lifting one;
- the lift would copy a committed body, change the ring-and-line overload's signature, documentation lines 45 … 82,
  body or tests, or add a second outcome type for the same fields.

None of these holds (checked 2026-12-25: `PhaseGardenCore` holds the level, run, play and puzzle only; no type named
`PhaseGardenSolver`, `BloomSolverError`, `BloomSolverResult`, `BloomWitness`, `BloomContrast` or `PhaseGardenReplay`
exists under `Packages/`; `CheapestDialSearch` prices ring and line steps only, has no `run(sizes:start:budget:
keepLimit:violated:)`, and `BinaryBlockSearch` takes two values only; no committed solver passes 0/1 rows over more
than 2 values, so the overload copies nothing).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks of the gate (argument lists only, each through `python3 scripts/migration_ledger.py run-check --gate
  R03-G21-02 --name <name> -- <argv>`; plan.md §Compile and test plan gives the final argv of all 33; the table
  names every one of them):

| Check | Command (argv) | Expected |
|---|---|---|
| `baseline` | `git diff --exit-code --stat 9f8ebf63c -- Packages/ExperiencesRound03/PhaseGarden` | before any edit: the module unchanged since its last commit |
| `baseline-head` | `git diff --exit-code --stat 0cd2857a6 HEAD -- Packages/ExperiencesRound03/PhaseGarden Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreSimulationTests` | inputs unchanged since the clarify commit |
| `documented-decls-before` | as `documented-decls` below, before any edit | `public declarations: 113; undocumented: 0` |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in the lift's source or test file |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` | runs 1 and 2 print the RECORD digest and exit 0; the pin only if both agree; run 3 passes with it |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSolverProbeTests` | the six `PROBE` lines of FR-R03G2102-010 |
| `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenReplayTests.swift` | exit 0 and the file listed (no RECORD left) |
| `g2101-unchanged` | `git diff --exit-code --stat 9f8ebf63c -- <the 4 Core files and 6 CoreTests files of R03-G21-01>` | byte-identical |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2102-pg-api.txt --update` | `public declarations: 142; undocumented: 0` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden` | exit 0 |
| `api` | `python3 scripts/check_public_api.py` | `public declarations: 6512`, PASS: the baseline equals the committed one (with R03-G16-04's line) plus exactly 1 added line, the unit-cost overload (clarify C1) |
| `host-vc` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'CheapestDialSearchUnitTests\|CheapestDialSearchTests\|BinaryBlockSearchTests'` | the new suite and both existing suites pass |
| `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` | exit 0 |
| `dial-lines` | `python3 scripts/compare_line_range.py f47afd6f0 Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift 45 82` | exit 0: the ring-and-line overload's documentation and body byte-identical at the same lines |
| `dial-tests-unchanged` | `git diff --exit-code --stat f47afd6f0 -- Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchTests.swift Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift` | byte-identical |
| `vc-27`, `vc-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreSimulationTests --result-name r03-g21-02-vc-27` (and `sim-26.5`, `r03-g21-02-vc-26`) | pass; run as a parallel pair |
| `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenSolver.swift` | exit 0 and the file listed (the solver uses no judgement memo; clarify C5) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new file |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenCoreTests --result-name r03-g21-02-core-27` (and `sim-26.5`, `r03-g21-02-core-26`) | pass, with the pinned replay digest; run as a parallel pair |
| `docs`, `script-tests-a`, `script-tests-b`, `script-tests-c` | as recorded for R03-G20-02 (plan rows 28 … 31) | exit 0 |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` with group c's committed filter (ci.yml:312 at implement) | within 540 s; a warning above 432 s; `ci.yml` is edited only past 459 s: then the heaviest stored-curriculum game of group c moves to group d (own hunk, dated comment), followed by `ci-mirror-d` and the next free `ci-mirror-c-rN` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | pass (VisualCoreSimulation changes; chunk 1 of the seven-step ProjectM reference regression) |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | pass (chunk 2) |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- The lift is installed and pushed first, in its own install window with its baseline line and README row
  (§Lessons); `host-vc`, `documented-api-sim`, `dial-lines`, `dial-tests-unchanged` and `api` run on it before the
  Phase Garden files are installed; `vc-27`, `vc-26` and both reference chunks run once on the final tree.
- Every R03-G21-01 pin is unchanged and its files are byte-identical; the new suites, the lift's included, pass on
  the host and both simulators.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift` (edited, additive): the unit-cost overload
  inserted after line 82 (inside the enum, after the existing overload), and the doc comments of `CheapestDialOutcome`,
  `bestCost` and `steps` reworded in place with the same line count (clarify C1).
- `Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchUnitTests.swift` (new): the synthetic table
  of §Model predictions, the malformed and refusal cases, and the sweep against a hand composition.
- `docs/api/visualcore-public-api.txt` (+1 line) and `Packages/VisualCore/README.md` (the VisualCoreSimulation row).
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenSolver.swift`: the search over the lifted unit-cost
  `CheapestDialSearch.run`, the witness, the contrast, the results, the errors, and `PhaseGardenPuzzle.isBoard(_:)` in
  an additive extension (FR-R03G2102-007), so R03-G21-01's files stay unedited.
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenReplay.swift`: the replay digest, the witness actions, the
  witness and certificate checkers, and the R03-F07 parts.
- `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenSolverTests.swift`: the 24-level table, budget
  boundaries, refusals, certificates and tampering, contrasts, counterexamples, validator agreement and the
  cannot-fire table (the three data-only levels and the 12 seeded levels as literals), the default-budget bound and
  `searchBranchesOncePerLoopSlot` (clarify C2, C5).
- `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenReplayTests.swift`: the 22-action list, its pinned
  digest with the non-failing RECORD helper, the variant and empty digests, the locked-slot refusal, witness actions and
  verification.
- `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenSolverProbeTests.swift`: the non-failing probe suite
  `PhaseGardenSolverProbeTests` (FR-R03G2102-010).
- No edit to any `Package.swift` (the targets exist) or to any other VisualCore file. `.github/workflows/ci.yml` is
  not edited (Phase Garden is in group c; the VisualCore tests run in their existing CI job) unless `ci-mirror-c`
  exceeds 459 s, and then only by the group move of §Lessons (CI group c).
- `README.md` and `docs/automatedtesting.md`: the new files and tests, updated with the gate record.

## Assumptions

- Every decision of §Clarifications is an autonomous assumption under the owner's standing delegation; the clarify
  session of 2026-12-25 revisited the four open points of specify (C1 … C4) and added C5, by the same rule (the safest
  well-supported option, recorded).
- **Second user (clarify C1).** R03-G22-02 (Moire Observatory's solver) adopts the unit-cost overload where its
  variables are set by value; this feature only records that. Snowflake Foundry (R03-G24-02) needs no new step: its
  dials have 3 values, and the committed ring rows already count edits.
- Curriculum caps, such as the edit bands per world (the source caps solver depth per world at 14 … 50 moves, above
  the level budget's 40) and the budget slack, are R03-G21-03's rules, not solver limits.
- The model values above are predictions; the tests that pin them are written in this feature and are the only
  evidence. While a pin reads "RECORD", a non-failing helper prints its value (`PROBE replay-digest <hex>`) and the test
  passes; the value is written in after two agreeing exit-0 host runs, then compared on every run, and a sealed gate
  never holds "RECORD" (`pin-set`).
- **Traceability:** builds on R03-G21-01 (the level, run, play and puzzle contract; pass 2026-12-25, ledger revision
  `a318bc856`, the HEAD at its record, with the module last changed in `9f8ebf63c`), on R03-G03-02 (the shared search,
  certificate and chain), on R03-G06-02 (the shared replay loop), on
  R03-G07-02 (the shared keeper and contrast search), on R03-G11-02 (the search-and-keep step that the lift extends),
  on R03-F07 and R02-F23 (witness shape and validator), all pass.
  Its shape follows the prior two completions of this phase: R03-G19-02 (Pendulum Timeglass, pass 2026-12-25) and
  R03-G20-02 (Time-Lock Labyrinth, converged 2026-12-25, record pending), whose solver, replay, checker, probe and
  RECORD shapes are mirrored here over a non-binary domain, without their whole-block memo (clarify Q13).
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 22403–23460 (the Phase Garden design from line
  22403, "Bring three time-shifted flowers into bloom at the same instant"; state[k + 1] = F(state[k], actions[k])
  with a snapshot every 120 ticks; the solver basis "bounded time-expanded search with cycle memoization"; a
  machine-checkable win witness, rejection cases and a replay hash equal across launches; the R03-G21-02 prompt at line
  22558; the level manifest from line 23220) and line 1088 (the cross-round notes);
  `docs/catalog/experience-catalog.json` (R03-G21); Auto-Creator.md §9.1, the R03-G21 card.

## Open points for clarify

None remain. The four points listed by specify were settled in the clarify session of 2026-12-25: the lift (C1; first
drafted as a deferral, then decided by the lead as the unit-cost overload of `CheapestDialSearch.run` in this gate),
the default budget 500,000 (C2), 12 seeded levels (C3) and `r03-g21-wide` searched at 20,000 nodes in tests and the
probe (C4). The same session made the archived "cycle memoization" explicit and testable (C5).
