# Implementation Plan: R03-G19-06 — Pendulum Timeglass: Touch and spatial interaction

**Gate**: R03-G19-06 | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Status**: draft with the lead's rulings

**Input**: the spec with its clarifications Q1 … Q5 and its amendments at plan, the archived plan prompt, and the
sources read on 2026-12-27. Figures marked [M] come from a Python model and are predictions. Nothing of this gate was
built or tested. Corrected at checklist, at tasks (K1 … K11) and at analyze (A1 … A5),
2026-12-27; the lists are at the end.

## Summary

- **Edit on a strip, look in the picture.** A tap selects and reads. A drag from the bed of echoes scrubs time. The
  toggle comes only from a 44-point slot button, a key or an assistive action.
- **Three shared pieces**: `TickPacer` (VisualCoreParameters, over `DrawnStatePacer`), `TickScrub` (VisualCoreScenes)
  and `PuzzleSlotStrip` (VisualCoreUI).
- **In the game**: picking, controller, input map, settable camera, highlight variants, input view, strip wrapper.
- **The rest before an opposite step is 6 frames**: no searched case exceeds 3 flashes [M]. The worst step is pt-013
  from its **start** schedule, ticks 1 to 2: 4 flashes without a rest at 16 frames per step. The simulator decides.
- **One gate comes first**: R03-G18-06. Its lifts give `DrawnStatePacer` and `SceneAnnouncements.finished`, and this
  gate's VisualCore window opens only when its reference rows are green. The lifts of R03-G17-06 (`TwistInputSettings`,
  `Pickable.coded`, `endForCommand()`) are in HEAD since `40a437737`. (K1, K2, 2026-12-27.)

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00; Python 3 for the model.
- **Packages**: `Packages/VisualCore`, `Packages/VisualCoreRendering`, `Packages/ExperiencesRound03`.
- **Targets edited**: VisualCoreParameters, VisualCoreScenes, VisualCoreUI, PendulumTimeglassScene,
  PendulumTimeglassExperience and their test targets. No new target, scheme, bundle identifier or XcodeGen link.
- **Manifest**: `PendulumTimeglassExperience` and its tests gain `VisualCoreUI` (iOS only); the scene tests gain
  `resources: [.copy("Fixtures")]`.
- **Testing**: Swift Testing and XCTest on macOS and the iOS 27.2 simulator. iOS 26.5 at X-R03-G19. No device.
- **Performance**: at most one pick per touch-down; no work queue. Latency is a device item for later.
- **Limits**: 4 pendulums, 8 slots, horizon 120, 529 pickables under the rules, under 1 MB of new state (estimate).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: two variants of existing programs on the shared lit drawing; no second renderer |
| II App-neutral public API | pass: the three shared pieces name no game; all texts are passed in |
| II-a Preserve the reference | pass when `reference-1` and `reference-2-x` pass: VisualCore changes |
| III GPU lifecycle and threads | pass: camera, highlight and pacer make no GL call; variants live and die with the drawing |
| IV Host-testable, test-first | pass: pacer, scrub, picking, controller, map and twin are pure |
| V Implementation before devices | pass: nothing runs on a device; `guard-device` untouched |
| VI Evidence over assertion | pass: every criterion has a row in §Run-checks; model figures are marked as predictions |
| VII Native, accessible UI | pass: SwiftUI buttons of 44 points; keys and VoiceOver reach every action; words beside colour |
| VIII Public Apple APIs, privacy | pass: public UIKit and SwiftUI only; no input is stored or sent |
| IX Bounded untrusted input | pass: settings refused with `r3-g19.input`; ticks, slots and pick ids bounded by the level |
| X Licensing and provenance | pass: own code and shader text only |
| XI One app | pass: existing targets; no new app target or bundle identifier |
| XII One purchase, no ads | pass: entitlement untouched |
| XIII Code-driven visuals | pass: the highlight is computed; no asset |

## Copy check

Searches of 2026-12-27 over the Swift and GLSL sources (`git grep -n -E '<pattern>' -- Packages`).

