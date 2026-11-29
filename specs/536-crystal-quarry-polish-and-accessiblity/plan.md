# Implementation Plan: R02-G24-06 — Crystal Quarry: polish and accessibility

**Branch**: `536-crystal-quarry-polish-and-accessiblity` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Give Crystal Quarry its polish and accessibility, following Erosion Painter's R02-G23-06 (feature 526, as built) in the
same package: a pure feedback plan (announcement text and kind, haptic, trigger) from the old and new adapter core with
the texts of clarification Q1 (a plane selection or rotation alone plans nothing; several player records in one change
plan the last; an outcome waiting in the 0.5 s window is never replaced in speech); light levels for the glow, the won
blaze and each glow shell (gem node i, seam i, fracture i), eased by the frame clock (0.15 s, 0.45 s under Reduce
Flashing); under Reduce Flashing the lift shows at once as under Reduce Motion and `u_motion` is 0 under either, so
the dashes, sparkle and dust stand still; code-made sound recipes (the cursor cell's audition from its column and
whether a split on the selected plane or a lift can be made on the piece there, an ambient loop from the target gems
exposed, the energy left, the actions left and the stage); the scene drawing the eased levels (`u_won` the won level
times `wonLight(won: true, limit:)`, the glow gain times the glow level, each shell's factor from its eased level in
the glow mesh; the unlit fallback draws no blaze or glow and is unchanged); the presenter routing feedback through the
shared route with a feedback log of `CrystalQuarryFeedbackEntry`, a Sound toggle, labels and values on every control,
an adjustable cursor column and row and selected plane and a summary element.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-29, read-only)**: the gate starts after R02-G24-05 is recorded; feature 534's gestures, ghost
fracture, ghost exposure, inspection and orbit and feature 535's hints, failure explanation, tutorial steps, progress,
stars, bands and modes (digest v2, snapshot schema 2) are assumed built per their specs and plans. `CrystalQuarryCore`
(Core, Core/Content, Core/Presentation, CoreTests) depends on VisualCoreSimulation (`AnnouncementKind`, `HapticKind`)
but not on VisualCoreAudioDSP; `CrystalQuarryExperience` depends on VisualCoreExperienceHost (`ExperienceFeedback`)
but not on VisualCoreAudio, so the Core and its tests gain VisualCoreAudioDSP and the experience and its tests gain
VisualCoreAudioDSP and VisualCoreAudio (iOS-conditioned), exactly as feature 526 did for Erosion Painter; no new target,
`project.yml` unchanged. Feature 533's board program blazes exposed gems and seams by `u_won` (at most `blazeMax` 0.5)
and raises the sparkle by `wonSparkle` 0.3; the glow program raises every shell factor toward 1 by `u_won` and applies
`u_glowGain` under `u_glowLimit`; the dashes, sparkle and dust move by `u_time` times `u_motion`. The scene passes
`u_won` = `CrystalQuarryShaders.wonLight(won:limit:)` (0 or 1, 0.5 under Reduce Flashing, no easing) and `u_motion` =
`motion(reduceMotion:)` (Reduce Motion only), and rebuilds the board and glow meshes together on one geometry key. A
glow shell's factor is vertex data of the glow mesh (`CrystalQuarrySceneGeometry.glow`/`glowPart`, factor
1 − (k − 1) / shells per shell k), and the glowing elements come from the internal `glowItems(_ layout:)` (every gem,
every exposed seam of the current report, after a commit the first `glowFractureLimit` 64 fractures), so easing needs
the glow mesh built with fractional factors keyed by element and a glow-only rebuild path; no GLSL change. The unlit
fallback (`CrystalQuarrySceneGeometry.fallback`, the level-2 board in palette colours) has no blaze or glow, so unlike
feature 526 it takes no won blend. The lift fraction is `CrystalQuarryExperienceCore.liftFraction(time:reduceMotion:)`,
reached through `snapshot(time:reduceMotion:)`; the presenter passing `reduceMotion || reduceFlashing` gives the lift at
once under either setting with no Core change. The panel's refusal line is "That change was refused: " plus
`CrystalQuarryMirror.refusalText(code:)`. The shared `ExperienceFeedback` holds the newest of a burst and exposes no
pending announcement, so the outcome rule of clarification Q1 is a pure Core rule the presenter applies with its own
injectable clock before it calls `announce`. The kernel invariant test (INV-01) scans `.swift` files directly in
`Core/` for clock tokens (among them a time-interval type name), so the new Core files go in `Core/Presentation/` and
take elapsed time and the feedback clock as plain `Double`s. `CrystalQuarryPuzzle.moves(in:)` lists at most 612 moves,
so the audition tests the two candidate moves with `apply(_:to:)` (equal to membership in `moves(in:)`, tested).
**Language/Version**: Swift 6. **Primary dependencies**: the Crystal Quarry Core of R02-G24-01 … 05,
VisualCoreSimulation, VisualCoreAudioDSP (`AmbientLoopRecipe`), VisualCoreExperienceHost (`ExperienceFeedback`),
VisualCoreAudio (`AmbientLoopPlayer`, `SoundEffectPlayer`). No new package, GLSL change, Objective-C++ or VisualCore
API.
**Storage**: none (the sound choice is presentation state; saving it is R02-G24-07).
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`; simulator package
tests on sim-27.2 (`--only-testing CrystalQuarryExperienceTests`); the app unit tests; the reference regression in
two chunks; the script tests alone. Seed 2_546.
**Performance (counted work, never timed)**: one feedback plan per new core (the reports the cores already hold); the
lights step 2 + shells fades per drawn frame (at most 16 gems, the level's seams and 64 fractures); while a shell
level moves the glow mesh alone is rebuilt at most once per drawn frame and only when a level crosses a 1/32 step, the
set of shells changes or the lights come to rest; an audition judges at most two candidate moves once per cursor move,
accepted change or plane selection or rotation; the ambient recipe is rebuilt only on a recipe change; the catalog
recipe test builds 100 × 4 recipes. **Constraints**: presentation only (no state, digest or snapshot schema change);
fades 0.15 s / 0.45 s; at most 3 half-range crossings per second under Reduce Flashing; periodic motion at most 0.5
cycles per second normally, still under Reduce Motion or Reduce Flashing; the audition 0.6 s; tests under 10 s.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — the existing board and glow programs; no GLSL change. |
| II App-neutral API | PASS — game code stays in ExperiencesRound02; VisualCore API unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| III GPU lifecycle | PASS — glow rebuilt on the render thread; release and memory warning unchanged. |
| IV Host-testable | PASS — feedback plans, lights and recipes are pure Core code with host tests; seed 2_546. |
| V Implementation before devices | PASS — sound, haptics and VoiceOver on devices are `{device}` items. |
| VI Evidence over assertion | PASS — every check recorded with `run-check`; agent results retested by the lead. |
| VII Native, accessible UI | PASS — labels, values, adjustables, Dynamic Type, Increase Contrast, both reductions. |
| VIII Privacy | PASS — ambient audio session, no input; the feedback log stays in the presenter. |
| IX Bounded input | PASS — adjustables clamp to the lattice and the planes; every action is validated by the kernel. |
| X Provenance | PASS — original code and texts; synthesized sound only. |
| XI One app | PASS — the candidate experience only. |
| XII One purchase, no ads | PASS — tier free; nothing changes. |
| XIII Code-driven visuals | PASS — generated geometry and shader code; no recorded audio or images. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/Package.swift                                        edit  audio dependencies (lead)
CrystalQuarry/Core/Presentation/CrystalQuarryFeedbackPlan.swift            new   texts, kinds, haptics, triggers, entry, outcome rule, summary (agent B)
CrystalQuarry/Core/Presentation/CrystalQuarryLights.swift                  new   glow, won and shell fades, crossing measure (agent C)
CrystalQuarry/Core/Presentation/CrystalQuarrySoundRecipe.swift             new   audition and ambient recipes (agent C)
CrystalQuarry/Core/Presentation/CrystalQuarrySceneGeometry.swift           edit  glowKeys; glow and glowPart take shell levels (agent C)
CrystalQuarry/CoreTests/CrystalQuarryFeedbackPlanTests.swift               new   (agent B)
CrystalQuarry/CoreTests/{CrystalQuarryLightsTests, CrystalQuarrySoundRecipeTests}.swift  new (agent C)
CrystalQuarry/CoreTests/CrystalQuarrySceneGeometryTests.swift              edit  (agent C)
CrystalQuarry/Experience/CrystalQuarrySound.swift                          new   loop and audition players, play rule (lead)
CrystalQuarry/Experience/{CrystalQuarryPresenter, CrystalQuarryBoardScene, CrystalQuarryControls}.swift  edit (lead)
CrystalQuarry/ExperienceTests/CrystalQuarryAccessibilityTests.swift        new   (agent D)
CrystalQuarry/ExperienceTests/CrystalQuarryRenderTests.swift               edit  (lead: aWonCommitPartsTheSlate settles the won blaze)
CrystalQuarry/ExperienceTests/{CrystalQuarryTeachingTests, CrystalQuarryGestureWiringTests}.swift  edit (lead: any refusal-line assertion becomes the sentence)
docs/architecture/crystal-quarry.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md  edit (lead)
```

