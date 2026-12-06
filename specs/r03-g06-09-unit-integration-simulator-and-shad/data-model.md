# Data model: R03-G06-09

All shared types are used as built at R03-G02-09 … R03-G05-09 (no field changes).

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id or `catalog`), `part: String`; `text` = "level <level> <part>"; sorted by level, then
part. Locksmith's parts: `witness` (the stored turn count differs from the stored turn list's length, or the replay of
the stored turns is refused, does not open, or spends a turn count other than `turnCount`), `budget` (the level's turn
budget below `turnCount`), `fewest` (the re-solve's turn count or changed-wheel count differs from the stored one, or
the solve is refused, undecided or unsolvable), `moves` (the re-solve's turn list differs from the stored `turns`),
`unique` (opening settings ≠ 1), `target` (the solved offsets, or the replay's final offsets, differ from the stored
target), `digest` (level `catalog`: the curriculum digest differs from the pin).

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`LockGolden.frames = GoldenFrameSet.frames(levels: [gl-001, gl-021, gl-041, gl-061, gl-081], tiers: 4,
heroLevel: gl-100, tick: 0, size: 256)`: keys `gl-001-t0` … `gl-081-t3`, then `hero`; 21 frames. The shared field
`tick` carries the beat (0). Each frame: the level at its stored target offsets, lit drawing without glow, clues off,
no highlight, no celebration, the R03-G06-05 framing.

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

`{"frames": {key: sha256 hex}, "schema": 1}`; exactly the 21 keys; written only with `VC_WRITE_GOLDENS=1`.

## Shader source pins (test constant)

`vertex`, `backdrop-vertex` and the twelve fragment programs by their file names (`fragmentName(program:)` for
programs 0 … 11) → SHA-256 of the expanded UTF-8 source (`GradientLocksmithShaders.expanded(_:named:)`, the shared
includes expanded); `RECORD` until filled from the iOS 27.2 run. 14 pins.

## Parity grids (test only)

9 part classes (glass, silver, gold, stem, ring held at beat 0, dim, belt at beat 0, hub open, hub closed) × 4 tiers =
36 grids of 64 × 64 cells, each compared with `LockShading.color` within 2/255 per channel (the R03-G06-05 bound),
through the shared `ParityGrid.inspect`. The R03-G06-05 … 07 grids stay as they are.

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in the order of spec
clarification 3 (`fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`, `save`, `restore`,
`watch-start`, `watch-end`); `core` is the experience core digest (domain `r03-g06.gradient-locksmith.v2`), `frame`
the SHA-256 of a 128 × 128 lit frame at beat 0.

## Memory cycle (test only)

Cycle index, footprint bytes (`FootprintCycles`), live GPU parts after the warning and after the close
(`RenderMemoryCycle.run`); bound 16 × 1,048,576 bytes, applied only with `GRADIENT_LOCKSMITH_MEMORY_ISOLATED=1`.
