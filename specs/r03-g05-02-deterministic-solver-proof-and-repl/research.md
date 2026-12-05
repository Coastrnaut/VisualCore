# Research: R03-G05-02

## 0. Read-only audit (2026-12-04)

- **R03-G05-01 Core:**
  - `ColorAlchemySpiresField`:
    - `trayLeft(_:stacks:)` counts only plinth discs; `moves(_:)` lists per plinth a place of each kind, then a lift;
    - `apply(_:to:in:)` refuses an overdrawn kind, a full stack, an empty lift and a non-plinth;
    - `trace(_:stacks:beam:)` reads only the cells of the beam's line (`CellGrid.rowCells` or `columnCells`);
    - `conflicts(_:stacks:)` reads the two cells of each `CellGrid.pairs` entry at every height, through the private
      `disc`, which ignores rocks;
    - `judge` reports the first wrong beam, else the first conflict; `judgementDigest` is defined up to 4,096 boards.
  - `ColorAlchemySpiresLevel`: `startStacks`, `isBuildable(_:)`, `grid`, `heights` 1 … 3, kinds 1 … 6, distinct
    transfers, budget 1 … 50, `certifiedImpossible`; the initializer refuses a start that already solves and a fixed
    spire pair that conflicts.
  - `ColorAlchemySpiresPlay`: `place` / `lift` cost 1 move; `commit` is free and gives, in order, `failed(.impossible)`
    on a `certifiedImpossible` level, `solved`, `failed(.noMovesLeft)` with no move left, else `blocked(SpireBlock)`;
    a place or lift past the budget is refused with `budgetExhausted`; the state fingerprint excludes `lastTick`.
  - `ColorAlchemySpiresPuzzle`: state `SpireStacks`, move `SpireMove`; `isBoard` checks the counts, rocks, fixed
    spires, kinds, heights and the tray; `isSolved` is `isBoard` and the judge.
- **Shared (R03-G03-02):** `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`,
  `RefutationChecker.verify(_:violates:solves:) -> Int` and `FingerprintChain`, read from
  `VisualCoreSimulation/ProductRefutation.swift` and `FingerprintChain.swift`.
- **Model (R03-G04-02):** `HarmonicArchipelagoSolver` and `HarmonicArchipelagoReplay` supply the result shape, the
  budget constants and the independent certificate checker.
- **Ranking and stack helpers:** none in `Packages/VisualCore` (checked 2026-12-04: no rank, unrank or mixed-radix
  code). `RingTurns` is a ring piece and does not fit stacks.
- **No solver exists** in `ColorAlchemySpiresCore`.

## Decisions

- **D1 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch`. *Alternative:* a game-specific search, rejected by the reuse ruling.
- **D2 One variable per plinth, valued by stack rank** (clarification 1). The domain is every stack a plinth could
  hold, ranked by `BoundedStacks`. *Alternatives:* one variable per (plinth, height), whose product holds gapped
  stacks; values filtered by the tray up front, which the checker would have to trust.
- **D3 Earliest decision and monotone tray** (clarification 2, second-pass 1). A beam depends on the plinths of its
  line and a pair on its two cells, so depth = 1 + the last such variable, or 0. The tray only grows as plinths are
  assigned, so it is checked at every depth from 1 on the assigned plinths alone. Unassigned plinths are read as
  empty, which no decided beam or pair reads. *Alternatives:* arc consistency or a dynamic variable order, which break
  the odometer tiling; unassigned plinths at their start stacks, which makes a tray dead end unsound.
- **D4 Evaluators share the judge's code.** `trayHolds` reads `trayLeft`, `beamHolds` the last hue of `trace`, and
  `pairHolds` the same `disc` test as `conflicts`. The judge is not edited, so its bytes are unchanged (the judgement
  digest and the trace hash pin this). *Alternative:* a second copy of the rules, which could drift from the judge.
- **D5 Cost and tie-break** (clarification 3). The move distance is Σ `BoundedStacks.distance(from: start, to:
  target)`, and changed is the number of plinths whose target differs from the start. The best solution is the
  lexicographic minimum of (distance, changed, values). `ProductSearch` reports solutions in odometer order, so keeping
  only strict improvements gives the lexicographic minimum among ties.
- **D6 Lifts first** (clarification 4). All lifts (plinth order, top down), then all places (plinth order, bottom up).
  After the lifts every plinth holds a bottom part of its target, so the places never overdraw a kind the target does
  not overdraw.
- **D7 Independent certificate checker.** `ColorAlchemySpiresReplay.verifyCertificate` recomputes the plinths, the
  constraint list and the depths from the level, builds the prefix board itself, judges dead ends with the public
  evaluators and solutions with `ColorAlchemySpiresPuzzle.isSolved`, and shares no code with the solver.
- **D8 Two replays of one witness** (second-pass clarification 3). The moves go through the puzzle contract, which has
  no budget. The same moves go through the play and must give `solved` exactly when their count is within the budget
  and the level is not `certifiedImpossible`.
- **D9 Contrast** (clarification 6). The first `moves(_:)` move from the target that `apply` accepts and whose board the
  judge does not solve, with the judge's reason.
- **D10 R03-F07 shape.** `pipelineParts(witness)` gives the moves, the move count and the work, and
  `PuzzleValidator.certify` agrees with them: its breadth-first shortest path equals the move distance, because each
  plinth needs its own pops and pushes.
- **D11 `BoundedStacks` shape** (second-pass clarification 4). Counts as Int?, nil past 2⁶²; rank and unrank nil out
  of range; the edit as pops and pushes. *Alternative:* a generic mixed-radix counter, which no second game needs.
