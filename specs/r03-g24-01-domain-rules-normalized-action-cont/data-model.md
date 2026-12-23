# Data model: R03-G24-01 — Snowflake Foundry

Integers only. Interfaces: [contracts/snowflake-foundry-core.md](contracts/snowflake-foundry-core.md). Cells are
axial pairs (q, r), written `q.r`, ordered row-major (by r, then q). Dials are numbered 0 … 5 (ids `k1` … `k6`, dial
i deciding a cell with exactly i + 1 ice neighbours); a rule is written as six digits, dial 0 first.

## SnowflakeFoundryLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `mould` | [Int] | 6 entries d0 … d5, each 1 … 6, and every facet touches a mould cell (some cell has n·(q, r) = d) (`mould`) |
| `seedQ`, `seedR` | [Int] | equal lengths, 1 … 3 entries (`seeds`) |
| (seeds) | | every seed in the mould, strictly increasing row-major (distinct) (`seedCells`) |
| `ticks` | Int | 1 … 8 (`ticks`) |
| `dials` | [Int] | 6 entries, each 0 … 2 (`dials`) |
| `locked` | [Int] | sorted, distinct, each 0 … 5, at most 5 entries (`locked`) |
| `targetQ`, `targetR` | [Int] | equal lengths, 1 … 127 entries, strictly increasing row-major (`target`) |
| (target) | | every target cell in the mould and every seed a target cell (`targetCells`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start rule) | | the stored dials do not solve the level (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G24-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.

## SnowflakeFoundryRule (the puzzle state)

Six dial values 0 … 2 (0 inert, 1 freeze, 2 thaw). Locked dials keep their stored values.

## Mould and growth

Ring (index 0 … 5): (1, 0), (0, 1), (−1, 1), (−1, 0), (0, −1), (1, −1). Facets (ring order of their outward
normals), each `HalfSpace(a:b:c: 0, d: d + 1)`: 0 q ≤ d0; 1 q + r ≤ d1; 2 r ≤ d2; 3 −q ≤ d3; 4 −q − r ≤ d4;
5 −r ≤ d5. Mould cells: q in −d3 … d0, r in −d5 … d2, strictly inside the six planes. Growth: frame 0 is the seeds;
frame t + 1 from frame t: for every mould cell, k = ice neighbours in frame t (outside cells empty); k = 0 keeps;
dial k − 1 = 0 keeps, = 1 freezes an empty cell, = 2 thaws a non-seed ice cell. Bounds: 127 cells, 8 ticks, 6 dials.

## Judgement (decision 7)

Mould cells row-major: first target cell not in the final frame: `missing(cell)`; else first final ice cell outside
the target: `excess(cell)`; else `solved`. `judge` returns `impossible` on a `certifiedImpossible` level;
`physicalJudge` always evaluates the growth.

## Play state

| Field | Meaning |
|---|---|
| `rule` | the current dials |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (rule, edits) |

## State transitions

`open` → set/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) | `failedCommit`
(open; the next accepted action returns to `open`). An ended level refuses every action (`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

Seeds as `q.r`; dials as six digits; `certifiedImpossible` is true for the three `cx` levels only. Every level passes
validation in the model; no start is solved. Only `r03-g24-locked` locks dials (0 and 1).

| Id | Mould | Seeds | Ticks | Start | Locked | Target cells | Budget |
|---|---|---|---|---|---|---|---|
| `r03-g24-fx-small` | 2,3,3,2,3,3 | 0.0 1.1 | 4 | 100220 | — | 12 | 6 |
| `r03-g24-cx-symmetry` | 2,2,2,2,2,2 | 0.0 | 3 | 100000 | — | 2 | 4 |
| `r03-g24-cx-reach` | 2,3,3,2,3,3 | 0.0 1.1 | 2 | 100220 | — | 3 | 4 |
| `r03-g24-cx-twins` | 2,3,3,2,3,3 | 0.0 1.1 | 4 | 100220 | — | 3 | 6 |
| `r03-g24-solo` | 3,2,3,3,2,3 | 1.0 | 4 | 211122 | — | 15 | 5 |
| `r03-g24-locked` | 2,3,3,2,3,3 | 0.0 -1.2 | 4 | 101202 | 0, 1 | 19 | 3 |
| `r03-g24-plain` | 3,3,3,3,3,3 | -1.0 1.0 | 4 | 211121 | — | 31 | 6 |
| `r03-g24-thaw` | 3,3,2,3,3,2 | 1.-1 0.0 | 5 | 210122 | — | 15 | 5 |
| `r03-g24-wide` | 6,6,6,6,6,6 | 2.-2 -3.1 1.3 | 8 | 000000 | — | 66 | 40 |
| `r03-g24-tight` | 2,2,2,2,2,2 | 0.0 1.0 | 3 | 110222 | — | 13 | 1 |

Targets (row-major): fx-small `1.-3 -1.-2 1.-2 -1.-1 0.0 2.0 -2.1 0.1 1.1 -1.2 0.2 0.3`; cx-symmetry `0.0 1.0`;
cx-reach `0.-3 0.0 1.1`; cx-twins `-1.0 0.0 1.1`; every other target is the final ice of its solving rule below (the
level code builds it from that rule; the tests check it against the model's list).

| Id | Cells | Rules | Judgements (missing / excess / solved) | Start judgement | Start moves | Farthest |
|---|---|---|---|---|---|---|
| `r03-g24-fx-small` | 29 | 729 | 706 / 22 / 1 | `missing:1.-2` | 12 | 6 |
| `r03-g24-cx-symmetry` | 19 | 729 | 612 / 117 / 0 | `excess:0.-2` | 12 | 6 |
| `r03-g24-cx-reach` | 29 | 729 | 729 / 0 / 0 | `missing:0.-3` | 12 | 6 |
| `r03-g24-cx-twins` | 29 | 729 | 476 / 253 / 0 | `missing:-1.0` | 12 | 6 |
| `r03-g24-solo` | 29 | 729 | 636 / 92 / 1 | `missing:1.-3` | 12 | 6 |
| `r03-g24-locked` | 29 | 81 | 65 / 15 / 1 | `missing:0.1` | 8 | 4 |
| `r03-g24-plain` | 37 | 729 | 698 / 29 / 2 | `missing:0.-3` | 12 | 6 |
| `r03-g24-thaw` | 29 | 729 | 702 / 26 / 1 | `missing:-2.-1` | 12 | 6 |
| `r03-g24-wide` | 127 | 729 | 718 / 10 / 1 | `missing:0.-6` | 12 | 6 |
| `r03-g24-tight` | 19 | 729 | 657 / 70 / 2 | `missing:-1.0` | 12 | 6 |

(Physical judgements; `judge` reads `impossible` on every rule of the three `cx` levels.)

- Solving rules (rule, edits, shortest sequences): fx-small `112021` (4, 24); solo `100122` (3, 6); locked `100102`
  (2, 2); plain `100121` and `120121` (3, 6 each); thaw `102122` (3, 6); wide `112021` (5, 120); tight `110220` (1,
  1) and `111220` (2, 2).
- Reachable within 0 … 6 edits on the fixture: 1, 13, 73, 233, 473, 665, 729.
- Fixture frames: the start `100220` grows 2, 10, 15, 18, 18 cells over ticks 0 … 4; the solution `112021` grows 2,
  12, 11, 24, 12 (cells freeze and thaw; 17 cells are ice at some tick but not at the end).
- Counterexample facts: on cx-symmetry every rule's final ice is unchanged by a 60° rotation (q, r) → (−r, q + r);
  on the fixture's mould, seeds and 4 ticks, `-1.0` and `0.-1` are ice together or not at all under all 729 rules.
