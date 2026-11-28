# Erosion Painter (R02-G23)

Experience `r02-g23.erosion-painter` (free), a puzzle of rain and stone: the player raises and lowers ground, cuts
spillways and places rain clouds over a small desert table-land, then runs the erosion, so that the water carves a
target canyon without wearing away the protected ridges or flooding the basin. Code lives in
`Packages/ExperiencesRound02/ErosionPainter`; this page grows with each feature of R02-G23. Every rule is decided
exactly on integers on a square grid; the catalog's 0.016667 s timestep belongs to the presentation of later features.

## Rule kernel (feature 521, R02-G23-01)

- **Grid.** 4 … 16 by 4 … 16 cells named (column, row) from the top left; four neighbours numbered clockwise from
  north (N, E, S, W); whole-number heights between a bedrock floor (0 … 59) and a ceiling (up to 60); 1 … 3 outlets on
  the edge, protected ridge cells with guarded heights, flood basin cells and a target canyon (each canyon cell's target
  drain direction and target height).
- **Routing.** Each epoch (1 … 32) every cloud (0 … 8 fixed, up to 6 placed) rains a (1 … 8); each non-outlet cell
  drains to the neighbour of greatest strict drop (ties to the lower direction); a cell with no strictly lower
  neighbour is a pit, where water pools; outlets drain off the land. Cells are visited in descending height (ties in
  ascending (row, column)), so every donor comes before its receiver and the flow accumulates exactly.
- **Erosion.** Capacity q · flow; a cell erodes min(k · flow, capacity left, its drop to the receiver) and passes the
  load on; a pit keeps all it receives; outlets export ground. All changes of an epoch apply together at its end. As
  flow only grows downstream, a load never exceeds a non-pit cell's capacity, so ground is deposited only at pits.
- **Ledger.** Ground on the grid + the reserve + ground exported is conserved exactly: a raise takes one unit from the
  reserve (0 … 64), a lower or a spillway (−2) returns it.
- **The judge.** After routing `flood` (a basin pit receives water; nothing of that epoch applied), after the epoch
  `ridge` (a ridge below its guard); after the last epoch `drainage` (more than t_d canyon cells draining elsewhere than
  their target on the final heights, t_d 0 … 2), then `depth` (a canyon height off its target by more than t_h,
  0 … 4); otherwise won.
- **Actions.** `raise(cell)`, `lower(cell)`, `spillway(cell)` (editable cells, within floor, ceiling and reserve),
  `rain(cell)` and `clearRain(cell)` each spend one action of a budget of 1 … 24 (refused `r02-g23.action`, or
  `r02-g23.budget` with none left); the run spends nothing and ends the level. The erosion report (every epoch's
  heights, drains, flow, erosion, deposition and export, the final heights and drains, the ledger, the basin water, the
  first failure and the predicted outcome) and its words follow every action. Undo and redo are exact.
- **Life and stored form.** Stages loading, tutorial, playing, paused, won, failed, result; records with previous and
  next fingerprints replay a play exactly; the level's stored form is JSON schema 1 with sorted keys and a SHA-256
  fingerprint, re-checked on decode in a fixed order (`r02-g23.malformed`, `.newer-schema`, `.level`). The rules are an
  R02-F23 `PuzzleRules` (`ErosionPainterPuzzle`) over arrangements; play and puzzle share one rule for legal moves.

## Content pipeline (feature 522, R02-G23-02)

- **Rain sites.** A level may declare 2 … 12 rain sites; clouds are then placed only there (refused "not a rain site"),
  which bounds the move space the solver must search. A level without rain sites keeps feature 521's stored form and
  fingerprint.
- **Manifest and generator.** The 100 archived entries (bands 1 … 5, budgets 8 … 19) each draw seeded candidates: a
  table-land falling toward one bottom-edge outlet with seeded bumps, editable cells, rain sites, one fixed rain cell,
  the band's rain, rate, capacity and epochs, and a winning plan of the band's length (1, 2, 3, 3, 4 actions). The plan
  is run; the canyon is taken from the cells it leaves draining toward a neighbour (always including the most changed
  cell), the ridges from cells whose height never fell (guard = their lowest height) and the basin from cells never a
  wet pit. Candidates are skipped when the level is refused (including a start that already wins), the grid repeats the
  previous level's, a shorter plan wins or the plan does not replay; at most 4 096 candidates.
- **Solver.** Breadth-first over arrangements by action count, each depth expanded in ascending loss (16 × drainage
  misses beyond the tolerance + 4 × depth misses beyond the tolerance + 1 024 for flood or ridge), reachability checks,
  a counted work bound of 20 000; the first win is minimal and the per-depth counts below it are the proof. A lean
  judge on flat arrays, equal to the kernel's report by test, makes the search about three times faster; every plan is
  replayed through the play.
- **Witnesses and catalog.** `docs/games/erosion-painter/levels/NNN.witness.json` (schema 1): the level, the plan and
  `run`, per-action state digests and play fingerprints, the terminal erosion report (the material ledger and the outlet
  drainage graph, canyon depths, ridge heights, basin water), the counterexample with its nearest miss, the difficulty
  and the candidates skipped; edited, newer or unbalanced witnesses are refused. The catalog digest is pinned and the
  witness length keeps the standard progression rule (band means 1, 2, 3, 3, 4).
