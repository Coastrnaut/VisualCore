# Implementation Plan: R02-G25-06 — Starlight Surveyors: polish and accessibility

**Branch**: `546-starlight-surveyors-polish-and-accessiblity` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Give Starlight Surveyors its polish and accessibility, following Crystal Quarry's R02-G24-06 (feature 536, as built) in
the same package: a pure feedback plan (announcement text and kind, haptic, trigger) from the old and new adapter core
with the texts of clarification Q1 (turns and zooms with the new angle or zoom, locks with the locked pose, unlocks,
undo and redo, each followed by the progress tail of the next checkpoint's required stars inside their lenses, any
glare, the checkpoints locked, the verdict and the actions left; a commit plans only its outcome; several records in
one change plan the last; an outcome waiting in the 0.5 s window is never replaced in speech); light levels for the
glow, the won blaze and each glow shell (designated star, held lens, ray tube, won constellation line), eased by the
frame clock (0.15 s, 0.45 s under Reduce Flashing); under Reduce Flashing the crystallization shows at once as under
Reduce Motion and `u_motion` is 0 under either, so the twinkle, sparkle, stardust and ray pulse stand still; code-made
sound recipes (an audition from the quarter of the next checkpoint's required stars inside their lenses and whether
that checkpoint would pass, an ambient loop from the checkpoints locked, those stars, the actions left and the stage);
the scene drawing the eased levels (`u_won` the won level times `wonLight(won: true, limit:)`, the glow gain times the
glow level, each shell's factor from its eased level in the glow mesh; the unlit fallback draws no blaze or glow and is
unchanged); the presenter routing feedback through the shared route with a feedback log of
`StarlightSurveyorsFeedbackEntry`, a Sound toggle, labels and values on every control, adjustable gimbals and zoom and
a summary element.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-29, read-only)**: the gate starts after R02-G25-05 is recorded; feature 544's gestures, preview,
inspection and orbit and feature 545's hints, failure explanation, tutorial steps, progress, stars, bands and modes
(digest v2, snapshot schema 2; T-R02G2505-001 … 005 committed, ff54db8c4) are assumed built per their specs and plans.
`StarlightSurveyorsCore` (Core, Core/Content, Core/Presentation, CoreTests) depends on VisualCoreSimulation
(`AnnouncementKind`, `HapticKind`) but not on VisualCoreAudioDSP; `StarlightSurveyorsExperience` depends on
VisualCoreExperienceHost (`ExperienceFeedback`) but not on VisualCoreAudio, so the Core and its tests gain
VisualCoreAudioDSP and the experience and its tests gain VisualCoreAudioDSP and VisualCoreAudio (iOS-conditioned),
exactly as feature 536 did for Crystal Quarry (cee43699c); no new target or product, `project.yml` unchanged (the app
already links the `StarlightSurveyorsExperience` product; `scripts/test_scripts.py` lists products, not target
dependencies). Feature 543's instrument program blazes won constellation lines and held lenses by `u_won` (at most
`blazeMax` 0.5) with `u_crystal` and makes the rings radiate by `ringRadiance` 0.3; the glow program raises the won
constellations' glow by `u_won` and applies `u_glowGain` under `u_glowLimit`; the twinkle, sparkle, stardust and ray
pulse move by `u_time` times `u_motion`. The scene passes `u_won` = `StarlightSurveyorsInstrumentScene.wonLight(won:
limit:)` (0 or 1, 0.5 under Reduce Flashing, no easing; the same rule as the public
`StarlightSurveyorsShaders.wonLight`) and `u_motion` = `motion(reduceMotion:)` (Reduce Motion only), and rebuilds the
instrument, sprite and glow meshes together on one geometry key (which includes the crystal fraction). A glow shell's
factor is vertex data of the glow mesh (`StarlightSurveyorsSceneGeometry.glow`/`glowPart`, factor 1 − (k − 1) / shells
per shell k), and the glowing elements come from the internal `glowItems(_ layout:)` (every drawn designated star inside
the viewport, every held lens, every ray tube of a drawn pair, after a won commit every constellation line), whose
`GlowItem` carries no element identity (a ray tube's piece keeps only its star, a constellation piece only its
checkpoint), so easing needs the items keyed by element (from `layout.drawn`'s `checkpoint` and `star`, the lens index,
the line's index in `constellationLines(checkpoint:)`), the glow mesh built with fractional factors and a glow-only
rebuild path; no GLSL change. The unlit fallback (`StarlightSurveyorsSceneGeometry.fallback`, the level-2 instrument and
sprites in palette colours) has no blaze or glow, so it takes no won blend. The crystal fraction is
`StarlightSurveyorsExperienceCore.crystalFraction(time:reduceMotion:)`, reached through `snapshot(time:reduceMotion:)`;
the presenter passing `reduceMotion || reduceFlashing` gives f = 1 at once under either setting with no Core change. The
panel's refusal line is `StarlightSurveyorsMirror.refusalMessage(code:control:)` ("That change was refused: " plus
`refusalText(code:control:)`, whose `control` tells `level.next` from `level.select` for `r02-g25.locked`). The shared
`ExperienceFeedback` holds the newest of a burst and exposes no pending announcement, so the outcome rule of
clarification Q1 is a pure Core rule the presenter applies with its own injectable clock before it calls `announce`. The
kernel invariant test (`StarlightSurveyorsInvariantTests`) scans `.swift` files directly in `Core/` for clock tokens
(among them a time-interval type name), so the new Core files go in `Core/Presentation/` and take elapsed time and the
feedback clock as plain `Double`s. `StarlightSurveyorsPose.degrees(_:)` and `zoomWords(_:)` are internal to the Core
module, so the words are built in the Core and the experience reads them from the plan. Whether the next checkpoint
would pass is `StarlightSurveyorsSolver.passes(_:checkpoint:pose:)` (glare and the near depth included).
**Language/Version**: Swift 6. **Primary dependencies**: the Starlight Surveyors Core of R02-G25-01 … 05,
VisualCoreSimulation, VisualCoreAudioDSP (`AmbientLoopRecipe`), VisualCoreExperienceHost (`ExperienceFeedback`),
VisualCoreAudio (`AmbientLoopPlayer`, `SoundEffectPlayer`). No new package, GLSL change, Objective-C++ or VisualCore
API.
**Storage**: none (the sound choice is presentation state; saving it is R02-G25-07).
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`; simulator package
tests on sim-27.2 (`--only-testing StarlightSurveyorsExperienceTests`); the app unit tests; the reference regression in
two chunks; the script tests alone. Seed 2_556.
**Performance (counted work, never timed)**: one feedback plan per new core (the reports the cores already hold); the
lights step 2 + shells fades per drawn frame (at most 4 pairs × 4 checkpoints of stars and ray tubes, the level's
lenses and the won lines); while a shell level moves the glow mesh alone is rebuilt at most once per drawn frame and
only when a level crosses a 1/32 step, the set of shells changes or the lights come to rest; an audition reads the
report's preview and one `passes` call once per accepted turn, zoom, lock, unlock, undo or redo; the ambient recipe is
rebuilt only on a recipe change; the catalog recipe test builds 100 × 4 recipes. **Constraints**: presentation only
(no state, digest or snapshot schema change); fades 0.15 s / 0.45 s; at most 3 half-range crossings per second under
Reduce Flashing; periodic motion at most 0.5 cycles per second normally, still under Reduce Motion or Reduce Flashing;
the audition 0.6 s; tests under 10 s.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — the existing instrument, sprite and glow programs; no GLSL change. |
| II App-neutral API | PASS — game code stays in ExperiencesRound02; VisualCore API unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| III GPU lifecycle | PASS — glow rebuilt on the render thread; release and memory warning unchanged. |
| IV Host-testable | PASS — feedback plans, lights and recipes are pure Core code with host tests; seed 2_556. |
| V Implementation before devices | PASS — sound, haptics and VoiceOver on devices are `{device}` items. |
| VI Evidence over assertion | PASS — every check recorded with `run-check`; agent results retested by the lead. |
| VII Native, accessible UI | PASS — labels, values, adjustables, Dynamic Type, Increase Contrast, both reductions. |
| VIII Privacy | PASS — ambient audio session, no input; the feedback log stays in the presenter. |
| IX Bounded input | PASS — adjustables send one step through the action port; the kernel validates every action. |
| X Provenance | PASS — original code and texts; synthesized sound only. |
| XI One app | PASS — the candidate experience only. |
| XII One purchase, no ads | PASS — tier free; nothing changes. |
| XIII Code-driven visuals | PASS — generated geometry and shader code; no recorded audio or images. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/Package.swift                          edit  audio dependencies (lead)
Core/Presentation/StarlightSurveyorsFeedbackPlan.swift             new   texts, kinds, haptics, values, summary (B)
Core/Presentation/StarlightSurveyorsLights.swift                   new   glow, won and shell fades, crossings (C)
Core/Presentation/StarlightSurveyorsSoundRecipe.swift              new   audition and ambient recipes (C)
Core/Presentation/StarlightSurveyorsSceneGeometry.swift            edit  glowKeys; glow, glowPart take shells (C)
CoreTests/StarlightSurveyorsFeedbackPlanTests.swift                new   (B)
CoreTests/{StarlightSurveyorsLightsTests, StarlightSurveyorsSoundRecipeTests}.swift  new (C)
CoreTests/StarlightSurveyorsSceneGeometryTests.swift               edit  (C)
Experience/StarlightSurveyorsSound.swift                           new   loop and audition players, play rule (lead)
Experience/StarlightSurveyorsPresenter.swift                       edit  route, log, lights, sound, mirror (lead)
Experience/{StarlightSurveyorsInstrumentScene, StarlightSurveyorsControls}.swift     edit (lead)
ExperienceTests/StarlightSurveyorsAccessibilityTests.swift         new   (D)
ExperienceTests/StarlightSurveyorsTeachingTests.swift              edit  refusal lines become sentences (lead)
ExperienceTests/StarlightSurveyorsRenderTests.swift                edit  only if the won blaze is not settled (lead)
docs/architecture/starlight-surveyors.md, Packages/ExperiencesRound02/README.md  edit (lead)
docs/automatedtesting.md, README.md                                edit  (lead)
```

