# Research: R03-G11-02 — Sinewave Sculptor solver, proof and replay

## 0. Read-only audit (2026-12-25)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)
  throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`; it refuses a
  size below 1, more than `maxVariables` variables, a budget below 1 and a negative keep limit);
  `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`; `CheapestSolution(start:costs:)`,
  `record(_:) -> Bool`, `best`, `bestCost`, `bestChanged`; `PuzzleContrast.first(_:from:reason:)`;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `RingTurns.costRows(from:sizes:wraps:) -> [[Int]]?` and `steps(from:to:sizes:wraps:) -> [(index:
  Int, delta: Int)]?` (R03-G10-02), with the ring forms beside them.
- SinewaveSculptorCore (R03-G11-01): `SinewaveSculptorLoop.variables`, `domain`, `setting(_:values:)`,
  `constraintCount`, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`,
  `stepped`, `dialSteps`; `SinewaveSculptorPuzzle(level:)` with `start`, `moves(in:)` (per variable +1 then −1),
  `apply`, `isSolved` (on `judge`); `SinewaveSculptorPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>`,
  `fingerprint`; `SinewaveSculptorAction.step(control:direction:tick:)`, `.undo`, `.redo`, `.restart`, `.commit`;
  `LoopDial.controlID`, `init?(controlID:)`; `SinewaveSculptorLevel.maxSettings` 1,000,000, `harmonicRange` 1 … 6,
  `amplitudeRange` 0 … 8, `phaseRange` 0 … 23, `budgetRange` 1 … 60.
- Models: `StandingWaveGardenSolver` and `StandingWaveGardenReplay` (R03-G10-02); `PolarWaveglassSolver` (R03-G09-02)
  with its convergence amendment.
- The search-and-keep body (cost rows, keeper, `ProductSearch.run` with `record`, best, steps) is composed by hand in
  `ColorAlchemySpiresSolver`, `GradientLocksmithSolver`, `HarmonicArchipelagoSolver`, `BesselFountainSolver`,
  `PhasePrismSolver`, `PolarWaveglassSolver` and `StandingWaveGardenSolver` (every non-test user of
  `CheapestSolution(start:`).

## Decisions

- **S1 Lift the search-and-keep step** (clarify Q1). `CheapestDialSearch.run(sizes: [Int], start: [Int], wraps:
  [Bool], budget: Int, keepLimit: Int, violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) ->
  CheapestDialOutcome?`: nil when `RingTurns.costRows(from: start, sizes:, wraps:)` is nil (before any work);
  otherwise the search with every solution recorded into a `CheapestSolution` over those rows, and the steps of the
  best vector from `RingTurns.steps(from:to:sizes:wraps:)` (nil when there is no best). The outcome carries the shared
  `ProductSearchOutcome` unchanged plus `best`, `bestCost`, `bestChanged` and `steps`. It adds no rule.
  *Alternatives:* an eighth hand copy — rejected (reuse rule); a generic solver over `PuzzleRules` — rejected (results,
  witnesses and contrasts are typed per game); every adopter now — rejected (X-R03-G11 adopts the other six).
- **S2 The garden adopts it now.** Its body is the exact composition (`StandingWaveGardenSolver.swift` lines 197 …
  227 on 2026-12-25), and its 162 tests, its digest and its probe lines are the proof; a mismatch blocks the
  adoption, not the lift.
- **S3 Variables are the loop's variables, valued by a domain index** (clarification 1). The loop's prefix is already a
  domain-index list in that order, so `violated` is `firstViolation(level, prefix:)` unchanged; on a partial prefix it
  judges the windows over reach boxes and reads no start value.
- **S4 Costs and ties** (clarification 3). The shared keeper keeps (cost, changed) least, first of a tie, and odometer
  order makes that the lexicographic least. Σ costs equals `dialSteps`, which the tests check on every brute-forced
  setting.
- **S5 The per-game mapping stays in the game.** The start value of each variable (its harmonic's amplitude or phase),
  `wraps[v]` (true for a phase), the `Move` from an (index, delta) pair and the play action from a move depend on the
  game's own types.
- **S6 Certificate checker from the public judgements** (clarify Q2). `violates` per named constraint and `solves` =
  full length, `setting` defined and `firstViolation` nil; domain sizes compared first.
- **S7 Two replays of one witness** (clarification 9). The moves go through the puzzle contract
  (`PuzzleReplay.replayed`) and through the play with ticks 1 … n and a commit at n + 1; the play result decides
  `verify` together with the puzzle check.
- **S8 Contrast** (clarification 6, clarify Q4). `PuzzleContrast.first(puzzle, from: target) { physicalJudge($0) ==
  .solved ? nil : physicalJudge($0) }`; an amplitude step past an end is skipped because `apply` returns nil; nil
  means no contrast.
- **S9 R03-F07 shape.** `pipelineParts(witness)` = (moves, moveCount, work), as R03-G10-02.
- **S10 Board rule** (clarification 8). `isBoard(s)` ⇔ `SinewaveSculptorLoop.dialSteps(level, from:
  level.startSetting, to: s) != nil`; the level's start is itself a board (R03-G11-01 validation).
- **S11 Budget default 4,000,000** (spec edge cases): lists of 2 values can make the full tree up to twice the setting
  count.
- **S12 Flag contradiction** (clarification 9). `contradictsFlag = level.certifiedImpossible` on solved or trivial
  results; the compiler (R03-G11-03) refuses such levels.
- **S13 Fail closed on a shared refusal.** A refusal of the search other than its budget refusal maps to
  `.undecided(work: 0)`; a budget refusal throws `.budget(budget)`; a nil from the shared step throws
  `.start("board")`.
- **S14 Model predictions** (spec §Model predictions). The scratchpad model reproduces R03-G11-01's 81 pinned values,
  including the product-search work 358 and 1, so its node counts, solution counts, step counts and certificate sizes
  are the expected values of the tests before the first build.

## Tuning (implementation)

Measured on 2026-12-25 (implement round 1):

- **Shared step:** `CheapestDialSearchTests` 8 tests in under 2 s on the host (`host-search`); the four-entry sweep
  narrowed to 6,784 cases (tasks.md implement amendment). API baseline +8 lines.
- **Adoption:** `garden-unchanged`: 162 tests in 10 suites, curriculum digest `1f954616…` loaded, the 30 non-timing
  `PROBE` lines equal R03-G10-03's `host-core-r2` (the host run prints them, so analyze U2's fallback was not needed).
- **Game:** `SinewaveSculptorCoreTests` 116 tests in 7 suites in under 2 s (`host-core-r4`). Every value predicted by
  the model held on the first build (the 10-level table, the 19 `sf-*` notes, the counterexamples); the first run's
  only failure was the RECORD pin.
- **Replay digest:** `26d25e6e7fdbf9b623ca067aadf56a9222867622a584522cc474ab47b2cd8403`, printed identically by
  `host-core-r2` and `host-core-r3`, pinned, and equal on iOS 27.2 and 26.5 (`core-27`, `core-26`).
- **CI:** the round-three group c mirror passes locally (`ci-mirror-c`); both games are already in its filter.
