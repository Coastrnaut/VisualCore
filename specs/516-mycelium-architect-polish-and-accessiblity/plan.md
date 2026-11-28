# Implementation Plan: R02-G22-06 — Mycelium Architect: polish and accessibility

**Branch**: `516-mycelium-architect-polish-and-accessiblity` (spec directory only; work on `main`) | **Date**:
2026-11-27 | **Spec**: [spec.md](spec.md)

## Summary

Give Mycelium Architect its polish and accessibility, following Binary Gardens' R02-G21-06 (feature 506) in the same
package: a pure feedback plan (announcement text and kind, haptic, trigger) from the old and new adapter core with the
texts of clarification Q1; light levels for the glow, the won look and each glow shell, eased by the frame clock
(0.15 s, 0.45 s under Reduce Flashing); the vein pulses', toxin ripples', fuzz's and spores' time held at 0 under
Reduce Motion or Reduce Flashing (the shaders' motion uniform); code-made sound recipes (the cursor cell's audition from
its column and whether a change can be made there, an ambient loop from the terminals reached, the branch weight, the
actions left and the stage); the scene drawing the eased levels (the won uniform and the glow gain take them; the glow
mesh takes each shell's factor from its eased level; the fallback blends its not-won and won colours); the presenter
routing feedback through the shared route with a feedback log, a Sound toggle, labels and values on every control, an
adjustable cursor column and row, direction and shown pulse and a summary element. Research: [research.md](research.md).
Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-27, read-only)**: `MyceliumArchitectCore` (Core, Core/Content, Core/Presentation, CoreTests) depends on
VisualCoreSimulation (`AnnouncementKind`, `HapticKind`) but not on VisualCoreAudioDSP; `MyceliumArchitectExperience`
depends on VisualCoreExperienceHost (`ExperienceFeedback`) but not on VisualCoreAudio, so the Core and its tests gain
VisualCoreAudioDSP and the experience and its tests gain VisualCoreAudioDSP and VisualCoreAudio (iOS-conditioned), as
feature 506 did; no new target, `project.yml` unchanged. Feature 513's board program brightens by `u_won` and the glow by
`u_glowGain` under `u_glowLimit`, and moves the vein pulses, ripples, fuzz and spores by `u_time` times `u_motion`; the
scene passes `u_won` 0 or 1 and `u_motion` `motion(reduceMotion:)`. A glow shell's factor is vertex data of the glow
mesh (`MyceliumArchitectSceneGeometry.glow`/`glowPart`, `glowBand(…factor:)`), so easing it needs the glow mesh built
with fractional factors; no GLSL change. The fallback colours come from `MyceliumArchitectSceneGeometry.fallback`. The
panel's refusal line is "That change was refused: " plus `MyceliumArchitectMirror.refusalText(code:)`. The kernel
invariant test scans `Core/` directly for clock tokens (among them a time-interval type name), so the new Core files go
in `Core/Presentation/` and take elapsed time as a plain `Double`.
**Language/Version**: Swift 6. **Primary dependencies**: the Mycelium Architect Core of R02-G22-01 … 05,
VisualCoreSimulation, VisualCoreAudioDSP (`AmbientLoopRecipe`), VisualCoreExperienceHost (`ExperienceFeedback`),
VisualCoreAudio (`AmbientLoopPlayer`, `SoundEffectPlayer`). No new package, GLSL change, Objective-C++ or VisualCore API.
**Storage**: none (the sound choice is presentation state; saving it is R02-G22-07).
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitect`; simulator package
tests on sim-27.2 (`--only-testing MyceliumArchitectExperienceTests`); the app unit tests; the reference regression in
two chunks; the script tests alone. Seed 2_516.
**Performance (counted work, never timed)**: one feedback plan per new core (the report the play already holds); the
lights step 2 + shells fades per drawn frame (at most 1 root + 3 terminals + the blooms shown); while a shell level
moves the glow mesh is rebuilt at most once per drawn frame and only when a level crosses a 1/32 step; the fallback is
rebuilt when the won level crosses a tenth; an audition reads the puzzle's legal moves (at most 34) once per cursor move
or accepted change of the cursor cell; the ambient recipe is rebuilt only on a recipe change; the catalog recipe test
builds 100 × 4 recipes. **Constraints**: presentation only (no state, digest or snapshot schema change); fades 0.15 s /
0.45 s; at most 3 half-range crossings per second under Reduce Flashing; periodic motion under 1 cycle per second, still
under Reduce Motion or Reduce Flashing; the audition 0.6 s; tests under 10 s.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — the existing board and glow programs; no GLSL change. |
| II App-neutral API | PASS — game code stays in ExperiencesRound02; VisualCore API unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| III GPU lifecycle | PASS — glow and fallback rebuilt on the render thread; release and memory warning unchanged. |
| IV Host-testable | PASS — feedback plans, lights and recipes are pure Core code with host tests; seed 2_516. |
| V Implementation before devices | PASS — sound, haptics and VoiceOver on devices are `{device}` items. |
| VI Evidence over assertion | PASS — every check recorded with `run-check`; agent results retested by the lead. |
| VII Native, accessible UI | PASS — labels, values, adjustables, Dynamic Type, Increase Contrast, both reductions. |
| VIII Privacy | PASS — ambient audio session, no input; the feedback log stays in the presenter. |
| IX Bounded input | PASS — adjustables clamp to the board; every action is validated by the kernel. |
| X Provenance | PASS — original code and texts; synthesized sound only. |
| XI One app | PASS — the candidate experience only. |
| XII One purchase, no ads | PASS — tier free; nothing changes. |
| XIII Code-driven visuals | PASS — generated geometry and shader code; no recorded audio or images. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/Package.swift                                        edit  audio dependencies (lead)
MyceliumArchitect/Core/Presentation/MyceliumArchitectFeedbackPlan.swift          new   texts, kinds, haptics, triggers, summary (agent B)
MyceliumArchitect/Core/Presentation/MyceliumArchitectLights.swift                new   glow, won and shell fades, crossing measure (agent C)
MyceliumArchitect/Core/Presentation/MyceliumArchitectSoundRecipe.swift           new   audition and ambient recipes (agent C)
MyceliumArchitect/Core/Presentation/MyceliumArchitectSceneGeometry.swift         edit  glow and glowPart take shell levels (agent C)
MyceliumArchitect/CoreTests/MyceliumArchitectFeedbackPlanTests.swift             new   (agent B)
MyceliumArchitect/CoreTests/{MyceliumArchitectLightsTests, MyceliumArchitectSoundRecipeTests}.swift  new (agent C)
MyceliumArchitect/CoreTests/MyceliumArchitectSceneGeometryTests.swift            edit  (agent C)
MyceliumArchitect/Experience/MyceliumArchitectSound.swift                        new   loop and audition players, play rule (lead)
MyceliumArchitect/Experience/{MyceliumArchitectPresenter, MyceliumArchitectBoardScene, MyceliumArchitectControls}.swift  edit (lead)
MyceliumArchitect/ExperienceTests/MyceliumArchitectAccessibilityTests.swift      new   (agent D)
MyceliumArchitect/ExperienceTests/{MyceliumArchitectRenderTests, MyceliumArchitectTeachingTests}.swift  edit (lead: settle the won look; refusal sentence)
docs/architecture/mycelium-architect.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md  edit (lead)
```

Paths under `MyceliumArchitect/` are in `Packages/ExperiencesRound02/`.

**Dependency graph**: package dependency → {feedback plan (B); lights, geometry shell levels, recipes (C)} → scene,
sound player and presenter wiring (lead) → panel (lead) → accessibility tests (D) → render and teaching test edits and
docs (lead). **Migration**: none. **Rollback**: revert the feature's commits; no stored data changes. **CI**: the
round02 half b filter already includes `MyceliumArchitect`; no new job.

## Parallel work

Agents B (feedback plan) and C (lights, geometry shell levels, recipes) draft in isolated copies in parallel against
the contract; the lead (or an agent drafting in a copy) edits the package, scene, sound player, presenter and panel;
agent D writes the simulator accessibility tests with the presenter's exact texts in its brief. Agents build only in
their copies; the lead runs every repository build and test, retests each agent result and records only after every
agent has reported.
