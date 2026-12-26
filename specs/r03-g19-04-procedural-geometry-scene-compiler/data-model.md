# Data Model: R03-G19-04 — Pendulum Timeglass scene compiler

Types the gate adds (public unless marked internal). Every value type is `Sendable` and `Equatable`; nothing is
persisted. Signatures are in [contracts/scene.md](contracts/scene.md); every type below compiled in the plan step's
scratch contract compile (2026-12-26) and is installed as described (reconciled 2026-12-26: the lift at `64756e575`,
the scene at `6b0fd7885`, the experience in the working tree at T-029).

## VisualCoreScenes (lift)

### `MeshOutline.glyphShape(_:circumradius:)` (static function, `MeshOutline+HueGlyph.swift`)

- Input: `shape` (any `Int`), `circumradius` (finite, > 0).
- Output: counter-clockwise outline: shape 0 a 12-gon from π/2, 1 a triangle from π/2, 2 a square from π/4, every
  other value a diamond (4 points from π/2), by the same `MeshOutline.polar` calls as `hueGlyph` had
  (MeshOutline+HueGlyph.swift:22–33 before the lift; installed, `glyphShape` is declared at :40 of the 52-line file).
- Errors: `MeshError` of `polar` (a circumradius that is not finite and positive).
- `hueGlyph(_:circumradius:)` becomes `try glyphShape(glyph.shape, circumradius: circumradius)`: bit-identical
  outlines for every hue (callers ColorVaultsSceneCompiler.swift:340, PhotonOrchardSceneCompiler.swift:468 unchanged).

## PendulumTimeglassScene

### `TimeglassPartKind` (enum, `String` raw, `CaseIterable`)

`ground`, `frame`, `marks`, `window`, `dial`, `echoes`, `pendulum`, `cursor`, `verdict` (scene order; raw values are
the case names and appear in the records and digest texts).

### `TimeglassColorRole` (enum, `CaseIterable`)

`ground`, `frame`, `mark`, `window`, `dial`, `echo`, `pendulum`, `cursor`, `verdict` (one per kind).

### `TimeglassEchoRecord`

| Field | Type | Meaning |
|---|---|---|
| `pendulum` | `Int` | k, 0 ..< n |
| `positions` | `[Int]` | the bob's position at ticks 0 … H (H + 1 values, `TimeglassTick.positions[k]`) |
| `held` | `[Bool]` | ticks 1 … H: held into tick t (`TimeglassTick.held[k]`, slot (t − 1) mod L) |
| `text` | `String` | "x0,x1,…|h1h2…" (flags 1 or 0) |

### `TimeglassPendulumRecord`

| Field | Type | Meaning |
|---|---|---|
| `pendulum` | `Int` | k |
| `pivot` | `Int` | the level's pivot of k |
| `position` | `Int` | the bob's position at the shown tick |
| `locked` | `Bool` | k is in the level's locked list (cube bob) |
| `onMark` | `Bool` | position equals k's mark |
| `text` | `String` | "<pivot>,<x>" then "l" when locked, "m" when on its mark |

### `TimeglassScenePart`

`kind`, `index` (0 for single parts, k for dial, echoes, pendulum), `role`, `mesh` (`Mesh`, closed), `records`
(`String`). Records per kind: ground "W,n,H"; frame "W"; marks the marks joined by ","; window "first,last"; dial k
the L slot flags ("1" when slot s holds k) then "l" when locked; echoes k the echo record's text; pendulum k the
pendulum record's text; cursor "t,s" with s = t mod L; verdict "synced:<t>" or "contact:<t>:<i>,<j>" then "s" for a
swap and "@<sum>" with sum = x_i(t) + x_j(t).

### `TimeglassSceneDetail`

`tier`, `bevelSegments`, `sphereSegments`, `capsuleSegments`, `ringSegments`, `arcSteps`, `echoSegments`;
`static let table` with rows 0 … 3: (3, 6, 3, 24, 6, 3), (2, 5, 3, 18, 4, 3), (2, 4, 2, 12, 3, 2), (1, 3, 2, 8, 2, 2).

### `PendulumTimeglassSceneError` (`Error`, `Equatable`, `SceneBudgetFailure`)

`tier(Int)`, `tick(Int)`, `schedule(reason: String)` ("slots", "slot <s>", "locked <k>"), `budget(tier: Int,
vertices: Int)`, `mesh(part: String, reason: String)` (part "<kind> <index>" or "scene"); `reasonCode`
"r3-g19.scene" for every case.

### `TimeglassSceneSnapshot`

