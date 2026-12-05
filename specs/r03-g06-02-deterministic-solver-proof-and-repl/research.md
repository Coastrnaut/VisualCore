# Research: R03-G06-02

## 0. Read-only audit (2026-12-05)

- **R03-G06-01 Core:**
  - `GradientLocksmithLock`:
    - `turned(_:offsets:wheel:by:)` turns a wheel and its geared followers (`DriveTree.turned`, ring size S);
    - `judge(_:offsets:)` lists every pin's state in pin order and every conflict (unpinned seam places only) in
      seam-major, then spoke order; its reason is the first unmet pin, else the first conflict;
    - `firstViolation(_:offsets:throughWheel:)` judges the pins and seam places whose outer wheel is at most k and
      returns the first violated one with its constraint number (pin i → i, seam place (s, p) → P + s · S + p);
    - `prefixOffsets(_:free:)` turns the first L free-wheel values into offsets and returns k (the next free wheel's
      index minus 1, or W − 1);
    - `judgementDigest` is defined up to 4,096 boards.
  - `GradientLocksmithLevel`: 2 … 6 wheels, 3 … 12 sectors, wheel 0 fixed, geared drivers nearer the core with sign
    ±1, chains of at most 4 links, pins 1 … 60, budget 1 … 60, hold 8, `certifiedImpossible`, `freeWheels`,
    `startOffsets`; the initializer refuses a start that already opens and a failing pair of fixed wheels.
  - `GradientLocksmithPlay`: a turn costs 1 move however many wheels it drags; `commit` is free and gives, in order,
    `failed(.impossible)` on a `certifiedImpossible` level, `solved`, `failed(.noMovesLeft)` with no move left, else
    `blocked(LockReason)`; a turn past the budget is refused with `budgetExhausted`; the state fingerprint excludes
    `lastTick` (`CanonicalJSON.fingerprint`).
  - `GradientLocksmithPuzzle`: state `LockOffsets`, move `LockMove`; `moves(in:)` lists each free wheel +1, then −1;
    `apply` refuses a non-free wheel, a direction other than ±1 and a wrong length; `isSolved` is the judgement's
    `isOpen`. There is no board rule yet.
- **Shared (R03-G03-02):** `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`,
  `RefutationChecker.verify(_:violates:solves:) -> Int` and `FingerprintChain`, read from
  `VisualCoreSimulation/ProductRefutation.swift` and `FingerprintChain.swift`.
- **Shared (R03-G04-02):** `RingTurns.distance(from:to:count:)` and `plan(from:to:count:) -> (delta, count)`, +1 on
  a tie.
- **Model (R03-G05-02):** `ColorAlchemySpiresSolver` and `ColorAlchemySpiresReplay` supply the result shape, the budget
  constants and the independent certificate checker.
- **Replay copies:** `ColorAlchemySpiresReplay.digest`, `HarmonicArchipelagoReplay`, `HarmonicHelixReplay`,
  `PrismSymphonyReplay` and `RippleClockworkReplay` each build a play, append its fingerprint before and after each
  action to a `FingerprintChain` and return the digest; each `verify` replays its witness through its puzzle's
  `apply` in a private loop. No shared helper exists in `Packages/VisualCore` (checked 2026-12-05).
- **No solver exists** in `GradientLocksmithCore`.

## Decisions

- **D1 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch`. *Alternative:* a game-specific search, rejected by the reuse ruling.
- **D2 One variable per free wheel, valued by its final offset** (clarification 1). *Alternative:* one variable per
  wheel, whose product holds unreachable settings.
- **D3 Dead ends from the lock's own prefix judgement** (clarification 2, second-pass 1). `firstViolation` on
  `prefixOffsets` judges exactly the constraints of depth ≤ L, so it is reused as `violated`. *Alternatives:* arc
  consistency or a dynamic variable order, which break the odometer tiling; a second judge, which could drift.
- **D4 Cost and tie-break** (clarification 3). The turn count is Σ `RingTurns.distance(start_f, value_f, S)`, and
  changed is the number of free wheels whose value differs from their start. The best solution is the lexicographic
  minimum of (turns, changed, values). `ProductSearch` reports solutions in odometer order, so keeping only strict
  improvements gives the lexicographic minimum among ties.
- **D5 Turn order** (clarification 4). Free wheel by free wheel in wheel order, `RingTurns.plan`'s delta repeated
  `count` times. Turns of free wheels are always legal and commute.
- **D6 Independent certificate checker.** `GradientLocksmithReplay.verifyCertificate` recomputes the depths from the
  level and judges a dead end with `judge` (pin state or listed conflict), not `firstViolation`, and solutions with
  `GradientLocksmithPuzzle.isSolved`. It shares no code with the solver.
- **D7 Two replays of one witness** (second-pass clarification 4). The turns go through the puzzle contract
  (`PuzzleReplay.replayed`), which has no budget. The same turns go through the play and must give `solved` exactly
  when their count is within the budget and the level is not `certifiedImpossible`.
- **D8 Contrast** (clarification 6). The first `moves(in:)` move from the target whose setting the lock does not
  open, with the judgement's reason. Every listed move is accepted from a board.
- **D9 R03-F07 shape.** `pipelineParts(witness)` gives the turns, the turn count and the work, and
  `PuzzleValidator.certify` agrees with them: its breadth-first shortest path equals the turn count, because turns of
  different wheels commute and each wheel's shortest way is its ring distance. Branching is 2 · free ≤ 10, within the
  default `FairnessBudget.maxBranching` of 64.
- **D10 `PuzzleReplay` shape** (second-pass clarification 5). Closures (`apply`, `fingerprint`) keep it free of any
  game type and any conformance. `replayed` uses `moves(in:)` membership and `apply`, the rule of
  `PuzzleValidator.certify`. *Alternative:* a play protocol, which every game would have to adopt.
- **D11 Board rule.** `isBoard(o)` ⇔ |o| = W, every offset in 0 … S − 1, and `prefixOffsets(level, free: o's free
  offsets).offsets == o`. It reuses the drive tree through `prefixOffsets` rather than restating the gear rule.
