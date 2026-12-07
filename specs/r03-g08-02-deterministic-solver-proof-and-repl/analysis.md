# Analysis: R03-G08-02 — Phase Prism solver, proof and replay

**Date**: 2026-12-06 | **Inputs**: spec.md, plan.md, tasks.md, research.md, data-model.md,
contracts/phase-prism-solver.md, quickstart.md, checklists/solver.md, and the committed source of
`Packages/ExperiencesRound03/PhasePrism` and `Packages/VisualCore`.

## Pass 1 findings

| ID | Category | Severity | Location | Summary | Resolution |
|---|---|---|---|---|---|
| A1 | Stale assumption | MEDIUM | tasks.md T-001, T-013 | The R03-G08-01 `baseline-host` attestation started at 00:34:56 UTC on 2026-12-07, six minutes before e69cde36b (00:41:08 UTC) committed the `RingTurns.wrapped`/`stepped` change; it cannot be tied to the committed VisualCore tree. | T-001 records it; T-013 reruns `baseline-host`. |
| A2 | Source check | none | tasks.md fixtures | Every fixture named exists: `PrismCounterexampleFixture.small/oneHarmonic/recombine/allSettings/fewestMoves/reached/commitAtStart/physicallySolves`, `PhasePrismLevelTests.fxSmall`, `PhasePrismCrystalTests.big/vectors/sizes/board/plainJudge/plainPhysical/namedBoards`. | None needed. |
| A3 | Source check | none | contract, tasks T-005 | `PrismOutcome.failedCommit(PrismJudgement)` carries the judgement, so "a failed commit with that reason" is checkable exactly; `PhasePrismAction` has undo, redo, restart and commit for the 20-action digest list; `PhasePrismCrystal.violates(_:prefix:constraint:)` is the per-packet checker of P6. | None needed. |
| A4 | Source check | none | spec FR-004, tasks T-003 | `PrismMove(variable:direction:)` with `PrismVariable.harmonic(packet:)`/`.chamber(_:)` matches the witness shape; `moves(in:)` lists +1 then −1 per variable. | None needed. |
| A5 | Not applicable | none | prompt | Bundles, GLES shader version, texture and mesh memory, thread affinity and device identity do not apply: the feature is pure CPU logic in `PhasePrismCore`, with no target, scheme, shader or device work (plan §Constitution Check). The game's unique mechanic (quarter-turn phase dials with harmonic packets judged by exact interference) and shader signature belong to R03-G08-01 and R03-G08-04. | Recorded. |

Coverage: 12 of 12 FR and 8 of 8 SC map to tasks (tasks.md §Coverage); every task maps to a requirement or a gate
step. No duplication, no ambiguity, no constitution conflict. Critical issues: 0.

## Pass 2

Re-run after the A1 edit: no new finding; no blocker.

## Stale assumptions to verify during implement

- The R03-G08-01 pins (judgement digest, readout hash, puzzle and play pins) hold in the first host run.
- `ProductSearch.run`'s `keepLimit` behaviour above 65,536 entries (certificate nil) as R03-G07-02 used it.
- The fx-small play budget of 6 leaves room for the 3-move witness plus a contrast and a commit.
- CI half b already filters `PhasePrism` (R03-G08-01), so no `ci.yml` edit is needed.
