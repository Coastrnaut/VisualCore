# Implementation Plan: R03-G22-06 — Moire Observatory: Touch and spatial interaction

**Gate**: R03-G22-06 | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Status**: planned; corrected at checklist
(F1 … F14) and at tasks (K1 … K7)

**Input**: the clarified spec with its amendments P1 … P13, the archived plan prompt, the plans of R03-G19-06,
R03-G20-06 and R03-G21-06 with their corrections, and the sources of commit `c894fc568`. [M] marks a figure of a Python
model, a prediction; [L] a figure from an earlier gate's record; "arithmetic" a figure worked out by hand. The
signatures were compiled as stubs in a scratch copy; nothing of this gate was built or tested in the repository.

## Summary

- **Turn a dial with a finger, or press its value.** The picture follows the turn; lifting the finger sends one edit.
  Rows of 44-point buttons, keys and assistive actions send the same.
- **16 frames between any two changes, and one line of changes.** The flash model, repeated with selection and level
  changes, reaches 3 flashes at 10 frames by the selection alone. At 16 frames 60 frames hold 4 starts and the late
  swing of one earlier blend, so 2 flashes. The tests assert 2 (research D1).
- **No change in VisualCore by this gate.** The pacer is the shared `BlendPacer`, which R03-G23-06 brings in its window;
  this game gives it a picture and a rule (research D2, A2). No window, no API baseline, no reference regression here.
- **Picks what is seen.** Caps are picked with the radius they are drawn with, which on a phone is larger than built;
  during a blend the stars of both settings count (research D4).
- **The whole dial is lit**, each colour times 2 after its cap, in one more program. The ten recorded shader texts stay
  as they are.
