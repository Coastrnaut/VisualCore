# Implementation Plan: R03-G20-06 — Time-Lock Labyrinth: Touch and spatial interaction

**Gate**: R03-G20-06 | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Status**: installed; corrected at
checklist, 2026-12-27

**Input**: the spec with its clarifications O1 … O5, the archived plan prompt, the shared contracts of R03-G17-06,
R03-G18-06 and R03-G19-06, and the sources read on 2026-12-27. [M] marks a figure of a Python model (a prediction), [L]
one from a run-check log of an earlier gate; "arithmetic" is said where it is one. Nothing of this gate was built or
tested.

## Summary

- **Edit on a strip, look in the picture.** A tap selects and reads. A drag from an echo or the cursor rail scrubs
  time, up is later. The toggle comes only from a 44-point slot button, a key or an assistive action.
- **No shared change.** `TickScrubSession` and `PuzzleTimeStrip`, which the first draft wanted to lift here, came with
  R03-G19-06 (commit `7ba6db2d7`, API 6,686 declarations). So this gate needs no VisualCore window, no API baseline
  update and no reference regression.
- **The selected gate must be found at once**: its floor tile is lit too, at twice the gain, because frame and dial
  alone are not enough on tl-081 at 256 pixels [M, D5].
- **The quarter turn sits in the controller**: 1 small value, `ScrubTurn`, set only by a touch-down on an echo or the
  rail. Orbit touches never see it [research D1].
- **The step length is part of the flash rule.** `TickPacer` accepts 16 frames; this game reaches it only through
  `LabyrinthPicturePacer`, whose content carries a length that cannot be made shorter than the level's own [D2].
- **`highlightGain` is 0.16, not the spec's 0.5**: at 0.5 the open slots stand at the cap and Increase Contrast adds
  nothing [M, D5].
- **The picture rests 16 frames, not 6 and 10**: tl-071 at its start shows 4 flashes at the spec's
  rests, and also at its fallback of 12 [M, D3].
- **All shared pieces are in the sources** (commits `ba0c2c24f`, `23e16e274`, `7ba6db2d7`).

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00; Python 3 for the model.
- **Package**: `Packages/ExperiencesRound03` only. **Targets edited**: TimeLockLabyrinthScene,
  TimeLockLabyrinthExperience and their two test targets. No new target, scheme, bundle identifier or XcodeGen link.
- **Manifest**: `TimeLockLabyrinthExperience` and its tests gain `VisualCoreUI` (iOS only); the scene tests gain
  `resources: [.copy("Fixtures")]`; the scene tests already have `VisualCoreTestSupport`.
- **Testing**: Swift Testing on macOS and the iOS 27.2 simulator. iOS 26.5 at X-R03-G20. No device.
- **Performance**: at most one pick per touch-down; no work queue. Latency is a device item for later.
- **Limits**: 6 gates, 8 slots, horizon 120, 75 pickables under the rules, under 1 MB of new state (arithmetic).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: three variants of existing programs on the shared lit drawing; no second renderer |
| II App-neutral public API | pass: no shared API changes |
| II-a Preserve the reference | pass: nothing the reference uses is edited; `shared-untouched` proves it |
| III GPU lifecycle and threads | pass: camera, highlight and pacer make no GL call; variants live and die with the drawing |
| IV Host-testable, test-first | pass: turn, pacing, picking, controller, map and twin are pure |
| V Implementation before devices | pass: nothing runs on a device; `guard-device` untouched |
| VI Evidence over assertion | pass: every criterion has a row in §Run-checks; model figures are marked as predictions |
| VII Native, accessible UI | pass: SwiftUI buttons of 44 points; keys and VoiceOver reach every action; words beside colour |
| VIII Public Apple APIs, privacy | pass: public UIKit and SwiftUI only; no input is stored or sent |
| IX Bounded untrusted input | pass: settings and step lengths refused with `r3-g20.input`; ticks, slots and pick ids bounded by the level |
| X Licensing and provenance | pass: own code and shader text only |
| XI One app | pass: existing targets; no new app target or bundle identifier |
| XII One purchase, no ads | pass: entitlement untouched |
| XIII Code-driven visuals | pass: the highlight is computed; no asset |

## Copy check

Searches of 2026-12-27 over the Swift and GLSL sources (`git grep -n -E '<pattern>' -- Packages`).

