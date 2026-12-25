# Research: R03-G13-02 — Spectrum Garden solver, proof and replay

## 0. Read-only audit (2026-12-25)

Committed signatures read (no NEEDS CLARIFICATION remains in the plan):

- VisualCoreSimulation: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)
  throws(ProductSearchError) -> CheapestDialOutcome?` and `CheapestDialOutcome` (`search`, `best`, `bestCost`,
  `bestChanged`, `steps`), R03-G11-02; `ProductSearch.run` (refuses a size below 1, more than `maxVariables`
  variables, a budget below 1 and a negative keep limit); `RefutationChecker.verify(_:violates:solves:)
  throws(RefutationError) -> Int` (`RefutationError.size`, `gap`, `overlap`, `incomplete`, …);
  `PuzzleContrast.first(_:from:reason:)`, which skips a move whose `apply` is nil;
  `PuzzleReplay.digest(from:actions:apply:fingerprint:)`, `replayed(_:moves:from:)`; `PuzzleValidator.certify`.
- VisualCoreMath: `DialTurn(control:direction:)` (failable: direction ±1), `RingTurns`.
- SpectrumGardenCore (R03-G13-01): `SpectrumGardenLevel` (`lamps`, `lampHues`, `pinned`, `turnableLamps`,
  `startSetting`, `budget`, `certifiedImpossible`, `maxTurnable` 5; the initializer refuses a level with no turnable
  lamp, `arrangements`, and one whose start solves, `startSolved`); `SpectrumGardenLight.variables`, `domainSize` 12,
  `setting(_:values:)`, `constraintCount` (internal, 2), `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`,
  `judge`, `physicalJudge`, `turns`, `turned`, `bedID`, `bed(_:id:)`; `SpectrumGardenPuzzle(level:)` with `start`,
  `moves(in:)` (each turnable lamp +1 then −1), `apply` (nil for a non-lamp or pinned control), `isSolved` (on
  `judge`); `SpectrumGardenPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>` (levelEnded, staleTick,
  unknownLamp, badDirection, pinnedLamp, budgetExhausted, nothingToUndo, nothingToRedo), `fingerprint`;
  `SpectrumGardenAction.turn(lamp:direction:tick:)`, `.undo`, `.redo`, `.restart`, `.commit`.
- Model: `SinewaveSculptorSolver` and `SinewaveSculptorReplay` (R03-G11-02), the first solver on the lifted step.

## Decisions

- **S1 No shared change.** `CheapestDialSearch.run` with sizes all 12 and `wraps` all true is exactly the search,
  keeper, ring cost rows and steps the garden needs. *Alternatives:* a private composition — rejected (reuse rule; the
  step was lifted so that no further copy is written); a hue-specific shared helper — rejected (nothing game-free
  remains to lift).
- **S2 Mapping.** Variables are the turnable lamps; the start index is the lamp's start hue; `violated` is
  `firstViolation` directly; a step `(index, delta)` is `DialTurn(control: variables[index], direction: delta)`. The
  prefix form reads no start value, so the work does not depend on the start.
- **S3 Board rule.** `isBoard`: one hue per lamp, each 0 … 11, pins at their level hues. *Alternative:* accepting
  hues out of range mod 12 like the light's readers — rejected (a start must be a setting the play can hold).
- **S4 Contrast.** `PuzzleContrast.first` over `moves(in:)` with `physicalJudge`; nil only when every turn keeps the
  target solved (`r03-g13-cx-still` from the solving start 0, 0).
- **S5 Replay.** As R03-G11-02: the play's fingerprint chained through `PuzzleReplay.digest`; witness actions use
  `bedID` lamp ids; the 20-action list of the plan covers every refusal reason of the play except `budgetExhausted`
  (covered by the over-budget witness test).
- **S6 Errors.** Budget first (`r3-g13.solver`), then the board; a budget refusal of the search throws `.budget`,
  other search refusals and a nil shape map to `undecided(work: 0)` (R03-G09-02 convergence amendment).
- **S7 Fixtures and predictions.** The independent Python model (`.autonomy/private/lead-scripts/g1302/model.py`,
  copied from the scratchpad) reproduces 192 R03-G13-01 pins and predicts every verdict, turn list, solution count,
  work and certificate size of the spec's tables, the three counterexamples, `r03-g13-cx-still` and 20 `sf-*`
  fixtures (`predictions.md` beside it). The tests pin these values; any difference is investigated, never re-pinned
  blindly.
- **S8 Test time.** The brute force over `r03-g13-tall` and `r03-g13-wide` (248,832 settings each) runs once per
  suite through a cached helper; everything else is at most 20,736 settings.

## Tuning

Filled in at implement: host times per test class and the pinned replay digest.
