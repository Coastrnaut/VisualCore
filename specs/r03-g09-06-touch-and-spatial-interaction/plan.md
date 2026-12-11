# Implementation Plan: R03-G09-06 — Polar Waveglass: Touch and spatial interaction

**Branch**: `r03-g09-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-11 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has four parts and adds no target.

- **One lift first (owner reuse ruling 2026-12-03; research D8).**
  - The copy check against Phase Prism's interaction and the seven earlier twist-control consumers found one piece
    Polar Waveglass would copy: Phase Prism's coded pick box.
  - It moves into VisualCoreScenes as `PickShape.codedBox(_:codes:scale:)`, beside its code-split companion
    `PickShape.codedMesh(_:codes:scale:)` (lift L1, file `PickShape+Codes.swift`).
  - Phase Prism adopts `codedBox`, with its pinned transcript, scene and still digests unchanged.
- **Polar pure layer (`PolarWaveglassScene`).** Three files:
  - `PolarWaveglassPicking`: code-split pickables (D2), the tube's spoke, the lens twist ring, targets, element
    pickables;
  - `PolarWaveglassInteraction`: the controller on `TwistControlGesture<PolarControl>`, selection, the pending step,
    the commit mapping, the preview setting, camera and feedback;
  - `PolarWaveglassInputMap`: key bindings, accessibility controls, readings, refusal and commit texts, settings.

  `WaveglassShading` gains the highlight term.
- **Polar iOS layer (`PolarWaveglassExperience`).**
  - `PolarWaveglassInputView` on the shared `SceneInteractionView`.
  - The lit drawing's highlight variants: classes 7 … 10, `#define PW_HIGHLIGHT`, with
    `setHighlight(_:gain:)`.
- **Evidence.** Host transcripts, simulator adapter tests, highlight parity and real GL stills on iOS 27.2 and 26.5.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency). The highlight variants are GLSL ES 3.00, with no `#version` in
  the sources; the shared preamble adds it.
- **Dependencies:**
  - VisualCoreScenes already has, unchanged:
    - `TwistControlGesture`, `TwistControlSession` (+`reframe`), `TwistTouchHandling`, `GestureArbiter`;
    - `ScenePicker` (`touchHit` with the mesh fallback), `BoundedOrbit`, `SphereFramer`, `CameraGestureMap`;
    - `RingTwist` (camera form, `usable(at:touchRadius:)`), `SteppedCommit` (`resolve`, `unitStep`), `SceneNearest`,
      `SceneSelectionCycle`;
    - `SceneKeyBinding`, `SceneHistoryCommand(Map)` with titles, `SceneAnnouncements`, `SceneControls`;
    - `SelectionHighlight` (`strength`, `raisedCap`, `covered` with code ranges), `SceneInputRanges`;
    - `VertexCode.triangles(of:codes:scale:)` and `bounds(of:codes:scale:)`, `Mesh.subMesh(triangles:)`, and the
      input-test kit with `SceneTestGeometry`.

    It gains L1.
  - VisualCoreShaderSource has `LitShading.saturatedIfWhite` with `vc/saturate.glsl`.
  - VisualCoreRendering has `HighlightUniforms.set(_:strength:codes:)` and `vc/highlight.glsl`.
  - VisualCoreUI has `SceneInputHost`, `SceneInputBridge`, `SceneInteractionView<Driver>` and `TwistSelectionOutput`.
  - `PolarWaveglassScene` already links VisualCoreScenes and VisualCoreMath; nothing to add.
  - `PolarWaveglassExperience` and its tests gain `VisualCoreUI` (iOS only), as Phase Prism's did.
  - `PolarWaveglassSceneTests` gains a resource folder, `Fixtures`.
