# Data model: R03-G07-02

- **CheapestSolution (shared).**
  - start: one value per position; costs: per position, the cost of each value;
  - record(values) → Bool: false (and nothing kept) for a wrong length or a value outside its cost row; otherwise
    cost = Σ costs[p][values[p]], changed = |{p : values[p] ≠ start[p]}|, recorded += 1, fewestChanged = min, and
    the vector is kept when nothing is kept yet or (cost, changed) is strictly smaller than the kept pair;
  - best (nil before the first record), bestCost, bestChanged, fewestChanged, recorded.
- **PuzzleContrast (shared).** first(rules, from: target, reason) = the first m in `rules.moves(in: target)` with
  `rules.apply(m, to: target)` = next ≠ nil and `reason(next)` = r ≠ nil, as (m, r); nil otherwise.
- **Slot variable (internal):** slot index, start domain index and domain size |modes| · (2L + 1); the adjustable
  slots in slot order, at most 4.
- **Constraint:** crown i (number i), lid l (number C + l), the pump (number C + K), as R03-G07-01.
- **FountainWitness:** target, steps, stepCount (computed), changedSlots, raisingSettings, isUnique (computed), work,
  contrast? and certificate?.
  - stepCount = steps count = Σ per-slot cost from the start.
  - isUnique ⇔ raisingSettings = 1.
- **FountainContrast:** move and reason.
  - The move is listed by `moves(in:)` and accepted, the result does not rise, and the reason is the judgement's.
- **FountainSolverResult:** `solved`, `trivial`, `unsolvable(work, certificate?)` or `undecided(work)`.
  - No verdict past the budget.
- **FountainSolverError:** `budget(Int)` or `start(String)` ("board"), with reason code `r3-g07.solver`, before any
  work.
- **Replay digest:** 64 hex characters, the `FingerprintChain` over the state fingerprint before and after each
  action.
