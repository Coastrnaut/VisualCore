# Implementation Plan: R03-G21-06 — Phase Garden: Touch and spatial interaction

**Gate**: R03-G21-06 | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Status**: planned, rulings at the end

**Input**: the clarified spec (O1 … O5), the archived plan prompt, the committed contracts of R03-G17-06, R03-G18-06
and R03-G19-06, and the sources read on 2026-12-27. [M] marks a figure of a Python model, a prediction; [L] a
figure from an earlier gate's record; "arithmetic" a figure worked out by hand. Nothing of this gate was built or
tested.

## Summary

- **Edit on two button rows, look in the picture.** A tap selects and reads, a drag from the trails scrubs time. An edit
  comes only from a 44-point wind button, a key or an assistive action.
- **No new shared code.** The gate adopts `Pickable.coded`, `TwistInputSettings` and `endForCommand()` (R03-G17-06),
  `DrawnStatePacer` and `SceneAnnouncements.finished` (R03-G18-06), `TickPacer`, `TickScrub` and `PuzzleSlotStrip`
  (R03-G19-06). So there is no `contracts/shared.md`, no change in `Packages/VisualCore` or
  `Packages/VisualCoreRendering`, no VisualCore window and no reference regression. The one wish to the strip, ruling
  OR1, is built: `PuzzleSlot.symbols`.
- **Adopted too**: `TickScrubSession` and `PuzzleTimeStrip`, the second lift of R03-G19-06 (`7ba6db2d7`). They hold what
  the controller and the strip wrapper would otherwise copy from Pendulum Timeglass.
- **In the game**: picking, controller, input map, highlight in the CPU twin and in five program variants, a camera for
  the flat fallback, input view and strip wrapper.
- **The highlight is not the plain shared one.** Petals take light and cap times their own brightness share, and the
  sector of a chosen slot stops at 0.26 so that its badge keeps 1.5 times its luminance on top faces and in the pixel
  mean (research D5, D6).
- **`highlightGain` is 0.2, not 0.5**: at 0.5 nearly every part stands at the cap and Increase Contrast adds next to
  nothing (research D7).
- **The rest before an opposite step stays 6 frames.** Walks of five steps give at most 2 flashes, mixed play with
  highlight and level changes at most 3 [M]. The simulator decides.

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00; Python 3 for the models.
- **Package**: `Packages/ExperiencesRound03`. Targets edited: PhaseGardenScene, PhaseGardenExperience and their tests.
  No new target, scheme, bundle identifier or XcodeGen link.
- **Manifest**: `PhaseGardenExperience` and its tests gain `VisualCoreUI` (iOS only, as `ColorVaultsExperience` has it);
  the scene tests gain `resources: [.copy("Fixtures")]`.
- **Testing**: Swift Testing on macOS and the iOS 27.2 simulator. iOS 26.5 at X-R03-G21. No device.
- **Performance**: at most one pick per touch-down; no work queue. Latency is a device item for later.
- **Limits**: 4 flowers, 8 slots, horizon 120, at most 515 pickables under the rules (arithmetic), under 1 MB of new
  state (estimate, to be measured).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: five variants of existing programs on the shared lit drawing; no second renderer |
| II App-neutral public API | pass: shared packages are not changed |
| II-a Preserve the reference | pass: no VisualCore change; `vc-untouched` proves it, so the regression is not needed |
| III GPU lifecycle and threads | pass: camera, highlight and pacer make no GL call; variants live and die with the drawing |
| IV Host-testable, test-first | pass: picking, controller, map, pacing and twin are pure |
| V Implementation before devices | pass: nothing runs on a device; `guard-device` untouched |
| VI Evidence over assertion | pass: every criterion has a row in §Run-checks; model figures are marked as predictions |
| VII Native, accessible UI | pass: SwiftUI buttons of 44 points; keys and VoiceOver reach every action; words beside colour |
| VIII Public Apple APIs, privacy | pass: public UIKit and SwiftUI only; no input is stored or sent |
| IX Bounded untrusted input | pass: settings refused with `r3-g21.input`; ticks, slots and pick ids bounded by the level |
| X Licensing and provenance | pass: own code and shader text only |
| XI One app | pass: existing targets; no new app target or bundle identifier |
| XII One purchase, no ads | pass: entitlement untouched |
| XIII Code-driven visuals | pass: the highlight is computed; no asset |

