# Data Model: R03-G25-04 — Geode Locksmith scene

Date: 2026-12-27. Corrected at tasks, 2026-12-27: bytes of one snapshot (K1), dense level (K4). Planned entities. Inputs
come from `GeodeLocksmithCore` unchanged: `GeodeLocksmithLevel`, `GeodeLocksmithState`, `GeodeLocksmithReadout`,
`GeodeLocksmithJudgement`.

## Entities (target `GeodeLocksmithScene`)

| Entity | Fields | Rules |
|---|---|---|
| `GeodeLocksmithScenePartKind` | geode, druse, seats, shell, crystals, cut, verdict, fault | scene order is `allCases`; raw values are the words of the records |
| `GeodeLocksmithSceneColorRole` | the same eight names | one role per kind |
| `GeodeLocksmithScenePart` | kind, index, mesh, records, role | mesh closed; records integers and fixed words; (kind, index) unique |
| `GeodeLocksmithSceneRing` | index, turn, locked | equals the setting and the level |
| `GeodeLocksmithSceneDetail` | tier, druseCrystals, bevelLevel, ballSegments | (96, 2, 4), (72, 1, 3), (48, 0, 3), (24, 0, 3) |
| `GeodeLocksmithSceneSnapshot` | fingerprint, setting, tier, detailTier, parts, rings, cutNormal, cutOffset, verdict, readout, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius; derived recordsText, recordsDigest, digest | 9 … 12 parts; drawCalls = parts; detailTier ≥ tier; `verdict` and `judgement` disagree only on a certified-impossible level |
| `GeodeLocksmithSceneError` | tier, setting(reason), budget(tier, vertices), mesh(part, reason) | reason code `r3-g25.scene`; order of contract §4 |
| `GeodeLocksmithScenePartKey` | kind, index | key of the drawing's part table |
| `GeodeLocksmithSceneCache` | level, levelBuilds, partBuilds | one level per cache; 256 keyed parts |
| `GeodeLocksmithSceneCrystals` (internal) | four shapes, three bevel levels | twelve exact solids, immutable |

Target `GeodeLocksmithExperience`: `GeodeLocksmithGeometryDrawing` (snapshot, colours, `PartMeshDrawing`,
failureReason).

## Parts

| Part | Present | Depends on | Built |
|---|---|---|---|
| geode 0, druse 0, seats 0 | always | level (druse: and row) | once per row |
| shell i | per ring | row, i, turn | once per key |
| crystals i | per ring | row, i, turn, kept bits | once per key |
| cut 0 | always | normal, offset | once per key |
| verdict 0 | always | judgement kind | per snapshot |
| fault 0 | unless solved | judgement kind and cell | per snapshot |

A ring turn changes that ring's shell and crystals, and possibly verdict and fault. A cut edit changes the cut and
possibly crystals, verdict and fault. Geode, druse and seats never change on one level.

## States of a cell

| Cell | Seat | Crystal | Shown as |
|---|---|---|---|
| matched | yes | kept | hexagon around a standing crystal |
| missing | yes | none or cleaved | empty hexagon, or a stub in it |
| excess | no | kept | standing crystal on bare floor |
| idle | no | none or cleaved | bare floor or a stub |

## Limits

| Quantity | Limit | Largest in the curriculum |
|---|---|---|
| parts, draw calls | 12 of 32 | 12 |
| vertices per scene, rows 0 … 3 | 17,112 / 14,664 / 10,488 / 9,336 | 10,311 / 8,499 / 6,099 / 4,947 |
| largest part | 5,184 (36 seats) | — |
| crystals, seats | 36, 36 | 19, 14 |
| cuts of one solid | 30 of 64 | 30 |
| keyed parts per level, all rows | 256 | 84 (stored witnesses) |
| bytes of one snapshot at the rules bound (`Mesh.byteSize`: 32 per vertex, 12 per triangle) | 659,904 / 355,776 on rows 0 / 3 | — |

## Life of a snapshot

compiled → (drawn: GPU copies in one context) → (released on a memory warning or context loss, rebuilt from the same
value) → dropped. It is never changed. A failure leaves the snapshot intact and the drawing on the black clear.

## Fixtures

| Fixture | Use |
|---|---|
| ten kernel levels `r03-g25-…` as literals | refusals, counts, impossible levels, fingerprints |
| the 100 stored levels with witnesses | sweeps, steps, cache |
| gl-001, 021, 041, 061, 081 at target, tier 0 | pinned scene digests ("RECORD" first) |
| gl-088 target | step-down, compile time |
| gl-015, gl-001, gl-002 | counterexamples 1, 2, 3 |
| a level of 36 crystals and 36 targets, no lock, start `000/2/0`, test side | dense geode (contract §7) |
