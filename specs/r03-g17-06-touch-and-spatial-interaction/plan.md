# Implementation Plan: R03-G17-06 — Photon Orchard: Touch and spatial interaction

**Branch**: `r03-g17-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-27 |
**Spec**: [spec.md](spec.md)

**Input**: the clarified spec (five answers, amended at checklist on 2026-12-27) and the archived `/speckit-plan` prompt
of R03-G17-06 with its canonical
overrides: experience R03-G17 inside the single app, premium through the shared purchase, no device work before
ImplementationLock-100, ids FR-R03G1706-###, SC-R03G1706-###, T-R03G1706-###.

Figures marked "(model)" come from Python models and are predictions. The plan was built and tested on
2026-12-27; the measured values stand in `tasks.md`, §Measured results.

**Corrected at tasks, 2026-12-27**: the repair commit of the recorded twist games is a step of its own (§Files, §Order
of work, §Implementation split); 28 new run-checks for L5, the repair and the Color Vaults picking copy; `<base>` is
`a530b478a`; `<clone>` is an APFS clone; the fixture folder starts at setup.

**Corrected at analyze, 2026-12-27**: Harmonic Helix joins the repair (eight games); five more run-checks (`baseline-2`,
`docs-r2`, `repair-pin-harmonic-helix` and the two manifest rows of that game); `baseline` covers more folders; the
type-check scan is named as what it is, a scan of host-compiled files; two commits have a stated push time.

## Summary

- **Four lifts first**, into VisualCoreScenes: L2 `Pickable.slices(of:count:firstID:)`, L3 `TwistInputSettings<Game>`,
  L4 `Pickable.coded`, `Mesh.mergedOrFirst` and L5 `TwistControlSession.endForCommand()`. Color Vaults adopts them in
  the same commit; its pins stay ([contracts/shared.md](contracts/shared.md)).
- **One repair commit after it**: eight recorded twist games end a sweep before a command, each with its own test.
- **Pure layer (`PhotonOrchardScene`)**, three new files: picking and ring, controller, input map. `OrchardShading`
  gains the highlight as a second step after `colour(…)`.
- **iOS layer (`PhotonOrchardExperience`)**: the input view on `SceneInteractionView`; four highlight variants of the
  existing programs; a settable camera; a new prism order when the eye moves.
- **One piece from R03-G18-06**: `DrawnStatePacer`. Only two test files and their checks wait for it.
- **Evidence**: host transcripts and one pinned digest, one iOS 27.2 pass from an export, nine stills, the reference
  regression in two chunks, docs, script tests, CI mirrors a and f, catalog last.

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00 without extensions, no `#version` in the sources.
- **Used unchanged** (names read in the source on 2026-12-27):
  - VisualCoreScenes: `TwistControlSession` (plus L5), `TwistTouchHandling`, `TwistTouchOutput`, `TwistTarget`,
    `TwistGestureOutput`, `RingTwist`, `SteppedCommit.unitStep`, `ScenePicker.touchHit`, `ScenePickCache`,
    `Pickable.wholeMeshes`, `PickShape.codedMesh`, `Mesh.subMesh(triangles:)`, `SphereFramer`, `BoundedOrbit`,
    `SceneSelectionCycle`, `SceneInputRanges`, `SceneKeyBinding`, `SceneHistoryCommandMap`, `ObjectControl`,
    `SceneElement`, `SceneAnnouncements`, `SelectionHighlight`;
  - VisualCoreRendering: `LitPartDrawing` (`translucentClasses`, `draw(context:order:)`), `HighlightUniforms`;
    GLSL `vc/highlight.glsl`, `vc/saturate.glsl`;
  - VisualCoreUI: `SceneInteractionView`, `SceneInteractionDriving`, `TwistSelectionOutput`, `TwistSelectionState`;
  - Photon Orchard: `PhotonOrchardField` (`turned`, `readout`, `judge`, `prismID`, `control`), `DialTurn`,
    `PhotonOrchardPlay`, `ActionRejected`, `PhotonOrchardReplay.digest`, `PhotonOrchardPuzzle.isBoard`,
    `PhotonOrchardSceneCompiler` (`cellCentre`, `pointerReach`, `groundThickness`, `camera`), `OrchardPartCodes`
    (`coded`, `bodyOrder`, `scale` 16).
- **From R03-G18-06**: `DrawnStatePacer<State>` in VisualCoreParameters, which `PhotonOrchardScene` already links:
  `init(spacing:)`, `state(at:wanted:)`, `isReady(at:)` and `record(_:at:)`, the last not used here
  ([its contract, L1](../r03-g18-06-touch-and-spatial-interaction/contracts/shared.md)).
