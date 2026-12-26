# Research: R03-G21-02 — Phase Garden solver, proof and replay

## 0. Read-only audit (2026-12-25, at commit `0cd2857a6`, the clarify commit)

- `PhaseGardenCore` (R03-G21-01, pass 2026-12-25 04:10 UTC; the ledger's recorded revision is `a318bc856`, the HEAD
  when `record` ran, which is R03-G14-01's seal commit; the record commit is its child `2ba888512`; the last commit
  under `PhaseGarden/` is `9f8ebf63c`, an ancestor of both) holds `PhaseGardenLevel.swift` (413 lines),
  `PhaseGardenRun.swift` (522), `PhaseGardenPlay.swift` (308) and `PhaseGardenPuzzle.swift` (57); `CoreTests` holds
  `PhaseGardenTestFixtures.swift` (276), `PhaseGardenLevelTests.swift`, `PhaseGardenRunTests.swift`,
  `PhaseGardenPlayTests.swift`, `PhaseGardenPuzzleTests.swift` and `PhaseGardenCounterexampleTests.swift` (67 tests in
  5 suites). No solver, replay or board rule. `git diff --stat f47afd6f0 HEAD --
  Packages/ExperiencesRound03/PhaseGarden Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/VisualCore/Tests/VisualCoreSimulationTests` is empty (re-read at analyze, 2026-12-25). Over the whole of
  `Packages/VisualCore` it is not: R03-G16-04's `90691537f` added `Mesh.sectorRing` in VisualCoreScenes (3 files,
  251 lines), which this feature neither reads nor edits.