- **Storage:** none. Nothing is persisted (spec clarification 5).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter PickShapeCodesTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter 'PolarWaveglass|PhasePrism'`;
  - ci-local half b (`PhasePrism|PolarWaveglass` is half b's filter).
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5 in parallel.
  - `Packages/ExperiencesRound03`: Polar Waveglass's interaction, input, parity and lit still classes, plus Phase
    Prism's interaction and input classes (the L1a adopter).
  - The seven-step reference regression runs in two chunks, because a shared VisualCore file is added (rule 13).
- **Target platforms:** iOS 26+. The pure layers also build on the macOS host, where the iOS views compile to nothing.
- **Performance goals:**
  - one pick per touch-down over at most 33 pickables (research D0), and O(1) other work per moved event;
  - one `stepped` and one `judge` per change of the pending count;
  - a preview change rebuilds at most the stepped lens, the disk and the rim through `PolarSceneCache`, coalesced per
    frame;
  - latency is measured on devices only.
- **Constraints:**
  - one action per gesture, key press or adjustment;
  - deterministic transcripts and no clock reads in the pure layers;
  - one writer per file;
  - shared pieces with `///` docs and an API baseline update.
- **Memory budget:**
  - one snapshot reference and one flow (arbiter, orbit, phase);
  - at most 33 sub-mesh pickables. Index copies only: the vertex arrays are shared copy-on-write with the coded parts.
    That is under 0.2 MB at tier 0 (pw-081's largest part has fewer than 10,000 vertices);
  - the preview reuses the drawing's cache (the R03-G09-05 budget);
  - at most four highlight variant programs, built on first use.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G09.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader variant uniform; the preview is the compiler's own parts; stills are renderer output |
| Reuse (XIII) | pass: the twist flow, picker, orbit, key bindings, announcements, highlight and input view are reused; the one piece the game would copy is lifted and adopted |
| Truth separate from picture | pass: the controller only returns R03-G09-01 actions; the camera and preview never alter state; the preview is `stepped` of the shown setting |
| Accessibility | pass: keyboard and VoiceOver parity through one command path; 44-pt targets through the bridge's grown frames |
| Evidence (IX) | pass: host and both simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 16 transcripts, 192 pick points (64 × 3 levels), 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/
  PickShape+Codes.swift                 (agent A) L1 new: codedBox, codedMesh
Packages/VisualCore/Tests/VisualCoreScenesTests/
  PickShapeCodesTests.swift             (agent A)
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) VisualCoreUI, test resources
  PhasePrism/Scene/PhasePrismPicking.swift                         (lead, after A) adopts L1a
  PolarWaveglass/Scene/PolarWaveglassPicking.swift                 (agent B, after A) pickables, spoke, ring, targets
  PolarWaveglass/Scene/PolarWaveglassInteraction.swift             (agent B) controller, output, preview
  PolarWaveglass/Scene/PolarWaveglassInputMap.swift                (agent C) bindings, controls, texts, settings
  PolarWaveglass/Scene/WaveglassShading.swift                      (lead) highlight term
  PolarWaveglass/SceneTests/PolarWaveglassInteractionTests.swift   (agent D) transcripts, picking, refusals
  PolarWaveglass/SceneTests/Fixtures/interaction-transcripts.json  (agent D) schema 1
  PolarWaveglass/SceneTests/PolarWaveglassLookTests.swift          (lead) highlight twin cases; digests unchanged
  PolarWaveglass/Experience/PolarWaveglassInputView.swift          (agent E, after B, C) UIKit adapter
  PolarWaveglass/Experience/PolarWaveglassLitDrawing.swift, PolarWaveglassShaders.swift (agent F) variants, setHighlight
  PolarWaveglass/ExperienceTests/PolarWaveglassInputTests.swift    (agent G) input view, stills
  PolarWaveglass/ExperienceTests/PolarWaveglassLookParityTests.swift (agent G) highlighted lens, rim, gates, shards
