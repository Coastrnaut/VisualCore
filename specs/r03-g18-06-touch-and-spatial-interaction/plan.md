# Implementation Plan: R03-G18-06 — Wavefront Weaver: Touch and spatial interaction

**Branch**: `r03-g18-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-27 |
**Spec**: [spec.md](spec.md)

**Input**: the clarified spec (session 2026-12-27, five answers, amended at checklist on the same day) and the archived
`/speckit-plan` prompt of R03-G18-06 with its canonical overrides: experience R03-G18 inside the single app (ADR-0009,
Auto-Creator.md §21), premium through the shared purchase controller, no device work before ImplementationLock-100, ids
FR-R03G1806-###, SC-R03G1806-###, T-R03G1806-###.

Words used here: a *prediction* is a figure of the Python model or an estimate; a *measurement* is a figure of a
recorded run-check. The plan was built and run on 2026-12-27; its model figures stay predictions, and the measured
values stand in `tasks.md`, §Measured results.

**Corrected at tasks, 2026-12-27** (K1 … K11 of the tasks step): the manifest and the model follow the lift commit; the
VisualCore window opens after the reference rows of R03-G17-06; the model is four rows (4a … 4d); rows 43
(`spires-undo-red`, must fail) and 44 (`sim-27-lit-x`) are new; row 27 also runs Spires' input tests; the API count,
the filter of row 23, the class order of the drawing and the VisualCore README are corrected.

## Summary

- **Two lifts first (VisualCore; [contracts/shared.md](contracts/shared.md)).**
  - L1 `DrawnStatePacer<State>` in VisualCoreParameters: at least 10 frames between two drawn changes, the newest wanted
    state wins. R03-G17-06 and R03-G19-06 build on it.
  - L2 `CarrySession<Source, Target>` in VisualCoreScenes: the state Color Alchemy Spires keeps round `CarryGesture`.
    Spires adopts it; its interaction digest `3fdf6019…341ffc` and all its tests stay unchanged.
- **Pure layer (`WavefrontWeaverScene`), three new files.** Picking, the controller with the direction chooser, and the
  input map. `WeaveShading.colour` gains `highlight:`, default 0 and then bit-equal to R03-G18-05.
- **iOS layer (`WavefrontWeaverExperience`), two new files.** The input view on the shared `SceneInteractionView`, and a
  frame driver that hands the paced state, the camera, the beat and both Reduce settings to the lit drawing. The lit
  drawing gains two highlight variant programs (6 marks, 7 source). Classes 0 … 5 keep their sources byte for byte.
- **The camera.** `WavefrontWeaverLitDrawing.camera` exists since R03-G18-05; nil draws the authored view. The flat
  fallback always draws the authored view today (`WavefrontWeaverGeometryDrawing.swift:156`), so it gets the camera too.
- **Evidence.** Host transcripts and pins, one iOS 27.2 pass from an export, the reference regression in two chunks,
  docs, script tests, converge, catalog last.

## Technical Context

- **Language:** Swift 6 with strict concurrency; GLSL ES 3.00 without extension.
- **Dependencies (read 2026-12-27 at HEAD `65e290bd5`; each name was found by grep), used unchanged:**
  - VisualCoreScenes: `CarryGesture`, `CarryTarget`, `CarryGestureEvent`, `CarryGestureOutput`, `SphereFramer`,
    `BoundedOrbit`, `ScenePicker` (`touchHit`, `nearestProjectedMesh`), `ScenePickCache`, `Pickable`, `PickShape`
    (`codedMesh`), `Mesh.subMesh(triangles:)`, `RingTwist` (`usable(at:touchRadius:)`, `travel(at:delta:)`),
    `SteppedDrag`, `SceneInputRanges`, `SceneSelectionCycle`, `SceneHistoryCommandMap`, `SceneKeyBinding`,
    `SceneAnnouncements`, `ObjectControl`, `ControlAction`, `SelectionHighlight`, `PointerEvent`, and the test kit
    (`ScenePointerScript`, `PickableSampling`, `SceneTestGeometry`, `SceneOutputLog`).
  - VisualCoreShaderSource: `LitShading.capLuminance`, `LitShading.saturatedIfWhite`, `vc/highlight.glsl`,
    `vc/saturate.glsl`.
  - VisualCoreRendering: `HighlightUniforms.set(_:strength:codes:)`, `LitPartDrawing`, `LitProgramSource`.
  - VisualCoreUI (a product of the package VisualCoreRendering): `SceneInteractionView`, `SceneInteractionDriving`,
    `TwistSelectionOutput`, `TwistSelectionState`.
  - VisualCoreTestSupport: `FlashCounter`.
  - Wavefront Weaver: `WavefrontWeaverPlay`, `WavefrontWeaverAction`, `ActionRejected`, `WavefrontWeaverField`,
    `WavefrontWeaverReplay`, `WavefrontWeaverSceneCompiler`, `WavefrontSceneSnapshot`, `WeavePartCodes`, `WeaveShading`,
    `WavefrontWeaverLitDrawing`, `WavefrontWeaverShaders`.
- **Storage:** none. Nothing is persisted.
- **Testing:** Swift Testing on the host; XCTest and Swift Testing in the simulator.
- **Platforms:** iOS 26.5 and 27.2 (26.5 only at X-R03-G18); macOS host for the pure targets.
- **Budgets:** one pick per touch-down; at most 7 projections at the start of a carry, none later; under 1 MB of state
  (arithmetic, §Memory in [data-model.md](data-model.md)); at most 32 uniform vectors per program; new host tests at
  most 30 s.

## Constitution Check

| Principle | Result before and after design |
|---|---|
| I Proven renderer only | pass: two program variants inside the existing lit drawing; no second renderer |
| II App-neutral public API | pass: neither lift names a game, a lattice or a disc |
| II-a Preserve the reference | pass when proven: VisualCore changes, so all seven reference steps run (rows 15, 16) |
| III GPU lifecycle and threads | pass: main actor; the shared lifecycle releases and rebuilds; no GL call in the setters |
| IV Host-testable, test-first | pass: lifts, picking, controller, texts and the shading twin are pure |
| V Implementation before devices | pass: simulator only |
| VI Evidence over assertion | pass: predictions are marked; pins start as RECORD; simulator results are named as such |
| VII Accessible UI | pass: every action by key and element; words beside colour; the 10-frame pacer; Reduce settings passed on |
| VIII Public Apple APIs, privacy | pass: UIKit input only; no log, network or tracking |
| IX Bounded untrusted input | pass: settings checked; non-finite events ignored; at most 26 pickables |
| X Licensing and provenance | pass: code and GLSL written for this app; no asset |
| XI One app | pass: existing targets of experience R03-G18 |
| XII One purchase, no advertising | pass: entitlement untouched |
| XIII Code-driven visuals | pass: GLSL and procedural meshes; every shared piece reused (next section) |

Gate result: pass before and after design, no violation. CLAUDE.md rule 13 (reuse) is
answered by the copy check.

## Copy check

Greps were run read-only on 2026-12-27, again after `40a437737` (analysis A2).

| Piece | Grep | Result | Ruling |
|---|---|---|---|
| Carry flow | `git grep -n -E "CarryGesture<" -- '*.swift'` | the shared type, its tests and Color Alchemy Spires | reuse |
| State round the carry flow | `git grep -n "downSource" -- '*.swift'` | only `ColorAlchemySpiresInteraction.swift` | lift L2, Spires adopts |
| Frame spacing of drawn states | `git grep -n "framesSince\|minimumFrames\|latestWanted\|frameGap" -- '*.swift'` | nothing | new, L1 |
| Pick cache | `git grep -n "struct ScenePickCache" -- '*.swift'` | VisualCoreScenes | reuse |
| Ring twist, stepped drag | `git grep -n "struct RingTwist\|enum SteppedDrag" -- '*.swift'` | `SteppedControls.swift` | reuse |
| Highlight rule, uniforms, GLSL | `git grep -n "struct SelectionHighlight\|enum HighlightUniforms" -- '*.swift'` | shared | reuse |
| Quiet rule of the input view | `git grep -n "protocol TwistSelection" -- '*.swift'` | `TwistSelectionOutput.swift` | reuse |
| Twist settings and their error | `git grep -n "struct TwistInputSettings" -- '*.swift'` | VisualCoreScenes, since `40a437737` | reuse: `WeaveInputSettings` holds one and adds `moveFraction` and `increasedContrast` |
| Part slices and coded pieces | `git grep -n "func slices\|func coded" -- '*.swift'` | `Pickable+Slices.swift` | not used: a dial is one pickable of codes 1 and 2, a mark is cut by cell, not by equal shares or single codes |
| One merged blocker | `git grep -n "func mergedOrFirst" -- '*.swift'` | `Mesh+MergedOrFirst.swift` | not used: rocks and nodes are one part each |
| Command ends a drag | `git grep -n "func endForCommand" -- '*.swift'` | `TwistControlSession` | not used: this game carries; `CarrySession.forget()` is its sibling |
| Lattice axis from a drag | `git grep -n "WeaveStepChooser" -- '*.swift'` | nothing | game code until a second caller |
| Fallback in two passes (sources, then marks) | read of `ScenePicker+TouchPick.swift` | one pass with one predicate | two shared calls in the game |

Why L2 is right: [research.md](research.md) D2. What is not lifted: the game types, the texts, the chooser and the
two-line second fallback pass.

## Project Structure

```text
specs/r03-g18-06-touch-and-spatial-interaction/
  spec.md  plan.md  research.md  data-model.md  quickstart.md
  contracts/interaction.md  contracts/shared.md
