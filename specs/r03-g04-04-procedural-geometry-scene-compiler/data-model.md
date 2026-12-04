# Data Model: R03-G04-04

- **`ArchipelagoPartKind`**: `island`, `membrane`, `stones` and `storm`. The raw values are the digest's kind names.
- **`ArchipelagoColorRole`**: `island`, `membrane`, `stone` and `storm`, one per part kind (a part draws in one
  colour; the island part holds rock and crown in one mesh).
- **`ArchipelagoScenePart`**: kind, index, role and mesh.
  - The index is less than the count of its kind in the level: islands and membranes by level index, stone parts by
    bridge index, 0 for the storm part.
  - The mesh validates closed.
- **`ArchipelagoSceneDetail`**: tier, rockSegments, stripSides and solidSegments. `table` has 4 rows (research D3).
- **`ArchipelagoSceneSnapshot`**: levelFingerprint, settings, tick, tier, detailTier, parts, vertexCount, drawCalls,
  boundsCentre, boundsRadius and digest.
  - Parts are ordered islands, then membranes, then stone parts by bridge, then the storm part when present.
  - detailTier is at least tier.
- **`ArchipelagoSceneCache`**: the level, the level parts per row, crowns per (row, island, mode index, step),
  membranes per (row, bridge, the two islands' controls, tick), and the counters levelBuilds, crownBuilds and
  membraneBuilds. It holds one level.
- **`HarmonicArchipelagoSceneError`**: `tier(Int)`, `tick(Int)`, `settings(String)`, `budget(tier:vertices:)` and
  `mesh(part:reason:)`. Its `reasonCode` is `"r3-g04.scene"`.
- **`MeshShapes.strip`** (shared): a function, no state.

**State.** Snapshots are immutable values. The drawing holds GPU copies keyed by part (kind, index) and mesh:
`empty` → `built` (first render) → `released` (memory warning, context loss, teardown) → `built` on the next render.
A failure moves it to `failed(reason)`, in which it draws only the clear colour until the next `setup`.
