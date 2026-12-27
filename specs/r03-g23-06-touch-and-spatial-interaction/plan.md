# Implementation Plan: R03-G23-06 — Aurora Geode: Touch and spatial interaction

**Gate**: R03-G23-06 | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Status**: planned, corrected at checklist
(F1 … F12) and at analyze (A1 … A16, at the end)

**Input**: the clarified spec with its amendments P1 … P12, the archived plan prompt, the plan sets of R03-G20-06 and
R03-G22-06, the hand-overs of R03-G17-06, R03-G18-06 and R03-G19-06, and the sources of commits `9664e63d0` to
`49f407450`. [M] marks a figure of a model, a prediction; [L] a figure of an earlier gate's record; "arithmetic" one
worked out by hand; "scratch" what was compiled or run in a scratch copy. Nothing of this gate was built or tested in
the repository.

## Summary

- **Pull a light or swing its fan; lifting the finger spends one edit.** Rows of 44-point buttons, keys and assistive
  actions send the same actions at the same cost.
- **12 frames after a cut are not enough, and neither are 30 after a step.** The exact bound over every order of wishes
  gives 6 swings, 3 flashes, with 30 and 12 in 66 of 128 cases, and still 3 flashes with 30 and 16. With **36 and 16**
  no computed case passes 5 swings, 2 flashes (research D2). Two rules had to be added to get there: a new light waits
  for a cut of its own, and only a change of one single light is a step.
- **One VisualCore window with two lifts**: the authored view as a parameter of the shared framing, and `BlendPacer`,
  the pacer that R03-G22-06 planned for itself and named this gate as the trigger to lift (research D1, D3). A third,
  small piece joined at implement (2026-12-27): `BoundedOrbit.isNearerThanAuthored`, the near rule's question, which
  Pendulum Timeglass, Time-Lock Labyrinth and Phase Garden ask as well.
- **The halo is looked at blind on the real renderer before any still is recorded.**
- **CI group h stays below 432 s** by estimate, 331 … 371 s with Snowflake Foundry in it.

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00; Python 3 and one C file for the models.
- **Packages**: `Packages/ExperiencesRound03` (AuroraGeodeScene, -Experience and their tests); `Packages/VisualCore`
  (VisualCoreScenes, VisualCoreParameters and their tests). AuroraGeodeCore is not edited. No new target, scheme, bundle
  identifier or XcodeGen link.
- **Manifest**: `AuroraGeodeExperience` and its tests gain `VisualCoreUI` (package VisualCoreRendering, iOS only); the
  scene tests gain `resources: [.copy("Fixtures")]`. `VisualCoreParameters` is linked already.
- **Testing**: Swift Testing on macOS and the iOS 27.2 simulator. iOS 26.5 for this game at X-R03-G23. No device: device
  tests are the same suites, prepared and off until ImplementationLock-100.
- **Performance**: one pick per touch-down over at most 40 points and capsules; no work queue. Latency is a device item.
- **Limits**: 4 lights, 8 controls, 9 elements, 12 rods, 24 lanes; under 1 MB of new state (estimate).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: two variants of existing programs on the shared lit drawing; no second renderer |
| II App-neutral public API | pass: `SphereView`, `BlendPacer` and `BlendPaint` name no game and no ProjectM type |
| II-a Preserve the reference | pass when `reference-1` and `reference-2-x` pass: VisualCore changes |
| III GPU lifecycle and threads | pass: camera, highlight and pacer make no GL call; variants live and die with the drawing |
| IV Host-testable, test-first | pass: framing, pacer, picking, controller, map and twin are pure |
| V Implementation before devices | pass: nothing runs on a device; `guard-device` untouched |
| VI Evidence over assertion | pass: every criterion has a row in §Run-checks; model figures are marked as predictions |
| VII Native, accessible UI | pass: SwiftUI buttons of 44 points; keys and VoiceOver reach every action; words beside light |
| VIII Public Apple APIs, privacy | pass: public UIKit and SwiftUI only; no input is stored or sent |
| IX Bounded untrusted input | pass: settings refused with `r3-g23.input`; ids, directions and views bounded or sanitised |
| X Licensing and provenance | pass: own code and shader text only |
| XI One app | pass: existing targets; no new app target or bundle identifier |
| XII One purchase, no ads | pass: entitlement untouched |
| XIII Code-driven visuals | pass: halo and raised rods are computed; no asset |

