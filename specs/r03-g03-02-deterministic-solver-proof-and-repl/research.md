# Research: R03-G03-02

## 0. Read-only audit (2026-12-03)

- **R03-G03-01 Core.**
  - `PrismSymphonyLevel`: `prisms` (`allowed`, `start`, `isAdjustable`), `voices` (`source`, `path`), `junctions`
    (`at`, `kind`, `root`), `neighbours`, `impliedPairs` (prism order; (A,B), (A,C), (B,C); a prism at path index i
    gives position k = i + 1), `adjustablePrisms`, `startSettings`, `budget`, `certifiedImpossible`.
  - `PrismSymphonyField.transfers/hues/judge` and `PrismJudgement.firstUnsounded/conflicts/isSolved`.
  - `PrismSymphonyPlay.apply`; the internal `block(of:)`; `staleTick` only below the last tick; the state fingerprint
    excludes `lastTick`.
  - `PrismSymphonyPuzzle`: state `PrismSettings`, move `PrismMove(prism:delta:)`, moves over adjustable prisms −1 then
    +1, `apply` wraps; rulesID `r03-g03-prism-symphony`.
- **`PuzzleValidator.certify(_:rules:)`** takes a `PuzzleLevel` with the start and the stated solution, as used by
  `PrismSymphonyPuzzleTests`.
- **Replay digests.** `HarmonicHelixReplay.digest` and `RippleClockworkReplay.digest` both hash the UTF-8 text
  fp₀ LF fp₁ LF … with `StableHash.sha256Hex`. `ReplayHash` (R02-F14) chains `UInt64` checksums and is a different
  format; it stays.
- **No existing product search or refutation** in VisualCoreSimulation (`CertificateChecker` checks route
  certificates of `RouteGraph`).

## Decisions

- **D1 Shared search, game constraints.** The depth-first product search, the budget, the saturating counts and the
  certificate are game-free and shared; the game supplies the per-prefix violation test and the solution callback.
  *Alternatives:* a Prism-only search (another game would copy it; against the reuse ruling).
- **D2 Earliest decision.** A constraint's dependency set is the adjustable prisms on its voices' paths up to its
  positions (both positions for a pair); its depth is 1 + the index of its last dependency in variable order, or 0.
  Checking only at that depth is exact (all inputs known) and as early as possible for this order.
  *Alternatives:* arc-consistent domain filtering (more pruning, but a certificate entry would need domain records;
  not needed at curriculum sizes); dynamic variable order (breaks the odometer tiling).
- **D3 Cost and tie-break** as clarification 1: turns = Σ min(d, n − d) with d = (target − start) mod n; changed =
  number of prisms with target ≠ start; best by (turns, changed, indices) lexicographically; fewest sets = min changed
  over all solutions. Turn direction: +1 when d ≤ n − d (a tie turns +1).
- **D4 Certificate tiling without products.** The checker keeps the next expected setting as a vector; an entry of
  prefix length L must match its first L values and have zeros after; it then advances the vector at position L − 1
  with carry. The space is covered when the carry leaves position 0 exactly after the last entry. No overflow.
- **D5 Independent checker.** `PrismSymphonyReplay.verifyCertificate` recomputes dependency sets and decision depths
  from the level, sets unassigned prisms to index 0 when computing hues (they do not affect a decided constraint), and
  judges solutions with `PrismSymphonyField.judge`. It shares no code with the solver beyond the public rules.
- **D6 Fingerprint chain.** `FingerprintChain` keeps the UTF-8 bytes; Helix and Ripple call it, and their pinned
  digests prove the bytes unchanged.
- **D7 Contrast** in `PrismSymphonyPuzzle.moves` order (−1 before +1), the block from the play's commit rule.
- **D8 R03-F07 shape.** `pipelineParts(witness)` gives the turns as `solution`, the turn count as `shortest` and the
  work as `explored`; `PuzzleValidator.certify` with the start and the turns agrees.
- **D9 Two replays of one witness.** Turns cost one move each in the play, so a long turn path could exceed the move
  budget although few sets would win. The checker therefore applies the turns through the puzzle contract (the length
  `PuzzleValidator` measures) and plays the target's sets through the play (the cost the budget measures); both must
  agree on the target. Recorded in the spec (acceptance scenario 1, FR-R03G0302-009) at plan.