| Piece | Pattern | Found | Decision |
|---|---|---|---|
| tick pacer | `TickPacer\|DrawnStatePacer` | nothing | new, shared; the second type by R03-G18-06 |
| scrub clamp | `TickScrub` | nothing; `SteppedDrag.nudge` clamps to ± limit | new, shared |
| slot strip | `SlotStrip\|PuzzleSlot` | nothing; `PuzzlePanelRow` is too wide | new, shared |
| nearest tick | `func echoTick` | `TimeglassPartCodes.swift` | reuse |
| settings with check | `struct [A-Za-z]*InputSettings` | nine games and the shared `TwistInputSettings` | adopt L3 of R03-G17-06, in HEAD (K2) |
| pieces by code | `ColorVaultsPicking.pieces` | `ColorVaultsPicking.swift`, over the shared `Pickable.coded` | adopt L4 of R03-G17-06, in HEAD (K2) |
| a command ends a touch | `endForCommand` | `TwistControlSession.swift` and its adopters | adopt L5 of R03-G17-06, in HEAD (K2) |
| gesture flow | `protocol TwistTouchHandling` | VisualCoreScenes | reuse |
| pick cache, picker | `struct ScenePickCache\|enum ScenePicker` | VisualCoreScenes | reuse |
| selection cycle, history keys | `SceneSelectionCycle\|SceneHistoryCommandMap` | VisualCoreScenes | reuse |
| highlight | `HighlightUniforms\|SelectionHighlight\|vc_highlightCoveredRange` | shared | reuse |
| step blend, flash counter | `TickBlend\|FlashCounter` | shared | reuse |
| input view, panel button | `class SceneInteractionView\|struct PuzzlePanelButton` | VisualCoreUI | reuse |

The second caller of all three new pieces is Time-Lock Labyrinth (R03-G20-06): it steps through ticks, and
`LabyrinthToggle` is a gate and a slot of a loop of 2 to 8. That gate must adopt them, not write its own.

## Project Structure

```text
specs/r03-g19-06-touch-and-spatial-interaction/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/interaction.md, contracts/shared.md
└── checklists/, tasks.md (later steps)
```

### Files, each with one writer

VC = `Packages/VisualCore`, VR = `Packages/VisualCoreRendering`, PT = `Packages/ExperiencesRound03/PendulumTimeglass`.

| File | Kind | Writer | Content |
|---|---|---|---|
| `VC/Sources/VisualCoreParameters/TickPacer.swift` | new | A | pacer |
| `VC/Tests/VisualCoreParametersTests/TickPacerTests.swift` | new | A | P1 … P7, reference pacer |
| `VC/Sources/VisualCoreScenes/TickScrub.swift` | new | A | scrub |
| `VC/Tests/VisualCoreScenesTests/TickScrubTests.swift` | new | A | its tests |
| `VR/Sources/VisualCoreUI/PuzzleSlotStrip.swift` | new | B | slot, grid, strip |
| `VR/Tests/VisualCoreUITests/PuzzleSlotStripTests.swift` | new | B | sizes and presses |
| `PT/Experience/PendulumTimeglassSlotStrip.swift` | new | B | wrapper with name, Earlier, Later |
| `PT/Scene/PendulumTimeglassPicking.swift` | new | C | pickables, pick, target |
| `PT/Scene/PendulumTimeglassInteraction.swift` | new | C | controller, picture content |
| `PT/Scene/PendulumTimeglassInputMap.swift` | new | D | settings, keys, elements, strip content, texts |
| `PT/SceneTests/PendulumTimeglassInteractionTests.swift` | new | E | transcripts, picking, refusals, readings |
| `PT/SceneTests/Fixtures/interaction-transcripts.json` | new | E | fixture |
| `PT/SceneTests/PendulumTimeglassPacingTests.swift` | new | E | the game's content through the pacer |
| `PT/Scene/TimeglassShading.swift` | edit | F | highlight in the CPU twin |
| `PT/SceneTests/PendulumTimeglassHighlightTwinTests.swift` | new | F | twin against its own oracle |
| `PT/Experience/PendulumTimeglassShaders.swift` | edit | G | variants 8 and 9 |
| `PT/Experience/PendulumTimeglassLitDrawing.swift` | edit | G | camera, highlight, `show`, drawn state |
| `PT/Experience/PendulumTimeglassGeometryDrawing.swift` | edit | G | camera of the fallback |
| `PT/Experience/PendulumTimeglassInputView.swift` | new | H | adapter |
| `PT/ExperienceTests/PendulumTimeglassInputTests.swift` | new | H | view, transcripts on the simulator, sizes of strip and tick buttons, stills |
| `PT/ExperienceTests/PendulumTimeglassHighlightParityTests.swift` | new | I | parity, uniform counts, base stills |
| `PT/ExperienceTests/PendulumTimeglassPacingFlashTests.swift` | new | I | the five flash cases and three edited ones |
| `Packages/ExperiencesRound03/Package.swift` | edit | lead | links, fixtures |
| `docs/api/visualcore-public-api.txt` | edit | lead | baseline, 6,633 to 6,674 declarations |
| `Packages/VisualCore/README.md`, `Packages/VisualCoreRendering/README.md` | edit | lead | the three new pieces (K7) |
| `docs/apps/pendulum-timeglass/stills-input/ios27/` | new | lead | nine stills, `SHA256SUMS` |
| `docs/automatedtesting.md`, `README.md` | edit | lead | times, state |
| `.github/workflows/ci.yml` | edit only at the 459 s line | lead | the next free group |