Paths under `CrystalQuarry/` are in `Packages/ExperiencesRound02/`.

**Changed existing assertions** (clarification Q5, only these): `CrystalQuarryRenderTests.aWonCommitPartsTheSlate`
draws settling frames before it checks `lastWonLight == 1` (the blaze fades in); any test of features 534 and 535
asserting the "That change was refused: …" line (searched in `CrystalQuarryTeachingTests` and
`CrystalQuarryGestureWiringTests` once R02-G24-05 is recorded) takes the refusal sentence.
`CrystalQuarryFallbackTests.reduceFlashingCapsTheGlow` and `reduceMotionKeepsTheFrameStill` are expected unchanged
(their checked frames come after a settling interval, or the play is unchanged between them); every other test passes
unchanged.

**Dependency graph**: package dependency → {feedback plan (B); lights, geometry shell levels, recipes (C)} → scene,
sound player and presenter wiring (lead) → panel (lead) → accessibility tests (D) → render and refusal-line test edits
and docs (lead). **Migration**: none. **Rollback**: revert the feature's commits; no stored data changes. **CI**: the
round02 half b filter already includes `CrystalQuarry`; no new job.

## Implementation order

1. Baselines after R02-G24-05 is recorded (host, timing, round-two host chunks 1, 2, 3c, 3e, 3f).
2. `Package.swift` audio products for `CrystalQuarryCore`, its tests, `CrystalQuarryExperience` and its tests (lead);
   host run.
3. Feedback plan (agent B) with its host tests.
4. Lights, `glowKeys` and the glow mesh's shell levels, sound recipes (agent C) with their host tests (B and C in
   parallel).
5. Sound player, scene, presenter and panel (lead); simulator accessibility tests (agent D); the changed render and
   refusal-line assertions (lead); sim-27.2.
6. Docs and the round-two host chunks (Crystal Quarry runs in chunk 1, `VoxelOrigami|MyceliumArchitect|ErosionPainter|
   CrystalQuarry`).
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
