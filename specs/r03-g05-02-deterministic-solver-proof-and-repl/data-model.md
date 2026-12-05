# Data model: R03-G05-02

- **BoundedStacks (shared).**
  - count = 1 + k + … + k^H for alphabet k ≥ 1 and max height H ≥ 0, nil past 2⁶²;
  - rank order: shorter stacks first, then lexicographic from the bottom symbol; rank 0 is the empty stack;
  - edit(from: s, to: t) = (pops: |s| − p, pushes: t[p…]) for p the longest common bottom part; distance = pops +
    pushes count.
- **Plinth variable (internal):** cell, start stack and domain size `BoundedStacks.count(kinds, heights)`.
  - The plinths in row-major cell order (`isBuildable`).
- **Constraint (internal):** `tray(kind)`, `beam(index)` or `pair(index)`, with its read plinths and its depth.
  - Tray kinds first (depth "every"), then beams in beam order, then `grid.pairs` in pair order.
- **SpireWitness:** target, moves, moveCount, changedPlinths, solvingStackings, isUnique, work, contrast? and
  certificate?.
  - moveCount = moves count = Σ `BoundedStacks.distance` from the start.
  - isUnique ⇔ solvingStackings = 1.
- **SpireContrast:** move and reason.
  - `apply` accepts the move, the result does not solve, and the reason is the judge's.
- **SpireSolverResult:** `solved`, `trivial`, `unsolvable(work, certificate?)` or `undecided(work)`.
  - No verdict past the budget.
- **SpireSolverError:** `budget(Int)` or `start(String)` ("board"), with reason code `r3-g05.solver`, before any work.
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the state fingerprint before and after each
  action.
