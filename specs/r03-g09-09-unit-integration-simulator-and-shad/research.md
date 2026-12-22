# Research: R03-G09-09 — Polar Waveglass: Unit, integration, simulator and shader regression

Date 2026-12-22. Only facts read in the committed tree; names that do not exist yet are proposals.

## §0 Public APIs checked in code (read-only, 2026-12-22)

- Core: `PolarCurriculum.load() throws(PolarCurriculumError) -> PolarCurriculum` (digest
  `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`, pinned as `PolarWaveglassCurriculumTests.
  pinnedDigest`), `PolarCurriculumEntry` (band, index, level, moveCount, moves, changedVariables, solutionCount,
  target, contrast, …); `PolarWaveglassSolver.solve(_:start:…)` with `defaultBudget` 4,000,000, `maxBudget`
  100,000,000, `certificateLimit` 65,536 and `PolarSolverResult`; `PolarWitness` (`moveCount`, `isUnique`);
  `PolarWaveglassReplay.actions(for:)`, `verify(_:witness:)`, `digest(_:actions:)`; `PolarWaveglassPlay` with
  `step(control:direction:tick:)`, `undo`, `redo`, `restart`, `commit` and the outcomes `open`, `failedCommit`,
  `solved`, `impossible`. `PolarWaveglassCore` already links VisualCoreExperience (R03-G09-07), so the checker needs
  no new package edge.
- Scene: `PolarWaveglassExperienceCore` (`qualityTiers` 4, `setQualityTier` clamps, `digestDomain`
  `r03-g09.polar-waveglass.v2`, 14 `actionIDs`: `polar.petals`, `polar.amplitude`, `polar.twist`, `play.undo`,
  `play.redo`, `play.restart`, `play.commit`, `level.open`, `hint.next`, `watch.start`, `watch.step`, `watch.stop`,
  `settings.tutorial`, `settings.clues`; first level pw-001); `WaveglassLookTable.standard` (4 tiers);
  `WaveglassPartClass` 0 … 11 (backdrop 11); `WaveglassShading` (CPU twin).
- Experience: `PolarWaveglassLitDrawing` (`codeReason`, `sceneReason`, `camera`, `look`, `beat`, internal
  `cluesOn`, `celebrationFactor`, `highlighted`; `releaseGPU()`), `PolarWaveglassGeometryDrawing` (`gpuParts`),
  `PolarWaveglassShaders` (`vertex` = the shared `LitProgramUniforms.vertex`, `backdropVertex` = the shared
  `RadialBackdropFrame.vertexSource`, `fragment(program:)` for programs 0 … 16 with `backdropProgram` 6 and
  `backdropFragment`, `expanded(_:named:)`), `PolarWaveglassInputView` (dial elements 100 + 10 i + d, d 0 twist,
  1 petals, 2 amplitude; crests 20 + c; gates 200 + g; shards 300 + s), the guide views of R03-G09-07.
- Test helpers in the game: `PolarWaveglassLitStillTests.entry(_:in:)` and `drawing(_:setting:tier:…)`.
- Shared: every piece named in contracts/regression.md exists with the R03-G08-09 signatures;
  `FootprintCycles.isolatedKey(game: "polar-waveglass")` gives `POLAR_WAVEGLASS_MEMORY_ISOLATED`;
  `PuzzleSessionTestHosting` requires `recordedOutputs` and `moves(of:)` (R1 builds on them).
- CI: `.github/workflows/ci.yml` runs the round-three host group c with the filter `PhasePrism|PolarWaveglass`.

## Decisions behind the five clarify answers

The golden set (D4), the alteration kinds and expanded shader pins (D2, D5), the session (D6), reuse (D11) and memory
(D8) follow spec Clarifications 2026-12-22 (clarify); each keeps Phase Prism's R03-G08-09 shape, which is what the
shared pieces were built for.

## D1 Parity bound

2/255 per 8-bit channel, the R03-G09-05 bound of `PolarWaveglassLookParityTests`. Alternatives: a looser bound (would
hide a tier film change); exact equality (float vs Double, never exact).

## D2 Alteration kinds and where each is caught

| Kind | Where | Named failure |
|---|---|---|
| level layout (a gate window widened) | host, Core | `level <id> unique` or `fewest` |
| budget below moveCount | host, Core | `level <id> budget` (and `witness`) |
| witness target | host, Core | `level <id> target` (and `witness`) |
| witness moves | host, Core | `level <id> moves` / `witness` |
| curriculum digest | host, Core | `level catalog digest` |
| save byte | host, Scene | the R03-G09-08 restore refusal (`damaged` or its reason) |
| kept solution | host, Scene | the kept solution dropped on reconcile (`dropped` 1) |
| golden frame | simulator | the frame key |
| shader source | simulator | the shader pin name |

All on in-memory copies (`RegressionExpect.pair` with the neighbour entry untouched); no file is written.

## D3 Witness replay

On the shared `RegressionCheck.replay` with `PolarWaveglassReplay.actions(for:)` (ticks 1 … n, commit at n + 1; a
fresh play has no tick, so tick 1 is the first accepted). Through the experience core (`CoreDriver.witnessRun`): open,
per stored move `polar.<dial> [lens, direction]`, then `play.commit`.

## D4 Golden set (clarification 1)

pw-001, pw-021, pw-041, pw-061, pw-081 × tiers 0 … 3, then `hero` (pw-100, tier 0); 256 × 256, beat 0, no glow, clues
off, no highlight, no celebration call; the drawings built through `PolarWaveglassLitStillTests.drawing` at the stored
target. At the target every gate holds (beadHeld, gateHeld) and the rim crosses no shard, so a held → misplaced, held
→ stray or frost → crossed flip changes the digest.

