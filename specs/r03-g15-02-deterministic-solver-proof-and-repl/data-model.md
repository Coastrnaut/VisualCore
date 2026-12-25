# Data model: R03-G15-02

- **Entry (internal):** two per turnable emitter in `InterferenceOrchardField.variables` order (ascending emitter
  index): the power entry (domain 4, index = power, `wraps` false: a line that stops at 0 and 3) and the phase entry
  (domain 12, index = phase, `wraps` true: a ring). 2 … 6 entries (R03-G15-01 allows 1 … 3 turnable emitters). A full
  entry vector converts to the field's values `12 · e₂ᵢ + e₂ᵢ₊₁` (0 … 47).
- **Constraint:** 0 a scorched spot, 1 an unlit growth spot, 2 a woken dormant spot (R03-G15-01, `constraintCount` 3);
  judged only on a full vector.
- **CheapestDialOutcome (shared, VisualCoreSimulation, unchanged):** `search` (`ProductSearchOutcome`: work, finished,
  solution count, refutation), `best` (`[Int]?`), `bestCost`, `bestChanged`, `steps` (`[(index: Int, delta:
  Int)]?`, nil exactly when `best` is nil).
- **OrchardWitness:** target (`OrchardSetting`), moves (`[DialTurn]`), moveCount (computed, = moves.count = the line
  plus ring distance sum from the start), changedEntries (0 … 2 · turnable), solutionCount (settings, an off emitter's
  12 phases counted apart), isUnique (computed, solutionCount = 1), work, contrast?, certificate?, contradictsFlag.
- **OrchardContrast:** move (`DialTurn`) and reason (`OrchardJudgement`, always `unripe`). The move is listed by
  `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **OrchardSolverResult:** `solved(OrchardWitness)`, `trivial(OrchardWitness)` (0 moves; only from a start other than
  the level's, since R03-G15-01 refuses a solving start), `unsolvable(work:certificate:)`, `undecided(work:)`. No
  verdict past the budget.
- **OrchardSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g15.solver`, checked before any
  work (budget first).
- **Board:** an `OrchardSetting` with one power 0 … 3 and one phase 0 … 11 per emitter, and every pinned emitter at
  its level power and phase (`InterferenceOrchardPuzzle.isBoard`).
- **Certificate:** `ProductRefutation` with `domainSizes` [4, 12] repeated per turnable emitter; every non-solving
  setting is a full-length dead end, every solving one a solution; at most 110,592 entries (kept up to 131,072).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