- **Storage**: none. **Platforms**: host macOS for the pure layer, iOS 27.2 simulator; iOS 26.5 at X-R03-G17.
- **Scale**: at most 35 pickables (34 and the ground), 18 elements, 13 programs, 2 pointers, one action per gesture.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: variants of the existing programs on `LitPartDrawing`; no second renderer |
| II App-neutral public API | pass: L2 … L5 name no game; the tag types stay in the games |
| II-a Preserve the reference | pass when `reference-1` and `reference-2-x` pass: VisualCoreScenes changes |
| III GPU lifecycle and threads | pass: `camera` and `setHighlight` make no GL call; variant parts live in the drawing's lifecycle on the main actor |
| IV Host-testable, test-first | pass: picking, controller, map, readings, refusals and the twin are pure |
| V Implementation before devices | pass: device checks are prepared as rows for the campaign and stay behind `guard-device` |
| VI Evidence over assertion | pass: every claim has a run-check; the digest is pinned after two agreeing runs |
| VII Native, accessible UI | pass: one command path for keys, buttons and assistive technology; readings never use colour alone |
| VIII Public Apple APIs, privacy | pass: UIKit touches, `UIKeyCommand`, `UIAccessibility`; no input is stored or sent |
| IX Bounded untrusted input | pass: settings refused with `r3-g17.input`; non-finite events ignored; ids bounded by the level |
| X Licensing and provenance | pass: own code and shader text only |
| XI One app | pass: existing targets; no new app target or bundle id |
| XII One purchase, no ads | pass: entitlement untouched |
| XIII Code-driven visuals, reuse | pass: copy check below; every piece that would be copied is lifted |

## Copy check

Run at commit `a530b478a`, over `Packages/`.

| Piece | Grep | Found | Decision |
|---|---|---|---|
| equal slices of a merged part | `static func bars(` | `ColorVaultsPicking.swift:353` | lift L2, Color Vaults adopts |
| input settings with check | `struct [A-Za-z]*InputSettings` | ten round-three games | lift L3; Color Vaults and Photon Orchard adopt (Q5) |
| "no highlight" literal | `(0, HighlightUniforms.wholePart` | six games in two shapes: Bessel Fountain :285, Polar Waveglass :346, Color Vaults :373 (code range); Phase Prism :327, Color Alchemy Spires :327, Gradient Locksmith :273 (one code) | no lift and no seventh copy: `highlightCodes` returns nil for "none" and the drawing calls `HighlightUniforms.set(program, strength: 0)`, whose code defaults to the whole part. Adopting a lift would touch six recorded drawings and five package manifests for a constant (research D7) |
| pick cache, "every part blocks" list | `struct ScenePickCache`, `func wholeMeshes` | VisualCoreScenes | used |
| dead centre of 8 points | `centreReach` | `ColorVaultsPicking.swift:249` | not lifted: one constant; the rule is `RingTwist.usable(at:touchRadius:)` |
| merged blocker mesh | `func blockerMesh` | `ColorVaultsPicking.swift:370` | lift L4 (ruling O3), Color Vaults adopts |
| coded pieces | `static func pieces(` | `ColorVaultsPicking.swift:338`; Polar Waveglass has a like-named one, `PolarWaveglassPicking.swift:363` | lift L4 (ruling O3), Color Vaults adopts |
| input view shell | `SceneInteractionView<` | VisualCoreUI | used |
| drawn-state pacer | `DrawnStatePacer` | nothing in the sources | R03-G18-06 builds it |
| highlight rule in a twin | `func highlightRole` | one per game | not lifted: the role table is the game's; cap, strength and white rule are shared calls |

## Project Structure

### Documentation

```text
specs/r03-g17-06-touch-and-spatial-interaction/
  spec.md, checklists/requirements.md
  plan.md, research.md, data-model.md, quickstart.md, contracts/interaction.md, contracts/shared.md
  tasks.md      (/speckit-tasks)
```

### Files, one writer each

`PO/` is `Packages/ExperiencesRound03/PhotonOrchard/`, `CV/` is `Packages/ExperiencesRound03/ColorVaults/`, `VCS/` is
`Packages/VisualCore/Sources/VisualCoreScenes/`, `VCT/` is `Packages/VisualCore/Tests/VisualCoreScenesTests/`.

