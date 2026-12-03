# Data Model: R03-G01-04

- **`HelixPartKind`**: `spiral`, `ring`, `volume`, `marker`. The raw values are the digest's kind names.
- **`HelixColorRole`**: `spiral(Int)` (index 0 … 2), `ring`, `volume`, `marker`.
- **`HelixScenePart`**: kind, index, role, mesh and `degenerate` (true only for a spiral whose samples merge to one
  point; its mesh is then a sphere of radius 0.12).
  - The index is less than the count of its kind in the level.
  - The mesh validates closed.
- **`HelixDetail`**: tier, tubeSides, ringSegments, ringSides and capsuleSegments. `table` has 4 rows (research D2).
- **`HelixSceneSnapshot`**: levelFingerprint, steps, spinTick, tier, detailTier, parts, vertexCount, drawCalls and
  digest.
  - Parts are ordered spirals, rings, volumes, markers.
  - detailTier is at least tier.
- **`HelixSceneCache`**: the level fingerprint, the level parts per detail row, the tube per spiral key, and the
  counters levelBuilds and spiralBuilds. It holds one level; a different level resets it.
- **`HarmonicHelixSceneError`**: `steps(String)`, `tier(Int)`, `tick(Int)`, `budget(tier:vertices:)` and
  `mesh(part:reason:)`. Its `reasonCode` is `"r3-g01.scene"`.

**State.** Snapshots are immutable values. The drawing holds GPU copies keyed by part (kind, index) and mesh digest.
They go from `empty` to `built` (setup or the first render), from `built` to `released` (memory warning, context loss,
teardown), and back to `built` on the next render. A failure moves the drawing to `failed(reason)`, in which it draws
only the clear colour.
