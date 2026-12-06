# Research: R03-G06-09 — Gradient Locksmith: Unit, integration, simulator and shader regression

**Date**: 2026-12-06 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-06)

- `GradientLocksmithSolver.solve(_:start:budget:)` → `solved(LockWitness)`, `trivial(LockWitness)`,
  `unsolvable(work:certificate:)`, `undecided(work:)`; `defaultBudget` 1,000,000. `LockWitness` (target `LockOffsets`,
  turns `[LockMove]` with `wheel` and `direction` ±1, changedWheels, openingSettings, work, contrast, certificate,
  `isUnique` = openingSettings == 1).
- `LockCurriculum.load()` (100 `LockCurriculumEntry`: index, band, level, target, turns, turnCount, changedWheels,
  openingSettings, contrast, idea, note, palette, variety) and its `digest`; the R03-G06-03 pin
  `86a647185391f4b99ed1193fc8267f733a5542d9b90bf9c411e54df80a36cc80` (`GradientLocksmithCurriculumTests`). The level's
  `budget` counts turns (gl-001: 1 turn, budget 5; gl-037: 5 turns, budget 8; gl-100: 12 turns, budget 14).
- `GradientLocksmithPlay`: actions `.turn(wheel:direction:control:tick:)`, `.undo`, `.redo`, `.restart`,
  `.commit(control:tick:)`; `LockStatus` playing, solved, blocked(reason), failed(failure); a turn costs one move
  however many geared followers it drives.
- `GradientLocksmithExperienceCore` (R03-G06-08): 12 controls (`lock.turn`, `play.undo|redo|restart|commit`,
  `level.open`, `hint.next`, `watch.start|step|stop`, `settings.tutorial|clues`), `qualityTiers` 4, digest domain
  `r03-g06.gradient-locksmith.v2`, the shared `PuzzleExperienceCore`.
- `LockLookTable` (tiers 0 … 3); `LockPartClass` glass 0, silver 1, gold 2, stem 3, ring 4, dim 5, belt 6, hubOpen 7,
  hubClosed 8; `LockShading.color(class:normal:toViewer:…)` (the CPU twin).
- `GradientLocksmithShaders` (internal; tests use `@testable import`): `vertex` / `vertexName`
  (`gradient-locksmith-lit.vert`), `backdropVertex` / `backdropVertexName` (`gradient-locksmith-backdrop.vert`),
  `fragmentName(program:)` for programs 0 … 11 (wheel, pins, belt, hub, backdrop, wheel/pins/belt highlight, wheel and
  pins clue, wheel and pins highlight-clue), `programOrder`, `expanded(_:named:)`.
- `GradientLocksmithLitDrawing` (`gpuParts`, `fallbackReason`, `releaseGPU()`, `setBeat`, `setLook`, `setHighlight`,
  `setClues`, `setCelebration`, `update(offsets:)`) and `GradientLocksmithGeometryDrawing` (`gpuParts`,
  `releaseGPU()`); `GradientLocksmithInputView` (touch drags of a free wheel through `SceneInputHost`, an adjustable
  element per wheel whose increment and decrement go through the controller's `accessibility(_:control:state:tick:)`,
  a static element per pin).
- `GradientLocksmithLitStillTests`: the R03-G06-05 framing (`entry`, `scene`, `look`, `drawing(_:offsets:tier:)`).
- Color Alchemy Spires R03-G05-09: `SpireRegression` on `RegressionCheck`, `SpireGolden.frames`, the golden-frame,
  parity, session and memory suites on the shared pieces (M1–M8 of R03-G05-09), and
  `scripts/color_alchemy_spires_regression.py` (`Settings.for_game`).

## D1 Parity bound

- **Decision:** the R03-G06-05 bound in code, 2/255 per channel, as the spec states.
- **Alternatives:** 0/255 (tighter than the accepted bound; would fail on a future runtime).

## D2 Alteration kinds and where each is caught