Three files differ from the spec's list: the pacing tests and the flash tests stand alone, so that they can be run
alone; and the fallback drawing gains a camera, by ruling O2 of R03-G17-06.

## Architecture and data flow

```text
touch, pinch ─▶ SceneInteractionView ─▶ PendulumTimeglassInteraction ─▶ actions ─▶ PendulumTimeglassPlay
keys, VoiceOver ─────────┘  ▲  perform      │ selection, wantedTick                      │ schedule
slot strip ─────────────────┘               ▼                                            ▼
                               TickState(level, schedule, selection, gain | tick)
                                            ▼
                     TickPacer (one per screen, holds DrawnStatePacer) ─▶ hold | cut | step
                                            ▼
                     PendulumTimeglassLitDrawing.show ─▶ ANGLE ─▶ Metal
                                            │ drawnSnapshot, drawnPresent
                                            └─▶ next touch-down picks on what is seen
```

Strip and words follow the wanted state at once; only the picture is paced.

### Package dependencies

```text
VisualCoreMath ◀─ VisualCoreScenes (TickScrub) ◀─ PendulumTimeglassScene ◀─ PendulumTimeglassExperience
VisualCoreParameters (TickPacer, DrawnStatePacer) ◀──┘                          │
VisualCoreUI (PuzzleSlotStrip) ◀────────────────────────────────────────────────┘ iOS only
```

Only the last arrow is new; Color Vaults' experience target has the same one.

### Context lifecycle, CPU and renderer isolation

- The controller, the map and the pacer are values without GL and run on the host. Only the drawing touches GL, on the
  main actor, as today.
- `releaseGPU` and a tier change keep camera, highlight and shown state, because they live on the CPU side. The variant
  programs are built with the others and released with them.
- A lost context rebuilds from CPU state; the pacer needs no reset.

### Decisions

| Id | Decision | Reason | Research |
|---|---|---|---|
| A1 | the pacer compares whole contents and gets the step length per call | one 10-frame rule over edits, levels, highlight and Reduce Motion | D4 |
| A2 | one `DrawnStatePacer`; step frames are recorded in it, `isReady(at:)` is not asked before a step | one count; steps in one direction do not stop | D5 |
| A3 | `turnRest` 6, `cutGap` 10 | search over targets and starts | D1 … D3 |
| A4 | scrub in its own file | input and drawing do not know each other | D7 |
| A5 | shared strip without gaps | 394 points against 366 | D8 |
| A6 | `ended: false` always | the scrub works after the end | D9 |
| A7 | variant programs | base texts and stills stay byte-identical | D11 |
| A8 | texts from `readout`, checked against `describe` | numbers instead of ids | D12 |
| A9 | a command ends the touch, then runs | a later release must not move the tick or the selection | D13 |
| A10 | a falling frame number finishes the step and waits the longer of rest and gap | the flash bound holds for a presenter that starts again | D5 |