| Piece | Pattern | Found | Decision |
|---|---|---|---|
| tick pacer, drawn-state pacer | `TickPacer\|DrawnStatePacer` | VisualCoreParameters | reuse |
| scrub clamp, slot strip | `TickScrub\|PuzzleSlotStrip` | VisualCoreScenes, VisualCoreUI | reuse |
| wanted tick, end by a command | `struct TickScrubSession` | VisualCoreScenes | reuse |
| name, Earlier, Later | `struct PuzzleTimeStrip` | VisualCoreUI | reuse |
| settings with check | `struct TwistInputSettings` | VisualCoreScenes | reuse (L3) |
| dial pieces by code | `func coded\(_ mesh` | `Pickable+Slices.swift` | reuse (L4) |
| a command ends a touch | `func endForCommand` | `TwistControlSession.swift` | reuse (L5) |
| solved end text | `SceneAnnouncements` | `finished` in `SteppedControls.swift` | reuse |
| nearest tick of a height | `func echoTick` | `LabyrinthPartCodes.swift`, over the shared `GhostTrail.tick` | reuse |
| far-to-near order | `func farToNear` | `SphereFraming+DrawOrder.swift`; this game calls it already | reuse; no lift (D6) |
| turned touch | `quarter\|ScrubTurn` | no touch is turned anywhere | new, in the game: no second caller (D1) |
| gesture flow | `protocol TwistTouchHandling` | VisualCoreScenes | reuse |
| pick cache, picker | `struct ScenePickCache\|enum ScenePicker` | VisualCoreScenes | reuse |
| selection cycle, history keys | `SceneSelectionCycle\|SceneHistoryCommandMap` | VisualCoreScenes | reuse |
| highlight | `HighlightUniforms\|SelectionHighlight\|vc_highlightCoveredRange` | shared | reuse |
| step blend, flash counter | `TickBlend\|FlashCounter` | shared | reuse |
| input view, panel button | `class SceneInteractionView\|struct PuzzlePanelButton` | VisualCoreUI | reuse |

## Project Structure

```text
specs/r03-g20-06-touch-and-spatial-interaction/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/interaction.md
└── checklists/, tasks.md (later steps)
```

### Files, each with one writer

TL = `Packages/ExperiencesRound03/TimeLockLabyrinth`.

| File | Kind | Writer | Content |
|---|---|---|---|
| `TL/Scene/TimeLockLabyrinthPicking.swift` | new | A | pickables, elements, pick, target |
| `TL/SceneTests/TimeLockLabyrinthPickingTests.swift` | new | A | 192 lattice points against an own ray test, half steps, ids |
| `TL/Scene/TimeLockLabyrinthInteraction.swift` | new | B | controller, `ScrubTurn`, input state and output |
| `TL/Scene/TimeLockLabyrinthPacing.swift` | new | C | `LabyrinthStepLength`, content, `LabyrinthPicturePacer` |
| `TL/SceneTests/TimeLockLabyrinthPacingTests.swift` | new | C | the game's content through the pacer, the refused lengths |
| `TL/Scene/TimeLockLabyrinthInputMap.swift` | new | D | settings, keys, elements, strip content, texts |
| `TL/SceneTests/TimeLockLabyrinthInteractionTests.swift` | new | E | transcripts, turn, refusals, readings, limits |
| `TL/SceneTests/Fixtures/interaction-transcripts.json` | new | E | fixture |
| `TL/Scene/LabyrinthShading.swift` | edit | F | highlight in the CPU twin |
| `TL/SceneTests/TimeLockLabyrinthHighlightTwinTests.swift` | new | F | twin against its own oracle, gains |
| `TL/Experience/TimeLockLabyrinthShaders.swift` | edit | G | variants 10, 11 and 12 |
| `TL/Experience/TimeLockLabyrinthLitDrawing.swift` | edit | G | camera, pane order, highlight, `show`, drawn state |
| `TL/Experience/TimeLockLabyrinthGeometryDrawing.swift` | edit | G | camera of the fallback |
| `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift` | edit, one line | G | the unknown class is 13, no longer 10 |
| `TL/Experience/TimeLockLabyrinthInputView.swift` | new | H | adapter |
| `TL/Experience/TimeLockLabyrinthSlotStrip.swift` | new | H | wrapper with name, Earlier, Later |
| `TL/ExperienceTests/TimeLockLabyrinthInputTests.swift` | new | H | view, transcripts on the simulator, sizes of strip and tick buttons, stills |
| `TL/ExperienceTests/TimeLockLabyrinthHighlightParityTests.swift` | new | I | base stills, parity, uniform counts, pane order, fallback camera |
| `TL/ExperienceTests/TimeLockLabyrinthPacingFlashTests.swift` | new | I | the flash cases |
| `Packages/ExperiencesRound03/Package.swift` | edit | lead | links, fixtures |
| `docs/apps/time-lock-labyrinth/stills-input/ios27/` | new | lead | nine stills, `SHA256SUMS` |
| `docs/automatedtesting.md`, `README.md` | edit | lead | times, state |
| `.github/workflows/ci.yml` | edit only at the 459 s line | lead | the next free group |

