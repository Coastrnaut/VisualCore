# Implementation Plan: R03-G16-06 — Color Vaults: Touch and spatial interaction

**Branch**: `r03-g16-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-26 |
**Spec**: [spec.md](spec.md)

**Input**: the clarified spec (session 2026-12-26, five answers) and the archived `/speckit-plan` prompt of R03-G16-06
(`python3 scripts/planning_index.py prompt --feature R03-G16-06 --stage plan --override`) with its canonical
overrides: experience R03-G16 inside the single app (ADR-0009, Auto-Creator.md §21), premium through the shared
purchase controller, no device work before ImplementationLock-100, ids FR-R03G1606-###, SC-R03G1606-###,
T-R03G1606-###.

## Summary

The feature has four parts and adds no target.

- **One lift first (owner reuse ruling 2026-12-03; research D8).**
  - The copy check against Polar Waveglass's interaction (R03-G09-06, the closest model) and the six other
    twist-control consumers found one piece Color Vaults would copy: Polar Waveglass's per-snapshot pick cache
    (`PickCache`, `cutPickables`) and its "every part blocks" list (`wholePickables`).
  - They move into VisualCoreScenes as `ScenePickCache<Key>` with `pickables(for:make:)` and the static
    `Pickable.wholeMeshes(_:)` (lift L1, new file `ScenePickCache.swift`).
  - Polar Waveglass adopts L1, with its pinned interaction digest (`7205d0a3…ac53`), scene, look and still pins
    unchanged.
- **Color Vaults pure layer (`ColorVaultsScene`).** Three new files:
  - `ColorVaultsPicking`: one pickable per gate part, per room floor, light tube and beacon (code split of the
    R03-G16-05 part codes), and per clash bar; the gate ring twist; touch targets; element pickables;
  - `ColorVaultsInteraction`: the controller on the shared `TwistControlSession<VaultControl>` /
    `TwistTouchHandling`, selection, the pending turn, the commit mapping through `SteppedCommit.unitStep`, the preview
    setting (`ColorVaultsField.turned`), camera and feedback;
  - `ColorVaultsInputMap`: key bindings, accessibility controls, readings, refusal and commit texts, settings.

  `VaultShading` gains the highlight term (`highlight:`, default 0, bit-equal at 0).
- **Color Vaults iOS layer (`ColorVaultsExperience`).**
  - `ColorVaultsInputView` on the shared `SceneInteractionView` (VisualCoreUI).
  - The lit drawing's highlight variants: classes 6 (vault), 7 (gate) and 8 (targets) under `#define CV_HIGHLIGHT`,
    with `setHighlight(_:gain:)`. Classes 0 … 5 keep their R03-G16-05 sources byte for byte.
- **Evidence.** Host transcripts and pins, one iOS 27.2 simulator pass (adapter, highlight parity, input stills, lit
  stills unchanged) run from a `git archive` export outside ~/Documents, the reference regression in two chunks
  (VisualCore changes), docs, script tests, CI group d, converge, catalog last.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). The highlight variants are GLSL ES 3.00 with no `#version` in
  the sources (the shared preamble adds it) and no extension.
- **Dependencies (read 2026-12-26 at HEAD `cf56bf6a7`; every name below was found by grep):**
  - VisualCoreScenes already has, unchanged:
    - `TwistControlGesture`, `TwistTarget`, `TwistGestureEvent`, `TwistGestureOutput` (+`startsTwist(at:)`),
      `TwistControlSession` (+`reframe(framer:viewport:)`, `resetView()`), `TwistTouchHandling`, `TwistTouchOutput`,
      `TwistPendingTurn`;
    - `ScenePicker` (`touchHit` with the mesh fallback, `maxPickables` 4,096, `minimumTouchRadius` 22),
      `Pickable`, `PickShape` (`.mesh`, `.box`, `.capsule`, `.tube`), `PickShape.codedMesh(_:codes:scale:)`,
      `PickShape.codedBox(_:codes:scale:)`, `PickShape.curve(_:closed:radius:)`;
    - `BoundedOrbit`, `SphereFramer`, `SphereFraming`, `CameraGestureMap.standard`,
      `GestureDeclaration.sceneDefaults`;
    - `RingTwist` (camera form `init?(centre:axis:radius:camera:viewport:minimumExtent:)`,
      `usable(at:touchRadius:)`), `SteppedDrag`, `SteppedCommit` (`resolve`, `wrap`, `unitStep`), `SceneNearest`,
      `SceneSelectionCycle`, `SceneInputRanges` (+`firstRefusal`);
    - `SceneKeyInput`, `SceneKeyModifiers`, `SceneKeyBinding`, `SceneHistoryCommand`, `SceneHistoryCommandMap`,
      `SceneAnnouncements` (+`levelEnded(failed:)`, `signed`), `ObjectControl`, `ControlAction`, `SceneElement`
      (+`grown(minimum:viewport:)`);
    - `SelectionHighlight` (`strength`, `raisedCap`, `covered`), `VertexCode.triangles(of:codes:scale:)`,
      `VertexCode.bounds(of:codes:scale:)`, `Mesh.subMesh(triangles:)`, `PointerEvent`, and the input-test kit
      (`SceneInputTestKit.swift`, `SceneTestGeometry`).

    It gains L1 (`ScenePickCache`).
  - VisualCoreShaderSource has `LitShading.saturatedIfWhite(_:role:)` (`vc/saturate.glsl`).
  - VisualCoreRendering has `HighlightUniforms.set(_:strength:codes:)` with `vc_highlightCoveredRange`
    (`vc/highlight.glsl`), `LitPartDrawing`, `CodedPartCache`.
  - VisualCoreUI has `SceneInteractionView<Driver: SceneInteractionDriving>`, `SceneInputHost`, `SceneInputBridge`,
    `TwistSelectionOutput`, `TwistSelectionState`, `projectedElements(controls:framing:)`.
  - Color Vaults (committed, R03-G16-01 … 05): `ColorVaultsPlay.apply(_:)`, `ColorVaultsAction`, `ActionRejected`
    (`Reason`, `Cue`), `ColorVaultsField` (`turned`, `readout`, `judge`, `describe`, `gateID`, `control(_:id:)`),
    `DialTurn` and `HueStep` (VisualCoreMath), `ColorVaultsReplay.digest`, `ColorVaultsSceneCompiler` (`layout`,
    `hueAngle`, `camera`), `VaultSceneSnapshot`, `VaultSceneCache`, `VaultPartCodes` (`scale` 16, `pointerCode` 12,
    `codedParts`), `VaultStateUniforms`, `VaultShading`, `ColorVaultsShaders`, `ColorVaultsLitDrawing`
    (`update(setting:)`).
  - `ColorVaultsScene` already links VisualCoreScenes and VisualCoreMath; nothing to add.
  - `ColorVaultsExperience` and `ColorVaultsExperienceTests` gain `VisualCoreUI` (iOS only), as Polar Waveglass's did.
  - `ColorVaultsSceneTests` gains a resource folder, `Fixtures`.