```

One writer per file. `W/` is `Packages/ExperiencesRound03/WavefrontWeaver/`, `V/` is `Packages/VisualCore/`, `S/` is
`Packages/ExperiencesRound03/ColorAlchemySpires/`.

| File | Change | Writer |
|---|---|---|
| `V/Sources/VisualCoreParameters/DrawnStatePacer.swift` | new | A |
| `V/Tests/VisualCoreParametersTests/DrawnStatePacerTests.swift` | new | A |
| `V/Sources/VisualCoreScenes/CarrySession.swift` | new | B |
| `V/Tests/VisualCoreScenesTests/CarrySessionTests.swift` | new | B |
| `S/Scene/ColorAlchemySpiresInteraction.swift` | adopts L2 | B |
| `S/Scene/ColorAlchemySpiresInputMap.swift` | `session.gesture.resetView()`; then, in the repair commit, `session.forget()` before every command | B |
| `S/SceneTests/ColorAlchemySpiresInteractionTests.swift` | repair commit: one test, an undo during a carry sends no drop | B |
| `docs/apps/color-alchemy-spires/package-manifest.json` | rewritten by the tool | lead |
| `docs/api/visualcore-public-api.txt` | rewritten by the tool | lead |
| `V/README.md` | one paragraph each on L1 and L2 | lead |
| `W/Scene/WavefrontWeaverPicking.swift` | new: pickables, pick, twist, chooser | C |
| `W/Scene/WavefrontWeaverInteraction.swift` | new: controller | D |
| `W/Scene/WavefrontWeaverInputMap.swift` | new: settings, keys, elements, texts | E |
| `W/Scene/WeaveShading.swift` | `highlight:` and `highlightRole` | F |
| `W/Experience/WavefrontWeaverShaders.swift` | variants 6 and 7 | F |
| `W/Experience/WavefrontWeaverLitDrawing.swift` | `setHighlight(_:gain:)`; draws in the order of `WavefrontWeaverShaders.drawOrder`; the camera goes to the fallback | F |
| `W/Experience/WavefrontWeaverGeometryDrawing.swift` | `camera`, nil draws the authored view | F |
| `W/Experience/WavefrontWeaverFrameDriver.swift` | new: paced hand-over per frame | F |
| `W/Experience/WavefrontWeaverInputView.swift` | new: adapter | I |
| `W/SceneTests/WavefrontWeaverInteractionTests.swift` | new | G |
| `W/SceneTests/WavefrontWeaverReachTests.swift` | new: reach, chooser, 64-point picking | J |
| `W/SceneTests/Fixtures/interaction-transcripts.json` | new | G |
| `W/SceneTests/WavefrontWeaverHighlightTwinTests.swift` | new | H |
| `W/ExperienceTests/WavefrontWeaverInputTests.swift` | new | I |
| `W/ExperienceTests/WavefrontWeaverHighlightParityTests.swift` | new | H |
| `Packages/ExperiencesRound03/Package.swift` | VisualCoreUI, Fixtures | lead |
| `docs/apps/wavefront-weaver/stills-input/ios27/` | 9 PNGs, `SHA256SUMS` | lead |
| `README.md`, `docs/automatedtesting.md`, `tasks.md` | gate row, tools, ticks | lead |

The spec's list of proposed files names the same new files since its amendment at checklist.

## Architecture and data flow

```text
touch / key / VoiceOver
        │  PointerEvent, WeaveKeyCommand, ControlAction
        ▼
