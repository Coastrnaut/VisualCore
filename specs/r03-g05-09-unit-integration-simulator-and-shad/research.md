# Research: R03-G05-09 — Color Alchemy Spires: Unit, integration, simulator and shader regression

**Date**: 2026-12-05 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-05)

- `ColorAlchemySpiresSolver.solve(_:start:budget:) throws(SpireSolverError) -> SpireSolverResult` (`solved`,
  `trivial`, `unsolvable`, `undecided`), `defaultBudget` 1,000,000; `SpireWitness` (target, moves, changedPlinths,
  solvingStackings, work, contrast, certificate, `moveCount`, `isUnique`). The moves are every lift first (plinths in
  ascending cell order, each from its top down to the common bottom part), then every place (ascending cells, bottom
  up).
- `SpireCurriculum` (schema 1; 100 `SpireCurriculumEntry`: index, band, level, target, moves, moveCount,
  changedPlinths, solvingStackings, contrast, idea, note, palette, variety) and its `digest`; the R03-G05-03 pin
  `9b05a9f4fd6cb3520afed89bcbd14310774162a2432b765fd076cf30ac9484a3` (`ColorAlchemySpiresCurriculumTests`).
  `ColorAlchemySpiresLevel.budget` counts moves (cas-001: 1 move, budget 5; cas-037: 3, budget 6; cas-100: 7,
  budget 9). Every entry has `solvingStackings` 1; the longest witness has 11 moves.
- `ColorAlchemySpiresExperienceCore` (R03-G05-08): 13 controls (`spire.place`, `spire.lift`,
  `play.undo|redo|restart|commit`, `level.open`, `hint.next`, `watch.start|step|stop`, `settings.tutorial|clues`),
  `qualityTiers` 4, digest domain `r03-g05.color-alchemy-spires.v2`, the shared `PuzzleExperienceCore`.
- `SpireLookTable.standard` (tiers 0 … 3); `SpirePartClass` stone 0, glass 1, tip 2, rock 3, beam 4, emitter 5,
  receiver 6; `SpireShading` (the CPU twin) and `SpireBeamShading`.
- `ColorAlchemySpiresShaders` (internal; tests use `@testable import`): `vertex` / `vertexName`
  (`color-alchemy-spires-lit.vert`), `backdropVertex` / `backdropVertexName` (`color-alchemy-spires-backdrop.vert`),
  `fragment(program:)` and `fragmentName(program:)` for programs 0 … 8 (`programOrder`: backdrop, spire, spire
  highlight, rock, rock highlight, beam, beam highlight, beam clue, beam highlight clue), `expanded(_:named:)`.