| Kind | Caught by | Named part |
|---|---|---|
| level layout (a pin's hue changed: two settings or none) | `LockRegression.check` (host) | `unique`, `fewest` |
| budget (gl-037 8 → 4) | same | `budget`, `witness` |
| witness target (one wheel's offset changed) | same | `target`, `witness` |
| witness turns (one turn's direction flipped) | same | `moves`, `witness` |
| curriculum digest | same, level `catalog` | `digest` |
| save byte, kept solution | R03-G06-08 strict restore (Scene host) via shared `PuzzleSaveAlteration` | the refusal |
| golden frame | `GoldenManifest.alterationProblems` (simulator) | frame key |
| shader source | `ShaderSourcePins.check` on 14 expanded sources (simulator) | shader name |

Each host alteration test expects the named failure present and no failure of any other level.

## D3 Witness replay

- **Decision:** `RegressionCheck.replay` with Locksmith's closures: a fresh `GradientLocksmithPlay` of the entry's
  level, the stored turns in order at ticks 0, 1, 2, … (`.turn(wheel:direction:control:tick:)` with the canonical
  control `wheel.<n>` of `GradientLocksmithAction.controlID(wheel:)`; amended at implement, agent A: the play refuses
  any other control), then the commit; the status must be solved with exactly `turnCount` turns spent and the
  offsets equal to the stored target. Pure Core replay in the checker (host); the experience-core replay
  (`lock.turn`, `play.commit`) in the Scene test through the shared `CoreDriver.witnessRun`.
- **Alternatives:** setting the target offsets directly (would leave the stored turns, which the hint ladder and
  watching use, unreplayed).

## D4 Golden set

- **Decision:** spec clarification 1; frames at the stored target offsets with the R03-G06-05 framing of
  `GradientLocksmithLitStillTests` at 256 × 256, beat 0, clues off, no highlight, no celebration, no glow pass.

## D5 Manifest, pins and regeneration

- **Decision:** the shared `GoldenManifest.checkOrWrite` written only with `VC_WRITE_GOLDENS=1` to the source fixture,
  then the test fails on purpose; the 14 shader pins start as `RECORD` and are filled from the iOS 27.2 run through
  `GoldenFrameSuite.shaderSources` and `ShaderSourcePins.check`.

## D6 Session

- **Decision:** spec clarification 3 on the shared `PuzzleSessionTestHosting` defaults and `PuzzleSessionScript`
  (`staleAndLocked`, `saveRestoreWatch`); the input view is driven through its internal handlers as in
  `GradientLocksmithInputTests` (a touch drag of wheel 1 by one sector, the wheel element's decrement); the transcript
  through `SessionTranscript.checkOrWrite` and `SessionCheckpoint.probe`.

## D7 Quality tiers

- **Decision:** `qualityTiers` is 4 since R03-G06-05; the shared `TierChecks.problems` proves a tier change leaves the
  digest and save bytes unchanged and reset keeps the tier; each tier has its own goldens and parity grids.

## D8 Memory cycles and the command

- **Decision:** spec clarification 5 through `PuzzleMemoryCycles.run` with the N1 frame; the command's settings through
  `Settings.for_game("GradientLocksmith", "gradient-locksmith", …)`: two simulator runs per runtime (golden frames alone
  with `TEST_RUNNER_VC_WRITE_STILLS` naming `docs/apps/gradient-locksmith/stills-golden/ios27|ios26`; every other suite
  except memory), the memory part with `TEST_RUNNER_GRADIENT_LOCKSMITH_MEMORY_ISOLATED=1` (never sharing a run with a
  still suite); no presenter run and no package part until R03-G06-10.

## D9 Round-three copy check of the five earlier games' regression code, and what is lifted

Read-only check 2026-12-06 of the Regression, Golden, RegressionTests, GoldenTests, GoldenFrameTests, SessionTests and
MemoryTests files of Spires (S), Archipelago (A), Prism (P), Ripple (R) and Helix (H) with a windowed clone detector
(8 normalized lines; once with names kept and the game name replaced, once with identifiers erased). Already shared
and used (not lifted again): every piece of R03-G02-09 … R03-G05-09, M1–M8 included.

- N1 the memory frame `frame(_:_:)` — `FootprintCycles.recordRun(cycles: plan.cycles, bound: plan.bound, isolatedKey:
  FootprintCycles.isolatedKey(game: plan.name), name: plan.name, earlyStop: …, footprint: { ProcessMemory.footprint()
  }, body: body).messages` — word for word in all five (S 43-49, A 45-51, H 52-58, P 51-57 with `.summarize`, R 51-58
  with a typed closure) → **lift** `FootprintCycles.recordMessages(name:cycles:bound:earlyStop:footprint:body:) ->
  [String]` (VisualCoreTestSupport; the isolated key derived from `name`); VisualCoreRendering may not depend on
  VisualCoreTestSupport (rule R5), so the game passes `ProcessMemory.footprint` and the plan's fields. The five adopt
  it with every memory line unchanged.
- Name-identical runs found only in two or three games and judged shapes (kept per game): the session host's
  initializer and `experienceAction` mapping (S/A: game types and controls), the memory `prepare` (S/A: game core and
  first id), the golden-frame test's render call (S/A/P: game drawing closures), `solved(_:)` (five games: the solver
  result types differ; a shared form needs a solver protocol the games do not share), the golden-frame fixture URL
  line (one call of the shared `RegressionFixtures.sourceURL`).
- Identifier-only runs across all five (the Core regression test's band loop, the golden test's frame list checks,
  the session's checkpoint calls) are calls of the shared pieces with game arguments: shapes, kept.

- **Decision:** lift N1 with `///` docs, a host test, the API baseline and the documented-API check; the five earlier
  games adopt it with every probe and memory line byte-identical (their memory suites rerun on both runtimes);
  Locksmith is written on it.
- **Alternatives:** no lift (a sixth copy, owner ruling 2026-12-03); a rendering-side test-support target owning the
  footprint read (a new product target for one call; rejected); a shared `solved` over a new solver protocol (would
  touch five solvers' public API for an eight-line switch).