Paths starting `Core`, `CoreTests`, `Experience` or `ExperienceTests` are in
`Packages/ExperiencesRound02/StarlightSurveyors/`.

**Changed existing assertions** (clarification Q5, only these): `StarlightSurveyorsTeachingTests` asserts the panel's
"That change was refused: …" line in `lockedLevelRefusedInWords` (and the mirror's lower-case `refusalText(code:
control:)` there), `nextLevelOnTheLastOpenLevelRefusedInWords` and `impossibleDateRefusedInWords` through its
`Teaching.refusalMessage(_:control:)` helper; each takes the refusal sentence ("That level is not open yet, or there is
no next open level.", "That date does not exist.").
`StarlightSurveyorsRenderTests.aWonCommitCrystallizesTheConstellations` checks `u_won` 1 on a still at `settledTime` (at
least 0.75 s after the commit frame, over the 0.15 s fade, so the first checked still settles the lights): it is
expected unchanged and gains one settling still and a lights assertion, as feature 536's `aWonCommitPartsTheSlate`, only
if it fails. `StarlightSurveyorsExperienceIdentityTests. refusalsAreNamedInWords`,
`StarlightSurveyorsFallbackTests.reduceFlashingCapsTheGlow` (committed before the first frame, which settles) and
`reduceMotionKeepsTheFrameStill` (`scene.motion` still 0 or 1 with Reduce Flashing off) and the gesture explanations of
`StarlightSurveyorsGestureWiringTests` (`aRefusedDragIsExplainedAndLogged` shows the controller's own words) are
expected unchanged; every other test passes unchanged.

**Dependency graph**: package dependency → {feedback plan (B); lights, geometry shell levels, recipes (C)} → scene,
sound player and presenter wiring (lead) → panel (lead) → accessibility tests (D) → teaching-test edits, any render
test edit and docs (lead). **Migration**: none. **Rollback**: revert the feature's commits; no stored data changes.
**CI**: the round02 half b filter already includes `StarlightSurveyors`; no new job.

## Implementation order

1. Baselines after R02-G25-05 is recorded (host, timing, round-two host chunks 1, 2, 3c, 3e, 3f).
2. `Package.swift` audio products for `StarlightSurveyorsCore`, its tests, `StarlightSurveyorsExperience` and its tests
   (lead); host run.
3. Feedback plan (agent B) with its host tests.
4. Lights, `glowKeys` and the glow mesh's shell levels, sound recipes (agent C) with their host tests (B and C in
   parallel).
5. Sound player, scene, presenter and panel (lead); simulator accessibility tests (agent D); the changed teaching
   assertions and any render-test settling still (lead); sim-27.2.
6. Docs and the round-two host chunks (Starlight Surveyors runs in chunk 1,
   `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`).
7. No Stage One breakage (rendering 27 and 26, experiences, host full, app unit), reference regression chunks 1 and 2,
   script tests alone.
8. Converge, README, record.

## Parallel work

Agents B (feedback plan) and C (lights, geometry shell levels, recipes) draft in isolated copies in parallel against
the contract; the lead edits the package, scene, sound player, presenter and panel; agent D writes the simulator
accessibility tests with the presenter's exact texts in its brief. Agents build only in their copies; the lead runs
every repository build and test, retests each agent result and records only after every agent has reported.

## Complexity Tracking

None.
