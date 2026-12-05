# Data model: R03-G06-02

- **PuzzleReplay (shared).**
  - digest = `FingerprintChain` over fingerprint(start) and fingerprint(play) after each action, accepted or not;
  - replayed(rules, moves, from: s) = the state after every move, or nil at the first move that `moves(in:)` does not
    list or `apply` refuses; an empty list gives s.
- **Free-wheel variable (internal):** wheel index, start offset and domain size S.
  - The free wheels in wheel order (`level.freeWheels`); at most 5.
- **Constraint (internal):** pin i (number i) or seam place (s, p) (number P + s · S + p), with its depth
  |{free wheels ≤ s + 1}|. A pinned seam place's number always holds.
- **LockWitness:** target, turns, turnCount, changedWheels, openingSettings, isUnique, work, contrast? and
  certificate?.
  - turnCount = turns count = Σ `RingTurns.distance` from the start.
  - isUnique ⇔ openingSettings = 1.
- **LockContrast:** move and reason.
  - The move is listed by `moves(in:)`, the result does not open, and the reason is the judgement's.
- **LockSolverResult:** `solved`, `trivial`, `unsolvable(work, certificate?)` or `undecided(work)`.
  - No verdict past the budget.
- **LockSolverError:** `budget(Int)` or `start(String)` ("board"), with reason code `r3-g06.solver`, before any work.
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the state fingerprint before and after each
  action.
