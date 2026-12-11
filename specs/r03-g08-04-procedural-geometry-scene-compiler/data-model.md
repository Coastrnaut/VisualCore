# Data model: R03-G08-04

| Entity | Fields | Rules |
|---|---|---|
| `PrismPartKind` | frame, chamber, source, light, rings, cages | parts in that order; chambers in index order, sources and lights in packet order |
| `PrismColorRole` | frame, chamber, source, light, rings, cages | one role per kind; colours in spec clarification 5 |
| `PrismChamberRecord` | chamber, dial, seen | seen[p] = `seenPhase`; dial = setting.phases[chamber] |
| `PrismLightRecord` | packet, harmonic, numerators | numerators layers × lanes row-major = `readout`; each row sums to 4^layer |
| `PrismRingRecord` | packet, layer, lane, numerator, full | packet then bead order; full iff numerator = 4^layer |
| `PrismCageRecord` | trap, layer, lane, lit, packet | trap order; lit iff some packet's numerator > 0; packet the first such, −1 when dark |
| `PrismScenePart` | kind, index, role, mesh | mesh validates closed |
| `PrismSceneDetail` | tier, sphereSegments, bandSegments, capsuleSegments, bevelSegments | `table` of 4 rows (research D5) |
| `PhasePrismSceneError` | tier(Int), setting(reason:), budget(tier:vertices:), mesh(part:reason:) | reasonCode "r3-g08.scene"; conforms to `SceneBudgetFailure` |
| `PrismSceneSnapshot` | levelFingerprint, setting, tier, detailTier, parts, chambers, lights, rings, cages, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius, digest | immutable; digest per research D4; `detailTier ≥ tier` |
| `PrismSceneCache` | level, levelBuilds, chamberBuilds, sourceBuilds, lightBuilds | per row: frame, rings, cages; per (row, chamber, dial): chamber part; per (row, packet, harmonic): source part |

State: none persisted. A snapshot is recomputed from (level, setting, tier); the cache only memoizes meshes.