Differences from the spec's list: pacing has its own source and test file and the flash cases their own suite, so that
each has one writer; one line of a recorded test changes, because it uses class 10 as "unknown".

## Architecture and data flow

```text
touch, pinch ─▶ SceneInteractionView ─▶ TimeLockLabyrinthInteraction ─▶ actions ─▶ TimeLockLabyrinthPlay
                                         │ pick ─▶ echo or rail? ─▶ ScrubTurn          │ patterns
keys, VoiceOver ─────────┘  ▲  perform   │ shared twist flow, orbit                    │
slot strip, Earlier, Later ─┘            │ selection, wantedTick, camera               │
                                         ▼                                             ▼
                      TickState(level, patterns, selection, gain, step length | tick)
                                         ▼
             LabyrinthPicturePacer ─▶ TickPacer (holds DrawnStatePacer) ─▶ hold | cut | step
                                         ▼
             TimeLockLabyrinthLitDrawing.show, .camera ─▶ ANGLE ─▶ Metal
                                         │ drawnScene, drawnPresent
                                         └─▶ next touch-down picks on what is seen
```

Strip and words follow the wanted state at once; only the picture is paced. The camera is not paced.

### Package dependencies

```text
VisualCoreScenes, VisualCoreParameters ◀─ TimeLockLabyrinthScene ◀─ TimeLockLabyrinthExperience
TimeLockLabyrinthCore ◀──────────────────┘                              │
VisualCoreRendering, VisualCoreEffects ◀────────────────────────────────┤ iOS only
VisualCoreUI (SceneInteractionView, PuzzleSlotStrip) ◀──────────────────┘ iOS only, the one new arrow
```

XcodeGen: no change. Neither `project.yml` nor the app names this game before R03-G20-10.

### Context lifecycle, CPU and renderer isolation

- Controller, map, picking and pacing are values without GL and run on the host. Only the drawing touches GL, on the
  main actor, as today.
- `releaseGPU` and a tier change keep camera, highlight and shown state, because they live on the CPU side. The variant
  programs are built with the others and released with them.
- A selection moves three parts (one frame, one dial, the route) to another program class. The shared drawing then
  builds those three renderers again and retires the old ones; no mesh is coded again. A changed gain writes a uniform
  only.
- A lost context rebuilds from CPU state; the pacer needs no reset.

### Decisions

| Id | Decision | Reason | Research |
|---|---|---|---|
| A1 | turn the touches of a scrub in the controller, about the touch-down, for every pointer | no shared change; the drag threshold and a pinch are unchanged | D1 |
| A2 | the step length travels in the pacer's content and has a floor per level | a 16-frame step breaks the flash rule here | D2 |
| A3 | `turnRest` 16, `cutGap` 16 | the smallest pair searched that leaves two changes of margin on edited schedules too | D3 |
| A4 | the highlight gain is part of the paced content | a selection changes pixels as an edit does | D3 |
| A5 | `highlightGain` 0.16, `contrastGain` 0.8, `dialShare` 0.6, `tileShare` 2 | rise, room to the cap, and a gate that is found at once | D5 |
| A6 | the open lintel's light is neither raised nor capped | the raised cap 0.40 lies below it | D5 |
| A7 | variant programs | base texts and stills stay byte-identical | D7 |
| A8 | one pickable per body for the echoes, tick from the hit's height | 2.8 MB and 3.7 million vertices per miss otherwise, under the rules | D8 |
| A9 | `ended: false` always | the scrub works after the end | D9 |
| A10 | a command ends the touch, then runs | a later release must not move the tick or the selection | D9 |
| A11 | panes ordered by `SphereFraming.farToNear` for the drawn camera; handed over again only when the order changed | no second order rule | D6 |
| A12 | a new level is a new drawing, made on the frame of the pacer's cut; until then the new play's state is wanted | the drawing holds one level | D10 |
| A13 | at highlight strength 0 the base expression runs in a branch, without the raised cap | the cap would put out the lit exit ring | D5 |
| A14 | the flat fallback is asked like Reduce Motion | it draws the lower tick during a step | D13 |
| A15 | the gain counts as 0 with nothing selected | Increase Contrast would cause a cut that shows nothing | D13 |

## Numeric stability

- The turn of a point costs at most three additions; the travel differs from the exact one by at most 2.3e-13 points
  [M]. The count of steps rounds to the nearest, so a full tick is 24 ± 12 points away from any rounding error; only a
  touch at exactly half a tick can fall on either side.
- The wanted tick saturates (`TickScrub`). Next slot: t mod L for t < H; the slot that led to t: (t − 1) mod L, t > 0.
- The tick of an echo hit is clamped to 0 … H; a value that is not finite gives no control, never a trap.
- Pane order: equal distances fall back to the gate index, in the shared function.
- Digests of meshes and scenes are compared in debug builds only: the optimiser changes last bits of sine and cosine.

