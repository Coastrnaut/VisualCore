# Data Model: R03-G21-04 — Phase Garden scene

All entities are installed as described (reconciled 2026-12-26: lifts `f622e65c3`, scene `e25067fa0`, drawing
`e4068247a`); counts are the model's, reproduced by the installed code (`probe-r2`).
Inputs come from `PhaseGardenCore` unchanged: `PhaseGardenLevel` (flowers n = 2 … 4 with periods, phases, stamina;
loop L; horizon H; locked slots ≤ L − 1; links with nudges; hold), `GustLoop` (L values 0 … n), and
`PhaseGardenRun.readout` (per tick phases, bloom list in cascade order, lone counts; physical judgement).

## Shared (VisualCoreScenes)

| Entity | Fields | Rules |
|---|---|---|
| `BeadShape` | `.sphere(radius, segments)`, `.cube(edge, bevel, segments)`, `.badge(outline, depth)` | as its builder |
| `Mesh.beads(at:shapes:)` | centres, shapes | ≥ 1 bead, equal counts, finite centres; merged in index order |
| `SpokeLayout.point` | centre, radius, spoke, count, y | θ = 2π spoke ÷ max(count, 1); (x + r sin θ, y, z − r cos θ) |

## Scene (PhaseGardenScene)

| Entity | Fields | Validation and invariants |
|---|---|---|
| `BloomPartKind` | ground, loop, pollen, flower, trail, cursor, verdict (`String` raw values, the record words) | scene order is `allCases`; cache kind code loop 0, flower 1, trail 2 |
| `BloomColorRole` | ground, loop, pollen, flower, trail, cursor, verdict | one role per part kind; the drawing maps it to the spec's seven colours |
| `BloomSceneDetail` | tier, bevel, sphere, capsule, ring, arc, bead segments | rows 3,6,3,24,6,3 / 2,5,3,24,4,3 / 2,4,2,12,3,2 / 1,3,2,12,2,2 (ring segments multiples of 12) |
| `BloomScenePart` | kind, index, mesh, records, role | mesh closed and non-degenerate; records integers only |
| `BloomFlowerRecord` | flower, phase, lone, stamina, bloom (`c`, `l` or none), text | `<phase>,<lone>/<stamina>[c\|l]` |
| `BloomTrailRecord` | flower, phases (H + 1), blooms (H + 1 of `.`, `c`, `l`), text | tick 0 is `.`; `c` iff all n bloomed into t |
| `BloomSceneSnapshot` | fingerprint, gusts, tick, tier, detailTier, parts, trails, flowers, verdict, readout, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius, recordsText, recordsDigest, digest | parts 7 … 13; drawCalls = parts; vertexCount ≤ the tier's budget; detailTier ≥ tier |
| `PhaseGardenSceneError` | tier, tick, gusts(reason), budget(tier, vertices), mesh(part, reason) | reason code "r3-g21.scene"; validation order of research D5 |
| `BloomPartKey` | kind, index | drawing key; unique within a snapshot |
| `BloomSceneCache` | level, levelBuilds, partBuilds, MeshCache(256), intern table | an intern id names one record until the reset; table and cache are cleared together at 4,096 ids |

## Part contents (shapes; research D2)

| Part | Shapes | Present when |
|---|---|---|
| ground | bed band (48 segments) | always |
| loop | dial sector ring (L sectors), a glyph badge per gusting slot, a dial mark per slot (sphere free, cube locked) | always |
| pollen | per link a capsule and `nudge` spheres | links ≥ 1 |
| flower k | stem capsule, petal sector ring (P_k), glyph tag, corolla band (bloomed at s), pip sector ring (S_k ≥ 1) | always |
| trail k | `Mesh.beads`: H + 1 beads (sphere, cube or badge) | always |
| cursor | tick ring band (top 0.19, above the verdict rings' 0.16), slot pointer sphere | always |
| verdict | sync ring (+ hold ring when hold > 0), or the square wilt frame | synced or wilted |

## State transitions

A snapshot is a pure function of (level, gusts, tick, tier). An edit of one free slot changes the loop part and, via
the readout, every trail and usually every flower (cascade coupling): 311 witness edits change loop 311, trail 311,
flower 307, verdict 193, ground/pollen/cursor 0. A tick change changes flower, cursor and possibly verdict; trails
and loop are reused from the cache.

## Volumes (model)

200 focus scenes per row; 1,696 tick scenes at row 3; 411 witness loops; parts 7 (1), 8 (39), 10 (43), 11 (117) per
focus scene; largest 9,887 vertices (pg-096 target, row 0), least 1,237 (pg-017 start, row 3); rules bound 39,426 (row
0); 2,245 cache keys per row over the witnesses (≤ 38 per level); memory research D12.
