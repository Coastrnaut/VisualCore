# Research: R03-G04-09 — Harmonic Archipelago: Unit, integration, simulator and shader regression

**Date**: 2026-12-04 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-04)

- `HarmonicArchipelagoSolver.solve(_:start:budget:) throws(ArchipelagoSolverError) -> ArchipelagoSolverResult`,
  `defaultBudget` 1,000,000; `ArchipelagoWitness` (target, tunes, fewestMoves, solvingSettings, work, contrast,
  certificate, `isUnique`). `fewestMoves` counts changed controls; `tunes` are the single ±1 tunes from the start to
  the target (per island its mode, then its phase, the shorter way round).
- `ArchipelagoCurriculum` (schema 1; 100 `ArchipelagoCurriculumEntry`: index, band, level, target, tunes,
  tuneCount, fewestMoves, solvingSettings, contrast, idea, note, palette, variety) and its `digest`; the R03-G04-03
  pin `552e690df96243839420938270695ffc18610afce1f349d764dd2628af5c80b2`. `HarmonicArchipelagoLevel.budget` counts
  tunes; entry invariants `tuneCount == tunes.count`, `solvingSettings == 1`, `tuneCount ≤ budget`.
- `HarmonicArchipelagoExperienceCore` (R03-G04-08): 15 controls (`island.tuneMode|tunePhase|setMode|setPhase`,
  `play.undo|redo|restart|commit`, `level.open`, `hint.next`, `watch.start|step|stop`, `settings.tutorial|clues`),
  `qualityTiers` 4, digest domain `r03-g04.harmonic-archipelago.v2`, the shared `PuzzleSession` and `PuzzleSave`.
- `ArchipelagoLookTable.standard` (tiers 0 … 3); `ArchipelagoPartClass` island 0, membrane 1, stone 2, storm 3;
  `ArchipelagoShading` (the CPU twin).
- `HarmonicArchipelagoShaders.vertex`, `expanded(_:named:)`, `expandedFragment(partClass:)`, `vertexName`,
  `fragmentName(partClass:)` (internal; the tests use `@testable import`); includes `vc/lighting.glsl`,
  `vc/surface.glsl`, `vc/wave.glsl`, `vc/fit.glsl`, `vc/color.glsl`.
- `HarmonicArchipelagoLitDrawing` (`gpuParts`, `releaseGPU()`, `setBeat`, `setReduceMotion`, glow through
  `EffectScene`) and `HarmonicArchipelagoGeometryDrawing` (`gpuParts`, `releaseGPU()`);
  `HarmonicArchipelagoInputView` (accessibility elements with values).
- `HarmonicArchipelagoLookParityTests`: `toleranceBytes` 2 (the R03-G04-05 bound), cases at tier 0, and its own
  `worstError(_:width:height:table:)` (lines 232-250), the same cell rule as the shared `ParityGrid.worstError`.
- Prism Symphony R03-G03-09: `PrismRegression` on `RegressionCheck`, `PrismGolden.frames`, the golden-frame, parity,
  session and memory suites on `RegressionFixtures`, `GoldenFrameRender`, `ParityGrid` and `FootprintCycles.run`,
  `scripts/prism_symphony_regression.py` (settings for `scripts/experience_regression.py`) and its script test class.

## D1 Parity bound

- **Decision:** the parity grids use the R03-G04-05 bound in code, 2/255 per channel, as the spec states.
- **Alternatives:** 0/255 (the R03-G04-05 runs measured 0, but a tighter bound than the code's accepted one would
  fail on a future runtime without a real change).

## D2 Alteration kinds and where each is caught

| Kind | Caught by | Named part |
|---|---|---|
| level geometry (a stepping stone removed) | `ArchipelagoRegression.check` (host) | `unique` or `fewest` |
| budget (ha-037 7 → 3) | same | `budget`, `witness` |
| witness target (one island's mode index changed) | same | `target`, `witness` |
| witness tunes (one tune's sign flipped) | same | `tunes`, `witness` |
| curriculum digest | same, level `catalog` | `digest` |
| save byte, kept solution | R03-G04-08 strict restore (Scene host), reused | the restore's rejection |
| golden frame | `GoldenManifest.mismatches` (simulator) | frame key |
| shader source | `ShaderSourcePins.mismatches` on 5 expanded sources (simulator) | shader name |

Each host alteration test expects the named failure present and no failure of any other level.

## D3 Witness replay

- **Decision:** open the entry's level in a fresh play, then the stored tunes in order as `island.tuneMode` /
  `island.tunePhase` (island, ±1) at ticks 0, 1, 2, …, then `play.commit`; the outcome must be `solved` with exactly
  `tuneCount` moves spent and the final setting equal to the stored target. Pure Core replay through
  `HarmonicArchipelagoPlay` in the checker (host); the experience-core replay in the Scene test.
- **Alternatives:** direct sets (`island.setMode|setPhase`), one per changed control (would check `fewestMoves`
  only and leave the stored tunes, which the hint ladder and watch use, unreplayed).

## D4 Golden set

- **Decision:** spec clarification 1; frames drawn at the stored target setting with the R03-G04-05 framing of
  `HarmonicArchipelagoLitStillTests` at 256 × 256, beat 0, membrane tick 0, no glow pass.

## D5 Manifest, pins and regeneration

- **Decision:** the shared `GoldenManifest` text (sorted keys, two-space indent, one LF) written only with
  `VC_WRITE_GOLDENS=1` to the source fixture, then the test fails on purpose; the 5 shader pins start as `RECORD`
  and are filled from the iOS 27.2 run.

## D6 Session

- **Decision:** spec clarification 3; the input view is driven through its internal handlers as in
  `HarmonicArchipelagoInputTests` (a crown twist for the phase tune, the island element's accessibility increment for
  the mode tune); transcript through the shared `SessionTranscript` and `RegressionFixtures`.

## D7 Quality tiers

- **Decision:** `qualityTiers` is 4 since R03-G04-08; this feature adds the test that a tier change leaves the
  digest unchanged and that each tier has its own goldens and parity grids.

## D8 Memory cycles and the command

- **Decision:** spec clarification 5 through `RenderMemoryCycle.run` and `FootprintCycles.run`; the command's settings
  mirror Prism's (two simulator runs per runtime: golden frames alone with `TEST_RUNNER_VC_WRITE_STILLS` naming
  `docs/apps/harmonic-archipelago/stills-golden/ios27|ios26`; every other suite except memory; the memory part with
  `TEST_RUNNER_HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED=1`); no presenter run and no package part until R03-G04-10.

## D9 Read-only comparison of the three earlier games' regression code, and what is lifted

Read-only audit 2026-12-04 of Prism's, Ripple's and Helix's regression sources, tests and scripts (P / R / H line
numbers in `Packages/ExperiencesRound03`). Pieces the three games hold three times, which Archipelago would copy a
fourth time:

