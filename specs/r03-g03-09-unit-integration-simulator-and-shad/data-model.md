# Data model: R03-G03-09

All shared types are used as built at R03-G02-09 (no field changes).

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id or `catalog`), `part: String`; `text` = "level <level> <part>"; sorted by level, then
part. Prism's parts: `witness` (the replay does not solve in exactly `fewestSets` sets), `budget` (budget below the
fewest sets), `fewest` (the re-solve's fewest sets differ, or the solve is undecided), `turns` (the re-solve's turn
count differs from `turnCount`), `unique` (solving settings ≠ 1), `target` (the solved setting differs from the
stored target), `digest` (level `catalog`: the curriculum digest differs from the pin).

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`PrismGolden.frames = GoldenFrameSet.frames(levels: [ps-001, ps-021, ps-041, ps-061, ps-081], tiers: 4,
heroLevel: ps-100, tick: 0, size: 256)`: keys `ps-001-t0` … `ps-081-t3`, then `hero`; 21 frames. The shared field
`tick` carries the beat (0). Each frame: the level at its stored target setting, lit drawing without glow,
R03-G03-05 framing.

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

`{"frames": {key: sha256 hex}, "schema": 1}`; exactly the 21 keys; written by `GoldenManifest.text` only with
`VC_WRITE_GOLDENS=1`.

## Shader source pins (test constant)

`vertex`, `fragment-voice`, `fragment-prism`, `fragment-ring`, `fragment-link` → SHA-256 of the expanded UTF-8
source (`PrismSymphonyShaders.expanded(vertex)`, `expandedFragment(partClass:)`); `RECORD` until filled from the
iOS 27.2 run.

## Parity grids (test only)

4 part classes (voice, prism, ring sounded, link) × 4 tiers = 16 grids, each compared with `PrismShading` within
2/255 per channel (`toleranceBytes` 2, the R03-G03-05 bound).

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in the order of spec
clarification 3; `frame` is the SHA-256 of a 128 × 128 lit frame at beat 0.

## Memory cycle (test only)

Cycle index, footprint bytes (`FootprintCycles`), live GPU parts after the warning and after the close
(`RenderMemoryCycle.run`); bound 16 × 1,048,576 bytes, applied only with `PRISM_SYMPHONY_MEMORY_ISOLATED=1`.