- **Storage:** none. Selection, pending turn and camera are never persisted (FR-R03G1606-006).
- **Host testing (SwiftPM):**
  - `swift test --package-path Packages/VisualCore --filter ScenePickCacheTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInteractionTests` (and the twin, pin
    and adopter suites of the evidence table);
  - the CI group d mirror (`SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults`), alone.
- **Simulator testing:** one pass on iOS 27.2 (`sim-27.2`) through `scripts/xcodebuild_package.py`, run from a
  `git archive` export of the committed HEAD outside ~/Documents (the environment fact of 2026-12-26: simulator
  processes block in `open()` under ~/Documents; the route R04-F03 recorded as "As run (2026-12-26)"). The export's
  own script is invoked by a relative path from the repository (see §Simulator route). iOS 26.5 is not run in this
  gate (CLAUDE.md rule 7, faster gates: iOS 26 at X gates); see open point O3 for the spec's two-runtime wording.
- **Target platforms:** iOS 26+. The pure layers build and test on the macOS host; the iOS files compile to nothing
  there (`#if os(iOS)`).
- **Performance goals:**
  - one pick per touch-down over at most 66 pickables (12 floors, 11 gates, 11 tubes, 11 beacons, 21 clash bars;
    `ScenePicker.maxPickables` 4,096), cut once per snapshot (L1 cache), and O(1) other work per moved event;
  - one `ColorVaultsField.turned`, one `judge` and one cached snapshot per change of the pending count;
  - a preview change rebuilds at most the turned gate's subtree gate meshes at hues not cached, the lights and the
    clashes, through the drawing's own `VaultSceneCache`;
  - latency and feel are measured on devices only (after ImplementationLock-100).
- **Constraints:** one action per gesture, key press or adjustment; deterministic transcripts and no clock reads in
  the pure layers; one writer per file; shared pieces with `///` docs, tests and an API baseline update.
- **Memory budget:**
  - one snapshot reference, one session (arbiter, orbit, phase), one framer: under 1 MB;
  - at most 66 pickables: index copies only for the code-split floors, tubes and beacons (vertex arrays shared
    copy-on-write with the coded parts), whole meshes for gates, one capsule slice per clash bar; under 0.3 MB at
    tier 0 (estimate, measured by the planning probe, research D0);
  - the preview reuses the drawing's cache (the R03-G16-05 budget: at most 256 gate meshes per row);
  - at most three highlight variant programs, built on first use.
- **XcodeGen:** unchanged. The app links Color Vaults only at X-R03-G16; no `project.yml`, scheme or target change.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, sweep feel, VoiceOver and
  hardware keyboards on D1–D3 come after ImplementationLock-100 (task tagged [device]).
