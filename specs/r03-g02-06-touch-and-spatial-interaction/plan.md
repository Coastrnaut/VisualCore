# Implementation Plan: R03-G02-06 — Ripple Clockwork: Touch and spatial interaction

**Branch**: `r03-g02-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-03 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has three parts. It adds no target.

- **Shared stepped-control kit (VisualCore, clarification 2).** The helpers Harmonic Helix wrote for R03-G01-06 and
  Ripple Clockwork needs again move into shared packages:
  - `VisualCoreScenes/SteppedControls.swift` (pure): `SteppedDrag`, `ScreenAxis` (projected direction with the
    short-axis fallback; `RingTwist`, the screen centre, sense and extent of a projected ring), `SceneKeyModifiers`,
    `SceneKeyBinding<Command>` and its lookup, `SceneAnnouncements` (the shared refusal and level-ended texts);
  - `VisualCoreScenes/SphereFraming.swift` (pure): the authored camera, the bounded orbit limits and the drawing
    camera of an orbit around a bounding sphere (the identical code of `HelixSceneFraming` and `ClockSceneFraming`);
  - `VisualCoreUI/SceneInputBridge.swift` (iOS): `ScenePointerIDs` (touch → stable pointer id, smallest free id),
    `SceneKeyCommands` (a binding table → `UIKeyCommand`s and back), `SceneAccessibility.grownFrame` (frames grown
    to the HUD touch target).
  Harmonic Helix adopts every piece; its public names stay as typealiases or thin forwards, its transcript digest
  and stills stay unchanged.
- **Ripple pure layer (`RippleClockworkScene`).** `RippleClockworkPicking` (pickables, targets, ring twists),
  `RippleClockworkInteraction` (pointer controller, selection, pending turn, camera, feedback) and
  `RippleClockworkInputMap` (key commands, accessibility controls, refusal texts). `ClockSceneFraming` gains the orbit
  through `SphereFraming`; `ClockShading` and `ClockLook` gain the highlight terms.
- **Ripple iOS layer (`RippleClockworkExperience`).** `RippleClockworkInputView` over the shared bridge, and the lit
  drawing's `u_highlight` uniform.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the one uniform added to the lit fragment.
- **Dependencies:**
  - `VisualCoreScenes` already depends on VisualCoreMath and VisualCoreSimulation; the kit needs nothing more.
  - `VisualCoreUI` already depends on VisualCoreScenes.
  - `RippleClockworkScene` already has VisualCoreScenes, VisualCoreMath and RippleClockworkCore.
  - `RippleClockworkExperience` gains `VisualCoreUI` (iOS only); its tests gain it too.
  - `RippleClockworkSceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (clarification 4).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "SteppedControlsTests|SphereFramingTests"`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter
    "RippleClockworkInteractionTests|RippleClockworkLookTests|HarmonicHelixInteractionTests"`.
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5:
  - `Packages/VisualCoreRendering`, `VisualCoreUITests/SceneInputBridgeTests`;
  - `Packages/ExperiencesRound03`, `RippleClockworkSceneTests/RippleClockworkInteractionTests`,
    `RippleClockworkExperienceTests` and `HarmonicHelixExperienceTests`.
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS bridge compiles to nothing there).
- **Performance goals:** one pick per touch-down over ≤ 38 pickables (≤ 16 in the curriculum); O(1) per moved event; a
  pending change rebuilds at most the path part (coalesced per frame); latency is device-only.
- **Constraints:** one action per gesture or press; deterministic transcripts; no clock reads in pure layers; one
  writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, an arbiter and an orbit (well under 1 MB); pickables hold ≤ 8 ring
  sample sets (≤ 8 × 96 points) and the path samples (≤ 512 points, one cycle) plus references; the preview reuses
  `ClockSceneCache` (≤ 4 level part sets and 4 path parts).
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G02.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader uniform; stills are renderer output |
| Reuse (XIII) | pass: picker, arbiter, pointer events, orbit, controls, accessibility and HUD scale reused; Helix helpers lifted, not copied |
| Truth separate from picture | pass: the controller only returns R03-G02-01 actions; the camera never alters state |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via HUD scale |
| Evidence (IX) | pass: host and both simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 48 transcripts, 192 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/SteppedControls.swift          (agent A) kit, pure
Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming.swift            (agent A) framing, pure
Packages/VisualCore/Tests/VisualCoreScenesTests/SteppedControlsTests.swift  (agent A)
Packages/VisualCore/Tests/VisualCoreScenesTests/SphereFramingTests.swift    (agent A)
Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInputBridge.swift    (agent B) iOS bridge helpers
Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInputBridgeTests.swift (agent B)
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) VisualCoreUI, test resources
  RippleClockwork/Scene/RippleClockworkPicking.swift               (agent C) pickables, target, ring twist
  RippleClockwork/Scene/RippleClockworkInteraction.swift           (agent C) controller, settings, output
  RippleClockwork/Scene/RippleClockworkInputMap.swift              (agent C) key commands, controls, texts
  RippleClockwork/Scene/ClockSceneFraming.swift                    (lead) orbitLimits, camera(_:orbit:)
  RippleClockwork/Scene/ClockShading.swift, RippleClockworkLook.swift (lead) highlight terms
  RippleClockwork/SceneTests/RippleClockworkInteractionTests.swift (agent D) transcripts, picking, camera, refusals
  RippleClockwork/SceneTests/Fixtures/interaction-transcripts.json (agent D) schema 1
  RippleClockwork/Experience/RippleClockworkInputView.swift        (agent E) UIKit adapter
  RippleClockwork/Experience/RippleClockworkLitDrawing.swift, RippleClockworkShaders.swift (agent E) u_highlight
  RippleClockwork/ExperienceTests/RippleClockworkInputTests.swift  (agent F) input view, parity, stills
  HarmonicHelix/Scene/{HarmonicHelixInteraction,HarmonicHelixInputMap,HarmonicHelixPicking,HelixSceneFraming}.swift
  HarmonicHelix/Experience/HarmonicHelixInputView.swift            (agent G, after A and B) adopt the kit
