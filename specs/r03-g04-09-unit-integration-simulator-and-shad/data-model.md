# Data model: R03-G04-09

All shared types are used as built at R03-G02-09 and R03-G03-09 (no field changes).

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id or `catalog`), `part: String`; `text` = "level <level> <part>"; sorted by level, then
part. Archipelago's parts: `witness` (the replay of the stored tunes is refused, does not solve, or spends a tune count
other than `tuneCount`), `budget` (the level's budget below `tuneCount`), `fewest` (the re-solve's fewest moves differ
from `fewestMoves`, or the solve is refused, undecided or unsolvable), `tunes` (the re-solve's tune list differs from
the stored `tunes`), `unique` (solving settings ≠ 1), `target` (the solved setting, or the replay's final setting,
differs from the stored target), `digest` (level `catalog`: the curriculum digest differs from the pin).

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`ArchipelagoGolden.frames = GoldenFrameSet.frames(levels: [ha-001, ha-021, ha-041, ha-061, ha-081], tiers: 4,
heroLevel: ha-100, tick: 0, size: 256)`: keys `ha-001-t0` … `ha-081-t3`, then `hero`; 21 frames. The shared field
`tick` carries the beat (0, so membrane tick 0). Each frame: the level at its stored target setting, lit drawing
without glow, R03-G04-05 framing.

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

`{"frames": {key: sha256 hex}, "schema": 1}`; exactly the 21 keys; written by `GoldenManifest.text` only with
`VC_WRITE_GOLDENS=1`.

## Shader source pins (test constant)

`vertex`, `fragment-island`, `fragment-membrane`, `fragment-stone`, `fragment-storm` → SHA-256 of the expanded UTF-8
source (`HarmonicArchipelagoShaders.expanded(vertex, named: vertexName)`, `expandedFragment(partClass:)`, with
`vc/lighting.glsl`, `vc/surface.glsl`, `vc/wave.glsl`, `vc/fit.glsl` and `vc/color.glsl` expanded); `RECORD` until
filled from the iOS 27.2 run.

## Parity grids (test only)

4 part classes (island, membrane held, stone, storm) × 4 tiers = 16 grids of 64 × 64 cells, each compared with
`ArchipelagoShading` within 2/255 per channel (`toleranceBytes` 2, the R03-G04-05 bound), through the shared
`ParityGrid.worstError`.

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in the order of spec
clarification 3 (`fresh`, `tutorial`, `stale`, `twist`, `voiceover`, `check`, `undo`, `solve`, `save`, `restore`,
`watch-start`, `watch-end`); `core` is the experience core digest (domain `r03-g04.harmonic-archipelago.v2`),
`frame` the SHA-256 of a 128 × 128 lit frame at beat 0.

## Memory cycle (test only)

Cycle index, footprint bytes (`FootprintCycles`), live GPU parts after the warning and after the close
(`RenderMemoryCycle.run`); bound 16 × 1,048,576 bytes, applied only with `HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED=1`.
