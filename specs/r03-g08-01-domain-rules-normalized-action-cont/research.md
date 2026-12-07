# Research: R03-G08-01 — Phase Prism domain rules

All findings were read in committed code on 2026-12-06.

## P1 — Phase resolution

- **Decision:** quarter turns (Z₄).
- **Rationale:** the coupler entries (1 ± iᶿ)/2 are then Gaussian rationals with denominator 2, so every amplitude is
  a Gaussian integer over 2^layer and every intensity an exact dyadic fraction; the judgement needs no tolerance.
- **Alternatives:** eighth turns (entries involve √2; exact only with a ring extension, rejected as needless
  complexity); floating-point phases (approximate truth, violates the no-tolerance decision).

## P2 — Shared or game-local optics

- **Decision:** a new shared `QuarterTurnOptics` with `GaussianInt` in `VisualCoreMath`.
- **Rationale:** exact interfering amplitudes are game-free; the owner's reuse rule asks for game-free logic in
  VisualCore. A search of `Packages/VisualCore/Sources` for Gaussian, complex and rational amplitude types found only
  `ExactPolytope`'s rationals, which hold no phases. No committed game computes amplitudes, so there is nothing to
  adopt.
- **Alternatives:** keep it inside `PhasePrismCore` (a later wave game would copy it).

## P3 — Doubled coupler and scale

- **Decision:** `couple` returns twice the unitary coupler's output; `propagate` doubles the scale each layer and
  reports numerators over 4^layer.
- **Rationale:** integer arithmetic only, no division; full and dark are `numerator == 4^layer` and `numerator == 0`.
- **Alternatives:** a rational type with normalisation (slower, more code, same result).

## P4 — Prefix order for the search

- **Decision:** variables are ordered harmonics first (packet order), then adjustable chambers by layer then lane. A
  packet is judged when its harmonic and every adjustable chamber in its light cone up to its deepest bead or trap are
  assigned.
- **Rationale:** the light cone of a packet is computable from the layer structure alone (a lane spreads by at most
  one per chamber layer), so the test is sound; it becomes exact when everything is assigned.
- **Alternatives:** judge only complete settings (no pruning; the solver of R03-G08-02 would enumerate up to
  1,000,000 settings for every level).

## P5 — Undo, redo and restart

- **Decision:** `SnapshotHistory` (lifted at R03-G06-01) holds snapshots of the setting and moves; restart pushes a
  snapshot like any step (clarification 3).
- **Alternatives:** an inverse-action log (more code, same behaviour).

## P6 — CI

- **Decision:** add `PhasePrism` to half b of the "ExperiencesRound03 host tests" matrix
  (`HarmonicHelix|PrismSymphony|RippleClockwork`).
- **Rationale:** half a carries four games including the heaviest scene suites; the split was made at R03-G07-04 for
  time.
- **Alternatives:** a third half (more runners for one small Core target).

## P7 — Judgement digest

- **Decision:** `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start setting,
  limit 4,096, the line being the setting and its judgement.
- **Rationale:** lifted at R03-G07-01 for exactly this, used by Gradient Locksmith, Color Alchemy Spires and Bessel
  Fountain.
