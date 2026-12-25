# Research: R03-G13-03 — Spectrum Garden curriculum

All facts were checked read-only at commit c3473c02b and on the specify-time exact model of the committed R03-G13-01
rules and R03-G13-02 solver (lead scratchpad `g1303/`: `model.py`, `model_gen.py`, `report.md`, `probe.md`). Model
figures are labelled as model; the Swift figures are recorded in §Tuning after the probe test runs.

## D1 — The two lifted steps

- **Decision:** `ModularRank` (`rank(_:modulo:)`, `columnsIndependent(_:modulo:)`) in
  `VisualCoreMath/ModularRank.swift`; `CellGrid.transposed` and `CellGrid.transposedImage(of:under:)` in
  `VisualCoreMath/CellGrid+Transpose.swift` (the spec's provisional name `GridSymmetry+Transpose.swift` is replaced:
  the API extends `CellGrid`).
- **Rationale:** the twin test is a column-independence question over Z₁₂ that every round-three "spectral constraint
  grid" game (Prism Symphony, Color Alchemy Spires, Gradient Locksmith) will ask; by the Chinese remainder theorem it
  reduces to ranks over GF(2) and GF(3). `GridSymmetry.image(of:under:)` returns nil for a row–column swap on a
  rectangle, and changing it would alter a committed contract; a separate transposed image keeps it.
- **Alternatives:** a private rank routine (rejected, reuse ruling); a `firstTwin` walk (correct but 248,832 vectors
  per 5-lamp draft; kept as a test oracle); widening `image(of:under:)` (rejected).

## D2 — The generator (the model's changes C1 … C9)

| # | Change | Reason (model) |
|---|---|---|
| C1 | Adjacent placement: lamps drawn, each lamp without a flower neighbour gets one from its free neighbours, the rest drawn next to any lamp; `isolated` otherwise | free placement: `isolated` 925 of 1,117 (band 1) … 2,985 of 3,000 (band 5) |
| C2 | Spine pattern: flowers kept while they raise the GF(2) or GF(3) rank of the marked rows, until both equal m; padded up to k | random pattern: `ambiguous` 45 … 1,331 per band, never repaired |
| C3 | Repair kept as the shared `CurriculumRepair` call (≤ 8 rounds, aimed stray) | fires 0 times in 500 generated levels; only torsion kernels need it (authored level 9) |
| C4 | Pins only while every flower keeps a turnable neighbour; `inert` otherwise | inert flowers make the key incomplete (59 of 59 judge-identical changes) |
| C5 | Idea gate (`untaught`) | generated levels must not use an idea before its band |
| C6 | Band 1: no pins, 2 flowers, 2 marked; band 2: no pins, transfers 0 | needed by the idea gate; band 1 rate 15.5 % → 33.8 % |
| C7 | Flower gauge: one pane + c with bloom + c | all-panes + c broke 25 of 27 degree-2 trials |
| C8 | Key includes the 4 transposing maps on rectangles | exact 41 of 41; band 5 draws 5 × 6 |
| C9 | Start: n drawn, `CurriculumDraw.start` with half width 6, 64 tries, moves n … n | `noCandidate` ≤ 7 per 100 acceptances |

Order of one attempt: size, m, p, F → placement → pins → transfers (0 in bands 1, 2) → target hues → inert check →
twin test → k and spine → blooms (marked = target mix, unmarked drawn from the 11 other hues) → repair → n and start →
level → solve and accept → idea gate → duplicate.

## D3 — The repair probe

- **Decision:** the probe stores the first one-turn neighbour of the target that does not solve (turnable lamps in
  order, +1 before −1) as the level's start and calls `SpectrumGardenSolver.solve(level, start: target)`; the
  `trivial` witness carries `solutionCount` and `certificate`. Count 1 → `settled`; more → `ambiguous(goal: target
  hues of the turnable lamps, solutions: the certificate's solution entries)`; no certificate → `uncertified`. A target
  whose every one-turn neighbour solves has at least 2 solutions and is `ambiguous`.
- **Repair:** the first unmarked flower, in flower order, not yet aimed, whose competitor mix differs from its target
  mix gets bloom := the competitor mix; nil when none (the shared loop then rejects as `ambiguous`).
- **Rationale:** the level type refuses a solving start, and the solver's count and certificate do not depend on the
  start.

## D4 — The geometry key

- **Decision:** key text {rows, columns, lamps, flowers, pinned, pattern, excess}; excess per flower = bloom − Σ
  incoming transfers − Σ target hues of its lamps (mod 12). Images: each symmetry of `grid.symmetries` and, on a
  rectangle, the 4 transposing maps into `grid.transposed`; beds mapped and sorted, excess re-listed in the mapped
  flower order; each with excess and −excess. `CanonicalJSON.leastFingerprint` over at most 16 texts.
- **Rationale:** spec clarify Q3; exact under every board map, both gauges and negation (model: 60 of 60), and two
  starts of one garden share it.

## D5 — Seeds

- **Decision:** manifest seed 0x00000d20d4eac3c6 (archive row 001, `0d20d4eac3c6`); level and attempt seeds through
  `CurriculumBandFiller`. The ASCII alternative "SPECGRDN" (0x535045434752444e, the Standing Wave Garden convention) is
  recorded but not used.

## D6 — Authored recipes and counterexamples

The 10 authored recipes and the three counterexamples are taken from `g1303/report.md` §7 and §8 with their model
results (turns, work, certificate size, witness turns and contrast). The model's `GardenRecipe` start hues are the
level's `lampHues`; the hidden target lists every lamp (pinned lamps at their start hue).

## Tuning

To be filled from the Swift probe test (`SpectrumGardenProbeTests`): attempts per band, rejection counts, move
medians, solver work and certificate sizes, compile time per band, resource bytes.
