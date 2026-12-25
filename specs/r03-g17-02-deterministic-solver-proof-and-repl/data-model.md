# Data model: R03-G17-02

- **Entry (internal):** one per turnable prism in `PhotonOrchardField.variables` order (ascending prism index): the
  direction (domain 6, index = direction 0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z; `wraps` true: a ring). 1 … 4 entries
  (R03-G17-01 allows 1 … 4 turnable prisms).
- **Constraint:** 0 a lost beam (out of the orchard, into a leaf, into an emitter or round a loop), 1 a beam reaching a
  fruit with another hue than its target, 2 a dark fruit once every beam is decided (R03-G17-01, `constraintCount`
  3); judged on every prefix for the decided beams only (a beam whose walk meets known prisms only).
- **CheapestDialOutcome (shared, VisualCoreSimulation, unchanged):** `search` (`ProductSearchOutcome`: work, finished,
  solution count, refutation), `best` (`[Int]?`), `bestCost`, `bestChanged`, `steps` (`[(index: Int, delta:
  Int)]?`, nil exactly when `best` is nil).
- **OrchardWitness:** target (`PhotonSetting`), moves (`[DialTurn]`), moveCount (computed, = moves.count = the ring
  distance sum from the start), changedEntries (0 … turnable), solutionCount (settings), isUnique (computed,
  solutionCount = 1), work, contrast?, certificate?, contradictsFlag.
- **OrchardContrast:** move (`DialTurn`) and reason (`PhotonJudgement`, always `unripe`). The move is listed by
  `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **OrchardSolverResult:** `solved(OrchardWitness)`, `trivial(OrchardWitness)` (0 moves; only from a start other than
  the level's, since R03-G17-01 refuses a solving start), `unsolvable(work:certificate:)`, `undecided(work:)`. No
  verdict past the budget.
- **OrchardSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g17.solver`, checked before any
  work (budget first).
- **Board:** a `PhotonSetting` with one direction 0 … 5 per prism and every pinned prism at its level direction
  (`PhotonOrchardPuzzle.isBoard`).
- **Certificate:** `ProductRefutation` with `domainSizes` [6] repeated per turnable prism; dead ends at any depth (the
  pruned prefixes) and full-length solutions; at most 1,296 entries (kept up to 2,048).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
