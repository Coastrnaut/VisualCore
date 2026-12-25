# Research: R03-G17-02 — Photon Orchard solver, proof and replay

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
  `wraps` list: a ring the shorter way, +1 on a tie at half the ring, here distance 3 of 6).
- PhotonOrchardCore (R03-G17-01, pass 2026-12-24): `PhotonOrchardLevel` (`prismCells`, `prismDirections`, `pinned`,
  `budget`, `certifiedImpossible`, `turnablePrisms`, `startSetting`, `settingCount`; `maxTurnable` 4, `maxBudget` 60;
  the initializer refuses a solving start, `startSolved`); `PhotonSetting(directions:)`;
  `PhotonOrchardField.variables`, `domainSize` 6, `setting(_:values:)`, `constraintCount` 3,
  `firstViolation(_:prefix:)` and `violates(_:prefix:constraint:)` (prefix sound: pinned prisms are known from the
  start, a prefix value fixes its prism, and only beams whose walk meets known prisms only are judged; a dark fruit
  only once every beam is decided), `judge`, `physicalJudge`, `turns` (per turnable prism +1 then −1), `turned`,
  `prismID(_:control:)` (`p<k>`), `control(_:id:)`; `PhotonOrchardPuzzle` with `moves(in:)`, `apply`, `isSolved` (on
  `judge`); `PhotonOrchardPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>` (levelEnded, staleTick,
  unknownPrism, badDirection, pinnedPrism, budgetExhausted, nothingToUndo, nothingToRedo), `fingerprint`;
  `PhotonOrchardAction.turn(prism:direction:tick:)`, `.undo`, `.redo`, `.restart`, `.commit`.
- Models: `ColorVaultsSolver` / `ColorVaultsReplay` (R03-G16-02, installed 2026-12-25, 110 host tests green) and
  `InterferenceOrchardSolver` / `InterferenceOrchardReplay` (R03-G15-02, pass 2026-12-25).

## Decisions

- **S1 No shared change.** `CheapestDialSearch.run` with size 6 and `wraps` true per turnable prism is exactly the
  search, keeper, cost rows and steps the field needs. *Alternatives:* a private composition — rejected (reuse rule);
  a propagation step of its own — rejected (the field's decided-beam rule is the propagation: a prefix fails as soon as
  a decided beam is lost or reaches a fruit with the wrong hue); lifting a ring adapter into VisualCore — rejected
  (each adapter is a few lines over the shared step and differs in its level, setting and judgement types).
- **S2 Mapping.** One entry per turnable prism in `variables` order (ascending prism index); the entry value is the
  direction (0 … 5), so the prefix goes to `firstViolation` unchanged; a step `(index, delta)` becomes
  `DialTurn(control: prisms[index], direction: delta)`. The work depends on the level's pruning (`fx-small` 19 nodes
  of 1 + 6 + 36 + 216 possible; `cube` 1 node).
- **S3 Board rule.** `isBoard`: one direction 0 … 5 per prism, pins at their level directions. *Alternative:* the
  field's lenient reading (`axisOf` wraps any integer modulo 6) — rejected (a start must be a setting the play can
  hold).
- **S4 Contrast.** `PuzzleContrast.first` over `moves(in:)` with `physicalJudge`; nil only when every turn keeps the
  target solved (`r03-g17-cx-still` from its solving start +x: +y and −z both reach the fruit again).
- **S5 Replay.** As R03-G16-02: the play's fingerprint chained through `PuzzleReplay.digest`; witness actions use
  `prismID`; the 21-action list of the plan reaches all eight refusal reasons of the play.
- **S6 Errors.** Budget first (`r3-g17.solver`), then the board; a budget refusal of the search throws `.budget`,
  other search refusals and a nil shape map to `undecided(work: 0)`.
- **S7 Fixtures and predictions.** The independent Python model (`.autonomy/private/lead-scripts/g1702/solver.py`
  over `model.py`, copied from the scratchpad) reproduces R03-G17-01's start judgements of the ten fixtures,
  `fxSolution` and `fxWitness`, and predicts every verdict, turn list, solution count, work and certificate size of
  the spec's tables, the counterexamples (`cx2.py`) and 20 seeded `r03-g17-sf-*` fixtures (`sf.py` over `gen.py`,
  seed 1702; table below). Three of every four seeded levels take their fruit hues from a hidden setting in which at
  least two turnable prisms lie on a beam, so they are solvable; every fourth draws random hues. The tests pin these
  values; any difference is investigated, never re-pinned blindly.
- **S8 Test time.** Every level is at most 1,296 settings (`cube`, `sf-07`); the brute force over every setting runs
  once per level and the whole suite stays small.
