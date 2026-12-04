# Implementation Plan: R03-G03-06 — Prism Symphony: Touch and spatial interaction

**Branch**: `r03-g03-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-04 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has three parts. It adds no target.

- **Shared twist-control flow (VisualCore, clarification 6, FR-R03G0306-012).** The touch-phase machine Ripple
  Clockwork wrote for R03-G02-06 (press, twist, camera drag, pinch, explaining, inert; the arbiter; the camera map;
  ring-or-screen-x travel; stepped rounding) moves into `VisualCoreScenes/TwistControlGesture.swift` (pure), generic
  over the game's control id. Ripple Clockwork adopts it: its public API, its pinned interaction digest
  (`354cec8a…b06b`) and its tests stay unchanged.
- **Prism pure layer (`PrismSymphonyScene`).** `PrismSymphonyPicking` (pickables, targets, prism twists),
  `PrismSymphonyInteraction` (pointer controller over the shared flow, selection, pending count, preview settings,
  camera, feedback) and `PrismSymphonyInputMap` (key bindings, accessibility controls, ring and refusal texts).
  `PrismShading` and `PrismLook` gain the highlight terms (gain · role emission, cap 0.25 → 0.40).
- **Prism iOS layer (`PrismSymphonyExperience`).** `PrismSymphonyInputView` over the shared `SceneInputBridge`, and
  the lit drawing's `u_highlight` uniform.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the one uniform added to the lit fragment.
- **Dependencies:**
  - `VisualCoreScenes` already has `GestureArbiter`, `CameraGestureMap`, `BoundedOrbit`, `RingTwist`, `SteppedDrag`
    and `PointerEvent`; the flow needs nothing more.
  - `PrismSymphonyScene` already has VisualCoreScenes, VisualCoreMath and PrismSymphonyCore.
  - `PrismSymphonyExperience` and its tests gain `VisualCoreUI` (iOS only), as Ripple's did.
  - `PrismSymphonySceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (clarification 4).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter TwistControlGestureTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter
    "PrismSymphonyInteractionTests|PrismSymphonyLookTests|RippleClockworkInteractionTests"`.
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5 with `--package
  Packages/ExperiencesRound03`: `PrismSymphonySceneTests/PrismSymphonyInteractionTests`,
  `PrismSymphonyExperienceTests/PrismSymphonyInputTests`,
  `PrismSymphonyExperienceTests/PrismSymphonyLookParityTests`,
  `RippleClockworkSceneTests/RippleClockworkInteractionTests` and
  `RippleClockworkExperienceTests/RippleClockworkInputTests`.
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS view compiles to nothing there).
- **Performance goals:** one pick per touch-down over ≤ 34 pickables (clarification 5); O(1) per moved event; a
  pending change rebuilds at most the touched prism's part through `PrismSceneCache` (coalesced per frame); latency
  is device-only.
- **Constraints:** one action per gesture or press; deterministic transcripts; no clock reads in pure layers; one
  writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, one flow (arbiter, orbit, phase) and the pickables (≤ 34 references to
  the snapshot's part meshes, research D2; no copies): well under 1 MB. The preview
  reuses `PrismSceneCache` (≤ 4 level part sets, 4 · Σ allowed counts prism parts).
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G03.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader uniform; stills are renderer output |
| Reuse (XIII) | pass: the twist flow is lifted from Ripple, not copied; picker, arbiter, orbit, stepped kit, key bindings, announcements, bridge and accessibility reused |
| Truth separate from picture | pass: the controller only returns R03-G03-01 actions; the camera and preview never alter state |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via the bridge's grown frames |
| Evidence (IX) | pass: host and both simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: ≤ 40 transcripts, ≤ 160 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/TwistControlGesture.swift         (agent A) shared flow, pure
Packages/VisualCore/Tests/VisualCoreScenesTests/TwistControlGestureTests.swift (agent A)
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) VisualCoreUI, test resources
  RippleClockwork/Scene/RippleClockworkInteraction.swift           (agent B, after A) adopt the flow
  PrismSymphony/Scene/PrismSymphonyPicking.swift                   (agent C) pickables, target, prism twist
  PrismSymphony/Scene/PrismSymphonyInteraction.swift               (agent C) controller, settings, output, preview
  PrismSymphony/Scene/PrismSymphonyInputMap.swift                  (agent C) key bindings, controls, texts
  PrismSymphony/Scene/PrismShading.swift, PrismSymphonyLook.swift  (lead) highlight terms
  PrismSymphony/SceneTests/PrismSymphonyInteractionTests.swift     (agent D) transcripts, picking, camera, refusals
  PrismSymphony/SceneTests/Fixtures/interaction-transcripts.json   (agent D) schema 1
  PrismSymphony/SceneTests/PrismSymphonyLookTests.swift            (lead) highlight cases; digest re-pinned
  PrismSymphony/Experience/PrismSymphonyInputView.swift            (agent E) UIKit adapter
  PrismSymphony/Experience/PrismSymphonyLitDrawing.swift, PrismSymphonyShaders.swift (agent E) u_highlight
  PrismSymphony/ExperienceTests/PrismSymphonyInputTests.swift      (agent F) input view, highlight stills
  PrismSymphony/ExperienceTests/PrismSymphonyLookParityTests.swift (agent F) highlighted prism and ring cases
docs/api/visualcore-public-api.txt                                 (lead) baseline
docs/apps/prism-symphony/stills-input/<runtime>/*.png              (lead) evidence
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ PrismSymphonyInputView ── ScenePointerIDs, SceneKeyCommands,
          │ PointerEvent                   │ PrismKeyCommand          SceneAccessibility (VisualCoreUI)
          ▼                                ▼
   PrismSymphonyInteraction ── first began ─▶ PrismSymphonyPicking ─▶ ScenePicker (meshes, tubes)
          │                                           │ RingTwist about +x at the occurrence centre
          ▼                                           ▼
   TwistControlGesture<Int> (VisualCoreScenes): GestureArbiter (pinch 4, double 3, tap 2, drag 1),
          │   BoundedOrbit + CameraGestureMap.standard, ring/screen-x travel, SteppedDrag
          ▼ TwistGestureOutput {select, pending k, commit k, discard, clear, camera, explain}
   PrismInteractionOutput { ≤1 PrismSymphonyAction, selection, pending, cameraChanged, feedback }
          │                                          │
          ▼ caller (presenter later; tests now)      ▼
   PrismSymphonyPlay.apply ──▶ state / rejection ──▶ interaction.rejected(_:action:state:) ──▶ cue + text
          │
          ▼ previewSettings ─▶ PrismSceneCache.snapshot ─▶ PrismSymphonyLitDrawing.update + setHighlight ─▶ GL
```

