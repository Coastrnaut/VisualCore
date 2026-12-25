# Data model: R03-G10-04

| Entity | Fields | Rules |
|---|---|---|
| `GardenPartKind` | frame, membrane, wall, seeds, sockets, thorns | parts in that order; membranes in bed order, walls in wall order |
| `GardenColorRole` | frame, membrane, wall, seed, socket, thorn | one role per kind; colours in spec clarification 5 |
| `GardenBedRecord` | bed, left, right, mode, amplitude, modeAdjustable | = `readout.beds[bed]`; flag `allowedModes.count > 1` |
| `GardenWallRecord` | wall, position, adjustable | position = `setting.walls[wall]`; flag `allowedPositions.count > 1` |
| `GardenSeedRecord` | seed, position, place, height, lo, hi, inSocket | place = `readout.places[seed].text`; height = `readout.heights[seed]`; inSocket iff lo ≤ height ≤ hi |
| `GardenThornRecord` | thorn, seed, lo, hi, low, high, snagged | low … high = `readout.sweeps[thorn]`; snagged iff low ≤ hi and lo ≤ high |
| `GardenScenePart` | kind, index, role, mesh | mesh validates closed |
| `GardenSceneDetail` | tier, stripSides, sphereSegments, capsuleSegments, bevelSegments | `table` of 4 rows (research D5) |
| `StandingWaveGardenSceneError` | tier(Int), setting(reason:), budget(tier:vertices:), mesh(part:reason:) | reasonCode "r3-g10.scene"; conforms to `SceneBudgetFailure` |
| `GardenSceneSnapshot` | levelFingerprint, setting, tier, detailTier, parts, beds, walls, seeds, thorns, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius, digest | immutable; digest per research D4; `detailTier ≥ tier` |
| `GardenSceneCache` | level, levelBuilds, membraneBuilds, wallBuilds | per row: frame, sockets, thorns; per (row, bed, left, right, mode): membrane; per (row, wall, position): wall; per snapshot: seeds |
| `MinimumSpan` (VisualCoreScenes) | — | `widened(low:high:minimumLength:)`: centre (low + high) ÷ 2, half max((high − low) ÷ 2, minimumLength ÷ 2) |
| `Mesh.dialMark` (VisualCoreScenes) | — | sphere when adjustable, else a bevelled cube translated to the centre |

State: none persisted. A snapshot is recomputed from (level, setting, tier); the cache only memoizes meshes.