docs/api/visualcore-public-api.txt                                 (lead) baseline
docs/apps/polar-waveglass/stills-input/<runtime>/*.png             (lead) evidence
docs/apps/phase-prism/package-manifest.json, docs/apps/polar-waveglass/package-manifest.json (lead) if packaged
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ PolarWaveglassInputView : SceneInteractionView<Interaction>
          │ PointerEvent                       (SceneInputHost: touch ids, focus/resign, element refresh)
          ▼
 PolarWaveglassInteraction ─ first began ─▶ PolarWaveglassPicking.pick ─▶ ScenePicker.touchHit (shared)
          │                                  │ id → piece: lens i twist | petals | amplitude, crest c, tube, gate g,
          │                                  │      shard s, disk, frame (code-split sub-meshes, L1b)
          │                                  │ tube → spoke nearest the hit point's angle
          │                                  ▼ target(_:) → TwistTarget<PolarControl>
          │                                    steppable dial: .control(.dial(v), twist: hub ring | nil, limit: 1)
          │                                    fixed dial: .control(.dial(v), nil, 0)
          │                                    crest, gate, shard, tube: .selectable; disk, frame: .blocker
          ▼
 TwistControlGesture<PolarControl> (unchanged): arbiter, BoundedOrbit + CameraGestureMap, SteppedDrag clamp ±1
          ▼ events {select, pending, commit, blocked, discardPending, clearSelection, explain}, camera
   pending(v, k) ─▶ preview = stepped(level, setting, v, k)
   commit(v, k)  ─▶ SteppedCommit.unitStep(current, k, places) = ±1 and stepped ≠ nil
                    ─▶ .step(control: "lens<i>.<dial>", direction: k, tick)
   blocked(v)    ─▶ lockDial + text (no action)
   select(tube)  ─▶ reading (selection unchanged)
          ▼
   PolarInteractionOutput { ≤1 action, selection, pending, cameraChanged, feedback }
          │                                            │
          ▼ caller (presenter later; tests now)        ▼ previewSetting(state)
   PolarWaveglassPlay.apply ─▶ state ─▶ accepted(_:state:) ─▶ reading / commit text
                             └▶ ActionRejected ─▶ rejected(_:action:state:) ─▶ cue + text
          ▼
   PolarWaveglassLitDrawing.update(setting:) + setHighlight(selection, gain) ─▶ GL (variant classes 7 … 10)
```

The package dependency graph gains no edge in VisualCore and one new edge, marked +:

```text
VisualCoreMath ◀─ VisualCoreScenes (L1) ◀─ VisualCoreRendering (HighlightUniforms, vc/highlight.glsl)
                                       ◀─ VisualCoreUI (SceneInputHost, SceneInteractionView)
PolarWaveglassCore ◀─ PolarWaveglassScene ◀─ PolarWaveglassExperience ─+▶ VisualCoreUI
```

## Context lifecycle and CPU/renderer isolation

- The pure layers hold no GPU objects. Pickables are CPU meshes cut once per snapshot.
- The highlight is the shared highlight uniforms per variant draw, with no mesh rebuild. A highlight change moves only
  the highlighted part's renderer to its variant class.
- The preview uses the drawing's `update(setting:)`, which follows the R03-G09-05 lifecycle: only changed parts are
  rebuilt through `PolarSceneCache`; memory is released on a memory warning; the drawing is rebuilt on context loss;
  the unlit fallback applies.
- The input view owns no GL objects. `SceneInputHost` owns only notification tokens, removed when the view leaves its
  window.
- The controller reads only snapshots and states; it never sees the drawing.

## Numeric stability

- **Codes.** Lens codes are decoded at scale 8 (4 codes), rim and gate codes at 16 (≤ 13), and shard codes at 32
  (≤ 25). They are compared as integers after rounding (the R03-G09-05 part codes, `VertexCode`).
- **Tube spoke.** The angle comes from atan2(y, x) of the hit point; the nearest of the 24 spoke points at the hit's
  radius is chosen with `SceneNearest` in Double. Adjacent spokes are 15° apart. A point within 1e-9 rad of a midpoint
  goes to the lower spoke, so the result is deterministic.
- **Twist ring.** The hub circle (radius 0.28) projects to 9 … 46 points at the authored view (research D0). Below the
  22-point minimum the travel is screen +x. The counter-clockwise rule applies when the projection is large enough or
  the player zooms in.
- **Pending count.** `SteppedDrag` rounds half away from zero and clamps to ±1, so half a step of travel (12 points at
  the default 24) arms ±1.
- **Highlight strength.** `SelectionHighlight.strength(_:)` is 0 for a non-finite or non-positive gain, and
  min(gain, 1) otherwise. Strength 0 takes exactly the unhighlighted path, so the output is bit-equal.
- **Texts.** Radii, windows, spokes and degrees (15 s) are integers. No floating point enters a reading.

## Fail-closed paths

| Failure | Result |
|---|---|
| Part coding failed (`codedParts.reason`) | whole-part pickables as research D2; highlight skipped for that part; keyboard and VoiceOver unaffected |
| Pick throws (invalid pickable) | touch hit nil → `.none` → `.empty` target; no action |
| Snapshot or state of another level | selection and pending cleared on the next `handle`; a touch already down sends nothing more |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Drag on a fixed dial | `.blocked` → `lockDial` and the text once; the drag orbits; no action |
| `unitStep` or `stepped` nil at commit | nothing sent (cannot occur for a steppable dial; a test forges it) |
| Level ended | a sweep explains once (ended-level text); nothing pending |
| Preview compile throws | the preview keeps the shown setting; the pending count still commits on release |
| Lit drawing in fallback | highlight skipped; preview, announcement and accessibility value still made |
| Settings refused | a typed `PolarInputError` (`r3-g09.input`) at construction; the caller uses `.standard` |
| Shared flow given non-finite input | event ignored |
| A selected crest gone after an accepted step | selection cleared (spec Edge Cases) |
| Adopter behaviour drifts in L1a | Phase Prism's pinned transcript, scene or still digest fails; the lift is corrected, never the pin |

## Pre-mortem: Wave mathematics visual complexity

Six months from now, players on pw-081 turn the wrong dial.

- Four lenses sit in a row below a rim with up to twelve crest beads, twelve gate posts and bands of shards. Each lens
  is a hub, a pointer, a ring of petal marks and a column of amplitude marks.
- A pointer crosses its own petal ring, so a finger meant for the petals lands on the pointer.
- At the authored view each hub ring is 13 … 17 points across, below the touch radius, so a circular sweep reads as
  sideways travel.
- A crest bead sits on its gate post, and a tap meant for the gate reads the crest.
- A reading by colour alone (amber, red, gold) is useless to a colour-blind player.
- A full sweep round a hub would turn the pointer through 24 steps and spend 24 moves for nothing.

Mitigations here:

- **Picking.** The code split names every piece exactly. Depth picking reads what is in front under the finger
  (counterexample 1), and the dial is taken at touch-down (counterexample 2).
- **Twist direction.** The screen +x fallback makes right = +1 on small rings, the same as the petal and amplitude
  dials, so the direction is learnable. Zooming in turns the sweep circular.
- **The clamp ±1.** A wild sweep costs one move at most (counterexample 3).
- **Preview.** It draws the real result (the stepped pointer or marks, the rim, every bead, gate and shard) before a
  move is spent.
- **Highlight.** Gain 0.5 marks only the selected dial, crest, gate or shard.
- **Fixed dials.** A fixed dial says why ("is fixed", "are fixed").
- **Readings.** They use numbers and words ("radius 84", "held by gate 1", "crossed"), never colour names alone.
- **Non-touch access.** VoiceOver and the keyboard reach every dial, crest, gate and shard without any pick.

Early warning:
- the picking fixtures on pw-081 and pw-041 (beads on posts, pointers over petal marks) in SC-R03G0906-002;
- the "sweep from petal marks drifting over the pointer" transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Phase Prism Picking (L1a), `WaveglassShading`, `PolarWaveglassLookTests`, API baseline, manifests, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `PickShape+Codes.swift` and `PickShapeCodesTests` | shared pure |
| Agent B | Polar `Picking`, `Interaction` | after A installed |
| Agent C | Polar `InputMap` | texts, keys, controls, settings |
| Agent D | `PolarWaveglassInteractionTests`, fixtures | host tests |
| Agent E | Polar `InputView` | after B, C |
| Agent F | Polar lit drawing and shader variants | after the lead's `WaveglassShading` term |
| Agent G | `PolarWaveglassInputTests`, `PolarWaveglassLookParityTests` | simulator tests |

- Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits.
- At most ten agents run at once, and each file has one writer.
- B and C share type names through the contract, so each can draft against
  [contracts/interaction.md](contracts/interaction.md).

## Complexity Tracking

| Item | Why needed | Simpler alternative rejected because |
|---|---|---|
| A shared lift (L1) inside a game gate | Owner reuse ruling (2026-12-03): lift any helper a second game would copy | Copying Phase Prism's `codedBox` into Polar Waveglass adds a second copy, against rule 13 |
| 33 sub-mesh pickables instead of 9 parts | The code split is the only exact split for a pointer crossing its petal ring (research D2) | Nearest-centre splits are ambiguous there; per-piece scene parts change the R03-G09-04 digests |

## Analysis amendments (2026-12-11, /speckit-analyze)

These were checked read-only against VisualCoreScenes (`TwistTarget`, `SteppedCommit`, `TwistGestureOutput`,
`SceneNearest`, `SceneInputRanges`, `MeshSelection`, `VertexCode+Triangles`, `ScenePicker`), VisualCoreShaderSource
(`LitShading.saturatedIfWhite`), VisualCoreRendering (`HighlightUniforms.set(_:strength:codes:)`), Polar Waveglass's
Core (`PolarVariable.controlID`, `PolarWaveglassRim.stepped`, `ActionRejected`, `PolarWaveglassPlay.Outcome`,
`PolarWaveglassReplay.digest`) and Scene (`WaveglassPartCodes`, `WaveglassStateUniforms`, `PolarSceneSnapshot`), and the
CI half b filter.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | LOW | The contract named `WaveglassStateUniforms(snapshot)`; the initialiser is `init(snapshot:level:palette:)` | Contract corrected to `WaveglassStateUniforms(snapshot:level:)` |
| A2 | MEDIUM | T-020 named two agents without the split by file | T-020 now gives agent B the Interaction functions and agent C the InputMap texts |
| A3 | LOW | SC-004's element check on the five fixture levels was named only in T-015 | T-017 now names the five levels |
| A4 | LOW | The tube is not fallback-eligible (research D2); FR-002 lists only dials, crests, gates and shards for the fallback | Consistent; no change |
| A5 | LOW | The ring sense +1 was measured at the authored camera (research D0) | Proven by T-010's counter-clockwise (pw-001) and right-sweep (pw-081) transcripts |
| A6 | LOW | Identity: one mechanic and one shader signature (research D11) | Recorded; no change |

Re-run: no CRITICAL or HIGH finding. FR-001 … 012 and SC-001 … 008 each map to at least one task (29 tasks, one
[device]).

## Implement amendments (2026-12-11)

| ID | Finding | Resolution |
|---|---|---|
| I1 | look-host failed on the disk at tiers 0 and 1: with the cap raised, its film colour shows (added-light saturation 0.29 > 0.25), which is not the frosted role | The disk is never highlighted (no control; no highlight variant covers it). The brightening test covers the classes the highlighted parts draw; the bit-equal test keeps every class; `highlightRole` takes `palette:` (default moonglass) for the rim colour. look-host-2 exit 0 |
| I2 | Research D0 measured the twist ring with `PolarWaveglassSceneCompiler.camera(snapshot)`; the controller frames the portrait 390 × 844 view, which pulls the camera back: pw-001's ring extent is 18.3 pt, below the 22 pt touch radius, and every lens of the five fixture levels falls back to the screen +x sweep at the authored view | The counter-clockwise test spreads two fingers once (extent 62.3) before turning (+1 counter-clockwise, −1 clockwise); research D0 annotated. interaction-host-1 … 3 exit 0 |

