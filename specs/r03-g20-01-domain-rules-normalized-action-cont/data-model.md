# Data model: R03-G20-01 — Time-Lock Labyrinth

Integers only. Interfaces: [contracts/time-lock-labyrinth-core.md](contracts/time-lock-labyrinth-core.md). Cells are
numbered row-major as in `CellGrid`: cell = row · columns + column.

## TimeLockLabyrinthLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `columns` | Int | 2 … 12 (`columns`) |
| `rows` | Int | 2 … 12 (`rows`) |
| `route` | [Int] | 2 … 32 cells, each in the grid (`route`) |
| | | each cell a neighbour (Manhattan distance 1) of the one before (`routeStep`) |
| | | no cell twice (`routeRepeat`) |
| `loop` | Int | 2 … 8 (`loop`) |
| `gateIndices` | [Int] | 1 … 6 entries, sorted, distinct, each 1 … route.count − 1 (`gates`) |
| `gatePatterns` | [[Int]] | one per gate, each exactly `loop` values of 0 or 1 (`patterns`) |
| `locked` | [Int] | sorted, distinct, every index 0 ..< gate count, at most gate count − 1 entries (`locked`) |
| `sentinel…` (five lists) | [Int] | pivots, axes, amplitudes, offsets, directions: 1 … 3 entries, equal (`sentinels`) |
| `sentinelAxes` | | each 0 (along the row) or 1 (along the column) (`axes`) |
| `sentinelAmplitudes` | | each 1 … 4 (`amplitudes`) |
| `sentinelPivots` | | each pivot and its whole corridor (pivot ± A along the axis) in the grid (`corridors`) |
| `sentinelOffsets` | | each −A … +A (`offsets`) |
| `sentinelDirections` | | each +1 or −1, and inward at an end (−1 at +A, +1 at −A) (`directions`) |
| (corridors) | | no cell in two corridors (`overlap`) |
| `hold` | Int | 0 … 6 (`hold`) |
| `horizon` | Int | 1 … 120 (`horizon`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start run) | | the traveler and no sentinel share a cell at tick 0 (`startContact`) |
| (start run) | | the start patterns are not `escaped` (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G20-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.
A sentinel's cell is pivot column + offset (axis 0) or pivot row + offset (axis 1) in the pivot's row or column.

## LabyrinthPatterns (the puzzle state)

`gates[g][s]`: 1 when gate g is open in slot s, 0 when closed; one list of `loop` values per gate. A locked gate's
pattern is the stored one and never changes.

## Run

Tick 0: the traveler at route index 0, every sentinel at its start offset. For t = 0 … horizon − 1: the traveler at
i < last moves to i + 1 unless a gate stands on route index i + 1 and its slot `RingTurns.wrapped(t, count: loop)` is
0 (then it waits); at the exit it stays. Every sentinel takes one `ShuttleStep.stepped()`. Bounds: 120 traveler
moves, 360 shuttle steps and 6 · 121 = 726 pair tests per run.

## Judgement (decision 5)

Scanning t = 0 … horizon: first `BodyContact.first(previous: cells[t − 1] (nil at 0), current: cells[t])` with the
traveler as body 0; a contact gives `caught(t, second − 1)`. Otherwise the arrival tick a is the first t with the
traveler on the exit; at t = a + hold, `escaped(a)`. Neither by the horizon: `stranded`. `judge` returns `impossible`
on a `certifiedImpossible` level before the run; `physicalJudge` always runs.

## Play state

| Field | Meaning |
|---|---|
| `patterns` | the current patterns |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (patterns, edits) |

## State transitions

`open` → toggle/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) |
`failedCommit` (open; the next accepted action returns to `open`). An ended level refuses every action
(`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

Sentinels as (pivot cell, axis, A, offset, direction). Every start pattern is all closed except `r03-g20-locked`'s
locked gate 1 (0, 1, 1). `certifiedImpossible` is true for `r03-g20-cx-swap` and `r03-g20-cx-hold` only. Every level
passes validation in the model and every start is `stranded` except `cx-swap` (`caught(3, 0)`, a swap).

| Id | Grid | Route (cells) | Gates at | Loop | Hold | Horizon | Budget | Patterns / escaping |
|---|---|---|---|---|---|---|---|---|
| `r03-g20-fx-small` | 6×6 | 6,7,8,9,10,16,22,28,29 | 1, 3, 4 | 4 | 2 | 17 | 6 | 4,096 / 4 |
| `r03-g20-cx-swap` | 6×2 | 0 … 5 | 4 | 2 | 2 | 11 | 4 | 4 / 0 |
| `r03-g20-cx-hold` | 5×3 | 5 … 9 | 1 | 2 | 3 | 8 | 4 | 4 / 0 |
| `r03-g20-cx-after` | 6×5 | 12 … 17 | 1 | 3 | 2 | 10 | 4 | 8 / 1 |
| `r03-g20-solo` | 5×4 | 5 … 9 | 2 | 3 | 1 | 10 | 3 | 8 / 3 |
| `r03-g20-pair` | 7×4 | 0,1,2,3,10,17,18,19,20 | 2, 6 | 2 | 2 | 16 | 4 | 16 / 5 |
| `r03-g20-locked` | 8×5 | 16 … 23 | 2, 4 (locked), 6 | 3 | 2 | 20 | 5 | 64 / 4 |
| `r03-g20-trio` | 9×5 | 18 … 26 | 1, 5 | 4 | 1 | 24 | 6 | 256 / 16 |
| `r03-g20-wide` | 12×12 | 0 … 11, 23, 35, …, 143, 142 … 134 (32) | 3, 8, 14, 19, 24, 29 | 8 | 6 | 120 | 40 | 2⁴⁸ |
| `r03-g20-tight` | 4×3 | 4 … 7 | 1 | 2 | 0 | 6 | 1 | 4 / 2 |

Sentinels (pivot cell, axis, A, offset, direction):

- `fx-small` (15,1,2,−1,+1) (23,1,1,−1,+1); `cx-swap` (3,0,2,2,−1); `cx-hold` (9,1,1,0,−1);
  `cx-after` (17,1,2,2,−1); `solo` (13,1,1,0,+1); `pair` (12,1,1,0,−1) (15,0,1,0,+1);
  `locked` (19,1,1,−1,+1) (22,1,1,−1,+1); `trio` (20,1,2,2,−1) (22,1,1,−1,+1) (25,1,2,0,+1);
  `wide` (29,1,2,−2,+1) (81,0,2,2,−1) (114,1,2,2,−1); `tight` (6,1,1,1,−1).
- `r03-g20-wide` has no judgement digest (48 free slots, 2⁴⁸ patterns).
