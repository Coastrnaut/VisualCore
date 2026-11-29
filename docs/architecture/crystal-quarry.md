# Crystal Quarry (R02-G24)

Experience `r02-g24.crystal-quarry` (free), a puzzle of rock and buried gems: the player chooses cleavage planes, plans
splits of the rock's convex chunks along them and lifts loose pieces away, then commits the plan, so that every target
gem node lies open to the air while the rock left behind still stands on its bed. Code lives in
`Packages/ExperiencesRound02/CrystalQuarry`; this page grows with each feature of R02-G24. Every rule is decided exactly
on integers on one lattice cross-section of the rock; the catalog's 0.008333 s timestep and the 3-D look belong to the
presentation of later features.

## Rule kernel (feature 531, R02-G24-01)

- **Lattice and chunks.** 4 … 12 by 4 … 10 cells named (column, row) from the top left, the open face above row 0 and
  the bed below the last row; four neighbours (N, E, S, W). Each cell belongs to the nearest of 3 … 12 seeds by squared
  distance, ties to the lower seed index; every chunk is edge-connected; 0 … 3 seeds are bedrock (the quarry floor) and
  their chunks touch the bottom row. A piece is named by its first cell in (row, column) order.
- **Planes and splits.** 2 … 16 cleavage planes, all between cell centres: horizontal (row < k), vertical
  (column < k), rising (column + row < k) and falling (column − row < k). A split divides one piece into its cells on
  each side (both non-empty); its energy cost is the number of edge-adjacent cell pairs of the piece it separates.
- **Gems.** 2 … 16 gem nodes, 1 … 8 of them targets (all critical) plus other critical nodes, joined by 1 … 24 seams
  (within three cells), some critical. A split crosses a seam when both its nodes lie in the split piece on different
  sides. A cell is exposed when its north side is the open face or a neighbour lies in a lifted piece; the side walls
  and the bed are never open. A piece is supported when it holds a bottom-row cell or touches a supported piece.
- **The judge.** `commit` evaluates the plan: splits in plan order (`energy` when a split costs more than the energy
  left, energy 1 … 99; `gem` when it crosses a critical seam), lifts in ascending piece-name order (`gem` when a lifted
  piece holds a critical node), then `collapse` (a remaining piece unsupported), then `buried` (a target not exposed);
  otherwise won.
- **Actions.** `select(plane)` and `rotate` (the next direction present) choose the plane; `split(cell)` and
  `lift(cell)` each spend one action of a budget of 1 … 24 (refused `r02-g24.action`, or `r02-g24.budget` with none
  left); `unsplit` (the last split) and `unlift` never refund; commit spends nothing and ends the level. The commit
  report (pieces, energy spent and left, lifts, support graph, exposed nodes and seams, the first failure and the
  predicted outcome) and its words follow every action. Undo and redo are exact.
- **Life and stored form.** Stages loading, tutorial, playing, paused, won, failed, result; records with previous and
  next fingerprints replay a play exactly; the level's stored form is JSON schema 1 with sorted keys and a SHA-256
  fingerprint, re-checked on decode in a fixed order (`r02-g24.malformed`, `.newer-schema`, `.level`). The rules are an
  R02-F23 `PuzzleRules` (`CrystalQuarryPuzzle`) over plans, with moves `split(cell, plane)` and `lift(cell)`.
