# Research: R03-G07-02

## 0. Read-only audit (2026-12-06)

- **R03-G07-01 Core:**
  - `BesselFountainBasin`:
    - `domain(_:slot:)` lists a slot's terms mode-major in list order, then level −L … L; one term for a fixed slot;
    - `assigned(_:prefix:)` turns the first k domain indices of the adjustable slots into terms (fixed slots known);
    - `firstViolation(_:assigned:)` judges every constraint over the height intervals of the unknown slots and
      returns the lowest-numbered one that every completion violates (crown i → i, lid l → C + l, pump → C + K);
    - `violates(_:assigned:constraint:)` answers the same for one named constraint;
    - `judge(_:setting:)` gives heights, crown states, lid contacts, `pumpUsed` and the reason; `rises` is
      reason == nil (crowns and lids only, not the pump).
  - `BesselFountainLevel`: rings 8, 12 or 16; limit 1 … 3; pump 1 … 12; slots 1 … 4 (fixed, amplitude, full); at
    most 8 lids; budget 1 … 60; `certifiedImpossible`; at most 1,000,000 settings; `startSetting`, `adjustableSlots`.
  - `BesselFountainPlay.stepped` is the one place for the step rules (mode steps wrap over the allowed list; level
    steps refused beyond ±L or over the pump); `committedStatus` gives `failed(.impossible)` on a
    `certifiedImpossible` level, then `solved`, then `failed(.noMovesLeft)`, else `blocked(reason)`.
  - `BesselFountainPuzzle`: state `FountainSetting`, move `FountainMove(slot:dial:direction:)`; `moves(in:)` lists
    per adjustable slot mode +1, mode −1 (full only), level +1, level −1; `apply` forwards to `stepped`; `isSolved`
    is `rises`. There is no board rule yet.
- **Shared (R03-G03-02, R03-G06-02):** `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`,
  `RefutationChecker.verify(_:violates:solves:) -> Int`, `FingerprintChain`, `PuzzleReplay.digest` and `replayed`.
- **Shared (R03-G04-02):** `RingTurns.distance(from:to:count:)` and `plan(from:to:count:) -> (delta, count)`, +1 on
  a tie.
- **Private trackers (the cheapest-solution keeper):**
  - `ColorAlchemySpiresSolver.Tracker`: cost `distances[p][v]` from a table; keeps (distance, changed) strictly
    smaller, first of a tie.
  - `GradientLocksmithSolver.Tracker`: cost `RingTurns.distance(start, v, S)`; same rule.
  - `HarmonicArchipelagoSolver.Tracker`: cost `RingTurns.distance(start, v, size_p)`; same rule, plus
    `fewestMoves` = min changed over every solution.
  - `PrismSymphonySolver.Tracker`: re-judges each solution, compares (turns, changed, indices) with an explicit
    `precedes` and records `disagreed`; not the same rule.
  - Ripple Clockwork and Harmonic Helix have no `Tracker` type.
  - Common rule of three solvers: Σ per-position cost of the value (a table lookup in all three once the ring
    distance is tabulated), then changed positions, first of a tie kept; an optional fewest-changed count.