| Field | Type | Meaning |
|---|---|---|
| `levelFingerprint` | `String` | the level's fingerprint |
| `schedule` | `TimeglassSchedule` | the board compiled |
| `tick` | `Int` | the shown tick, 0 … H |
| `tier` | `Int` | requested tier |
| `detailTier` | `Int` | detail row used (≥ tier) |
| `parts` | `[TimeglassScenePart]` | scene order: ground, frame, marks, window, dial 0 … n − 1, echoes 0 … n − 1, pendulum 0 … n − 1, cursor, verdict (when `physicalJudge` is synced or contact) |
| `echoes` | `[TimeglassEchoRecord]` | one per pendulum |
| `pendulums` | `[TimeglassPendulumRecord]` | one per pendulum, at the shown tick |
| `verdict` | `String?` | the verdict part's records, or nil |
| `readout` | `String` | `PendulumTimeglassRun.readoutHash(level, schedule)` |
| `judgement` | `String` | `PendulumTimeglassRun.judge(level, schedule).canonicalText` |
| `vertexCount`, `drawCalls` | `Int` | from the batch plan of the row used |
| `boundsCentre`, `boundsRadius` | `Vec3`, `Double` | `MeshBounds.sphere(enclosing:)` of the part meshes |
| `recordsDigest` | `String` (computed) | SHA-256 of the records text |
| `digest` | `String` (computed) | SHA-256 of the scene text (research D3) |

Internal: `recordsText` (per part "<kind> <index> <records>\n", "readout <hex>\n", "judgement <text>\n").

### `PendulumTimeglassSceneCompiler` (enum, no cases)

Public: `tickPitch` 0.5, `presentZ` 1.0, `dialZ` 2.40, `lineX(_:_:)`, `tickZ(_:)`, `focusTick(_:_:)`,
`compile(_:schedule:tick:tier:)`, `camera(_:)`. Internal: the layout and shape constants (contract §3), the budget seam
`compile(_:schedule:tick:tier:budget:)`, `validate`, `boardReason`, the part builders, `records`, `pieceMeshes(row:)`
and `rulesBoundParts(row:)` for the probe and the bound test.

### `TimeglassSceneCache` (final class, not `Sendable`)

`init(level:)`, `snapshot(schedule:tick:tier:)`, `levelBuilds` (level-only rows built), `partBuilds`
(`MeshCache.misses`, computed, read only). Internal `init(level:partCap:)` (eviction seam), `partCapacity` 256, the
budget seam of `snapshot`; stored `level`, `fingerprint`, `partMeshes` (the `MeshCache`) and `levelMeshes` (a
`TimeglassLevelMeshes` per detail row); helpers `planned`, `rowParts`, `cached` (the key of research D7) and
`levelEntry`. One owner (one actor), never shared.

### Internal values

- `TimeglassVerdictShape`: text, tick, contact (sum, swapped) or nil.
- `TimeglassSceneRecords`: echoes, pendulums, slot-flag masks, verdict, readout, judgement (one run per snapshot).
- `TimeglassLevelMeshes`: ground, frame, marks, window meshes of one detail row.
- `TimeglassSceneText`: `flags(_:)` ("1"/"0") only; every comma-joined integer list uses the shared
  `CurriculumText.joined` (VisualCoreSimulation, as R03-G18-04 did; analyze A3).

## PendulumTimeglassExperience (iOS only; empty module on macOS)

`@MainActor public final class PendulumTimeglassGeometryDrawing: RenderScene`: `failureReason`, `gpuParts`,
`init(snapshot:)`, `update(_:)`, `releaseGPU()`, `color(_:)` (nonisolated, the nine linear RGBA colours of the spec),
`setup`, `resize`, `render`, `teardown`. Internal `TimeglassPartKey` (kind, index; index 0 for the single parts);
seams `failSetupForTesting`, `failAfterBuildsForTesting` under `#if DEBUG || VISUALCORE_AUTOMATION`; `partBuilds`
(read only). Installed over the shared `PartMeshDrawing<TimeglassPartKey>`; `gpuParts` is computed from it.

## Test-side values (internal to `PendulumTimeglassSceneTests`; contract §6)

`TimeglassSweepRow` (one compiled scene without its meshes), `TimeglassStepRow` (id, step, toggled pendulum,
`changed`: the parts present in only one of the two scenes or whose mesh or records differ, `recordsDiffer`,
`failure`), and the helpers `TimeglassSceneInspection`, `TimeglassSceneTruth`, `TimeglassVerdictTruth`,
`TimeglassCount`, `TimeglassDetailRow`. Nothing of them is public or persisted.

## Relations

```text
PendulumTimeglassLevel ─┬─ PendulumTimeglassRun.readout ─▶ TimeglassReadout ─▶ TimeglassSceneRecords
TimeglassSchedule ──────┘                                                          │
tick, tier ─▶ validate ─▶ FamilyBudget ─▶ SceneRowPlan.firstFitting(rows tier … 3) ─┤
TimeglassSceneCache ─▶ level meshes per row + MeshCache(dial | echoes | pendulum) ──┘
                                     ▼
                         TimeglassSceneSnapshot ─▶ PendulumTimeglassGeometryDrawing (PartMeshDrawing)
```

## State transitions

None in the scene: a snapshot is immutable. The cache moves from empty to filled per (row, kind, pendulum, value) key;
`MeshCache` evicts the oldest entry past 256 entries or 32 MiB. The drawing moves between "no GPU copies" (after
`init`, `releaseGPU`, teardown, warning, loss or failure) and "parts built" (lazily in `render`); a failure sets
`failureReason` and draws only the clear colour until the next `setup`.
