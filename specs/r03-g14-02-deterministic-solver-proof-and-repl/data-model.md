# Data model: R03-G14-02

- **Entry (internal):** two per turnable patch in `SurfaceSonataMembrane.variables` order (ascending patch index):
  the frequency entry (domain 4, index = frequency − 1, `wraps` false: a line that stops at 1 and 4) and the phase
  entry (domain 12, index = phase, `wraps` true: a ring). 2 … 6 entries (R03-G14-01 allows 1 … 3 turnable patches).
  A full entry vector converts to the membrane's values `12 · e₂ᵢ + e₂ᵢ₊₁` (0 … 47).
- **Constraint:** 0 a bead that teeters, 1 a bead resting outside its cradle, 2 two beads resting on one sample
  (R03-G14-01, `constraintCount` 3); judged only on a full vector.
- **CheapestDialOutcome (shared, VisualCoreSimulation, unchanged):** `search` (`ProductSearchOutcome`: work, finished,
  solution count, refutation), `best` (`[Int]?`), `bestCost`, `bestChanged`, `steps` (`[(index: Int, delta:
  Int)]?`, nil exactly when `best` is nil).
- **SonataWitness:** target (`SonataSetting`), moves (`[DialTurn]`), moveCount (computed, = moves.count = the line
  plus ring distance sum from the start), changedEntries (0 … 2 · turnable), solutionCount, isUnique (computed,
  solutionCount = 1), work, contrast?, certificate?, contradictsFlag.
- **SonataContrast:** move (`DialTurn`) and reason (`SonataJudgement`, always `unsettled`). The move is listed by
  `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **SonataSolverResult:** `solved(SonataWitness)`, `trivial(SonataWitness)` (0 moves; only from a start other than
  the level's, since R03-G14-01 refuses a solving start), `unsolvable(work:certificate:)`, `undecided(work:)`. No
  verdict past the budget.
- **SonataSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g14.solver`, checked before any
  work (budget first).
- **Board:** a `SonataSetting` with one frequency 1 … 4 and one phase 0 … 11 per patch, and every pinned patch at its
  level frequency and phase (`SurfaceSonataPuzzle.isBoard`).
- **Certificate:** `ProductRefutation` with `domainSizes` [4, 12] repeated per turnable patch; every non-solving
  setting is a full-length dead end, every solving one a solution; at most 110,592 entries (kept up to 131,072).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
