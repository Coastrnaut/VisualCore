# Data model: R03-G11-02

- **Variable (internal):** a `LoopDial` in `SinewaveSculptorLoop.variables` order (adjustable dials in harmonic order:
  harmonic 0's amplitude, harmonic 0's phase, harmonic 1's amplitude, …); its domain `domain(level, v)` (the sorted
  allowed amplitudes or phases); its start index (the start value's position in the domain); `wraps` true for a phase,
  false for an amplitude. At most 12 variables, domains of 2 … 9 amplitudes or 2 … 24 phases.
- **Constraint:** constraint 0 is the windows in order, constraint 1 + v is void v (R03-G11-01, `constraintCount`).
- **CheapestDialOutcome (shared, VisualCoreSimulation):** `search` (`ProductSearchOutcome`: work, finished, solution
  count, refutation), `best` (`[Int]?`, the kept index vector), `bestCost`, `bestChanged`, `steps` (`[(index: Int,
  delta: Int)]?`, nil exactly when `best` is nil).
- **SculptorWitness:** target (`LoopSetting`), moves (`[SinewaveSculptorPuzzle.Move]`), moveCount (computed, =
  moves.count = `dialSteps` from the start), changedVariables, solutionCount, isUnique (computed, solutionCount = 1),
  work, contrast?, certificate?, contradictsFlag.
- **SculptorContrast:** move (`SinewaveSculptorPuzzle.Move`) and reason (`LoopJudgement`, never `solved` or
  `impossible`). The move is listed by `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **SculptorSolverResult:** `solved(SculptorWitness)`, `trivial(SculptorWitness)` (0 moves),
  `unsolvable(work:certificate:)`, `undecided(work:)`. No verdict past the budget.
- **SculptorSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g11.solver`, checked before any
  work (budget first).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