| File | State | Writer | Work |
|---|---|---|---|
| `VCS/Pickable+Slices.swift`, `VCT/PickableSlicesTests.swift` | new | A | L2, L4 `Pickable.coded` and their tests |
| `VCS/Mesh+MergedOrFirst.swift`, `VCT/MeshMergedOrFirstTests.swift` | new | A | L4 `Mesh.mergedOrFirst` and its tests |
| `VCS/TwistControlSession.swift`, `VCT/TwistControlSessionTests.swift` | edit | A | L5 `endForCommand()` and its tests |
| `<G>/Scene/<G>InputMap.swift` and `<G>/SceneTests/<G>InteractionTests.swift` under `Packages/ExperiencesRound03/`, `<G>` = PrismSymphony, PhasePrism, PolarWaveglass, BesselFountain, HarmonicArchipelago, GradientLocksmith, RippleClockwork, HarmonicHelix (contracts/shared.md, L5) | edit | H | repair commit: undo during a sweep. The input maps of Ripple Clockwork and Harmonic Helix only when their test fails |
| `docs/apps/<game>/package-manifest.json` of the same eight games | rewrite by its script | lead | repair commit: each manifest lists the test file too, so it goes stale by the test alone |
| `VCS/TwistInputSettings.swift`, `VCT/TwistInputSettingsTests.swift` | new | A | L3 and its tests |
| `CV/Scene/ColorVaultsPicking.swift`, `CV/Scene/ColorVaultsInputMap.swift`, one test in `CV/SceneTests/ColorVaultsInteractionTests.swift` | edit | lead | adoption |
| `PO/Scene/PhotonOrchardPicking.swift` | new | B | pickables, pick, ring, target |
| `PO/Scene/PhotonOrchardInteraction.swift` | new | B | controller, outputs, drawn state |
| `PO/Scene/PhotonOrchardInputMap.swift` | new | C | keys, elements, readings, texts, settings aliases, `command`, `accessibility` |
| `PO/Scene/OrchardShading.swift` | edit | lead | `highlightRole`, `highlighted` |
| `PO/SceneTests/PhotonOrchardInteractionTests.swift`, `PO/SceneTests/Fixtures/interaction-transcripts.json` | new | D | 38 transcripts, picking, readings, parity, refusals, digest. The lead adds the JSON file without transcripts at setup, because the manifest names its folder |
| `PO/SceneTests/PhotonOrchardHighlightTwinTests.swift` | new | E | twin rules |
| `PO/SceneTests/PhotonOrchardPacingTests.swift` | new | D | SC-008 on the host; waits for the pacer |
| `PO/SceneTests/PhotonOrchardInputPlanProbe.swift` | temporary | lead | probe of research D0; never committed |
| `PO/Experience/PhotonOrchardShaders.swift` | edit | F | variants 10 … 13 |
| `PO/Experience/PhotonOrchardLitDrawing.swift`, `PO/Experience/PhotonOrchardGeometryDrawing.swift` | edit | F | camera, order, highlight |
| `PO/Experience/PhotonOrchardInputView.swift` | new | G | adapter |
| `PO/ExperienceTests/PhotonOrchardInputTests.swift` | new | H | view, keys, elements, camera order, nine stills |
| `PO/ExperienceTests/PhotonOrchardHighlightParityTests.swift` | new | H | GPU against twin, uniform counts, unselected frame |
| `PO/ExperienceTests/PhotonOrchardPacingFlashTests.swift` | new | H | SC-008 flash count; waits for the pacer |
| `Packages/ExperiencesRound03/Package.swift` | edit | lead | VisualCoreUI (iOS) for the experience target and its tests; `resources: [.copy("Fixtures")]` for the scene tests |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | edit | lead | baseline; lift rows |
| `docs/apps/photon-orchard/stills-input/ios27/` | new | lead | nine PNGs and `SHA256SUMS` |
| `.github/workflows/ci.yml` | edit only by §CI groups | lead | group of Photon Orchard |
| `README.md`, `docs/automatedtesting.md` | edit | lead | row, date, test entry |

The probe, the two pacing files, `PhotonOrchardGeometryDrawing.swift` and the three VisualCore test files are not in the
spec's list of proposed files. Agents write in scratch copies and hand files over; only the lead installs, builds,
ticks and commits.

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ─▶ PhotonOrchardInputView : SceneInteractionView
        │ PointerEvent / OrchardKeyCommand / ControlAction
        ▼
PhotonOrchardInteraction ── first began ──▶ PhotonOrchardPicking.pick ─▶ ScenePicker.touchHit
        │                                     │ prism 100+k, fruit 200+i, lantern 300+e, leaf 400+l,
        │                                     │ blocker 900, ground 901 (only with the eye below its top)
        │                                     ▼
        │                                   target: prism turnable → .control(limit 1, ring | nil)
        │                                           prism pinned   → .control(limit 0)
        │                                           fruit, lantern, leaf → .selectable; ground → .empty
        ▼