- L1 core driver (`act`, `must`, tick, `digest(core)` over `DigestBuilder`): Save tests P 40-60, 187 / R 37-60, 153 /
  H 36-74, 132 (and Archipelago's own copy at R03-G04-08, SaveTests 44, 212) → **lift** `CoreDriver<Core>`
  (VisualCoreTestSupport);
- L2 pure witness replay (fresh play, actions at ticks 0, 1, 2, …, commit, solved, moves spent): Core regression
  P 99-108 / R 81-93 / H 88-99 → **lift** `RegressionCheck.replay` (VisualCoreExperience, closures for the game's
  play);
- L3 regression-test helpers (`expected(level:parts:)`, `texts`, well-formed failures, the shipped band loop with
  its probe, the last-hex-digit digest flip): RegressionTests P 67, 90 / R 99-133, 263-269 / H 100-121, 235-237 →
  **lift** `RegressionExpect` (VisualCoreTestSupport);
- L4 golden-set shape (21 frames, keys, hero last, every level in the catalog): Golden tests P 82-131 / R 186-235 /
  H 177-223 → **lift** `GoldenFrameSet.problems(...)` (VisualCoreExperience);
- L5 tier independence (clamped tiers, reset keeps the tier, digest and save bytes equal at every tier): Golden tests
  P 239-273 / R 148-182 / H 140-173 → **lift** `TierChecks.problems` (VisualCoreTestSupport);
- L6 golden-frame bodies (manifest names every frame, compare or write the manifest, alterations named, unrecorded
  and mismatched shader pins): GoldenFrame tests P 141-306 / R 135-316 / H 146-321, and Prism's and Helix's local
  wrappers of `RegressionFixtures` (P 62-76, H 84-111, 265-281) → **lift** `GoldenManifest.checkOrWrite`,
  `GoldenManifest.alterationProblems` and `ShaderSourcePins.check` (VisualCoreTestSupport); the wrappers go;
- L7 parity scene and grid geometry (`LookParityScene`, equal but for its uniform writer, P 43 / R 27 / H 24 / A 44;
  `normal`, `toViewer`) and the inline grid comparisons that repeat `ParityGrid` (P 262-282, R 196-215, H 171-190,
  A 234) → **lift** `ParityScene(fragment:name:setUniforms:)` (VisualCoreRendering, iOS) and
  `ParityGrid.normal` / `toViewer` (VisualCoreTestSupport); every grid goes through `ParityGrid.worstError`;
- L8 memory test frame (record the messages, the isolated switch, the "not isolated" note): Memory tests P 45-103 /
  R 46-110 / H 47-112 → **lift** `FootprintCycles.recordRun` (VisualCoreTestSupport);
- L9 session transcript tail (compare or write, probe line) and the watch-to-end loop: Session tests P 589-642 /
  R 572-617, 342-356 / H 513-551, 328-352 → **lift** `SessionTranscript.checkOrWrite` and `SessionCheckpoint.probe`
  (VisualCoreTestSupport); the watch loop through `CoreDriver.watchToEnd`;
- L10 script settings (identical PACKAGE, SCHEME, PARTS, RUNTIMES, MEMORY_DESTINATION, MAX_SECONDS; test lists from
  the module prefix; Helix's pass-throughs at 109-128) → **lift** `Settings.for_game(...)` in
  `scripts/experience_regression.py`; the four scripts keep only their differences.

Kept per game (game rules or game types): the per-entry parts of `check(entry:)`; the alteration recipes (level
geometry differs); the CPU twin, `expectedTable` and fragment text; the 12 session steps (input differs); the
drawing built for a frame; the session host's action mapping, which the shared driver takes as closures.

- **Decision:** lifts L1–L10, each with `///` docs, host tests (the iOS one through the games' simulator runs), the
  API baseline and the documented-API check. Prism, Ripple and Helix adopt them in their regression code, tests and
  scripts with every fixture, pin, digest, probe line and script output byte-identical (script tests unchanged
  except for the new class); Archipelago's R03-G04-08 save tests adopt L1.
- **Alternatives:** no lift (a fourth copy, owner ruling 2026-12-03); a generic session host with game-typed views
  (the save-byte flip loop and the kept-solution rebuild too) — closures for every step would make the shared piece
  larger than the copies; recorded for the round-four regression.