Ripple after adoption:

```text
RippleClockworkInteraction ─▶ RippleClockworkPicking (unchanged) ─▶ TwistControlGesture<Int> (dial id)
   commit k ─▶ .turn(dial:by: k)  (byte-identical outputs; pinned digest unchanged)
```

Package dependency graph (no new edge in VisualCore; one new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (TwistControlGesture) ◀─ VisualCoreUI (SceneInputBridge, unchanged)
PrismSymphonyCore ◀─ PrismSymphonyScene ◀─ PrismSymphonyExperience ─+▶ VisualCoreUI
RippleClockworkScene ─▶ VisualCoreScenes (already linked)
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The highlight is one uniform per part draw, with no rebuild. The preview uses
the drawing's `update(snapshot:level:settings:)`, which follows the R03-G03-05 lifecycle (retire bound, release on
memory warning, rebuild on context loss). The input view owns no GL objects. The controller reads only snapshots and
states; it never sees the drawing.

## Numeric stability

- Projection uses the shared `ScreenProjection` through `RingTwist`; a centre behind the camera, an edge-on axis
  (|cos| ≤ `RingTwist.edgeOnCosine`) or a projected radius under the touch radius gives the screen +x fallback.
- `SteppedDrag.steps` rounds half away from zero, clamps to ±(n − 1) and returns 0 for non-finite travel.
- The `.set` index is computed as ((i + k) mod n + n) mod n with Int arithmetic; k is bounded by 10.
- Non-finite event locations are ignored by the arbiter and never reach the step arithmetic.
- The highlight is clamped: gain 0 … 1, the raised cap 0.40 applied after the fit, so the encode stays in [0, 1].

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | `.empty` target, no feedback, no action |
| Snapshot of another level | selection and pending count cleared on the next `handle` |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Fixed prism twisted | `.lockPrism` cue and its text at drag start; no pending count |
| Level ended | drag explains ("Solved …" / "Out of moves …"); nothing pending |
| Lit drawing in fallback | highlight skipped; announcement and accessibility value still made |
| Settings refused | a typed `PrismSymphonyInputError` (`r3-g03.input`) at construction; the caller uses `.standard` |
| Shared flow given non-finite input | ignored event; 0 steps; nil twist (screen +x) |

