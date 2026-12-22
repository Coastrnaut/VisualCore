# Data model: R03-G09-09

All shared types are used as built at R03-G02-09 … R03-G08-09 (no field changes). Names of Polar Waveglass types that
do not exist yet, and the two lifts R1 and R2 (research D11), are proposals.

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id `pw-001` … `pw-100`, or `catalog`), `part: String`; `text` = "level <level> <part>";
sorted by level, then part. Polar Waveglass's parts:

- `witness`: the stored `moveCount` differs from the stored move list's length, or the replay of the stored moves
  (`PolarWaveglassReplay.actions(for:)`, ticks 1 … n, commit at n + 1) on a fresh `PolarWaveglassPlay` is refused,
  does not end `solved`, spends a move count other than `moveCount`, or ends at a setting other than the stored target.
- `budget`: the level's move budget is below `moveCount`.
- `fewest`: the re-solve at `PolarWaveglassSolver.defaultBudget` (4,000,000) throws, is undecided or unsolvable, or
  its move count or changed-variable count differs from the stored `moveCount` or `changedVariables`.
- `moves`: the re-solve's move list differs from the stored `moves`.
- `unique`: the re-solve's `solutionCount` is not 1.
- `target`: the solved setting, or the replay's final setting, differs from the stored target.
- `digest` (level `catalog`): the curriculum digest differs from the pin `c34251b0…667d15b`.

`moves`, `unique` and the solver's `target` are judged only when the solve gives a witness. Each part is reported at
most once per level.

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`PolarGolden.frames = GoldenFrameSet.frames(levels: [pw-001, pw-021, pw-041, pw-061, pw-081], tiers: 4,
heroLevel: pw-100, tick: 0, size: 256)`: keys `pw-001-t0` … `pw-081-t3` (level-major), then `hero`; 21 frames. The
shared field `tick` carries the beat (0). Each frame: the level at its stored target setting, its palette, the lit
drawing without glow, clues off, no highlight, no celebration call, the R03-G09-05 framing (camera nil).

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

```json
{"frames": {"<key>": "<sha256 hex of the 256 × 256 RGBA bytes>"}, "schema": 1}
```

Exactly the 21 keys; keys sorted; LF; written only with `VC_WRITE_GOLDENS=1`. A missing, extra, malformed or
duplicate key, or a schema other than 1, fails naming the file and the key.

## Shader source pins (test constant)

`vertex`, `backdrop-vertex` and the seventeen fragment programs by file name → SHA-256 of the expanded UTF-8 source
(the shared `vc/…` includes resolved by `PolarWaveglassShaders.expanded(_:named:)`); `RECORD` until filled from the
iOS 27.2 run. 19 pins:

| Program | Pin name | Program | Pin name |
|---|---|---|---|
| vertex | `vertex` | 7 | `polar-waveglass-lenses-highlight.frag` |
| backdrop vertex | `backdrop-vertex` | 8 | `polar-waveglass-gates-highlight.frag` |
| 0 | `polar-waveglass-frame.frag` | 9 | `polar-waveglass-shards-highlight.frag` |
| 1 | `polar-waveglass-shards.frag` | 10 | `polar-waveglass-rim-highlight.frag` |
| 2 | `polar-waveglass-disk.frag` | 11 | `polar-waveglass-shards-clue.frag` |
| 3 | `polar-waveglass-lenses.frag` | 12 | `polar-waveglass-gates-clue.frag` |
| 4 | `polar-waveglass-gates.frag` | 13 | `polar-waveglass-rim-clue.frag` |
| 5 | `polar-waveglass-rim.frag` | 14 | `polar-waveglass-shards-clue-highlight.frag` |
| 6 | `polar-waveglass-backdrop.frag` | 15 | `polar-waveglass-gates-clue-highlight.frag` |
| | | 16 | `polar-waveglass-rim-clue-highlight.frag` |

## Parity grids (test only)

11 surface part classes (metal, disk, lensGlass, pointer, rim, beadHeld, beadMisplaced, beadStray, gateHeld,
shardFrost, shardCrossed) × 4 tiers = 44 (class, tier) pairs of 64 × 64 cells, each compared with
`WaveglassShading.color` at that tier's look of `WaveglassLookTable.standard` within 2/255 per channel, through the
shared `ParityScene`, `ParityGrid.inspect` and the R03-G08-09 `ParityGrid` pair bookkeeping (`pair`, `everyPair`,
`pairs`, `tierCases`). The 11 tier-0 pairs are covered by the R03-G09-05 cases, which stay as they are; 33 new cases
`<class>-tier<t>` (one representative case per class at tiers 1 … 3) complete the set. The backdrop (class 11) keeps
its per-palette tier-0 grids and is not part of the 44; the highlight and clue grids of R03-G09-06 and 07 stay at
tier 0.

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

```json
{"checkpoints": [{"accessibility": "status: …", "core": "<hex>", "frame": "<hex>", "name": "fresh"}], "schema": 1}
```

12 entries in the order of clarification 3: `fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`,
`save`, `restore`, `watch-start`, `watch-end`. `core` is the experience core's state digest (domain
`r03-g09.polar-waveglass.v2`), `frame` the SHA-256 of a 128 × 128 lit frame at beat 0 and tier 0, `accessibility`
"status: <status text>" followed, per object element of the input view in element order, by " | <label>: <value>" (the
shared `SceneAccessibilitySummary` over the view's object elements, among them the twist dial 100 and gate 200). Keys
sorted; LF; written only with `VC_WRITE_GOLDENS=1`; one transcript, both runtimes must equal it.

## Memory cycle (test only)

Cycle index 1 … 12, footprint bytes after the cycle (`ProcessMemory.footprint()` through `FootprintCycles`), live
GPU parts of the lit and geometry drawings after the warning and after the close (`RenderMemoryCycle.run`); bound
16 × 1,048,576 bytes relative to cycle 1, applied only with `POLAR_WAVEGLASS_MEMORY_ISOLATED=1`; printed as
`PROBE memory cycle=<n> footprint=<bytes>`.

## Lifted values (research D11, VisualCoreTestSupport)

- **R1** `PuzzleSessionTestHosting.moves(fromOutput:)`: the moves of `recordedOutputs[start...]` in order, through
  the host's own `moves(of:)`; an index at or past the end gives `[]`.
- **R2** `GoldenDrawingState`: `sceneReason: String?`, `codeReason: String?`, `beat: Int`, `tier: Int`,
  `cluesOn: Bool`, `highlighted: Bool`, `celebrationFactor: Double?` (nil: not checked), `hasCamera: Bool`; and
  `GoldenFrameSuite.drawingProblems(label:frame:state:)`, the problem texts of a golden drawing in the order and
  wording of the three identical game bodies.

## Regression command settings (script)

`Settings.for_game("PolarWaveglass", "polar-waveglass", suites, parts=("host", "sim27", "sim26", "memory",
"stills"))`: name `polar-waveglass`, host filter `PolarWaveglass`, runtimes sim27 → (`sim-27.2`, `ios27`) and
sim26 → (`sim-26.5`, `ios26`), memory test `PolarWaveglassExperienceTests/PolarWaveglassMemoryTests` with
`TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1` on `sim-27.2`, stills `docs/apps/polar-waveglass/stills-golden`, time
limit 540 s per simulator run.
