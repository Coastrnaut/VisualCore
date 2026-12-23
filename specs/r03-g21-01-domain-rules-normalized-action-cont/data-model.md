# Data model: R03-G21-01 — Phase Garden

Integers only. Interfaces: [contracts/phase-garden-core.md](contracts/phase-garden-core.md). Flowers are numbered
0 … n − 1; a gust value k ≥ 1 names flower k − 1, 0 is calm.

## PhaseGardenLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `periods` | [Int] | 2 … 4 entries (`flowers`), each 3 … 12 (`periods`) |
| `phases` | [Int] | one per flower, each 0 … period − 1 (`phases`) |
| `stamina` | [Int] | one per flower, each 0 … 6 (`stamina`) |
| `linkFrom`, `linkTo`, `linkNudge` | [Int] | 0 … 12 links, equal lengths, flowers, from ≠ to, nudge 1 … 3 (`links`) |
| | | sorted by (from, to, nudge), no (from, to) pair twice (`links`) |
| `loop` | Int | 2 … 8 (`loop`) |
| `gusts` | [Int] | exactly `loop` values, each 0 … n (`gusts`) |
| `locked` | [Int] | sorted, distinct, every slot 0 ..< loop, at most loop − 1 entries (`locked`) |
| `hold` | Int | 0 … 6 (`hold`) |
| `horizon` | Int | 1 … 120 (`horizon`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start run) | | the start loop is not `synced` (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G21-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.

## GustLoop (the puzzle state)

`values[s]`: the gust of slot s, 0 … n. A locked slot keeps its stored value.

## Run

Tick 0: the start phases, no bloom, lone counts 0. For t = 0 … horizon − 1: every phase + 1; the flower named by
`values[RingTurns.wrapped(t, count: loop)]` + 1 more; flowers with phase ≥ period bloom in index order; the cascade
takes blooms in bloom order, and for each, its links in stored order whose target has not bloomed this tick add the
nudge to the target, which blooms (and joins the end of the order) when it reaches its period; every bloomed flower
resets to 0; when fewer than n flowers bloomed, each bloomed flower's lone count + 1. Bounds: 120 ticks of 4 growth
steps, at most 4 blooms and 4 · 12 pushes per tick.

## Judgement (decisions 5 and 6)

Scanning ticks 1 … horizon: the first tick T on which all n flowers bloom is the sync; T + hold > horizon gives
`unsynced` at once. Before the sync, and at ticks T + 1 … T + hold, a lone bloom that brings a flower's lone count
above its stamina gives `wilted(tick, flower)` (the lowest index on that tick). At T + hold with no wilt: `synced(T)`.
No sync by the horizon: `unsynced`. `judge` returns `impossible` on a `certifiedImpossible` level before the run;
`physicalJudge` always runs.

## Play state

| Field | Meaning |
|---|---|
| `gusts` | the current loop |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (gusts, edits) |

## State transitions

`open` → set/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) | `failedCommit`
(open; the next accepted action returns to `open`). An ended level refuses every action (`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

Links as (from, to, nudge). `certifiedImpossible` is true for `r03-g21-cx-wilt` and `r03-g21-cx-late` only. Every
level passes validation in the model; no start syncs.

| Id | Periods | Phases | Stamina | Links (from, to, nudge) |
|---|---|---|---|---|
| `r03-g21-fx-small` | 8,12,9 | 0,0,1 | 1,1,0 | (1,2,1) |
| `r03-g21-cx-cascade` | 6,5 | 3,4 | 0,1 | (0,1,1) |
| `r03-g21-cx-wilt` | 3,3 | 0,2 | 1,0 | (0,1,1) |
| `r03-g21-cx-late` | 6,4 | 0,2 | 1,1 | (0,1,1) |
| `r03-g21-pair` | 5,9 | 0,0 | 0,2 | (1,0,2) |
| `r03-g21-trio` | 12,11,11 | 10,3,5 | 2,0,2 | (0,1,2) (2,0,3) |
| `r03-g21-quad` | 12,7,9,6 | 4,2,1,4 | 1,2,0,1 | (0,1,1) (0,2,2) |
| `r03-g21-locked` | 7,8,5 | 5,6,3 | 0,0,0 | (0,2,3) (2,0,3) |
| `r03-g21-wide` | 12,11,10,9 | 0,3,6,8 | 6,6,6,6 | (0,1,1) (1,2,2) (2,3,3) (3,0,1) |
| `r03-g21-tight` | 7,6 | 0,2 | 1,1 | (1,0,1) |

| Id | Loop | Start | Locked | Hold | Horizon | Budget | Loops / syncing | Start judgement |
|---|---|---|---|---|---|---|---|---|
| `r03-g21-fx-small` | 6 | 010101 | — | 4 | 24 | 6 | 4,096 / 68 | wilted:8:2 |
| `r03-g21-cx-cascade` | 2 | 00 | — | 1 | 6 | 3 | 9 / 1 | wilted:3:0 |
| `r03-g21-cx-wilt` | 2 | 00 | — | 2 | 8 | 3 | 9 / 0 | wilted:1:1 |
| `r03-g21-cx-late` | 2 | 00 | — | 3 | 6 | 3 | 9 / 0 | unsynced |
| `r03-g21-pair` | 3 | 201 | — | 2 | 30 | 4 | 27 / 2 | wilted:4:0 |
| `r03-g21-trio` | 4 | 1320 | — | 3 | 40 | 6 | 256 / 3 | wilted:5:1 |
| `r03-g21-quad` | 4 | 1103 | — | 2 | 48 | 8 | 625 / 9 | wilted:5:2 |
| `r03-g21-locked` | 5 | 22102 | 1, 3 | 2 | 40 | 6 | 64 / 16 | wilted:1:1 |
| `r03-g21-wide` | 8 | 00000000 | — | 6 | 120 | 40 | 390,625 | wilted:43:3 |
| `r03-g21-tight` | 3 | 102 | — | 4 | 9 | 1 | 27 / 5 | wilted:8:1 |

- Nearest syncing loops: fx-small `020202` (3 edits, 6 sequences); cx-cascade `22` (2, 2); pair `220` and `222`
  (2 each); trio `1110` (2, 2 sequences); quad `0202`, `2002`, `2200` (3 each, 6 sequences); locked `02102` (1 edit);
  tight `100` and `101` (synced:4, 1 edit each).
- `r03-g21-tight` shows every judgement kind: `100` synced:4; `002` wilted before any sync; `222` syncs at tick 5
  and wilts in the hold (wilted:8:1); `112` syncs at tick 8, too late for the hold of 4 (unsynced); `000` never
  syncs by the horizon (unsynced).
- `r03-g21-wide` has no judgement digest (390,625 loops).
