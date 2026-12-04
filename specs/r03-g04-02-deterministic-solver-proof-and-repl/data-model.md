# Data model: R03-G04-02

- **RingTurns (shared).**
  - distance = min(d, n − d), for d = (to − from) mod n;
  - plan = (delta, count): delta is +1 when d ≤ n − d, else −1, and count is min(d, n − d);
  - n ≥ 1.
- **Control (internal):** island, phase flag and domain size.
  - Per island in island order: the mode when it has more than one mode, then the phase when it has more than one
    step.
- **Constraint (internal):** `bridge(b)` or `pair(i, j)`, with its dependencies and its depth.
  - The bridges come first, then the pairs i < j when the clearance is above 0.
- **ArchipelagoWitness:** target, tunes, tuneCount, fewestMoves, solvingSettings, isUnique, work, contrast? and
  certificate?.
  - tuneCount = Σ ring distance.
  - isUnique ⇔ solvingSettings = 1.
- **ArchipelagoContrast:** move and reason.
  - The move's result does not solve, and the reason is the judge's.
- **ArchipelagoSolverResult:** `solved`, `trivial`, `unsolvable(work, certificate?)` or `undecided(work)`.
  - No verdict past the budget.
- **ArchipelagoSolverError:** `budget(Int)` or `start(String)`, with reason code `r3-g04.solver`, before any work.
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the state fingerprint before and after each
  action.
