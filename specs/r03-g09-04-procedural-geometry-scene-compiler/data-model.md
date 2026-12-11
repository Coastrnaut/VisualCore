# Data model: R03-G09-04

| Entity | Fields | Rules |
|---|---|---|
| `PolarPartKind` | frame, disk, rim, lens, gates, shards | parts in that order; lenses in index order |
| `PolarColorRole` | frame, disk, rim, lens, gates, shards | one role per kind; colours in spec clarification 5 |
| `PolarRimRecord` | radii, crests | radii = `PolarWaveglassRim.radii` (24); crests = `readout.crests` (ascending) |
| `PolarLensRecord` | lens, petals, amplitude, twist, petalsAdjustable, amplitudeAdjustable, twistAdjustable | dials = the setting; flags from the level (allowed count > 1; `twistAdjustable`) |
| `PolarGateRecord` | gate, spoke, lo, hi, radius, crest, holds | gate order; radius = radii[spoke]; holds iff crest and lo ≤ radius ≤ hi |
| `PolarShardRecord` | shard, sector, lo, hi, low, high, crossed | shard order; low … high = `readout.sweeps[shard]`; crossed iff low ≤ hi and lo ≤ high |
| `PolarScenePart` | kind, index, role, mesh | mesh validates closed |
| `PolarSceneDetail` | tier, samples, tubeSides, sphereSegments, capsuleSegments, bevelSegments | `table` of 4 rows (research D5) |
| `PolarWaveglassSceneError` | tier(Int), setting(reason:), budget(tier:vertices:), mesh(part:reason:) | reasonCode "r3-g09.scene"; conforms to `SceneBudgetFailure` |
| `PolarSceneSnapshot` | levelFingerprint, setting, tier, detailTier, parts, rim, lenses, gates, shards, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius, digest | immutable; digest per research D4; `detailTier ≥ tier` |
| `PolarSceneCache` | level, levelBuilds, lensBuilds, rimBuilds | per row: frame, gates, shards; per (row, lens, dials): lens part; per snapshot: disk and rim |

State: none persisted. A snapshot is recomputed from (level, setting, tier); the cache only memoizes meshes.
