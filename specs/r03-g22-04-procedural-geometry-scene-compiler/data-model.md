# Data Model: R03-G22-04 — Moire Observatory scene

Inputs come unchanged from `MoireObservatoryCore`: `MoireObservatoryLevel`, `MoireSetting`, and the readout, stars and
judgements of `MoireObservatorySky`.

## Shared (VisualCoreScenes)

| Entity | Rule |
|---|---|
| `MeshOutline.star(points:outer:inner:)` | 2 · points corners from π ÷ 2, radii outer and inner in turn; points at least 2 |

## Scene

| Entity | Fields | Rules |
|---|---|---|
| `MoirePartKind` | board, frame, marks, field, grating, dial, stars, tally, verdict | raw values are the record words; scene order is `allCases` |
| `MoireColorRole` | the same nine | one role per kind |
| `MoireSceneDetail` | tier; bevel, sphere, capsule, ring, arc, bead segments | rows 3, 6, 3, 24, 6, 3 / 2, 5, 3, 24, 4, 3 / 2, 4, 2, 12, 3, 2 / 1, 3, 2, 12, 2, 2 |
| `MoireGratingLine` | first, last, count | one per value a·x + b·y taken by a lit point; ascending; count at least 1; first = last when count is 1 |
| `MoireDialPlace` | layer, dial, centre, radius | 2 n entries, layer order, rotation before offset; radius 0.40 P; centre on the console's face, z = 0; locked layers are listed too |
| `MoireScenePart` | kind, index, mesh, records, role | (kind, index) unique; mesh closed; at most 13,608 vertices |
| `MoireSceneSnapshot` | fingerprint, setting, tier, detailTier, parts, gratings, dials, verdict, readout, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius; recordsText, recordsDigest, digest | detailTier at least tier; drawCalls = number of parts, 9 … 15; bounds depend on the level only |
| `MoireObservatorySceneError` | tier, setting(reason), budget(tier, vertices), mesh(part, reason) | reason code `r3-g22.scene` |
| `MoirePartKey` | kind, index | key of the GPU copies |
| `MoireSceneCache` | level, levelBuilds, partBuilds | one level; keys of contract §6 |

`verdict` is the text of `physicalJudge`, nil for too many strays. `judgement` is the text of `judge`, which can be
`impossible` on a certified level.

## Part contents

| Part | Shapes in order | Present |
|---|---|---|
| board | sky board, console board, foot | always |
| frame | 4 posts, then per layer 4 rails (two level, two upright) | always |
| marks | a ring per target, a four-cornered frame per forbidden point | always |
| field | one post per point, row by row from y = 0 | always |
| grating k | bars in ascending a·x + b·y; balls in the readout's order; tag | always; tag only when the layer lights nothing |
| dial k | rotation ring, needle, offset ring, glyph, lock mark | always |
| stars | per star the mast, then its cap | at least one star |
| tally | one pip per allowed stray, then the diamond when exceeded | allowance or strays above 0 |
| verdict | four rods, or one round hoop, or one four-cornered hoop | unless too many strays |

## States and changes

A snapshot has no state of its own. One edit of layer k may change only grating k, dial k, field, stars, tally and
verdict. A cache moves through: empty → level parts of a row built → parts added per key → oldest removed at 256 entries
or 32 MiB. A call refused for bad input changes nothing; parts built before a `.mesh` or `.budget` refusal may stay,
since each is right for its key.

## Fixtures

| Level | Used for |
|---|---|
| `r03-g22-fx-small` | records text; one-point line; replay of four edits |
| `r03-g22-cx-parity` | certified level: judgement `impossible`, verdict `missing:2.2` |
| `r03-g22-cx-forbidden`, `r03-g22-cx-strays`, `r03-g22-pair`, `r03-g22-trio`, `r03-g22-quad`, `r03-g22-tight` | kinds, counts, refusals |
| `r03-g22-locked` | "locked <k>" and the cube mark |
| `r03-g22-wide` | 12 × 12 with four layers; two forbidden points side by side |
| `r03-g22-empty` (new) | a layer that lights nothing; 2 × 2 |
| `r03-g22-full` (new) | 72 stars; nine tally slots |
| mo-061 at `0/0,0/0,6/2`, mo-019 at `2/1,0/0` | forbidden and strays verdicts |
