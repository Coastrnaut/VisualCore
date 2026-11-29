# Research: R02-G23-05

- **R1 Hints from the current arrangement.** Decision: while the arrangement equals the arrangement after the first k
  of the certified witness's arrangement actions (k = 0 … m − 1; edits summed per cell, clouds as a sorted set) and the
  actions left cover the remaining m − k, the hint is witness action k + 1; otherwise a bounded breadth-first search
  over the arrangements reachable within min(actions left, 2) legal moves of `ErosionPainterPuzzle.moves(in:)` (its
  fixed order), one action before two, each reached arrangement judged once, at most 2,000 judged; the first action of
  the first winning sequence is the hint. Rationale: witnesses reach 4 actions, more than a two-action search sees, so
  the witness rule carries exact hints from a level's start to a win by certification with no search; unlike feature
  515's placements, raises and lowers on one cell sum into one edit, so "on the way" is a prefix test on the summed
  arrangement rather than a set test; a report depends only on the arrangement, so judging arrangements is exact; 2,000
  exceeds the largest two-action space (at most 6 editable cells, 4 rain sites, 5 clouds: 27 + 27² = 756).
  Alternatives: re-running the certifying solver from the current arrangement (rejected: slower and not needed); a set
  test as in feature 515 (rejected: a cell raised twice then lowered once would read as on the way when it is not).
- **R2 Three levels.** Decision: the kind of change (raise, lower, spillway, rain, clearRain), then where (the board
  quadrant of the cell: a column below W / 2 is left, a row below H / 2 upper), then the exact action with the level's
  words for the cell. Rationale: the same escalation as feature 515, adapted to changes on cells.
- **R3 Failure text from the play's failure.** Decision: the level's own `failureDescription` (flood, ridge,
  drainage, depth with cell, epoch, heights, flows, targets and tolerances; numbers grouped), first letter capitalised,
  then ". Undo the last action or retry the level." Rationale: the kernel's words already name every value; one source
  of truth for the words.
- **R4 Stars by actions spent.** Decision: 3 stars at most the certified action count, 2 at most that + 2, else 1, over
  every accepted raise, lower, spillway, rain and clearRain record including undone ones. Rationale: the same rule as
  feature 515; the run costs nothing.
- **R5 Daily multiplier 7.** Decision: (days since 2026-01-01 × 7) mod 100 + 1. Rationale: 7 is coprime with 100,
  so 100 consecutive days visit all 100 levels, and no other round-two game uses it (the others use 13 … 97).
- **R6 Schema 2 and digest v2.** Decision: `{level, mode, progress, records, tutorial}` with a migration from schema 1;
  digest domain `"r02-g23.erosion-painter.v2"` over level, play fingerprint, progress and mode. Rationale: the same
  shape as feature 515, so the shared snapshot migrations apply unchanged; the tutorial step is snapshotted but not
  digested.
- **R7 `level.next` without wrap.** Decision: moves to the next open level in campaign mode, refused `r02-g23.locked`
  when none. Rationale: with progression a wrap from 100 to 1 would bypass the frontier rule; the existing wrap test is
  updated in place (spec clarification on changed tests).
