# Data Model: R03-G02-04

- **`ClockPartKind`**: `path`, `gear`, `node`, `volume`, `particle`. The raw values are the digest's kind names.
- **`ClockColorRole`**: `path`, `gear`, `node`, `volume`, `particle`.
- **`ClockScenePart`**: kind, index, role, mesh and `degenerate` (true only for a path whose points merge to fewer than
  3; its mesh is then a sphere of the marker radius).
  - The index is less than the count of its kind in the level (0 for path and particle).
  - The mesh validates closed.
- **`ClockDetail`**: tier, pathSides, ringSegments, ringSides and sphereSegments. `table` has 4 rows (research D2).
- **`ClockSceneSnapshot`**: levelFingerprint, settings, tick (0 … 511), tier, detailTier, parts, vertexCount, drawCalls
  and digest.
  - Parts are ordered path, gears, nodes, volumes, particle.
  - detailTier is at least tier.
- **`ClockSceneCache`**: the level, the level parts per detail row, the path per setting, and the counters levelBuilds
  and pathBuilds. It holds one level.
- **`RippleClockworkSceneError`**: `settings(String)`, `tier(Int)`, `tick(Int)`, `budget(tier:vertices:)` and
  `mesh(part:reason:)`. Its `reasonCode` is `"r3-g02.scene"`.

**State.** Snapshots are immutable values. The drawing holds GPU copies keyed by part (kind, index) and mesh digest:
`empty` → `built` (setup or first render) → `released` (memory warning, context loss, teardown) → `built` on the next
render. A failure moves it to `failed(reason)`, in which it draws only the clear colour.