## Numeric stability

- The wanted tick saturates: `TickScrub.moved` uses the overflow-reporting sum. So does the pacer's distance of ticks.
- The slot that acts next is t mod L for t < H; the one that led to t is (t − 1) mod L for t > 0. Both are integers.
- A hit outside the field or a value that is not finite gives a clamped tick or no pick, never a trap.
- `PuzzleSlotGrid.columns` accepts an infinite or tiny width.
- Mesh and scene digests are compared in debug builds only: the optimiser changes last bits of sine and cosine.

## Fail-closed paths

| Failure | What happens |
|---|---|
| setting out of range or not finite | `TwistInputError.setting`, reason code `r3-g19.input`, no object |
| snapshot or play of another level | selection and scrub cleared, every part only blocks |
| codes of a part failed | the part is picked and highlighted whole |
| locked pendulum, strip or key | no action, cue and text |
| rules refuse | cue and text, nothing changes, no retry |
| drawing refuses the request | picture kept, `sceneReason`; not repeated (R4) |
| a variant program fails to compile | `fallbackReason`, flat scene, as for every other program |
| pacer rest or gap below the floor | `init?` gives nil; the defaults 6 and 10 and every value the checked settings hold are accepted (K8) |
| frame index goes backwards | nothing new drawn; a running step shows its end; the count starts afresh |
| command during a touch | the touch ends without effect, then the command runs |
| a picture of another level reaches a drawing | nothing changes; the caller makes a new drawing (R03-G19-10) |
| locked pendulum after the end | the toggle is sent, the rules refuse it as `levelEnded` |

## Pre-mortem: Temporal puzzles visual complexity

| # | What went wrong | Early test |
|---|---|---|
| 1 | the pacer breaks its bound when the presenter starts again or counts 120 frames a second | P7 with falls inside steps is among the first tests; the 60 a second go to R03-G19-10 as a written duty |
| 2 | the simulator shows a fourth flash that the model does not (glow, beat, antialiasing) | flash cases run as soon as the drawing has `show`, before the stills |
| 3 | the variants change an unselected frame | `sim-27-base`, the byte comparison of the five stills, right after the shader edit |
| 4 | a finger that rests on the bed undoes a key or strip press when it is lifted | the command-during-drag transcript, before the input view |
| 5 | the player toggles the wrong slot: "next" and "reached by" are confused | counterexample 2 (pt-033, tick 3) as the first reading test |
| 6 | the strip breaks at L 8 or large text | hosted sizes for L 2 … 8 before the wrapper |
| 7 | picks are wrong: beside the bed, during a step, or bob against echo | 20 points beside the field; half a step on pt-001; pt-049 at yaw 0, pitch 0.20 |
| 8 | `contrastGain` 0.8 looks like 0.5 because both reach the cap | CPU twin computes the luminance of every part at 0.2, 0.5 and 0.8 before any GL run; the model found 0.5 at the cap |

## Simulator route

iOS 27.2, one pass. Audits stay off (`VC_RUN_AUDITS` unset).

| Step | Work |
|---|---|
| 0 | earlier, in the VisualCore window: `sim-build-27-ui`, a build without a test (K6) |
| 1 | commit; `git archive HEAD` into `<export>` outside the Documents folder; clone the ANGLE frameworks |
| 2 | `sim-build-27` |
| 3 | `sim-27-base` first: the unselected picture did not move, byte for byte; then `sim-27-lit`; both with the stills switch unset (K4) |
| 4 | `sim-27-pacing`, before any still is taken (K5) |
| 5 | `sim-27` with the stills switch set, for this row alone |
| 6 | `sim-27-strip`, switch unset |
| 7 | look at the nine stills, copy, `SHA256SUMS`, `stills-copy-equal` |

