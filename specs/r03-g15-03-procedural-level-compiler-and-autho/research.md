# Research: R03-G15-03 — Interference Orchard curriculum

All facts were checked read-only at commit 1402d5494 and on the specify-time exact model of the committed R03-G15-01
rules and R03-G15-02 solver (lead scratchpad `io3/`, kept in `.autonomy/private/lead-scripts/g1503/`: `probe.py`,
`authored.py`, `cx.py`, `cx2.py`, `authored.json`). Model figures are labelled as model; the Swift figures are
recorded in §Tuning after the probe test runs.

## D1 — No shared lift

- **Decision:** no VisualCore change (spec clarify Q1).
- **Rationale:** every game-free step is committed (R03-G10-03 … R03-G14-03 lifts): repair loop, draw, competitor,
  filler with `fillOne`, acceptance, idea gate, least fingerprint, catalog envelope. A free cell's intensity is one
  call of `CyclicProfile.weightedSum` per cell, the field's own formula.
- **Alternatives:** a shared "intensity at any cell" helper (one call; the cell walk is the game's rule); a shared
  separating-cell helper (game rule).

## D2 — The generator

As spec clarification 2 and clarify Q2. Model effects (spec grounding): turnable powers 1 … 3 remove every silent
twin (`silent` 0 in all bands); thresholds drawn from the target's own free-cell intensities light at least one cell
by construction (`dark` only when no free cell is positive: 262 of 761 band-1 rejections, where one emitter on a
small grid often gives no positive cell at the drawn k and phase); the aimed repair fixes the drafts whose competitor
differs at some allowed free cell and leaves the hidden targets (most of `ambiguous`).

## D3 — The screen as the repair probe

- **Decision:** the probe of `CurriculumRepair.repaired` is `screen`: enumerate the 48^m turnable settings in the
  solver's entry order (emitter-major, power before phase, last entry fastest) and stop at the first solving setting
  other than the target. None → `settled`; one → `ambiguous(goal: target indices, solutions: [its indices])`, so
  `CurriculumDraw.competitor` returns it. Before the screen the target must solve (`targetFails`).
- **Rationale:** a three-emitter solve with its certificate enumerates 110,592 settings (122,357 nodes) and keeps a
  certificate of the same size; band-5 drafts are ambiguous in the model in every case before repair (20 of 20, up to
  6 rounds), so a solver-based probe would run the costliest step up to 7 times per candidate. The screen uses
  per-emitter intensity tables at the spots (t[e][4 · 12 entries][spot] = power · C[(k · d + 2 · phase) mod 24]) plus
  the pinned emitters' sum, so one setting costs one addition per spot and turnable emitter, with an exit at the first
  spot judged wrongly; an ambiguous draft usually stops early. Acceptance still rests on the solver (FR-R03G1503-005,
  -006); the screen is never trusted to accept. As in R03-G14-03, the screen keeps prefix sums of the pinned and outer
  turnable emitters and recomputes only from the lowest changed odometer position.
- **Alternatives:** the solver as the probe (correct, costlier for band 5); compiling in release mode (CI and the
  simulators run debug test builds).
- **Check:** the tests compare `screen == nil` with the solver's `solutionCount == 1` on every catalog level, the 3
  counterexamples and 40 generated drafts per turnable count.

## D4 — The geometry key

As spec clarify Q3: 8 images (x, y) → (±x, ±y), (±y, ±x) of every emitter and spot cell, each translated so its least
x and y are 0; emitters sorted as [pinned, power, phase, x, y], spots sorted as [x, y, growth], thresholds and wave
number; `CanonicalJSON.leastFingerprint`. Exact because intensity depends on the emitters only through Manhattan
distances, which all 8 maps and every translation keep (model: counterexample 2 keeps the solution count and the
moves).

## D5 — Band 5's recompilation

- **Decision:** as R03-G14-03: store each generated entry's `slot` and `attempt`; the resource test recompiles band 5
  one slot per parameterized case through `CurriculumBandFiller.fillOne` with the seen set of the authored levels and
  the stored generated entries of earlier slots, and requires the stored entry field by field. Bands 1 … 4 recompile
  in one case each through `compileBand`. A full band-5 `compileBand` runs in the probe test as the end-to-end proof.
- **Rationale:** the filler's slot k depends on earlier slots only through the seen set; 18 parallel cases share the
  machine's cores.
- **Alternatives:** one band-5 case (over 30 s on CI); copying the filler loop (reuse ruling).

## D6 — Authored recipes

The spec's 10 recipes, found by `g1503/authored.py` with the band's generator from the manifest seed and checked on
the model: unique, certified, the stated moves, a contrast, ideas within the band's and earlier ones. They are written
as fixed recipes (after the model's repair rounds, so the authored check runs 0 rounds); the Swift compiler's authored
check is the evidence.

## D7 — Attempts and the manifest

Attempts 2,000 per level in every band (model at most about 19 per level on average); the lead may lower or raise them
after the probe (§Tuning), never the shapes' ranges.

## D8 — Start power shift

`CurriculumDraw.start` takes every index modulo its size, so a power index shift of ±3 wraps (power 3 + 2 → 1). The
probe clamped instead. Decision: use the shared draw unchanged and measure the actual power line distance in the
distance closure (spec edge case); the drawn n is matched against that distance, so wrapping only changes which
draws are accepted, never a level's correctness. The probe's statistics are therefore close but not identical; the
Swift probe is the evidence.

## Tuning

Probe test (T-R03G1503-008/021, check `probe`, 2026-12-25, host debug build): the compiler's own candidate step per
standard shape until 20 acceptances, empty seen set, seed manifest seed ^ band constant.

| Band | Attempts | Rejections | Moves (median) | Repairs median/max | Work max | Certificate max | Seconds |
|---|---|---|---|---|---|---|---|
| first-light | 418 | ambiguous 208, dark 151, untaught 39 | 2–4 (3) | 0.5/2 | 53 | 48 | 0.06 |
| pinned-grove | 97 | ambiguous 31, crowded 20, dark 17, untaught 9 | 3–6 (4) | 0/2 | 53 | 48 | 0.04 |
| duet-grove | 285 | ambiguous 212, dark 19, untaught 34 | 5–9 (7) | 2/3 | 2,549 | 2,304 | 1.53 |
| scorch-grove | 138 | ambiguous 111, dark 7 | 7–12 (9) | 2/2 | 2,549 | 2,304 | 0.76 |
| full-orchard | 149 | ambiguous 124, dark 4, noCandidate 1 | 10–16 (12) | 4/6 | 122,357 | 110,592 | 45.36 |

- Every band fills inside its 2,000 attempts, so no shape is narrowed; the medians rise strictly (3, 4, 7, 9, 12) as
  in the model. The model drew about 19, 9, 10, 8 and 5 attempts per level; the Swift draws (another seed, power
  shifts taken modulo 4, research D8) need about 21, 5, 14, 7 and 7. `silent`, `targetFails`, `turnsMismatch` and the
  acceptance verdicts never occurred.
- Band 5 costs about 2.3 s per accepted level in the debug build (the three-emitter solve and certificate of each
  screened draft).

Stored catalog (T-R03G1503-024, check `resource-write`, 2026-12-25): `InterferenceOrchardCompiler.compile` of the
standard manifest took 46 s in the host debug build and wrote 100 entries, 73,705 bytes (under 1 MB), digest
`37459da07785b0f613aa21397c75aaab27bbf0d5382737a6bb2c788fc9e6083c` (pinned in the curriculum tests). `host-core` and
`host-core-r2`: 165 tests in 10 suites, 64 s and 70 s, the same digest; no single test case over 30 s.