- **Two faults of earlier gates are corrected where they stand**: a lit forbidden point reads "a stray star" (Core), and
  the flat fallback ignores the camera (this game's drawing).

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00; Python 3 for the models.
- **Package**: `Packages/ExperiencesRound03`. Targets edited: MoireObservatoryCore, -Scene, -Experience and their tests.
  No new target, scheme, bundle identifier or XcodeGen link.
- **Manifest**: `MoireObservatoryExperience` and its tests gain `VisualCoreUI` (package VisualCoreRendering, iOS only);
  the scene tests gain `resources: [.copy("Fixtures")]`.
- **Testing**: Swift Testing on macOS and the iOS 27.2 simulator. iOS 26.5 at X-R03-G22. No device: device tests are
  prepared as the same suites and stay off until ImplementationLock-100.
- **Performance**: one pick per touch-down, at most two passes; no work queue. Latency is a device item for later.
- **Limits**: 4 layers, 8 dials, 144 points, at most 311 pickables (arithmetic), under 1 MB of new state (estimate).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: one variant of an existing program on the shared lit drawing; no second renderer |
| II App-neutral public API | pass: shared packages are not changed |
| II-a Preserve the reference | pass: no VisualCore change; `vc-untouched` and the lead's reading of the commits prove it |
| III GPU lifecycle and threads | pass: camera, highlight and pacer make no GL call; the variant lives and dies with the drawing |
| IV Host-testable, test-first | pass: picking, controller, map, pacer and twin are pure; `show` is a switch of three cases |
| V Implementation before devices | pass: nothing runs on a device; `guard-device` untouched |
| VI Evidence over assertion | pass: every criterion has a row in §Run-checks; model figures are marked as predictions |
| VII Native, accessible UI | pass: SwiftUI buttons of 44 points; keys and VoiceOver reach every action; words beside light |
| VIII Public Apple APIs, privacy | pass: public UIKit and SwiftUI only; no input is stored or sent |
| IX Bounded untrusted input | pass: settings refused with `r3-g22.input`; dials, values and points bounded by the level |
| X Licensing and provenance | pass: own code and shader text only |
| XI One app | pass: existing targets; no new app target or bundle identifier |
| XII One purchase, no ads | pass: entitlement untouched |
| XIII Code-driven visuals | pass: the highlight is computed; no asset |

## Copy check

Searches of 2026-12-27 over the Swift and GLSL sources (`git grep -n -E '<pattern>' -- Packages`).

| Piece | Pattern | Found | Decision |
|---|---|---|---|
| input of this game | `(struct\|enum\|class) (Moire(Control\|Pick\|Dial\|Input\|Row)\|MoireObservatory(Pick\|Inter\|Input\|Dial))` | nothing | new, this game |
| gesture flow, session | `protocol TwistTouchHandling\|struct TwistControlSession` | VisualCoreScenes | reuse |
| ring around a dial | `struct RingTwist` | VisualCoreScenes | reuse |
| settings with check | `struct TwistInputSettings` | VisualCoreScenes | reuse |
| wrap of a count | `enum SteppedCommit` | VisualCoreScenes | reuse |
| pieces by code | `static func coded` | `Pickable+Slices.swift` | reuse |
| pick cache, picker | `struct ScenePickCache\|enum ScenePicker` | VisualCoreScenes | reuse |
| selection cycle, history keys, sentences | `SceneSelectionCycle\|SceneHistoryCommandMap\|SceneAnnouncements` | VisualCoreScenes | reuse |
| pacer with blends | `struct BlendPacer\|enum BlendPaint` | VisualCoreParameters, after the window of R03-G23-06 | reuse |
| pacer with blends between any two contents | `TickPacer\|FrameDriver` | tick steps; cuts only | new, this game (research D2) |
| slot strip | `struct PuzzleSlotStrip\|struct PuzzleSlot` | VisualCoreUI | reuse |
| pure button description | `TimeglassStripSlot` | Pendulum Timeglass, other fields | new, 20 lines (research D3) |
| highlight | `HighlightUniforms\|vc_highlightCoveredRange` | shared | reuse; "times 1 + s" is own |
| flash counter | `enum FlashCounter` | shared | reuse |
| input view | `class SceneInteractionView` | VisualCoreUI | reuse |

**Would a second game copy a new piece?** Only the pacer comes near it. It holds one rule of this game, "one dial
differs", and is otherwise ready to be lifted. The gate of the second game that blends does that, names its window and
runs the reference regression. The other pieces are this game's layout, keys and texts.

## Project Structure

```text
specs/r03-g22-06-touch-and-spatial-interaction/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/interaction.md
└── checklists/, tasks.md (later steps)
```

### Files, each with one writer

MO = `Packages/ExperiencesRound03/MoireObservatory`.

| File | Kind | Writer | Content |
|---|---|---|---|
| `MO/Scene/MoireObservatoryPicking.swift` | new | A | dial ids, pickables, pick, target, elements |
| `MO/Scene/MoireObservatoryInteraction.swift` | new | B | controller, output |
| `MO/Scene/MoireObservatoryInputMap.swift` | new | C | settings, keys, elements, rows, texts |
| `MO/SceneTests/MoireObservatoryInteractionTests.swift` | new | D | transcripts, picking, frames, refusals, readings |
| `MO/SceneTests/Fixtures/interaction-transcripts.json` | new | D | fixture |
| `MO/Scene/MoirePicture.swift` | new | E | picture, its rule for a blend, the pacer's two gaps |
| `MO/SceneTests/MoireObservatoryPacingTests.swift` | new | E | this game's pictures through the shared pacer |
| `MO/Scene/MoireShading.swift` | edit | F | highlight in the CPU twin |
| `MO/Scene/MoirePartCodes.swift` | edit | F | `litCodes` |
| `MO/SceneTests/MoireObservatoryHighlightTwinTests.swift` | new | F | twin against its own oracle, bounds of FR-007 |
| `MO/Experience/MoireObservatoryShaders.swift` | edit | G | program 10 |
| `MO/Experience/MoireObservatoryLitDrawing.swift` | edit | G | `setHighlight`, `show`, `drawnScene`, `pacedLength`, camera to the fallback |
| `MO/Experience/MoireObservatoryGeometryDrawing.swift` | edit | G | camera |
| `MO/Experience/MoireObservatoryInputView.swift` | new | H | adapter |
| `MO/Experience/MoireObservatoryDialStrip.swift` | new | H | the two rows |
| `MO/ExperienceTests/MoireObservatoryInputTests.swift` | new | H | view, transcripts, button sizes, fallback camera, stills |
| `MO/ExperienceTests/MoireObservatoryHighlightParityTests.swift` | new | I | base stills, texts, parity, uniform count |
| `MO/ExperienceTests/MoireObservatoryLookPictureTests.swift` | new | I | mo-082 in both sizes for the blind look |
| `MO/ExperienceTests/MoireObservatoryPacingFlashTests.swift` | new | I | the five flash cases and the three worst orders |
| `MO/Core/MoireObservatorySky.swift` | edit | J | the reading of a forbidden star |
| `MO/CoreTests/MoireObservatorySkyTests.swift` | edit | J | one expectation narrowed, one test new |
| `Packages/ExperiencesRound03/Package.swift` | edit | lead | links, fixtures |
| `docs/apps/moire-observatory/stills-input/ios27/` | new | lead | nine stills, `SHA256SUMS` |
| `docs/automatedtesting.md`, `README.md` | edit | lead | times, state |
| `.github/workflows/ci.yml` | edit | lead | Moire Observatory leaves group g for the new group i (§CI groups) |

`MoireObservatorySkyTests.swift` is the only existing test file that changes. It holds no pinned digest.

## Architecture and data flow

```text
touch, pinch ─▶ SceneInteractionView ─▶ MoireObservatoryInteraction ─▶ actions ─▶ MoireObservatoryPlay
keys, VoiceOver ─────────┘  ▲  perform      │ selection, preview                  │ setting
dial row, value row ────────┘               ▼                                     ▼
                       MoirePicture(level, setting with preview, lit dial, gain)
                                            ▼
                     BlendPacer (shared, one per screen) with MoirePicture.next ─▶ hold | cut | blend
                                            ▼
                     MoireObservatoryLitDrawing.show ─▶ ANGLE ─▶ Metal
                                            │ drawnScene (target, leaving)
                                            └─▶ next touch-down picks on what is seen
```

Rows and words follow the wanted state at once; only the picture is paced. The camera is not paced.

### Package dependencies

```text
MoireObservatoryCore ◀─ MoireObservatoryScene ◀─ MoireObservatoryExperience ─▶ VisualCoreUI (iOS only, new)
VisualCoreScenes, VisualCoreParameters ◀──┘          └─▶ VisualCoreRendering, VisualCoreEffects (iOS only, as today)
```

### Context lifecycle, CPU and renderer isolation

- The controller, the map and the pacer are values without GL and run on the host. Only the drawing touches GL, on the
  main actor, as today.
- `releaseGPU` and a tier change keep camera, highlight and shown setting, because they live on the CPU side. Program 10
  is built like the others when a part of its class is first drawn, here on the first frame with a lit dial, and
  released with them. If it fails there, that frame is drawn flat and every later change is a cut. The pacer needs no
  reset after a lost context.
- A new selection changes the program class of at most two parts, the console part of the old and the new layer;
  `LitPartDrawing` rebuilds those and nothing else.

### Decisions

| Id | Decision | Reason | Research |
|---|---|---|---|
| A1 | `cutGap` 16 frames, also its lowest value | 4 starts in 60 frames and the late swing of one earlier blend: 5 swings, 2 flashes; with 12 frames it would be 6 and 3 | D1 |
| A2 | light and setting wait in one line; a blend is never joined by light | three swings from two starts otherwise | D1 |
| A3 | the shared `BlendPacer` with both gaps 16, no VisualCore change here (changed at analyze) | the driver cuts only; a second game blends too and lifts the pacer | D2 |
| A4 | a cap is picked with its drawn radius | on the phone it is drawn larger than built | D4 |
| A5 | the console asks the 22-point fallback in a second pass; not from behind | the gap belongs to a dial | D4 |
| A6 | during a blend: dials of the target, stars of both settings | what the picture shows | D4 |
| A7 | frames grow about their centre to 44 points and may overlap on phones | actions go by id; at the default text size the centre stays free | D5 |
| A8 | `camera` in the flat drawing; nil frames for the shape of the view | lit and flat show one view | D6 |
| A9 | length 0 as soon as `fallbackReason` is set; the drawing gives it as `pacedLength` | the flat picture shows no blend; the caller of R03-G22-10 cannot forget it | D6 |
| A10 | gain 1.0 stays; a blind look at mo-082 before stills | the raised sector of another dial competes | D7 |
| A11 | ×(1 + s) after the cap, in program 10; sectors with needle or glyph, not the lock | the ratio of raised to low stays | D8 |
| A12 | the far turn is four places on | defined values with a wrap on each level | D9 |
| A13 | the forbidden reading is corrected in the Core | one source of readings | D10 |
| A14 | a locked dial gets limit 1 after the end | the flow looks at the limit first | D11 |
| A15 | a command drops a finger's turn and keeps a key's preview | what the shared session does | D11 |
| A16 | an accessibility id is looked up before the touch is ended | an unknown id changes nothing | D11 |
| A17 | another level is a new drawing on the frame of the pacer's cut | one drawing holds one level | D12 |

## Numeric stability

- Values wrap with `SteppedCommit.wrap`, in integers. The count is limited to places − 1 either way before it is added.
- The ring twist falls back to sideways travel when the ring is edge on or the finger is within 8 points of the centre,
  so no angle is taken of a zero vector.
- A sky hit is rounded, then clamped; a hit that is not finite gives no pick.
- The frame difference is taken once per call and may be negative; nothing is multiplied by it.
- Mesh and scene digests are compared in debug builds only: the optimiser changes last bits of sine and cosine.

## Fail-closed paths

| Failure | What happens |
|---|---|
| setting out of range or not finite | `TwistInputError.setting`, reason code `r3-g22.input`, no object |
| scene or play of another level | selection and preview cleared, every part only blocks, nothing sent |
| accessibility action with an unknown id | nothing changes, a running touch goes on |
| dial index or value outside the level | `init?` and `setting(_:to:in:)` give nil; a raw action is refused by the rules |
| codes of a dial part failed | the dial blocks and is not lit; row, keys and elements still work |
| rules refuse | cue and text, preview dropped, no retry |
| drawing refuses a setting | picture and light kept, `sceneReason`; not repeated |
| program 10 fails to compile | `fallbackReason`, flat scene in the same camera, `pacedLength` 0, every new change a cut |
| frame index goes backwards | nothing new is drawn at once; a running blend shows its end; the gap counts from there |
| command during a touch | the touch ends without effect, then the command runs |
| picture of another level reaches a drawing | nothing changes; the caller makes a new drawing (R03-G22-10) |

## Pre-mortem: Wave mathematics visual complexity

It is a month later and the gate has failed. **The player lit a dial and did not see which one it was.** On mo-082 with
twelve stars the picture holds four gratings, eight dials and forty bars. The large raised sector of a shift dial that
nobody chose was as light as the low sectors of the chosen one, and the test did not notice, because it compared means
of whole dials. Around it the other faults of a crowded picture came up:

| # | What went wrong | Early test |
|---|---|---|
| 1 | the lit dial is taken for another one | the blind look at mo-082 in both sizes, on the real renderer, before stills; after a wrong answer no still is committed and the selection shape of R03-G22-07 is brought forward into this gate |
| 2 | a tap on a star reads the point behind it, because the cap is drawn larger than it is picked | every star of three levels tapped at 0.8 of its drawn radius on 390 × 844, beside the 192 lattice points |
| 3 | a third flash from light and blend together | `sim-27-pacing` runs as soon as `show` exists, before any still; the bound is 2, not 3 |
| 4 | the new program changes an unselected picture | `sim-27-base` first: ten shader texts and five stills, byte for byte |
| 5 | program 10 is not drawn, because it stands in the table but not in the draw order | the parity test counts lit pixels: 186 or more for each dial |
| 6 | the wrong dial of a layer is lit | parity compares both dials of the layer, the unlit one unchanged |
| 7 | two rows leave no picture on a small phone | hosted heights at 390, 375 and 320 points for 4 layers and period 6, before the wrapper is finished |

## Simulator route

iOS 27.2, one pass. Audits stay off (`VC_RUN_AUDITS` unset).

| Step | Work |
|---|---|
| 1 | commit; `git archive HEAD` into `<export>` outside the Documents folder; clone the ANGLE frameworks |
| 2 | `sim-build-27` |
| 3 | `sim-27-base` first, then `sim-27-lit` (flat stills of R03-G22-04 with the edited camera among them) |
| 4 | `sim-27-pacing`, before any picture is judged |
| 5 | `sim-27-look`; then, as a step of its own, the blind look: what is shown and told stands in quickstart.md step 5; the answer is written down before the key is read |
| 6 | `sim-27` with stills written; look at the nine, copy, `SHA256SUMS`, `stills-copy-equal` |

## Run-checks

Each is `python3 scripts/migration_ledger.py run-check --gate R03-G22-06 --name <name> -- <argv>` with `--timeout 540`,
or 900 for the script tests. Reruns take `-r2`, `-r3`. `\|` in the table is a plain `|`; quotes only keep a shell from
reading a pattern.

| Name | Argv | Proves |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory docs/apps/moire-observatory` | only that the working tree holds no edit of these paths; what moved since the plan is read from `git log` |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2206-mo-api-before.txt --update` | game count before |
| `pacing-model` | `python3 -B .autonomy/private/lead-scripts/g2206/pacing_model.py 2` | research D1; prediction only |
| `orders-model` | `python3 -B .autonomy/private/lead-scripts/g2206/orders_model.py cases` | the three worst orders on settings a player made (research D1); exit 1 above 5 swings; prediction only |
| `frames-model` | `python3 -B .autonomy/private/lead-scripts/g2206/frames_model.py` | research D5; prediction only |
| `highlight-model` | `python3 -B .autonomy/private/lead-scripts/g2206/highlight_model.py` | bounds of FR-007; prediction only |
| `core-reading-old` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySkyTests` | the new test on the old source: **must exit 1** and name that test; the only row that must fail |
| `core-reading` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySkyTests` | FR-003: a forbidden star is called one |
| `core-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` | a Core source changed: the whole Core bundle, all digests and fingerprints unchanged |
| `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | manifest and sources build |
| `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryHighlightTwinTests` | SC-007 on the CPU |
| `look-pin-line` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryLookTests.swift 835 835` | look digest untouched |
| `scene-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift 69 75` | scene digests untouched |
| `scene-records-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift 1071 1103` | records digests untouched |
| `interaction-host-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryInteractionTests` | SC-001 … SC-005, SC-008; prints the digest |
| `interaction-host-2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryInteractionTests` | the same digest |
| `interaction-host-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryInteractionTests` | the pinned digest is asserted |
| `pacing-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryPacingTests` | SC-006 on the host |
| `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests` | the whole scene bundle, digests included |
| `cpu-new-suites` | `/usr/bin/time -p timeout 540 swift test --skip-build --package-path Packages/ExperiencesRound03 --filter 'MoireObservatory(Interaction\|Pacing\|HighlightTwin)Tests'` | CPU time of the three new host suites, alone and already built |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target MoireObservatoryScene` | release compiles |
| `no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift` | no shared GLSL function redefined |
| `vc-untouched` | `git log --exit-code --oneline --grep ^R03-G22-06 <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering` | no commit that names this gate touches shared packages |
| `sim-build-27-digests` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export with the new digest test and `<base>`'s shaders builds |
| `sim-27-digests` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryHighlightParityTests --result-name r03g2206-sim-27-digests` | prints the SHA-256 of the ten recorded shader texts before any shader edit |
| `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export builds |
| `sim-27-base` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryHighlightParityTests --result-name r03g2206-sim-27-base` | SC-007: ten texts, five stills byte-equal, parity, uniform count |
| `sim-27-lit` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryStillTests MoireObservatoryExperienceTests/MoireObservatoryLitStillTests MoireObservatoryExperienceTests/MoireObservatoryLookParityTests MoireObservatoryExperienceTests/MoireObservatoryLitSafetyTests --result-name r03g2206-sim-27-lit` | the tests of R03-G22-04 and -05 still pass |
| `sim-27-pacing` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryPacingFlashTests --result-name r03g2206-sim-27-pacing` | SC-006: at most 2 flashes, in the five cases and in the three worst orders |
| `sim-27-look` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryLookPictureTests --result-name r03g2206-sim-27-look` | with the look switch: the pictures of mo-082 for the blind look |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatorySceneTests/MoireObservatoryInteractionTests MoireObservatoryExperienceTests/MoireObservatoryInputTests --result-name r03g2206-sim-27` | with the still switch: SC-001, SC-003, SC-004, SC-005, SC-008 |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/moire-observatory/stills-input/ios27 --b <export>/docs/apps/moire-observatory/stills-input/ios27 --ids mo-001-turn mo-001-shift mo-001-preview mo-041-turn mo-041-shift mo-041-preview mo-081-turn mo-081-shift mo-081-preview --limit 0` | the committed PNGs are the captured ones |
| `lit-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/moire-observatory/stills docs/apps/moire-observatory/stills-lit` | recorded stills untouched |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2206-mo-api.txt --update` | growth equals the contract; 0 public declarations without `///` |
| `documented-api-mo-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory/Scene` | every shared name the game uses is in the VisualCore documents; it does not check the game's own `///` |
| `documented-api-mo-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory/Experience` | the same |
| `ci-mirror-i` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatory` | time of the new group i, alone: once after the move, again as `-r2` on the final tree |
| `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGarden` | time of group g without this game, alone |
| `docs` | `python3 scripts/validate_docs.py` | links and tables |
| `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | scripts, alone |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | scripts, alone |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | scripts, alone |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state, or the stated deferral |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- `core-reading-old` stays in the evidence as a failed attempt; the tick says that this was asked for.
- **A filter that matches no test ends with exit 0.** A test row passes only when its log shows more than 0 tests, and
  that count is copied into the evidence. Every suite type is named like its file.
- `sim-27-look` runs with `TEST_RUNNER_VC_WRITE_LOOK=<scratch>/look`, `sim-27` with
  `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/moire-observatory/stills-input/ios27`, no other row with either.
  Before each of the two the named folder is removed: an export of a commit that already holds the stills would else be
  compared with its own committed copy, and `stills-copy-equal` could not fail. Without the switch the look suite draws
  and checks but writes nothing.
- `vc-untouched` sees only commits whose subject begins with this gate's name, as every code commit of this gate does.
  Without the `^` a VisualCore commit of R03-G23-06 that mentions this gate would fail the row. The lead also reads the
  file names of this gate's own commits; a hit of another gate is named in the tick.
- If `sim-27-base` or `sim-27-pacing` fails, no later simulator row is run.
- **CPU budget:** the three new host suites take at most 60 s of user and system time together, measured by
  `cpu-new-suites` alone on the machine. The elapsed time says little, because other gates load the machine. The figure
  is a limit that was set, not a prediction; none of the tests asserts a time.

## CI groups

**Decision: Moire Observatory leaves group g and gets a new group `i`.** The sum of g reaches the line of 432 s, so
nothing waits for a measurement.

| Group | Filter | Today | With this gate |
|---|---|---|---|
| g, if nothing moved | `PhaseGarden\|MoireObservatory` | 333 s [L] | + about 45 s of Phase Garden's -06 + 20 … 40 s: 398 … 418 s; with its own upper figure of 60 s **433 s** (estimate) |
| g after the move | `PhaseGarden` | — | about 220 … 250 s (estimate) |
| **i**, new | `MoireObservatory` | — | about 250 … 280 s (estimate) |

- The estimates of g and i add the bundles of each game run alone: scene bundle 136 s and core bundle about 40 s for
  Phase Garden, 196 s and about 35 s for Moire Observatory [L]; together in one run they share the build and the cores.
- **Place.** `.github/workflows/ci.yml`, job `round03-host-tests`, matrix `include`: the new entry `- group: i` with
  `filter: 'MoireObservatory'` stands directly after `- group: h`, with a comment that names this gate, the date and the
  333 s. In the entry of group g the filter becomes `'PhaseGarden'`. No other job names these groups.
- **When.** In step 1, before the first host test of this gate is pushed; `ci-mirror-i` runs then and again on the final
  tree. The sentences that name the groups in `docs/automatedtesting.md` (T-004) change in the same commit.
- **If Phase Garden moved first.** R03-G21-06 may leave g above 459 s and take the letter i. Then g holds Moire
  Observatory alone, `ci.yml` stays as it is, `ci-mirror-i` is not run and `ci-mirror-g` takes the filter
  `MoireObservatory`. If another game took i, this game takes the next free letter with the same filter and place.
- The line for a second look stays 432 s for the new group too.

## Order of work

| Step | Work | Needs |
|---|---|---|
| 1 | `baseline`, `documented-decls-before`; the type check of `pacedLength`; model rows; the shader digests of `<base>`; the CI group and `ci-mirror-i`; the reading, `core-reading` and `core-all` | — |
| 2 | highlight in the CPU twin, `look-*` | — |
| 3 | picture and rule, `pacing-host` | `MoireDialID` of the contract; the window commit of R03-G23-06 |
| 4 | shader, `setHighlight`, `show`, `drawnScene`, cameras; `sim-27-base`, `sim-27-lit`, `sim-27-pacing` | 2, 3 |
| 5 | manifest; picking, map, controller; transcripts, `interaction-host-*` | 3 |
| 6 | input view, strip, simulator tests; scans, `release-build` | 4, 5 |
| 7 | `sim-27-look` and the blind look, then `sim-27`, stills | 6 |
| 8 | both CI mirrors, docs, script tests, `ci-read`, converge, `catalog`, record | all |

**What the gate waits for.** Only commits, never records. The lifts of R03-G17-06, R03-G18-06 and R03-G19-06 are in
`c894fc568`. **Open is one:** `BlendPacer` by the VisualCore window of R03-G23-06. Step 3 and all that stands on it, the
installs of steps 4 to 7, wait for that commit; steps 1 and 2 and every other draft do not. If a sibling changes an
adopted piece before this gate is recorded, the host and simulator rows are repeated on the new HEAD. Phase Garden
shares the manifest, and the CI group until step 1; the lead merges both.

## Implementation split

| Agent | Files |
|---|---|
| A | picking |
| B | controller |
| C | input map |
| D | host transcripts, fixture |
| E | picture and rule, their tests |
| F | CPU twin, `litCodes` and their tests |
| G | shaders and both drawings |
| H | input view, strip, their simulator tests |
| I | parity, look and flash tests |
| J | the reading in the Core and its test |

Ten agents, one writer per file. They share only the types of [contracts/interaction.md](contracts/interaction.md);
`MoireDialID` stands in A's file and is written first. Agents do not commit, push or build; the lead builds and retests
every result.

## Risks handed on

| Risk | To |
|---|---|
| light alone may not be enough as a selection mark in a crowded picture | R03-G22-07: an own shape |
| in steep views caps pass in front of a lit dial (spec FR-007) | R03-G22-07, R03-G22-10 |
| one pacer across levels, 60 frame indices a second at 120 Hz, new drawing on the pacer's cut, `pacedLength` asked for on every frame | R03-G22-10 |
| which of two overlapping frames VoiceOver names when a finger explores a phone, sideways above all and with large text | device campaign |
| latency and feel of a turn, 24 points per place | device campaign |

## Amendments of the spec

P1 … P13 are listed in [spec.md](spec.md) §Amended at plan. The two that change what a player gets: **P1**, a command
during a turn drops the turn instead of keeping its preview, and **P3**, changes start 16 instead of 10 frames apart.
The corrections of the checklist, F1 … F14, are listed in spec.md §Corrected at checklist and explained in
checklists/interaction.md.

## Complexity Tracking

| Item | Why needed | Simpler way rejected |
|---|---|---|
| a pacer in the game | blends beside cuts, with light in the same line | the shared driver only cuts; two pacers side by side would allow twice the starts |
| two pick passes | the console between two dials must give the touch to a dial | without the console as a blocker a touch would read the sky or clear the selection |
| one more program | the ten recorded texts stay byte-identical | a uniform in all programs changes every recorded text |

No principle is violated.

## Corrections found at tasks (2026-12-27)

| Id | Where | Fault | Correction |
|---|---|---|---|
| K1 | SC-006; research D1; §Run-checks; quickstart | the flash model serves every wish in its turn; wishes that replace each other on edited settings were not searched, and the simulator cases use stored settings | a search over 1,572 orders: 5 swings, 2 flashes; its three worst orders are flash cases 6 … 8 and row `orders-model` |
| K2 | contract §Shader surface; §Run-checks | the ten shader digests were to be printed "from `<base>`", but no log holds them and no row prints them | a test prints them before the first shader edit: `sim-build-27-digests`, `sim-27-digests` |
| K3 | §Run-checks; quickstart | with a second export, `stills-copy-equal` would compare the committed stills with themselves | the drawn folder is removed before the row; both rows name their switch |
| K4 | §Simulator route; quickstart | the blind look had no order: who, what is shown, what is told | a step and a task of its own before any still |
| K5 | §Run-checks, `core-reading` | "seen once before the edit" left no record | `core-reading-old`, which must exit 1 |
| K6 | §Run-checks | "30 s or below" did not say which time, and no row measured it | 60 s of CPU time, row `cpu-new-suites` |
| K7 | contract, type check | `pacedLength` was never compiled, and no step did it | first contract task, order of work step 1 |

## Corrected at analyze, 2026-12-27

| Id | Where | Fault | Correction |
|---|---|---|---|
| A1 | spec §Assumptions; research D1; T-044, T-051 | the bound of 5 swings has no slack and rests on "one start swings a region at most once", which no search had tried to break; light joined to a blend was argued only | a directed search: 515 blends, none swings twice, largest leg back 0.056 of the 0.1 needed; light alone up to 0.150, not 0.121; the simulator prints the most swings of one start |
| A2 | spec FR-008, §Shared code; plan A3; research D2; contract §Pacer; data-model; T-002, T-040 … T-044, T-046, T-048 | a pacer of this game's own, while R03-G23-06 lifts the same one | shared `BlendPacer` with both gaps 16; the file becomes `MoirePicture.swift`; 7 tests instead of 12; the tasks that need it wait for that window's commit |
| A3 | contract §Picking; T-010, T-026 | a mast is a capsule, so the picker answers its near misses by itself: in the first pass, which should know none, and in the second before any dial, against "the nearest" of FR-002; at 390 × 844 65 of 100 levels have such places at their start or target [M] | only surface hits in the first pass; in the second the smaller distance on the screen; a named touch in the test |
| A4 | contract §Experience; T-042 | "from the frame of `fallbackReason`" did not say which: with the setup seam the reason stands before frame 0, and a test that expects a lit first frame fails (as in R03-G21-06) | both cases stated and tested, the second through a refused part build |
| A5 | §Context lifecycle | "program 10 is built with the others" | it is built on the first frame with a lit dial |
| A6 | T-045, T-049, T-052, T-053; quickstart | the look could not be blind: dials and order stood in the committed test, which the lead reads and a fresh agent can open | the test knows no choice: all 16 pictures, named by their own digest; a folder with four files only; the looker opens nothing else |
| A7 | spec SC-007; quickstart; T-053 | "unsure" stopped the stills in the tasks only, and the star count had no rule | wrong or unsure stops; the count is recorded and decides nothing |
| A8 | §CI groups; T-004 | the testing document has no table of groups | the sentences are named |
| A9 | §Run-checks, `vc-untouched`; T-060 | the row fails on any VisualCore commit that mentions this gate, and R03-G23-06 has one coming | only subjects that begin with the gate's name |
| A10 | contract §Picking, §Experience | whole-number window of `MoireView`, the three methods of `SceneInteractionDriving` and the outdated doc comment of `camera` not said | said |
| A11 | T-012 | uses names of T-009, T-011 and T-041 without a dependency | drafted from the contract, compiled at T-046 |
