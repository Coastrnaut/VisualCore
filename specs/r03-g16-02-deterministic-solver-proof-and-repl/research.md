# Research: R03-G16-02 — Color Vaults solver, proof and replay

## 0. Read-only audit (2026-12-25)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)
  throws(ProductSearchError) -> CheapestDialOutcome?` and `CheapestDialOutcome` (`search`, `best`, `bestCost`,
  `bestChanged`, `steps`), R03-G11-02; `ProductSearch.run` (refuses a size below 1, more than `maxVariables` = 64
  variables, a budget below 1 and a negative keep limit; calls `violated` on every node, the root included, and does
  not descend below a dead end or a full prefix); `ProductRefutation` (`domainSizes`, `entries` of
  `RefutationEntry.deadEnd(prefix:constraint:)` and `.solution(_:)`); `RefutationChecker.verify(_:violates:solves:)
  throws(RefutationError) -> Int` (`RefutationError.size`, `gap`, `overlap`, `incomplete`, `notViolated`,
  `notSolved`); `PuzzleContrast.first(_:from:reason:)`, which skips a move whose `apply` is nil;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `DialTurn(control:direction:)` (failable: direction ±1), `RingTurns` (`costRows` and `steps` with a
  `wraps` list: a ring the shorter way, +1 on a tie at distance 6).
- ColorVaultsCore (R03-G16-01, pass 2026-12-23): `ColorVaultsLevel` (`parents`, `source`, `shifts`, `filterStarts`,
  `filterWidths`, `pinned`, `targets`, `budget`, `certifiedImpossible`, `turnableGates`, `startSetting`,
  `settingCount`; `maxTurnable` 4, `maxBudget` 60, `darkTarget` 12, `noTarget` −1; the initializer refuses a solving
  start, `startSolved`); `VaultSetting(shifts:)`; `ColorVaultsField.variables`, `domainSize` 12,
  `setting(_:values:)`, `constraintCount` 3, `firstViolation(_:prefix:)` and `violates(_:prefix:constraint:)` (prefix
  sound: only chambers whose every turnable gate on the path to chamber 0 is fixed are judged), `hues`, `lit`,
  `judge`, `physicalJudge`, `turns` (per turnable gate +1 then −1), `turned`, `gateID(_:control:)` (`g<k>`);
  `ColorVaultsPuzzle` with `start`, `moves(in:)`, `apply`, `isSolved` (on `judge`); `ColorVaultsPlay(level:)`,
  `apply(_:) -> Result<Outcome, ActionRejected>` (levelEnded, staleTick, unknownGate, badDirection, pinnedGate,
  budgetExhausted, nothingToUndo, nothingToRedo), `fingerprint`; `ColorVaultsAction.turn(gate:direction:tick:)`,
  `.undo`, `.redo`, `.restart`, `.commit`.
- Models: `SpectrumGardenSolver` (R03-G13-02, rings with prefix pruning) and `InterferenceOrchardSolver` /
  `InterferenceOrchardReplay` (R03-G15-02, the newest file layout).

## Decisions

- **S1 No shared change.** `CheapestDialSearch.run` with size 12 and `wraps` true per turnable gate is exactly the
  search, keeper, cost rows and steps the field needs. *Alternatives:* a private composition — rejected (reuse rule);
  a propagation step of its own — rejected (the field's decided-chamber rule is the propagation: a prefix fails as soon
  as a decided chamber is astray, leaks or clashes); lifting a ring adapter into VisualCore — rejected (each adapter is
  a few lines over the shared step and differs in its level, setting and judgement types).
- **S2 Mapping.** One entry per turnable gate in `variables` order (ascending chamber index); the entry value is the
  shift (0 … 11), so the prefix goes to `firstViolation` unchanged; a step `(index, delta)` becomes `DialTurn(control:
  gates[index], direction: delta)`. Unlike R03-G15-02 the work depends on the level's pruning, not only on the gate
  count (`fx-small` 37 nodes of 1 + 12 + 144 + 1,728 possible).
- **S3 Board rule.** `isBoard`: one shift 0 … 11 per chamber, 0 for the outer vault, pins at their level shifts.
  *Alternative:* the field's lenient reading (`normalized` fills short settings) — rejected (a start must be a setting
  the play can hold).
- **S4 Contrast.** `PuzzleContrast.first` over `moves(in:)` with `physicalJudge`; nil only when every turn keeps the
  target solved (`r03-g16-cx-still` from its solving start shift 2: shifts 1, 2 and 3 all absorb chamber 1's light).
- **S5 Replay.** As R03-G15-02: the play's fingerprint chained through `PuzzleReplay.digest`; witness actions use
  `gateID`; the 21-action list of the plan reaches all eight refusal reasons of the play.
- **S6 Errors.** Budget first (`r3-g16.solver`), then the board; a budget refusal of the search throws `.budget`,
  other search refusals and a nil shape map to `undecided(work: 0)`.
- **S7 Fixtures and predictions.** The independent Python model (`.autonomy/private/lead-scripts/g1602/model.py`,
  copied from the scratchpad) reproduces R03-G16-01's pins for the ten fixtures (start hues, lit flags, judgements,
  turn counts, solution counts, `fxSolution`, `fxWitness`) and predicts every verdict, turn list, solution count, work
  and certificate size of the spec's tables, the three counterexamples and 20 seeded `r03-g16-sf-*` fixtures
  (`sf2.py`, seed 1602; table below). Three of every four seeded levels take their targets from a hidden setting, so
  they are solvable; every fourth draws random targets. The tests pin these values; any difference is investigated,
  never re-pinned blindly.
- **S8 Test time.** Every level is at most 20,736 settings (`quad`); the brute force over every setting runs once per
  level and the whole suite stays small.
- **S9 Solution counts.** The count is in settings of the turnable gates. Where a gate's chamber is dark or has no
  target, several shifts may solve (`twin`: 9, `cx-still`: 6); `isUnique` is solutionCount = 1. R03-G16-03 decides
  what the player sees as unique.

### Seeded small fixtures (model, seed 1602)

Each row: parents; source; shifts; filters [start, width] per chamber; pinned gates; targets (−1 none, 12 dark);
budget (b) → verdict and moves, solutions, work, certificate entries. Four are unsolvable, six have several solutions
and ten are unique; every witness fits its budget.

| Id | Level | Result |
|---|---|---|
| `r03-g16-sf-01` | parents [-1, 0]; source 4; shifts [0, 2]; filters [[0, 0], [0, 0]]; pin none; targets [-1, 0]; b9 | solved 6, 1, 13, 12 |
| `r03-g16-sf-02` | parents [-1, 0]; source 9; shifts [0, 2]; filters [[0, 0], [0, 0]]; pin none; targets [-1, 6]; b11 | solved 5, 1, 13, 12 |
| `r03-g16-sf-03` | parents [-1, 0, 1, 2]; source 11; shifts [0, 7, 7, 6]; filters [[0, 0], [1, 6], [0, 0], [5, 6]]; pin none; targets [-1, -1, -1, 3]; b6 | solved 6, 50, 1669, 1530 |
| `r03-g16-sf-04` | parents [-1, 0, 1, 1, 2, 3]; source 4; shifts [0, 7, 9, 0, 10, 5]; filters [[0, 0], [0, 0], [7, 4], [6, 6], [0, 0], [3, 2]]; pin [1, 2, 5]; targets [-1, 10, 7, -1, 0, 12]; b17 | unsolvable, 0, 1, 1 |
| `r03-g16-sf-05` | parents [-1, 0]; source 10; shifts [0, 0]; filters [[0, 0], [0, 0]]; pin none; targets [-1, 8]; b3 | solved 2, 1, 13, 12 |
| `r03-g16-sf-06` | parents [-1, 0]; source 9; shifts [0, 11]; filters [[0, 0], [0, 0]]; pin none; targets [-1, 0]; b5 | solved 4, 1, 13, 12 |
| `r03-g16-sf-07` | parents [-1, 0, 1, 1, 1]; source 11; shifts [0, 9, 3, 10, 7]; filters [[0, 0], [2, 2], [7, 3], [0, 0], [0, 0]]; pin [2, 3, 4]; targets [-1, -1, -1, 5, 2]; b3 | solved 1, 1, 13, 12 |
| `r03-g16-sf-08` | parents [-1, 0, 1]; source 7; shifts [0, 4, 2]; filters [[0, 0], [0, 0], [0, 0]]; pin [2]; targets [-1, 8, 8]; b14 | unsolvable, 0, 13, 12 |
| `r03-g16-sf-09` | parents [-1, 0]; source 7; shifts [0, 0]; filters [[0, 0], [0, 0]]; pin none; targets [-1, 3]; b10 | solved 4, 1, 13, 12 |
| `r03-g16-sf-10` | parents [-1, 0]; source 10; shifts [0, 4]; filters [[0, 0], [9, 1]]; pin none; targets [-1, 11]; b3 | solved 3, 1, 13, 12 |
| `r03-g16-sf-11` | parents [-1, 0]; source 8; shifts [0, 9]; filters [[0, 0], [8, 6]]; pin none; targets [-1, 12]; b4 | solved 3, 6, 13, 12 |
| `r03-g16-sf-12` | parents [-1, 0, 1, 0, 0, 1]; source 1; shifts [0, 8, 2, 0, 8, 3]; filters [[0, 0], [1, 5], [10, 4], [9, 5], [3, 5], [0, 0]]; pin [4, 5]; targets [-1, 11, 6, 2, 2, 12]; b12 | unsolvable, 0, 1, 1 |
| `r03-g16-sf-13` | parents [-1, 0, 1]; source 5; shifts [0, 0, 8]; filters [[0, 0], [0, 0], [0, 0]]; pin [2]; targets [-1, 2, 10]; b3 | solved 3, 1, 13, 12 |
| `r03-g16-sf-14` | parents [-1, 0, 0]; source 1; shifts [0, 6, 1]; filters [[0, 0], [11, 1], [9, 5]]; pin none; targets [-1, 0, 12]; b10 | solved 6, 5, 25, 23 |
| `r03-g16-sf-15` | parents [-1, 0, 0, 2, 2, 3]; source 9; shifts [0, 9, 7, 7, 1, 5]; filters [[0, 0], [0, 0], [0, 0], [0, 0], [0, 0], [6, 1]]; pin [2, 4]; targets [-1, 2, 4, -1, 5, 11]; b14 | solved 9, 9, 145, 133 |
| `r03-g16-sf-16` | parents [-1, 0]; source 4; shifts [0, 9]; filters [[0, 0], [7, 4]]; pin none; targets [-1, 0]; b1 | solved 1, 1, 13, 12 |
| `r03-g16-sf-17` | parents [-1, 0, 0]; source 1; shifts [0, 11, 0]; filters [[0, 0], [8, 4], [0, 0]]; pin none; targets [-1, 12, -1]; b8 | solved 2, 44, 61, 56 |
| `r03-g16-sf-18` | parents [-1, 0, 0, 1, 1]; source 1; shifts [0, 4, 11, 6, 0]; filters [[0, 0], [0, 0], [0, 0], [0, 0], [11, 5]]; pin [2]; targets [-1, 5, 0, -1, 9]; b5 | solved 4, 10, 157, 144 |
| `r03-g16-sf-19` | parents [-1, 0, 0]; source 5; shifts [0, 6, 11]; filters [[0, 0], [7, 2], [1, 1]]; pin [2]; targets [-1, 0, 4]; b5 | solved 1, 1, 13, 12 |
| `r03-g16-sf-20` | parents [-1, 0, 0, 1, 1, 3]; source 5; shifts [0, 8, 2, 9, 8, 6]; filters [[0, 0], [4, 4], [0, 0], [8, 4], [3, 6], [7, 6]]; pin [1, 2, 3, 5]; targets [-1, 0, -1, 9, 12, -1]; b8 | unsolvable, 0, 1, 1 |

## Tuning

Filled in after implement round 1 (2026-12-25): nothing was tuned. Every value the model predicted held on the first
host run (`host-core`: 109 of 110 tests; the 110th was the RECORD pin of the replay digest, printed alike by
`host-core-r2` and pinned, then `host-core-r3` 110 of 110). The whole suite takes under 2 s on the host; `r03-g16-quad`
(4 gates, 20,736 settings) is decided in 193 nodes, so the default budget of 4,000,000 has no practical bound. The
certificate limit of 32,768 was never reached (the largest certificate, `r03-g16-sf-03`, has 1,530 entries).
