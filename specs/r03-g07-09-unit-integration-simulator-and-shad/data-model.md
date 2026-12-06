# Data model: R03-G07-09

All shared types are used as built at R03-G02-09 … R03-G06-09 (no field changes).

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id or `catalog`), `part: String`; `text` = "level <level> <part>"; sorted by level, then
part. The Fountain's parts: `witness` (the stored step count differs from the stored step list's length, or the
replay of the stored steps is refused, does not raise the fountain, or spends a step count other than `stepCount`),
`budget` (the level's step budget below `stepCount`), `fewest` (the re-solve's step count or changed-slot count
differs from the stored one, or the solve is refused, undecided or unsolvable), `moves` (the re-solve's step list
differs from the stored `steps`), `unique` (raising settings ≠ 1), `target` (the solved setting, or the replay's final
setting, differs from the stored target), `digest` (level `catalog`: the curriculum digest differs from the pin).

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`FountainGolden.frames = GoldenFrameSet.frames(levels: [bf-001, bf-021, bf-041, bf-061, bf-081], tiers: 4,
heroLevel: bf-100, tick: 0, size: 256)`: keys `bf-001-t0` … `bf-081-t3`, then `hero`; 21 frames. The shared field
`tick` carries the beat (0). Each frame: the level at its stored target setting, lit drawing without glow, clues off,
no highlight, no celebration, the R03-G07-05 framing.

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

`{"frames": {key: sha256 hex}, "schema": 1}`; exactly the 21 keys; written only with `VC_WRITE_GOLDENS=1`.

## Shader source pins (test constant)

`vertex`, `backdrop-vertex` and the fourteen fragment programs by their file names (`fragmentName(program:)` for
programs 0 … 13) → SHA-256 of the expanded UTF-8 source (`BesselFountainShaders.expanded(_:named:)`, the shared
includes expanded); `RECORD` until filled from the iOS 27.2 run. 16 pins.

## Parity grids (test only)

12 part classes (water, waterRising, metal, crownPassed, crownDim, lidClear, lidTouched, modeBead, beadPositive,
beadNegative, tileUsed, tileUnused) × 4 tiers = 48 (class, tier) pairs of 64 × 64 cells, each compared with
`FountainShading.color` of that tier's look within 2/255 per channel (the R03-G07-05 bound), through the shared
`ParityGrid.inspect`. The existing R03-G07-05 … 07 grids stay; the pairs they already cover count toward the 48.

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in the order of spec
clarification 3 (`fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`, `save`, `restore`,
`watch-start`, `watch-end`); `core` is the experience core digest (domain `r03-g07.bessel-fountain.v2`), `frame` the
SHA-256 of a 128 × 128 lit frame at beat 0.

## Memory cycle (test only)

Cycle index, footprint bytes (`FootprintCycles`), live GPU parts after the warning and after the close
(`RenderMemoryCycle.run`); bound 16 × 1,048,576 bytes, applied only with `BESSEL_FOUNTAIN_MEMORY_ISOLATED=1`.