## D5 Manifest, the 19 shader pins and regeneration

Through the shared `GoldenManifest.checkOrWrite`, `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` (two
vertex stages: `vertex`, `backdrop-vertex`) and `GoldenFrameSuite.programs(count: 17, name:)`, with
`ShaderSourcePins.check`; pins start `RECORD` and are filled from the iOS 27.2 run's `PROBE shader-digest` lines.

## D6 Session (clarification 3)

The shared `PuzzleSessionScript` in Polar's terms on pw-001 (twist 2 → target 0 by two −1 steps). The drag checkpoint
uses the input view's touch sweep on lens 0's twist; the VoiceOver checkpoint uses `accessibilityDecrement()` of
element 100. The accessibility value is the shared `SceneAccessibilitySummary.text(status:elements:)` (as Ripple
Clockwork and Harmonic Helix use), not a game copy of Phase Prism's body; the transcript is new, so no earlier pin
moves. Moves of recorded outputs come from R1.

Observed on the first run (T-R03G0909-029, 2026-12-22, sim-27.2): a commit enters no history, so `undo` after the
failed check undoes the VoiceOver step and leaves twist 3 with one move spent, as assumed; the checkpoint is pinned in
the transcript and equal on sim-26.5.

## D7 Quality tiers

`qualityTiers` 4 (committed); `TierChecks.problems` over tiers 0 … 3 proves a tier change is presentation only.

## D8 Memory (clarification 5)

12 cycles: prepare (seed 0, pw-001), lit drawing 3 frames at tier 0, a memory warning, 1 frame, close; then the
geometry drawing cycle; `gpuParts` 0 after each warning and close; 16 MB growth bound only with
`POLAR_WAVEGLASS_MEMORY_ISOLATED=1`. The frame is the one-call glue of the shared `FootprintCycles.recordMessages`
(see D11, not lifted).

## D9 Parity grid extension (44 pairs)

33 new `<class>-tier<t>` grids (11 surface classes × tiers 1 … 3) through `ParityGrid.tierCases` on one representative
tier-0 case per class (metal: the frame; disk: ρ 0.5; lensGlass: the centre; pointer; rim: open, ρ 0.5, beat 120;
beadHeld, beadMisplaced, beadStray at beat 120; gateHeld; shardFrost; shardCrossed); `ParityGrid.everyPair` proves
the 44 pairs are covered. Existing cases unchanged.

## D10 The command, CI and script tests

`scripts/polar_waveglass_regression.py` = `Settings.for_game("PolarWaveglass", "polar-waveglass", …)` with parts host,
sim27, sim26, memory and stills; its script test class on `GameRegressionScriptCase` in `scripts/test_scripts.py`. CI
unchanged (group c already names `PolarWaveglass`).

## D11 Round-three copy check

Method: the planned regression files of Polar Waveglass (Regression, RegressionTests, Golden, GoldenTests,
GoldenFrameTests, SessionTests, MemoryTests) would be written in Phase Prism's shape. Phase Prism's files and the seven
earlier games' were compared read-only, with comments removed and the game's name and short type prefix replaced by
placeholders, function body by function body (bodies of five or more lines). Bodies equal in two or more games:

- SessionTests `actions(of:from:)` (9 lines) — Prism, Bessel, Locksmith, Spires, Archipelago, Symphony: **Lift R1**
- GoldenFrameTests `drawingProblems` (15 lines) — Prism, Bessel, Locksmith (Spires, Archipelago close): **Lift R2**
- MemoryTests `frame` (5 lines) — all eight: not lifted: one call of the shared `recordMessages` with the game's
  footprint closure; a wrapper saves nothing
- MemoryTests `prepare` (7 lines) — Prism, Bessel, Locksmith, Spires: not lifted: game core and level types, two
  `#expect`s
- GoldenFrameTests `expandedFragment` (8 lines) — Prism, Bessel, Locksmith, Spires: not lifted: each game's shader enum;
  the shared `shaderSources` already takes `expand`
- SessionTests `staleProblems`, `reportRefusal` — three and two games: not lifted: need the games' cue names and play
  types outside the shared protocol
- SessionTests `accessibilityValue` — Prism, Bessel: not copied: Polar uses the shared `SceneAccessibilitySummary`
- RegressionTests `loadCatalog`, `pinnedDigest…`, `shippedBand…`, `pair`; GoldenTests `catalogIDs` — two to four: not
  lifted: typed throws and game types; one-line calls of shared bodies

- **R1:** `PuzzleSessionTestHosting.moves(fromOutput:)` — a protocol extension over `recordedOutputs` and the host's
  `moves(of:)`; six adopters replace their `actions(of:from:)`; their transcripts and probes are unchanged because the
  moves are the same list.
- **R2:** `GoldenDrawingState` and `GoldenFrameSuite.drawingProblems(label:frame:state:)` — the eight checks of the
  identical body in one place; each adopter builds the state from its drawing in one initializer call; Polar is the
  fourth user. Color Alchemy Spires adopts with `celebrationFactor` nil (its body has
  no celebration check, its other seven texts and order are R2's); Harmonic Archipelago keeps its body (its second
  text, "interference <reason>", is not R2's) and adopts R1 only (analyze amendment I2).
- Proof: the adopters' Session and GoldenFrame suites on sim-27.2 and sim-26.5 before and after (`adopters-before-*`,
  `adopters-*`), every pin, transcript and `PROBE` line equal; their host regressions with `--only host`; their package
  manifests re-recorded only for the edited test files' hashes.
- Rejected: an eighth and ninth copy (owner ruling 2026-12-03); lifting the memory frame (no saving); a protocol over
  the games' drawings for R2 (the drawings' properties are internal and differ per game; a value is enough).
