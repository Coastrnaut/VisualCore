# Data Model: R03-G03-04

- **`PrismPartKind`**: `voice`, `prism`, `ring`, `links`. The raw values are the digest's kind names.
- **`PrismColorRole`**: `voiceA`, `voiceB`, `voiceC`, `prism`, `ring`, `link`.
- **`PrismScenePart`**: kind, index, role and mesh.
  - The index is less than the count of its kind in the level (0 … 2 for voices, 0 for links).
  - The mesh validates closed.
- **`PrismSceneDetail`**: tier, samples, voiceSides, ringSegments, ringSides and thinSides. `table` has 4 rows
  (research D3).
- **`PrismSceneLayout`**: lanes [1, 0, −1], junction columns (J values, strictly increasing), per voice the occurrence
  centres in path order, the start and end x, and per voice the segment (x0, x1) of every position 0 … L. A function
  of the level only.
- **`PrismSceneSnapshot`**: levelFingerprint, settings, tier, detailTier, parts, vertexCount, drawCalls,
  boundsCentre, boundsRadius and digest.
  - Parts are ordered voices A, B, C, prisms by level index, rings by junction, then the link part when present.
  - detailTier is at least tier.
- **`PrismSceneCache`**: the level, its layout, the level parts per row, the prism parts per (row, index, setting
  index), and the counters levelBuilds and prismBuilds. It holds one level.
- **`PrismSymphonySceneError`**: `settings(String)`, `tier(Int)`, `budget(tier:vertices:)` and `mesh(part:reason:)`.
  Its `reasonCode` is `"r3-g03.scene"`.
- **`ProjectedCoverage`** (shared): size and a row-major Boolean mask, rows top down.
- **`PartMeshDrawing<Key>`** (shared): renderers by key, retired renderers, the depth pass, the built generation,
  the build counter.

**State.** Snapshots are immutable values. The drawing holds GPU copies keyed by part (kind, index) and mesh:
`empty` → `built` (first render) → `released` (memory warning, context loss, teardown) → `built` on the next render.
A failure moves it to `failed(reason)`, in which it draws only the clear colour until the next `setup`.