TwistControlSession (shared): arbiter, orbit, ring travel, count clamped to ±1
        ▼
pending(k, c) ─▶ previewSetting = PhotonOrchardField.turned
commit(k, c)  ─▶ SteppedCommit.unitStep ─▶ .turn(prism: "p<k>", direction: c, tick:) ─▶ PhotonOrchardPlay.apply
        ▼                 a command first ends a running sweep (discardPending, makeInert)
drawnState(play) ─▶ DrawnStatePacer (caller) ─▶ drawing.update(setting:), drawing.setHighlight(_:gain:)
camera ─────────── every frame, never paced ─▶ drawing.camera ─▶ order of the prism bodies
drawing.litContent (the drawn snapshot) ─▶ PhotonOrchardInputView.update ─▶ picking and element frames
```

**Package graph** (new edges only): `PhotonOrchardExperience` → VisualCoreUI (iOS), and the same for its tests. Every
other dependency exists. VisualCoreScenes gains no import.

## Decisions (ADRs)

| # | Decision | Rejected | Where |
|---|---|---|---|
| A1 | The ring's least extent is 8 points, not the touch radius | 22 points: only 6 of 180 rings on a phone would qualify (model) | research D1 |
| A2 | The ground joins the pick list only when the eye is below its top | the ground always in the list: `touchHit` returns a surface hit first, so the 22-point reach would never run | D2 |
| A3 | A highlight is drawn by extra variant copies of a whole class, chosen by the draw order | moving one body to a variant class: it leaves the far-to-near order, which holds only inside one class | D4 |
| A4 | The camera is a property of the drawing; the order is renewed when it differs | sorting in every `drawLit`: a second place for the rule, and work on every still frame | D3 |
| A5 | The highlight is a second function on the result of `colour(…)` | a new parameter inside `colour`: every recorded value would pass through edited code | D5 |
| A6 | L3 carries the game as a type parameter | a shared error without a reason code; a stored code in each value | shared.md |
| A7 | Pacing stands outside the controller and the drawing | a pacer in the controller would delay texts and actions | D6 |

## Where the drawing changes

`PO/Experience/PhotonOrchardLitDrawing.swift`, line numbers at `a530b478a`:

| Line | Today | Change |
|---|---|---|
| 72 | `struct OrchardLitKey` | `var variant: Bool = false` |
| 185 | `translucentClasses = OrchardProgram.translucent` | union with class 11 |
| 361 … 389 | the list is built and handed once | the list is kept; variant copies are added for the kinds in `variantKinds` |
| 380 | `eye` from the authored camera | `(camera ?? authored).eye` |
| 392 | `fallback?.update(snapshot)` | also passes the camera |
| 407 | `unlitDrawing()` makes the flat drawing from the snapshot | it also gets the camera; the `camera` setter passes every change on to `fallback` |
| 396 | `classOrder()` returns `OrchardProgram.drawOrder` | each class with a highlighted object is replaced by its variant |
| 421 | `drawLit` takes the authored camera | `camera ?? authored`, for the matrices, the eye and the backdrop centre |
| 433 | per-part uniforms | a variant class also gets `HighlightUniforms.set` |

**Bit-identity with nil camera and no selection.** `camera ?? authored` is the same value from the same call. The
handed list, the class order, the program texts 0 … 8 and the uniform writes are those of R03-G17-05, because
`variantKinds` is empty until the first highlight. After a deselection the variant copies stay built but no class in
the order names them, and `LitPartDrawing` draws only named classes.

## Context lifecycle and renderer isolation

- The pure layer imports no UIKit and no GL. The controller is a value and can be copied and replayed.
- `camera` and `setHighlight` change CPU state only. Variant renderers are built by the next `sync` and released with
  all others; after `releaseGPU`, a memory warning or a new context the next highlight builds them again.
- A selection change retires no renderer, so `retiredLimit` (16) is never approached by selecting. The first highlight
  of a kind compiles one program (a prism: two) and builds that kind's copies; this can cost one slow frame.
- Every event, tick and frame index comes from the caller. No timer, no task, no stored closure.

## Commands during a touch

`TwistControlGesture` keeps the travel of a sweep itself. Dropping only the pending turn is therefore not enough: the
release would still give `.commit`. `TwistControlSession` and `TwistTouchHandling` call `makeInert()` only for input of
another level and offer no command path. The controller does it itself: `command` and `accessibility` begin with
`session.endForCommand()` (lift L5), which discards the pending turn and calls `makeInert()`. `makeInert()` ends a press
on an object and a sweep and leaves a camera drag and a pinch alone. The next touch-down starts normally.

## Numeric stability

- **Sense.** `RingTwist.travel` is positive counter-clockwise about its axis. (1, 1, 1) faces the authored eye
  (17.9° off; model), so +1 is counter-clockwise on screen; from the opposite side the sign turns with the view.
- **Extent.** Least extent 9.92 points over 540 prism and window pairs (model), so 8 leaves a margin of 1.9.
- **Half step.** 12 points of arc arm ±1. A sixth of a turn at 40 points from the centre is 41.9 points (model).
- **Order.** `bodyOrder` compares squared distances; equal distances keep the index order, so a mirror view cannot
  flicker. Only a changed order is handed over.
- **Strength 0** returns the plain colour itself, not a recomputed one.
- **Codes** are compared as integers after rounding (`VertexCode`, scale 16; at most 2 · 5 + 1 = 11).

## Fail-closed paths

| Failure | Result |
|---|---|
| codes of the emitters or fruits part failed | one object in the level: the part is that object; otherwise blocker 900; no highlight for it |
| codes of a prism part failed | still prism k as a whole; highlighted as a whole |
| foliage triangles not divisible by the leaf count | the foliage part joins blocker 900 |
| both merged parts fail | one merged mesh under 900 (ids stay unique) |
| `ScenePicker` refuses the query | `.none`; no action |
| snapshot or play of another level | selection and pending turn cleared; parts only block |
| setting refused | typed error `r3-g17.input`; the caller uses `.standard` |
| camera not finite | the drawing uses the authored camera |
| lit path fell back | flat picture with the same camera; no highlight; play goes on |
| pacer given a lower frame index | the drawn state stays; the 10 frames count afresh from the lower number (contract of R03-G18-06, L1) |
| pacer given the same frame index | no time has passed; the drawn state stays |

## Memory budget

One snapshot reference, one session, one orbit, one pick list and one drawn state. The pick list holds at most 35
meshes, but `Mesh.subMesh(triangles:)` replaces only the index list, so the pieces of a part share its vertex arrays
(copy on write) and together hold its indices once. The probe prints the index bytes against the spec's 1 MB. On the
GPU, the variant copies add at most one more copy of the emitters, fruits, bodies and pointers; `gpuParts` reports it.

## Pre-mortem: Chromatic logic visual complexity

| # | It failed because | Early test |
|---|---|---|
| 1 | a selected prism blended in the wrong order behind another body | parity test on po-081: the frame with prism k at strength 1e-9 differs by at most 1/255 from the unselected one |
| 2 | the unselected picture changed by one byte after the shader edit | the five lit stills against `stills-lit/ios27/SHA256SUMS`, run first in the simulator pass |
| 3 | a selected ripe crystal of hue 2 … 6 looks unselected (model, fruit glow 1.0: 65 of 5,664 samples at gain 0.5, 1,208 at gain 1.0; at glow 0.8 and gain 1.0 hues 2 … 6) | twin test per hue at both gains and fruit glow 0.8, 1.0 and 1.2; ruling O1 |
| 4 | the capped highlight (0.40) passes the glow's soft start (0.275) and the object gets a halo | twin parity is measured without glow; a still per kind is looked at |
| 5 | the 22-point reach never answers because a surface behind takes the touch | the 64-point lattice of SC-002 on po-001: 38 of 64 points must be answered by the reach (model) |
| 6 | a turn after an orbit goes the "wrong" way | the `opposite` transcript: +1 follows the pointer's own path |
| 7 | the pacer lands late or with another meaning | its two test files are separate; everything else closes without them |
| 8 | Color Vaults is edited by R03-G16-09 at the same time | the adoption is one short commit; `<base>` is compared before the install |
| 9 | undo during a sweep ends the preview, and the release still turns the prism | the `interrupted` transcript with undo: no turn is sent |
| 10 | a touch meets a picture that still waits for its 10 frames | host test: a touch-down with the drawn snapshot and a newer play picks by the drawn one and reads by the play |

**Risks handed on**: the shift clue without colour (R03-G17-07); `qualityTiers` 4 (R03-G17-08); drawing the cues, the
buttons, the pacer in the frame loop and over a level change, the frame index at 60 per second and Increase Contrast
(R03-G17-10); iOS 26.5 (X-R03-G17); touch latency and real
finger sizes (device campaign, prepared but disabled).

## The VisualCore commit of this gate

Ruling O4 (lead, 2026-12-27): this gate makes its own VisualCore commit with L2 … L5 and does not wait for
R03-G18-06. The API check and the two reference chunks took under two minutes together in R03-G17-05, so a common
window would save less than the waiting costs. The lead alone writes `docs/api/visualcore-public-api.txt` and
`Packages/VisualCore/README.md`; two gates never have a VisualCore change open at the same time. The baseline is
written only after the lift tests and `ColorVaultsInteractionTests` are green on that tree.

**Push time.** The VisualCore commit is pushed after the two reference chunks, and the commit of the iOS layer after the
first exit 0 of `sim-build-27`: a broken shared or iOS commit must not reach `main`. A push takes every earlier commit
along, so nothing is pushed in between, by any gate.

## Simulator route

1. Commit. `git archive HEAD` into `<export>`, outside the Documents folder.
2. Clone the ANGLE frameworks into the export (`External/projectm-ios/Build/ANGLEFrameworks`).
3. `sim-build-27`, cold, once. Then `sim-27-lit` **without** the stills switch, because
   `PhotonOrchardLitStillTests` writes to the same folder variable as the new tests.
4. Set `TEST_RUNNER_VC_WRITE_STILLS` in the shell to the export's `stills-input/ios27` folder; run `sim-27`.
5. Copy the nine PNGs, write `SHA256SUMS`, run `stills-copy-equal`.
6. `<clone>` serves reference chunk 2. It is an APFS clone of the working tree (`cp -c -R`) outside the Documents
   folder: a `git archive` export leaves the submodule `External/projectm-ios` empty.

Matrix: iOS 27.2 phone here; iOS 26.5 and still comparison (≤ 2/255) at X-R03-G17; devices never in this gate.

## Run-checks

Each is `python3 scripts/migration_ledger.py run-check --gate R03-G17-06 --name <name> -- <argv>`, with
`--timeout 540`, or 900 for the script tests. Reruns take `-r2`, `-r3`. `<base>` is `a530b478a`, the
commit at which the sources were read. Two rows must fail: `cv-undo-red` and `repair-red` run a new test before its
repair and stay on record as failed attempts.

| Name | Argv | Proves |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/ExperiencesRound03/Package.swift Packages/ExperiencesRound03/PrismSymphony Packages/ExperiencesRound03/PhasePrism Packages/ExperiencesRound03/PolarWaveglass Packages/ExperiencesRound03/BesselFountain Packages/ExperiencesRound03/HarmonicArchipelago Packages/ExperiencesRound03/GradientLocksmith Packages/ExperiencesRound03/RippleClockwork Packages/ExperiencesRound03/HarmonicHelix Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources docs/api` | nothing moved since the plan was installed |
| `api-before` | `python3 scripts/check_public_api.py` | baseline matches; count noted |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1706-po-api-before.txt --update` | game count before |
| `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | manifest edit builds |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardInputPlanProbe` | real-mesh figures of research D0 |
| `baseline-2` | `git diff --exit-code --stat <base> HEAD -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources Packages/VisualCore/Tests/VisualCoreScenesTests docs/api ':(exclude)Packages/ExperiencesRound03/PhotonOrchard/SceneTests/Fixtures'` | no commit since `<base>` moved a file that the lifts or the adoption rest on; this gate's own starter fixture is left out |
| `visualcore-lift` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'PickableSlicesTests\|TwistInputSettingsTests\|MeshMergedOrFirstTests\|TwistControlSessionTests'` | L2 … L5 |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression; object count read |
| `cv-undo-red` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease` | **must fail**: only the new Color Vaults test exists then |
| `cv-adopt-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInteractionTests` | digest `90414106…0c7a29` unchanged |
| `cv-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsInteractionTests.swift 48 48` | the pin line itself is untouched |
| `cv-no-copy` | `git grep --no-index -L -F -e "struct VaultInputSettings" -e "enum VaultInputError" -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsInputMap.swift` | the copy is gone |
| `cv-no-copy-picking` | `git grep --no-index -L -F -e "func blockerMesh" -e "mesh.subMesh(triangles: slice" -e "PickShape.codedMesh(coded" -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsPicking.swift` | the picking copies of L2 and L4 are gone |
| `api-update` | `python3 scripts/check_public_api.py --update` | only the lifts' lines are added |
| `api` | `python3 scripts/check_public_api.py` | baseline equal, 0 undocumented |
| `documented-api-scenes` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | `///` on every declaration |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | steps 1 … 3 |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | steps 4 … 7 |
| `visualcore-tests` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | no scene test regressed |
| `repair-red` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease` | **must fail** in six games; decides Ripple Clockwork and Harmonic Helix; Color Vaults passes; 9 tests |
| `repair-green` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease` | 9 of 9 |
| `repair-scenes-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelixSceneTests\|PrismSymphonySceneTests\|RippleClockworkSceneTests'` | CI group b; pins unchanged |
| `repair-scenes-2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrismSceneTests\|PolarWaveglassSceneTests'` | CI groups c and d; pins unchanged |
| `repair-scenes-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountainSceneTests\|HarmonicArchipelagoSceneTests\|GradientLocksmithSceneTests'` | CI group a; pins unchanged |
| `repair-pin-prism-symphony` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyInteractionTests.swift 51 51` | the pin line is untouched |
| `repair-pin-phase-prism` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismInteractionTests.swift 88 88` | the pin line is untouched |
| `repair-pin-polar-waveglass` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassInteractionTests.swift 86 86` | the pin line is untouched |
| `repair-pin-bessel-fountain` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainInteractionTests.swift 85 85` | the pin line is untouched |
| `repair-pin-harmonic-archipelago` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoInteractionTests.swift 105 105` | the pin line is untouched |
| `repair-pin-gradient-locksmith` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift 109 109` | the pin line is untouched |
| `repair-pin-ripple-clockwork` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkInteractionTests.swift 50 50` | the pin line is untouched |
| `repair-pin-harmonic-helix` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/HarmonicHelix/SceneTests/HarmonicHelixInteractionTests.swift 40 40` | the pin line is untouched |
| `repair-manifest-write-<game>` | `python3 scripts/check_package_manifest.py --experience <id> --write`, `<id>` in turn `r03-g03.prism-symphony`, `r03-g08.phase-prism`, `r03-g09.polar-waveglass`, `r03-g07.bessel-fountain`, `r03-g04.harmonic-archipelago`, `r03-g06.gradient-locksmith`, `r03-g02.ripple-clockwork`, `r03-g01.harmonic-helix` | eight rows; only the edited files' hashes change |
| `repair-manifest-<game>` | `python3 scripts/check_package_manifest.py --experience <id>`, the same eight ids | eight rows; `PASS` |
| `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardHighlightTwinTests` | SC-007 on the CPU |
| `look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLookPinTests` | look digest `a0113e2c…1b044b` unchanged |
| `scene-pin-lines` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` | five scene digests untouched |
| `interaction-host-1`, `-2`, `-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardInteractionTests` | SC-001 … SC-006; runs 1 and 2 agree on the digest, run 3 asserts the pin |
| `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` | the whole scene bundle |
| `pacing-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPacingTests` | SC-008 on the host (after the pacer) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in host-compiled files; object count read. iOS files are first compiled by `sim-build-27` |
| `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target PhotonOrchardScene` | release compiles |
| `no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift` | no shared GLSL function is redefined |
| `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | cold build of the export; the first compile of the iOS files |
| `sim-27-lit` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardLitStillTests PhotonOrchardExperienceTests/PhotonOrchardLookParityTests --result-name r03g1706-sim-27-lit` | the R03-G17-05 picture and parity are unchanged |
| `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardSceneTests/PhotonOrchardInteractionTests PhotonOrchardExperienceTests/PhotonOrchardInputTests PhotonOrchardExperienceTests/PhotonOrchardHighlightParityTests --result-name r03g1706-sim-27` | transcripts, view, order after an orbit, the camera of a fallback made after an orbit, parity, uniform counts, stills |
| `sim-27-pacing` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardPacingFlashTests --result-name r03g1706-sim-27-pacing` | at most 3 flashes (after the pacer; joins `sim-27` when it is there in time) |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/photon-orchard/stills-input/ios27 --b <export>/docs/apps/photon-orchard/stills-input/ios27 --ids po-001-prism po-001-fruit po-001-preview po-041-prism po-041-fruit po-041-preview po-081-prism po-081-fruit po-081-preview --limit 0` | the committed PNGs are the rendered ones |
| `lit-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/photon-orchard/stills docs/apps/photon-orchard/stills-lit` | recorded stills untouched |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1706-po-api.txt --update` | 0 undocumented; growth equals the contract |
| `documented-api-po-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhotonOrchard/Scene` | `///` everywhere |
| `documented-api-po-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhotonOrchard/Experience` | the same |
| `documented-api-cv-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Scene` | the same after the adoption |
| `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|SnowflakeFoundry\|GeodeLocksmith'` | time of group a, alone; filter re-read from ci.yml |
| `ci-mirror-f` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults` | every Color Vaults host suite after the adoption |
| `docs` | `python3 scripts/validate_docs.py` | links and tables |
| `docs-r2` | `python3 scripts/validate_docs.py` | the same after the reconciled documents and the hand-over |
| `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | scripts, alone |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | scripts, alone |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | scripts, alone |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | the CI state, or the stated deferral |
| `catalog` | `python3 scripts/build_catalog.py --check` | last, after any index build |

