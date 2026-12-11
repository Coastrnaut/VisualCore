# Research: R03-G09-02 — Polar Waveglass solver, proof and replay

## 0. Read-only audit (2026-12-11)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)
  throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`);
  `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`; `CheapestSolution(start:costs:)`,
  `record(_:) -> Bool`, `best`, `bestCost`, `bestChanged`; `PuzzleContrast.first(_:from:reason:)`;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `RingTurns.distance(from:to:count:)`, `plan(from:to:count:) -> (delta, count)`, `wrapped`,
  `stepped` (each traps on a count below 1).
- PolarWaveglassCore (R03-G09-01): `PolarWaveglassRim.variables`, `domain`, `setting(_:values:)`, `constraintCount`,
  `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `physicalJudge`, `dialSteps`, `stepped`;
  `PolarWaveglassPuzzle(level:)` with `start`, `moves(in:)` (per variable +1 then −1), `apply`, `isSolved`;
  `PolarWaveglassPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>`, `fingerprint`;
  `PolarWaveglassAction.step(control:direction:tick:)`, `.commit(tick:)`; `PolarVariable.controlID`.
- Model: `PhasePrismSolver` and `PhasePrismReplay` (R03-G08-02).
- Copies found: the cost-row loop and the plan expansion in `PhasePrismSolver` (lines 186 and 250),
  `HarmonicArchipelagoSolver` (207, 362) and `GradientLocksmithSolver` (206, 267).

## Decisions

- **W1 Lift the cost rows and step expansion** (clarify Q1). `RingTurns.costRows(from start: [Int], sizes: [Int]) ->
  [[Int]]?` gives row v of length sizes[v] with entry i = `distance(from: start[v], to: i, count: sizes[v])`;
  `RingTurns.steps(from: [Int], to: [Int], sizes: [Int]) -> [(index: Int, delta: Int)]?` lists, index by index,
  `plan(from:to:count:)`'s delta repeated `count` times. Both return nil for unequal lengths, a size below 1 or an
  index outside its ring, and never trap. *Alternative:* a fourth private copy — rejected (reuse rule); also changing
  the three earlier solvers — rejected (completed work stays, no failing test).
- **W2 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch.run`. *Alternative:* a private backtracker — rejected.
- **W3 Variables are the rim's variables, valued by a domain index** (clarification 1). The rim's prefix is already a
  domain-index list in that order, so `violated` is `firstViolation(level, prefix:)` unchanged; it bounds gate radii on
  partial prefixes without reading the start.
- **W4 Costs and ties** (clarification 3). The shared keeper keeps (cost, changed) least, first of a tie, and odometer
  order makes that the lexicographic least. Σ costs equals `dialSteps`, which the tests check on every brute-forced
  setting.
- **W5 The per-game mapping stays in the game.** The start value of each variable, the `Move` from an (index, delta)
  pair and the play action from a move depend on the game's own types.
- **W6 Certificate checker from the public judgements** (clarify Q2). `violates` per named constraint and `solves` =
  full length, `setting` defined and `firstViolation` nil; domain sizes compared first.
- **W7 Two replays of one witness** (clarification 10). The moves go through the puzzle contract
  (`PuzzleReplay.replayed`) and through the play with ticks 1 … n and a commit at n + 1; the play result decides
  `verify`.
- **W8 Contrast** (clarification 6, clarify Q4). `PuzzleContrast.first(puzzle, from: target) { physicalJudge($0) ==
  .solved ? nil : physicalJudge($0) }`; nil means no contrast.
- **W9 R03-F07 shape.** `pipelineParts(witness)` = (moves, moveCount, work), as R03-G08-02.
- **W10 Board rule** (clarification 8). `isBoard(s)` ⇔ `PolarWaveglassRim.dialSteps(level, from: level.startSetting,
  to: s) != nil`; the level's start is itself a board (R03-G09-01 validation), so this is exactly the board rule.
- **W11 Budget default 4,000,000** (spec edge cases): domains of 2 values can make the full tree up to twice the setting
  count.
- **W12 Flag contradiction** (clarification 10). `contradictsFlag = level.certifiedImpossible` on solved or trivial
  results; the compiler (R03-G09-03) refuses such levels.