## Copy check

Searches of 2026-12-27 over the Swift and GLSL sources (`git grep -n -E '<pattern>' -- Packages`).

| Piece | Pattern | Found | Decision |
|---|---|---|---|
| input of this game | `AuroraGeode(Pick\|Inter\|Input\|Control\|Light)` | `AuroraGeodeLightPose`, a drawing state | new, this game |
| authored view as a value | `struct SphereView\|pitchRange` | nothing | **lift**: VisualCoreScenes |
| pacer with blends | `BlendPacer\|MoirePicturePacer` | only the plan of R03-G22-06 | **lift**: VisualCoreParameters |
| pacers for ticks, for cuts | `TickPacer\|DrawnStatePacer\|FrameDriver` | tick steps; cuts only; cuts with a drawing | not usable for blends of any two settings |
| carry flow | `struct CarrySession\|struct CarryGesture` | VisualCoreScenes | reuse |
| pickers, drag on a plane | `enum HandlePicker\|enum ScenePicker\|struct HandleDrag` | VisualCoreScenes | reuse |
| framer, orbit | `struct SphereFramer\|struct BoundedOrbit` | VisualCoreScenes | reuse |
| selection cycle, history keys, sentences | `SceneSelectionCycle\|SceneHistoryCommandMap\|SceneAnnouncements` | VisualCoreScenes | reuse |
| slot strip, input view | `struct PuzzleSlotStrip\|class SceneInteractionView` | VisualCoreUI | reuse |
| flash counter | `enum FlashCounter` | shared | reuse |
| step between settings | `struct AuroraGeodeStep` | this game | reuse |

**Would a second game copy a new piece?** The halo is five lines of this game's slab. The button description is a third
one of its kind (Pendulum Timeglass, Moire Observatory); moving `PuzzleSlot` to VisualCoreScenes would replace all
three, but it touches two other games and is left out of this window.

## Project Structure

```text
specs/r03-g23-06-touch-and-spatial-interaction/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/interaction.md
└── checklists/, tasks.md (later steps)
```

### Files, each with one writer

AG = `Packages/ExperiencesRound03/AuroraGeode`, VC = `Packages/VisualCore`.

| File | Kind | Writer | Content |
|---|---|---|---|
| `VC/Sources/VisualCoreScenes/SphereFraming.swift` | edit | SOURCES | `SphereView`, five parameters |
| `VC/Sources/VisualCoreScenes/SphereFramer.swift` | edit | SOURCES | `view` |
| `VC/Tests/VisualCoreScenesTests/SphereViewTests.swift` | new | TESTS | defaults bit for bit, both steep views, bad values |
| `VC/Sources/VisualCoreScenes/BoundedOrbit.swift` | edit | drafting agent of the near rule | `isNearerThanAuthored` |
| `VC/Tests/VisualCoreScenesTests/BoundedOrbitTests.swift` | edit | the same | at, nearer, farther, turned, reset, one ulp |
| `VC/Sources/VisualCoreParameters/BlendPacer.swift` | new | SOURCES | `BlendPaint`, `BlendPacer` |
| `VC/Tests/VisualCoreParametersTests/BlendPacerTests.swift` | new | TESTS | table of the contract and seeded series, both with 36, 16 and with 16, 16 and Moire's `next` |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | edit | lead | the new declarations |
| `AG/Scene/AuroraGeodePicking.swift` | new | SOURCES | controls, pickables, pick, direction, aim, elements |
| `AG/SceneTests/AuroraGeodePickingTests.swift` | new | TESTS | 64 points × 3 levels against an own test, badges, sense of turn |
| `AG/Scene/AuroraGeodeInteraction.swift` | new | SOURCES | controller, output, `levelView` |
| `AG/Scene/AuroraGeodeInputMap.swift` | new | SOURCES | settings, keys, elements, rows, texts |
| `AG/Scene/AuroraGeodePicture.swift` | new | VIEW | picture and `next` |
| `AG/SceneTests/AuroraGeodeInteractionTests.swift` | new | TESTS | transcripts, refusals, readings, frames, arrows |
| `AG/SceneTests/Fixtures/interaction-transcripts.json` | new | TESTS | fixture |
| `AG/SceneTests/AuroraGeodePacingTests.swift` | new | VIEW | this game's pictures through the pacer |
| `AG/Scene/AuroraGeodeShading.swift` | edit | LOOK | halo and raised rods in the CPU twin |
| `AG/Scene/AuroraGeodePartCodes.swift` | edit | LOOK | `AuroraGeodeHighlight`, `halo`, `levelRadius` |
| `AG/SceneTests/AuroraGeodeHighlightTwinTests.swift` | new | LOOK | twin against its own oracle, bounds of FR-007 |
| `AG/Experience/AuroraGeodeShaders.swift` | edit | LOOK | programs 10 and 11, `slotStride` 12 |
| `AG/Experience/AuroraGeodeLitDrawing.swift` | edit | LOOK | `setHighlight`, `show`, `pacedLength`, camera to the fallback |
| `AG/Experience/AuroraGeodeGeometryDrawing.swift` | edit | LOOK | `setCamera` |
| `AG/Experience/AuroraGeodeInputView.swift` | new | VIEW | adapter |
| `AG/Experience/AuroraGeodeLightStrip.swift` | new | VIEW | the two rows |
| `AG/ExperienceTests/AuroraGeodeInputTests.swift` | new | VIEW | view, transcripts, button sizes, fallback camera, stills |
| `AG/ExperienceTests/AuroraGeodeHighlightParityTests.swift` | new | LOOK | base stills, nine texts, parity, vectors |
| `AG/ExperienceTests/AuroraGeodeLookPictureTests.swift` | new | LOOK | ag-088 in both sizes for the blind look |
| `AG/ExperienceTests/AuroraGeodePacingFlashTests.swift` | new | LOOK | the six flash cases |
| `Packages/ExperiencesRound03/Package.swift` | edit | lead | links, fixtures |
| `docs/apps/aurora-geode/stills-input/ios27/` | new | lead | nine stills, `SHA256SUMS` |
| `docs/automatedtesting.md`, `README.md` | edit | lead | times, state |

