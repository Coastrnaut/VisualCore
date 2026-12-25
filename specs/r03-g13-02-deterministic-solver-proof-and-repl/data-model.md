# Data model: R03-G13-02

- **Variable (internal):** a turnable lamp in `SpectrumGardenLight.variables` order (row-major); its domain the 12
  hues 0 … 11 (`domainSize`, the index is the hue); its start index (the lamp's hue in the start setting); `wraps`
  true. 1 … 5 variables (R03-G13-01 refuses a level with none or more than 5).
- **Constraint:** constraint 0 is a decided marked flower that stays closed, constraint 1 a decided unmarked flower
  that blooms (R03-G13-01, `constraintCount` 2).
- **CheapestDialOutcome (shared, VisualCoreSimulation, unchanged):** `search` (`ProductSearchOutcome`: work, finished,
  solution count, refutation), `best` (`[Int]?`), `bestCost`, `bestChanged`, `steps` (`[(index: Int, delta:
  Int)]?`, nil exactly when `best` is nil).
- **GardenWitness:** target (`GardenSetting`), moves (`[DialTurn]`), moveCount (computed, = moves.count = the ring
  distance sum from the start), changedVariables, solutionCount, isUnique (computed, solutionCount = 1), work,
  contrast?, certificate?, contradictsFlag.
- **GardenContrast:** move (`DialTurn`) and reason (`GardenJudgement`, always `mismatched`). The move is listed by
  `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **GardenSolverResult:** `solved(GardenWitness)`, `trivial(GardenWitness)` (0 moves; only from a start other than
  the level's, since R03-G13-01 refuses a solving start), `unsolvable(work:certificate:)`, `undecided(work:)`. No
  verdict past the budget.
- **GardenSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g13.solver`, checked before any
  work (budget first).
- **Board:** a `GardenSetting` with one hue 0 … 11 per lamp and every pinned lamp at its level hue
  (`SpectrumGardenPuzzle.isBoard`).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
