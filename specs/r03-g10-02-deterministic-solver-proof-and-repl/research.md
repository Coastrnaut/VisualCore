# Research: R03-G10-02 — Standing Wave Garden solver, proof and replay

## 0. Read-only audit (2026-12-24)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)
  throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`);
  `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`; `CheapestSolution(start:costs:)`,
  `record(_:) -> Bool`, `best`, `bestCost`, `bestChanged`; `PuzzleContrast.first(_:from:reason:)`;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `RingTurns.distance(from:to:count:)`, `plan(from:to:count:) -> (delta, count)`, `wrapped`,
  `stepped`, `costRows(from:sizes:) -> [[Int]]?`, `steps(from:to:sizes:) -> [(index: Int, delta: Int)]?`,
  `holds(moves:sizes:distances:)`. Every list form wraps.
- StandingWaveGardenCore (R03-G10-01): `StandingWaveGardenField.variables`, `domain`, `setting(_:values:)`,
  `constraintCount`, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `physicalJudge`, `dialSteps`,
  `stepped`; `StandingWaveGardenPuzzle(level:)` with `start`, `moves(in:)` (per variable +1 then −1), `apply`,
  `isSolved`; `StandingWaveGardenPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>`, `fingerprint`;
  `StandingWaveGardenAction.step(control:direction:tick:)`, `.commit(tick:)`; `GardenDial.controlID`,
  `init?(controlID:)`; `Wall.isAdjustable` / `Bed.isAdjustable` (allowed list longer than 1);
  `StandingWaveGardenLevel.maxSettings` 1,000,000, `wallRange` 1 … 4, `modeRange` 1 … 6, `budgetRange` 1 … 60.
- Model: `PolarWaveglassSolver` and `PolarWaveglassReplay` (R03-G09-02), including its convergence amendment.
- No shared non-wrapping cost or step form exists; R03-G10-01's `dialSteps` sums a wall's index difference inline.

## Decisions

- **W1 Lift the line form as `wraps:` overloads** (clarify Q1). `RingTurns.costRows(from: [Int], sizes: [Int], wraps:
  [Bool]) -> [[Int]]?` gives row v of length sizes[v] with entry i = `distance(from: start[v], to: i, count:
  sizes[v])` when `wraps[v]`, else |i − start[v]|; `RingTurns.steps(from:to:sizes:wraps:) -> [(index: Int, delta:
  Int)]?` lists, index by index, the ring plan when `wraps[v]`, else the sign of target − start repeated |target −
  start| times. Both return nil for unequal lengths (four lists), a size below 1 or an index outside its range, and
  never trap. *Alternatives:* a private loop in the solver — rejected (reuse rule); a separate `LineSteps` type —
  rejected (the solver would merge two row lists by hand); changing the ring forms — rejected (completed work stays).
- **W2 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch.run`. *Alternative:* a private backtracker — rejected.
- **W3 Variables are the field's variables, valued by a domain index** (clarification 1). The field's prefix is
  already a domain-index list in that order, so `violated` is `firstViolation(level, prefix:)` unchanged; it judges a
  seed only once its place and mode are decided and reads no start value.
- **W4 Costs and ties** (clarification 3). The shared keeper keeps (cost, changed) least, first of a tie, and odometer
  order makes that the lexicographic least. Σ costs equals `dialSteps`, which the tests check on every brute-forced
  setting.
- **W5 The per-game mapping stays in the game.** The start value of each variable, `wraps[v]` (true for a mode), the
  `Move` from an (index, delta) pair and the play action from a move depend on the game's own types.
- **W6 Certificate checker from the public judgements** (clarify Q2). `violates` per named constraint and `solves` =
  full length, `setting` defined and `firstViolation` nil; domain sizes compared first.
- **W7 Two replays of one witness** (clarification 9). The moves go through the puzzle contract
  (`PuzzleReplay.replayed`) and through the play with ticks 1 … n and a commit at n + 1; the play result decides
  `verify` together with the puzzle check.
- **W8 Contrast** (clarification 6, clarify Q4). `PuzzleContrast.first(puzzle, from: target) { physicalJudge($0) ==
  .solved ? nil : physicalJudge($0) }`; a wall step past an end is skipped because `apply` returns nil; nil means no
  contrast.
- **W9 R03-F07 shape.** `pipelineParts(witness)` = (moves, moveCount, work), as R03-G09-02.
- **W10 Board rule** (clarification 8). `isBoard(s)` ⇔ `StandingWaveGardenField.dialSteps(level, from:
  level.startSetting, to: s) != nil`; the level's start is itself a board (R03-G10-01 validation).
- **W11 Budget default 4,000,000** (spec edge cases): lists of 2 values can make the full tree up to twice the setting
  count.
- **W12 Flag contradiction** (clarification 9). `contradictsFlag = level.certifiedImpossible` on solved or trivial
  results; the compiler (R03-G10-03) refuses such levels.
- **W13 Fail closed on a shared refusal** (R03-G09-02 convergence amendment). A refusal of `ProductSearch.run` other
  than its budget refusal maps to `.undecided(work: 0)`; a budget refusal throws `.budget(budget)`.
