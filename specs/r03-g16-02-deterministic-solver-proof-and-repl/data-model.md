# Data model: R03-G16-02

- **Entry (internal):** one per turnable gate in `ColorVaultsField.variables` order (ascending chamber index): the
  shift (domain 12, index = shift, `wraps` true: a ring). 1 … 4 entries (R03-G16-01 allows 1 … 4 turnable gates).
- **Constraint:** 0 astray (a hue target that does not hold: the chamber is dark or lit with another hue), 1 leak (a
  dark target that is lit), 2 clash (two walled chambers lit with the same hue) (R03-G16-01, `constraintCount` 3);
  judged on every prefix for the decided chambers only.
- **CheapestDialOutcome (shared, VisualCoreSimulation, unchanged):** `search` (`ProductSearchOutcome`: work, finished,
  solution count, refutation), `best` (`[Int]?`), `bestCost`, `bestChanged`, `steps` (`[(index: Int, delta:
  Int)]?`, nil exactly when `best` is nil).
- **VaultWitness:** target (`VaultSetting`), moves (`[DialTurn]`), moveCount (computed, = moves.count = the ring
  distance sum from the start), changedEntries (0 … turnable), solutionCount (settings), isUnique (computed,
  solutionCount = 1), work, contrast?, certificate?, contradictsFlag.
- **VaultContrast:** move (`DialTurn`) and reason (`VaultJudgement`, always `unmatched`). The move is listed by
  `moves(in:)` and accepted, and the reason is `physicalJudge` of the result.
- **VaultSolverResult:** `solved(VaultWitness)`, `trivial(VaultWitness)` (0 moves; only from a start other than the
  level's, since R03-G16-01 refuses a solving start), `unsolvable(work:certificate:)`, `undecided(work:)`. No verdict
  past the budget.
- **VaultSolverError:** `budget(Int)` or `start(String)` ("board"), reason code `r3-g16.solver`, checked before any
  work (budget first).
- **Board:** a `VaultSetting` with one shift 0 … 11 per chamber, shift 0 for chamber 0, and every pinned gate at its
  level shift (`ColorVaultsPuzzle.isBoard`).
- **Certificate:** `ProductRefutation` with `domainSizes` [12] repeated per turnable gate; dead ends at any depth
  (the pruned prefixes) and full-length solutions; at most 20,736 entries (kept up to 32,768).
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the play fingerprint before and after each action.