Device automation is prepared by X-R03-G19 and stays disabled behind `guard-device`.

## Run-checks

Each is `python3 scripts/migration_ledger.py run-check --gate R03-G19-06 --name <name> -- <argv>` with `--timeout 540`,
or 900 for the script tests. Reruns take `-r2`, `-r3`. `<base>` is HEAD at the gate's first task, written
out as a hash. Quotes only keep a shell from reading a pattern; `\|` in the table is a plain `|`.

| Name | Argv | Proves |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PendulumTimeglass Packages/VisualCoreRendering/Sources docs/apps/pendulum-timeglass` | the working tree holds no edit of these paths; what moved since the plan is read from `git log` (K11) |
| `api-before` | `python3 scripts/check_public_api.py` | baseline matches |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1906-pt-api-before.txt --update` | game count before |
| `flash-model` | `python3 -I -B .autonomy/private/lead-scripts/g1906/flash_search.py` | SC-006, model part; prediction only |
| `pacer-model` | `python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_series.py 10` | the pacer's series stay at 3 flashes or below; prediction only |
| `reset-model` | `python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_reset.py 10` | falling frame numbers stay at 3 flashes or below; prediction only |
| `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | manifest and sources build |
| `scrub-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter TickScrubTests` | scrub |
| `pacer-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter TickPacerTests` | P1 … P7 (after R03-G18-06) |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `visualcore-tests` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'VisualCoreParametersTests\|VisualCoreScenesTests'` | no regression |
| `api-update` | `python3 scripts/check_public_api.py --update` | only the new lines |
| `api` | `python3 scripts/check_public_api.py` | baseline equal, all documented |
| `documented-api-parameters` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters` | `///` everywhere |
| `documented-api-scenes` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | the same |
| `documented-api-ui` | `python3 scripts/check_documented_api.py --sources Packages/VisualCoreRendering/Sources/VisualCoreUI` | the same |
| `sim-build-27-ui` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action build-for-testing` | `PuzzleSlotStrip` and its tests compile for iOS before the shared commit is pushed (K6) |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | steps 1 … 3 |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | steps 4 … 7 |
| `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassHighlightTwinTests` | SC-007 on the CPU |
| `look-pin-line` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassLookTests.swift 60 60` | look digest line untouched |
| `scene-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 369 373` | scene digest lines untouched |
| `interaction-host-1`, `-2`, `-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassInteractionTests` | SC-001 … SC-005, SC-008; runs 1 and 2 agree, run 3 asserts the pin |
| `pacing-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassPacingTests` | SC-006 on the host (after R03-G18-06) |
| `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | the whole scene bundle |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target PendulumTimeglassScene` | release compiles |
| `no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift` | no shared GLSL function redefined |
| `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export builds |
| `sim-27-base` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassHighlightParityTests --result-name r03g1906-sim-27-base` | SC-007: five stills byte-equal to `SHA256SUMS`, parity |
| `sim-27-lit` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassLitStillTests PendulumTimeglassExperienceTests/PendulumTimeglassLookParityTests PendulumTimeglassExperienceTests/PendulumTimeglassLitSafetyTests --result-name r03g1906-sim-27-lit` | the tests of R03-G19-05 still pass; they compare with the CPU twin, not with stored stills |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests/PendulumTimeglassInteractionTests PendulumTimeglassExperienceTests/PendulumTimeglassInputTests PendulumTimeglassExperienceTests/PendulumTimeglassHighlightParityTests --result-name r03g1906-sim-27` | SC-001, SC-003 with the tick buttons, SC-005, SC-007, SC-008 |
| `sim-27-pacing` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassPacingFlashTests --result-name r03g1906-sim-27-pacing` | SC-006: at most 3 flashes |
| `sim-27-strip` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreUITests/PuzzleSlotStripTests VisualCoreUITests/PuzzlePanelControlsTests --result-name r03g1906-sim-27-strip` | SC-003 for the shared slots |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/pendulum-timeglass/stills-input/ios27 --b <export>/docs/apps/pendulum-timeglass/stills-input/ios27 --ids pt-001-selection pt-001-slot pt-001-scrub pt-041-selection pt-041-slot pt-041-scrub pt-081-selection pt-081-slot pt-081-scrub --limit 0` | the committed PNGs are the captured ones |
| `lit-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/pendulum-timeglass/stills docs/apps/pendulum-timeglass/stills-lit` | recorded stills untouched |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1906-pt-api.txt --update` | growth equals the contract |
| `documented-api-pt-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass/Scene` | `///` everywhere |
| `documented-api-pt-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass/Experience` | the same |
| `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|TimeLockLabyrinth'` | time of group e, alone |
| `docs` | `python3 scripts/validate_docs.py` | links and tables |
| `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | scripts, alone |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | scripts, alone |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | scripts, alone |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state, or the stated deferral |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- **A filter that matches no test ends with exit 0.** A test row passes only when its log shows more than 0 tests, and
  that count is copied into the evidence. Every suite type is named like its file. (Checklist, 2026-12-27: F18.)
- `sim-27-lit` and `sim-27-base` need the shader edit; if `sim-27-base` fails, no later simulator row is run.
- The filter of `host-scene-all` is the bundle's name, so it runs every scene suite.
- New host tests stay at 30 s or below together; none asserts a wall-clock time.
- `flash-model` took 401 s; its limit of 540 s leaves room on an idle machine only, so it runs alone.

## CI groups

| Group | Measured | Effect of this gate |
|---|---|---|
| e (Pendulum Timeglass, Time-Lock Labyrinth) | 323.2 s at R03-G20-05; 454.1 s on a loaded machine at R03-G19-05 | + 30 … 60 s: about 354 … 384 s idle (estimate) |

- Pendulum Timeglass **stays in group e**. `ci-mirror-e` runs alone on the final tree.
- Above 432 s: measure once more on an idle machine and write the value into `docs/automatedtesting.md`.
- Above 459 s: Pendulum Timeglass moves to the next free letter at that time, before the push. R03-G25-04 also plans to
  take i, so the letter is read from `ci.yml` then.
- R03-G20-06 will add its suites to the same group. Whichever of the two gates passes the line makes the move.

## Order of work

| Step | Work | Needs |
|---|---|---|
| 1 | `baseline`, `api-before`, `documented-decls-before`; the three model rows; manifest | — |
| 2 | highlight in the CPU twin, which confirms the gain 0.2; `look-*`, `scene-pin-lines` | — |
| 3 | the VisualCore window: `TickPacer`, `TickScrub`, `PuzzleSlotStrip` and their tests, API rows, `sim-build-27-ui`, reference regression, `visualcore-tests`, push | **the green reference rows of R03-G18-06** |
| 4 | picking, map, controller; transcripts and pacing tests, `interaction-host-*`, `pacing-host` | 1, 3 |
| 5 | shader variants, camera, `show`, input view, strip wrapper, simulator tests; scans, `release-build` | 2, 3, 4 |
| 6 | export and the simulator rows, stills | 5 |
| 7 | CI mirror, docs, script tests, `ci-read`, converge, `catalog`, record | all |

**Before the window opens** (corrected at tasks, 2026-12-27: K1): steps 1 and 2 completely, and drafts of everything
else against the contracts. Only one VisualCore window is open among all gates, so `TickScrub` and `PuzzleSlotStrip`
wait like the pacer. The controller needs `TickScrub`, and its texts need `SceneAnnouncements.finished` of R03-G18-06,
so step 4 waits too. The drafts are not committed, because they would not compile. **After the window** R03-G24-04 opens
its own.

## Implementation split

| Agent | Files |
|---|---|
| A | pacer, scrub and their tests |
| B | shared strip, its tests, wrapper |
| C | picking, controller |
| D | input map |
| E | host transcripts, fixture, pacing tests |
| F | CPU twin and its tests |
| G | shaders and both drawings |
| H | input view, its simulator tests |
| I | parity and flash tests |

Nine agents, one writer per file. Agents do not commit, push or run heavy builds; the lead retests every result.

## Risks handed to later gates

- **R03-G19-07**: marks and rings that cannot be read at 256 pixels; drawing the cues.
- **R03-G19-08**: `qualityTiers` equal to the four rows of the look table, with its test.
- **R03-G19-10**: a selection by key changes the class of up to four parts, and `LitPartDrawing` frees every renderer
  and program once more than 16 are retired. So about every fifth change rebuilds all of them in one frame. Its time is
  a device item.
- **R03-G19-10**: the frame loop. It must advance the frame index at most 60 times a second, also on 120 Hz displays:
  the 10 frames are safe only then. It must keep **one** pacer over level changes; a pacer per level would drop the
  10-frame rule between levels. It makes the drawing of a new level on the frame of the pacer's cut, not before, and
  hands level, snapshot, present and play to the input view in that frame. The end text is `SceneAnnouncements.finished`
  (F16).
- **R03-G20-06**: must adopt `PuzzleSlotStrip` (ruling R5), and adopts `TickPacer` and `TickScrub`, and counts its own
  flashes, from its start schedules too.
- **X-R03-G19**: iOS 26.5, still comparison. **Devices**: latency, feel, VoiceOver, audits.

## Complexity Tracking

| Item | Why it is needed | Simpler way rejected |
|---|---|---|
| generic content in the pacer | edits, levels and highlight share one 10-frame rule | tick only: a second pacer could add its changes |
| three shared pieces in one gate | rule 13; the second caller is known from source | copies in two games |
| own grid instead of `PuzzlePanelRow` | eight slots do not fit | changing the shared row's spacing for all games |
| two program variants | bit-identity without a selection | one uniform more in the recorded programs |

## Rulings of the lead (2026-12-27)

- **R1, `DrawnStatePacer`**: its contract is committed in R03-G18-06. The first state is drawn at once and starts the
  spacing. `TickPacer` records each frame of a step in it. A lower frame index never draws at once; a running step then
  counts as finished. A step begins by `TickPacer`'s own rule (research D5), as that contract says since 2026-12-27.
- **R2, order**: step 4 needs R03-G17-06's VisualCore commit (L3, L4 and, since the checklist, L5). It is in HEAD,
  `40a437737`; what step 4 still waits for is this gate's own window (K1).
- **R3, flash cases**: SC-006 covers the start schedules too, with the five cases of research D3.
- **R4, refused request**: the pacer counts it, and it is not repeated.
- **R5, slot strip**: `PuzzleSlotStrip` goes into VisualCoreUI, and R03-G20-06 must adopt it.
- **R6, US3 scenario 2**: the reading agrees with `describe`.
- **R7, `symbols` on a slot** (at analyze): `PuzzleSlot` gains `symbols: [String]`, empty by default, because R03-G21-06
  needs a glyph and a lock on a slot button. The strip gets a sixth test, the API baseline grows by 41 lines instead of
  40. Pendulum Timeglass passes none.

## Corrected at checklist, 2026-12-27

| Finding | Correction here |
|---|---|
| F1 | L5 `endForCommand()` in the summary, the copy check, step 4 and R2 |
| F6, F7 | two rows in §Fail-closed paths; the duty of R03-G19-10 at a change of level |
| F13 | the game's own test hosts strip and tick buttons; `sim-27` proves that part of SC-003 |
| F14 | row `sim-27-base`, run first; `sim-27-lit` no longer claims byte equality |
| F15 | the next free CI letter instead of i |
| F16 | the solved text is `SceneAnnouncements.finished` (R03-G18-06, L3) |
| F18 | a test row needs a test count above 0 |
| F20 | pre-mortem 8: `highlightGain` 0.2 |

**No sixth simulator flash case** (lead, 2026-12-27; F11). Selections alone are cuts at least 10 frames apart: at most 6
in 60 frames, so at most 3 flashes, by arithmetic. Selections mixed with steps are covered by the host series, which run
the same pacer; the model's search found at most 3 flashes. The five simulator cases prove that the drawn pixels follow
that model.

## Corrected at tasks, 2026-12-27

| Fault | Where | Before | Now |
|---|---|---|---|
| K1 | §Summary, §Order of work, R2; contracts/interaction.md §Needed; quickstart.md | `TickScrub`, the strip and the controller could be installed before R03-G18-06 | one VisualCore window after R03-G18-06's green reference rows; the controller needs `TickScrub` and `SceneAnnouncements.finished` |
| K2 | §Copy check; contracts/interaction.md §Needed | L3, L4 and L5 "not in the committed sources" | in HEAD at `40a437737`; nine games still hold settings of their own |
| K3 | contracts/interaction.md §Shader surface | no draw order for classes 8 and 9 | 7, 0, 2, 8, 3, 1, 4, 9, 5, 6; a class missing in the order is not drawn (in `drawOrder` since A1) |
| K4 | quickstart.md, §Simulator route | the stills switch was set before every simulator row | set for `sim-27` alone; the lit suite writes stills too |
| K5 | §Simulator route against §Pre-mortem 2 | flash cases after the stills | before them |
| K6 | §Run-checks | no row compiled `PuzzleSlotStrip` before the shared commit is pushed | new row `sim-build-27-ui` |
| K7 | §Files, contracts/shared.md | package READMEs and the API growth missing | both READMEs; 40 new lines, 6,633 to 6,673 (41 and 6,674 since ruling R7) |
| K8 | §Fail-closed paths | "`standard`" of the pacer | the pacer has none; `init?` with checked values |
| K9 | data-model.md §Fixture | three transcripts with one id and nothing to tell them apart | a field `method`; 61 transcripts |
| K10 | spec.md §Lift candidates, §Rejection | R03-G20-06 and R03-G21-06 without spec directories | both have one and adopt the three pieces |
| K11 | §Run-checks, `baseline` | "nothing moved since the plan" | it only proves a clean tree, because `<base>` is HEAD at the first task |

## Corrected at analyze, 2026-12-27

| Fault | Severity | Where | Before | Now |
|---|---|---|---|---|
| A1 | high | contracts/interaction.md §Shader surface; T-031, T-032, T-033; K3 | `programOrder` and the program table gain classes 8 and 9; `testShaderDigestsArePrinted` of R03-G19-05 asserts exactly 0 … 7 in both, so `sim-27-lit` would fail, and no task owns that file | both stay; new `drawOrder` and `variantTable`; `programSource` looks in both |
| A2 | medium | research D11, SC-007, T-025, T-031 | "a selection never glows"; the scale of the test was not named | the threshold 0.55 is linear and 0.40 lies below it, but above the soft start 0.275: at most 3.6 % of the light glows; the tests read linear light |
| A3 | medium | contracts/interaction.md, data-model.md, T-034 | the ids of the accessibility elements were not written down, while two agents write the two sides | `pendulumBase` + k and `timeID` on both sides, tested as equal sets |
| A4 | medium | contracts/interaction.md, data-model.md, T-028 | the wanted state of a new level came from the old controller; `anotherLevelClears` asked a controller with a fixed level for another level's `focusTick` | made from the new play until the cut; the new controller starts at `focusTick`, the old one only clears |
| A5 | low | contracts/interaction.md, T-043 | "a picture of another level changes nothing" also for a step, which names no level | only a cut can be recognised; a step is the caller's duty |

R7 above is a ruling, not a fault. Checked and found right: the 43 + 6 + 6 new and 75 old scene tests, 28 lit XCTests,
the API lines by the repository's own tool, the level table against the stored curriculum, 236 pendulums and 881 slots,
and the pins at lines 60 and 369 … 373.
