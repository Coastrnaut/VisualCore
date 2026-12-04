# Research: R03-G04-02

## 0. Read-only audit (2026-12-04)

- **R03-G04-01 Core:**
  - `HarmonicArchipelagoField`:
    - `judge(_:settings:)` stops at the first unsatisfied tick, using the private `judgeTick`, `firstCrossing` and
      `exemption`;
    - `samples(_:bridge:settings:tick:)` reads only the oscillators of the bridge's `from` and `to` islands, plus the
      bridge's fixed modes;
    - `modeIndex` and `phaseStep` reduce any integer;
    - `judgementDigest` is defined only up to 4,096 settings.
  - `ArchipelagoSettings(modes:steps:)`, and `ArchipelagoReason` (`missedStone`, `touchedVolume`, `crossing`).
  - `HarmonicArchipelagoPlay`:
    - the actions `tuneMode` / `tunePhase` (±1, wrapping, 1 move), `setMode` / `setPhase` (1 move, the current
      value too) and `commit` (free);
    - the status `blocked(ArchipelagoReason)` while moves remain, else `failed(.noMovesLeft)`;
    - `failed(.impossible)` on a `certifiedImpossible` level;
    - the fingerprint excludes `lastTick`.
  - `HarmonicArchipelagoPuzzle`:
    - the state is `ArchipelagoSettings`, and a move is `Move(island:phase:by:)`;
    - `moves(in:)` lists per island the mode −1, +1 (when it has more than one mode), then the phase −1, +1 (when it
      has more than one step);
    - `apply` wraps and has no budget; `isSolved` is the judge.
- **Shared (R03-G03-02):** `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`,
  `RefutationChecker.verify(_:violates:solves:) -> Int` and `FingerprintChain`. The signatures were read from
  `VisualCoreSimulation/ProductRefutation.swift` and `FingerprintChain.swift`.
- **Ring copies:**
  - `HarmonicHelixSolver.turnsBetween` and `circularDistance`;
  - `RippleClockworkSolver.cost` and `movesBetween`, whose dial loops are rings and whose ratio loops are linear;
  - `PrismSymphonySolver.turnDistance` and `turnsBetween`.
  All three compute d = ((b − a) mod n + n) mod n, then min(d, n − d) and the delta +1 when d ≤ n − d.
- **`HueStep.distance(to:)`** (VisualCoreMath) is a ring distance fixed to 12 hues on its own type. It is not a
  general ring piece, so `RingTurns` does not duplicate it, and it stays as it is.
- **No solver exists** in `HarmonicArchipelagoCore`, and no `RingTurns` exists in `Packages` (checked 2026-12-04).

## Decisions

- **D1 Shared search, game constraints.** The game supplies only `violated(prefix)` and the solution callback to
  `ProductSearch`. *Alternative:* a game-specific search, rejected by the reuse ruling.
- **D2 Earliest decision** (second-pass clarification 1). A bridge depends on its two islands, and a pair on up to
  four. Depth = 1 + the last dependent variable, or 0. Only constraints of depth L are evaluated at prefix length L,
  which is exact because all their inputs are assigned. *Alternatives:* arc consistency, or a dynamic variable
  order, which breaks the odometer tiling.
- **D3 Evaluators share the judge's tick code.** The private `judgeTick` is split into a shared per-tick function that
  takes a bridge subset. `bridgeHolds` runs it over the stones and volumes of one bridge, and `clearanceHolds` over
  one pair's clearance, at every tick 0 … 6. The judge keeps calling it for all bridges, so its bytes are unchanged
  (the judgement digests pin this). *Alternative:* a second copy of the tick rules, which could drift from the judge.
- **D4 Cost and tie-break** (clarification 3). The tune distance is Σ `RingTurns.distance`, and changed is the number
  of controls with target ≠ start. The best solution is the lexicographic minimum of (tune distance, changed,
  values). `ProductSearch` reports solutions in odometer order, so keeping only strict improvements gives the
  lexicographic minimum among ties. Fewest moves = the minimum of changed.
- **D5 Independent certificate checker.** `HarmonicArchipelagoReplay.verifyCertificate` recomputes the controls, the
  constraint list and the dependencies from the level. It builds settings from the prefix with start values elsewhere,
  judges dead ends with the public evaluators and solutions with the judge, and shares no code with the solver.
- **D6 Two replays of one witness** (second-pass clarification 2). The tunes go through the puzzle contract, which has
  no budget. The sets go through the play and must give `solved` exactly when the fewest moves are within the budget
  and the level is not `certifiedImpossible`.
- **D7 Contrast** (second-pass clarification 3). The first `moves(in: target)` move whose result does not solve,
  together with the judge's reason.
- **D8 R03-F07 shape.** `pipelineParts(witness)` gives the tunes, the tune count and the work, and
  `PuzzleValidator.certify` agrees with them.
- **D9 RingTurns adoption** (second-pass clarification 4). Each adopter keeps its signature and forwards to
  `RingTurns`. The adopters' solver, replay and curriculum pins prove that the outputs are unchanged, and their
  package manifests are rewritten in the same commit.