- **Fixture format:** research D9 (schema 1 JSON, sorted keys, synthetic timestamps, sweeps by intent).

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the highlight is a variant of the existing lit programs on `LitPartDrawing` and the ANGLE path; no second renderer; nothing in `Vendor/angle` or `External/projectm-ios` is touched |
| II App-neutral public API | pass: `ScenePickCache` names no game; game types stay in ExperiencesRound03 |
| II-a Preserve the reference | pass: `reference-1` and `reference-2-x` (seven steps in two chunks) because VisualCoreScenes changes (L1) |
| III GPU lifecycle and thread ownership | pass: the input view owns no GL object; variant programs are made, used and released by the drawing's shared lifecycle on the main actor; `setHighlight` makes no GL call |
| IV Host-testable, test-first | pass: picking, controller, readings, key and accessibility paths, refusals and the shading twin are pure and host-tested; tests are drafted with the code they prove |
| V Implementation before devices | pass: no device step; the [device] task waits for `guard-device` |
| VI Evidence over assertion | pass: every count is a run-check; the interaction digest is pinned after two agreeing host runs; the simulator run is never called device evidence |
| VII Native, accessible UI | pass: keyboard and VoiceOver parity through one command path; readings carry hue numbers and glyph names (`HueStep.name`), never colour alone; Reduce Motion rules for the cues; 44-pt element frames through `SceneElement.grown` |
| VIII Public Apple APIs, privacy | pass: UIKit touches, `UIKeyCommand`, `UIAccessibility` only; no input is recorded or sent |
| IX Bounded untrusted input | pass: settings checked by `SceneInputRanges.firstRefusal` (`r3-g16.input`); non-finite events ignored; ids bounded by the level (≤ 66 pickables, ≤ 23 elements) |
| X Licensing and provenance | pass: code and shader text written for this app; no gesture library, asset or texture |
| XI One app and stable identity | pass: sources in the existing Color Vaults targets; no app target, bundle id, scheme or listing |
| XII One purchase, no advertising | pass: premium entitlement untouched; no ad, analytics or tracking code |
| XIII Code-driven visuals and reuse | pass: the twist flow, picker, orbit, key bindings, announcements, highlight and input view are reused; the one piece the game would copy is lifted and adopted (research D8) |

Re-check after design: unchanged (pass). One complexity item (the lift inside a game gate), below.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g16-06-touch-and-spatial-interaction/
  spec.md, checklists/requirements.md      (specify, clarify; committed)
  plan.md, research.md, data-model.md, quickstart.md, contracts/interaction.md   (this plan)
  tasks.md                                  (/speckit-tasks)
