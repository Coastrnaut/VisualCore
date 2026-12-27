# Data Model: R03-G23-04 — Aurora Geode scene

Planned entities; counts are the model's. Inputs come from `AuroraGeodeCore` unchanged: `AuroraGeodeLevel` (width and
height 4 … 10, four cuts, 1 … 4 sources, locked indices, eight target masks), `AuroraGeodeSetting` (per source x, y,
aim) and `AuroraGeodeReadout` (facets present, exits per source and band, aurora masks, physical judgement).

## Scene (target `AuroraGeodeScene`)

| Entity | Fields | Rules |
|---|---|---|
| `AuroraGeodeScenePartKind` | ground, crystal, panes, lattice, target, source, fan, aurora, verdict (`String`) | scene order is `allCases`; raw values are the words of records and digests |
| `AuroraGeodeSceneColorRole` | the same nine names | one role per part kind; the drawing maps it to the spec's nine colours |
| `AuroraGeodeScenePart` | kind, index, mesh, records, role | mesh closed; records integers only; (kind, index) unique in a snapshot |
| `AuroraGeodeSceneSource` | index, x, y, aim, locked | the pose for R03-G23-05 (C8); equals the setting |
| `AuroraGeodeSceneDetail` | tier, bevel, ball, rod, small segments | rows 3,6,3,3 / 2,5,3,3 / 2,4,2,2 / 1,3,2,2 |
| `AuroraGeodeSceneSnapshot` | fingerprint, setting, tier, detailTier, parts, sources, verdict, readout, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius; derived recordsText, recordsDigest, digest | parts 9 … 22 (9 … 20 in the curriculum); drawCalls = parts; detailTier ≥ tier; vertexCount within the tier's budget; `verdict` and `judgement` differ only on a certified-impossible level |
| `AuroraGeodeSceneError` | tier, setting(reason), budget(tier, vertices), mesh(part, reason) | reason code `r3-g23.scene`; order of contracts/scene.md §4 |
| `AuroraGeodeScenePartKey` | kind, index | key of the drawing's part table |
| `AuroraGeodeSceneCache` | level, levelBuilds, partBuilds, `MeshCache(256)` | one level per cache; packed exact key (research D7) |

## Part contents

| Part | Shapes | Present | Depends on |
|---|---|---|---|
| ground 0 | disc of radius R = ½√(W² + H²) + 1.10, y 0 … 0.10, 48 segments | always | level |
| crystal 0 | exact slab, y 0.10 … 0.35, every edge cut by 1/16 | always | level |
| panes 0 | one bevelled box per present facet (4 … 8) | always | level, row |
| lattice 0 | one pin per interior point (at most 81) | always | level |
| target 0 | one glyph badge per target band (1 … 24) | always (a level has a target) | level |
| source i | ball or block, i + 1 pips | per source | row, i, point |
| fan i | three rods, three glyph badges, 0 … 3 corner beads | per source | row, i, point, aim |
| aurora k | per lit band a curtain and its glyph | mask k ≠ 0 | row, k, mask |
| verdict 0 | ring, hollow frame or solid diamond | always (Q3) | setting |

`fan i` is keyed with its index although its shapes do not use it: two sources never share a point, so nothing is lost
and a part key maps to one mesh.

## Placement constants

| Name | Value | Name | Value |
|---|---|---|---|
| light height | 0.65 | lane pitch | 0.30 |
| bed top, slab top | 0.10, 0.35 | bed margin | 1.10 |
| pane outward, y, thickness | 0.05 … 0.13, 0.10 … 0.55, 0.08 | pane length | edge − 0.08 |
| curtain outward, y | 0.36, 0.12 … 1.02 | curtain glyph | radius 0.12, depth 0.03, y 1.05 |
| target badge | outward 0.70, radius 0.12, depth 0.04, y 0.12 | rod | radius 0.03, from 0.28 to the exit |
| rod mark | middle of the rod, radius 0.10, depth 0.03, y 0.71 | corner bead | 0.07 on the exit point |
| ball, block | 0.20; 0.32 with bevel 0.04 | pips | 0.04 at y 0.95 + 0.10 k |
| solved ring | R − 0.14 … R − 0.04, y 0.10 … 0.16 | dark frame | 0.18 … 0.24, y 0.20 … 0.26, 4 segments |
| stray diamond | radius 0.16, depth 0.05, y 1.20 | camera | yaw 0, pitch 1.0 |

A target badge's centre height is 0.12: it stands on the bed (0.10 … 0.14).

## State transitions

A snapshot is a pure function of (level, setting, tier). Over the 311 witness edits:

| Edit | Changes | Never changes |
|---|---|---|
| turn (107) | the moved source's fan; perhaps aurora parts and the verdict | ground, crystal, panes, lattice, target, every source mark, other fans |
| step (204) | also the moved source's mark | the same without that mark |

Totals: fan 311, source 204, verdict 200, aurora in 290 edits (0 … 7 parts per edit: 21, 109, 82, 41, 31, 15, 11, 1).
A refused edit changes no setting and so no scene. A picture between two settings is made by R03-G23-05 from two
snapshots (Q5).

## Volumes (model)

| Quantity | Value |
|---|---|
| Focus scenes | 200 per row (100 starts, 100 targets) |
| Parts per scene (scenes) | 9 (5), 10 (19), 11 (16), 12 (2), 13 (19), 14 (35), 15 (12), 16 (19), 17 (23), 18 (29), 19 (16), 20 (5) |
| Largest | ag-077 target 12,563 (row 0); ag-098 target 8,457 / 8,003 / 5,095 (rows 1 … 3) |
| Least | ag-010 start 3,690 / 2,470 / 2,348 / 1,480 |
| Rules bound | 18,981 / 13,057 / 12,317 / 8,089 vertices, 22 parts, largest part 3,040 (panes) |
| Cache keys per row | 1,897 over the witnesses; at most 35 (ag-081), so 140 on four rows |
| Bed radius, bounding radius | 3.928 … 6.415; 3.964 … 6.443 |
| Snapshot memory at the rules bound | 1,538,208 bytes (row 0), 621,808 (row 3) at 64 per vertex and 12 per triangle |