## Fail-closed paths

| Failure | What happens |
|---|---|
| setting out of range or not finite | `TwistInputError.setting`, reason code `r3-g20.input`, no object |
| step length of 1 … floor − 1 | the same error, name "stepLength"; never lengthened silently |
| snapshot or play of another level | selection cleared, a scrub back to its start, every part only blocks |
| codes of a part failed | a dial is picked as its gate without a slot; the part is not highlighted; strip and words still give the selection |
| locked gate, strip or key, play open | no action, cue and text |
| locked gate after the end | the toggle is sent, the rules refuse it as `levelEnded` |
| rules refuse | cue and text, nothing changes, no retry |
| drawing refuses the request | picture kept, `sceneReason`; not repeated; the pacer counts it |
| a variant program fails to compile | `fallbackReason`, flat scene with the same camera, as for every other program; from then on every change is a cut |
| pacer rest or gap below the shared floor (6, 10) | `TickPacer.init?` gives nil; `standard` cannot fail |
| frame index goes backwards | the wanted state is not drawn at once; a running step shows its end; the next change waits 16 frames |
| Reduce Motion switched on during a step | the step's end is drawn at once; the pacer counts from the planned end |
| command during a touch | the touch ends without effect, then the command runs |
| location not finite | the event is dropped; the turn keeps its pivot until all pointers are up |
| a cut to another level reaches a drawing | nothing changes; a step names no level, so the caller never passes one; the caller makes a new drawing (R03-G20-10) |
| the new level's drawing throws | the old drawing stays, the caller reports it |

## Pre-mortem: Temporal puzzles visual complexity

| # | What went wrong | Early test |
|---|---|---|
| 1 | a fourth flash on the simulator, on a schedule the model did not draw | the flash cases run as soon as the drawing has `show`, before the stills; first answer after a turn of several steps 4 frames more per step, after a cut 20 and 20 frames, never the bound |
| 2 | someone calls the pacer with 16 frames | `LabyrinthStepLength` refuses 16 for tl-071 in the first pacing test; `one-pacer-door` finds a second call |
| 3 | the turn leaks into an orbit, or a second finger jumps | the turn tests come first: 100 orbit touches byte-equal with and without `ScrubTurn`; second finger after a scrub |
| 4 | the variants change an unselected frame | `sim-27-base`, the byte comparison of the five stills, right after the shader edit |
| 5 | an open door gets darker when it is selected | twin test: lintel light at gain 0 and 0.8 differ by nothing |
| 6 | Increase Contrast shows nothing new | the twin computes every part at 0, 0.16 and 0.8 before any GL run |
| 7 | the player toggles the wrong slot: "next" and "entered through" are confused | counterexample 2 (tl-001, tick 5) as the first reading test |
| 8 | picks are wrong behind doors, during a step or on an echo beside another | US3 scenarios 1 and 2 before the lattice; echoes of neighbouring ticks |
| 9 | a finger that rests on the echoes undoes a key or strip press when it is lifted | the command-during-drag transcript, before the input view |
| 10 | the selected gate is not found on the still of tl-081 | fewer than 60 pixels up by 0.05 there fail `sim-27-base`; the still is looked at too; then `tileShare` 3 |
| 11 | an output shows the selection of before the command | the first test of each command compares output and controller |
| 12 | the exit light goes out when a gate is selected | twin test: ring and every other tile with and without a selection are equal, on an escaped level with the traveler on the exit |

## Simulator route

iOS 27.2, one pass. Audits stay off (`VC_RUN_AUDITS` unset).

| Step | Work |
|---|---|
| 1 | commit; `git archive HEAD` into `<export>` outside the Documents folder; clone the ANGLE frameworks |
| 2 | `sim-build-27` |
| 3 | `sim-27-base` first: the unselected picture did not move, byte for byte; then `sim-27-lit` |
| 4 | `sim-27-pacing`, then `sim-27` with stills written |
| 5 | look at the selection on the most crowded level (tl-098) and on the one with the fewest lit pixels (tl-082 gate 1), at 256 × 256 and at 390 × 844, and at the nine stills; only then copy, `SHA256SUMS`, `stills-copy-equal` |

Device automation is prepared by X-R03-G20 and stays disabled behind `guard-device`.

## Run-checks

Each is `python3 scripts/migration_ledger.py run-check --gate R03-G20-06 --name <name> -- <argv>` with `--timeout 540`,
or 900 for the script tests. Reruns take `-r2`, `-r3`. `<base>` is the commit before this gate's first change. Quotes
only keep a shell from reading a pattern; `\|` in the table is a plain `|`. `<scene pin lines>` and `<look pin lines>`
are line numbers read at the start (today 52 to 56 and 73 to 75). `.build/r03g2006-model/` holds the model's frames; git
ignores it, so its argvs need no private path. The row helper fills `<export>` and `<base>` from the environment names
`EXPORT` and `BASE` (corrected at analyze, 2026-12-27).