## Copy check

Searches of 2026-12-27 over the Swift and GLSL sources (`git grep -n -E '<pattern>' -- Packages`).

| Piece | Pattern | Found | Decision |
|---|---|---|---|
| input, picking or strip of this game | `(struct\|enum\|class) (Bloom(Control\|Pick\|Selection\|Input\|Strip)\|PhaseGarden(Pick\|Inter\|Input\|Loop))` | nothing | new, this game |
| tick pacer, state pacer | `TickPacer\|DrawnStatePacer` | VisualCoreParameters, committed | reuse |
| scrub clamp | `struct TickScrub` | VisualCoreScenes, committed | reuse |
| scrub with wanted tick and ended touch | `struct TickScrubSession` | VisualCoreScenes, committed | reuse |
| slot strip | `struct PuzzleSlotStrip\|struct PuzzleSlot` | VisualCoreUI, committed | reuse |
| strip with "Earlier" and "Later" | `struct PuzzleTimeStrip` | VisualCoreUI, committed | reuse |
| settings with check | `struct TwistInputSettings` | VisualCoreScenes, committed | reuse |
| pieces by code | `static func coded` | `Pickable+Slices.swift`, committed | reuse |
| codes by vertex run | `enum VertexCode` | VisualCoreScenes | reuse: names marks and beads for `Pickable.coded` |
| flat ring | `Mesh.band` | used by the game's compiler | reuse for the trail field |
| tick of a place | `func beadTick` | `BloomPartCodes.swift` | reuse |
| drawn vertex during a step | `func moved` | `BloomShading.swift` | reuse |
| a command ends a touch | `func endForCommand` | `TwistControlSession.swift`, committed | reuse |
| gesture flow | `protocol TwistTouchHandling` | VisualCoreScenes | reuse |
| pick cache, picker | `struct ScenePickCache\|enum ScenePicker` | VisualCoreScenes | reuse |
| selection cycle, history keys | `SceneSelectionCycle\|SceneHistoryCommandMap` | VisualCoreScenes | reuse |
| highlight | `HighlightUniforms\|SelectionHighlight\|vc_highlightCoveredRange` | shared | reuse; share and sector cap are own |
| step blend, flash counter | `struct TickBlend\|enum FlashCounter` | shared | reuse |
| input view, panel button | `class SceneInteractionView\|struct PuzzlePanelButton` | VisualCoreUI | reuse |

"Highlight by brightness share" has one caller. Pendulum Timeglass and Time-Lock Labyrinth show no part whose brightness
is a reading, so the rule stays one line of this game's shading and of its twin. It is lifted when a second game needs
it.

## Project Structure

```text
specs/r03-g21-06-touch-and-spatial-interaction/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/interaction.md
└── checklists/, tasks.md (later steps)
```

### Files, each with one writer

PG = `Packages/ExperiencesRound03/PhaseGarden`.

| File | Kind | Writer | Content |
|---|---|---|---|
| `PG/Scene/PhaseGardenPicking.swift` | new | A | pickables, pick, target, element pickables |
| `PG/Scene/PhaseGardenInteraction.swift` | new | B | controller, picture content |
| `PG/Scene/PhaseGardenInputMap.swift` | new | C | settings, keys, elements, strip content, texts |
| `PG/SceneTests/PhaseGardenInteractionTests.swift` | new | D | transcripts, picking, refusals, readings |
| `PG/SceneTests/Fixtures/interaction-transcripts.json` | new | D | fixture |
| `PG/SceneTests/PhaseGardenPacingTests.swift` | new | E | the game's content through the pacer |
| `PG/Scene/BloomShading.swift` | edit | F | highlight in the CPU twin, `markSlot` |
| `PG/SceneTests/PhaseGardenHighlightTwinTests.swift` | new | F | twin against its own oracle, ratios of FR-008 |
| `PG/Experience/PhaseGardenShaders.swift` | edit | G | variants 10 … 14 |
| `PG/Experience/PhaseGardenLitDrawing.swift` | edit | G | highlight, `show`, drawn state for picking |
| `PG/Experience/PhaseGardenGeometryDrawing.swift` | edit | G | camera of the fallback |
| `PG/Experience/PhaseGardenInputView.swift` | new | H | adapter |
| `PG/Experience/PhaseGardenLoopStrip.swift` | new | H | slot row, wind row, "Earlier" and "Later" |
| `PG/ExperienceTests/PhaseGardenInputTests.swift` | new | H | view, transcripts on the simulator, button sizes, stills |
| `PG/ExperienceTests/PhaseGardenHighlightParityTests.swift` | new | I | base stills, parity, uniform counts |
| `PG/ExperienceTests/PhaseGardenPacingFlashTests.swift` | new | I | the five flash cases |
| `Packages/ExperiencesRound03/Package.swift` | edit | lead | links, fixtures |
| `docs/apps/phase-garden/stills-input/ios27/` | new | lead | nine stills, `SHA256SUMS` |
| `docs/automatedtesting.md`, `README.md` | edit | lead | times, state |
| `.github/workflows/ci.yml` | edit only at the 459 s line | lead | the next free group |