- **Private contrast loops:** `GradientLocksmithSolver.contrast`, `RippleClockworkSolver.contrast`,
  `PrismSymphonySolver.contrast` and `HarmonicArchipelagoSolver.contrast` iterate `puzzle.moves(in: target)`, skip a
  nil `apply`, and return the first result whose judgement fails, with a game reason. `ColorAlchemySpiresSolver`
  iterates `ColorAlchemySpiresField.moves(level)` (not the puzzle's list); `HarmonicHelixSolver` iterates dials
  directly. Common rule of four solvers: the first accepted puzzle move whose result a reason function judges failing.
- **No solver exists** in `BesselFountainCore`; no `CheapestSolution` or `PuzzleContrast` exists in `Packages`
  (checked 2026-12-06).

## Decisions

- **D1 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch`. *Alternative:* a game-specific search, rejected by the reuse ruling.
- **D2 One variable per adjustable slot, valued by a domain index** (clarification 1). *Alternative:* separate mode
  and level variables, which double the depth and prune nothing sooner.
- **D3 Dead ends from the basin's interval judgement** (clarification 2; second session 1). `firstViolation` on
  `assigned(prefix)` is sound on prefixes and exact on full settings (R03-G07-01), so it is reused as `violated` at
  every depth, the root included. *Alternative:* a second judge, which could drift.
- **D4 Cost and tie-break** (clarification 3). The per-slot cost of domain index i is the mode-ring distance on the
  allowed list (`RingTurns.distance` on list indices, count |modes|; 0 for an amplitude slot) plus |level − start
  level|. The best solution is the lexicographic minimum of (cost, changed, values); the shared keeper keeps strict
  improvements over solutions arriving in odometer order, which gives exactly that.
- **D5 Pump-safe step order** (clarification 4). Phase 1, slot by slot: the mode steps (`RingTurns.plan`'s delta,
  count times), then the level steps towards 0 while |level| > |target level| or the sign must change. Phase 2, slot
  by slot: the level steps away from 0 up to the target. Mode steps never change Σ |level|; phase 1 only lowers it;
  in phase 2 the sum climbs monotonically to the target's, which is within the pump. Every level lies between the
  start and the target, so ±L is never crossed. Hence `apply` accepts every step, and the count equals the cost.
- **D6 Certificate checker from the public judgements** (clarification 5; second session 1). `violates(prefix, c)` is
  `BesselFountainBasin.violates` of `assigned(prefix)` for a prefix no longer than the variables, false otherwise;
  `solves(setting)` is a full-length setting whose `firstViolation` is nil. The checker judges named constraints, not
  the first index, so it cannot inherit a numbering slip of the search.
- **D7 Two replays of one witness** (second session 4). The steps go through the puzzle contract
  (`PuzzleReplay.replayed`), which has no budget. The same steps go through the play and must give `solved` exactly
  when n ≤ budget and the level is not `certifiedImpossible`.
- **D8 Contrast** (clarification 6). `PuzzleContrast.first(puzzle, from: target) { judge(level, setting: $0).reason }`:
  the first accepted move whose setting does not rise, with the judgement's reason. A refused move (±L, pump) is
  skipped.
- **D9 R03-F07 shape.** `pipelineParts(witness)` gives the steps, the step count and the work, and
  `PuzzleValidator.certify` agrees: its breadth-first shortest path equals the step count, because each dial needs its
  own steps (lower bound) and D5 meets the bound. Branching is at most 16 moves, within the default
  `FairnessBudget.maxBranching` of 64; `maxLength` must be at least the step count (≤ 32).
- **D10 `CheapestSolution` shape.** A struct with `start: [Int]` and `costs: [[Int]]` (per position, per value).
  Every existing keeper's cost is a per-position lookup (tabulating `RingTurns.distance` costs at most 12 entries a
  wheel), so a table covers all three without a closure. It exposes `best`, `bestCost`, `bestChanged`,
  `fewestChanged` and `recorded` (the count of accepted solutions). *Alternatives:* a cost closure (an escaping
  closure in a `Sendable` struct); a generic comparator (Prism's rule differs and stays private).
- **D11 `PuzzleContrast` shape.** A generic static function over `PuzzleRules` with a non-escaping `reason` closure
  returning `Reason?`. It names no game type. *Alternative:* a protocol for judged rules, which every game would have
  to adopt.
- **D12 Adoption by earlier solvers.** In this gate's convergence, Gradient Locksmith, Harmonic Archipelago and Color
  Alchemy Spires may replace their `Tracker` with `CheapestSolution`, and Gradient Locksmith, Ripple Clockwork, Prism
  Symphony and Harmonic Archipelago their contrast loop with `PuzzleContrast`, each only with its committed suite
  unchanged and passing, and its package manifest rewritten. Prism Symphony's tracker, Color Alchemy Spires' and
  Harmonic Helix's contrast loops differ in rule and stay. *Alternative:* adopting now, which would mix sealed-game
  edits into the first implementation round.
- **D13 Board rule.** `isBoard(s)` ⇔ |s| = slots; every fixed slot equals its term; every amplitude slot has its
  mode; every full slot's mode is in its allowed list; every |level| ≤ L; Σ |level| ≤ pump.
- **D14 The pump-forgotten level.** `r03-g07-cx-pump-forgotten` (R 8, L 2, pump 2; amplitude slots of modes 1 and 2
  at level 0; crowns (0, 2,944 … 3,200) and (1, 2,844 … 2,972); no lid; `certifiedImpossible` false). A plain
  enumeration of its 25 settings on 2026-12-06 found one rising setting, (1, +2), (2, +1), with Σ 3 > 2. It lives in
  the solver tests as a fixture, not in a catalog.