`AuroraGeodeFrameDriver.swift` of the spec's draft list is gone: the shared pacer and `show` take its place. No existing
test file changes, so no pinned digest line can move by accident.

## Architecture and data flow

```text
touch, pinch ─▶ SceneInteractionView ─▶ AuroraGeodeInteraction ─▶ actions ─▶ AuroraGeodePlay
keys, VoiceOver ─────────┘  ▲  perform       │ selection, preview, camera        │ setting
light row, direction row ───┘                ▼                                   ▼
                       AuroraGeodePicture(level, setting with preview, control, gain)
                                             ▼
        BlendPacer (shared, one per screen) with AuroraGeodePicture.next ─▶ hold | cut | blend
                                             ▼
        AuroraGeodeLitDrawing.show ─▶ update / setStep + setHighlight ─▶ ANGLE ─▶ Metal
                                             └─ litContent ─▶ next touch-down picks on it
```

Rows and words follow the wanted state at once; only the picture is paced. The camera is not paced.

### Package dependencies

```text
AuroraGeodeCore ◀─ AuroraGeodeScene ◀─ AuroraGeodeExperience ─▶ VisualCoreUI (iOS only, new)
VisualCoreScenes, VisualCoreParameters ◀──┘        └─▶ VisualCoreRendering, VisualCoreEffects (iOS only, as today)
```

### Context lifecycle, CPU and renderer isolation

- Framer, controller, map and pacer are values without GL and run on the host. Only the drawing touches GL, on the main
  actor, as today.
- `releaseGPU` and a tier change keep camera, highlight and shown setting, because they live on the CPU side. Programs
  10 and 11 are built when first drawn and released with the others. The pacer needs no reset after a lost context.
- A new selection changes the class of at most three parts: the slab, and the fans of the old and the new light. The
  meshes stay. Since R04-F05 `LitPartDrawing` keeps the replaced renderer as a spare and draws it again when its class
  returns, so only the first highlight of a part builds. A part's class is set when the parts are handed over:
  `setHighlight` hands them over again when a lit class changes.

### Decisions

