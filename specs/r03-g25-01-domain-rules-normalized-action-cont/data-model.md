# Data model: R03-G25-01 — Geode Locksmith

Integers only. Interfaces: [contracts/geode-locksmith-core.md](contracts/geode-locksmith-core.md). Cells are
`HexCell` axial pairs (q, r), written `q.r`, ordered row-major (by r, then q); a cell's ring is its distance
max(|q|, |r|, |q + r|) from the core `0.0`. Rings are numbered 0 … R − 1 in code (ids `g1` … `gR`, ring index i
holding the cells at distance i + 1). A state is written `<turns>/<normal>/<offset>`, turns as digits innermost
first (for example `51/1/1`, `315/5/0`, `20/5/-1`).

## GeodeLocksmithLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `rings` | Int | R, 2 or 3 (`rings`) |
| `crystalQ`, `crystalR` | [Int] | equal lengths, 1 … 36 entries (`crystals`) |
| (crystals) | | every crystal at distance 1 … R, strictly increasing row-major (distinct), every ring 1 … R holding at least one (`crystalCells`) |
| `turns` | [Int] | R entries, each 0 … 5 (`turns`) |
| `cutNormal` | Int | 0 … 5 (`cutNormal`) |
| `cutOffset` | Int | −R … R (`cutOffset`) |
| `locked` | [Int] | sorted, distinct, each 0 … R − 1, at most R entries (`locked`) |
| `targetQ`, `targetR` | [Int] | equal lengths, 1 … 36 entries, strictly increasing row-major (`target`) |
| (target) | | every target cell at distance 1 … R (`targetCells`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start state) | | the stored turns and cut do not solve the level (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G25-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.
A ring holds at most 6k cells, so 36 crystals fill all three rings of R = 3; a level with R = 2 holds at most 18.

## GeodeLocksmithState (the puzzle state)

R turns 0 … 5, the cut's normal 0 … 5 and its offset −R … R. Locked rings keep their stored turns.

## Geode and cut

Ring index i holds the crystals at distance i + 1; at turn t each is `rotated(by: t)` ((q, r) → (−r, q + r) per
sixth-turn). Normals (index 0 … 5): (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1). The cut plane is
`HalfSpace(a: n.a, b: n.b, c: 0, d: offset + 1)`; a cell is on the cut's side when `isStrictlyInside` holds for
`GridPoint(x: q, y: r, z: 0)`, that is n·(q, r) ≤ offset. Bounds: 3 rings, 36 cells, 9,072 states.

## Judgement (decision 7)

The key (placed crystals on the cut's side, row-major); first target cell not in the key: `missing(cell)`; else first
key cell outside the target: `excess(cell)`; else `solved`. `judge` returns `impossible` on a
`certifiedImpossible` level; `physicalJudge` always evaluates the geometry.

## Edits (moves)

In this order: each free ring inside out, +1 then −1 (wrapping); the normal +1 then −1 (wrapping); the offset +1
then −1, each only when it stays within −R … R. So a state has 2 · free rings + 2 + (1 or 2) moves.

## Play state

| Field | Meaning |
|---|---|
| `state` | the current turns and cut |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (state, edits) |

## State transitions

`open` → turn/shift/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) |
`failedCommit` (open; the next accepted action returns to `open`). An ended level refuses every action
(`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

Crystals per ring at turn 0 and targets as `q.r`, row-major; `certifiedImpossible` is true for the three `cx` levels
only. Every level passes validation in the model; no start is solved. Only `r03-g25-solo` (ring index 0) and
`r03-g25-locked` (ring index 1) lock a ring.

| Id | R | Ring 1 | Ring 2 | Ring 3 | Start | Locked | Budget |
|---|---|---|---|---|---|---|---|
| `r03-g25-fx-small` | 2 | 0.-1 1.-1 | 2.-2 2.0 -2.1 | — | 51/1/1 | — | 6 |
| `r03-g25-cx-mass` | 2 | 0.-1 1.-1 | 2.-2 2.0 -2.1 | — | 51/1/1 | — | 4 |
| `r03-g25-cx-shape` | 2 | 1.0 | 2.-2 2.-1 | — | 00/0/0 | — | 4 |
| `r03-g25-cx-cleave` | 2 | 0.-1 -1.0 1.0 0.1 | 2.-2 -2.2 | — | 01/0/0 | — | 6 |
| `r03-g25-solo` | 2 | 1.-1 0.1 | 2.0 1.1 -1.2 | — | 20/5/-1 | 0 | 5 |
| `r03-g25-locked` | 2 | 0.-1 -1.0 -1.1 | 2.-2 -2.0 -2.2 0.2 | — | 00/2/0 | 1 | 5 |
| `r03-g25-plain` | 2 | 1.-1 1.0 0.1 | 0.-2 2.-2 2.0 -2.1 1.1 | — | 04/3/-1 | — | 8 |
| `r03-g25-deep` | 3 | 0.-1 1.-1 | 2.-2 2.-1 -2.1 | 1.-3 1.2 -3.3 0.3 | 315/5/0 | — | 8 |
| `r03-g25-wide` | 3 | 0.-1 -1.0 0.1 | 1.-2 2.-2 -1.-1 -2.0 -2.2 0.2 | 0.-3 1.-3 2.-3 -1.-2 -3.1 2.1 -3.3 -2.3 | 341/5/3 | — | 12 |
| `r03-g25-tight` | 2 | -1.0 0.1 | -2.0 1.1 -2.2 -1.2 | — | 13/0/1 | — | 1 |

Targets: fx-small `2.-1 -2.0 -1.0 -1.1`; cx-mass `1.0 -1.1 0.1`; cx-shape `2.-2 0.2`; cx-cleave `2.-2 -2.2`; solo
`2.0 0.1 1.1`; locked `2.-2 1.-1 -2.2 0.2`; plain `0.-2 1.-2 -2.0 -1.0 -1.1 -2.2`; deep `2.-1 3.-1 3.0 -1.1 0.1
0.3`; wide `0.-3 1.-3 2.-3 -1.-2 2.-2 1.-1 2.0 -1.1 0.1 2.1 -1.2 0.2`; tight `0.-2 -1.-1 0.-1 -2.1 -1.1`.

| Id | States | Judgements (missing / excess / solved) | Start judgement | Start moves | Farthest |
|---|---|---|---|---|---|
| `r03-g25-fx-small` | 1,080 | 1,071 / 8 / 1 | `missing:2.-1` | 8 | 12 |
| `r03-g25-cx-mass` | 1,080 | 1,080 / 0 / 0 | `missing:1.0` | 8 | 12 |
| `r03-g25-cx-shape` | 1,080 | 1,080 / 0 / 0 | `missing:2.-2` | 8 | 11 |
| `r03-g25-cx-cleave` | 1,080 | 960 / 120 / 0 | `missing:2.-2` | 8 | 11 |
| `r03-g25-solo` | 180 | 166 / 13 / 1 | `missing:2.0` | 6 | 9 |
| `r03-g25-locked` | 180 | 156 / 23 / 1 | `missing:1.-1` | 6 | 8 |
| `r03-g25-plain` | 1,080 | 1,062 / 17 / 1 | `missing:0.-2` | 8 | 12 |
| `r03-g25-deep` | 9,072 | 9,046 / 25 / 1 | `missing:2.-1` | 10 | 15 |
| `r03-g25-wide` | 9,072 | 9,062 / 9 / 1 | `missing:0.-3` | 9 | 18 |
| `r03-g25-tight` | 1,080 | 1,069 / 9 / 2 | `missing:0.-2` | 8 | 12 |

(Physical judgements; `judge` reads `impossible` on every state of the three `cx` levels.)

- Solving states (state, edits, shortest sequences): fx-small `43/2/1` (4, 12); solo `20/3/0` (3, 3); locked
  `10/4/0` (3, 3); plain `24/1/0` (5, 30); deep `335/3/1` (5, 30); wide `440/3/1` (6, 180); tight `12/0/1` (1, 1)
  and `12/0/0` (2, 2).
- Reachable within 0 … 12 edits on the fixture: 1, 9, 40, 118, 260, 457, 671, 855, 980, 1,046, 1,072, 1,079, 1,080.
- Fixture keys: the start `51/1/1` places ring 1 at `0.-1 -1.0` and ring 2 at `-1.-1 2.0 0.2` and lays open
  `-1.-1 0.-1 -1.0`; the solution `43/2/1` lays open exactly the target; `43/1/1` lays open the target and `-2.2`
  (`excess:-2.2`), the only excess cell of the fixture's 8 excess states.
- Counterexample facts: cx-mass reads 864 `missing:1.0` and 216 `missing:-1.1`; on cx-shape ring 2's two crystals
  stay adjacent under every turn, while the target's ring-2 cells are four apart; on cx-cleave every cut holding
  both target cells has offset ≥ 0 and holds at least one ring-1 crystal.
