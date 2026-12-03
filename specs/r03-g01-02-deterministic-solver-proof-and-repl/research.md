# Research: R03-G01-02

## 0. Read-only audit (2026-12-03)

- **R03-G01-01 Core.**
  - `HarmonicHelixField.judge` and `samples`.
  - The internal `judgeTick` loops over spirals, and each spiral uses its own samples (its harmonics plus the dials
    that target it).
  - `HarmonicHelixPlay.apply` with the internal `block(of:)` rule.
  - `HarmonicHelixPuzzle`, with moves of ±1 per dial.
  - `HarmonicHelixState.fingerprint`, which leaves out `lastTick`.
- **`PuzzleValidator.certify`** takes a `PuzzleLevel(rulesID:start:solution:uniqueness:budget:seed:)`.

## Decisions

- **D1.** The lead adds an internal `HarmonicHelixField.spiralHolds(_ level:, spiral:, steps:) -> Bool`, giving the
  per-spiral satisfaction over the hold ticks with an early exit. It is the same tick logic as `judgeTick`, restricted
  to one spiral (clarification 1).
- **D2.** The solver follows clarifications 2, 3 and 5. Circular distance is `min(d, steps − d)` with
  `d = (target − start) mod steps`. A turn goes `+` when `d ≤ steps − d`.
- **D3.** The replay follows clarification 4. `verify` plays the witness turns, then commit, at ticks 0, 1, 2, …
- **D4.** In the R03-F07 shape, the solution moves are `HelixMove`s in witness order and the shortest length is
  `moves`. `PuzzleValidator.certify` builds a `PuzzleLevel` with the start steps and those moves.
