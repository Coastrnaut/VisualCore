# Data model: R02-G24-01

All values are integers (`Int`, 64-bit); seeds, chunks, nodes, seams and plan steps are 0-based in code and numbered
from 1 in words; cells are (column, row) from (0, 0); grids are `[row][column]`.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryCell` | column, row | 0 ≤ column < W, 0 ≤ row < H; ordered by (row, column) |
| `CrystalQuarryDirection` | 0 … 3 (N, E, S, W) | offsets (0,−1), (1,0), (0,1), (−1,0) |
| `CrystalQuarryCleavage` | 0 … 3 (horizontal, vertical, rising, falling) | the side value of a cell: r, c, c + r, c − r |
| `CrystalQuarryPlane` | direction (cleavage), offset k | horizontal 1 … H − 1, vertical 1 … W − 1, rising 1 … W + H − 2, falling −(H − 2) … W − 1; a cell is on the low side when its side value < k; ordered by (direction, offset) |
| `CrystalQuarryNode` (gem node) | cell, kind (plain, critical, target) | a target is critical; cells distinct and not in a bedrock chunk; listed in ascending (row, column) |
| `CrystalQuarrySeam` | a, b (node indices, a < b), critical | the nodes' cells at Chebyshev distance 1 … 3; pairs distinct; listed by (a, b) |
| `CrystalQuarrySplit` | piece (name), plane | the piece holding the named cell when planned; both sides non-empty |
| `CrystalQuarryPlan` | splits (plan order), lifts (piece names, ascending, distinct) | at most budget additions; no split on a bedrock or lifted piece; no lift of a bedrock piece |
| `CrystalQuarryLevel` | id, seed (UInt64), difficulty 1 … 5, width W 4 … 12, height H 4 … 10, seeds (3 … 12 distinct cells, level order), bedrock (0 … 3 seed indices, ascending), nodes (2 … 16; 1 … 8 targets), seams (1 … 24), planes (2 … 16 distinct, ascending), energy 1 … 99, budget 1 … 24, tutorial, fingerprint | refused `r02-g24.level` when a value is out of range, a cell is off the lattice or listed twice, a chunk is not edge-connected, a bedrock chunk holds no row H − 1 cell, a node lies in a bedrock chunk, a seam joins a node to itself, repeats a pair or spans a Chebyshev distance outside 1 … 3, no plane crosses a non-bedrock chunk with both sides non-empty, every chunk is bedrock (nothing to lift), or every target node is exposed at load; schema 1; sorted-key JSON |
| `CrystalQuarryStep` | index, split, cost, energy left before, crossed seams | one planned split of the report |
| `CrystalQuarryReport` (commit report) | chunks [H][W], pieces [H][W] (names), piece names (ascending), steps, energy spent, energy left, lifted, supported, support graph (edges between remaining pieces), exposed nodes, exposed seams, failure, outcome | exact; computed after every action; never decides by itself |
| `CrystalQuarryFailure` | energy(step, plane, piece, cost, energyLeft), cleaved(step, seam), carried(piece, node), collapse(piece), buried(node) | codes `energy`, `gem` (cleaved and carried), `collapse`, `buried` |
| `CrystalQuarryAction` | select(plane), rotate, split(cell), unsplit, lift(cell), unlift(cell), commit | split and lift spend 1 action; the others spend none; commit ends the level |
| `CrystalQuarryStage` | loading, tutorial, playing, paused, won, failed, result | see transitions |
| `CrystalQuarryPlay` | level, stage, plan, selected plane, actions spent, report, failure, records, undo and redo stacks | fingerprint = SHA-256(schema, level fingerprint, plan, selected plane, actions spent, stage, failure) |
| `CrystalQuarryRecord` | schema (1), level seed, index, kind (select, rotate, split, unsplit, lift, unlift, commit, undo, redo, begin, dismissTutorial, pause, resume, showResult), action, previous and next fingerprints | a replayed chain must start at the initial fingerprint and link every next to the following previous |
| `CrystalQuarryMove` | split(piece, plane), lift(piece) | the puzzle's moves; a split names its plane |
| `CrystalQuarryPuzzle.Position` | plan, actions spent | moves: every legal split and lift while actions are left; goal: the predicted commit wins |

## The law of one commit (spec clarifications Q1 … Q5)

1. Chunks: each cell takes the seed of least Δc² + Δr², ties to the lower seed index. The starting pieces are the
   chunks, each named by its first cell in ascending (row, column).
2. Splits in plan order, energy left e₀ = energy: split i divides the piece P named by its cell into its low-side and
   high-side cells of the plane (both non-empty); cost cᵢ = the number of edge-adjacent pairs of P on different sides.
   If cᵢ > energy left, fail `energy` (step i, plane, piece, cᵢ, energy left); else if a critical seam has both nodes in
   P on different sides, fail `gem` as `cleaved` (step i, first such seam by index). Energy left −= cᵢ. The two sides
   become pieces named by their first cells.
3. Lifts in ascending name order: a lifted piece holding a critical node fails `gem` as `carried` (piece, first such
   node by index).
4. Support among the remaining pieces: a piece holding a row H − 1 cell is supported; a piece sharing an edge with a
   supported piece is supported (repeat until nothing changes). The first unsupported piece by name fails `collapse`.
5. Exposure: a cell is exposed when it is in row 0 or a neighbour lies in a lifted piece. The first target node not
   exposed in ascending (row, column) fails `buried`; otherwise won. The report counts exposed nodes and the seams with
   both nodes exposed (a node in a lifted piece is removed and counts as neither).

## Validation rules (actions)

Checked in this order, each refusal leaving the play unchanged:
1. `.stage` — the stage is not `playing`.
2. `.stale` — the expected previous fingerprint differs from the play's fingerprint.
3. `.action` — select of a plane not in the cleavage set or of the selected plane; rotate with one direction in the
   set; split on a cell off the lattice, on a bedrock or lifted piece, with an empty side, or repeating a planned split;
   unsplit with no split planned or while a lifted piece holds a cell of the piece the last split divided; lift on a
   cell off the lattice, on a bedrock piece or on a piece already lifted; unlift on a cell whose piece is not lifted.
4. `.budget` — split or lift with no action left. `commit` never checks the budget.

## State transitions

```text
loading --begin--> tutorial (level.tutorial)  |  loading --begin--> playing (no tutorial)
tutorial --dismissTutorial--> playing
playing --pause--> paused --resume--> playing
playing --split|lift--> playing (1 action spent, report recomputed)
playing --select|rotate|unsplit|unlift--> playing (nothing spent, report recomputed)
playing --commit--> won | failed
failed --undo--> playing (the plan before the commit)
won | failed --showResult--> result
playing --undo/redo--> playing (exact earlier/later state)
```

A won level is final (undo refused `.stage`); every action and event not listed is refused `.stage`; undo or redo with
nothing to undo or redo is refused `.action`.

## Stored form (schema 1)

Sorted-key JSON with the top-level keys `bedrock`, `budget`, `difficulty`, `energy`, `fingerprint`, `height`, `id`,
`nodes`, `planes`, `schema` (1), `seams`, `seed`, `seeds`, `tutorial`, `width`; cells as `{"column", "row"}`, nodes as
`{"cell", "kind"}` in ascending (row, column), seams as `{"a", "b", "critical"}` by (a, b), planes as
`{"direction", "offset"}` ascending; seeds keep their level order (the index breaks ties), bedrock indices ascending.
The fingerprint is SHA-256 of the canonical text of every other field. Decode order: broken JSON → `malformed`;
schema > 1 → `newer-schema`; schema below 1 or a missing field → `malformed`; a value the initializer refuses →
`level`; a fingerprint mismatch → `malformed`.
