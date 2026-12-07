# Research: R03-G08-02 — Phase Prism solver, proof and replay

## 0. Read-only audit (2026-12-06)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)
  throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`);
  `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`; `CheapestSolution(start:costs:)`,
  `record(_:) -> Bool`, `best`, `bestCost`, `bestChanged`; `PuzzleContrast.first(_:from:reason:)`;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `RingTurns.distance(from:to:count:)`, `plan(from:to:count:) -> (delta, count)`.
- PhasePrismCore (R03-G08-01): `PhasePrismCrystal.variables`, `domain`, `setting(_:values:)`,
  `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `physicalJudge`, `dialSteps`, `stepped`; `PhasePrismPuzzle(level:)` with `start`,
  `moves(in:)` (per variable +1 then −1), `apply`, `isSolved`; `PhasePrismPlay(level:)`, `apply(_:) ->
  Result<PrismPlayState, PrismRejection>`, `state.fingerprint`, `state.outcome`; `PhasePrismAction.phase(chamber:
  direction:tick:)`, `.harmonic(packet:direction:tick:)`, `.commit(tick:)`.
- Model: `BesselFountainSolver` and `BesselFountainReplay` (R03-G07-02).

The earlier round-three solvers were read for loops this solver would copy; every common loop is already shared
(plan §Summary). Nothing new is lifted.

## Decisions

- **P1 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch.run`. *Alternative:* a private backtracker — rejected (duplicate of a shared piece).
- **P2 Variables are the crystal's variables, valued by a domain index** (clarification 1). The crystal's prefix is
  already a domain-index list in that order, so `violated` is `firstViolation(level, prefix:)` unchanged.
  *Alternative:* separate phase and harmonic searches — rejected (a packet's harmonic changes every chamber it sees).
- **P3 Costs and ties** (clarifications 3, session 2 Q2). `costs[p][v] = RingTurns.distance(startIndex[p], v, size)`;
  the shared keeper keeps (cost, changed) least, first of a tie, and odometer order makes that the lexicographic
  least. Σ costs equals `dialSteps`, which the tests check on every brute-forced setting.
- **P4 Turn order** (clarification 4). Variable by variable, `RingTurns.plan`'s delta repeated `count` times. Every
  turn is legal (no limit besides the play budget), and turns commute, so the order only fixes the witness bytes.
- **P5 The per-game mapping stays in the game.** Start indices (the position of each start value in its domain), the
  turn list from deltas, the action list from moves and the board rule depend on the game's own variable and action
  types. *Alternative:* a generic "dial witness" helper — rejected for now: Bessel Fountain's order is pump-bound and
  differs, so two games do not share one rule exactly.
- **P6 Certificate checker from the public judgements** (clarify session 2 Q1). `violates` per named packet and
  `solves` = full length and `firstViolation` nil. Independent of the search's first-index choice.
- **P7 Two replays of one witness** (session 2 Q4). The moves go through the puzzle contract (`PuzzleReplay.replayed`)
  and through the play with ticks 1 … n and a commit at n + 1; the play result decides `verify`.
- **P8 Contrast** (clarification 6). `PuzzleContrast.first(puzzle, from: target) { physicalJudge($0) == .solved ? nil :
  physicalJudge($0) }`.
- **P9 R03-F07 shape.** `pipelineParts(witness)` = (moves, moveCount, work), as R03-G07-02.
- **P10 Board rule** (clarification 8). `isBoard(s)` ⇔ |phases| = chambers, |harmonics| = packets, fixed chambers
  at their phase, adjustable phases in 0 … 3, every harmonic in its allowed list (one-harmonic packets therefore at
  theirs).
- **P11 Budget default 4,000,000** (spec edge cases; plan §Technical Context): domains of 2 values can make the full
  tree up to twice the setting count.
- **P12 Flag contradiction** (session 2 Q4). `contradictsFlag = level.certifiedImpossible` on solved or trivial
  results; the compiler (R03-G08-03) refuses such levels.
