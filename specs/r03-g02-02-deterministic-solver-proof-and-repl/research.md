# Research: R03-G02-02

## 0. Read-only audit (2026-12-03)

- **R03-G02-01 Core.**
  - `RippleClockworkField.effectiveGears`, `position` (rounded fixed-point kernel sum over all gears), `judge` (all
    node holds, then volume contact at a depth chosen from the effective gears).
  - `RippleClockworkPlay.apply` with the internal `block(of:in:)` rule; `staleTick` below the last accepted tick;
    `RippleClockworkState.fingerprint` without `lastTick`.
  - `RippleClockworkPuzzle`: state `ClockSettings`, move `ClockMove(control:delta:)`, moves dials then selectors, −1
    then +1; `apply` nil past a ratio end; rulesID `r03-g02-ripple-clockwork`.
- **`PuzzleValidator.certify`** takes a `PuzzleLevel(rulesID:start:solution:uniqueness:budget:seed:)`, as used by
  `RippleClockworkPuzzleTests`.

## Decisions

- **D1 Whole-product search with a reach bound.** Every gear moves every node's hit, so the Harmonic Helix
  decomposition does not apply. The search assigns gears in order and prunes with clarification 1's bound.
  *Alternatives:* plain enumeration (exponential without pruning; kept only as the test reference); meet-in-the-middle
  over gear halves (needs a metric index; not needed at curriculum sizes).
- **D2 Bound constants.** A gear's displacement norm is at most radius + |lift|; the kernel's per-term error and the
  two roundings (partial and full) add at most 1 per gear plus 2. The test "pruned = unpruned" on every small level,
  plus a level solved exactly on a node's radius, proves the bound is not too tight.
- **D3 Cost.** Dial distance min(d, steps − d), d = (target − start) mod steps; selector distance |Δ|; ties by the
  control vector (clarification 3 and FR-R03G0202-003).
- **D4 Contrast in puzzle order** (−1 before +1), matching `RippleClockworkPuzzle.moves`, so the hint feature can
  phrase it as one legal move.
- **D5 Replay.** As clarification 5; `verify` uses ticks 0, 1, 2, … and the commit at the next tick.
- **D6 R03-F07 shape.** The solution is `witness.moves`, the shortest length `moveCount`, the states explored `work`;
  `PuzzleValidator.certify` builds a `PuzzleLevel` with the start settings and those moves.
