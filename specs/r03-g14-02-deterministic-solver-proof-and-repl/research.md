# Research: R03-G14-02 — Surface Sonata solver, proof and replay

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
- SurfaceSonataCore (R03-G14-01): `SurfaceSonataLevel` (`amplitudes`, `frequencies`, `phases`, `pinned`, `beads`,
  `cradleStarts`, `cradleLengths`, `budget`, `certifiedImpossible`, `turnablePatches`, `startSetting`, `settingCount`,
  `maxTurnable` 3; the initializer refuses a level with 0 or more than 3 unpinned patches, `pinned`, and one whose
  start solves, `startSolved`); `SonataSetting(frequencies:phases:)`; `SurfaceSonataMembrane.variables`, `domainSize`
  48, `setting(_:values:)` (value = 12 · (f − 1) + phase), `constraintCount` 3, `firstViolation(_:prefix:)` (nil on a
  short prefix), `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `turns` (per turnable patch f +1, f −1,
  p +1, p −1, a frequency stop left out), `turned`, `dialID(_:control:)` (`f<k>`, `p<k>`); `SurfaceSonataPuzzle`
  with `start`, `moves(in:)`, `apply`, `isSolved` (on `judge`); `SurfaceSonataPlay(level:)`, `apply(_:) ->
  Result<Outcome, ActionRejected>` (levelEnded, staleTick, unknownDial, badDirection, pinnedPatch, frequencyStop,
  budgetExhausted, nothingToUndo, nothingToRedo), `fingerprint`; `SurfaceSonataAction.turn(dial:direction:tick:)`,
  `.undo`, `.redo`, `.restart`, `.commit`.
- Model: `SpectrumGardenSolver` and `SpectrumGardenReplay` (R03-G13-02, pass 2026-12-25).

## Decisions

- **S1 No shared change.** `CheapestDialSearch.run` with sizes 4, 12 and `wraps` false, true per patch is exactly the
  search, keeper, cost rows and steps the membrane needs. *Alternatives:* a private composition — rejected (reuse
  rule); one 48-value entry per patch — rejected (a combined dial is neither ring nor line, so no shared cost row
  fits); a shared "dial pair" helper — rejected (no second game has paired dials yet).
- **S2 Mapping.** Entries are (frequency − 1, phase) per turnable patch in ascending patch order; `violated` converts a
  full prefix to the membrane's 48-value form and calls `firstViolation`; a step `(index, delta)` becomes
  `DialTurn(control: 2 · patches[index / 2] + index % 2, direction: delta)`. The work does not depend on the start.
- **S3 Board rule.** `isBoard`: one frequency 1 … 4 and one phase 0 … 11 per patch, pins at their level values.
  *Alternative:* the membrane's lenient reading (`normalized` fills short settings) — rejected (a start must be a
  setting the play can hold).
- **S4 Contrast.** `PuzzleContrast.first` over `moves(in:)` with `physicalJudge`; nil only when every turn keeps the
  target solved (`r03-g14-cx-still` from its solving start frequency 3 phase 4).
- **S5 Replay.** As R03-G13-02: the play's fingerprint chained through `PuzzleReplay.digest`; witness actions use
  `dialID`; the 20-action list of the plan reaches all nine refusal reasons of the play.
- **S6 Errors.** Budget first (`r3-g14.solver`), then the board; a budget refusal of the search throws `.budget`,
  other search refusals and a nil shape map to `undecided(work: 0)`.
- **S7 Fixtures and predictions.** The independent Python model (`.autonomy/private/lead-scripts/g1402/model.py`,
  copied from the scratchpad) reproduces 92 R03-G14-01 pins and predicts every verdict, turn list, solution count,
  work and certificate size of the spec's tables, the three counterexamples, the keeper levels, `r03-g14-cx-still`
  and 20 seeded `r03-g14-sf-*` fixtures (`sf.py`, seed 1402; table below). The tests pin these values; any
  difference is investigated, never re-pinned blindly.
- **S8 Test time.** `r03-g14-trio` (110,592 settings, 122,357 nodes) is solved once per suite and its brute force is
  not repeated (its 2,585 solutions are R03-G14-01's model fact); everything else is at most 2,304 settings.

### Seeded small fixtures (model, seed 1402)

Each row: amplitudes, frequencies, phases; pinned; beads; cradles (start, length); budget → verdict, moves, solutions,
work, certificate entries. Eight are unsolvable, eight have several solutions, four are unique, and two witnesses
(`sf-11`, `sf-20`) exceed their budgets.

| Id | Level | Result |
|---|---|---|
| `r03-g14-sf-01` | [1] [3] [7]; none; 1, 11, 18; (8, 6), (7, 1), (18, 1); 9 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-02` | [4, 1, 1] [4, 4, 2] [6, 8, 3]; 0, 2; 18; (2, 3); 6 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-03` | [3, 4] [2, 3] [11, 9]; 1; 12, 14; (0, 1), (11, 5); 6 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-04` | [4, 4] [4, 4] [8, 6]; none; 1, 22; (4, 2), (13, 1); 13 | unsolvable, 0, 2,549, 2,304 |
| `r03-g14-sf-05` | [2, 2] [1, 1] [6, 8]; 0; 15, 7; (22, 6), (13, 1); 13 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-06` | [4] [2] [0]; none; 21, 2, 22; (20, 2), (5, 3), (10, 6); 20 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-07` | [1, 4] [2, 4] [11, 1]; none; 20, 9; (10, 3), (9, 6); 13 | solved 5, 8, 2,549, 2,304 |
| `r03-g14-sf-08` | [1] [2] [4]; none; 1, 10, 4; (15, 6), (22, 1), (15, 4); 14 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-09` | [2, 2, 3] [2, 4, 3] [8, 0, 1]; 1; 14, 20; (15, 4), (22, 6); 11 | solved 3, 469, 2,549, 2,304 |
| `r03-g14-sf-10` | [2, 4] [1, 3] [1, 9]; 0; 13; (19, 4); 20 | solved 4, 1, 53, 48 |
| `r03-g14-sf-11` | [4, 3] [1, 2] [9, 9]; none; 13; (2, 3); 6 | solved 7 (over budget), 20, 2,549, 2,304 |
| `r03-g14-sf-12` | [2] [3] [6]; none; 13, 2; (5, 3), (5, 1); 18 | unsolvable, 0, 53, 48 |
| `r03-g14-sf-13` | [3, 2] [1, 2] [4, 1]; none; 23; (16, 1); 16 | solved 4, 18, 2,549, 2,304 |
| `r03-g14-sf-14` | [1] [1] [1]; none; 6, 10; (22, 5), (12, 5); 6 | solved 4, 2, 53, 48 |
| `r03-g14-sf-15` | [3] [1] [1]; none; 13; (4, 4); 20 | solved 2, 2, 53, 48 |
| `r03-g14-sf-16` | [4] [1] [4]; none; 2; (23, 3); 20 | solved 2, 13, 53, 48 |
| `r03-g14-sf-17` | [2, 2] [4, 3] [7, 3]; none; 12; (2, 2); 13 | solved 5, 11, 2,549, 2,304 |
| `r03-g14-sf-18` | [2] [1] [9]; none; 17; (6, 2); 17 | solved 6, 1, 53, 48 |
| `r03-g14-sf-19` | [1, 1] [1, 3] [11, 3]; 0; 21; (8, 3); 14 | solved 2, 1, 53, 48 |
| `r03-g14-sf-20` | [1] [4] [11]; none; 18; (0, 1); 7 | solved 8 (over budget), 1, 53, 48 |

## Tuning

Implement round 1 (2026-12-25): `SurfaceSonataCoreTests` 109 tests in 7 suites pass in about 2.6 s on the host
(`host-core-r3`); the `trio` solve with its 110,592-entry certificate takes about 2.5 s of that. Every model value held
on the first run (work 53 / 2,549 / 122,357). The replay digest of the 20-action list on `r03-g14-fx-small` is
`88d1dc0e1acbe697730d1b6e5160e57e6960a4c239b08ba319d379d24da8aaf6`, printed identically by `host-core` and
`host-core-r2` and pinned before `host-core-r3`.