- `ColorAlchemySpiresLitDrawing` (`gpuParts`, `releaseGPU()`, `setBeat`, `setLook`, `setClues`, `setHighlight`, glow
  through `EffectScene`) and `ColorAlchemySpiresGeometryDrawing` (`gpuParts`, `releaseGPU()`);
  `ColorAlchemySpiresInputView` (touch carries through `SceneInputHost`, adjustable plinth elements, the "Lift top
  disc" named action through the pure controller's `accessibility(_:control:state:tick:)`).
- `ColorAlchemySpiresLookParityTests` (R03-G05-05 … 07): 28 tier-0 grids, three decode grids, `glass-tier3` and seven
  highlight grids, all through the shared `ParityScene`, `ParityRun.draw` and `ParityGrid`.
- `ColorAlchemySpiresLitStillTests`: the R03-G05-05 framing (`effectScene(_:stacks:tier:)`, `litDrawing(in:)`).
- Harmonic Archipelago R03-G04-09: `ArchipelagoRegression` on `RegressionCheck`, `ArchipelagoGolden.frames`, the
  golden-frame, parity, session and memory suites on the shared pieces (L1–L10 of R03-G04-09), and
  `scripts/harmonic_archipelago_regression.py` (`Settings.for_game`).

## P1 Shader pin count (correction at plan)

- **Decision:** 11 pins, not 10: the backdrop has its own vertex stage (`backdropVertex`), so the pins are the two
  vertex stages and the nine fragment programs. Spec clarification 2 and the limits line are corrected.

## D1 Parity bound

- **Decision:** the R03-G05-05 bound in code, 2/255 per channel, as the spec states.
- **Alternatives:** 0/255 (measured today, but tighter than the accepted bound and would fail on a future runtime).

## D2 Alteration kinds and where each is caught

| Kind | Caught by | Named part |
|---|---|---|
| level layout (a rock turned into a plinth) | `SpireRegression.check` (host) | `unique` or `fewest` |
| budget (cas-037 6 → 2) | same | `budget`, `witness` |
| witness target (one plinth's top kind changed) | same | `target`, `witness` |
| witness moves (one place's kind changed) | same | `moves`, `witness` |
| curriculum digest | same, level `catalog` | `digest` |
| save byte, kept solution | R03-G05-08 strict restore (Scene host), reused | the restore's rejection |
| golden frame | `GoldenManifest.alterationProblems` (simulator) | frame key |
| shader source | `ShaderSourcePins.check` on 11 expanded sources (simulator) | shader name |

Each host alteration test expects the named failure present and no failure of any other level.

## D3 Witness replay

- **Decision:** `RegressionCheck.replay` with Spires' closures: a fresh `ColorAlchemySpiresPlay` of the entry's level,
  the stored moves in order at ticks 0, 1, 2, … (`[cell, kind]` → place, `[cell, −1]` → lift), then the commit; the
  status must be solved with exactly `moveCount` moves spent and the stacks equal to the stored target. Pure Core
  replay in the checker (host); the experience-core replay (`spire.place`, `spire.lift`, `play.commit`) in the Scene
  test through the shared `CoreDriver`.
- **Alternatives:** placing the target stacks directly (would check the target only and leave the stored moves, which
  the hint ladder and watching use, unreplayed).

## D4 Golden set

- **Decision:** spec clarification 1; frames at the stored target stacking with the R03-G05-05 framing of
  `ColorAlchemySpiresLitStillTests` at 256 × 256, beat 0, clues off, no highlight, no glow pass.

## D5 Manifest, pins and regeneration

- **Decision:** the shared `GoldenManifest.checkOrWrite` (sorted keys, two-space indent, one LF) written only with
  `VC_WRITE_GOLDENS=1` to the source fixture, then the test fails on purpose; the 11 shader pins start as `RECORD` and
  are filled from the iOS 27.2 run through `ShaderSourcePins.check`.

## D6 Session

- **Decision:** spec clarification 3; the input view is driven through its internal handlers as in
  `ColorAlchemySpiresInputTests` (a touch carry from the tray pad of kind k to a plinth for the place; the plinth
  element's "Lift top disc" action for the lift); the transcript through the shared `SessionTranscript.checkOrWrite`
  and `SessionCheckpoint.probe`; the watch loop through `CoreDriver.watchToEnd`.

## D7 Quality tiers

- **Decision:** `qualityTiers` is 4 since R03-G05-05; the shared `TierChecks.problems` proves that a tier change
  leaves the digest and save bytes unchanged and that reset keeps the tier; each tier has its own goldens and parity
  grids.

## D8 Memory cycles and the command

- **Decision:** spec clarification 5 through `RenderMemoryCycle.run` and `FootprintCycles.recordRun`; the command's
  settings through `Settings.for_game("ColorAlchemySpires", "color-alchemy-spires", …)`: two simulator runs per
  runtime (golden frames alone with `TEST_RUNNER_VC_WRITE_STILLS` naming
  `docs/apps/color-alchemy-spires/stills-golden/ios27|ios26`; every other suite except memory), the memory part with
  `TEST_RUNNER_COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED=1` (the memory suite never shares a run with a still suite, the
  R03-G05-08 lesson); no presenter run and no package part until R03-G05-10.

## D9 Read-only comparison of the four earlier games' regression code, and what is lifted

Read-only audit 2026-12-05 of Archipelago's (A), Prism's (P), Ripple's (R) and Helix's (H) regression sources, tests
and scripts (line numbers in `Packages/ExperiencesRound03`). Already shared and used by all four (not lifted again):
`RegressionCheck.catalog|entry|replay`, `RegressionExpect`, the `RegressionBodies` golden-frame bodies
(`GoldenManifest.namingProblems|checkOrWrite|alterationPins|alterationProblems`, `ShaderSourcePins.check`),
`FootprintCycles.recordRun`, `SessionCheckpoint.probe`, `SessionTranscript.checkOrWrite`, `WatchRun.watchToEnd`,
`CoreDriver`, `TierChecks`, `RegressionFixtures.flipped|firstQuote`, `GoldenFrameSet.frames|problems`, `ParityGrid`,
`ParityRun.draw`, `Settings.for_game`. Pieces still held four times (three for those generic over
`PuzzleExperienceCore`, which Helix is not), which Spires would copy a fifth time:

- M1 golden-frame scaffolding (`keyTiers`/`wanted`, the manifest and pin loaders, `shaderSources()` with its record
  task, the committed pins): GoldenFrame tests A 75-158 / P ~60-113 / R / H 87-99 → **lift** `GoldenFrameSuite`
  (VisualCoreTestSupport): `keyTiers(_:)`, `wanted(_:)`, `pinsOrIssue(bundle:)`, `shaderSources(vertex:fragments:)`,
  `committedPins(bundle:writing:)`; the four `@Test` bodies keep their drawing and probe text;
- M2 parity-grid inspection (issues empty, `covers`, `worstError`, the PROBE line, cell count, bound): A 194-209 /
  P 186-198, 306-323 / R 185-217 / H 186-213 → **lift** `ParityGrid.inspect(pixels:width:height:grid:expected:
  tolerance:name:probe:) -> (worst: Int?, problems: [String])`, the label passed in (`look-parity`, `parity-grid`,
  `golden-parity` unchanged);
- M3 Scene alterations and the witness through the core: `refusal(_:catalog:)` (×4 identical), the flipped save byte
  (A 99-122 ≈ P 124-148, Prism's extra `quote + 1` position kept as an argument), the kept-solution alteration
  (A 124-163 ≈ P 150-191; only "alter one action" differs), the witness run (A 165-193, ×4; the controls per move
  differ) → **lift** `PuzzleSaveAlteration.refusal`, `flippedByteProblems`, `keptProblems` and
  `CoreDriver.witnessRun` (VisualCoreTestSupport, generic over `PuzzleSessionGame` / `PuzzleExperienceCore`);
- M4 regression-test fixtures: `pair`, `parts(_:level:)` and the digest-alteration test (A 46-117, 327-339 /
  H 46-114 / R 55-120) → **lift** `RegressionExpect.pair`, `parts(_:level:)`, `digestAlterationProblems(check:)`; A's
  inline replay (A 215-242) adopts `RegressionCheck.replay`;
- M5 memory body (constants, the `cycle(_:gpuParts:label:)` wrapper, prepare and tier set, the isolated key from the
  name): A 49-57 = H 55-64 / P / R → **lift** `FootprintCycles.isolatedKey(game:)` and
  `PuzzleMemoryCycles.run(name:prepare:drawings:)` (VisualCoreRendering test-support side, iOS);
- M6 the session tail: steps save, restore, watch-start and watch-end with the names check and the transcript
  (A 586-652 / P 561-625 / R / H 460-521), and step 3 (stale and locked) → **lift**
  `PuzzleSessionScript.saveRestoreWatch` and `staleAndLocked` over a small `PuzzleSessionHosting` protocol (the core,
  a fresh host, `checkpoint(name:)`), adopted by A, P and R (Helix is not a `PuzzleExperienceCore`; its tail stays);
- M7 script-test classes (5715, 5954, 6092, 6231 in `scripts/test_scripts.py`, same methods with the module swapped)
  → **lift** a `GameRegressionScriptCase` mixin (`MODULE`, `NAME`, `TOOL`); the four classes keep their names and
  test ids;
- M8 the stills switch read by hand (A `GuideTests:194`, `PersistenceStillTests:162` and 17 reads in P, R, H) →
  adopt the shared `RegressionFixtures.stillsFolder`.

Kept per game (game rules or game types): the per-entry parts of `check(entry:)`; the alteration recipes; the CPU
twin, expected tables and fragment text; the session's gesture steps (twist, carry, VoiceOver), the frame-digest
drawing setup, the tutorial cases and the compile call; the drawing built for a golden frame.

- **Decision:** lifts M1–M8, each with `///` docs, host tests (the iOS ones through the games' simulator runs), the
  API baseline and the documented-API check. Archipelago, Prism and Ripple (and Helix where the piece is not tied to
  `PuzzleExperienceCore`: M1, M2, M4, M5, M7, M8) adopt them with every fixture, pin, digest, probe line, transcript
  and script output byte-identical; Spires is written on them.
- **Alternatives:** no lift (a fifth copy, owner ruling 2026-12-03); a full generic session host owning drain, apply
  and the refusal text (the tick rule, the element filter and the output shape differ in all four; closures for each
  would make the shared piece larger than the copies; the tail and step 3 are lifted instead); regenerating the
  earlier games' fixtures (forbidden).
