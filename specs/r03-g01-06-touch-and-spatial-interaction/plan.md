# Implementation Plan: R03-G01-06 — Harmonic Helix: Touch and spatial interaction

**Branch**: `r03-g01-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-03 |
**Spec**: [spec.md](spec.md)

## Summary

The feature adds a pure interaction layer to `HarmonicHelixScene` and a thin UIKit bridge to
`HarmonicHelixExperience`. It adds no new target.

- **Pure layer:**
  - `HarmonicHelixInteraction` turns shared `PointerEvent`s (through the shared `GestureArbiter`), key commands and
    accessibility commands into at most one R03-G01-01 action per gesture, plus selection, a pending turn, camera
    changes and feedback.
  - `HarmonicHelixPicking` builds spiral tubes and ring and volume meshes for the shared `ScenePicker` and gives the
    drag direction.
  - `HelixSceneFraming` gains bounded orbit limits.
  - The shading twin gains a highlight factor.
- **iOS layer:**
  - `HarmonicHelixInputView` bridges touches, `UIKeyCommand`s and accessibility elements (shared
    `SceneAccessibility`).
  - The lit drawing gains a highlight uniform.

VisualCoreRendering does not change. VisualCore changes in one place: the gesture arbiter fix of ADR-0012
(research D1, amendment 2), made at implement after a failing test.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the one uniform added to the lit fragment.
- **Dependencies:**
  - `HarmonicHelixScene` already has VisualCoreScenes (picker, arbiter, orbit, controls) and HarmonicHelixCore
    (actions, play).
  - `HarmonicHelixExperience` already has VisualCoreRendering; it gains VisualCoreUI (`SceneAccessibility`) if absent.
  - The scene tests gain a resource folder `SceneTests/Fixtures`.
- **Storage:** none. Clarification 4: nothing is persisted.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixInteractionTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py … --only-testing
  HarmonicHelixSceneTests/HarmonicHelixInteractionTests HarmonicHelixExperienceTests` on sim-27.2 and sim-26.5.
- **Target platforms:** iOS 26+; macOS host for the pure layer (the iOS bridge compiles to nothing there).
- **Performance goals:**
  - one pick per touch-down: ≤ 3 tubes of ≤ 511 segments plus ≤ 40 meshes of R03-G01-04 size;
  - O(1) per moved event;
  - preview rebuilds bounded by one spiral's parts per frame;
  - latency is device-only.
- **Constraints:**
  - one action per gesture;
  - deterministic transcripts;
  - no clock reads in the pure layer;
  - one writer per file.
- **Memory budget:**
  - the interaction holds one snapshot reference, an arbiter and an orbit (well under 1 MB);
  - the pickables hold ≤ 3 × 512 samples plus references to existing meshes;
  - the preview reuses the R03-G01-04 cache (per-tier budgets).
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G01.
- **Device automation:** prepared but disabled. Touch latency, VoiceOver and hardware keyboards on D1–D3 come after
  ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside the experience package only |
| Visuals are code (IV) | pass: the highlight is a shader uniform; stills are renderer output |
| Reuse (XIII) | pass: picker, arbiter, pointer events, orbit, controls, accessibility and HUD scale reused unchanged |
| Truth separate from picture | pass: the controller only returns R03-G01-01 actions; the camera never alters state |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via HUD scale |
| Evidence (IX) | pass: host and both simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 36 transcripts, 192 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                                  (lead) test resources; VisualCoreUI if needed
  HarmonicHelix/Scene/HarmonicHelixPicking.swift                 (agent A) pickables, target, drag direction
  HarmonicHelix/Scene/HarmonicHelixInteraction.swift             (agent A) controller, settings, output, feedback
  HarmonicHelix/Scene/HarmonicHelixInputMap.swift                (agent A) key commands, controls, announcements
  HarmonicHelix/Scene/HelixSceneFraming.swift                    (lead) orbitLimits, camera(_:orbit:)
  HarmonicHelix/Scene/HelixShading.swift                         (lead) highlight overload
  HarmonicHelix/SceneTests/HarmonicHelixInteractionTests.swift   (agent B) transcripts, picking, camera, refusals
  HarmonicHelix/SceneTests/Fixtures/interaction-transcripts.json (agent B) schema 1 fixtures
  HarmonicHelix/Experience/HarmonicHelixInputView.swift          (agent C) UIKit bridge
  HarmonicHelix/Experience/HarmonicHelixLitDrawing.swift         (agent C) setHighlight
  HarmonicHelix/Experience/HarmonicHelixShaders.swift            (agent C) u_highlight
  HarmonicHelix/ExperienceTests/HarmonicHelixInputTests.swift    (agent D) input view, highlight parity, stills
