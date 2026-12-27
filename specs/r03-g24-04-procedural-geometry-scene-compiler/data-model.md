# Data Model: R03-G24-04 — Snowflake Foundry scene

Planned entities; figures are the model's. Inputs come from `SnowflakeFoundryCore` unchanged: `SnowflakeFoundryLevel`
(six bounds 1 … 6, 1 … 3 seeds, 1 … 8 ticks, six dials with locks, target), `SnowflakeFoundryRule` (six values 0 … 2)
and `SnowflakeFoundryReadout` (cells, frames 0 … T, target, physical judgement).

## Scene (target `SnowflakeFoundryScene`)

| Entity | Fields | Rules |
|---|---|---|
| `…ScenePartKind` | mould, rim, studs, target, seeds, console, dial, clock, arms, ice, verdict (`String`) | scene order is `allCases`; raw values are the words of records and digests |
| `…SceneColorRole` | the same eleven names | one role per kind; the drawing maps it to the spec's colours |
| `…ScenePart` | kind, index, mesh, records, role | closed mesh; (kind, index) unique; index is the dial 0 … 5, else 0 |
| `…SceneIce` | cell, frozenAt, age | row-major, exactly `frames[tick]`; age = tick − frozenAt, 0 … 8 |
| `…SceneDetail` | tier, bevel, ball, rod segments, arm points, shoulderedSpires | rows 3,6,3,12,yes / 2,5,3,12,yes / 2,4,2,4,no / 1,3,2,4,no |
| `…SceneSnapshot` | fingerprint, rule, tick, tier, detailTier, parts, ice, verdict, readout, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius; derived recordsText, recordsDigest, digest | 14 … 16 parts at the last tick, 13 … 15 before; `verdict` nil before the last tick |
| `…SceneError` | tier, tick, rule(reason), budget(tier, vertices), mesh(part, reason) | reason code `r3-g24.scene`; order in contracts/scene.md §5 |
| `…ScenePartKey` | kind, index | key of the drawing's part table |
| `…SceneLayout` (internal) | origin, pitch, consoleNorth | the only place that turns bounds into world positions |
| `…SceneCache` | level, levelBuilds, partBuilds, `MeshCache(256)` | one level per cache; packed exact key |

Names carry the full prefix `SnowflakeFoundry`. Shapes, sizes and merge order: contracts/scene.md §3.

## What depends on what

| Part | Level | Row | Rule | Tick | Built |
|---|---|---|---|---|---|
| mould, studs, target, seeds, console | yes | no | no | no | with the row's level entry |
| rim | yes | yes | no | no | with the row's level entry |
| dial k | place, lock | yes | its value | no | `MeshCache`, code value |
| clock | T, place | no (key only: one build per row) | no | yes | `MeshCache`, code tick |
| arms, ice | place | yes | yes | yes | `MeshCache`, code rule number · 9 + tick |
| verdict | yes | yes | yes | last only | per snapshot |

Over the 310 witness edits at the last tick the dial changes 310 times, the ice 303, the arms 301, the verdict 253. No
edit changes another part.

## Gaps inside one part (least over all legal inputs)

| Pair | Gap | Pair | Gap |
|---|---|---|---|
| plinth to plinth | 0.0647 | tile to tile | 0.0448 P |
| wall bar to wall bar | 0.1578 (26,520 moulds) | tile to the dial's middle shape | 0.0374 P |
| arm to arm at one cell | 0.20 (12 points), 0.24 (4) | tile to lock bar | 0.0662 P |
| spire to spire | 0.6189 (at least 0.56, two radii) | pip to pip | 0.160 P |

In the solved frame a rod and its two corner balls run into each other on purpose. Its axis stops 0.05 short of each
ball's middle, so the two rods of a corner stay 0.0266 apart.

Between parts: plinth to the inner side of a wall 0.1678; pips to the northern tiles 0.0362 P. P is 1.2 … 3.36.

## Volumes (model)

| Quantity | Value |
|---|---|
| Scenes compared | 800 (last tick, four rows), 1,004 (row 3, every tick) |
| Parts at the last tick (scenes) | 16 (134), 15 (65), 14 (1: sf-058 start); at tick 0: 14 (170), 15 (28), 13 (2) |
| Row sums over 200 scenes | 2,249,058 / 1,911,962 / 1,506,650 / 1,270,482 vertices |
| Largest | sf-087 target 23,526 and 21,990 (rows 0, 1); sf-099 target 13,939 and 12,883 (rows 2, 3) |
| Least | sf-019 start 6,753 and 4,857 (rows 0, 2); sf-014 start 5,109 and 3,617 (rows 1, 3) |
| Rules bound | 54,101 / 51,945 / 30,573 / 29,057 vertices; 35,552 / 31,796 / 18,612 / 16,136 triangles; 342 arms |
| Largest curriculum frame | any tick: 75 ice cells, 163 arms (11,736 vertices on row 0); last tick: 124 arms, 8,928 vertices in one part |
| Cache keys on one row | every tick 5,335, at most 132 (sf-100); last ticks at most 26 |
| Cached bytes, every tick of one witness (32 per vertex, 12 per triangle) | one row: at most 19.0 MiB on rows 0 and 1, 9.0 MiB on rows 2 and 3 (sf-085); all four rows: 55.8 MiB and at most 528 entries (sf-100) |
| Distinct meshes behind all sweeps, with a cache per level | 10,842 with 6.87 million vertices |
| Of these: the 800 and 1,004 scenes; the witnesses' other rules, last tick | 10,216; 626 |
| Distinct meshes of the short sweep (contracts/scene.md §7) | 6,942 with 4.57 million vertices |
| Bounding radius | 4.99 … 10.67; inside one level it moves by at most 0.027, its centre by at most 0.359 in y |

The spec's draft stated 5,966 and 147 keys (27 at the last ticks). Those counts included arms parts that do not exist
and rules that a witness reaches twice; the figures above count distinct keys.
