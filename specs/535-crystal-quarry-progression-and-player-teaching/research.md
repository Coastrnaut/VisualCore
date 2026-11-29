# Research: R02-G24-05

- **R1 Hints from the current plan.** Decision: while the plan equals the plan after the first k of the certified
  witness's m planning moves (k = 0 … m − 1; splits compared in order, lifts as a set — `CrystalQuarryPlan`'s own
  normal form, each move applied with `CrystalQuarryPuzzle.apply`; the selected plane ignored) and the actions left
  cover the remaining m − k, the suggested step is witness move k + 1, preceded by `select(plane)` when it is a split
  whose plane is not the selected one; otherwise a bounded breadth-first search over the plans reachable within
  min(actions left, 2) legal moves of `CrystalQuarryPuzzle.moves(in:)` (its fixed order: splits plane by plane
  ascending, pieces by name, then lifts by name; never select, rotate, unsplit, unlift or a refused step), one action
  before two, each reached plan judged once (the current one never again), at most 2,000 judged; the first move of the
  first winning sequence found gives the step (its `select(plane)` first when needed). Rationale: witnesses reach 4
  moves, more than a two-action search sees, so the witness rule carries exact hints from a level's start to a win by
  certification with no search and replays the witness's action list (selects, splits, lifts); a commit report depends
  only on the plan, so judging plans is exact; 2,000 exceeds the largest two-action space counted (at most 17 legal
  moves on any catalog plan: 17 + 17² = 306) and ten times the 198 distinct plans counted within two actions.
  Alternatives: re-running the certifying solver (`CrystalQuarrySolver`, work bound 50,000) from the current plan
  (rejected: slower and not needed); comparing play actions including selects (rejected: a select spends nothing and
  must never make a plan "off the way").
- **R2 Three levels.** Decision: the kind of step ("Choose another cleavage plane", "Split a piece", "Lift a piece"),
  then where (the plane's direction; the piece's name cell's part of the slab: 2 · column < W is left, 2 · row < H
  upper), then the exact step with the level's words for the plane and the piece ("Choose falling plane 3", "Split
  piece (2, 1) along falling plane 3", "Lift piece (4, 2)"). Rationale: the same escalation as feature 525, adapted to
  planes and pieces.
- **R3 Failure text from the play's failure.** Decision: the level's own `failureDescription` (energy, cleaved,
  carried, collapse, buried with step, plane, piece, seam, node, cost and energy left; numbers written by
  `crystalQuarryNumber`), first letter capitalised, then ". Undo the last action or retry the level." Rationale: the
  kernel's words already name every value; one source of truth for the words.
- **R4 Stars by planning actions spent.** Decision: 3 stars at most the certified length (2, 2, 3, 3 or 4 by band), 2
  at most that + 2, else 1, over every accepted split and lift record including undone ones (select, rotate, unsplit,
  unlift, commit, undo and redo never count). Rationale: the same rule as feature 525; every budget is at least 6
  above the certified length, so 2 stars always fit.
- **R5 Daily multiplier 3.** Decision: (days since 2026-01-01 × 3) mod 100 + 1, negative counts wrapped into 0 … 99,
  proleptic Gregorian in integer arithmetic. Rationale: 3 is coprime with 100, so 100 consecutive days visit all 100
  levels, and it is the only prime coprime with 100 not used by another game (7 … 97 are taken).
- **R6 Schema 2 and digest v2.** Decision: `{level, mode, progress, records, tutorial}` with a migration from schema
  1; digest domain `"r02-g24.crystal-quarry.v2"` over level, play fingerprint, progress and mode. Rationale: the same
  shape as feature 525, so the shared snapshot migrations apply unchanged; the tutorial step is snapshotted but not
  digested.
- **R7 `level.next` without wrap.** Decision: moves to the next open level in campaign mode, refused `r02-g24.locked`
  when none; `CrystalQuarryScenarios.nextLevel(after:)` follows. Rationale: with progression a wrap from 100 to 1
  would bypass the frontier rule; the existing wrap test is updated in place (spec clarification on changed tests).
- **R8 Tutorial on the plan, not the kernel stage.** Decision: steps cleave → lift → recover → done advanced by
  accepted splits and lifts (the second counted as for the stars) and by the level's end; select, rotate, unsplit,
  unlift, undo and redo never move it. Rationale: the kernel's tutorial stage stays dismissed by the adapter, and level
  3's witness starts with a select, which must not advance the first step.