scripts/compare_stills.py                                        (lead) folder and id arguments
docs/apps/harmonic-helix/stills-input/<runtime>/*.png            (lead) evidence
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ HarmonicHelixInputView (iOS bridge)
          │ PointerEvent(points, timestamp)  │ HelixKeyCommand          │ select(dial) / command
          ▼                                  ▼                          ▼
   HarmonicHelixInteraction ── first began ─▶ HarmonicHelixPicking ─▶ ScenePicker (tubes, meshes; nearest in depth)
          │  GestureArbiter (pinch 4, double 3, tap 2, drag 1)   BoundedOrbit + CameraGestureMap (camera)
          ▼
   HelixInteractionOutput { ≤1 HarmonicHelixAction, selection, pending, cameraChanged, feedback }
          │                                        │
          ▼ caller (presenter, later; tests now)   ▼
   HarmonicHelixPlay.apply ──▶ state / ActionRejected ──▶ interaction.rejected(_:) ──▶ cue + announcement
          │
          ▼ previewSteps ─▶ HelixSceneCache.snapshot ─▶ HarmonicHelixLitDrawing.update + setHighlight ─▶ GL
```

## Context lifecycle

The pure layer holds no GPU objects. The highlight is one uniform set per part draw, with no rebuild. The preview
uses `update(snapshot:)`, which follows the R03-G01-05 lifecycle (release on memory warning, rebuild on context loss).
The input view owns no GL objects.

## Numeric stability

- Projection uses the shared `ScreenProjection`. A point behind the camera gives the (1, 0) direction.
- The step count rounds half away from zero and is clamped to ±(steps − 1).
- Non-finite event locations are ignored by the arbiter and never reach the step arithmetic.
- The pending turn is applied modulo steps only by the Core.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | `.empty` target, no feedback, no action |
| Snapshot mismatch (level changed) | selection and pending turn cleared on the next `handle` |
| Refused action | feedback only; state unchanged; no retry |
| Lit drawing in fallback | highlight skipped; announcement still made |
| Settings refused | `HelixInputSettings.standard` used by the caller; the refusal is a typed error at construction |

## Pre-mortem: Wave mathematics visual complexity

Picture a failure six months from now: in dense bands, three spirals and many rings overlap. Fingers turn the wrong
spiral, and players blame the game.

Mitigations here:

- picking is exact in depth, rings and volumes block what lies behind them, and the screen fallback is only for thin
  tubes within 22 pt;
- the highlight shows what is selected before any move is spent;
- a drag of 0 steps spends nothing;
- VoiceOver and the keyboard reach every dial without any pick.

Early warning: the picking fixtures on hh-061 and hh-081 (crossings) in SC-002.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `HelixSceneFraming.swift`, `HelixShading.swift`, `compare_stills.py`, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `Picking`, `Interaction`, `InputMap` | pure layer |
| Agent B | `HarmonicHelixInteractionTests.swift`, fixtures | host tests |
| Agent C | `HarmonicHelixInputView.swift`, `LitDrawing` and `Shaders` edits | iOS bridge, highlight |
| Agent D | `HarmonicHelixInputTests.swift` | simulator tests |

Agents draft in isolated copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