WavefrontWeaverInputView (iOS, SceneInteractionView)          no rule, no clock
        ▼
WavefrontWeaverInteraction (pure) ── WavefrontWeaverPicking ── ScenePicker
        │   └ CarrySession ── CarryGesture ── BoundedOrbit     one flow, one orbit
        │ 0 or 1 WavefrontWeaverAction        │ drawnState(play), camera, drawnGain
        ▼                                     ▼
WavefrontWeaverPlay.apply (Core, only judge)  WavefrontWeaverFrameDriver.advance (iOS)
        │ accepted / rejected                 │  DrawnStatePacer: ≥ 10 frames between changes
        ▼                                     ▼
texts and cue names                           WavefrontWeaverLitDrawing ── GL ES ── ANGLE ── Metal
```

- The play applies an action at once. Only the drawing waits.
- Picking uses the snapshot that is drawn. While the pacer holds a state back, a finger touches what the eye sees. The
  drawn steps and the ring of that touch are measured at the same snapshot's state.
- The preview is one step from the play's state, computed by `WavefrontWeaverField.applied`.

**What ends a carry without an action.** A second finger and a system cancel end it in the shared flow. The controller
ends it with `session.forget()` in four more cases: any command or accessibility action, before it runs; a play whose
state, steps or outcome differ from the touch-down's; a view size that differs from the touch-down's; a snapshot or play
of another level. Dropping the pending step alone is not enough: the flow keeps its own hover (`CarryGesture.swift:314`)
and would still drop on it at release. The shared `resetView()` keeps the touch as well, and the measured steps would no
longer fit the camera.

**Targets.** No new target. `WavefrontWeaverScene` stays pure. `WavefrontWeaverExperience` gains the product
VisualCoreUI (package VisualCoreRendering, `condition: .when(platforms: [.iOS])`, as `ColorVaultsExperience` has it);
`WavefrontWeaverExperienceTests` the same; `WavefrontWeaverSceneTests` gains `resources: [.copy("Fixtures")]`. No
XcodeGen change: the package is already linked, and the module is registered at R03-G18-10.

**Context lifecycle.** `setHighlight`, `update(state:)` and `camera` make no GL call. A class change rebuilds one part's
renderer at the next draw with the context current. After a context loss the shared lifecycle rebuilds every part; the
stored highlight is applied again, because the part list is published from it. A lit failure falls back to the unlit
drawing, which shows no highlight. It gets the camera when `unlitDrawing()` makes it (line 388) and on every later
change in the `camera` setter (line 92).

**Numeric stability.** Projection and angles are `Double`. The chooser compares cosines; the smallest half angle to a
neighbouring direction is 9.2° (prediction), far above rounding. The dial adds arc lengths, never angles, so there is no
jump at 180°. Non-finite events are ignored by the shared flow.

## Fail-closed paths

| Case | Behaviour |
|---|---|
| Non-finite touch or time | ignored; nothing changes |
| Snapshot or play of another level | touch rest inert, pending step dropped, selection cleared, no action |
| Command, changed play or changed view size in a touch | touch rest inert, pending step dropped, no action from the touch |
| New level while the old picture is still drawn | the input view keeps the old level until `replace(_:at:)` is true |
| Part codes of a source failed | that source is one pickable; with two controls touch moves it |
| Duplicate or too many pickables | the picker refuses: a miss, so a drag orbits |
| Direction drawn under 8 points | no candidate; keys still offer it |
| Step the rules refuse, or no steps left | play state shown; release still sends one action and the rules answer |
| Drawing refuses a state | the last picture stays; the attempt counts as the change and is not repeated |
| Highlight variant fails to build | lit path falls back to unlit, as for every program, with the same camera |
| Setting out of range | typed error `r3-g18.input`; the old settings stay |
| Frame number does not rise | no time passes; a lower number restarts the count from there (research D1) |

## Pre-mortem

The gate failed. The nine likeliest reasons, each with its early test:

| # | Risk (wave mathematics and visual complexity first) | Early test |
|---|---|---|
| P1 | Nodes blink: many nodes appear and vanish with one step, and a preview scrub flashes them | pacer tests first (row 5); rendered ww-058 scrub in the first simulator pass |
| P2 | Beads and shells hide a small source, so touch cannot take it in a middle state | reach test over 515 states on the host, on `pick` alone, before the controller is installed (row 21); the touches through the real controller follow in a rerun |
| P3 | Spires behaves differently after L2 | row 9 right after the lift, before any Weaver code uses it |
| P4 | A drag steps in the wrong direction where drawn axes meet at small angles | chooser test over all levels and three views (row 21) |
| P5 | The unselected picture changes by a bit through the new variants | source text of classes 0 … 5 compared, then five lit stills byte for byte |
| P6 | Highlight hides the blaze: a woven ring is already near white | twin test per class: mean luminance up by at least 0.05 (0.10 predicted for the blaze) |
| P7 | The paced picture feels late after a carry starts | device campaign; the bound is 10 frames; see ruling O2 |
| P8 | Host tests grow past 30 s and group c past 432 s | suite times read at row 20; the reach test uses the lowest detail |
| P9 | A release after a key press still sends a step | the interrupted transcripts of research D9 (row 20) |

## Simulator route

1. Commit sources and tests. Export HEAD with `git archive` into this gate's own folder outside the repository's
   location, and clone the ANGLE frameworks into it (quickstart.md). Never remove another gate's export.
2. Row 26 builds once. Row 44 runs first, **without** the stills switch: the parity and safety suites of R03-G18-05,
   because this gate edits their shaders and their drawing. Then row 27 runs with the switch in the shell, never in the
   argv. Its Spires suite writes its own stills (`cas-…`) into the same folder of the export; they are not copied.
   (Corrected at tasks, 2026-12-27.)
3. Copy the nine named stills, write `SHA256SUMS`, run rows 28 and 29.

The lit stills of R03-G18-05 are not rewritten: `WavefrontWeaverInputTests` draws the five lit frames with nothing
selected and compares their digests with the committed `SHA256SUMS`.

## Run-checks

Each check is `python3 scripts/migration_ledger.py run-check --gate R03-G18-06 --name <name> -- <argv>`. `<base>` is
HEAD at T-001, at or after `40a437737` (the VisualCore lifts of R03-G17-06); against the planning HEAD `65e290bd5` row 1
would fail (analysis A1). The `|` in a filter is escaped here.
Est. times are estimates. Row 43 must fail: it runs the new Spires test before its repair and stays on record as a
failed attempt. Rows 4a … 4d, 43 and 44 were added at tasks,
2026-12-27. A trial of 4b took 286 s on a heavily loaded machine; it is no evidence.

| # | Name | Argv | Proves | Est. s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/WavefrontWeaver Packages/ExperiencesRound03/ColorAlchemySpires Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources docs/apps/wavefront-weaver docs/apps/color-alchemy-spires docs/api` | nothing changed before the gate | < 1 |
| 2 | `api-before` | `python3 scripts/check_public_api.py` | count before; 0 undocumented | 1 |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1806-ww-api-before.txt --update` | the game's count before | < 1 |
| 4a | `model-phone` | `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_model.py Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json 390 844` | the predictions of research D4 to D6 repeat for the 390 × 844 view (the lead's copy of the scripts) | 60 … 300 |
| 4b | `model-tablet` | `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_model.py Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json 1024 768` | the predictions of research D4 to D6 repeat for the 1024 × 768 view (the lead's copy of the scripts) | 60 … 300 |
| 4c | `model-landscape` | `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_model.py Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json 844 390` | the predictions of research D4 to D6 repeat for the 844 × 390 view (the lead's copy of the scripts) | 60 … 300 |
| 4d | `model-visible` | `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_visible.py Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json` | the fewest and median exact points of research D6 on all three views, which rows 4a to 4c do not print (they count inside the 44-point circle) | < 10 |
| 5 | `pacer-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter DrawnStatePacerTests` | L1; host part of SC-006 | 10 … 40 |
| 6 | `session-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter CarrySessionTests` | L2 | 10 … 40 |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 60 |
| 8 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the adoption builds; again as `host-build-r2` after the manifest edit | 30 … 180 |
| 9 | `adopt-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpires` | every Spires host suite; digest `3fdf6019…341ffc` unchanged | 60 … 200 |
| 10 | `adopt-pin-line` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift 96 96` | the pin was not edited | < 1 |
| 11 | `adopt-no-copy` | `git grep --no-index -L -F -e "var downSource" -e "var suppressed" -e "var pointers" -- Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresInteraction.swift` | the copy is gone | < 1 |
| 12 | `spires-manifest-write` | `python3 scripts/check_package_manifest.py --experience r03-g05.color-alchemy-spires --write` | hashes refreshed | < 1 |
| 13 | `spires-manifest` | `python3 scripts/check_package_manifest.py --experience r03-g05.color-alchemy-spires` | manifest matches | < 1 |
| 14 | `api-update` | `python3 scripts/check_public_api.py --update` | baseline rewritten; only L1 and L2 lines added | 1 |
| 15 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 of 7 reference steps | 25 … 60 |
| 16 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | the other 4 | 35 … 90 |
| 17 | `api` | `python3 scripts/check_public_api.py` | 0 undocumented; 19 lines more than before the lift: 8 of L1, 10 of L2, 1 of L3 (the baseline is a set, and 9 of the 19 public declarations of L2 have the text of existing lines) | 1 |
| 18 | `documented-api-scenes`, `documented-api-parameters` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`; second check with `.../VisualCoreParameters` as the folder | 0 undocumented | 1 |
| 19 | `visualcore-tests` | `timeout 540 swift test --package-path Packages/VisualCore --filter "VisualCoreScenesTests\|VisualCoreParametersTests"` | nothing else changed | 60 … 200 |
| 20 | `interaction-host-1`, `-2`, `-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverInteractionTests` | SC-001, 003, 004, 005; two equal digests, then the pin asserted | 30 … 90 each |
| 21 | `reach-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverReachTests` | SC-002; every source touchable in 515 states; chooser on three views | 20 … 60 |
| 22 | `twin-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverHighlightTwinTests` | bit-equal at 0; rise, hue and cap per class | 15 … 40 |
| 23 | `look-pins` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter "WavefrontWeaverLookTests\|WavefrontWeaverSceneTests\|WavefrontWeaverPinSetTests"` | look digest `c5a4dbef…74c4` and five scene digests unchanged. `WavefrontWeaverSceneTests` is also the name of the target, so the filter runs every scene suite: 71 tests in 76.6 s at R03-G18-05, now with the new suites | 80 … 160 |
| 24 | `ww-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift 251 257` | the scene pins were not edited | < 1 |
| 25 | `host-release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target WavefrontWeaverScene` | no debug-only name in shipped code | 20 … 90 |
| 26 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | one build of the export | 7 … 540 |
| 27 | `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverSceneTests/WavefrontWeaverInteractionTests WavefrontWeaverExperienceTests/WavefrontWeaverInputTests WavefrontWeaverExperienceTests/WavefrontWeaverHighlightParityTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests --result-name r03g1806-sim-27-x` | SC-001 on iOS, adapter, camera of the fallback, SC-006 rendered, SC-007, nine stills; the Spires adoption and repair on iOS (3 tests) | 60 … 200 |
| 28 | `stills-copied` | `python3 scripts/compare_stills.py --a <export>/docs/apps/wavefront-weaver/stills-input/ios27 --b docs/apps/wavefront-weaver/stills-input/ios27 --ids ww-001-selection ww-001-pending ww-001-mark ww-061-selection ww-061-pending ww-061-mark ww-081-selection ww-081-pending ww-081-mark --limit 0` | 9 stills, difference 0 | < 1 |
| 29 | `stills-sums` | `python3 scripts/compare_stills.py --a docs/apps/wavefront-weaver/stills-input/ios27 --b docs/apps/wavefront-weaver/stills-input/ios27 --limit 0` | `SHA256SUMS` matches | < 1 |
| 30 | `old-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/wavefront-weaver/stills docs/apps/wavefront-weaver/stills-lit` | earlier stills untouched | < 1 |
| 31 | `ww-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverShaders.swift` | no shared GLSL function redefined | < 1 |
| 32 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1806-ww-api.txt --update` | 0 undocumented; count recorded | < 1 |
| 33 | `documented-api-ww-scene`, `documented-api-ww-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/WavefrontWeaver/Scene`; second check with `Packages/ExperiencesRound03/WavefrontWeaver/Experience` as the folder | 0 undocumented | 1 |
| 34 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in a new file | 10 … 200 |
| 35 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter "PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver"` (alone) | at most 432 s, else §CI group | 320 … 400 |
| 36 | `docs` | `python3 scripts/validate_docs.py` | documents valid | 2 |
| 37 | `script-tests-a` | `python3 scripts/test_scripts.py -k "__main__.[A-L]*"` (alone, `--timeout 900`) | exit 0 | 45 … 260 |
| 38 | `script-tests-b` | `python3 scripts/test_scripts.py -k "__main__.[M-Z]*"` (alone, `--timeout 900`) | exit 0 | 20 … 40 |
| 39 | `script-tests-c` | `python3 scripts/test_scripts.py -k "tool_tests_*"` (alone, `--timeout 900`) | exit 0 | 320 … 380 |
| 40 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree | 2 |
| 41 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state, or its deferral stated | < 5 |
| 42 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | catalog current | 2 |
| 43 | `spires-undo-red` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter commandDuringACarrySendsNoDrop` | **must fail**: only the new Spires test exists then; it runs before the repair | 30 … 120 |
| 44 | `sim-27-lit-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverLookParityTests WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests --result-name r03g1806-sim-27-lit-x` | the look of R03-G18-05 holds on the edited shaders and drawing: 22 tests; before row 27, stills switch unset | 40 … 120 |

Quotes in the argv column mark one argument; they are not part of it. If row 9 passes 432 s, it is split by suite.
`--ids` of row 28 are the file names without `.png`.
`check_documented_api.py` takes one folder, so rows 18 and 33 are two checks each.

Success criteria: SC-001 rows 20, 27; SC-002 row 21; SC-003 to 005 row 20; SC-006 rows 5 and 27; SC-007 rows 22, 23, 27;
SC-008 rows 27 to 29.

## CI group

- Wavefront Weaver is in group c (`ci.yml:316`): `PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|
  WavefrontWeaver`. Last measurement: 342.2 s (`R03-G18-05.ci-mirror-c`, exit 0, a loaded machine).
- New host tests are held to 30 s, so about 372 s are expected. That is under the warning line of 432 s and the move
  line of 459 s. **Group c stays.**
- If row 35 passes 432 s it is repeated once alone; past 459 s Wavefront Weaver moves to a new group with the next free
  letter (i on 2026-12-27) and both groups are measured. Tests are not cut to fit.
- Color Alchemy Spires is in group a (396.7 s, `R03-G17-05.ci-mirror-a`). The adoption adds no test there; the repair
  adds one short test. The tests of L1 and L2 run in the VisualCore job.

## Order of work

1. Rows 1 to 3. Nothing of Wavefront Weaver is installed before the lift commit.
2. L1 and L2 in parallel (A, B). **The VisualCore window opens after the reference rows of R03-G17-06 are green**
   (`reference-1`, `reference-2-x` and `visualcore-tests` of that gate); drafts do not wait. Rows 5 to 7. Spires
   adoption, rows 8 to 14, 17 and 18. One commit: lifts, tests, adoption, manifest, API baseline, VisualCore README.
   Push after the pre-push scan. Rows 15, 16 and 19 while nothing else builds; then the window closes. **R03-G17-06 and
   R03-G19-06 can use L1 from this commit on.**
   Then the repair commit of Spires (contracts/shared.md): row 43 with the test alone, the repair, row 9 and the
   manifest again. Then `Package.swift` with a placeholder fixture, row 8 again, and the model rows 4a to 4d on an idle
   machine. (Corrected at tasks, 2026-12-27.)
3. In parallel against [contracts/interaction.md](contracts/interaction.md): C, E, F, G, H, J; then D on C's and E's
   files; I last.
4. Rows 20 to 25. The digest starts as RECORD, two equal runs pin it, the third asserts it.
5. Commit, export, rows 26, 44 and 27 to 31.
6. Rows 32 to 41, converge until nothing is appended, row 42, seal, record.

## Implementation split

| Agent | Files | Needs |
|---|---|---|
| A | L1 and its tests | contracts/shared.md |
| B | L2, its tests, the Spires adoption | contracts/shared.md, research D2 |
| C | picking and chooser | contracts/interaction.md §Picking |
| D | controller | C, E, L2 |
| E | input map | contracts/interaction.md §Input map |
| F | shading term, variants, lit drawing, flat drawing's camera, frame driver | contracts/interaction.md §Highlight, L1 |
| G | interaction tests and fixtures | contracts |
| H | twin and parity tests | F's contract |
| I | input view and its tests | D |
| J | reach, chooser and picking tests | C |

At most ten agents, one writer per file. The lead installs, builds, retests every result and commits.

## Risks handed to later gates

| Gate | Hand-over |
|---|---|
| R03-G17-06, R03-G19-06 | L1's exact API; `record(_:at:)` is for `TickPacer` |
| R03-G18-07 | hints and replays ask `WavefrontWeaverFrameDriver.isReady(at:)` before each step |
| R03-G18-08 | `qualityTiers` equal to the four looks (clarify Q5) |
| R03-G18-10 | on-screen step buttons of 44 points; cue drawing; frame numbers at 60 per second; landscape phone, where a step can be 15.4 points; `replace(_:at:)` for a new level, and only then its snapshot and play for the input view; after the end a new play for "restart" and an answer for "undo", which the rules refuse although the shared text names both (O3) |
| X-R03-G18 | iOS 26.5: the same classes and the nine stills within 2/255 |
| Device campaign | touch latency, feel of the 10-frame wait, VoiceOver, hardware keys |

## Complexity Tracking

No violation to justify.

## Rulings of the lead (2026-12-27)

- **O1, a frame number that goes back**: the drawn state stays and the interval is counted afresh from the lower number.
  This keeps the flash bound in every case.
- **O2, the highlight is paced with the state**: one pacer for both, because Tab held down could otherwise blink two
  sources quickly. Cost: a preview that follows its selection within 10 frames waits for the rest of them.
- **O3, a solved play**: the shared text is used as the spec says. `WavefrontWeaverPlay.apply` refuses undo and restart
  after the end, so R03-G18-10 builds a new play for "restart"; the hand-over names it.
- **O4, fixed sources**: a fixed source is carried without any target (research D3). The shared flow stays as it is.
- **O5, the model scripts**: the lead keeps them under `.autonomy/private/lead-scripts/g1806/`; rows 4a to 4d run them,
  the three large ones with one view each, so that no run comes near its limit. (Corrected at tasks, 2026-12-27.)
- **Window**: this gate makes its own VisualCore commit, with its own API baseline update and reference regression. Its
  window opens after the reference rows of R03-G17-06 are green, so two VisualCore changes are never open together.
  (Corrected at tasks, 2026-12-27.)
