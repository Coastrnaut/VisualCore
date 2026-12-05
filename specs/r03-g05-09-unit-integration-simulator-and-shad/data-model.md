# Data model: R03-G05-09

All shared types are used as built at R03-G02-09 … R03-G04-09 (no field changes).

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id or `catalog`), `part: String`; `text` = "level <level> <part>"; sorted by level, then
part. Spires' parts: `witness` (the stored move count differs from the stored move list's length, or the replay of the
stored lifts and places is refused, does not solve, or spends a move count other than `moveCount`), `budget` (the
level's move budget below `moveCount`), `fewest` (the re-solve's move count or changed-plinth count differs from the
stored one, or the solve is refused, undecided or unsolvable), `moves` (the re-solve's move list differs from the
stored `moves`), `unique` (solving stackings ≠ 1), `target` (the solved stacking, or the replay's final stacking,
differs from the stored target), `digest` (level `catalog`: the curriculum digest differs from the pin).

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`SpireGolden.frames = GoldenFrameSet.frames(levels: [cas-001, cas-021, cas-041, cas-061, cas-081], tiers: 4,
heroLevel: cas-100, tick: 0, size: 256)`: keys `cas-001-t0` … `cas-081-t3`, then `hero`; 21 frames. The shared field
`tick` carries the beat (0). Each frame: the level at its stored target stacking, lit drawing without glow, clues off,
no highlight, the R03-G05-05 framing.

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

`{"frames": {key: sha256 hex}, "schema": 1}`; exactly the 21 keys; written by `GoldenManifest.text` only with
`VC_WRITE_GOLDENS=1`.

## Shader source pins (test constant)

`vertex`, `vertex-backdrop` and the nine fragment programs by their file names (`fragmentName(program:)` for
programs 0 … 8: spire, rock, beam, backdrop, the three highlight variants and the two beam clue variants) → SHA-256 of
the expanded UTF-8 source (`ColorAlchemySpiresShaders.expanded(_:named:)`, the shared includes expanded); `RECORD`
until filled from the iOS 27.2 run. 11 pins.

## Parity grids (test only)

7 part classes (stone, glass of turn 4, tip, rock, beam held at hue 0 and beat 0, emitter held, receiver held) × 4
tiers = 28 grids of 64 × 64 cells, each compared with `SpireShading.color` within 2/255 per channel (the R03-G05-05
bound), through the shared `ParityGrid.worstError`. The R03-G05-05 … 07 grids stay as they are.

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in the order of spec
clarification 3 (`fresh`, `tutorial`, `stale`, `carry`, `voiceover`, `check`, `undo`, `solve`, `save`, `restore`,
`watch-start`, `watch-end`); `core` is the experience core digest (domain `r03-g05.color-alchemy-spires.v2`), `frame`
the SHA-256 of a 128 × 128 lit frame at beat 0.

## Memory cycle (test only)

Cycle index, footprint bytes (`FootprintCycles`), live GPU parts after the warning and after the close
(`RenderMemoryCycle.run`); bound 16 × 1,048,576 bytes, applied only with `COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED=1`.