| Id | Decision | Reason | Research |
|---|---|---|---|
| A1 | `SphereView`, a value with total `init`, as last parameter with today's values | five functions and the framer stay source- and bit-compatible; the `try!` cannot trap | D1 |
| A2 | `stepGap` 36, `cutGap` 16, both also the lowest values | exact bound 2 flashes | D2 |
| A3 | light and setting never change in one start of a step | 7 swings otherwise, at 30 and 12 | D2 |
| A4 | a step only when exactly one light differs; restart is a cut | a blend of two lights (ag-069) alone swings a region 3 times | D2 |
| A5 | `BlendPacer` in VisualCoreParameters; no frame driver | second game with the same rules | D3 |
| A6 | pick on the setting a step leads to | one snapshot; at most 27 frames of difference | D4 |
| A7 | "move" is framed by the ball, "aim" by the fan | two elements of one light keep different frames | D5 |
| A8 | the arrow is turned by the yaw only | within 36 degrees of the drawn direction at every pitch | D5 |
| A9 | length 0 as soon as `fallbackReason` is set, and while the camera is nearer than the level camera; one camera for both drawings | the flat picture cannot step; a near step swings a region up to four times | D6, D2 |
| A10 | blind look at ag-088 before stills | an own part would be the next choice, R03-G23-07 | D7 |
| A11 | two more program classes instead of a uniform in all | recorded texts stay byte-identical | D7 |
| A12 | a command calls `CarrySession.forget()`; a preview by keys lives in the controller | what the shared carry session offers | D8 |
| A13 | Aurora Geode stays in group h | 331 … 371 s | D9 |

## Numeric stability

- Aims and directions are integers modulo 8; an angle is rounded once per event and never summed up over events.
- At pitch 0.6 the middle ray meets the plane of the lights at 34 degrees, one at the top edge of the view at 4. Below
  5.7 degrees `HandleDrag` keeps the last value, so a finger there changes nothing.
- Within 8 points of the light's centre no angle is taken.
- `SphereView` clamps before `OrbitLimits` checks, so a value that is not finite cannot reach the `try!`.
- The frame difference is taken once per call and may be negative; nothing is multiplied by it. An overflow counts as a
  gap that is over, as in `DrawnStatePacer`, and as a running blend that is over. Both differences are taken that way,
  so no frame index traps.
- `allowsSteps` compares the orbit's distance with the stored authored distance; after a reset the two are the same
  number. A window turned after an orbit keeps the orbit's distance: from landscape to portrait at rest that is nearer
  than the new level camera (9.6 against 18.5 units on ag-001 [M]), so every change is a cut until "Reset view" or a
  pinch outwards.
- Mesh and scene digests are compared in debug builds only.

## Fail-closed paths

| Failure | What happens |
|---|---|
| setting out of range or not finite | `AuroraGeodeInputError`, reason code `r3-g23.input`, no object |
| scene or play of another level | selection and preview cleared, nothing picked, nothing sent |
| accessibility action with an unknown id | nothing changes, a running touch goes on |
| place outside or taken | no preview is drawn; the step is sent on release and refused by the rules |
| rules refuse | cue and text, preview dropped, no retry |
| drawing refuses a setting | picture and light kept, `sceneReason`; not repeated |
| program 10 or 11 fails to compile | `fallbackReason`, flat scene in the same camera, every change a cut |
| frame index goes backwards | nothing new is drawn at once; a running step shows its end; the gap counts from there |
| command during a touch | the touch ends without effect, then the command runs |
| picture of another level reaches a drawing | nothing changes; the caller makes a new drawing (R03-G23-10) |

## Pre-mortem: Crystal solids visual complexity

It is a month later and the gate has failed. **On ag-088, with three lights, forty places and eight panes, the player
lit a light and took another for it.** The halo lay under a pane's reflection and beside the trace of a second fan. The
test had counted 68 changed pixels and was green, because it compared with the picture before, which no player sees.

