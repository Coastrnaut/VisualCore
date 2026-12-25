# Research: R03-G15-02 — Interference Orchard solver, proof and replay

## 0. Read-only audit (2026-12-25)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)
  throws(ProductSearchError) -> CheapestDialOutcome?` and `CheapestDialOutcome` (`search`, `best`, `bestCost`,
  `bestChanged`, `steps`), R03-G11-02; `ProductSearch.run` (refuses a size below 1, more than `maxVariables` = 64
  variables, a budget below 1 and a negative keep limit); `ProductRefutation` (`domainSizes`, `entries` of
  `RefutationEntry.deadEnd(prefix:constraint:)` and `.solution(_:)`); `RefutationChecker.verify(_:violates:solves:)
  throws(RefutationError) -> Int` (`RefutationError.size`, `gap`, `overlap`, `incomplete`, `notViolated`,
  `notSolved`); `PuzzleContrast.first(_:from:reason:)`, which skips a move whose `apply` is nil;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `DialTurn(control:direction:)` (failable: direction ±1), `RingTurns` (`costRows` and `steps` with a
  `wraps` list: a line is the direct distance, a ring the shorter way, +1 on a tie).
- InterferenceOrchardCore (R03-G15-01): `InterferenceOrchardLevel` (`emitterCells`, `powers`, `phases`, `pinned`,
  `spotCells`, `growth`, `waveNumber`, `lightThreshold`, `scorchCap`, `budget`, `certifiedImpossible`,
  `turnableEmitters`, `startSetting`, `settingCount`, `maxTurnable` 3, `powerRange` 0 … 3, `phaseSteps` 12; the
  initializer refuses a level with 0 or more than 3 unpinned emitters, `pinned`, and one whose start solves,
  `startSolved`); `OrchardSetting(powers:phases:)`; `InterferenceOrchardField.variables`, `domainSize` 48,
  `setting(_:values:)` (value = 12 · power + phase), `constraintCount` 3, `firstViolation(_:prefix:)` (nil on a short
  prefix), `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `turns` (per turnable emitter a +1, a −1, p +1,
  p −1, a power stop left out), `turned`, `dialID(_:control:)` (`a<k>`, `p<k>`); `InterferenceOrchardPuzzle` with
  `start`, `moves(in:)`, `apply`, `isSolved` (on `judge`); `InterferenceOrchardPlay(level:)`, `apply(_:) ->
  Result<Outcome, ActionRejected>` (levelEnded, staleTick, unknownDial, badDirection, pinnedEmitter, powerStop,
  budgetExhausted, nothingToUndo, nothingToRedo), `fingerprint`; `InterferenceOrchardAction.turn(dial:direction:
  tick:)`, `.undo`, `.redo`, `.restart`, `.commit`.
- Model: `SurfaceSonataSolver` and `SurfaceSonataReplay` (R03-G14-02, pass 2026-12-25), the same line-and-ring shape.

## Decisions

- **S1 No shared change.** `CheapestDialSearch.run` with sizes 4, 12 and `wraps` false, true per emitter is exactly
  the search, keeper, cost rows and steps the field needs. *Alternatives:* a private composition — rejected (reuse
  rule); one 48-value entry per emitter — rejected (a combined dial is neither ring nor line); lifting the Surface
  Sonata adapter into VisualCore — rejected for now (the adapters differ in their level, setting and judgement types
  and in the line offset; the remaining shared body is already `CheapestDialSearch.run`; reconsidered if a third game
  repeats the dial pair).
- **S2 Mapping.** Entries are (power, phase) per turnable emitter in ascending emitter order; `violated` converts a
  full prefix to the field's 48-value form and calls `firstViolation`; a step `(index, delta)` becomes
  `DialTurn(control: 2 · emitters[index / 2] + index % 2, direction: delta)`. The work does not depend on the start.
- **S3 Board rule.** `isBoard`: one power 0 … 3 and one phase 0 … 11 per emitter, pins at their level values.
  *Alternative:* the field's lenient reading (`normalized` fills short settings) — rejected (a start must be a setting
  the play can hold).
- **S4 Contrast.** `PuzzleContrast.first` over `moves(in:)` with `physicalJudge`; nil only when every turn keeps the
  target solved (`r03-g15-cx-still` from its solving start power 2 phase 11).