## Pre-mortem: Chromatic logic visual complexity

Six months from now, players on ps-081 cannot tell which prism they twisted: twenty glass n-gons sit in three lanes,
shared prisms repeat across lanes with bridges, six rings circle the lanes and the voices glow through the glass.
A twist on a prism seen end-on jumps by several places, and a ring read by colour alone is ambiguous for some
players.

Mitigations here:

- exact depth picking on the glass meshes; voices and links block what lies behind them; the bridges count as their
  prism, so every occurrence of a shared prism twists the same prism;
- the highlight (gain 0.5, cap 0.40) lights every occurrence of the selected prism before any move is spent, and the
  preview recolours the voices at the pending setting;
- the end-on fallback switches to screen +x below 22 pt of projected radius, so a sliver never amplifies travel;
- ring readings use chord kind words and `HueStep.name` (shape and marks), never colour names;
- a twist of 0 spends nothing; VoiceOver and the keyboard reach every prism and ring without any pick.

Early warning: the picking fixtures on ps-081 and ps-041 (overlaps and shared prisms) in SC-R03G0306-002, and the
end-on transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `PrismShading`, `PrismSymphonyLook`, `PrismSymphonyLookTests`, API baseline, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `TwistControlGesture.swift` and its tests | shared pure flow, lifted from Ripple's phases |
| Agent B | `RippleClockworkInteraction.swift` | Ripple adopts the flow (after A installed); digest unchanged |
| Agent C | Prism `Picking`, `Interaction`, `InputMap` | Prism pure layer (after A installed) |
| Agent D | `PrismSymphonyInteractionTests.swift`, fixtures | Prism host tests |
| Agent E | `PrismSymphonyInputView.swift`, `LitDrawing` and `Shaders` edits | Prism iOS adapter, highlight uniform |
| Agent F | `PrismSymphonyInputTests.swift`, `PrismSymphonyLookParityTests.swift` | simulator tests, parity cases |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits.

## Analysis amendments (2026-12-04, /speckit-analyze)

Checked read-only against `VisualCoreScenes` (GestureArbiter, GestureRecognizers, SteppedControls, ScenePicker,
SphereFraming), `RippleClockworkInteraction` and its tests, and Prism's Core, Scene and Experience sources.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | HIGH | spec US4 AC2 said a digit always sends `.set`, contradicting clarification 1 (one place away is a `.turn`) | US4 AC2 rewritten to the clarification-1 mapping |
| A2 | MEDIUM | research D1 rejected a "closure-based target callback" while the contract's `handle` takes `target: () -> …` | D1 now rejects only a stored callback; the contract's closure is non-escaping and called once per touch-down |
| A3 | MEDIUM | T-005 did not say how Ripple's gear kinds map to the shared targets | T-005 names dial → `.control(limit: steps − 1)`, selector-only → `.selectable`, other parts → `.blocker` |
| A4 | LOW | the spec's fixed drag start (10 pt) and double-tap interval (0.3 s) were unverified | confirmed in `GestureRecognizers.swift` (`maxDistance: 10`, `maxDuration: 0.3`, `maxInterval: 0.3`); no change |
| A5 | LOW | Ripple's tests might read the internals the lift moves (`phase`, `arbiter`, `cameraMap`) | grep: neither Ripple test file reads them; the lift is safe for the pinned tests |