| Name | Argv | Proves |
|---|---|---|
| `baseline` | `git diff --exit-code --stat 022f47700 -- Packages/ExperiencesRound03/TimeLockLabyrinth docs/apps/time-lock-labyrinth` | the game's sources did not move since the plan's commit; run before the first change |
| `awaited-pieces` | `git grep -n -E -e "public struct (TickPacer\|TickScrub\|DrawnStatePacer\|PuzzleSlotStrip\|TickScrubSession\|PuzzleTimeStrip)[<: ]" -e "static let finished" -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources` | the pieces of R03-G18-06 and R03-G19-06 stand; seven lines are expected |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2006-tl-api-before.txt --update` | game count before |
| `still-check` | `python3 -I -B .autonomy/private/lead-scripts/g2006/still_check.py` | the model draws what the game draws: five recorded stills, at most 0.006 per channel; the first model row |
| `turn-model` | `python3 -I -B .autonomy/private/lead-scripts/g2006/quarter_turn.py` | mapping, rounding, pinch; prediction only |
| `gain-model` | `python3 -I -B .autonomy/private/lead-scripts/g2006/gain_model.py` | rise and room of every gain; prediction only |
| `find-model` | `python3 -I -B .autonomy/private/lead-scripts/g2006/find_model.py` | the lit parts, their pixels and rise on tl-001, 041 and 081; prediction only |
| `pane-model` | `python3 -I -B .autonomy/private/lead-scripts/g2006/pane_order.py` | order by centres is right; prediction only |
| `memory-model` | `python3 -I -B .autonomy/private/lead-scripts/g2006/memory_model.py` | the 1 MB bound; arithmetic |
| `mixed-model` | `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py series .build/r03g2006-model/frames 12` | mixed series stay at 3 flashes or below; prediction only; needs the frames of quickstart.md §Model |
| `mixed-orders` | `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py ordered .build/r03g2006-model/frames 0 100 1 12` | every order of six steps and edits; prediction only |
| `mixed-highlights` | `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py ordered .build/r03g2006-model/frames 0 100 2 12` | every order of six steps and selections; prediction only |
| `mixed-toggles` | `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py ordered .build/r03g2006-model/toggles 0 100 1 12` | the same on edited schedules of 25 levels; prediction only |
| `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | manifest and sources build |
| `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthHighlightTwinTests` | SC-007 on the CPU |
| `look-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthLookTests.swift 73 75` | look digest lines untouched |
| `scene-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift 52 56` | scene digest lines untouched |
| `picking-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPickingTests` | SC-002, US3 |
| `interaction-host-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthInteractionTests` | SC-001, SC-003 (reach), SC-004 (limits), SC-005, SC-008; first pin run |
| `interaction-host-2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthInteractionTests` | the same; its digest equals run 1 |
| `interaction-host-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthInteractionTests` | the same; asserts the pin |
| `pacing-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPacingTests` | SC-006 on the host |
| `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests` | the whole scene bundle |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target TimeLockLabyrinthScene` | release compiles |
| `one-pacer-door` | `git grep --no-index -c -E -e "TickPacer[<(]" -- Packages/ExperiencesRound03/TimeLockLabyrinth/Scene Packages/ExperiencesRound03/TimeLockLabyrinth/Experience` | exactly one file of the game names the pacer: `TimeLockLabyrinthPacing.swift` |
| `no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthShaders.swift` | no shared GLSL function redefined |
| `shared-untouched` | `git log --oneline <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering Packages/ExperiencesRound03/PendulumTimeglass docs/api` | every commit it prints names another gate: none of this gate, and none without a gate, edits shared code or the sibling |
| `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export builds |
| `sim-27-base` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthHighlightParityTests --result-name r03g2006-sim-27-base` | SC-007: five stills byte-equal to `SHA256SUMS`, parity; SC-004: pane order, lit against flat |
| `sim-27-lit` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitStillTests TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLookParityTests TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitSafetyTests TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2006-sim-27-lit` | the tests of R03-G20-04 and -05 still pass; caps and glow rules |
| `sim-27-pacing` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthPacingFlashTests --result-name r03g2006-sim-27-pacing` | SC-006: eight cases, at most 3 flashes, the expected list of cuts and steps |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthSceneTests/TimeLockLabyrinthInteractionTests TimeLockLabyrinthExperienceTests/TimeLockLabyrinthInputTests --result-name r03g2006-sim-27` | SC-001, SC-003 with the tick buttons, SC-005, SC-008 |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/time-lock-labyrinth/stills-input/ios27 --b <export>/docs/apps/time-lock-labyrinth/stills-input/ios27 --ids tl-001-selection tl-001-slot tl-001-scrub tl-041-selection tl-041-slot tl-041-scrub tl-081-selection tl-081-slot tl-081-scrub --limit 0` | the committed PNGs are the captured ones |
| `lit-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/time-lock-labyrinth/stills docs/apps/time-lock-labyrinth/stills-lit` | recorded stills untouched |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2006-tl-api.txt --update` | growth equals the contract |
| `documented-api-tl-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/TimeLockLabyrinth/Scene` | every shared name the game uses is in the VisualCore documents; `///` of the game itself is proven by `documented-decls` |
| `documented-api-tl-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/TimeLockLabyrinth/Experience` | the same |
| `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|TimeLockLabyrinth'` | time of the game's CI group, alone; filter as in `ci.yml` then |
| `docs` | `python3 scripts/validate_docs.py` | links and tables |
| `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | scripts, alone |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | scripts, alone |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | scripts, alone |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state, or the stated deferral |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- **A filter that matches no test ends with exit 0.** A test row passes only when its log shows more than 0 tests, and
  that count is copied into the evidence. Every suite type is named like its file.
- `shared-untouched`, `awaited-pieces` and `one-pacer-door` pass by what they print, so their output is read, not only
  the exit code.
- If `sim-27-base` fails, no later simulator row is run.
- The filter of `host-scene-all` is the bundle's name, so it runs every scene suite.
- New host tests stay at 30 s or below together; none asserts a wall-clock time.

## CI groups

| Group | Measured | Expected |
|---|---|---|
| e (Pendulum Timeglass, Time-Lock Labyrinth) | 323.2 s at R03-G20-05 [L]; 454.1 s on a loaded machine at R03-G19-05 [L] | R03-G19-06 plans 354 … 384 s for itself; this gate adds 30 … 60 s: 384 … 444 s idle (estimate) |

- The group **may cross 432 s** here. `ci-mirror-e` runs alone on the final tree; above 432 s it is measured once more
  on an idle machine and the value goes into `docs/automatedtesting.md`.
- Above 459 s the game whose gate is open moves to **the next free letter at the time**, read from `ci.yml`, before the
  push.
- The host tests are pushed before the simulator work. If `host-scene-all` took over 60 s longer than the 111 … 116 s of
  R03-G20-05 [L], `ci-mirror-e` runs before that push too.
- If R03-G19-06 has moved a game already, this gate measures the group that holds Time-Lock Labyrinth then.

## Order of work

| Step | Work | Needs |
|---|---|---|
| 1 | `baseline`, `documented-decls-before`; the model rows | — |
| 2 | highlight in the CPU twin, shader variants, camera, pane order; `look-*` | — |
| 3 | manifest; `awaited-pieces`; picking and its tests; input map | — |
| 4 | pacing file and tests, `show`; controller, transcripts, `interaction-host-*` | 3 |
| 5 | input view, strip wrapper, simulator tests written; scans, `release-build` | 2, 4 |
| 6 | export and the simulator rows, stills | 5 |
| 7 | CI mirror, docs, script tests, `ci-read`, converge, `catalog`, record | all |

No step waits for another gate: every piece is in the sources and `awaited-pieces` proves it. R03-G17-06, R03-G18-06
and R03-G19-06 were pending in the ledger on 2026-12-27; their commits are enough for the work here, as in the plan of
R03-G21-06. If one of them still changes an adopted piece, the rows that use it are repeated. This gate is recorded
after them (lead ruling, checklist, 2026-12-27).

## Implementation split

| Agent | Files |
|---|---|
| A | picking and its tests |
| B | controller |
| C | pacing and its tests |
| D | input map |
| E | host transcripts, fixture |
| F | CPU twin and its tests |
| G | shaders and both drawings, one line of the look parity test |
| H | input view, strip wrapper, their simulator tests |
| I | parity and flash tests |

Nine agents, one writer per file. Agents do not commit, push or run heavy builds; the lead retests every result.

## Risks handed to later gates

- **R03-G20-07**: the cues are drawn; marks that cannot be read at 256 pixels.
- **R03-G20-08**: `qualityTiers` equal to the four rows of the look table, with its test, at the latest R03-G20-10.
- **R03-G20-10**: the frame loop. The frame index advances at most 60 times a second, also on 120 Hz displays. **One**
  `LabyrinthPicturePacer` over level changes, asked with `reduceMotion` true also while the drawing is flat. The drawing
  of a new level is made on the frame of the pacer's cut, and level, scene, present and play go to the input view in
  that frame. A played run uses the same pacer.
- **X-R03-G20**: iOS 26.5, still comparison. **Devices**: latency, feel, VoiceOver, audits.

## Complexity Tracking

| Item | Why it is needed | Simpler way rejected |
|---|---|---|
| `ScrubTurn` | later is up, the flow counts +x | a direction in the shared flow: a VisualCore change for one caller |
| `LabyrinthPicturePacer` over `TickPacer` | a floor for the step length that no caller can forget | a check at each call; a floor in the shared pacer, which the sibling does not need |
| three program variants | bit-identity without a selection | one uniform more in the recorded programs |

## Differences from the spec

For the lead to write back; each is a correction found while planning. S11 changes the numbers of O2 by O2's own rule
(more than 3 flashes: the rests grow); O1, O3, O4 and O5 stand as they are.

| # | Spec | Plan | Reason |
|---|---|---|---|
| S1 | `highlightGain` 0.5 | 0.16, and SC-007 bounds the rise only for parts of 8 visible pixels or more | SC-007 asks for more under Increase Contrast; at 0.5 the chosen open slot is at the cap [M]; a mean over few pixels proves nothing |
| S2 | FR-008 "its door frame and its dial" | the floor tile is lit too; the light of an open lintel and the pane stay | the gate is not found on tl-081 without it [M]; the raised cap lies below that light |
| S3 | FR-004: a press on a locked gate sends nothing | only while the play is open; after the end the toggle is sent and refused as `levelEnded` | the rules check the end first |
| S4 | edge case "a tap that is still waiting for its double tap" | no such state: a tap acts at its lift | shared recognizers |
| S5 | edge case "a press that never moves is a tap" | only when lifted within 0.3 s; a longer press does nothing | the same |
| S6 | FR-005, silent about a release at 0 steps | the scrub ends, the tick stays, nothing is announced | the flow sends no commit then |
| S7 | "View resize … the orbit is reframed" | at the next touch-down | `handleTwistTouch` |
| S8 | SC-005 "a second finger being Escape or a returned tick" | a returned tick only; an orbit has "Reset view" as its key | Escape clears the selection |
| S9 | FR-002 and 157 / 549 pickables | one echo field per body: 41 / 75 pickables, the tick from the height | memory and work (D8) |
| S10 | exit gates, FR-012: what to do when VisualCore changes | nothing changes: all shared pieces came with earlier gates | R03-G19-06, second lift |
| S11 | O2, settings table, FR-006: `turnRest` 6, `cutGap` 10 | 16 and 16 | O2 lets the rests grow when a sequence passes 3 flashes; tl-071 does at 6 and 10, and at 12 [M] |
| S12 | SC-006: six flash cases, all on stored schedules | eight, two of them with an edit, one with a highlight | an edit and a selection are cuts between the steps |

## Rulings of the lead (2026-12-27)

| Id | Ruling | Where |
|---|---|---|
| Q1 | `highlightGain` 0.16, `dialShare` 0.6. The rise of 0.05 binds only parts with at least 8 visible pixels at the size of the stills; smaller parts just have to rise | A5, D5, SC-007 |
| Q2 | the seventh flash case is in: tl-079 target from tick 11, slot 1 of gate 1 toggled, one step on, one back, one on, two back. Its place is kept; at analyze the case became tl-043 start from tick 5, because the first came from a mirrored picture (A1, A2) | D3, SC-006 |
| Q3 | the game whose gate is open leaves the CI group above 459 s | §CI groups |
| Q4 | `turnRest` 16 and `cutGap` 16; the sibling's edited schedules are searched by the lead | A3, D3 |
| Q5 | the two lifts are done inside R03-G19-06; this gate has no shared change, no window, no API update, no reference regression, and edits nothing of Pendulum Timeglass | §Summary |

Lessons of the sibling that the lead ordered to build in:

| Lesson | Here |
|---|---|
| an output that carries the selection is made after the selection changed | contract, "Order inside a function"; pre-mortem 11 |
| the selected thing is found at once on stills with several pieces | not with frame and dial; the floor tile is lit too (D5); pre-mortem 10 |
| a badge can hide behind its own piece | no test asks that a tile, hub or slot is visible; SC-007 counts visible pixels first |
| an accessibility action with an unknown id changes nothing, not even a running touch | contract, accessibility actions; one test case |

**Changed by the checklist step (proposed, 2026-12-27):** Q1's bound of 0.05 moves from each part of 8 pixels to the
whole selection; Q2's seven flash cases become eight; "found at once" gets a number. Reasons: research D5 and D13.

**Accepted afterwards (2026-12-27):** the floor tile with `tileShare` 2 and its program class 12, which follow from the
second lesson. The real stills decide: if a selected gate is not found on them, `tileShare` becomes 3.

## Corrections found at tasks (2026-12-27)

| Id | Where | Fault | Correction |
|---|---|---|---|
| K1 | contract §Shader surface; plan §Fail-closed | a dial or door without codes was to be lit whole; the uncoded door is one piece, its pane and lintel light would light up too | never highlighted; its base class stays |
| K2 | contract §Shader surface | lookup and names of classes 10 … 12 not stated; the table is keyed by the ten base kinds | 0 … 12, text by the base kind, any other class the `#error` program |
| K3 | SC-007; contract §Shader surface | the cap, the bound of 0.55 and the parity do not say that they are read without the glow, whose knee adds up to 0.014 [M] | said so; the stills keep the glow |
| K4 | SC-007 | the five sums come from iOS 27; the same class runs on iOS 26.5 at X-R03-G20 | sums on iOS 27 only; every version compares before and after a cleared highlight |
| K5 | SC-006 | "the frames on which the picture changed" cannot be compared, because the beat moves the picture on every frame | the cuts and steps the drawing took |
| K6 | contract §Rules; data-model §Fixture | "Reset view" is the orbit's assistive partner, but it had no id, so the rule for unknown ids refused it; the fixture had no assistive step | id −1; `["gate-0", "increment"]`, `["view", "reset"]` |
| K7 | research D5 | "more at 0.8" is not true on every face: a walked tile that faces the lamp stands at the cap already at 0.16 (−0.002 [M]) | asked on top faces and of the pixel means on the stills |
| K8 | plan §Simulator route; quickstart | nobody looks at a crowded level before the stills are committed | tl-098 and tl-093 gate 1, at 256 × 256 and 390 × 844 |
| K9 | plan §Run-checks | the orders with a selection, on which the eighth flash case rests, had no row | `mixed-highlights` |
| K10 | plan §Run-checks, §CI groups; data-model §Fixture | `documented-api-*` does not check `///`; the host tests are pushed before their CI group is measured; a committed starter with "RECORD" | what each row proves; an early mirror above 60 s more; a starter without `digest` |

