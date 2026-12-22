# Research: R03-G10-01 — Standing Wave Garden domain rules

All findings were read in committed code on 2026-12-22.

## G1 — Copy check: sampling a mode on an interval of variable length

- **Decision:** lift `IntervalModes` into `VisualCoreMath` (sine table, phase index, sample); no adopter today.
- **Rationale:** a search of the nine round-three cores and `Packages/VisualCore/Sources` on 2026-12-22 found no
  helper that maps a position inside an interval of any length to a sine-table index:
  - `VisualCoreMath.StandingMode` (lifted at R03-G04-01 for Harmonic Archipelago) samples a string of 8, 16 or 32
    segments only (its kernel tick k · 32,768 / M must be whole), with amplitudes in Q30 kernel terms; a bed of 2 … 94
    cells is outside its contract.
  - `DrumModes` (Bessel Fountain) tabulates radial drum modes per ring; `CyclicProfile` (Polar Waveglass) works on a
    closed ring of a fixed count.
  - `roundedQuotient` appears in Harmonic Helix's and Harmonic Archipelago's cores only for coordinate rounding.
  The sampling is game-free (a standing mode on a string of length L) and the next wave game, Sinewave Sculptor
  (R03-G11), tunes strings of variable length; keeping it in the game would make that game copy it.
- **Alternatives:** keep it in `StandingWaveGardenField` (a later copy); extend `StandingMode` to any length (its
  segment-count validation and Q30 kernel form are part of Harmonic Archipelago's pinned contract; a second path in it
  would mix two roundings in one type).

## G2 — The sine table

- **Decision:** `IntervalModes.sineTable(halfTurnSteps: 24, scale: 16)`, entry k = entry (k − 12) mod 48 of
  `CyclicProfile.cosineTable(steps: 48, scale: 16)`; pinned list in spec decision 2.
- **Rationale:** `CyclicProfile.cosineTable` is the committed, bit-identical integer trigonometry route (from
  `HarmonicKernel.sinCos`). The phase round(m · 65,536 / 48) is exact when m is a multiple of 3 and rounded half up
  otherwise (an error of at most 1/3 phase unit, under 0.001 in a scaled entry), and no entry of 16 · cos(k · 7.5°)
  lies within 0.045 of a rounding tie (nearest: 16 · cos(15°) = 15.455), far beyond that error and the CORDIC
  bound 2⁻²⁶ · 16. A quarter-turn index shift turns the cosine table into the sine table exactly.
- **Alternatives:** a 24-step table (15°; a short bed of 2 … 4 cells would map most seeds to the same index); a hand
  typed table (no derivation).

## G3 — The phase index rounding

- **Decision:** q = `GridPoint.roundedQuotient(Int64(24 · m · x), Int64(L))`, half away from zero (q ≥ 0 here, so half
  up).
- **Rationale:** the committed shared rounding; the spec's fixture and counterexamples were enumerated with it.
  Round half even would change ties such as 24 · 1 · 1 / 16 = 1.5 (bed of 16, first cell).
- **Alternatives:** round half even (no shared helper; a second rounding rule in the repository); floor (biased
  toward the left wall).

## G4 — Prefix order for the search

- **Decision:** variables are the adjustable dials in garden order (`bed0.mode`, `wall0.position`, `bed1.mode`, …;
  clarification 3). Fixed dials are always decided. A seed is judged on a prefix when its place is known (the walls up
  to the first one at or right of it are decided, or all walls are) and its bed's mode is decided; it then has its
  exact height, and a socket miss or a brushed thorn refutes the prefix. A full setting is judged exactly, and every
  failure is reported as a constraint, so `ProductSearch.run` counts only solving settings as solutions.
- **Rationale:** sound (only exact heights are judged) and early (the garden is decided left to right).
- **Alternatives:** walls first (no seed decided until every wall is); judging undecided seeds by the bed's height
  range (needs per-bed maxima over unknown lengths; little extra pruning for narrow beds).

## G5 — Pins predicted before the first build

- **Decision:** an independent Python model (outside the repository) computed the fixture's 675 settings, its unique
  solution, shortest 4, the start judgement, and all three counterexamples; the tests repeat these as independent
  evaluations, and the fingerprints, readout hash and judgement digest are pinned after two agreeing host runs.
- **Rationale:** as at R03-G09-01, a pin written before the first build is a prediction checked by the build, not a
  value copied from it.

## G6 — CI

- **Decision:** add `StandingWaveGarden` to the round-three host group `PhasePrism|PolarWaveglass` (ci.yml line 299).
- **Rationale:** the other groups carry the heavier scene and regression suites; a Core-only target is small.
- **Alternatives:** a new group (one more runner for one small target).

## G7 — Undo, redo, restart and the judgement digest

- **Decision:** `SnapshotHistory` for undo and redo (restart pushes a snapshot like any step, as in Polar Waveglass);
  `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start setting, limit 4,096, the
  line being the setting and its judgement.
- **Rationale:** both are the committed shared pieces every round-three core since R03-G06/R03-G07 uses.