Identity checks: one app, no new target or bundle (the files sit in existing targets); GLSL ES 3.00 with one float
uniform; iOS 26+ runtimes sim-27.2 and sim-26.5; pure layers `Sendable` with no thread affinity, the input view
`@MainActor`; mesh memory unchanged (pickables reference the snapshot's meshes). Unique mechanic: twisting a glass
prism round its own axis turns its hue transfer in Z_12 and is read back by chord rings; unique shader signature:
the R03-G03-05 spectral glass with the selected-prism emission lift (no other game highlights refracting glass).

Stale assumptions to verify at implement: `PrismSceneLayout.centres` lists every occurrence of a shared prism
(D3); the prism part mesh includes its bridges (D2); `PrismSceneCache` rebuilds only the touched prism's part for
a new index of one prism; `SceneControls.elements` accepts mesh pickables for frames.

Re-run after the edits: no CRITICAL or HIGH finding remains.

## Implementation decisions (2026-12-04, /speckit-implement)

- The shared flow restates `.pending(control, steps)` on every began or changed outcome of a twist and sends
  `.pending(control, 0)` on a release at zero, so an observer never holds a stale preview count.
- `TwistControlGesture.makeInert()` ends a gesture without an event; a fixed control (limit 0) sends `.blocked` once
  and the rest of that drag orbits the camera.
- The key table has 22 bindings of 14 kinds; spoken prism and ring numbers are 1-based. Fixed prisms and rings are
  static elements with no actions.
- The screen fallback for mesh pickables (agent C drafted it in `PrismSymphonyPicking.swift`) is lifted into the
  shared `ScenePicker.nearestProjectedMesh` (`ScenePicker+MeshFallback.swift`, owner ruling 2026-12-03); Prism
  passes its prism and ring ids as the eligible set.
- The highlighted prism's still hue is measured on the lift (mean linear colour with the highlight minus without),
  not on the lit pixel: the glass pixel also holds the thin film and the specular (still hue 21–27°, lift hue
  4–8° on iOS 27 and 26, limit 15°). The ring keeps the lit-pixel check (3–4°).
- With the highlight the glass may reach the 0.40 luminance cap (`PrismLook.highlightLuminanceCap`), above the plain
  part cap; the cap is outside the look digest.
- Agent D's host tests (2026-12-04) named four places where the documents and the code differ; each is settled
  here: the key table has 14 kinds in 22 bindings (data-model.md, research D6 and T-016 corrected); fixed prisms and
  rings are static elements through the new shared `ControlKind.staticElement` (convergence T-027); a digit that wraps forward
  (index n − 1, digit 1) sends `set` with k = −(n − 1) by clarification 1, so the keyboard parity cases use prisms
  that do not wrap (arrows always match touch); and a two-transfer prism turns by a half turn per step, so its key
  vertex has no "with the finger" sense: counterexample 3 is checked for n ≥ 3.
- The authored camera frames the bounding sphere vertically (`SphereFraming`, field of view π/3 in y), so a narrow
  portrait viewport (390 × 844) leaves an outer part out of view: ps-081's third ring is reached after a pinch out
  (distance 12.03; `PROBE ring-reach`). Ripple Clockwork and Harmonic Helix share the framing; an aspect-aware
  field of view would change their pinned interaction transcripts, so it is left to the converge assessment.

## Complexity Tracking

None.