- **S9 Solution counts.** The count is in settings of the turnable prisms. A prism that no beam meets in a solving
  setting can point anywhere, so several settings may solve (`cx-spare`: 6, `sf-07`: 216); `isUnique` is
  solutionCount = 1. R03-G17-03 decides what the player sees as unique.

### Seeded small fixtures (model, seed 1702)

Each row: lattice size; emitters [cell, direction, hue]; prisms [cell, shift, start direction]; pinned prisms; fruits
[cell, target hue]; leaves; budget (b) → verdict and moves, solutions, work, certificate entries. Five are unsolvable,
six have several solutions and nine are unique; every witness fits its budget.

| Id | Level | Result |
|---|---|---|
| `r03-g17-sf-01` | size [3, 3, 1]; e [[[0, 2, 0], 4, 4]]; p [[[0, 1, 0], 4, 5], [[1, 1, 0], 7, 3]]; pin [1]; f [[[0, 0, 0], 8]]; l [[2, 2, 0]]; b7 | solved 1, 1, 7, 6 |
| `r03-g17-sf-02` | size [4, 2, 1]; e [[[3, 0, 0], 3, 9]]; p [[[3, 1, 0], 3, 3], [[1, 0, 0], 2, 3]]; pin [0]; f [[[1, 1, 0], 11]]; l []; b5 | solved 2, 1, 7, 6 |
| `r03-g17-sf-03` | size [3, 2, 1]; e [[[1, 1, 0], 4, 11]]; p [[[2, 0, 0], 8, 5], [[0, 1, 0], 11, 4], [[1, 0, 0], 0, 2]]; pin [0, 1]; f [[[0, 0, 0], 11]]; l [[2, 1, 0]]; b5 | solved 1, 1, 7, 6 |
| `r03-g17-sf-04` | size [3, 3, 2]; e [[[1, 1, 1], 3, 6]]; p [[[0, 0, 1], 8, 4], [[2, 1, 1], 7, 3], [[1, 0, 0], 7, 3], [[1, 2, 1], 0, 3], [[2, 0, 1], 2, 5]]; pin [1, 3]; f [[[0, 2, 0], 8], [[2, 1, 0], 9]]; l [[1, 1, 0]]; b14 | unsolvable, 0, 1, 1 |
| `r03-g17-sf-05` | size [3, 2, 2]; e [[[2, 0, 0], 3, 11]]; p [[[2, 1, 1], 6, 3], [[0, 1, 0], 8, 0], [[2, 1, 0], 5, 4], [[1, 0, 0], 10, 3], [[1, 0, 1], 11, 3], [[0, 0, 1], 9, 2]]; pin [0, 4]; f [[[0, 1, 1], 5]]; l [[1, 1, 0]]; b7 | solved 2, 36, 475, 396 |
| `r03-g17-sf-06` | size [4, 3, 1]; e [[[0, 1, 0], 0, 10]]; p [[[2, 1, 0], 0, 2]]; pin none; f [[[3, 1, 0], 10]]; l [[1, 0, 0]]; b4 | solved 2, 1, 7, 6 |
| `r03-g17-sf-07` | size [4, 3, 1]; e [[[1, 2, 0], 4, 5], [[3, 2, 0], 4, 4]]; p [[[2, 0, 0], 10, 3], [[0, 1, 0], 0, 5], [[3, 0, 0], 6, 4], [[1, 1, 0], 11, 4]]; pin none; f [[[3, 1, 0], 4]]; l []; b4 | solved 2, 216, 1555, 1296 |
| `r03-g17-sf-08` | size [5, 2, 1]; e [[[4, 1, 0], 1, 7]]; p [[[1, 0, 0], 3, 0], [[1, 1, 0], 4, 5], [[0, 1, 0], 11, 0]]; pin none; f [[[3, 1, 0], 1]]; l []; b19 | unsolvable, 0, 1, 1 |
| `r03-g17-sf-09` | size [3, 2, 2]; e [[[2, 1, 0], 2, 4], [[0, 0, 0], 2, 9]]; p [[[0, 0, 1], 6, 5], [[0, 1, 0], 11, 4]]; pin [1]; f [[[2, 1, 1], 4], [[2, 0, 1], 3]]; l []; b5 | solved 1, 1, 7, 6 |
| `r03-g17-sf-10` | size [4, 2, 1]; e [[[2, 1, 0], 0, 9], [[1, 0, 0], 1, 2]]; p [[[3, 1, 0], 6, 5]]; pin none; f [[[1, 1, 0], 2], [[3, 0, 0], 3]]; l [[2, 0, 0]]; b4 | solved 1, 1, 7, 6 |
| `r03-g17-sf-11` | size [2, 2, 2]; e [[[1, 1, 1], 3, 8], [[0, 0, 0], 2, 11]]; p [[[1, 0, 0], 11, 2], [[0, 0, 1], 9, 1], [[1, 1, 0], 1, 3], [[0, 1, 1], 10, 3]]; pin none; f [[[0, 1, 0], 6]]; l [[1, 0, 1]]; b2 | solved 2, 36, 295, 246 |
| `r03-g17-sf-12` | size [2, 2, 2]; e [[[1, 1, 1], 4, 1]]; p [[[1, 0, 0], 0, 2], [[0, 0, 1], 7, 1], [[1, 0, 1], 9, 5], [[1, 1, 0], 10, 4]]; pin [1, 2]; f [[[0, 1, 0], 0]]; l []; b5 | unsolvable, 0, 13, 11 |
| `r03-g17-sf-13` | size [5, 2, 1]; e [[[4, 1, 0], 3, 6]]; p [[[4, 0, 0], 9, 4], [[3, 1, 0], 10, 4], [[3, 0, 0], 2, 5]]; pin [0]; f [[[0, 0, 0], 6]]; l []; b8 | solved 2, 1, 13, 11 |
| `r03-g17-sf-14` | size [2, 2, 2]; e [[[0, 0, 0], 0, 1]]; p [[[1, 0, 0], 0, 5], [[1, 1, 0], 7, 3], [[0, 1, 1], 10, 5], [[1, 0, 1], 2, 2]]; pin none; f [[[1, 1, 1], 8]]; l [[0, 1, 0], [0, 0, 1]]; b5 | solved 3, 36, 313, 261 |
| `r03-g17-sf-15` | size [3, 2, 2]; e [[[0, 0, 1], 0, 6]]; p [[[2, 0, 0], 8, 5], [[2, 0, 1], 3, 5], [[0, 0, 0], 5, 2], [[1, 1, 1], 8, 4], [[1, 0, 1], 5, 3]]; pin [0, 1]; f [[[0, 1, 1], 7]]; l []; b8 | solved 3, 6, 259, 216 |
| `r03-g17-sf-16` | size [4, 3, 2]; e [[[2, 2, 0], 1, 10], [[0, 0, 1], 5, 5]]; p [[[0, 2, 0], 4, 4], [[2, 0, 1], 10, 2], [[1, 1, 1], 7, 2]]; pin [1]; f [[[0, 0, 0], 7], [[3, 0, 0], 10]]; l [[3, 2, 1], [1, 0, 0]]; b5 | unsolvable, 0, 1, 1 |
| `r03-g17-sf-17` | size [4, 2, 1]; e [[[3, 1, 0], 3, 8]]; p [[[1, 1, 0], 11, 3], [[2, 1, 0], 5, 4], [[0, 1, 0], 2, 2], [[2, 0, 0], 9, 4], [[1, 0, 0], 6, 3]]; pin [0]; f [[[3, 0, 0], 10]]; l []; b2 | solved 2, 36, 127, 106 |
| `r03-g17-sf-18` | size [4, 2, 1]; e [[[0, 0, 0], 1, 6]]; p [[[2, 1, 0], 11, 1], [[1, 1, 0], 5, 4], [[0, 1, 0], 11, 5]]; pin none; f [[[3, 1, 0], 9]]; l [[3, 0, 0]]; b4 | solved 4, 1, 259, 216 |
| `r03-g17-sf-19` | size [5, 2, 1]; e [[[0, 1, 0], 4, 9]]; p [[[2, 0, 0], 10, 4], [[0, 0, 0], 9, 4], [[2, 1, 0], 1, 4]]; pin [0, 2]; f [[[1, 0, 0], 6]]; l [[3, 1, 0], [3, 0, 0]]; b3 | solved 2, 1, 7, 6 |
| `r03-g17-sf-20` | size [4, 3, 2]; e [[[0, 0, 0], 1, 0], [[1, 0, 1], 0, 6]]; p [[[0, 2, 1], 10, 1], [[3, 2, 1], 7, 3], [[1, 2, 1], 11, 4]]; pin [0, 1]; f [[[1, 1, 1], 10], [[2, 2, 1], 1]]; l []; b11 | unsolvable, 0, 1, 1 |

## Tuning

Filled in after implement round 1 (2026-12-25): nothing was tuned. Every value the model predicted held on the first
host run (`host-core`: 109 of 110 tests; the 110th was the RECORD pin of the replay digest, printed alike by
`host-core-r2` and pinned, then `host-core-r3` 110 of 110). The two stale assumptions of the analyze step held: the
fx-small budget boundary is 18 / 19 (and sf-07's 1,554 / 1,555), and all 20 seeded levels load through the Swift
initializer. The whole suite takes under 0.4 s on the host; the default budget of 4,000,000 has no practical bound
(at most 1,555 nodes), and the certificate limit of 2,048 is never reached (at most 1,296 settings).
