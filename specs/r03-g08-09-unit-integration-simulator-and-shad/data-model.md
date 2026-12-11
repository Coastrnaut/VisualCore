# Data model: R03-G08-09

All shared types are used as built at R03-G02-09 … R03-G07-09 (no field changes). Names of Phase Prism types that do
not exist yet are proposals.

## RegressionFailure (shared, VisualCoreExperience)

`level: String` (catalog id `pp-001` … `pp-100`, or `catalog`), `part: String`; `text` = "level <level> <part>";
sorted by level, then part. Phase Prism's parts:

- `witness`: the stored `moveCount` differs from the stored move list's length, or the replay of the stored moves
  (`PhasePrismReplay.actions(for:)`, ticks 1 … n, commit at n + 1; `actions.dropLast()` as the shared replay's moves
  with `action` returning each unchanged and `commit` returning `actions.last`) on a fresh `PhasePrismPlay` is refused,
  does not end `solved`, spends a move count other than `moveCount`, or ends at a setting other than the stored target.
- `budget`: the level's move budget is below `moveCount`.
- `fewest`: the re-solve at `PhasePrismSolver.defaultBudget` (4,000,000) is refused, undecided or unsolvable, or its
  move count or changed-variable count differs from the stored `moveCount` or `changedVariables`.
- `moves`: the re-solve's move list differs from the stored `moves`.
- `unique`: the re-solve's `solutionCount` is not 1.
- `target`: the solved setting, or the replay's final setting, differs from the stored target.
- `digest` (level `catalog`): the curriculum digest differs from the pin `eff12637…6279`.

`moves`, `unique` and the solver's `target` are judged only when the solve gives a witness (a trivial one included).
Each part is reported at most once per level.

## Golden frames (shared GoldenFrame / GoldenFrameSet)

`PrismGolden.frames = GoldenFrameSet.frames(levels: [pp-001, pp-021, pp-041, pp-061, pp-081], tiers: 4,
heroLevel: pp-100, tick: 0, size: 256)`: keys `pp-001-t0` … `pp-081-t3` (level-major), then `hero`; 21 frames. The
shared field `tick` carries the beat (0). Each frame: the level at its stored target setting, its palette, the lit
drawing without glow, clues off, no highlight, no celebration call, the R03-G08-05 framing (camera nil).

## Golden manifest (fixture `ExperienceTests/Fixtures/golden-frames.json`)

```json
{"frames": {"<key>": "<sha256 hex of the 256 × 256 RGBA bytes>"}, "schema": 1}
```

Exactly the 21 keys; keys sorted; LF; written only with `VC_WRITE_GOLDENS=1`. A missing, extra, malformed or
duplicate key, or a schema other than 1, fails naming the file and the key.

## Shader source pins (test constant)

`vertex`, `backdrop-vertex` and the eighteen fragment programs by file name → SHA-256 of the expanded UTF-8 source
(the shared `vc/…` includes resolved by `PhasePrismShaders.expanded(_:named:)`); `RECORD` until filled from the iOS
27.2 run. 20 pins:

| Program | Pin name | Program | Pin name |
|---|---|---|---|
| vertex | `vertex` | 8 | `phase-prism-chambers-highlight.frag` |
| backdrop vertex | `backdrop-vertex` | 9 | `phase-prism-sources-highlight.frag` |
| 0 | `phase-prism-frame.frag` | 10 | `phase-prism-rings-highlight.frag` |
| 1 | `phase-prism-cages.frag` | 11 | `phase-prism-cages-clue.frag` |
| 2 | `phase-prism-chambers.frag` | 12 | `phase-prism-sources-clue.frag` |
| 3 | `phase-prism-sources.frag` | 13 | `phase-prism-rings-clue.frag` |
| 4 | `phase-prism-rings.frag` | 14 | `phase-prism-lights-clue.frag` |
| 5 | `phase-prism-lights.frag` | 15 | `phase-prism-cages-clue-highlight.frag` |
| 6 | `phase-prism-backdrop.frag` | 16 | `phase-prism-sources-clue-highlight.frag` |
| 7 | `phase-prism-cages-highlight.frag` | 17 | `phase-prism-rings-clue-highlight.frag` |

## Parity grids (test only)

8 surface part classes (metal, chamber, pointer, source, bead, ringFull, ringDim, cageLit) × 4 tiers = 32
(class, tier) pairs of 64 × 64 cells, each compared with `PrismShading.color` at that tier's look of
`PrismLookTable.standard` within 2/255 per channel, through the shared `ParityScene` and `ParityGrid.inspect`. The
slot of a case is `partClass.rawValue × 4 + tier` (the file's existing rule). The 14 pairs already covered by the
R03-G08-05 … 07 cases stay as they are; 18 new cases `<class>-tier<t>` (metal, pointer, source, ringFull, ringDim,
cageLit at tiers 1 … 3) complete the set. The backdrop (class 8) keeps its per-palette tier-0 grids and is not part
of the 32.

## Session transcript (fixture `ExperienceTests/Fixtures/session-transcript.json`)

```json
{"checkpoints": [{"accessibility": "status: …", "core": "<hex>", "frame": "<hex>", "name": "fresh"}], "schema": 1}
```

12 entries in the order of clarification 3: `fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`,
`solve`, `save`, `restore`, `watch-start`, `watch-end`. `core` is the experience core's state digest (domain
`r03-g08.phase-prism.v2` written first by the core; builder domain the experience id `r03-g08.phase-prism`), `frame`
the SHA-256 of a 128 × 128 lit frame at beat 0 and tier 0, `accessibility` "status: <status text>" followed, per
object element of the input view (chamber 0 as element 0, source 0 as element 100, ring 0 as element 1000), by
" | <label>: <value>". Keys sorted; LF; written only with `VC_WRITE_GOLDENS=1`; a checkpoint is never compared with
another runtime's transcript (one transcript, both runtimes must equal it).

## Memory cycle (test only)

Cycle index 1 … 12, footprint bytes after the cycle (`ProcessMemory.footprint()` through `FootprintCycles`), live
GPU parts of the lit and geometry drawings after the warning and after the close (`RenderMemoryCycle.run`); bound
16 × 1,048,576 bytes relative to cycle 1, applied only with `PHASE_PRISM_MEMORY_ISOLATED=1`; printed as
`PROBE memory cycle=<n> footprint=<bytes>`.

## Regression command settings (script)

`Settings.for_game("PhasePrism", "phase-prism", suites, parts=("host", "sim27", "sim26", "memory", "stills"))`:
name `phase-prism`, host filter `PhasePrism`, runtimes sim27 → (`sim-27.2`, `ios27`) and sim26 → (`sim-26.5`,
`ios26`), memory test `PhasePrismExperienceTests/PhasePrismMemoryTests` with
`TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1` on `sim-27.2`, stills `docs/apps/phase-prism/stills-golden`, time limit
540 s per simulator run.