Two files more than the spec's list: the pacing tests and the flash tests stand alone, so that only they wait for the
pacer. Existing test files are not edited, so the pinned digest lines cannot move.

## Architecture and data flow

```text
touch, pinch ─▶ SceneInteractionView ─▶ PhaseGardenInteraction ─▶ actions ─▶ PhaseGardenPlay
keys, VoiceOver ─────────┘  ▲  perform      │ selection, wantedTick             │ gusts
slot row, wind row, ticks ──┘               ▼                                   ▼
                       TickState(level, gusts, highlighted part, gain | tick)
                                            ▼
                     TickPacer (one per screen, holds DrawnStatePacer) ─▶ hold | cut | step
                                            ▼
                     PhaseGardenLitDrawing.show ─▶ ANGLE ─▶ Metal
                                            │ drawnSnapshot, drawnUpper, drawnPresent
                                            └─▶ next touch-down picks on what is seen
```

Buttons and words follow the wanted state at once; only the picture is paced. The candidate wind is not part of the
paced content: it changes no pixel, so moving it must not cost a cut.

### Package dependencies

```text
PhaseGardenCore ◀─ PhaseGardenScene ◀─ PhaseGardenExperience ─▶ VisualCoreUI (iOS only, new)
VisualCoreScenes, VisualCoreParameters ◀──┘          └─▶ VisualCoreRendering, VisualCoreEffects (iOS only, as today)
```

### Context lifecycle, CPU and renderer isolation

- The controller, the map and the pacer are values without GL and run on the host. Only the drawing touches GL, on the
  main actor, as today.
- `releaseGPU` and a tier change keep camera, highlight and shown state, because they live on the CPU side. The variant
  programs are built with the others and released with them.
- A new selection changes the program class of at most 7 parts (arithmetic: plant, corolla, trail and the petals of up
  to 4 heads); `LitPartDrawing` rebuilds those and nothing else. The pacer allows at most 6 such changes a second.
- A lost context rebuilds from CPU state; the pacer needs no reset.

### Decisions

| Id | Decision | Reason | Research |
|---|---|---|---|
| A1 | the pacer's content names the highlighted part, not the candidate wind | only what changes pixels may cost a cut | D4 |
| A2 | `turnRest` 6, `cutGap` 10 | walks and mixed series | D1 … D3 |
| A3 | petals: light and cap times brightness share | the phase stays countable | D5 |
| A4 | sector: half light, cap 0.26; badge: full light, cap 0.40 | ratio at least 1.54 in every palette on top faces and in the pixel mean | D6 |
| A5 | `highlightGain` 0.2, `contrastGain` 0.8 | headroom below the cap | D7 |
| A6 | five variant programs; all petal parts change class together | base texts stay byte-identical; far-to-near order | D8 |
| A7 | marks and beads get pick codes from their vertex runs, then `Pickable.coded` | no own mesh cutter | D9 |
| A8 | two shared strips, slot ids 0 … 7 and wind ids 0 … 4; shapes and lock as `symbols` | no second button grid | D10 |
| A9 | `ended: false` always | the scrub works after the end | D11 |
| A10 | a command ends the touch, then runs | a later release must not move tick or selection | D11 |
| A11 | texts from the readout, checked against `describe` | numbers instead of ids; two of three blooms | D12 |
| A12 | a new level is a new drawing on the frame of the pacer's cut | one drawing holds one level | D13 |
| A13 | step length 0 under Reduce Motion **and** while the flat fallback draws | the flat picture cannot show a step; its jumps would lie 7 frames apart | D14 |
| A14 | an accessibility id is looked up before the touch is ended | an unknown id changes nothing | D11 |

