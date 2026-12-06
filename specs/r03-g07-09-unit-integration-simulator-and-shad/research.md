# Research: R03-G07-09 — Bessel Fountain: Unit, integration, simulator and shader regression

**Date**: 2026-12-06 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-06)

- `BesselFountainSolver.solve(_:start:budget:)` → `solved(FountainWitness)`, `trivial(FountainWitness)`,
  `unsolvable(work:certificate:)`, `undecided(work:)`; `defaultBudget` 2,000,000. `FountainWitness` (target
  `FountainSetting`, steps `[FountainMove]` with `slot`, `dial` (`mode` or `level`) and `direction` ±1, changedSlots,
  raisingSettings, work, contrast, certificate, `isUnique` = raisingSettings == 1).
- `FountainCurriculum.load()` (100 `FountainCurriculumEntry`: index, band, level, target, steps, stepCount,
  changedSlots, raisingSettings, contrast, idea, note, palette, variety) and its `digest`; the R03-G07-03 pin
  `0fad941534227e9b86996385b464ca28843120f8a57cd9da363c6081f244fbcf` (`BesselFountainCurriculumTests.pinnedDigest`).
  The level's `budget` counts steps (bf-001: 1 step, budget 5; bf-037: 5 steps, budget 8; bf-100: 12 steps, budget
  14).
- `BesselFountainReplay.actions(for:)` (the witness's steps on ticks 1 … n with the canonical control
  `BesselFountainAction.controlID(slot:dial:)`, then a commit on tick n + 1) and `verify(_:witness:)`.
- `BesselFountainPlay`: actions `.step(slot:dial:direction:control:tick:)`, `.undo`, `.redo`, `.restart`,
  `.commit(control:tick:)`; `FountainStatus` playing, solved, blocked(`FountainReason`: crownUnmet, lidContact, …),
  failed(failure); refusals `FountainRejectReason` (staleTick, levelLimit, budgetExhausted, …).
- `BesselFountainExperienceCore` (R03-G07-08): 12 controls (`fountain.step`, `play.undo|redo|restart|commit`,
  `level.open`, `hint.next`, `watch.start|step|stop`, `settings.tutorial|clues`), `qualityTiers` 4, digest domain
  `r03-g07.bessel-fountain.v2`, the shared `PuzzleExperienceCore`.
- `FountainLookTable.standard` (tiers 0 … 3); `FountainPartClass` water 0 … tileUnused 11 (12 classes; the backdrop
  shaded apart); `FountainShading.color(class:normal:toViewer:…)` (the CPU twin).
- `BesselFountainShaders` (internal; tests use `@testable import`): `vertex` / `vertexName`
  (`bessel-fountain-lit.vert`), `backdropVertex` / `backdropVertexName` (`bessel-fountain-backdrop.vert`),
  `fragmentName(program:)` for programs 0 … 13 (rim, emitter, pump, crowns, lids, sheet, backdrop, emitter / crowns /
  lids highlight, crowns and lids clue, crowns and lids highlight-clue), `programOrder`, `expanded(_:named:)`.