| # | What went wrong | Early test |
|---|---|---|
| 1 | the lit light is taken for another | the blind look at ag-088 in both sizes on the real renderer, before stills; a wrong answer brings the selection shape of R03-G23-07 forward |
| 2 | a third flash that the model did not see, or a fourth after zooming in | `sim-27-pacing` runs as soon as `show` exists, with the worst orders of the model and no margin added; the bound is 2. `pacing-host` proves that a near camera only cuts, `sim-27-pacing` plays it once. A step that is finished near stays: at most 3 flashes (arithmetic), handed on |
| 3 | the first drag turns the camera or the fan the wrong way | sense-of-turn test on all eight aims, and on yaw 90 and 180 degrees |
| 4 | another game's first view moved with the lift | `SphereViewTests` compare every default call bit for bit with an own copy of the old expressions; the existing framing pins stay unedited; `host-other-framers` runs three of the games that use the framer as a sample, CI runs all |
| 5 | an unselected picture changed | `sim-27-base` first: nine texts and five stills, byte for byte |
| 6 | the halo is drawn at the old place during a step | parity at three shares of a step with the light selected |
| 7 | two rows of eight leave no picture on a small phone | hosted heights at 390, 375 and 320 points for 4 lights, before the wrapper is finished |

## The VisualCore window

One window, one commit, one push: both lifts with their tests, the API baseline and the package README. It opens only
when no other window is open. R03-G22-06 has not yet written its pacer (search of 2026-12-27). **Ruling of the lead
(2026-12-27):** this window opens first. Moire Observatory uses `BlendPacer(blendGap: 16, cutGap: 16)`,
`MoirePicturePacer.swift` is never written, and its pacer tasks wait for this window's commit. R03-G16-09 and
R03-G24-04 have closed theirs; R04-F05 has one on its list, and only one is open at a time. The window needs nothing
else of this gate.

The regression has seven steps in two rows, as in R03-G17-06 and R03-G19-06: three builds, then the four tests, two each
on iOS 27 and iOS 26. That is the only iOS 26 run of this gate.

## Simulator route

iOS 27.2, one pass. Audits stay off (`VC_RUN_AUDITS` unset).

| Step | Work |
|---|---|
| 1 | commit; `git archive HEAD` into `<export>` outside the Documents folder; clone the ANGLE frameworks |
| 2 | `sim-build-27` |
| 3 | `sim-27-base` first, then `sim-27-lit` |
| 4 | `sim-27-pacing`, before any picture is judged |
| 5 | `sim-27-look`; then, as a task of its own, the blind look by the order of SC-007, the answer written down before the key is read |
| 6 | `sim-27` with stills written; look at the nine, copy, `SHA256SUMS`, `stills-copy-equal` |

## Run-checks

Each is `python3 scripts/migration_ledger.py run-check --gate R03-G23-06 --name <name> -- <argv>` with `--timeout 540`,
or 900 for the script tests. Reruns take `-r2`, `-r3`. `\|` in the table is a plain `|`; quotes only keep a shell from
reading a pattern. `<clone>` is an APFS clone of the working tree outside the Documents folder.