## Corrections found at analyze (2026-12-27)

| Id | Where | Fault | Correction |
|---|---|---|---|
| A1 | the model; every place, size, picture and flash figure | the model drew row 0 at the far edge, the game draws it at the near one: a mirrored board | sign corrected in four scripts, figures computed again, `still_check.py` against five recorded stills |
| A2 | SC-006, D2, D3, D13, counterexample 3, T-035, T-039, fixtures | the flash cases were the worst of the mirrored picture; the worst real schedule, tl-071 at its start, was in none | eight new cases; the searches repeated |
| A3 | O2, D3 | "two changes below a fourth flash" is wrong: one on tl-071, and longer rests do not widen it | said so; after a turn of several steps the step grows first |
| A4 | SC-006, T-039 | three of the eight rows do not return to their start, so "repeated to the end" leaves 0 … H; when the next wish comes was not said | closed rounds and a wish rule |
| A5 | US3 scenario 2, `drawnTravelerIsPicked` | (155, 478) on tl-041 names nothing in the real scene | tl-026, frame 9 of 18, (236, 456), 5.6 points of margin |
| A6 | US3 scenario 1, `gateHidesTheSentinel` | (185, 475) on tl-026 gives the sentinel | tl-076, tick 1, (204, 505), 3.8 points of margin |
| A7 | SC-006, T-039 | the list of cuts and steps cannot be read from the drawing: selection cuts and first frames are invisible there | list from the pacer's answers; the drawing's state compared on each frame |
| A8 | T-020 `panesAreDrawnFarToNear` | expected orders without literals, and reversed in the model | 2, 1, 0 and 0, 1, 2 |
| A9 | SC-007, T-020, T-047 | predictions 313, 199, 84 and "fewest pixels on tl-093" from the mirrored picture | 635, 153, 111; tl-082 gate 1 |
| A10 | T-017 `lintelLightStays` | bit equality is false in 1,745 of 4,000 cases | within 1e-12 |
| A11 | §Run-checks | the row `interaction-host-1, -2, -3` cannot be read by the row helper | three rows |
| A12 | §Run-checks, quickstart | the model rows had a placeholder that needs a private path in the evidence | `.build/r03g2006-model/` |
| A13 | `one-pacer-door` | the pattern missed a call without a written type | `TickPacer[<(]` |
| A14 | `fallbackDrawsWithTheControllersCamera` | no way named to break a variant | `failAfterBuildsForTesting`, which exists |
| A15 | contract | `raisedCap` spelled without type and argument | `SelectionHighlight<LabyrinthSelection>.raisedCap(_:)` |
| A16 | data-model, T-007 | 41 pickables on one level; it is five (counted again at implementation); the 100 compiled starts cost 8 s for each sweep | five levels; compiled once for the suite |
| A17 | §Run-checks, T-003 | nothing tied the model to the drawn game | row `still-check`, the first one |

Older figures in the checklists and in F1 … F22 and K1 … K10 stand as the history of those steps.
