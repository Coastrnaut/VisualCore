# Data model: R02-G23-01

All values are integers (`Int`, 64-bit); outlets are 0-based in code and numbered from 1 in words; cells are
(column, row) from (0, 0); grids are `[row][column]`.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `ErosionPainterCell` | column, row | 0 ≤ column < W, 0 ≤ row < H; ordered by (row, column) |
| `ErosionPainterDirection` | 0 … 3 (N, E, S, W) | offsets (0,−1), (1,0), (0,1), (−1,0) |
| `ErosionPainterDrain` | toward(direction), outlet(index), pit | an outlet cell drains `outlet`; a non-outlet cell with no strictly lower neighbour is a `pit`; otherwise toward the greatest drop, ties to the lower direction |
| `ErosionPainterEdit` | cell, delta | delta ≠ 0; cell editable; floor ≤ start height + delta ≤ ceiling |
| `ErosionPainterArrangement` | edits (sorted by cell, one per cell), clouds (placed, sorted) | reserve left = level reserve − Σ delta ≥ 0; clouds ≤ maxClouds, on non-outlet cells without a fixed or placed cloud |
| `ErosionPainterLevel` | id, seed (UInt64), difficulty 1 … 5, width W 4 … 16, height H 4 … 16, heights [H][W] in floor … ceiling, floor 0 … 59, ceiling floor + 1 … 60, outlets (1 … 3, on the edge), ridges (cell, guard floor … ceiling), basin, canyon (cell, target drain direction, target height floor … ceiling; 1 … 32 cells), drainageTolerance 0 … 2, depthTolerance 0 … 4, editable, reserve 0 … 64, maxClouds 0 … 6, fixedRain (0 … 8), rainAmount 1 … 8, erosionRate k 1 … 4, capacity q k … 8, epochs E 1 … 32, budget 1 … 24, tutorial, fingerprint | refused `r02-g23.level` when a value is out of range, a cell is off the board or listed twice, an outlet is not on the edge, a ridge, basin, canyon or editable cell is an outlet, an editable cell is a ridge, a ridge is in the basin or canyon, a canyon target drain points off the board, a fixed rain cell is an outlet, nothing can be edited or rained on (no editable cell and maxClouds 0), there is no rain possible at all (no fixed rain and maxClouds 0), or the starting arrangement already wins; schema 1; sorted-key JSON |
| `ErosionPainterEpoch` | index, heights at start, drains, flow, eroded, deposited, exported this epoch | see the law below |
| `ErosionPainterLedger` | ground (Σ heights), reserve (left), exported (cumulative) | total = ground + reserve + exported, equal to the level's Σ heights + reserve after every edit and epoch |
| `ErosionPainterReport` (erosion report) | startHeights, epochs (run), finalHeights, finalDrains (on the final heights), ledger, basinWater, failure, outcome | exact; computed after every action; never decides by itself |
| `ErosionPainterFailure` | flood(epoch, cell, flow), ridge(epoch, cell, height, guard), drainage(cell, drain, target, mismatches, tolerance), depth(cell, height, target, tolerance) | codes `flood`, `ridge`, `drainage`, `depth` |
| `ErosionPainterAction` | raise(cell), lower(cell), spillway(cell), rain(cell), clearRain(cell), run | the five arrangement actions spend 1 action; run spends none and ends the level |
| `ErosionPainterStage` | loading, tutorial, playing, paused, won, failed, result | see transitions |
| `ErosionPainterPlay` | level, stage, arrangement, actions spent, report, failure, records, undo and redo stacks | fingerprint = SHA-256(schema, level fingerprint, arrangement, actions spent, stage, failure) |
| `ErosionPainterRecord` | schema (1), level seed, index, kind (raise, lower, spillway, rain, clearRain, run, undo, redo, begin, dismissTutorial, pause, resume, showResult), action, previous and next fingerprints | a replayed chain must start at the initial fingerprint and link every next to the following previous |
| `ErosionPainterPuzzle.Position` | arrangement, actions spent | moves: every legal arrangement action while actions are left; goal: the predicted run wins |

## The law of one epoch (spec clarifications Q2, Q3)

1. Drains from the heights h at the epoch's start; rain r(c) = a for each fixed or placed cloud cell, else 0.
2. Order: cells by descending h, ties by ascending (row, column). Flow F(c) = r(c) + Σ F(donor); load in L(c) = Σ load
   out of each donor.
3. Q = q · F(c); u = h(c) − h(receiver) (toward), h(c) − floor (outlet), 0 (pit). If L > Q: d = L − Q, e = 0; else d =
   0, e = min(k · F(c), Q − L, u). A pit: d = L, e = 0, nothing passed on. Load out = L − d + e, to the receiver, or
   exported at an outlet.
4. At the epoch's end every cell's height becomes h − e + d. The ledger is unchanged (exported grows by what left).
5. Judging: after step 1–2 (routing), a basin pit with F > 0 fails `flood` (first in (row, column)); after step 4, a
   ridge below its guard fails `ridge` (first in (row, column)). After the last epoch: drains on the final heights;
   canyon cells whose drain is not `toward(target)` counted; more than t_d fails `drainage` (first mismatching cell);
   then a canyon cell with |h − target| > t_h fails `depth` (first in canyon order); otherwise won.

## Validation rules (actions)

Checked in this order, each refusal leaving the play unchanged:
1. `.stage` — the stage is not `playing`.
2. `.stale` — the expected previous fingerprint differs from the play's fingerprint.
3. `.action` — raise, lower or spillway on a cell off the board or not editable; a raise above the ceiling or without
   reserve; a lower below the floor; a spillway below the floor (h − 2 < floor); rain off the board, on an outlet, on a
   cell with a fixed or placed cloud, or with the cloud count at its limit; clearRain on a cell without a placed cloud.
4. `.budget` — no action left. `run` never checks the budget.

## State transitions

```text
loading --begin--> tutorial (level.tutorial)  |  loading --begin--> playing (no tutorial)
tutorial --dismissTutorial--> playing
playing --pause--> paused --resume--> playing
playing --raise|lower|spillway|rain|clearRain--> playing (1 action spent, report recomputed)
playing --run--> won | failed
failed --undo--> playing (the arrangement before the run)
won | failed --showResult--> result
playing --undo/redo--> playing (exact earlier/later state)
```

A won level is final (undo refused `.stage`); every action and event not listed is refused `.stage`; undo or redo with
nothing to undo or redo is refused `.action`.

## Stored form (schema 1)

Sorted-key JSON with the top-level keys `basin`, `budget`, `canyon`, `capacity`, `ceiling`, `depthTolerance`,
`difficulty`, `drainageTolerance`, `editable`, `epochs`, `erosionRate`, `fingerprint`, `fixedRain`, `floor`, `height`,
`heights`, `id`, `maxClouds`, `outlets`, `rainAmount`, `reserve`, `ridges`, `schema` (1), `seed`, `tutorial`, `width`;
cells as `{"column", "row"}`, cell lists in ascending (row, column) except outlets and canyon, which keep their numbered
order; heights row by row. The fingerprint is SHA-256 of the canonical text of every other field. Decode order: broken
JSON → `malformed`; schema > 1 → `newer-schema`; schema below 1 or a missing field → `malformed`; a value the
initializer refuses → `level`; a fingerprint mismatch → `malformed`.
