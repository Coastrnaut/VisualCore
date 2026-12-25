# Data model: R03-G10-02

- **Variable (internal):** a `GardenDial` in `StandingWaveGardenField.variables` order (adjustable dials in garden
  order: bed 0's mode, wall 0's position, bed 1's mode, …); its domain `domain(level, v)` (the sorted allowed modes
  or positions); its start index (the start value's position in the domain); `wraps` true for a mode, false for a
  wall. At most 9 variables, domains of 2 … 6 modes or 2 or more wall positions.
- **Constraint:** seed s is constraint s, thorn t is `seeds + t` (R03-G10-01, `constraintCount`).
- **Dial step (shared):** `(index, delta)` from `RingTurns.steps(from:to:sizes:wraps:)`: variable index and ±1.
- **GardenWitness:** target (`GardenSetting`), moves (`[StandingWaveGardenPuzzle.Move]`), moveCount (computed,
  = moves.count = `dialSteps` from the start), changedVariables, solutionCount, isUnique (computed, solutionCount = 1),
  work, contrast?, certificate?, contradictsFlag.
- **GardenContrast:** move (`StandingWaveGardenPuzzle.Move`) and reason (`GardenJudgement`, never `solved` or
  `impossible`). The move is listed by `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **GardenSolverResult:** `solved(GardenWitness)`, `trivial(GardenWitness)` (0 moves), `unsolvable(work:certificate:)`,
  `undecided(work:)`. No verdict past the budget.
- **GardenSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g10.solver`, checked before any
  work (budget first).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