- `BesselFountainLitDrawing` (`gpuParts`, `fallbackReason`, `releaseGPU()`, `setBeat`, `setLook`, `setHighlight`,
  `setClues`, `setCelebration`, `update(setting:)`) and `BesselFountainGeometryDrawing` (`gpuParts`, `releaseGPU()`);
  `BesselFountainInputView` (drags around an emitter's mode dial or along its level dial, an adjustable element per
  dial whose increment and decrement go through the controller's `accessibility(_:control:state:tick:)`).
- `BesselFountainLitStillTests`: the R03-G07-05 framing (`entry`, `scene`, `look`, `drawing(_:setting:tier:…)`,
  `stillIDs` bf-001 … bf-081).
- `BesselFountainLookParityTests`: class grids at tier 0 (water at ramps 0, 0.5, 1 and the other classes), six tier
  grids (water and lidClear at tiers 1 … 3) and highlight grids, through the shared `ParityGrid.inspect`.
- Gradient Locksmith R03-G06-09: `LockRegression` on `RegressionCheck`, `LockGolden.frames`, the golden-frame,
  parity, session and memory suites on the shared pieces, and `scripts/gradient_locksmith_regression.py`
  (`Settings.for_game`).

## D1 Parity bound

- **Decision:** the R03-G07-05 bound in code, 2/255 per channel, as the spec states.
- **Alternatives:** 0/255 (tighter than the accepted bound; would fail on a future runtime).

## D2 Alteration kinds and where each is caught

| Kind | Caught by | Named part |
|---|---|---|
| level layout (a crown band changed: 0 or 2 raising settings) | `FountainRegression.check` (host) | `unique`, `fewest` |
| budget (bf-037 8 → 4) | same | `budget`, `witness` |
| witness target (one slot's level changed) | same | `target`, `witness` |
| witness steps (one step's direction flipped) | same | `moves`, `witness` |
| curriculum digest | same, level `catalog` | `digest` |
| save byte, kept solution | R03-G07-08 strict restore (Scene host) via shared `PuzzleSaveAlteration` | the refusal |
| golden frame | `GoldenManifest.alterationProblems` (simulator) | frame key |
| shader source | `ShaderSourcePins.check` on 16 expanded sources (simulator) | shader name |

Each host alteration test expects the named failure present and no failure of any other level.

## D3 Witness replay

- **Decision:** `RegressionCheck.replay` with the Fountain's closures: a fresh `BesselFountainPlay` of the entry's
  level, the actions of `BesselFountainReplay.actions(for:)` built from the stored steps (ticks 1 … n, the canonical
  control of each step, then the commit at n + 1); the status must be solved with exactly `stepCount` steps spent
  and the setting equal to the stored target. Pure Core replay in the checker (host); the experience-core replay
  (`fountain.step`, `play.commit`) in the Scene test through the shared `CoreDriver.witnessRun`.
- **Alternatives:** setting the target directly (would leave the stored steps, which the hint ladder and watching use,
  unreplayed).

## D4 Golden set

- **Decision:** spec clarification 1; frames at the stored target settings with the R03-G07-05 framing of
  `BesselFountainLitStillTests` at 256 × 256, beat 0, clues off, no highlight, no celebration, no glow pass.

## D5 Manifest, pins and regeneration

- **Decision:** the shared `GoldenManifest.checkOrWrite` written only with `VC_WRITE_GOLDENS=1` to the source fixture,
  then the test fails on purpose; the 16 shader pins start as `RECORD` and are filled from the iOS 27.2 run through
  `GoldenFrameSuite.shaderSources` and `ShaderSourcePins.check`.

## D6 Session

- **Decision:** spec clarification 3 on the shared `PuzzleSessionTestHosting` defaults and `PuzzleSessionScript`
  (`staleAndLocked`, `saveRestoreWatch`); the input view is driven through its internal handlers as in
  `BesselFountainInputTests` (a drag along slot 0's level dial by one step down, its level element's increment); the
  transcript through `SessionTranscript.checkOrWrite` and `SessionCheckpoint.probe`.

## D7 Quality tiers

- **Decision:** `qualityTiers` is 4 since R03-G07-05; the shared `TierChecks.problems` proves a tier change leaves the
  digest and save bytes unchanged and reset keeps the tier; each tier has its own goldens and parity grids.

## D8 Memory cycles and the command

- **Decision:** spec clarification 5 through `PuzzleMemoryCycles.run` with the shared
  `FootprintCycles.recordMessages` frame (N1 of R03-G06-09); the command's settings through
  `Settings.for_game("BesselFountain", "bessel-fountain", …)`: two simulator runs per runtime (golden frames alone with
  `TEST_RUNNER_VC_WRITE_STILLS` naming `docs/apps/bessel-fountain/stills-golden/ios27|ios26`; every other suite except
  memory), the memory part with `TEST_RUNNER_BESSEL_FOUNTAIN_MEMORY_ISOLATED=1` (never sharing a run with a still
  suite); no presenter run and no package part until R03-G07-10.

## D9 Round-three copy check of the six earlier games' regression code

Read-only check 2026-12-06 of the Regression, Golden, RegressionTests, GoldenTests, GoldenFrameTests, SessionTests and
MemoryTests files of Locksmith, Spires, Archipelago, Prism, Ripple and Helix with a windowed clone detector (8
normalized lines, names kept, the game name replaced). Already shared and used: every piece of R03-G02-09 …
R03-G06-09 (M1–M8, N1).

- Runs present in all six games: the session test's import list, the session host's doc comment and its constants
  (`guideFrame`, `frameSize`, `beat`, `tier`) with game-specific neighbours (viewport, element bases): declarations
  of game values, not logic; kept.
- Runs in five games: the golden-frame suite's imports and `frameCount` / fragment-class table (game part classes);
  the session's checkpoint calls of the shared script (game arguments); kept.
- Runs in two or three games (session `experienceAction` mappings, memory `prepare`, golden render closures) bind
  game types; kept, as judged at R03-G06-09.

- **Decision:** no lift; the Fountain is written on the shared pieces with only its settings and fixtures; no earlier
  game's file changes.
- **Alternatives:** a shared session-host base class carrying the four constants (a protocol default would hide
  per-game choices and change no behaviour; rejected as churn across six games).