- `PhaseGardenPuzzle` (`:16`): `rulesID` `r03-g21-phase-garden`, `level`, `start` (the level's `startGusts`),
  `moves(in:)` (= `PhaseGardenRun.moves`: free slots ascending, values 0 … n ascending, the current value skipped; at
  most 8 · 4 = 32), `apply(_:to:)` (= `PhaseGardenRun.applied`), `isSolved(_:)` (`physicalJudge` is `synced`).
- `PhaseGardenRun` (`PhaseGardenRun.swift`): `domainSizes` `:207` (n + 1 per free slot), `gusts(_:values:)` `:216`
  (nil unless one value per variable, each 0 … n; locked slots keep `level.gusts`), `constraintCount` `:199` (2),
  `firstViolation(_:prefix:)` `:231`, `violates(_:prefix:constraint:)` `:241` (false outside 0 ..< 2), `judge`
  `:154`, `physicalJudge` `:163`, `moves` `:172`, `applied` `:188`, `slotID` `:248`, `slot(_:id:)` `:256`, `flowerID`
  `:265`, `value(_:flowerID:)` `:274`; the internal `run` `:398` (ticks 0 … horizon), `scan` `:449`, `judgement`
  `:474`, the private `violations` `:481 … 509` (undecided free slots read calm, one whole run, the scan through t*,
  the first undecided tick, found at `:497 … 500`) and `flags` `:512`.
- `PhaseGardenLevel`: `GustLoop` `:94` (`values`, `gust(atTick:)`, `line`), `GustEdit` `:124` (`slot`, `value`),
  limits `maxFlowers` 4 `:148`, `maxLoop` 8 `:162`, `maxHorizon` 120 `:166`, `maxBudget` 40 `:168`; `gusts` (every
  slot, locked ones included), `locked` (slot indices), `freeSlots` `:330`, `startGusts` `:337`, `flowerCount`,
  `budget`, `certifiedImpossible`. The initializer refuses a level whose start syncs (`r3-g21.startSolved`, `:245`).
- `PhaseGardenPlay` (`:114`): `apply(_:) -> Result<Outcome, ActionRejected>`, `gusts`, `edits`, `outcome`
  (`open`, `failedCommit(BloomJudgement)`, `solved`, `impossible`), `fingerprint` `:192` (level fingerprint, loop line,
  edits and outcome text; never the tick). `PhaseGardenAction` `:31`: `setGust(slot:flower:tick:)`, `undo`, `redo`,
  `restart`, `commit`. Nine refusal reasons with cues (`:55 … 96`).
- `CheapestDialSearch.swift` (VisualCoreSimulation; 83 lines; last changed in `0368d5544`, R03-G11-02; byte-identical
  at `f47afd6f0` and HEAD): header 1 … 7, import 8, `CheapestDialOutcome` doc 10 … 13 and members 14 … 40 (docs of
  `bestCost` 22 … 23 and `steps` 27 … 28; internal initializer 31 … 39), enum doc 42 … 43, enum 44, the ring-and-line
  overload's documentation 45 … 67 and body 68 … 82, closing brace 83. Its callers: seven round-three solvers
  (Standing Wave Garden, Sinewave Sculptor, Photon Orchard, Color Vaults, Spectrum Garden, Interference Orchard,
  Surface Sonata) and `BinaryBlockSearch.swift:87`. Its tests: `CheapestDialSearchTests.swift`,
  `BinaryBlockSearchTests.swift` (VisualCoreSimulationTests). As installed (`73db5de29`): 133 lines, header lines
  6 … 7 and the doc lines 10 … 11, 22 … 23, 27 … 28 and 42 … 43 reworded in place, lines 45 … 82 unchanged
  (`dial-lines` exit 0), the unit-cost overload at 84 … 132 (doc 84 … 105), closing brace 133.
- `ProductSearch.run` (`ProductRefutation.swift:104`) refuses in the order domain, variables (`maxVariables` 64),
  budget, keep limit before any node and calls `violated` once per visited node, the root included; its solution count
  saturates at 2⁶². `CheapestSolution` (`CheapestSolution.swift:12`, `record` `:62`) keeps the least cost, then the
  fewest changed, the first of a tie. `PuzzleContrast.first` (`PuzzleContrast.swift:22`), `PuzzleReplay.digest`
  (`PuzzleReplay.swift:24`) and `replayed` (`:49`), `RefutationChecker.verify` (`ProductRefutation.swift:211`),
  `PuzzleValidator.certify` (`PuzzleValidator.swift:26`).
- `docs/api/visualcore-public-api.txt`: 6,512 lines (a header and 6,511 declarations; `python3
  scripts/check_public_api.py` passes with "public declarations: 6511"; re-read at analyze, 2026-12-25). R03-G16-04's
  lift line (`VisualCoreScenes | func | public static func sectorRing(…`, baseline line 3,854) was committed in
  `90691537f`; at plan time it was still uncommitted in the working tree, when the file had 6,511 lines and the
  check printed 6510. After this gate's lift: 6,513 lines, "public declarations: 6512". The proposed line
  `VisualCoreSimulation | func | public static func run(sizes: [Int], start: [Int], budget: Int, keepLimit: Int,` is
  not in it (the existing overload's line ends `wraps: [Bool], budget: Int, keepLimit: Int,`). As installed: 6,513
  lines, `api` printed "public declarations: 6512" (exit 0), and the proposed line is baseline line 5,074.
- Public declarations of the Phase Garden module today (`check_public_api.py --packages
  Packages/ExperiencesRound03/PhaseGarden`, read-only with a scratch baseline): 113, 0 undocumented. As installed
  (`documented-decls`): 142, 0 undocumented.
- `.github/workflows/ci.yml` line 312: group c of `round03-host-tests` names `PhaseGarden` (and `ColorVaults`, which
  R03-G16-04 moves to group d at its T-022). Latest group c mirror: `R03-G20-02.ci-mirror-c`, 383.97 s of 540 s.
  As installed, `d8af791d7` made that move: the filter at line 312 names `PhaseGarden` and no longer `ColorVaults`.
- Name freedom (whole-word grep under `Packages/`, no match): `PhaseGardenSolver`, `BloomSolverError`,
  `BloomSolverResult`, `BloomWitness`, `BloomContrast`, `PhaseGardenReplay`, `BloomSolverFixtures`, `BloomModelRow`,
  `BloomReplayScript`, `PhaseGardenSolverTests`, `PhaseGardenReplayTests`, `PhaseGardenSolverProbeTests`,
  `CheapestDialSearchUnitTests`, `pinnedReplayDigest` in `PhaseGarden/`. (`GardenWitness`, `GardenContrast`,
  `GardenSolverError` and `GardenSolverResult` exist in other games, hence the `Bloom` prefix.)

## 1. Design compiled outside the repository (2026-12-25)

A scratch SwiftPM package outside the repository held copies of `VisualCoreMath`, `VisualCoreParameters`,
`VisualCoreSimulation` (with the drafted overload appended to `CheapestDialSearch.swift`) and `PhaseGardenCore` (the
four committed files plus drafted `PhaseGardenSolver.swift` and `PhaseGardenReplay.swift` with the declarations of
contracts/solver.md). `swift build` (debug) passed with no warning, and a small executable reproduced, on the first
run: fx-small solved in 3 edits (s1, s3, s5 to value 2), 68 solutions, work 5,033, 3,775 certificate entries proving
68, contrast s0 to value 1 with `wilted:8:2`, `verify` true; budgets 1 and 5,032 `undecided`, 5,033 `solved`; lift
case A work 131, 16 solutions, best `032`, cost 1, steps (0, −4). fx-small took 159 ms (debug). The public-API scan
of the drafted sources gives "public declarations: 142; undocumented: 0" for the Phase Garden module (113 + 29) and
exactly one added VisualCoreSimulation line, the overload's first line. The ring-and-line overload's lines 45 … 82
stayed byte-identical to `f47afd6f0`. The drafts are not the agents' files; they only prove the contract compiles.

## Model (commands)

All in `.autonomy/private/lead-scripts/g2102` (git-ignored); copy the folder and run from the copy:

- `VC_REPO=<repo> python3 run_all.py` — pins, report, cx, replay, wide, lift in order; prediction digest
  `f346dcd0fdb531694d4564ff147b33318d7def8b648d6690b5a4d5f5fdda89aa` (re-run for this plan on 2026-12-25: equal;
  about 44 s). `run_all.txt` holds a reference output.
- `python3 pins.py` — reproduces the 26 R03-G21-01 pins before any prediction is used ("pins equal 26 of 26").
- `python3 report.py` — the 24 test levels, the seeded data, wide at 20,000, boundaries, the validator levels.
- `python3 cx.py` — counterexamples, tampered certificates, trivial starts, non-board starts, refusals and the
  cannot-fire sweep (11,088 full vectors, 3,681 prefixes, 11,088 loops reachable, 0 memo hits in 13,166 nodes).
- `python3 replay.py` — the 22-action list and the three digests; `python3 wide.py` — the default-budget wide run
  (model only); `python3 lift.py` — the synthetic lift table and the 24-of-24 agreement.
- `python3 check_spec.py <spec.md>` and `python3 check_text.py <files>` — a drafted document against the model and
  the text rules (both pass on the spec as amended by this plan).

The model's lift letters differ from the spec's: model A, "A line rows", B are spec A, A-line, B; model "C budget
130", "C budget 9", "C budget 1" are spec C, D, E; model D (keep limit 10) is spec F; model E (`3,4,2,5`) is spec G;
model F (zero entries) is spec H; model G are the four malformed dials and model H the three refusals. Plan, contract
and tests use the spec's letters.

## Decisions

- **S1 Lift: the unit-cost overload (ADR-style record, as R03-G11-02's and R03-G20-02's lifts).** Decision: append
  `public static func run(sizes:start:budget:keepLimit:violated:) throws(ProductSearchError) -> CheapestDialOutcome?`
  to `enum CheapestDialSearch` after line 82 (clarify C1). Rows: `costs[p][v]` = 0 for v = `start[p]`, else 1; every
  solution recorded into `CheapestSolution`; steps one per changed entry in index order with delta `best − start`;
  nil before any work for unequal lengths, a size below 1 or a start index outside its domain; `ProductSearchError`
  rethrown unchanged. Context: Phase Garden needs the cheapest product setting under an edit count over 3 … 5 values;
  no committed step computes it (ring and line rows price distances, counterexample 3; `BinaryBlockSearch` takes two
  values); Moire Observatory (R03-G22-02) needs the same. Consequences: one baseline line, one new test file, the
  outcome's three doc comments reworded in place; the ring-and-line overload, its tests and 8 call sites unchanged.
  Alternatives (clarify C1): a cost-mode enum, a `costs:` overload, a sibling type with its own outcome, a deferral,
  bending the existing overload — each rejected there.
- **S2 Install windows.** Decision: two windows, the lift first. The lift (overload, `CheapestDialSearchUnitTests`,
  the baseline line by `check_public_api.py --update`, the `Packages/VisualCore/README.md` row) is copied in and
  committed together, only while `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, and
  never while R03-G16-04's own window is open (its lift files are in the working tree at plan time). If R03-G16-04's
  lift commit lands first, `--update` here writes both lines (6,512 declarations) and this gate's commit stages only
  its own baseline hunk; if this lift lands first, R03-G16-04 regenerates. Resolved at checklist (2026-12-25):
  R03-G16-04's lift was committed first (`90691537f`), so this lift lands second, `--update` adds only its own line
  and the baseline goes from 6,511 to 6,512 declarations (6,512 to 6,513 file lines). The Phase Garden files follow
  in a second window. Rationale: every round-three build compiles VisualCoreSimulation (R03-G20-02 lesson).
- **S3 Search shape (clarify Q1, Q2, C5).** Decision: one variable per free slot (`domainSizes`), the start vector
  read from the origin loop at the free slots in order, `violated` = `PhaseGardenRun.firstViolation(level, prefix:)`
  passed straight through, no memo, no visited set, no run-state cache. Work = timeline runs = nodes. Bound: work ≤
  Σ (n + 1)^k, k = 0 … F ≤ 488,281.
- **S4 Board rule.** Decision: `PhaseGardenPuzzle.isBoard(_:)` in a `public` extension inside the new solver file:
  exactly `loop` values, each 0 … n, every locked slot equal to `level.gusts[slot]`. Cost O(loop + locked). The
  budget is checked before it. Alternative: normalising the loop (silently fixes a locked slot); rejected.
- **S5 Edits from steps.** Decision: step (p, d) becomes `GustEdit(slot: freeSlots[p], value: start[p] + d)`; a step
  index outside 0 ..< F gives `undecided(work:)` (cannot fire). Edits commute, so slot order is one valid order and
  the puzzle accepts each (FR-R03G2102-004). fx-small: s1, s3, s5 to `f1` (value 2).
- **S6 Work, budget and results.** Decision: `defaultBudget` 500,000 (C2), `maxBudget` 100,000,000,
  `certificateLimit` 65,536; results `solved`, `trivial` (bestCost 0), `unsolvable(work:certificate:)`,
  `undecided(work:)`; the target re-judged with `physicalJudge` before return; the contrast and re-judgement are not
  work. No `stranded` result.
- **S7 Contrast.** Decision: `PuzzleContrast.first(PhaseGardenPuzzle(level:), from: target)` with the physical
  judgement when not `synced`; at most 32 judgements; may skip a still-syncing first move (sf-06, tight from `011`).
- **S8 Certificate checker.** Decision: domain sizes equal to `domainSizes(level)` first (`.size` before any entry),
  then `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends (prefix at most F long)
  and, for solutions, `gusts(level, values:)` non-nil with `physicalJudge` `synced`. Never the solver, `judge` or
  `firstViolation`.
- **S9 Replay, RECORD and probe.** Decision: `PuzzleReplay.digest` over a fresh `PhaseGardenPlay(level:)`; the
  22-action list on fx-small; the pin `static let pinnedReplayDigest: String = "RECORD"` read by a non-failing helper
  that prints `PROBE replay-digest <hex>` and passes until two agreeing exit-0 host runs (pair read with
  `^PROBE replay-digest [0-9a-f]{64}$`), then compared; never `checkPin`, which records an Issue. A separate,
  non-failing suite `PhaseGardenSolverProbeTests` prints the six FR-R03G2102-010 lines on every run.
- **S10 Observation without a public counter.** Decision: an internal `searched(_:start:budget:)` returns the result,
  the search sizes and the raw `CheapestDialOutcome?`; `solve` forwards to it. Tests read it through `@testable
  import` for `searchBranchesOncePerLoopSlot`, the wide 20,000 values (2,480 solutions met, best `00000001`) and the
  cannot-fire rows 3 and 4. (No timeline-run counter: here every node is one run.) `CheapestDialOutcome` is
  `Sendable` only, not `Equatable`, and its `steps` is an array of tuples, so tests compare it field by field:
  `search` with `==` (`ProductSearchOutcome` is `Equatable`), `best`, `bestCost` and `bestChanged` with `==`, and
  `steps` mapped to `[[index, delta]]` (or compared element by element), nil kept distinct from `[]`.
- **S11 Witness actions.** Decision: edit i (0-based) → `.setGust(slot: slotID(level, slot: s), flower:
  flowerID(level, value: v), tick: i + 1)`, then `.commit(tick: n + 1)`; any nil id gives `[]`. The play then
  decides `budgetExhausted` (fx-b2) and `impossible` (cx-flag).
- **S12 One wide search per suite.** Decision: the solver suite searches `r03-g21-wide` at 20,000 nodes once per
  process (a `static let` in `BloomSolverFixtures`, read by every wide assertion) and the probe once more, timed.
  Rationale: about 3.9 s per wide search in a debug build; R03-G20-02's probe made two wide searches and took twice
  one. Estimate: solver suite about 7 … 9 s, probe about 4 … 5 s, replay under 1 s. `wideAt20k` is optional (`try?`):
  every test that reads it first records an Issue when it is nil, so no wide assertion passes vacuously. It is a lazy
  `static let`, initialised once and thread-safely by whichever parallel test reads it first.
- **S13 Seeded table and data-only levels.** Decision: the 12 `r03-g21-sf-*` levels (seed 2102) and the three
  data-only levels (`r03-g21-fx-b2`, `r03-g21-cx-flag`, `r03-g21-cx-line`) as Swift literals in `BloomSolverFixtures`;
  expected rows in a loop-built table (CI type-check lesson); plain counts with `IndependentGarden` (the physical
  judgement, flag ignored), never with a flag-aware judgement (R03-G20-02 research §Tuning, `plainCount`).
- **S14 Group c (one rule for `ci.yml`, analyze 2026-12-25).** Decision: no `ci.yml` edit unless `ci-mirror-c`
  exceeds 459 s (85 % of 540 s). Only then the heaviest stored-curriculum game of group c (read from the mirror log's
  suite times) moves to group d, as plan §CI group timing says: this gate's own `ci.yml` hunk with a dated comment
  naming the seconds, one writer of `ci.yml` at a time (coordinated with R03-G16-04's `ColorVaults` move), then
  `ci-mirror-d` and the next free `ci-mirror-c-rN`, each exit 0. Above 432 s (80 %) only a warning is recorded.
  Estimate: about 388 … 395 s with `ColorVaults` still in group c (383.97 s + the slowest new suite), lower after
  R03-G16-04's move, so the expected outcome is no edit.
- **S15 Two type-check scratch paths.** Decision: `.build-typecheck` (round three) and `.build/typecheck-vc`
  (VisualCore), both git-ignored, as R03-G20-02.

## Tuning

Measured at implement, 2026-12-25.

- **Model values.** Every value held on the first run: the lift's synthetic table (A … H, the sweep of 1,111 pairs;
  `host-vc` 24 tests in 3 suites, the new suite's 11 with the existing 8 and 5, the new suite 0.3 s), fx-small
  (3 edits, work 5,033, 3,775 certificate entries with dead ends `1:3707`, 68 solutions), the 24-level table, the
  12 seeded fingerprints, the trivial and non-board starts, the budget refusals and wide at 20,000 nodes (undecided,
  2,480 met, best `00000001`). The model printed the A-line case as net deltas `(1,-1),(2,2)`; the overload returns
  ±1 steps `(1,-1),(2,+1),(2,+1)`, as the contract says.
- **Pinned digest.** `host-core` and `host-core-r2` both printed `PROBE replay-digest b552787b…` (the model's);
  pinned; `host-core-r3` exit 0. The action-5 (`8af9bbfa…`) and empty-list (`c72331ba…`) digests equal the model's.
- **Suite durations** (`host-core-r3`, parallel, 114 tests in 8 suites, 8.5 s): solver tests 8.5 s (the four tests
  reading `wideAt20k` wait on the single 20k search), probe 7.8 s, replay 5.0 s; R03-G21-01's five suites 4.7 … 5.6
  s. Simulators: `core-27` 13.3 s, `core-26` 14.9 s, 114 tests each.
- **Wide search.** `probe`: `PROBE wide-20k-ms 12540` on a loaded machine (8.7 s in an agent's run; research S12
  estimated 3.9 s); the same run printed `PROBE fx-small-ms 581` and `PROBE wide-20k-work 20000`. A default-budget
  wide search is bounded by arithmetic: 488,281 / 20,000 ≈ 24.4 × 12.5 s ≈ 306 s, so no test runs it.
- **Certificate memory by arithmetic.** An entry is a prefix of at most 6 slot values and a constraint index: about
  6 × 8 + 8 bytes plus an array header of about 32 bytes, ≈ 88 bytes. The largest curriculum certificate is
  fx-small's 3,775 entries ≈ 0.33 MB; entries never exceed the work, so the default budget bounds any certificate
  by 500,000 × 88 B ≈ 44 MB, a bound no level approaches.
- **Reasons that cannot fire.** The ten rows of plan §Reasons that cannot fire map to installed tests by name
  (tasks.md T-R03G2102-022): `everyLoopIsReachableSoNoStrandedResult`, `fullVectorJudgementAgreesWithThePhysicalRun`,
  `sharedSearchNeverRefusesBeyondTheBudget` (rows 3 and 4, with lift cases A … H),
  `contrastCommitGivesTheContrastReason`, `witnessesNeverEditALockedSlotAndCountTheirChanges`,
  `everyWitnessListsItsActionsAndVerifies`, `actionListIsAsStated` with `lockedSlotIsRefusedOnLocked`,
  `certificateEntriesStayInsideTheDomains` and `levelStartsAreNeverTrivial`; all passed in `host-core-r3`.
- **Lift on simulators.** `vc-27` and `vc-26`: 722 tests in 79 suites each (the whole VisualCoreSimulationTests,
  the new suite included), exit 0, 61.5 s and 62.7 s wall time with the build.
- **Documented declarations.** `documented-decls` 142, 0 undocumented (113 + 29, as the contract predicted).
- **Group c.** `ci-mirror-c` took 383 s with the committed filter (13 games, `ColorVaults` moved to group d in
  `d8af791d7`), exit 0, below the 432 s warning line; the measured Phase Garden bundle (8.5 s against 2.8 s before)
  had bounded it at about 390 s. R03-G16-04's own run of the same filter took 415 s minutes earlier (the first
  after the experience install, with a warm-up build); neither passes 432 s, so no game moves.
- **CI** (T-026, 2026-12-26). Run 51898274382 on `dc8dd48ea`, which contains the lift and solver commits, ended
  `success` in every job; the round-three group c job took 1,927 s with setup and caches (45-minute limit). The runs on
  `acc2894e1`, `414f94e80` and `a6597104c` (51899847368, 51902350209, 51907612643) were cancelled while queued for
  runners, not by a failure.
