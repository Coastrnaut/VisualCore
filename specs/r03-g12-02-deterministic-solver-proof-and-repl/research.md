# Research: R03-G12-02 — Neon Mosaic Route solver, proof and replay

## 0. Read-only audit (2026-12-25)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)
  throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`;
  `maxVariables` 64); `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`;
  `PuzzleContrast.first(_:from:reason:) -> (move:, reason:)?` (skips moves whose `apply` is nil);
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`;
  `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate` (verdict, explored, shortest, solved states and shortest
  paths capped at 2, max branching; no move list); `PuzzleRules` (`State: Hashable & Codable & Sendable`, `Move`
  likewise, `rulesID`, `moves(in:)`, `apply(_:to:)`, `isSolved(_:)`); `LevelWitness`; `RouteSearch.breadthFirst(in:
  RouteGraph, from:to:)` (explicit graphs only).
- NeonMosaicRouteCore (R03-G12-01): `NeonMosaicRouteLevel` (`movableSquares`, `startArrangement`, `arrangementCount`,
  `certifiedImpossible`, `budget`); `NeonMosaicRouteWave.variables`, `domain`, `arrangement(_:values:)`,
  `constraintCount`, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`
  (`MosaicJudgement`: `solved`, `forked(at:squares:)`, `stalled(at:covered:)`, and `impossible` from `judge` only),
  `swaps`, `swapped`, `squareID`, `square(_:id:)`; `NeonMosaicRoutePuzzle(level:)` with `start`, `moves(in:)`,
  `apply`, `isSolved` (through `judge`); `NeonMosaicRoutePlay(level:)`, `apply(_:) -> Result<Outcome,
  ActionRejected>`, `fingerprint`; `NeonMosaicRouteAction.swap(first:second:tick:)`, `.undo`, `.redo`, `.restart`,
  `.commit`.
- Breadth-first searches with parents in committed code: only `AmethystEscapeSolver` (R02, private, over encoded
  integer states). `PuzzleValidator` and `RouteSearch` return no move list over an implicit state space.

## Decisions

- **S1 Lift the breadth-first shortest move list** (clarify Q1). `PuzzleShortestPath.search(_:from:budget:isGoal:)
  throws(ShortestPathError) -> ShortestPathOutcome<R>`: start discovered and tested first; FIFO expansion; moves in
  `rules.moves(in:)` order; skip nil and known results; goal test on discovery; first-discovery parents give the move
  list. It adds no rule. *Alternatives:* a second private copy — rejected (reuse rule); extending
  `PuzzleValidator` — rejected (sealed counts shape, goal fixed to `isSolved`); goal on dequeue — rejected (same
  witness, 163 instead of 93 states on the fixture); adopting it in Amethyst Escape now — rejected (sealed round-two
  evidence; recorded for its next convergence gate).
- **S2 The backtracking search is the wave's prefix form** (decision 1). Sizes are `domain(level).count` for each of
  `variables(level)`; `violated` is `firstViolation(level, prefix:)` unchanged; `onSolution` is empty (the count is the
  outcome's). It reads no start value.
- **S3 Packed states** (clarify Q2). `PackedMosaicPuzzle` (internal) encodes an arrangement as 4 bits per open square
  in three `UInt64` words and delegates `moves(in:)` and `apply` to `NeonMosaicRouteWave.swaps` and `swapped` on the
  decoded arrangement; `rulesID` "neon-mosaic-route-packed". Its moves are the same `CellPair`s in the same order.
  *Alternatives:* `[Int]` keys — rejected (memory); a multiset rank lift — rejected (second lift for no gain).
- **S4 Memory** (clarify Q2). Bound 128 MB at 1,000,000 states. Measured once on the host with an opt-in test over
  `nm-tall`'s 900,900 reachable states (`VC_MEASURE_MEMORY=1`); the figure is recorded below at implement.
- **S5 Budget split and result order** (clarify Q4). Backtracking first with the whole budget; breadth-first with the
  rest; `trivial` when the start is the goal (0 moves, 1 state); work = nodes + states in every result.
- **S6 Certificate checker from the public judgements** (decision 7). `violates` per named constraint and `solves` =
  full length, `arrangement(_:values:)` defined and `firstViolation` nil; domain sizes compared first.
- **S7 Two replays of one witness** (decision 12). The swaps go through the puzzle contract (`PuzzleReplay.replayed`)
  and through the play with ticks 1 … n and a commit at n + 1; the play result decides `verify` together with the
  puzzle check.
- **S8 Contrast** (decision 8). `PuzzleContrast.first(NeonMosaicRoutePuzzle(level:), from: target) {
  physicalJudge(level, $0) == .solved ? nil : physicalJudge(level, $0) }`; equal-hue and pinned swaps are not in
  `moves(in:)`; nil means no contrast.
- **S9 R03-F07 shape.** `pipelineParts(witness)` = (swaps, swapCount, work), as R03-G11-02.
- **S10 Independent model.** The Python model of 2026-12-25 (scratchpad, not committed) reproduces 66 of 66 values of
  R03-G12-01's tests and predicts every number of spec §Model predictions and §Counterexamples; the tests pin only
  values that two host runs confirm.

## Tuning and measurements

Filled at implement: the memory figure of S4 and the measured host time of each new test class.
