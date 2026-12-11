# Research: R03-G09-01 — Polar Waveglass domain rules

All findings were read in committed code on 2026-12-11.

## W1 — Angle resolution and the cosine table

- **Decision:** 24 spokes (15° steps) and a 24-entry table of round-half-even(16 · cos(m · 15°)), derived from
  `HarmonicKernel.sinCos(phase:)` at phase round(m · 65,536 / 24) and pinned by the tests.
- **Rationale:** `HarmonicKernel` (R03-F03) is the committed source of bit-identical integer trigonometry on every
  runtime (Q30 CORDIC, error ≤ 16 Q30 units); the rounded values sit far from rounding ties except at 60° and 120°,
  where 16 · cos is exactly ±8 and the CORDIC error (≤ 2⁻²⁶) cannot cross a half. For other steps and scales exact
  ties occur (scale 1 at 60°: 0.5); there the CORDIC error decides the side, so the shared table is specified as
  round-half-even of the Q30 product and its tests bound general entries instead of matching `Double` at ties
  (analyze A2). Scale 16 keeps radii small and
  readable.
- **Alternatives:** the platform's `cos` (bits may differ between runtimes); a hand-typed table without a derivation
  (no provenance); 48 or 72 spokes (more flat tops, larger search space, no gameplay gain).

## W2 — Shared or game-local profile geometry

- **Decision:** a new shared `CyclicProfile` in `VisualCoreMath` with the table, crest, sweep and range-meet helpers.
- **Rationale:** strict crests on a closed sampled profile and swept intervals between samples are game-free; Standing
  Wave Garden and Sinewave Sculptor (round three) and any polar or periodic game can reuse them. A search of
  `Packages/VisualCore/Sources` for crest, local-maximum and peak helpers found only `DrumModes.peak` (the peak ring of
  one drum mode) and audio level peaks; nothing to adopt.
- **Alternatives:** keep them inside `PolarWaveglassCore` (a later wave game would copy them).

## W3 — Twist form

- **Decision:** the term is C[(petals · j − twist) mod 24] (clarification 1).
- **Rationale:** checked by enumeration on 2026-12-11: for every petals 1 … 6 and amplitude 1 … 4 the 24 twists give
  24 distinct rims; the rotation form gives only 12, 8, 6 and 4 distinct rims for 2, 3, 4 and 6 petals.
- **Alternatives:** the rotation form (non-unique solutions by construction).

## W4 — Prefix order for the search

- **Decision:** variables are the adjustable dials in control order (lens by lens; petals, amplitude, twist). A lens
  counts as decided when all its adjustable dials are assigned; undecided lenses are bounded by ± 16 · their largest
  allowed amplitude at every spoke; a gate is refuted when its radius interval misses its window. A full setting is
  judged exactly, and every failure (missed gate, crest outside a window, stray crest, crossed shard) is reported as
  a constraint, so `ProductSearch.run` counts only solving settings as solutions (analyze A1).
- **Rationale:** sound for any partial assignment and exact for a complete one; it prunes most settings of levels
  whose windows are narrow.
- **Alternatives:** judge only complete settings (no pruning; the solver of R03-G09-02 would enumerate up to
  1,000,000 settings for every level); crest-based pruning on partial rims (unsound: an undecided lens can
  move a crest).

## W5 — Undo, redo and restart

- **Decision:** `SnapshotHistory` (lifted at R03-G06-01) holds snapshots of the setting and moves; restart pushes a
  snapshot like any step, as in Phase Prism.
- **Alternatives:** an inverse-action log (more code, same behaviour).

## W6 — CI

- **Decision:** add `PolarWaveglass` to half b of the "ExperiencesRound03 host tests" matrix (ci.yml line 292,
  `HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism`).
- **Rationale:** half a carries Bessel Fountain and Gradient Locksmith, the heaviest scene suites; half b took Phase
  Prism at R03-G08-01 for the same reason.
- **Alternatives:** a third half (more runners for one small Core target).

## W7 — Judgement digest

- **Decision:** `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start setting,
  limit 4,096, the line being the setting and its judgement.
- **Rationale:** lifted at R03-G07-01 for exactly this; used by Gradient Locksmith, Color Alchemy Spires, Bessel
  Fountain and Phase Prism.