## Numeric stability

- The wanted tick saturates through `TickScrub.moved`; the pacer's tick distance does too.
- The slot that acts next is t mod L for t < H; the one that led to t is (t − 1) mod L for t > 0. Both are integers.
- `beadTick` gives −1 for a place before the first tick; the tap clamps to 0 … H. A hit that is not finite gives no
  pick.
- The slot of a mark is round(angle ÷ 2π · L) mod L, in the twin and in the shader. A mark reaches at most 4.1 degrees
  to each side (arithmetic: radius 0.06 at 0.85), a boundary lies at least 22.5 degrees away at L 8.
- Mesh and scene digests are compared in debug builds only: the optimiser changes last bits of sine and cosine.

## Fail-closed paths

| Failure | What happens |
|---|---|
| setting out of range or not finite | `TwistInputError.setting`, reason code `r3-g21.input`, no object |
| snapshot or play of another level | selection cleared, the scrub back at its start, every part only blocks; level and tick stay the controller's own |
| accessibility action with an unknown id | nothing changes, a running touch goes on |
| the lit drawing falls back to the flat one | the caller passes step length 0; every change is a cut |
| codes of the dial failed (`uncoded`) | the dial only blocks; no highlight there; the button row still works |
| codes of a flower failed | the flower is picked whole at rest and draws no highlight |
| rules refuse | cue and text, nothing changes, no retry |
| locked slot | the press is sent and the rules refuse it, before and after the end: one source of order and text |
| drawing refuses the request | picture and highlight kept, `sceneReason`; not repeated |
| a variant program fails to compile | `fallbackReason`, flat scene, as for every other program |
| pacer rest or gap below the floor | `init?` gives nil; the standard settings cannot fail |
| frame index goes backwards | the wanted state is not drawn at once; a running step shows its end; the next change waits max(`turnRest`, `cutGap`) |
| command during a touch | the touch ends without effect, then the command runs |
| a cut to another level reaches a drawing | nothing changes; the caller makes a new drawing (R03-G21-10). A step names no level, so the caller never passes one to another level's drawing |
| wind row index the level does not have | the wrapper builds no such button; a raw command gives no action and the not-possible text |

## Pre-mortem: Temporal puzzles visual complexity

| # | What went wrong | Early test |
|---|---|---|
| 1 | the phase of the chosen flower cannot be counted: raised and low petals reach the same cap | twin test over all palettes, flowers and both gains before any GL run |
| 2 | the badge drowns in its lit sector under Increase Contrast | the same test, ratio at least 1.5 on top faces with the slot in use at the wind crest |
| 3 | the chosen head is drawn over a nearer one, because its petals sit in another class | a pixel test with two heads that overlap: only the chosen head's pixels change |
| 4 | the variants change an unselected frame | `sim-27-base`, the byte comparison of the five stills, right after the shader edit |
| 5 | the simulator shows a fourth flash that the model does not | flash cases run as soon as the drawing has `show`, before the stills |
| 6 | the player acts on the wrong slot: "next" and "reached by" are confused | counterexample 2 (pg-021, tick 3) as the first reading test |
| 7 | the player cannot find the chosen slot in the picture: slot 1 of pg-081 is hidden by petals [M] | the row marks it; the reading names it; no test demands a tap on it; the bound 0.05 is asked only of the six selection stills, a part without a visible pixel is not tested |
| 8 | three button rows leave no picture on a small phone | hosted heights at 320 and 390 points, L 8 with three winds, before the wrapper is finished |

## Simulator route

iOS 27.2, one pass. Audits stay off (`VC_RUN_AUDITS` unset).

| Step | Work |
|---|---|
| 1 | commit; `git archive HEAD` into `<export>` outside the Documents folder; clone the ANGLE frameworks |
| 2 | `sim-build-27` |
| 3 | `sim-27-base` first: the unselected picture did not move, byte for byte; then `sim-27-lit` |
| 4 | `sim-27-pacing` first (pre-mortem 5), then `sim-27` with stills written (K3) |
| 5 | look at the nine stills, copy, `SHA256SUMS`, `stills-copy-equal` |

