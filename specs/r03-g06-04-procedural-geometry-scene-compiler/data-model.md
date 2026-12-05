# Data model: R03-G06-04

| Entity | Fields | Rules |
|---|---|---|
| `LockPartKind` | wheel, belt, pins, hub | parts ordered wheels (core outward), belts (geared wheels in wheel order), pins, hub |
| `LockColorRole` | wheel, belt, pins, hub | one role per kind; drawing colours in research D11 |
| `LockPinRecord` | pin, seam, spoke, delta, holds | level order; `holds` from `GradientLocksmithLock.judge` |
| `LockScenePart` | kind, index, role, mesh, hues | index: wheel w, geared wheel w (belt), 0 (pins, hub); hues: S values 0 … 11, wheels only, `hues[p] = shown(w, p)` |
| `LockSceneDetail` | tier, arcSteps, tubeSides, revolutionSegments, sphereSegments | `table` of 4 rows (research D6) |
| `GradientLocksmithSceneError` | tier(Int), offsets(wheel:reason:), budget(tier:vertices:), mesh(part:reason:) | reasonCode "r3-g06.scene"; conforms to `SceneMeshFailure` |
| `LockSceneSnapshot` | levelFingerprint, offsets, tier, detailTier, parts, pins, vertexCount, drawCalls, boundsCentre, boundsRadius, digest | immutable; digest per research D7; `detailTier ≥ tier` |
| `LockSceneCache` | level, levelBuilds, wheelBuilds | per row: hub, belts, pins; per (row, wheel, offset): ring; snapshots equal `compile` |

State: none persisted. A snapshot is recomputed from (level, offsets, tier); the cache only memoizes meshes.
