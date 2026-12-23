# Data model: R03-G22-01 — Moire Observatory

Integers only. Interfaces: [contracts/moire-observatory-core.md](contracts/moire-observatory-core.md). Layers are
numbered 0 … n − 1 (ids `l0` … `l3`); points are (x, y) with 0 ≤ x < width, 0 ≤ y < height, ordered row-major (by y,
then x).

## MoireObservatoryLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `width`, `height` | Int | each 2 … 12 (`sky`) |
| `periods` | [Int] | 2 … 4 entries, `rotations` and `offsets` of the same length (`layers`); each 2 … 6 (`periods`) |
| `rotations` | [Int] | each 0 … 7 (`rotations`) |
| `offsets` | [Int] | each 0 … period − 1 (`offsets`) |
| `locked` | [Int] | sorted, distinct, every layer 0 ..< n, at most n − 1 entries (`locked`) |
| `targetX`, `targetY` | [Int] | equal lengths, 1 … 8 points inside the sky, row-major sorted, distinct (`targets`) |
| `forbiddenX`, `forbiddenY` | [Int] | 0 … 8 points, the target rules, none a target (`forbidden`) |
| `allowance` | Int | 0 … 8 (`allowance`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start setting) | | the stored setting is not `solved` (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G22-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.

## MoireSetting (the puzzle state)

`rotations[i]` (0 … 7) and `offsets[i]` (0 … period − 1) per layer. A locked layer keeps its stored values.

## Sky

Normal ring (rotation 0 … 7): (1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (−1, 2), (−1, 1), (−2, 1). Layer i lights
(x, y) when `RingTurns.wrapped(a·x + b·y + offset, count: period) == 0`. Stars: the points every layer lights; strays:
the stars that are not targets. Bounds: 144 points, 4 layers, |a·x + b·y + o| ≤ 49.

## Judgement (decision 6)

First target (row-major) that is not a star: `missing(point)`; else first forbidden point that is a star:
`forbidden(point)`; else strays > allowance: `strays(count)`; else `solved(strays)`. `judge` returns `impossible` on a
`certifiedImpossible` level; `physicalJudge` always evaluates the sky.

## Play state

| Field | Meaning |
|---|---|
| `setting` | the current dials |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (setting, edits) |

## State transitions

`open` → set/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) | `failedCommit`
(open; the next accepted action returns to `open`). An ended level refuses every action (`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

Layers as (period, rotation, offset). `certifiedImpossible` is true for the three `cx` levels only. Every level
passes validation in the model; no start is solved.

| Id | Sky | Layers | Locked | Targets | Forbidden | Allow | Budget |
|---|---|---|---|---|---|---|---|
| `r03-g22-fx-small` | 8 × 7 | (2,2,1) (3,7,0) (4,5,3) | 0 | (5,2) (2,5) | (6,5) | 2 | 6 |
| `r03-g22-cx-parity` | 4 × 4 | (2,2,1) (2,3,1) | 0 | (2,2) | — | 1 | 3 |
| `r03-g22-cx-forbidden` | 4 × 4 | (2,2,1) (2,6,1) | 0 | (2,3) | (0,1) | 0 | 3 |
| `r03-g22-cx-strays` | 4 × 3 | (2,6,0) (2,5,1) | 0 | (3,1) | — | 0 | 3 |
| `r03-g22-pair` | 6 × 5 | (3,3,2) (4,2,2) | 0 | (4,0) (2,4) | (4,4) | 1 | 4 |
| `r03-g22-trio` | 9 × 8 | (2,2,0) (3,4,0) (5,7,3) | 0 | (8,2) (0,4) (3,7) | (6,5) (3,6) | 2 | 8 |
| `r03-g22-quad` | 10 × 9 | (2,5,0) (3,6,2) (2,0,0) (4,1,2) | 0, 2 | (4,0) (4,2) (4,6) | (9,0) (2,1) (2,3) | 2 | 8 |
| `r03-g22-locked` | 7 × 7 | (3,4,2) (2,5,0) (5,7,1) | 0, 1 | (4,1) (4,4) | (3,4) | 1 | 3 |
| `r03-g22-wide` | 12 × 12 | (2,6,0)(3,3,1)(4,7,0)(5,4,0) | — | (3,1)(2,3)(1,5)(0,7) | (2,2)(10,7)(11,7)(2,9) | 3 | 40 |
| `r03-g22-tight` | 3 × 4 | (2,1,0) (4,2,2) | 0 | (1,0) | (0,0) (2,0) | 0 | 1 |

| Id | Settings | Judgements (missing / forbidden / strays / solved) | Start judgement | Start moves | Farthest |
|---|---|---|---|---|---|
| `r03-g22-fx-small` | 768 | 760 / 1 / 6 / 1 | `missing:5.2` | 19 | 4 |
| `r03-g22-cx-parity` | 16 | 16 / 0 / 0 / 0 | `missing:2.2` | 8 | 2 |
| `r03-g22-cx-forbidden` | 16 | 8 / 8 / 0 / 0 | `forbidden:0.1` | 8 | 2 |
| `r03-g22-cx-strays` | 16 | 8 / 0 / 8 / 0 | `strays:1` | 8 | 2 |
| `r03-g22-pair` | 32 | 29 / 0 / 1 / 2 | `missing:4.0` | 10 | 2 |
| `r03-g22-trio` | 960 | 957 / 0 / 0 / 3 | `missing:8.2` | 20 | 4 |
| `r03-g22-quad` | 768 | 765 / 0 / 1 / 2 | `missing:4.0` | 19 | 4 |
| `r03-g22-locked` | 40 | 39 / 0 / 0 / 1 | `missing:4.1` | 11 | 2 |
| `r03-g22-wide` | 491,520 | — | `missing:3.1` | 38 | — |
| `r03-g22-tight` | 32 | 24 / 1 / 5 / 2 | `missing:1.0` | 10 | 2 |

(Physical judgements; `judge` reads `impossible` on every setting of the three `cx` levels.)

- Nearest solving settings (setting line, edits, shortest sequences): fx-small `2/1,0/1,2/1` (4, 24; `solved:2`, the
  only one); pair `3/2,1/0` and `3/2,7/0` (2, 2 each; `solved:1`); trio `2/0,2/2,6/1`, `2/0,5/1,6/1`, `2/0,7/2,6/1`
  (4, 24 each; `solved:0`); quad `5/0,0/2,0/0,3/0` and `5/0,0/2,0/0,5/0` (3, 6 each; `solved:2`); locked
  `4/2,5/0,0/1` (1, 1; `solved:0`); tight `1/0,2/3` (1, 1) and `1/0,6/1` (2, 2; both `solved:0`).
- `r03-g22-tight` shows every judgement kind: `1/0,2/3` `solved:0`; the start `1/0,2/2` `missing:1.0`; `1/0,4/0`
  `forbidden:0.0`; `1/0,1/2` `strays:1`.
- `r03-g22-wide` has no judgement digest (491,520 settings).
