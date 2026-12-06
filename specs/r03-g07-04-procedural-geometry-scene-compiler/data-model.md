# Data model: R03-G07-04

| Entity | Fields | Rules |
|---|---|---|
| `FountainPartKind` | basin, fountain, crowns, lids, emitter, pump | parts in that order; emitters in slot order |
| `FountainColorRole` | rim, fountain, crowns, lids, emitter, pump | one role per kind; colours in research D11 |
| `FountainCrownRecord` | crown, ring, low, high, height, passed | crown order; height and passed from `judge` |
| `FountainLidRecord` | lid, first, last, ceiling, touched | lid order; touched iff a `lidContact(lid:ring:)` names it |
| `FountainScenePart` | kind, index, role, mesh | index: slot for emitters, else 0; mesh validates closed |
| `FountainSceneDetail` | tier, revolutionSegments, sphereSegments, bevelSegments | `table` of 4 rows (research D7) |
| `BesselFountainSceneError` | tier(Int), setting(reason:), budget(tier:vertices:), mesh(part:reason:) | reasonCode "r3-g07.scene"; conforms to `SceneBudgetFailure` |
| `FountainSceneSnapshot` | levelFingerprint, setting, tier, detailTier, parts, heights, crowns, lids, pump, pumpUsed, vertexCount, drawCalls, boundsCentre, boundsRadius, digest | immutable; digest per research D8; `detailTier ≥ tier` |
| `FountainSceneCache` | level, levelBuilds, emitterBuilds, pumpBuilds, fountainBuilds | per row: basin, crowns, lids, stands; per (row, slot, term): emitter; per (row, used): pump |

State: none persisted. A snapshot is recomputed from (level, setting, tier); the cache only memoizes meshes.