- **S5 Replay.** As R03-G14-02: the play's fingerprint chained through `PuzzleReplay.digest`; witness actions use
  `dialID`; the 20-action list of the plan reaches all nine refusal reasons of the play.
- **S6 Errors.** Budget first (`r3-g15.solver`), then the board; a budget refusal of the search throws `.budget`,
  other search refusals and a nil shape map to `undecided(work: 0)`.
- **S7 Fixtures and predictions.** The independent Python model (`.autonomy/private/lead-scripts/g1502/model.py`,
  copied from the scratchpad) reproduces R03-G15-01's pins for the ten fixtures (start intensities, judgements, turn
  counts, solution counts, `fxSolution`, `fxWitness`) and predicts every verdict, turn list, solution count, work and
  certificate size of the spec's tables, the three counterexamples, the keeper levels, `r03-g15-cx-still` and 20
  seeded `r03-g15-sf-*` fixtures (`sf.py`, seed 1502; table below). The tests pin these values; any difference is
  investigated, never re-pinned blindly.
- **S8 Test time.** `r03-g15-grove` (110,592 settings, 122,357 nodes) is solved once per suite and its brute force is
  not repeated (its 980 solutions are R03-G15-01's model fact); everything else is at most 2,304 settings.
- **S9 Off emitters.** The solution count counts settings (spec clarification 6). A turnable emitter can solve at
  power 0 only when another emitter (pinned or turnable) lights the growth spots, as in `r03-g15-cx-off`; each such
  solution then counts all 12 phases of the off emitter. The model's counts, seeded table included, count settings.

### Seeded small fixtures (model, seed 1502)

Each row: grid; emitter cells (e), powers (a), phases (p); pinned; spot cells (s) and growth flags (g, 1 growth);
wave number (k), light threshold (t), scorch cap (s); budget (b) → verdict and moves, solutions, work, certificate
entries. Seven are unsolvable, eight have several solutions and five are unique; every witness fits its budget.

| Id | Level | Result |
|---|---|---|
| `r03-g15-sf-01` | 2x5; e [[0, 2], [1, 2], [0, 1]] a [3, 3, 0] p [9, 1, 1]; pin [0]; s [[0, 3], [1, 3], [0, 0], [1, 4]] g [1, 0, 1, 1]; k6 t11 s36; b15 | solved 6, 3, 2549, 2304 |
| `r03-g15-sf-02` | 4x3; e [[2, 0]] a [1] p [2]; pin none; s [[1, 0], [3, 0]] g [1, 1]; k5 t17 s22; b20 | solved 4, 2, 53, 48 |
| `r03-g15-sf-03` | 2x4; e [[1, 3], [0, 3]] a [1, 3] p [8, 0]; pin none; s [[0, 1]] g [1]; k5 t28 s53; b20 | solved 4, 356, 2549, 2304 |
| `r03-g15-sf-04` | 3x2; e [[2, 1], [0, 1], [1, 0]] a [1, 3, 0] p [1, 8, 1]; pin [2]; s [[0, 0], [1, 1]] g [1, 0]; k1 t7 s56; b18 | solved 4, 112, 2549, 2304 |
| `r03-g15-sf-05` | 4x4; e [[1, 1]] a [0] p [11]; pin none; s [[1, 2]] g [1]; k3 t33 s52; b12 | solved 3, 4, 53, 48 |
| `r03-g15-sf-06` | 1x2; e [[0, 1]] a [0] p [6]; pin none; s [[0, 0]] g [1]; k5 t1 s8; b13 | solved 2, 4, 53, 48 |
| `r03-g15-sf-07` | 1x3; e [[0, 0]] a [1] p [6]; pin none; s [[0, 2], [0, 1]] g [0, 1]; k1 t37 s51; b20 | unsolvable, 0, 53, 48 |
| `r03-g15-sf-08` | 4x4; e [[2, 0], [2, 2]] a [3, 0] p [6, 3]; pin [0]; s [[2, 1], [3, 1], [0, 0], [0, 1]] g [1, 0, 0, 0]; k4 t21 s58; b11 | unsolvable, 0, 53, 48 |
| `r03-g15-sf-09` | 1x2; e [[0, 0]] a [0] p [5]; pin none; s [[0, 1]] g [1]; k6 t38 s42; b10 | solved 6, 2, 53, 48 |
| `r03-g15-sf-10` | 4x2; e [[0, 0]] a [3] p [6]; pin none; s [[0, 1], [1, 1], [3, 0], [2, 1]] g [0, 1, 1, 0]; k2 t20 s55; b6 | unsolvable, 0, 53, 48 |
| `r03-g15-sf-11` | 4x2; e [[0, 0], [2, 1], [3, 0]] a [3, 3, 1] p [2, 6, 0]; pin [1, 2]; s [[3, 1], [1, 0], [1, 1]] g [1, 1, 0]; k2 t7 s26; b12 | solved 5, 1, 53, 48 |
| `r03-g15-sf-12` | 5x5; e [[1, 1], [0, 4]] a [3, 1] p [11, 4]; pin [0]; s [[1, 3], [0, 0]] g [1, 1]; k4 t28 s38; b6 | unsolvable, 0, 53, 48 |
| `r03-g15-sf-13` | 2x5; e [[1, 0], [1, 2]] a [3, 2] p [11, 2]; pin none; s [[0, 3], [1, 4], [0, 1], [0, 4]] g [0, 1, 1, 0]; k4 t40 s57; b4 | unsolvable, 0, 2549, 2304 |
| `r03-g15-sf-14` | 2x4; e [[1, 3], [1, 0], [1, 2]] a [2, 3, 3] p [5, 1, 8]; pin [0, 1]; s [[0, 3], [0, 2], [0, 0]] g [0, 1, 1]; k3 t7 s39; b13 | unsolvable, 0, 53, 48 |
| `r03-g15-sf-15` | 1x2; e [[0, 1]] a [0] p [5]; pin none; s [[0, 0]] g [1]; k2 t19 s45; b19 | solved 7, 7, 53, 48 |
| `r03-g15-sf-16` | 2x5; e [[1, 2], [0, 0]] a [3, 1] p [4, 11]; pin [1]; s [[0, 1], [0, 4], [1, 4], [1, 0]] g [1, 1, 1, 0]; k6 t19 s35; b18 | unsolvable, 0, 53, 48 |
| `r03-g15-sf-17` | 4x5; e [[3, 4], [3, 1]] a [3, 0] p [10, 9]; pin [0]; s [[2, 2], [0, 3]] g [1, 1]; k6 t4 s43; b19 | solved 6, 1, 53, 48 |
| `r03-g15-sf-18` | 3x2; e [[0, 1]] a [0] p [11]; pin none; s [[2, 1], [0, 0]] g [0, 1]; k3 t40 s59; b14 | solved 3, 1, 53, 48 |
| `r03-g15-sf-19` | 2x3; e [[0, 0]] a [0] p [3]; pin none; s [[0, 2], [1, 2], [1, 1]] g [1, 0, 1]; k5 t31 s41; b6 | solved 6, 1, 53, 48 |
| `r03-g15-sf-20` | 3x4; e [[0, 1], [2, 2]] a [1, 1] p [4, 8]; pin [0]; s [[0, 3], [1, 3]] g [1, 1]; k6 t27 s39; b17 | solved 5, 1, 53, 48 |

## Tuning

Implement round 1 (2026-12-25):

- `InterferenceOrchardCoreTests` grows from 70 to 115 tests in 7 suites (24 solver tests, 21 replay tests) and runs in
  about 2.9 s on the host (`host-core-r3`) and 3.7 s on each simulator (`core-27`, `core-26`); `grove` (110,592
  settings, 122,357 nodes, 980 solutions) is solved once per process.
- Every model value matched on the first host run (`host-core`: only the RECORD pin open): the work counts 53, 2,549
  and 122,357 and the certificate sizes 48, 2,304 and 110,592 (analyze U1 confirmed), every target, turn list,
  contrast and dead-end split of the 10 fixed levels, the six model levels and the 20 seeded levels.
- The replay digest of the 20-action script on `r03-g15-fx-small` is
  `61bae5a5eb6a226ccd2c63bedda1af9a9c54c5886c79621d337f0b855aa06583`, printed identically by `host-core` and
  `host-core-r2` and pinned; both simulators reproduce it.
