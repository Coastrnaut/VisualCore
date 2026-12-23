# Data model: R03-G23-01 — Aurora Geode

Integers only. Interfaces: [contracts/aurora-geode-core.md](contracts/aurora-geode-core.md). Sources are numbered
0 … n − 1 (ids `s0` … `s3`); points are lattice points (x, y) with 0 ≤ x ≤ W, 0 ≤ y ≤ H; interior points are
ordered row-major (by y, then x). Compass indices 0 … 7 name directions and facets: E, NE, N, NW, W, SW, S, SE.

## AuroraGeodeLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `width`, `height` | Int | each 4 … 10 (`size`) |
| `cuts` | [Int] | 4 entries (NE, NW, SW, SE), each 0 … min(W, H) − 2, and every side of positive length: W − NW − NE ≥ 1, W − SW − SE ≥ 1, H − NW − SW ≥ 1, H − NE − SE ≥ 1 (`cuts`) |
| `sourceX`, `sourceY`, `aims` | [Int] | equal lengths, 1 … 4 entries (`sources`) |
| `aims` | [Int] | each 0 … 7 (`aims`) |
| `sourceX`, `sourceY` | [Int] | every point strictly inside the crystal (`positions`) |
| (points) | | pairwise distinct (`collision`) |
| `locked` | [Int] | sorted, distinct, every source 0 ..< n, at most n − 1 entries (`locked`) |
| `targets` | [Int] | 8 entries by compass index, each 0 … 7, 0 on every absent facet, at least one non-zero (`targets`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start setting) | | the stored setting is not `solved` (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G23-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.

## AuroraGeodeSetting (the puzzle state)

One `AuroraGeodeSource` (x, y, aim) per source, in source order. A locked source keeps its stored values.

## Crystal

Compass (index 0 … 7): (1, 0), (1, 1), (0, 1), (−1, 1), (−1, 0), (−1, −1), (0, −1), (1, −1). Facets (present ones in
compass order), each a `HalfSpace(a:b:c: 0, d:)`: 0 E x ≤ W; 1 NE x + y ≤ W + H − cut NE (cut > 0); 2 N y ≤ H; 3 NW
−x + y ≤ H − cut NW (cut > 0); 4 W −x ≤ 0; 5 SW −x − y ≤ −cut SW (cut > 0); 6 S −y ≤ 0; 7 SE x − y ≤ W − cut SE
(cut > 0). Interior: lattice points with every slack positive. Band b (0 … 2) of a source aimed a runs along
compass[(a + b − 1) mod 8]; its exits are `HalfSpace.firstExits` over the present facets. Aurora: per compass index
the mask of bands received (bit b). Bounds: 81 interior points, 12 bands, 8 facets, |d| ≤ 20.

## Judgement (decision 7)

Facets in compass order, bands 0 … 2: first target band not received: `dark(facet, band)`; else first band received
outside the target: `stray(facet, band)`; else `solved`. `judge` returns `impossible` on a `certifiedImpossible`
level; `physicalJudge` always evaluates the crystal.

## Play state

| Field | Meaning |
|---|---|
| `setting` | the current sources |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (setting, edits) |

## State transitions

`open` → turn/step/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) |
`failedCommit` (open; the next accepted action returns to `open`). An ended level refuses every action
(`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

Sources as `x.y/aim`; targets as `facet:mask` (all others 0); cuts as NE, NW, SW, SE. `certifiedImpossible` is true
for the three `cx` levels only. Every level passes validation in the model; no start is solved. No level locks a
source except `r03-g23-locked` (source 0).

| Id | Crystal | Cuts | Sources | Targets | Budget |
|---|---|---|---|---|---|
| `r03-g23-fx-small` | 5 × 4 | 0,0,2,2 | 3.3/2, 3.1/5 | 2:3 4:2 5:7 6:4 | 6 |
| `r03-g23-cx-opposite` | 5 × 4 | 0,0,2,2 | 2.2/0 | 0:2 4:2 | 3 |
| `r03-g23-cx-spill` | 5 × 4 | 0,0,2,2 | 3.2/0 | 5:7 | 3 |
| `r03-g23-cx-collide` | 5 × 4 | 0,0,2,2 | 2.1/0, 4.3/4 | 0:5 2:7 4:4 6:1 7:3 | 6 |
| `r03-g23-solo` | 6 × 5 | 1,0,0,2 | 2.4/0 | 0:1 1:2 2:4 7:1 | 5 |
| `r03-g23-locked` | 6 × 5 | 0,2,0,0 | 5.1/5 (locked), 4.3/5 | 2:7 3:4 4:1 6:6 | 3 |
| `r03-g23-plain` | 4 × 4 | 0,0,0,0 | 2.3/4, 1.2/6 | 0:7 2:2 4:4 | 6 |
| `r03-g23-bevels` | 6 × 6 | 2,1,2,1 | 5.1/6 | 3:1 4:2 5:6 6:4 | 4 |
| `r03-g23-wide` | 10 × 10 | 3,2,3,2 | 6.8/6, 5.4/6, 7.1/1, 7.2/3 | 0:3 1:6 2:6 3:4 4:3 5:4 6:1 7:2 | 40 |
| `r03-g23-tight` | 4 × 4 | 1,0,0,0 | 1.2/7 | 0:1 1:2 2:6 | 1 |

| Id | Interior | Settings | Judgements (dark / stray / solved) | Start judgement | Start moves | Farthest |
|---|---|---|---|---|---|---|
| `r03-g23-fx-small` | 10 | 5,760 | 5,736 / 22 / 2 | `dark:4.1` | 23 | 6 |
| `r03-g23-cx-opposite` | 10 | 80 | 80 / 0 / 0 | `dark:4.1` | 14 | 3 |
| `r03-g23-cx-spill` | 10 | 80 | 77 / 3 / 0 | `dark:5.0` | 14 | 3 |
| `r03-g23-cx-collide` | 10 | 5,760 | 5,760 / 0 / 0 | `dark:0.0` | 21 | 7 |
| `r03-g23-solo` | 19 | 152 | 148 / 3 / 1 | `dark:0.0` | 12 | 4 |
| `r03-g23-locked` | 19 | 144 | 142 / 1 / 1 | `dark:2.0` | 15 | 4 |
| `r03-g23-plain` | 9 | 4,608 | 4,468 / 138 / 2 | `dark:0.0` | 22 | 6 |
| `r03-g23-bevels` | 23 | 184 | 183 / 0 / 1 | `dark:3.0` | 10 | 5 |
| `r03-g23-wide` | 73 | — | — | `dark:0.0` | 55 | — |
| `r03-g23-tight` | 9 | 72 | 68 / 3 / 1 | `dark:0.0` | 12 | 3 |

(Physical judgements; `judge` reads `impossible` on every setting of the three `cx` levels.)

- Nearest solving settings (setting line, edits, shortest sequences): fx-small `3.1/3,2.1/5` and `2.1/5,3.1/3` (4,
  24 each); solo `3.2/1` (3, 6); locked `5.1/5,3.4/2` (2, 2); plain `3.2/0,2.1/2` (4, 24) and `2.1/2,3.2/0` (6, 540);
  bevels `4.2/4` (2, 2); tight `1.2/1` (1, 1).
- Reachable within 0 … 6 edits on the fixture: 1, 24, 223, 1,038, 2,764, 4,878, 5,760. The largest move count over
  the fixture's reachable settings is 26.
- `r03-g23-tight` shows every physical judgement kind: `1.2/1` `solved`; the start `1.2/7` `dark:0.0`; `2.3/1` and
  `3.2/2` `stray:1.0`; `3.1/2` `stray:4.2`.
- `r03-g23-wide` has no judgement digest (more than 8,192 settings).