docs/api/visualcore-public-api.txt                                 (lead) baseline
docs/apps/ripple-clockwork/stills-input/<runtime>/*.png            (lead) evidence
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ RippleClockworkInputView ── ScenePointerIDs, SceneKeyCommands,
          │ PointerEvent                    │ ClockKeyCommand           SceneAccessibility (VisualCoreUI)
          ▼                                 ▼
   RippleClockworkInteraction ── first began ─▶ RippleClockworkPicking ─▶ ScenePicker (tubes, spheres, capsules)
          │  GestureArbiter (pinch 4, double 3, tap 2, drag 1)       │ RingTwist (ScreenAxis, VisualCoreScenes)
          │  BoundedOrbit + CameraGestureMap; SteppedDrag             ▼
          ▼
   ClockInteractionOutput { ≤1 RippleClockworkAction, selection, pending, cameraChanged, feedback }
          │                                          │
          ▼ caller (presenter later; tests now)      ▼
   RippleClockworkPlay.apply ──▶ state / ActionRejected ──▶ interaction.rejected(_:action:) ──▶ cue + text
          │
          ▼ previewSettings ─▶ ClockSceneCache.snapshot ─▶ RippleClockworkLitDrawing.update + setHighlight ─▶ GL
```

Package dependency graph (unchanged edges in plain, new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (SteppedControls, SphereFraming) ◀─ VisualCoreUI (SceneInputBridge)
RippleClockworkCore ◀─ RippleClockworkScene ◀─ RippleClockworkExperience ─+▶ VisualCoreUI
HarmonicHelixScene, HarmonicHelixExperience ─▶ the same shared targets (already linked)
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The highlight is one uniform set per part draw, with no rebuild. The preview
uses `update(snapshot:)`, which follows the R03-G02-05 lifecycle (release on memory warning, rebuild on context
loss). The input view owns no GL objects. The controller reads only snapshots and states; it never sees the drawing.

## Numeric stability

- Projection uses the shared `ScreenProjection`; a point behind the camera gives the fallback direction and a ring
  with a centre behind the camera gives the screen +x fallback.
- `SteppedDrag` rounds half away from zero, clamps to ±limit and returns 0 for non-finite travel.
- The ring sense is the sign of n · (eye − centre); a value within 1e-9 of 0 (edge-on) uses the fallback.
- Non-finite event locations are ignored by the arbiter and never reach the step arithmetic.
- The pending turn is applied modulo steps only by the Core.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | `.empty` target, no feedback, no action |
| Snapshot of another level | selection and pending turn cleared on the next `handle` |
| Refused action | feedback only; state unchanged; no retry |
| Lit drawing in fallback | highlight skipped; announcement still made |
| Settings refused | a typed `RippleClockworkInputError` (`r3-g02.input`) at construction; the caller uses `.standard` |
| Shared kit given non-finite input | documented fallback value ((1, 0) direction, 0 steps, nil twist) |

## Pre-mortem: Wave mathematics visual complexity

Six months from now, players on rc-081 cannot tell which ring they twisted: four thin rings tilt at different lifts,
the path loops through them, and the ripple sheet glows underneath. Twists on a ring seen nearly edge-on jump by
several steps.

Mitigations here:

- exact depth picking on the rings' own tube samples; nodes, volumes and the path block what lies behind them;
- the highlight (gain 0.5, cap 0.40) shows the selected ring before any move is spent;
- the edge-on fallback switches to screen +x below 22 pt of projected extent, so a sliver never amplifies travel;
- a twist of 0 steps spends nothing; VoiceOver and the keyboard reach every gear without any pick.

Early warning: the picking fixtures on rc-081 and rc-042 (overlaps) in SC-002, and the edge-on transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ClockSceneFraming`, `ClockShading`, `RippleClockworkLook`, API baseline, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `SteppedControls.swift`, `SphereFraming.swift` and their tests | shared pure kit |
| Agent B | `SceneInputBridge.swift` and its tests | shared iOS bridge helpers |
| Agent C | Ripple `Picking`, `Interaction`, `InputMap` | Ripple pure layer |
| Agent D | `RippleClockworkInteractionTests.swift`, fixtures | Ripple host tests |
| Agent E | `RippleClockworkInputView.swift`, `LitDrawing` and `Shaders` edits | Ripple iOS adapter, highlight |
| Agent F | `RippleClockworkInputTests.swift` | Ripple simulator tests |
| Agent G | Helix interaction, input map, picking, framing, input view | Helix adopts the kit (after A, B installed) |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