The byte comparison draws with no camera set, no selection, 256 × 256 and the look of the recorded stills. In any other
state equality is not claimed. Device automation is prepared by X-R03-G21 and stays disabled behind `guard-device`.

## Run-checks

Each is `python3 scripts/migration_ledger.py run-check --gate R03-G21-06 --name <name> -- <argv>` with `--timeout 540`,
or 900 for the script tests. Reruns take `-r2`, `-r3`. `<base>` is the commit before this gate's first change. Quotes
only keep a shell from reading a pattern; `\|` in the table is a plain `|`.

| Name | Argv | Proves |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden docs/apps/phase-garden` | the working tree holds no edit of these paths; what moved since the plan is read from `git log` (K1) |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2106-pg-api-before.txt --update` | game count before |
| `walk-model-start` | `python3 -I -B .autonomy/private/lead-scripts/g2106/walks.py start own 10` | SC-006, model part; prediction only |
| `walk-model-target` | `python3 -I -B .autonomy/private/lead-scripts/g2106/walks.py target own 10` | the same for the targets |
| `series-model-1` | `python3 -I -B .autonomy/private/lead-scripts/g2106/series.py 0.8 0 12 10` | mixed play with highlight and level changes; prediction only |
| `series-model-2` | `python3 -I -B .autonomy/private/lead-scripts/g2106/series.py 0.8 12 24 10` | the same, twelve more levels |
| `highlight-model` | `python3 -I -B .autonomy/private/lead-scripts/g2106/hl_gains.py` | gains, caps and ratios; prediction only |
| `petals-model` | `python3 -I -B .autonomy/private/lead-scripts/g2106/petals_all.py` | petal ratios of FR-008 over all heads; prediction only (K4) |
| `ray-model` | `python3 -I -B .autonomy/private/lead-scripts/g2106/ray_model.py` | points of SC-002 and US3, hidden parts; prediction only (K4) |
| `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | manifest and sources build |
| `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenHighlightTwinTests` | SC-007 on the CPU, ratios of FR-008 |
| `look-pin-line` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenLookTests.swift 1013 1015` | look digest lines untouched |
| `scene-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift 122 195` | scene digest lines untouched |
| `interaction-host-1`, `-2`, `-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenInteractionTests` | SC-001 … SC-005, SC-008; runs 1 and 2 agree, run 3 asserts the pin |
| `pacing-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenPacingTests` | SC-006 on the host |
| `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests` | the whole scene bundle, digests included |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target PhaseGardenScene` | release compiles |
| `no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift` | no shared GLSL function redefined |
| `vc-untouched` | `git log --exit-code --oneline --grep R03-G21-06 <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering` | no commit of this gate touches shared packages |
| `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the export builds |
| `sim-27-base` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenHighlightParityTests --result-name r03g2106-sim-27-base` | SC-007: five stills byte-equal to `SHA256SUMS`, parity, uniform counts |
| `sim-27-lit` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenLitStillTests PhaseGardenExperienceTests/PhaseGardenLookParityTests PhaseGardenExperienceTests/PhaseGardenLitSafetyTests --result-name r03g2106-sim-27-lit` | the tests of R03-G21-05 still pass; they do not compare bytes with stored stills |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests/PhaseGardenInteractionTests PhaseGardenExperienceTests/PhaseGardenInputTests --result-name r03g2106-sim-27` | SC-001, SC-003 with the tick buttons, SC-004, SC-005, SC-008 |
| `sim-27-pacing` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenPacingFlashTests --result-name r03g2106-sim-27-pacing` | SC-006: at most 3 flashes |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills-input/ios27 --b <export>/docs/apps/phase-garden/stills-input/ios27 --ids pg-001-slot pg-001-flower pg-001-scrub pg-041-slot pg-041-flower pg-041-scrub pg-081-slot pg-081-flower pg-081-scrub --limit 0` | the committed PNGs are the captured ones |
| `lit-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/phase-garden/stills docs/apps/phase-garden/stills-lit` | recorded stills untouched |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2106-pg-api.txt --update` | growth equals the contract; 0 public declarations without `///` |
| `documented-api-pg-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden/Scene` | every shared name the game uses is in the VisualCore documents; `///` of the game itself is proven by `documented-decls` |
| `documented-api-pg-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden/Experience` | the same |
| `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` | time of group g, alone |
| `docs` | `python3 scripts/validate_docs.py` | links and tables |
| `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | scripts, alone |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | scripts, alone |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | scripts, alone |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | CI state, or the stated deferral |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- **A filter that matches no test ends with exit 0.** A test row passes only when its log shows more than 0 tests, and
  that count is copied into the evidence. Every suite type is named like its file.
- The strip's own tests ran at R03-G19-06 (`sim-27-strip` there) and are not repeated, because nothing shared changes.
  The sizes of this game's three rows are measured in `PhaseGardenInputTests`.
- `git log --exit-code` ends with 1 when it prints a commit. The row sees only commits whose message names this gate,
  and it would also catch another gate's commit that mentions it. So the lead also reads the file names of this gate's
  own commits, and a hit of another gate is named in the tick, not explained away (K6).
- If `sim-27-base` fails, no later simulator row is run.
- New host tests stay at 30 s or below together; none asserts a wall-clock time.
- The model rows took 57 … 115 s with 12 to 14 processes on a loaded machine; with 10 they stay under the limit
  (estimate).

## CI groups

| Group | Measured | Effect of this gate |
|---|---|---|
| g (Phase Garden, Moire Observatory) | 333 s after both games' looks [L] | + 30 … 60 s: about 363 … 393 s idle (estimate) |

- Phase Garden **stays in group g**. `ci-mirror-g` runs alone on the final tree.
- Above 432 s: measure once more on an idle machine and write the value into `docs/automatedtesting.md`.
- Above 459 s: Phase Garden moves to the next free letter at that time, read from `ci.yml` then, before the next push.
- T-039 pushes the new host tests before this row. So T-039 compares the time of `host-scene-all` with the gate before;
  if it grew by more than 60 s, `ci-mirror-g` runs before that push too.
- R03-G22-06 adds its suites to the same group. Whichever of the two gates passes the line makes the move.

## Order of work

| Step | Work | Needs |
|---|---|---|
| 1 | `baseline`, `documented-decls-before`; model rows | — |
| 2 | highlight in the CPU twin and its tests; `look-*` | — |
| 3 | shader variants, `setHighlight`, drawn state, fallback camera | 2 |
| 4 | manifest; picking, map, controller; transcripts, `interaction-host-*` | `TickScrub`, `TickScrubSession`, `finished` (committed) |
| 5 | `show`, pacing and flash tests; `pacing-host` | `TickPacer` (committed) |
| 6 | input view, strip wrapper, simulator tests; scans, `release-build` | 3, 4; `PuzzleSlotStrip`, `PuzzleTimeStrip` (committed) |
| 7 | export and the simulator rows, stills | 5, 6 |
| 8 | CI mirror, docs, script tests, `ci-read`, converge, `catalog`, record | all |

The lifts are committed: R03-G17-06 in `40a437737`, R03-G18-06 in `ba0c2c24f`, R03-G19-06 in `23e16e274` and
`7ba6db2d7`. Their gates are still pending in the ledger. Every step needs only these commits in
HEAD, not the records. If a sibling still changes an adopted piece before it is recorded, the host and simulator rows of
this gate are repeated on the new HEAD.

## Implementation split

| Agent | Files |
|---|---|
| A | picking |
| B | controller |
| C | input map |
| D | host transcripts, fixture |
| E | pacing tests |
| F | CPU twin and its tests |
| G | shaders and both drawings |
| H | input view, strip wrapper, their simulator tests |
| I | parity and flash tests |

Nine agents, one writer per file. A, B and C share only the types of
[contracts/interaction.md](contracts/interaction.md); F hands `highlightRole` and the caps to G. Agents do not commit,
push or run heavy builds; the lead retests every result.

## Risks handed to later gates

- **R03-G21-07**: marks and pointer that cannot be read at 256 pixels; drawing the cues.
- **R03-G21-08**: `qualityTiers` equal to the four rows of the look table, with its test.
- **R03-G21-10**: the frame loop.
  - It advances the frame index at most 60 times a second, also on 120 Hz displays: the 10 frames are safe only then.
  - It keeps **one** pacer over level changes; a pacer per level would drop the 10-frame rule between levels.
  - It makes the drawing of a new level on the frame of the pacer's cut, not before, and hands level, snapshots, present
    and play to the input view in that frame. Until then it forms the wanted state from the new play (its level id,
    loop and `focusTick`, nothing selected) and passes only `hold` and steps of the old level to the old drawing.
  - It passes step length 0 to the pacer under Reduce Motion and as soon as `fallbackReason` is set.
  - It uses `SceneAnnouncements.finished` for the solved end.
- **R03-G22-06**: shares CI group g; the second game with program variants of a translucent class should read research
  D8.
- **X-R03-G21**: iOS 26.5, still comparison. **Devices**: latency, feel, VoiceOver, audits.

## Complexity Tracking

| Item | Why it is needed | Simpler way rejected |
|---|---|---|
| highlight that follows the petal's share | the phase of the chosen flower must stay readable | the shared rule: ratio 1.00 at gain 0.5 [M] |
| own cap for the sector | badge ratio 1.5 at both gains | same cap for both: ratio 1.00 [M] |
| five program variants | bit-identity without a selection; a flower is drawn in four programs | three uniforms more in the recorded programs |
| all petal parts in the variant class | far-to-near order over several heads | only the chosen head: drawn last, over nearer heads |

## Deviations from the spec

| Spec | Plan | Reason |
|---|---|---|
| `highlightGain` 0.5 | 0.2 | no headroom at 0.5 (D7) |
| FR-008: raised petals at least 1.5 times as luminous as low ones | compared as the mean of raised over the mean of low petals (at least 2.31 [M]), and petal by petal at the same film | without any highlight the darkest raised over the brightest low petal is 1.31 [M], because of the film colours; the highlight raises this least ratio, though not every pair's (D5, A2) |
| SC-007: selected parts gain at least 0.05 on average | counted without pixels lit by bloom or present light, on slots with at least 8 visible pixels | that light comes after the highlight and must not grow (D5); slot 1 of pg-081 is hidden (D7) |
| SC-007: no highlighted pixel gives glow; FR-008: none reaches the glow threshold | luminance at most 0.40, below the threshold 0.55; the soft knee, which starts at 0.275, adds at most 0.0142 (arithmetic) | a cap of 0.275 would leave no visible highlight on petals and badge (D7) |
| edge case: "a tap still waiting for its double tap" | no such state: a tap acts when it is lifted | the shared flow has none (D11) |
| the mark of a slot is found by its place | by its vertex run for picking, by its angle in the shader | uses the shared code cutter (D9) |
| pickables at most 65 and 499 | at most 81 and 515 | sector, badge and mark are three pickables of one slot (arithmetic) |
| none of the R03-G17-06 pieces existed | they are committed | the HEAD moved |
| FR-008: badge at least 1.5 times its sector | on top faces with the sector in use at the crest, and between pixel means | on faces toward the lamp the ratio is 1.00 without a highlight and 1.28 at 0.2 [M] (D6) |
| SC-007: 0.05 for each selected part | the mean of the whole selection, on the six selection stills; every other visible part only has to rise | low petals rise by 0.036, the sector of pg-041 slot 0 by 0.047 [M] (D7) |

## Rulings of the lead, 2026-12-27

- **OR1, glyph and lock in the strip: accepted.** `PuzzleSlot` of R03-G19-06 gains `symbols: [String] = []`, the names
  of system symbols drawn beside the number, before that gate builds it. Phase Garden passes the flower's shape and
  `lock.fill`; Pendulum Timeglass passes nothing. Built in `23e16e274`. *Rejected*: text glyphs in `state`, which
  VoiceOver could read twice and which do not scale with the symbol weight.
- **OR2, petal ratios: accepted.** FR-008 compares the means of raised and low petals, and single petals of the same
  film. The spec says so now. *Rejected*: 1.5 for any two petals, which the recorded picture without a highlight does
  not reach.
- **OR3, glow: accepted.** SC-007 means the threshold 0.55. The soft knee adds at most 0.0142. *Rejected*: a cap below
  the soft start 0.275, which would leave no visible highlight.
- **Checklist, F3: accepted.** The badge ratio of 1.5 holds on top faces and between pixel means.
- **Checklist, F4: accepted.** The rise of 0.05 is the mean over the whole selection of the six stills; single pieces
  only have to rise.
- **Checklist, F6: accepted.** The step length is 0 while the flat drawing is in use.
- **Checklist, F19: accepted.** `TickScrubSession` and `PuzzleTimeStrip` are adopted as they are.

## Corrected at tasks, 2026-12-27

| Id | Where | Fault | Correction |
|---|---|---|---|
| K1 | §Run-checks, `baseline` | "nothing moved since the plan" | it only proves a clean tree, because `<base>` is HEAD at the first task |
| K2 | data-model.md §Fixture | no field for the input method although ids are shared, no form for an assistive step, no form for a command inside a drag, and the 61st transcript of SC-001 not named | `method`, `access`, `during`, and 61 transcripts |
| K3 | §Simulator route, step 4 | stills before the flash count, against pre-mortem 5 | `sim-27-pacing` comes first |
| K4 | §Run-checks; quickstart.md; research D5, D9 | the petal table and the ray tests have no run-check, and the ray tests no script | rows `petals-model` and `ray-model`; the script `ray_model.py` |
| K5 | spec.md §Assumptions | all three sibling gates recorded before anything is implemented, but §Order of work lets steps 1 to 3 start earlier | recorded before step 4 |
| K6 | §Run-checks, `vc-untouched` | the row sees only commits that name the gate | the lead also reads the files of the gate's commits |
| K7 | contracts/interaction.md §PhaseGardenExperience | identifiers of rows and tick buttons not stated | "phase-garden.slots", "phase-garden.winds" and what `PuzzleTimeStrip` adds |
| K8 | spec.md SC-008 | the nine stills have no size, gain or tick | 256 × 256, gain 0.2, first tick; scrub stills at the last tick, nothing selected |
| K9 | §Order of work, step 1 | "model scripts moved" is done already | removed |
- The deviations of the table above are written into spec.md.

## Corrected at analyze, 2026-12-27

| Id | Where | Fault | Correction |
|---|---|---|---|
| A1 | spec §Assumptions; §Order of work; tasks §Windows, T-038, §Dependencies | the host and iOS layers wait for three sibling records although only commits are needed, and those are in HEAD | commits, not records |
| A2 | spec FR-008; research D5, D6; T-017 | "the highlight never lowers a ratio" is false for petals of different films and for the badge on some normals | bound: the smaller of the ratio without a highlight and 1.83 or 1.5 |
| A3 | T-020 | not said that the pixels outside the chosen head and the cap 0.40 are read without the glow; with it the soft knee adds up to 0.0142 and both demands are false | both tests draw without the glow |
| A4 | T-020 | `everyVisiblePieceRises` did not leave out bloom and present light, which get no highlight | left out, as SC-007 says |
| A5 | T-017; contract; research D9 | exact half-way asserted, where the last bit decides | a tenth of a degree to each side |
| A6 | T-017 | `zeroGainIsBitEqual` named no partner; `highlight: 0` against the default argument cannot fail | the old expression, written out in the test |
| A7 | T-020 | the ten digests of `<base>` had no source | the `PROBE shader-digest` lines of R03-G21-05 |
| A8 | spec SC-007; T-020 | the sums come from iOS 27, so the byte comparison can fail on iOS 26.5 at X-R03-G21 | iOS 27 only; every version compares before and after a cleared highlight |
| A9 | contract §Shader surface; data-model; T-020, T-022 | a flower without codes reads as code 0 and would be lit whole | base class or strength 0 |
| A10 | contract §Rules; data-model §Fixture; T-028 | "Reset view" had no id and no form in a transcript | id −1, `["view", "reset"]` |
| A11 | contract §Shader surface; T-021 | lookup and names of classes 10 … 14 not stated | stated |
| A12 | data-model §Fixture; T-004 | the starter fixture against the RECORD rule | no `digest` field |
| A13 | tasks T-003 | `ray_model.py` is in the folder already | said so |
| A14 | §Run-checks | `documented-api-*` does not check `///` | what it proves |
| A15 | §CI groups; T-039, T-046 | the host tests are pushed before the group is measured | early look at T-039 |
| A16 | contract; research D10 | the shared history table has no clear; the view had no identifier; D10 named the older pieces | corrected |
| A17 | contract §Rules; T-028 | decrement with no slot selected is slot 0, but `previousSlot` gives the last | said so |
