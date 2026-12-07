# Data model: R03-G08-02

- **Variable (internal):** a `PrismVariable` in `PhasePrismCrystal.variables` order (adjustable harmonics in packet
  order, then adjustable chambers by layer, then lane); its domain `domain(level, v)` ([0, 1, 2, 3] or the allowed
  list); its start index (the start value's position in the domain). At most 11 variables, domains of 2 … 4 values.
- **Constraint:** packet p is constraint p (R03-G08-01).
- **PrismWitness:** target (`PrismSetting`), moves (`[PrismMove]`), moveCount (computed, = moves.count = `dialSteps`
  from the start), changedVariables, solutionCount, isUnique (computed, solutionCount = 1), work, contrast?,
  certificate?, contradictsFlag.
- **PrismContrast:** move (`PrismMove`) and reason (`PrismJudgement`, never `solved` or `impossible`). The move is
  listed by `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **PrismSolverResult:** `solved(PrismWitness)`, `trivial(PrismWitness)` (0 moves), `unsolvable(work:certificate:)`,
  `undecided(work:)`. No verdict past the budget.
- **PrismSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g08.solver`, checked before any
  work (budget first).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play-state fingerprint before and after each
  action.
