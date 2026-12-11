# Data model: R03-G09-02

- **Variable (internal):** a `PolarVariable` in `PolarWaveglassRim.variables` order (adjustable dials lens by lens;
  petals, amplitude, twist within a lens); its domain `domain(level, v)` (the sorted allowed list, or 0 … 23 for a
  twist); its start index (the start value's position in the domain). At most 12 variables, domains of 2 … 24 values.
- **Constraint:** gate g is constraint g, the stray-crest rule is `gates`, shard s is `gates + 1 + s` (R03-G09-01).
- **Ring step (shared):** `(index, delta)` from `RingTurns.steps`: variable index and ±1.
- **PolarWitness:** target (`PolarSetting`), moves (`[PolarWaveglassPuzzle.Move]`), moveCount (computed,
  = moves.count = `dialSteps` from the start), changedVariables, solutionCount, isUnique (computed, solutionCount = 1),
  work, contrast?, certificate?, contradictsFlag.
- **PolarContrast:** move (`PolarWaveglassPuzzle.Move`) and reason (`PolarJudgement`, never `solved` or `impossible`).
  The move is listed by `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **PolarSolverResult:** `solved(PolarWitness)`, `trivial(PolarWitness)` (0 moves), `unsolvable(work:certificate:)`,
  `undecided(work:)`. No verdict past the budget.
- **PolarSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g09.solver`, checked before any
  work (budget first).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