| Name | Argv | Proves |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources docs/apps/aurora-geode` | only that the working tree holds no edit of these paths; what moved since the plan is read from `git log` |
| `api-before` | `python3 scripts/check_public_api.py` | baseline matches; count noted |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2306-ag-api-before.txt --update` | game count before |
| `flash-bound-start` | `python3 -B .autonomy/private/lead-scripts/g2306/run_bound.py 4 0 100 1 start 36,16,0` | SC-006, model part; prediction only; exit 1 above 5 swings |
| `flash-near` | `python3 -B .autonomy/private/lead-scripts/g2306/near_model.py` | research D2: near cuts give at most 4 swings, a near step 8; exit 1 otherwise; prediction only |
| `flash-bound-walk` | `python3 -B .autonomy/private/lead-scripts/g2306/run_bound.py 4 0 100 1 walk 36,16,0` | the same for the stored solutions; prediction only; exit 1 above 5 swings |
| `frames-model` | `python3 -B .autonomy/private/lead-scripts/g2306/run_frames.py` | SC-003, frames; prediction only; exit 1 for a frame under 44 points or outside |
| `arrows-model` | `python3 -B .autonomy/private/lead-scripts/g2306/run_arrows.py` | SC-003, arrows; prediction only; exit 1 above 40 degrees |
| `framing-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'SphereViewTests\|SphereFram\|CarrySessionTests\|TwistSessionReframe'` | the lift, and unchanged defaults |
| `orbit-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter BoundedOrbitTests` | the near rule's question |
| `pacer-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter BlendPacerTests` | the pacer |
| `visualcore-tests` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'VisualCoreParametersTests\|VisualCoreScenesTests'` | no regression |
| `host-other-framers` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaultsInteractionTests\|WavefrontWeaverInteractionTests\|PhotonOrchardInteractionTests'` | three games on the default view keep their transcripts |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `api-update` | `python3 scripts/check_public_api.py --update` | only the new and the six changed lines (five functions, `SphereFramer.init`) |
| `api` | `python3 scripts/check_public_api.py` | baseline equal, all documented |
| `documented-api-scenes` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | names are in the VisualCore documents |
| `documented-api-parameters` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters` | the same |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | steps 1 … 3 |
| `clone-equal-vc` | `git diff --no-index --exit-code --stat Packages/VisualCore/Sources <clone>/Packages/VisualCore/Sources` | the clone holds this tree, before `reference-2-x` |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | steps 4 … 7 |
| `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | manifest and sources build |
| `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeHighlightTwinTests` | SC-007 on the CPU |
| `look-pin-line` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeLookTests.swift 84 84` | look digest untouched |
| `scene-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneTests.swift 62 154` | scene digests untouched |
| `picking-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodePickingTests` | SC-002 |
| `interaction-host-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests` | SC-001, SC-003 … SC-005, SC-008; prints the digest |
| `interaction-host-2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests` | the same digest |
| `interaction-host-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests` | the pinned digest is asserted |
| `pacing-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodePacingTests` | SC-006 on the host |
| `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests` | the whole scene bundle, digests included |
| `cpu-new-suites` | `/usr/bin/time -p timeout 540 swift test --skip-build --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode(Picking\|Interaction\|Pacing\|HighlightTwin)Tests'` | CPU time of the four new host suites |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target AuroraGeodeScene` | release compiles |
| `no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeShaders.swift` | no shared GLSL function redefined |
| `sim-build-27-digests` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | an export with the new parity test and `<base>`'s shaders builds |
| `sim-27-digests` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeHighlightParityTests --result-name r03g2306-sim-27-digests` | prints the SHA-256 of the nine recorded shader texts before any shader edit |
| `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export builds |
| `sim-27-base` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeHighlightParityTests --result-name r03g2306-sim-27-base` | SC-007: nine texts, five stills byte-equal, parity, vectors |
| `sim-27-lit` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeStillTests AuroraGeodeExperienceTests/AuroraGeodeLitStillTests AuroraGeodeExperienceTests/AuroraGeodeLitReadableTests AuroraGeodeExperienceTests/AuroraGeodeLookParityTests AuroraGeodeExperienceTests/AuroraGeodeLitSafetyTests --result-name r03g2306-sim-27-lit` | the 21 tests of R03-G23-04 and -05 still pass: 3 + 4 + 1 + 5 + 8 |
| `sim-27-pacing` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodePacingFlashTests --result-name r03g2306-sim-27-pacing` | SC-006: at most 2 flashes |
| `sim-27-look` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLookPictureTests --result-name r03g2306-sim-27-look` | with the look switch: the six pictures of ag-088 for the blind look |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests/AuroraGeodeInteractionTests AuroraGeodeExperienceTests/AuroraGeodeInputTests --result-name r03g2306-sim-27` | SC-001, SC-003, SC-004, SC-005, SC-008 |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/aurora-geode/stills-input/ios27 --b <export>/docs/apps/aurora-geode/stills-input/ios27 --ids ag-001-aim ag-001-move ag-001-preview ag-041-aim ag-041-move ag-041-preview ag-081-aim ag-081-move ag-081-preview --limit 0` | the committed PNGs are the captured ones |
| `lit-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/aurora-geode/stills docs/apps/aurora-geode/stills-lit` | recorded stills untouched |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2306-ag-api.txt --update` | growth equals the contract; 0 public declarations without `///` |
| `documented-api-ag-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode/Scene` | every shared name the game uses is in the VisualCore documents |
| `documented-api-ag-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode/Experience` | the same |
| `ci-mirror-h` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode\|SnowflakeFoundry'` | time of group h, alone; the filter is read from `ci.yml` before the row runs (`AuroraGeode` alone until R03-G24-04 has moved Snowflake Foundry in) |
| `docs` | `python3 scripts/validate_docs.py` | links and tables |
| `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | scripts, alone |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | scripts, alone |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | scripts, alone |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state, or the stated deferral |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- **A filter that matches no test ends with exit 0.** A test row passes only when its log shows more than 0 tests, and
  that count is copied into the evidence. Every suite type is named like its file.
- `sim-27-look` runs with `TEST_RUNNER_VC_WRITE_LOOK=<scratch>/look`, `sim-27` with
  `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/aurora-geode/stills-input/ios27`, no other row with either. Before
  each of the two the named folder is removed: an export of a commit that already holds the stills would else be
  compared with its own copy, and `stills-copy-equal` could not fail. Without the switch the look suite draws and checks
  but writes nothing.
- If `sim-27-base` or `sim-27-pacing` fails, no later simulator row is run.
- The three new game suites and the picking suite stay at 60 s of CPU time together (`user` plus `sys` of
  `cpu-new-suites`, alone on the machine, already built). The elapsed time says little, because other gates load the
  machine. No test asserts a time.

## CI groups

| Group h | Seconds |
|---|---|
| Aurora Geode at R03-G23-05 | about 170 [L] |
| Snowflake Foundry, core and scene suites of R03-G24-04 | 51 and 90 … 110 (its plan's estimate) |
| this gate | 20 … 40 (estimate) |
| together | **331 … 371** |

- That is 61 s or more below 432 s. `ci-mirror-h` runs alone on the final tree, with the filter `ci.yml` has then.
- The room is not enough for the look and the input of Snowflake Foundry as well, if each adds 30 s or more. The gate
  that measures above 432 s moves Snowflake Foundry to the next free letter; Aurora Geode stays.

## Order of work

| Step | Work | Needs |
|---|---|---|
| 1 | `baseline`, `api-before`, `documented-decls-before`, model rows; manifest; the iOS caller of `allowsSteps` compiled; `sim-build-27-digests`, `sim-27-digests` before any shader edit; all drafts | — |
| 2 | **the VisualCore window**: both lifts, tests, API, references, push | no other window open |
| 3 | the host layer in one install (picking, map, controller, picture, highlight twin), because the files name each other's types; `picking-host`, `look-*`, `scene-pin-lines` | 1, 2 |
| 4 | `pacing-host`; transcripts, `interaction-host-*`; `host-scene-all`, `cpu-new-suites` | 3 |
| 5 | the iOS layer in one install (shaders, `setHighlight`, `show`, cameras, input view, rows, simulator tests); scans, `release-build` | 4 |
| 6 | one export, `sim-build-27`; then `sim-27-base`, `sim-27-lit`, `sim-27-pacing` | 5 |
| 7 | `sim-27-look` and the blind look, then `sim-27`, stills | 6 |
| 8 | CI mirror, docs, script tests, `ci-read`, converge, `catalog`, record | all |

## Implementation split

Four agents, SOURCES, TESTS, LOOK and VIEW, as in the file table, one writer per file. They share only the types of
[contracts/interaction.md](contracts/interaction.md); `AuroraGeodeControl` stands in SOURCES' file and is written first.
Files of the window are drafted before it opens, the others beside it. Agents do not commit, push or build; the lead
installs, builds and retests every result.

## Risks handed on

| Risk | To |
|---|---|
| the halo may be hidden from some camera positions, and light alone may not be enough | R03-G23-07: an own shape |
| one pacer across levels, 60 frame indices a second at 120 Hz, new drawing on the pacer's cut, the caller's loop of the contract | R03-G23-10 |
| the bound of 2 flashes has no spare swing; the exact search leaves out the beat, tiers below the first, other window shapes and a moved camera (samples only, research D2) | R03-G23-10: the six cases on the full screen, in every tier, with an orbited and a near camera; device campaign |
| a step that starts at the level camera and is finished near it: at most 3 flashes (arithmetic), 5 swings in samples [M]; pinching in during every step could repeat it | R03-G23-10; device campaign |
| a finger on a locked rod turns a free light whose rod is within 22 points (FR-002) | R03-G23-10: look on a full screen |
| a switch of the quality tier, and Reduce Motion switched on during a step, are changes outside the pacer: at most one swing more each, so at most 3 flashes | R03-G23-10 |
| Increase Contrast changes only the gain, at gain 1 nothing; it goes through the pacer. A look of its own would not | R03-G23-07 |
| which of two overlapping frames VoiceOver names when a finger explores | device campaign |
| a light tapped during a step is up to one place from where it is drawn | R03-G23-10: look on a full screen |
| latency and feel | device campaign |

## Amendments of the spec

P1 … P12 are listed in [spec.md](spec.md) §Amended at plan. What a player notices: **P1**, changes start 36 frames after
a step and 16 after a cut instead of 30 and 12, and **P3**, a restart cuts instead of moving all lights.

## Complexity Tracking

| Item | Why needed | Simpler way rejected |
|---|---|---|
| a VisualCore window | the view starts at other angles; two games blend and cut | limits built in the game copy the portrait rule; a second private pacer copies the first |
| two gaps | a step can swing a region twice, a cut once | one gap of 36 would make every selection wait 0.6 s |
| two more programs | nine recorded texts stay byte-identical | a uniform in all programs changes every recorded text |

No principle is violated.

## Corrected at analyze, 2026-12-27

"Independent script": the picking rule and the projection written anew, compared with a compiled draft of the contract
at 36,530 points per view, five levels, two windows, two pitches. All figures of it are [M].

| Id | Where | Fault | Correction |
|---|---|---|---|
| A1 | T-011; row `framing-host` | "at least the 49 older tests": the filter selects 43 (6 + 7 + 4 + 8 + 14 + 4). The row could never be ticked | 43 |
| A2 | contract `BlendPacer`; §Numeric stability; T-009, T-010 | overflow was settled for the gap only. The plan's scratch body stopped with a trap when a running blend met the highest index | a running blend is over then; both differences by the overflow rule; the test names the case |
| A3 | FR-008, §What the flash model says; §Pre-mortem, §Risks | a step that is finished while the player zooms in was not counted. Bound by arithmetic 7 swings, 3 flashes: above the asserted 2, not above the safety bound 3. 264 samples reached 5 swings [M] | said and handed on; rule unchanged |
| A4 | FR-002; T-016; §Risks | "free rods first" also holds when the finger lies on the locked rod. ag-081 at its start, upright: in 189 of 441 points where a locked rod is nearest a free light answers, in 24 of them the finger is within 2 points of the locked rod | said, tested at ag-081; rule unchanged, open for the lead |
| A5 | FR-002, §What a touch means; contract §Picking; T-016, T-017 | the rod's distance was not defined for a ray hit, and "nearest" stood beside "by depth". No point of the 8 × 8 lattice can tell the difference (0 of 384), and an exact tie does not occur on real geometry | always the projected centre line; among rods hit the front one (at most 22 points differ); the tie is tested with parts made by hand |
| A6 | §Order of work | steps 3 to 5 could not compile or run in that order | host layer, iOS layer, one export |
| A7 | rows `flash-bound-*`, `frames-model`, `arrows-model`; T-003 | the scripts always ended with exit 0 | exit 1 above 5 swings, for a bad frame, above 40 degrees; each was made to fail once |
| A8 | row `sim-27-lit`; T-049 | left out `AuroraGeodeLitReadableTests` | added, 21 tests |
| A9 | §Run-checks; T-013 | nothing proved that the clone holds the tree | row `clone-equal-vc` |
| A10 | contract §AuroraGeodeExperience; §Context lifecycle; T-030, T-040 | not said that `setHighlight` must hand the parts over; the text on `LitPartDrawing` was older than R04-F05 | said; spares named |
| A11 | §Edge Cases; §Numeric stability; T-038 | a window turned after an orbit leaves the camera nearer than the new level camera: only cuts, though nobody zoomed | said and tested; "Reset view" brings steps back |
| A12 | SC-007; quickstart step 5 | neutral names do not hide an order that stands in a committed test | ordered by the SHA-256 of the files' bytes |
| A13 | contract §Picking, §AuroraGeodeExperience | the forwarding methods of `SceneInteractionDriving` stood only in a comment; `AuroraGeodePickables` has no public `init`, so tests need `@testable` | said |
| A14 | file table, §Implementation split | ten agents | four, same files |
| A15 | spec §Canonical overrides, §Proposed files, SC-002; CHK039; quickstart | `DrawnStatePacer` and the shared highlight listed as reused; a field `access` that does not exist; one camera or two; "about 20" declarations; bound example over 50 levels | corrected; two cameras, 2 × 192; about 14; 100 levels |
| A16 | contract, type check; T-002 | `allowsSteps` was said to be never compiled | its Scene part ran at analyze with its real body and a caller; the iOS caller stays with T-002 |