```

### Source code and evidence (repository root; one owner per file)

| File | New / edited | Owner | Work |
|---|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreScenes/ScenePickCache.swift` | new | agent A | L1: `ScenePickCache<Key>`, `Pickable.wholeMeshes(_:)` |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/ScenePickCacheTests.swift` | new | agent A | L1 tests |
| `Packages/ExperiencesRound03/Package.swift` | edited | lead | VisualCoreUI (iOS) for `ColorVaultsExperience` and its tests; `resources: [.copy("Fixtures")]` for `ColorVaultsSceneTests` |
| `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassInteraction.swift` | edited | lead (after A) | L1 adoption: `PickCache`, `cutPickables`, `wholePickables` bodies replaced |
| `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsPicking.swift` | new | agent B (after A) | pickables, ring twist, targets, element pickables |
| `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsInteraction.swift` | new | agent B | controller, output, preview, commit mapping, accepted / rejected |
| `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsInputMap.swift` | new | agent C | bindings, controls, readings, texts, settings, `command` / `accessibility` |
| `Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift` | edited | lead | `highlight:` term, `highlightRole(_:hue:look:)` |
| `Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsInputPlanProbe.swift` | temporary | lead | planning probe (research D0); deleted after its run, never committed |
| `Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsInteractionTests.swift` | new | agent D | transcripts, picking, readings, parity, refusals, replay pin |
| `Packages/ExperiencesRound03/ColorVaults/SceneTests/Fixtures/interaction-transcripts.json` | new | agent D | schema 1 |
| `Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsHighlightTwinTests.swift` | new | agent H | twin cases: bit-equal at 0, rise, hue, near-grey, cap, look digest unchanged |
| `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsInputView.swift` | new | agent E (after B, C) | UIKit adapter, `SceneInteractionDriving` conformance |
| `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift` | edited | agent F (after lead's shading) | variant classes 6 … 8, `CV_HIGHLIGHT` text |
| `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsLitDrawing.swift` | edited | agent F | `setHighlight(_:gain:)`, variant class switch, uniforms |
| `Packages/ExperiencesRound03/ColorVaults/ExperienceTests/ColorVaultsInputTests.swift` | new | agent G | input view, key commands, elements, selection and preview stills |
| `Packages/ExperiencesRound03/ColorVaults/ExperienceTests/ColorVaultsHighlightParityTests.swift` | new | agent G | highlighted gate, floor, beacon within 2/255 of the twin |
| `docs/api/visualcore-public-api.txt` | edited | lead | baseline (+L1 lines) |
| `docs/apps/polar-waveglass/package-manifest.json` | edited | lead | rewritten for the adoption |
| `docs/apps/color-vaults/stills-input/ios27/*.png`, `SHA256SUMS` | new | lead | 9 stills (evidence) |
| `.github/workflows/ci.yml` | edited only if group d passes 459 s | lead | a new group per the R03-G16-05 rule |
| `README.md`, `docs/automatedtesting.md`, `Packages/VisualCore/README.md` | edited | lead | R03-G16 row and date, test entry, the lift |
| `specs/r03-g16-06-touch-and-spatial-interaction/*` | edited | lead | contract and data model to implemented names; tasks ticks |

Agents draft in isolated scratchpad copies and hand each file over as a separate file; the lead installs, builds,
retests, ticks and commits. At most ten agents run at once (eight are planned) and each file has one writer.

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ ColorVaultsInputView : SceneInteractionView<ColorVaultsInteraction>
          │ PointerEvent                      (SceneInputHost: touch ids, focus/resign, element refresh)
          ▼
 ColorVaultsInteraction ─ first began ─▶ ColorVaultsPicking.pick ─▶ ScenePicker.touchHit (shared, nearest in depth)
          │   (TwistTouchHandling)          │ pickables cut once per snapshot (ScenePickCache, L1)
          │                                 │ id → floor c | gate k | tube j → chamber lights[j] |
          │                                 │      beacon t → chamber targets[t] | clash bar b | blocker
          │                                 ▼ target(_:level:play:) → TwistTarget<VaultControl>
          │                                   turnable gate: .control(.gate(k), twist: ring k | nil, limit: 1)
          │                                   pinned gate:   .control(.gate(k), twist: nil, limit: 0)
          │                                   room:  .selectable(.room(c));  clash bar: .selectable(.clash(b))
          │                                   uncoded part with no single owner: .blocker;  nothing: .empty
          ▼
 TwistControlSession<VaultControl> (shared, unchanged): arbiter, BoundedOrbit + CameraGestureMap, SteppedDrag ±1
          ▼ events {select, pending, commit, blocked, discardPending, clearSelection, explain}, camera
   pending(k, c) ─▶ preview = ColorVaultsField.turned(level, play.setting, DialTurn(control: k, direction: c))
   commit(k, c)  ─▶ SteppedCommit.unitStep(current: shift_k, count: c, places: 12) = ±1 and turned ≠ nil
                    ─▶ .turn(gate: "g<k>", direction: c, tick:)
   blocked(k)    ─▶ lockGate + "Gate k is pinned" (no action)
   select(clash) ─▶ clash reading (selection unchanged)
          ▼
   VaultInteractionOutput { ≤ 1 action, selection, pending, cameraChanged, feedback }
          │                                          │
          ▼ caller (presenter at R03-G16-10; tests now) ▼ previewSetting(play)
   ColorVaultsPlay.apply ─▶ outcome ─▶ accepted(_:play:) ─▶ reading / commit text
                         └▶ ActionRejected ─▶ rejected(_:action:play:) ─▶ cue + text (never retried)
          ▼
   ColorVaultsLitDrawing.update(setting: preview ?? play.setting) + setHighlight(selection, gain)
          ─▶ VaultSceneCache (shown tier) ─▶ GL (base classes 0 … 5; variant classes 6 … 8 for the selection)
```

## Package dependency graph

The graph gains no edge inside VisualCore and one new edge per Color Vaults iOS target, marked +:

```text
VisualCoreMath ◀─ VisualCoreScenes (+L1 ScenePickCache) ◀─ VisualCoreRendering (HighlightUniforms, vc/highlight.glsl)
                                                         ◀─ VisualCoreUI (SceneInputHost, SceneInteractionView)
ColorVaultsCore ◀─ ColorVaultsScene ◀─ ColorVaultsExperience ─+▶ VisualCoreUI (iOS only)
                                       ColorVaultsExperienceTests ─+▶ VisualCoreUI (iOS only)
PolarWaveglassScene ─▶ VisualCoreScenes (existing edge; adopts L1)
```

## Context lifecycle and CPU/renderer isolation

- The pure layers hold no GPU objects. Pickables are CPU meshes (index copies) cut once per snapshot.
- The highlight is the shared highlight uniforms per variant draw, with no mesh rebuild. A highlight change moves only
  the highlighted parts' renderers to their variant class (the gate part k, or the vault part and the targets part).
- The preview uses the drawing's existing `update(setting:)`, which follows the R03-G16-05 lifecycle: the snapshot
  comes from its `VaultSceneCache` at the shown tier; only parts whose mesh changed are coded again
  (`CodedPartCache`); renderers are rebuilt lazily on the next frame; memory is released on a memory warning; the
  drawing is rebuilt after a context loss; the flat fallback draws no highlight.
- The input view owns no GL objects. `SceneInputHost` owns only notification tokens, removed when the view leaves its
  window.
- The controller reads only levels, plays and snapshots; it never sees the drawing. The drawing never reads the
  controller; the caller passes the preview setting and the selection.

## Numeric stability

- **Codes.** Vault, gate, lights and targets codes are decoded at scale 16 (codes ≤ 12) and compared as integers after
  rounding (`VertexCode`, as R03-G16-05). Gate parts need no split; the clashes part is never coded.
- **Clash bars.** The clashes part is the merge of one capsule per clashing wall in record order, each with the same
  vertex and triangle count at a detail row. Bar b is the b-th equal slice of the part's triangles
  (`Mesh.subMesh(triangles:)`); a triangle count that is not a multiple of the bar count makes no bar pickables
  (fail closed; research D2).
- **Twist ring.** Centre (x_k, bottom_k, z_k), axis (0, −1, 0), radius 1.08 r_k. The authored-view extent of a
  depth-1 ring is far above the 22-point minimum, a depth-3 ring far below it (research D0 estimate, measured by the
  probe). Below the minimum, or with the touch within the touch radius of the projected centre, travel is screen +x.
- **Sense.** `RingTwist` counts a finger moving anticlockwise about its axis as positive. About −y, a finger moving
  clockwise seen from above (from +y) is anticlockwise about −y, so it counts +1 — the direction in which
  `hueAngle` advances (π/2 − 2π h ÷ 12 decreases with h: clockwise seen from above). Gradient Locksmith's wheels use
  the same axis and rule.
- **Pending count.** `SteppedDrag` rounds half away from zero and clamps to ±1: half a step of travel (12 points at the
  default 24) arms ±1.
- **Highlight strength.** `SelectionHighlight.strength(_:)` is 0 for a non-finite or non-positive gain and min(gain, 1)
  otherwise. Strength 0 takes exactly the unhighlighted path, so the output is bit-equal.
- **Texts.** Hues, shifts, filter starts and widths and chamber numbers are integers; no floating point enters a
  reading.

## Fail-closed paths

| Failure | Result |
|---|---|
| A part's coding failed (`VaultPartCodes.codedParts` reason) | the vault part becomes one pickable for chamber 0; the lights or targets part one pickable only when the snapshot has exactly one lit inner room or one target, else `.blocker`; highlight skipped for that part; keyboard and VoiceOver unaffected |
| Clash triangle count not divisible by the bar count | no clash pickables; a touch there falls through to what lies behind; clash readings stay reachable by the room readings |
| Pick refused (invalid pickable) | touch hit nil → `.none` → `.empty` target; no action |
| Snapshot or play of another level | selection and pending cleared on the next `handle`; parts become whole blockers (`Pickable.wholeMeshes`); a touch already down sends nothing more |
| Refused action | feedback only; state unchanged; never retried; `staleTick` silent |
| Drag on a pinned gate | `.blocked` → `lockGate` and "Gate k is pinned" once; the drag orbits; no action |
| `unitStep` or `turned` nil at commit | nothing sent (cannot occur for a turnable gate; a test forges it) |
| Level ended (solved or impossible) | a sweep explains once (`levelEnded(failed: false)` or "No setting lights this vault"); nothing pending |
| Preview snapshot refused by the cache | the drawing keeps the previous picture (`sceneReason`); the pending count still commits on release |
| Lit drawing in fallback | highlight skipped; preview, announcement and accessibility value still made |
| Settings refused | a typed `VaultInputError` (`r3-g16.input`) at construction; the caller uses `.standard` |
| Non-finite location, timestamp or viewport | event ignored |
| Selected room or gate the next level lacks | selection cleared on the level change |
| Adopter behaviour drifts in L1 | Polar Waveglass's pinned interaction digest or its tests fail; the lift is corrected, never the pin |

## Pre-mortem: Chromatic logic visual complexity

Six months from now, players on cv-081 turn the wrong gate and read the wrong room.

- Nine nested rooms: four floors overlap where room 3 stands, a beacon and a light tube rise above each, and the
  rings of depth-3 rooms are a few points across at the authored view.
- A pinned gate's pointer moves when the gate around it turns (cv-021), so a player drags it and nothing happens.
- Twelve hue tiles per ring differ only in hue and height; a colour-blind player cannot tell the pointer's tile.
- A long sweep round a large ring passes many tiles; one action per tile would spend the budget for nothing.
- A preview that shows only the moved pointer would hide that every room inside turned too.
- The clash bars hang above walls between two rooms and can hide the beacon under them.

Mitigations here:

- **Picking.** Exact mesh hits, nearest in depth, read what is in front under the finger (counterexample 1). Floors,
  tubes and beacons are split by their part codes, so every piece names its room exactly. The gate is taken at
  touch-down (spec US1 scenario 5).
- **Twist direction.** Clockwise from above is +1 on large rings; on small rings right is +1, so the direction is
  learnable; zooming in turns the sweep circular.
- **Pinned gates answer.** `lockGate` and "Gate k is pinned" once per drag, then orbit (counterexample 2).
- **The clamp ±1.** A wild sweep costs one move at most (counterexample 3).
- **Preview.** It draws the real result — every pointer, room colour, tube, beacon and clash bar of the turned
  setting — before a move is spent.
- **Highlight.** Gain 0.5 marks only the selected gate, or the selected room's floor and beacon.
- **Readings.** Hue numbers and glyph names (`HueStep.name`), "lit"/"dark", "holds"/"astray"/"leaks", never a colour
  word alone.
- **Non-touch access.** VoiceOver and the keyboard reach every gate and room without any pick.

Early warning:
- the 64-point picking fixtures on cv-081 and cv-041 (overlapping floors, beacons over floors, tubes over floors) in
  SC-R03G1606-002;
- the "pinned pointer that moved" transcript on cv-021 and the depth-3 right-sweep on cv-081;
- the probe's ring extents (research D0).

## Simulator route (2026-12-26 environment)

`<export>` and `<clone>` stand for the relative path from the repository root to a `git archive HEAD` export and
an APFS clone of the repository kept outside `~/Documents` (the lead's scratch area; the exact relative path is
recorded in each attestation's argv, never in these documents).

Since 2026-12-26 simulator test runs started from the repository under ~/Documents hang (the runner blocks in
`open()`). The one simulator pass is therefore planned as R04-F03 ran its runs (its plan's "As run (2026-12-26)"
note and its tasks T-012 and T-014):

1. Commit the sources and tests first (the export is of HEAD).
2. Replace the export: remove the old `vc-export` folder in the session scratchpad and extract `git archive HEAD`
   (whole tree) into it.
3. Copy the ANGLE frameworks the VisualCoreRendering binary targets name
   (`External/projectm-ios/Build/ANGLEFrameworks`, not in a `git archive`, the submodule's build output) into the
   same relative place in the export, as an APFS clone (`cp -c -R`), not a symlink back into ~/Documents (open
   point O4).
4. Export `TEST_RUNNER_VC_WRITE_STILLS` in the shell (never in the argv) as the export's own
   `docs/apps/color-vaults/stills-input/ios27` folder (outside ~/Documents).
5. Run the export's script from the repository root by a relative path
   (`python3 <export>/scripts/xcodebuild_package.py
   …`, row 27), so the attested argv carries no `/Users/` path.
6. Copy the written stills and `SHA256SUMS` into the repository and compare them byte for byte (row 28).

The tick records the exported HEAD and the tree hash of `Packages/ExperiencesRound03` and `Packages/VisualCore`.
The reference chunk 2 runs the same way from an APFS clone of the working tree (`vc-clone`), as `R04-F03.reference-2-x`
did.

## Run-checks

Every check is `python3 scripts/migration_ledger.py run-check --gate R03-G16-06 --name <name> -- <argv>` with exactly
this argv: argument lists only (no `bash -c`, `python3 -c` or pipe), relative paths only, the write switches in the
shell environment. A check whose argv does not start with `timeout 540` takes run-check's `--timeout 540`, except the
three script-test runs, which take `--timeout 900`. The `|` inside a `--filter` value is regular-expression
alternation inside one argument (escaped in the table). Absence checks use `git grep --no-index -L` on one file (exit
0 exactly when the file lacks every pattern). Reruns take the next free `-rN`; pin reruns take `interaction-host-2`,
`-3`. `catalog` is last, after any `planning_index.py build`. 43 planned checks plus the conditional ones below. Times
are estimates from the recorded runs of R03-G09-06, R03-G16-05 and R04-F03.

| # | Name | Argv | Expected | Est. s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 11c185818 -- Packages/ExperiencesRound03/ColorVaults Packages/ExperiencesRound03/PolarWaveglass Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCoreRendering/Sources docs/apps/color-vaults docs/apps/polar-waveglass docs/api` | exit 0, no output (nothing changed since the R03-G16-05 record) | < 1 |
| 2 | `api-before` | `python3 scripts/check_public_api.py` | "undocumented: 0"; the count is recorded | 0.5 |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1606-cv-api-before.txt --update` | count before (gitignored file) | 0.1 |
| 4 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after the manifest edit | 30 … 120 |
| 5 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInputPlanProbe` | `PROBE` lines: ring extents, pickables, clashes per fixture level (research D0); the file is then deleted | 30 … 90 |
| 6 | `visualcore-lift` | `timeout 540 swift test --package-path Packages/VisualCore --filter ScenePickCacheTests` | L1 tests pass | 10 … 30 |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 40 |
| 8 | `pw-adopt-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassInteractionTests` | 31 tests pass; interaction digest `7205d0a3…ac53` unchanged | 30 … 60 |
| 9 | `pw-no-pickcache-copy` | `git grep --no-index -L -F -e "struct PickCache" -e "static func wholePickables" -- Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassInteraction.swift` | exit 0 (file listed) | < 1 |
| 10 | `pw-manifest-write` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write` | one file hash refreshed | < 1 |
| 11 | `pw-manifest` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` | exit 0 | < 1 |
| 12 | `api-update` | `python3 scripts/check_public_api.py --update` | baseline rewritten; only L1 lines added, none removed | 0.5 |
| 13 | `api` | `python3 scripts/check_public_api.py` | "undocumented: 0"; count = row 2 + L1 | 0.5 |
| 14 | `documented-api-scenes` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | 0 undocumented | 1 |
| 15 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass | 25 … 60 |
| 16 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass (from an APFS clone outside ~/Documents) | 35 … 90 |
| 17 | `look-twin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsHighlightTwinTests` | bit-equal at 0 on every class and tier; rises, hue, near-grey and cap bounds hold; `PROBE` rises printed | 15 … 60 |
| 18 | `look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLookPinTests` | look digest `5c9ae0cc…0b30` unchanged, no RECORD | 15 … 60 |
| 19 | `cv-look-pin-line` | `python3 scripts/compare_line_range.py 11c185818 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift 82 82` | exit 0 | < 1 |
| 20 | `cv-scene-pins` | `python3 scripts/compare_line_range.py 11c185818 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206` | exit 0 (five scene digests unchanged) | < 1 |
| 21 | `interaction-host-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInteractionTests` | every case passes; `PROBE cv-interaction-digest <hex>` printed (RECORD placeholder) | 30 … 90 |
| 22 | `interaction-host-2` | as 21 | the same digest; the lead pins it | 30 … 90 |
| 23 | `interaction-host-3` | as 21 | passes with the pin asserted | 30 … 90 |
| 24 | `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | scene, pin-set, look, look-pin, twin and interaction suites pass; scene digests unchanged | 90 … 220 |
| 25 | `cv-no-pickcache-copy` | `git grep --no-index -L -F -e "struct PickCache" -e "func wholePickables" -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsInteraction.swift` | exit 0 (file listed: no copy of L1) | < 1 |
| 26 | `cv-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift` | exit 0 (no shared GLSL function redefined) | < 1 |
| 27 | `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsSceneTests/ColorVaultsInteractionTests ColorVaultsExperienceTests/ColorVaultsInputTests ColorVaultsExperienceTests/ColorVaultsHighlightParityTests ColorVaultsExperienceTests/ColorVaultsLitStillTests --result-name r03g1606-sim-27-x` | interaction transcripts with every `PROBE` line equal to row 23's; input view, keys, elements; highlight parity ≤ 2/255; 9 input stills written with `SHA256SUMS`; the five R03-G16-05 lit stills unchanged; leaks 0 | 180 … 360 |
| 28 | `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/color-vaults/stills-input/ios27 --b <export>/docs/apps/color-vaults/stills-input/ios27 --limit 0` | 9 stills, maxdiff 0/255, `SHA256SUMS` ok | < 1 |
| 29 | `lit-stills-unchanged` | `git diff --exit-code --stat 11c185818 -- docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit` | exit 0 | < 1 |
| 30 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1606-cv-api.txt --update` | count before + the contract's new declarations; 0 undocumented | 0.1 |
| 31 | `documented-api-cv-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Scene` | 0 undocumented | 1 |
| 32 | `documented-api-cv-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Experience` | 0 undocumented | 1 |
| 33 | `documented-api-pw-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PolarWaveglass/Scene` | 0 undocumented | 1 |
| 34 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression | 10 … 120 |
| 35 | `visualcore-tests` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | every scenes test passes with L1 | 60 … 200 |
| 36 | `ci-mirror-d` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGarden\|SurfaceSonata\|InterferenceOrchard\|PolarWaveglass\|ColorVaults` (alone) | ≤ 459 s (warning above 432 s; last 442.8 s, so a move is likely: §CI group d) | 470 … 520 |
| 37 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 38 | `script-tests-a` | `python3 scripts/test_scripts.py -k __main__.[A-L]*` (`--timeout 900`, alone) | OK | 45 … 70 |
| 39 | `script-tests-b` | `python3 scripts/test_scripts.py -k __main__.[M-Z]*` (`--timeout 900`, alone) | OK | 20 … 40 |
| 40 | `script-tests-c` | `python3 scripts/test_scripts.py -k tool_tests_*` (`--timeout 900`, alone) | OK | 320 … 380 |
| 41 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 42 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | the pushed head's run green, or the read deferred by the owner ruling of 2026-12-26 and stated as such | < 5 |
| 43 | `catalog` | `python3 scripts/build_catalog.py --check` | exit 0 (last) | 2 |

Conditional checks:
- `ci-time-<game>` (`timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <Game>`) for each game
  of group d, then `ci-mirror-f` and `ci-mirror-d-r2`, when row 36 passes 459 s (§CI group d);
- `adopt-sim-27-x`, only if a reviewer asks for a simulator proof of the pure adoption (not planned: L1 is pure and
  host-proven, and Polar Waveglass's simulator classes read it only through `PolarWaveglassInteraction`);
- `planning-index` (`python3 scripts/planning_index.py build`) only if a planning source changes, before `catalog`.

## CI group d

- Group d filter today (`.github/workflows/ci.yml:328`): `SpectrumGarden|SurfaceSonata|InterferenceOrchard|
  PolarWaveglass|ColorVaults`; last local mirror 442.8 s (`R03-G16-05.ci-mirror-d`), already in the 432 … 459 s
  warning band.
- New host test time in group d: Color Vaults' interaction and twin suites, predicted 40 … 90 s (Polar Waveglass's
  interaction suite took 36.7 s, `R03-G09-06.interaction-host-3`); Polar Waveglass's adoption adds no test.
  `ScenePickCacheTests` run in the VisualCore job.
- `ci-mirror-d` runs alone (no other swift, xcodebuild or script-tests run; `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing first).
- 432 … 459 s: research records a warning; nothing moves. Above 459 s: the heaviest game of group d (one per-game run
  each, `ci-time-<game>`) moves to a new group f (group e is Pendulum Timeglass's) with a dated comment in ci.yml,
  then `ci-mirror-f` and `ci-mirror-d-r2`; never to group b or c; tests are never shortened to fit. ci.yml is a
  shared file: the lead edits it only when no other gate's ci.yml window is open.

## Order of work

1. `baseline`, `api-before`, `documented-decls-before`. The install window opens only when `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing; it is checked again before each install.
2. Lead: `Package.swift` (VisualCoreUI, Fixtures with a placeholder transcript file), `host-build`; the planning
   probe, `probe`, results into research D0 (annotated, not rewritten), probe file deleted. Commit.
3. Parallel drafts against the contract: agent A (L1), agent C (input map), agent D (host tests and fixtures),
   agent G (simulator tests), agent H (twin tests). The lead writes the `VaultShading` term.
4. Lift: install A; `visualcore-lift`, `type-check-scan-vc`; Polar Waveglass adoption by the lead; `pw-adopt-host`,
   `pw-no-pickcache-copy`, `pw-manifest-write`, `pw-manifest`; `api-update` reviewed, `api`,
   `documented-api-scenes`. One commit with the lift, its tests, the adoption, the manifest and the baseline; push
   after `prepush_scan.py`.
5. Shading: install H; `look-twin`, `look-pin`, `cv-look-pin-line`, `cv-scene-pins`. Commit.
6. Agent B (after A): picking and controller; install B and C, then D; `interaction-host-1`, `-2` (pin), `-3`,
   `host-scene-all`, `cv-no-pickcache-copy`. Commit per task.
7. Agents E (input view, after B and C) and F (highlight variants, after the shading term); install; `type-check-scan`,
   `cv-no-vc-copy`. Commit.
8. Simulator route (§Simulator route): export HEAD, copy the ANGLE frameworks, `sim-27-x` with the stills switch,
   copy the stills, `stills-copy-equal`, `lit-stills-unchanged`. Commit the 9 PNGs and `SHA256SUMS`.
9. `reference-1`, `reference-2-x` (clone), `visualcore-tests`, `ci-mirror-d` alone (and the conditional group move).
10. Docs: contract and data model to implemented names; README (R03-G16 row, date); `docs/automatedtesting.md`
    (entry, Last updated); `Packages/VisualCore/README.md` (the L1 row); `documented-decls`, the three
    `documented-api-*`; `docs`, `autocreator`. Commit and push.
11. Script tests a, b, c alone (never during another run that writes `.autonomy/migration`).
12. `ci-read` (or the deferral stated), `/speckit-converge` until nothing is appended, then `catalog` last, seal and
    record; README row updated with the record.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Polar adoption, `VaultShading`, probe, API baseline, manifest, stills, ci.yml (conditional), docs, ledger | shared edits, runs, ticks, commits |
| Agent A | `ScenePickCache.swift`, `ScenePickCacheTests.swift` | shared pure lift |
| Agent B | `ColorVaultsPicking`, `ColorVaultsInteraction` | after A installed |
| Agent C | `ColorVaultsInputMap` | texts, keys, controls, settings |
| Agent D | `ColorVaultsInteractionTests`, `Fixtures/interaction-transcripts.json` | host tests |
| Agent E | `ColorVaultsInputView` | after B, C |
| Agent F | `ColorVaultsShaders`, `ColorVaultsLitDrawing` | after the lead's `VaultShading` term |
| Agent G | `ColorVaultsInputTests`, `ColorVaultsHighlightParityTests` | simulator tests |
| Agent H | `ColorVaultsHighlightTwinTests` | host twin tests |

- B and C share type names through the contract, so each drafts against
  [contracts/interaction.md](contracts/interaction.md).
- Agents do not commit, push or run heavy builds; the lead retests every result before a task is ticked.

## Complexity Tracking

| Item | Why needed | Simpler alternative rejected because |
|---|---|---|
| A shared lift (L1) inside a game gate | Owner reuse ruling (2026-12-03): lift any helper a second game would copy | Copying Polar Waveglass's `PickCache` and `wholePickables` into Color Vaults makes a second copy, against rule 13 |
| Up to 66 pickables instead of 5 kinds of part | The code split is the only exact split for nested floors, tubes and beacons over one merged part each (research D2) | Nearest-centre splits pick the wrong room (counterexample 1); per-room scene parts change the R03-G16-04 digests |

## Open points for the lead (each with a recommendation)

- **O1 — L1 scope.** Lift `ScenePickCache` (recommended: Color Vaults is the second consumer of a per-snapshot
  code-split cut, rule 13) or keep a game-local cache (no shared change, no reference regression). Recommendation:
  lift, with Polar Waveglass adopting it.
- **O2 — `noHighlight` literal.** Bessel Fountain and Polar Waveglass each hold `noHighlight = (0, wholePart …
  wholePart)`; Color Vaults would hold a third. Recommendation: do not lift in this gate (a literal of two shared
  constants, not logic; adoption would add two iOS adopters to the single simulator pass); record the ruling in
  research D8. Alternative: `HighlightUniforms.wholePartCodes` plus adoption, if the lead reads rule 13 strictly.
- **O3 — runtimes named by the spec.** FR-011, FR-012, SC-001, SC-006 and SC-008 name both simulator runtimes; this
  plan runs only iOS 27.2 (lead directive; CLAUDE.md rule 7). Recommendation: record an analyze amendment that moves
  the iOS 26.5 transcripts, the 26.5 stills and SC-008's cross-runtime ≤ 2/255 comparison to X-R03-G16 (which runs
  iOS 26 anyway), rather than adding a 26.5 pass here.
- **O4 — ANGLE frameworks in the export.** A `git archive` lacks `External/projectm-ios/Build/ANGLEFrameworks`, which
  the VisualCoreRendering binary targets need. Not verified (R04-F03's export ran VisualCore only). Recommendation:
  APFS-clone that folder into the export; if the build still reads ~/Documents and stalls, use the `vc-clone` route
  of `reference-2-x` for row 27.
- **O5 — cv-081's −1 sweep.** SC-001 asks for a gate of depth 2 on cv-081, but its turnable gates are 1 (depth 1),
  6 (depth 3) and 7 (depth 1) (curriculum read 2026-12-26). Recommendation: use gate 6 (depth 3, a ring below the
  touch radius, so the screen-x fallback) and amend SC-001's wording at analyze.
- **O6 — clash bar pick shape.** Clarification Q3 names `PickShape.curve`; the bar is drawn as a capsule and the
  shared screen fallback reaches only mesh pickables, so a curve bar could not be reached within the touch radius as
  FR-002 asks. Recommendation: the bar's own triangles (`Mesh.subMesh` of the clashes part, research D2): exact and
  fallback-eligible; amend clarification Q3's shape name at analyze (selection and highlight rules unchanged).
- **O7 — CI group d.** Group d already sits at 442.8 s; the new suites will most likely pass 459 s.
  Recommendation: plan the group f move now (§CI group d) and run `ci-time-*` right after `ci-mirror-d`.