The quotes only keep the shell from reading the pattern; the argument itself has none. `\|` in this table is a plain
`|`.

## CI groups

| Group | Last measured | Effect of this gate |
|---|---|---|
| a (holds Photon Orchard) | 336 s idle, 397 s on a loaded machine (2026-12-27) | + the new host suites, target 30 s: about 370 s idle (estimate) |
| f (Color Vaults) | 104 s | unchanged number of tests |

- The repair adds one to three short host tests to each of eight games (groups a, b, c and d); no group is measured
  again for them except a, which its mirror covers.
- Photon Orchard **stays in group a**. The mirror runs alone on the final tree.
- Above 432 s: it is measured once more on an idle machine and the value is written into `docs/automatedtesting.md`.
- Above 459 s: Photon Orchard moves to a new group with the next free letter, before the push.
- Snowflake Foundry leaves for group h in R03-G24-04, which gives group a more room. This gate does not wait for it and
  does not edit ci.yml unless the 459 s line is passed.

## Order of work

| Step | Work | Needs the pacer |
|---|---|---|
| 1 | `baseline`, `api-before`, `documented-decls-before`; manifest edit with the empty fixture file, `host-build`; probe, results into research D0, probe deleted | no |
| 2 | own commit (ruling O4): L2 … L5, tests, adoption, `cv-*`, API rows, reference rows, `visualcore-tests`; one commit, one push | no |
| 2b | own repair commit after the VisualCore commit: eight recorded twist games; `repair-red`, the input maps, `repair-green`, `repair-scenes-*`, `repair-pin-*`, `repair-manifest-*`; it waits for nothing else (its push follows step 2's), and only the mirrors and the record of step 8 wait for it | no |
| 3 | `OrchardShading` highlight, twin tests, `look-*` | no |
| 4 | picking, controller, map, transcripts; `interaction-host-*`, `host-scene-all` | no |
| 5 | shader variants, drawing, input view; scans, `release-build` | no |
| 6 | `PhotonOrchardPacingTests`, `PhotonOrchardPacingFlashTests`; `pacing-host` | **yes** |
| 7 | export, `sim-build-27`, `sim-27-lit`, `sim-27`, `sim-27-pacing`, stills | only `sim-27-pacing` |
| 8 | CI mirrors, docs, script tests, `ci-read`, converge, catalog, record | the record does: SC-008 is a success criterion |

Steps 3 and 4 run in parallel after 2; drafts of steps 3 … 6 can be written against the contracts at once. If the pacer
is not in HEAD at step 7, the export is refreshed later and only `sim-27-pacing` is run again, after a build.

## Implementation split

| Agent | Files |
|---|---|
| A | L2, L3, L4, L5 and their tests |
| B | picking, controller |
| C | input map |
| D | host transcripts, fixtures, pacing test |
| E | twin tests |
| F | shaders, both drawings |
| G | input view |
| H | the three simulator test files; the input map and the interaction suite of the eight repaired games |

Eight agents, one writer per file, no commits, pushes or heavy builds by agents.

## Complexity Tracking

| Item | Why it is needed | Simpler way rejected |
|---|---|---|
| lifts inside a game gate | rule 13: the second caller appears here | a copy that lives until a later gate |
| variant copies of parts | bit-identity without a selection and correct blending with one | one more uniform in the recorded programs: their text and compiled code would change for every frame |
| type parameter in L3 | the reason code belongs to the game | see contracts/shared.md |

## Rulings of the lead (2026-12-27)

- **O1, ripe crystal**: the shared rule stays. Samples are judged as Color Vaults does. The exceptions are pinned by
  hue, gain (0.5 and 1.0) and fruit glow (0.8, 1.0 and 1.2): hues 2 … 6. The badge above the crystal always rises and
  the reading is announced, so the selection is never
  carried by the crystal alone. Rejected: dimming the ripe crystal, which would make a selected one look less ripe.
- **O2, fallback camera**: `PhotonOrchardGeometryDrawing.swift` gets the camera too; otherwise a fallback after an orbit
  shows another view than the picker uses.
- **O3, coded pieces and blocker mesh**: lifted as L4 (`Pickable.coded`, `Mesh.mergedOrFirst`), because rule 13 forbids
  the second copy; Color Vaults adopts them in the same commit. Rejected: the same code in other words.
- **O4, window**: each gate makes its own VisualCore commit, see above.
