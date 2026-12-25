# Data model: R03-G12-02

- **Variable (internal):** a movable square in `NeonMosaicRouteWave.variables` order (row-major); its value an index
  into the shared `domain(level)` (distinct movable start hues, ascending). At most 35 variables, domain 1 … 12.
- **Constraint:** 0 the multiset bound, 1 the wave refuted while decided (R03-G12-01, `constraintCount` 2).
- **ShortestPathOutcome<R> (shared, VisualCoreSimulation):** `found(moves: [R.Move], target: R.State, explored: Int)`,
  `exhausted(explored: Int)`, `unfinished(explored: Int)`; `explored` ≥ 1 counts discovered states, the start
  included. **ShortestPathError:** `budget(Int)`, reason code `vc.shortest.budget`.
- **Packed code (internal):** three `UInt64` words, hue of open square k in bits 4k … 4k + 3; walls skipped.
- **MosaicWitness:** target (`MosaicArrangement`), swaps (`[CellPair]`), swapCount (computed), solutionCount,
  isUnique (computed, solutionCount = 1), searchWork, states, work (computed, searchWork + states), contrast?,
  certificate?, contradictsFlag.
- **MosaicContrast:** swap (`CellPair`, listed by `moves(in:)` of the target) and judgement (`MosaicJudgement`, never
  `solved` or `impossible`), equal to `physicalJudge` of the swapped arrangement.
- **MosaicSolverResult:** `solved(MosaicWitness)`, `trivial(MosaicWitness)` (0 swaps),
  `stranded(solutionCount:reachable:work:certificate:)`, `unsolvable(work:certificate:)`, `undecided(work:)`. No
  verdict past the budget.
- **MosaicSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g12.solver`, checked before any
  work (budget first).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
