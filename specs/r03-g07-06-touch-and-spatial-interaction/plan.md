# Implementation Plan: R03-G07-06 — Bessel Fountain: Touch and spatial interaction

**Branch**: `r03-g07-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-06 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has four parts and adds no target.

- **Lifts first (owner reuse ruling 2026-12-03; research D8).** The copy check of the six earlier round-three
  interactions found nine bodies Bessel Fountain would otherwise copy or write beside an earlier copy. They move into
  VisualCore, and the earlier games whose logic is equal adopt them with their public API, pinned transcript digests,
  scene digests, stills and tests unchanged:
  - L1–L4, L6, L7 and L9 are pure, in VisualCoreScenes: the height split of a hit, nearest of n with radial distance,
    signed and two-decimal numbers, the twist start of a gesture output, the one-step commit and the triangles of a
    code range;
  - L5 is the quiet-output default of `SceneInteractionDriving` (VisualCoreUI);
  - L8 is the code-range highlight: `SelectionHighlight.covered(strength:low:high:code:)` (VisualCoreScenes),
    `HighlightUniforms.set(_:strength:codes:)` and `vc_highlightCoveredRange` (VisualCoreRendering).
- **Fountain pure layer (`BesselFountainScene`).** Three files:
  - `BesselFountainPicking`: pickables, the dial split by height, the crown, slab and ring split by radius, the mode
    twist ring, targets, element pickables;
  - `BesselFountainInteraction`: the controller on `TwistControlGesture<FountainControl>`, selection, the pending step
    with its `stepped` check, the preview setting, camera and feedback;
  - `BesselFountainInputMap`: key bindings, accessibility controls, readings, refusal and commit texts, settings.

  `FountainShading` gains the highlight term.
- **Fountain iOS layer (`BesselFountainExperience`).** `BesselFountainInputView` on the shared `SceneInteractionView`,
  and the lit drawing's highlight variants (classes 7 … 9, `#define FOUNTAIN_HIGHLIGHT`) with `setHighlight(_:gain:)`.
- **Evidence.** Host transcripts, simulator adapter tests, highlight parity and real GL stills on iOS 27.2 and 26.5.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the highlight variants.
- **Dependencies:**
  - VisualCoreScenes already has `TwistControlGesture`, `GestureArbiter`, `ScenePicker` (with `touchPick`/`touchHit`
    and the mesh fallback), `BoundedOrbit`, `CameraGestureMap`, `SteppedDrag`, `RingTwist` (camera form,
    `usable(at:touchRadius:)`), `SteppedCommit` (`resolve`, `wrap`), `SceneSelectionCycle`, `SceneKeyBinding`,
    `SceneAnnouncements` (`levelEnded(failed:)`), `SceneControls`, `SphereFraming` (`reframed`),
    `SelectionHighlight` (`raisedCap`, `covered`) and `SceneInputRanges` (`firstRefusal`). It gains L1–L4 and
    L6–L9 (their pure parts).
  - VisualCoreRendering has `HighlightUniforms` and `vc/highlight.glsl`; VisualCoreUI has `SceneInputHost`,
    `SceneInputBridge` and `SceneInteractionView<Driver>`.
  - `BesselFountainScene` already links VisualCoreScenes and VisualCoreMath.
  - `BesselFountainExperience` and its tests gain `VisualCoreUI` (iOS only), as the earlier games' did.
  - `BesselFountainSceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (spec clarification 7: nothing persisted).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter "<the lift test classes>"`; ci-local halves
  a (`BesselFountain` is already in a's filter) and b (quickstart).
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5 in parallel:
  - `Packages/VisualCoreRendering`: `HighlightUniformsTests` and `ShaderBundleTests` when the GLSL library changes;
  - `Packages/ExperiencesRound03`: Bessel Fountain's interaction, input, parity and lit still classes; the adopters'
    changed classes in their own chunks.

  The seven-step reference regression runs in two chunks because shared VisualCore files change (rule 13).
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS views compile to nothing there).
- **Performance goals:** one pick per touch-down over at most 9 pickables and O(1) other work per moved event, plus one
  `stepped` and one `judge` per change of the pending count; a preview change rebuilds at most the fountain, one emitter
  and the pump through `FountainSceneCache`, coalesced per frame; latency is device-only.
- **Constraints:** one action per gesture, key press or adjustment; deterministic transcripts; no clock reads in pure
  layers; one writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, one flow (arbiter, orbit, phase) and at most 9 pickables referencing the
  snapshot's meshes: well under 1 MB. The preview reuses the drawing's cache (R03-G07-05 budget).
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G07.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader variant uniform; the preview is the compiler's own parts; stills are renderer output |
| Reuse (XIII) | pass: the twist flow, picker, orbit, key bindings, announcements, highlight and input view are reused; the bodies the game would copy are lifted and adopted |
| Truth separate from picture | pass: the controller only returns R03-G07-01 actions; the camera and preview never alter state; the preview is `stepped` of the shown setting |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via the bridge's grown frames |
| Evidence (IX) | pass: host and simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 16 transcripts, 192 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/
  SceneHitSplit.swift                  (agent A) L1 new
  SceneNearest.swift                   (agent A) L2 new
  SceneAnnouncements+Numbers.swift     (agent A) L3, L4 new
  TwistGestureOutput+Start.swift       (agent A) L6 new
  SteppedCommit.swift                  (agent A) L7 unitStep
  VertexCode+Triangles.swift           (agent A) L9 new
  SelectionHighlight.swift             (agent B) L8 covered(strength:low:high:code:)
Packages/VisualCore/Tests/VisualCoreScenesTests/
  SceneHitSplitTests, SceneNearestTests, SceneAnnouncementsNumbersTests, TwistGestureStartTests,
  SteppedCommitUnitStepTests, VertexCodeTrianglesTests (agent A); SelectionHighlightRangeTests (agent B)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/HighlightUniforms.swift  (agent B) L8 set(_:strength:codes:)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/highlight.glsl    (agent B) L8 vc_highlightCoveredRange
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HighlightUniformsTests.swift (agent B; GPU parity)
Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInteractionView.swift      (agent B2) L5 TwistSelectionOutput,
  default isQuiet; Tests/VisualCoreUITests/SceneInteractionViewTests.swift          (agent B2)
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) VisualCoreUI, test resources
  HarmonicArchipelago/Scene/*Picking, *InputMap; Experience/*InputView        (agent C1, after A, B2) L1, L3, L5
  PrismSymphony/Scene/*Picking, *InputMap; Experience/*InputView              (agent C1) L2 (if equal), L3, L5
  RippleClockwork, HarmonicHelix Scene/*InputMap; Experience/*InputView        (agent C2, after A, B2) L3, L5
  ColorAlchemySpires/Scene/*Picking                                            (agent C2) L2
  GradientLocksmith/Scene/*Picking, *Interaction; Experience/*InputView        (agent C3, after A, B2) L2, L5–L7
  BesselFountain/Scene/BesselFountainPicking.swift                    (agent D, after A) picking, targets
  BesselFountain/Scene/BesselFountainInteraction.swift                (agent D) controller, output, preview
  BesselFountain/Scene/BesselFountainInputMap.swift                   (agent D) bindings, controls, texts, settings
  BesselFountain/Scene/FountainShading.swift, BesselFountainLook.swift (lead) highlight term
  BesselFountain/SceneTests/BesselFountainInteractionTests.swift      (agent E) transcripts, picking, refusals
  BesselFountain/SceneTests/Fixtures/interaction-transcripts.json     (agent E) schema 1
  BesselFountain/SceneTests/BesselFountainLookTests.swift             (lead) highlight twin cases; digests unchanged
  BesselFountain/Experience/BesselFountainInputView.swift             (agent F, after D) UIKit adapter
  BesselFountain/Experience/BesselFountainLitDrawing.swift, BesselFountainShaders.swift (agent F) variants
  BesselFountain/ExperienceTests/BesselFountainInputTests.swift       (agent G) input view, stills
  BesselFountain/ExperienceTests/BesselFountainLookParityTests.swift  (agent G) highlighted dial, crown, slab
docs/api/visualcore-public-api.txt                                     (lead) baseline
docs/apps/bessel-fountain/stills-input/<runtime>/*.png                 (lead) evidence
docs/apps/<game>/package-manifest.json                                 (lead) rewritten for each changed game
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ BesselFountainInputView : SceneInteractionView<Interaction>
          │ PointerEvent                       (SceneInputHost: touch ids, focus/resign, element refresh)
          ▼
 BesselFountainInteraction ── first began ─▶ BesselFountainPicking.pick ─▶ ScenePicker.touchHit (shared)
          │                                   │ emitter hit → dial by hit height (b + 0.12)
          │                                   │ crowns / lids / water hit → crown, slab, ring by radius
          │                                   ▼ target(_:) → TwistTarget<FountainControl>
          │                                     steppable dial: .control(d, twist: mode ring | nil, limit: 1)
          │                                     locked dial: .control(d, nil, 0)
          │                                     crown, slab, water, pump: .selectable; rim: .blocker
          ▼
 TwistControlGesture<FountainControl> (unchanged): arbiter, BoundedOrbit + CameraGestureMap, SteppedDrag clamp ±1
          ▼ events {select, pending, commit, blocked, discardPending, clearSelection, explain}, camera
   pending(d, k) ─▶ stepped(level, setting, s, d, k): ok → preview setting | refused → cue once
   commit(d, k)  ─▶ stepped ok → SteppedCommit.resolve(current, k, places) = .step(k)
                    ─▶ .step(slot: s, dial: d, direction: k, control: "slot.s.d", tick)
                    stepped refused → cue + text (no action)
   blocked(d)    ─▶ lockSlot + text (no action)
   select(water k / pump) ─▶ reading (selection unchanged)
          ▼
   FountainInteractionOutput { ≤1 action, selection, pending, cameraChanged, feedback }
          │                                            │
          ▼ caller (presenter later; tests now)        ▼ previewSetting(state)
   BesselFountainPlay.apply ─▶ state ─▶ accepted(_:state:) ─▶ reading / commit text
                              └▶ ActionRejected ─▶ rejected(_:action:state:) ─▶ cue + text
          ▼
   BesselFountainLitDrawing.update(setting:) + setHighlight(selection, gain) ─▶ GL (variant classes 7 … 9)
```

Package dependency graph (no new edge in VisualCore; one new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (L1–L4, L6–L9) ◀─ VisualCoreRendering (HighlightUniforms, vc/highlight.glsl)
                                               ◀─ VisualCoreUI (SceneInputHost, SceneInteractionView)
BesselFountainCore ◀─ BesselFountainScene ◀─ BesselFountainExperience ─+▶ VisualCoreUI
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The highlight is the shared highlight uniforms per variant draw, with no mesh
rebuild. A highlight change moves only the highlighted part's renderer to its variant class (at most three variant
programs built, shared per class). The preview uses the drawing's `update(setting:)`, which follows the R03-G07-05
lifecycle: only changed parts are rebuilt through `FountainSceneCache`; release on memory warning; rebuild on context
loss; the unlit fallback. The input view owns no GL objects; `SceneInputHost` owns only notification tokens, removed
when the view leaves its window. The controller reads only snapshots and states; it never sees the drawing.

## Numeric stability

- **Dial split.** The split height b + 0.12 lies 0.12 above the plinth top; the mode beads span b … b + 0.12 and the
  level column starts at b. A hit exactly at b + 0.12 is the level dial (≥). Double error at these magnitudes (≤ 6
  world units) is ~1e-15, far below the 0.06 bead radius.
- **Crown, slab and ring split.** r = √(x² + z²) of the hit point; rings are 0.25 apart, so the nearest ring is
  argmin |r − 0.25 k| with a margin of 0.125, and ties (|Δ| equal within 1e-12) go to the lower index.
- **Twist ring.** The mode ring (radius 0.24) is small on screen; `RingTwist`'s minimum-extent guard returns nil and
  the travel is screen +x. When the camera zooms close enough for the ring to qualify, the clockwise rule applies.
- **Pending count.** `SteppedDrag` rounds half away from zero and clamps to ±1, so half a step of travel (12 points at
  the default 24) arms ±1.
- **Highlight strength.** `SelectionHighlight.strength(_:)` is 0 for a non-finite or non-positive gain and min(gain, 1)
  otherwise; strength 0 takes exactly the unhighlighted path, so the output is bit-equal.
- **Codes.** Emitter codes are decoded at scale 16 (≤ 9 codes), crown codes at 32 (≤ 17), slab codes at 16 (≤ 8),
  compared in integers after rounding (R03-G07-05 part codes).
- **Heights in texts.** units ÷ 1,024 is exact in Double for |units| ≤ 12,288; `%.2f` rounds half to even on the
  exact binary value, identical on host and simulators.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | touch hit nil → `.none` → `.empty` target; no action |
| Snapshot or state of another level | selection and pending cleared on the next `handle`; the touch already down sends nothing more |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Drag on a locked dial | `.blocked` → `lockSlot` and the text once; drag orbits; no action |
| Pending step refused by `stepped` | preview keeps the shown setting; cue once; on release the text; no action |
| Level ended | a twist explains once (ended-level text); nothing pending |
| `SteppedCommit` gives `.set` or nil | nothing sent (cannot occur with limit 1; a test forges it) |
| Preview compile throws | the preview keeps the shown setting; the pending count still commits on release |
| Lit drawing in fallback | highlight skipped; preview, announcement and accessibility value still made |
| Settings refused | a typed `FountainInputError` (`r3-g07.input`) at construction; the caller uses `.standard` |
| Shared flow given non-finite input | ignored event |
| Adopter behaviour drifts in a lift | its pinned transcript, scene or still digest fails; the lift is corrected, never the pin |

## Pre-mortem: Wave mathematics visual complexity

Six months from now, players on bf-081 step the wrong dial. Four emitters stand round a glowing basin whose terraced
water, gold crowns and amber lids fill the picture; each emitter's mode beads and level column are small beside the
fountain, and the beads of an emitter in front of the sheet overlap the water behind. A sweep meant for the level
starts on the plinth and changes the mode, reshaping the whole fountain; a crown sleeve in front of the water steals a
touch meant for a ring; a locked dial seems dead; a reading by colour alone (gold or dim) is useless to a colour-blind
player.

Mitigations here:

- exact depth picking on the part meshes, and the dial taken at touch-down (counterexamples 1 and 2);
- the clamp ±1, so a wild sweep costs one move at most and never runs into the limit or the pump unseen
  (counterexample 3);
- the preview draws the real result (the stepped emitter, the reshaped fountain, the crowns' and lids' states, the
  pump) before a move is spent, and a step the rules would refuse shows its cue instead;
- the highlight (gain 0.5, cap 0.40) marks the selected dial's beads, crown or slab only;
- a locked dial says why ("fixed", "plays one mode");
- readings use numbers and words ("reached", "touched"), never colour names;
- VoiceOver and the keyboard reach every dial, crown, slab and the pump without any pick.

Early warning: the picking fixtures on bf-081 and bf-041 (beads in front of the sheet, crowns in front of the water)
in SC-R03G0706-002, and the "sweep from the column drifting onto the plinth" transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `FountainShading`, `BesselFountainLook`, `BesselFountainLookTests`, API baseline, manifests, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | L1–L4, L6, L7, L9 sources and tests | shared pure |
| Agent B | L8 (`SelectionHighlight` range, `HighlightUniforms`, `vc/highlight.glsl`, their tests) | shared rendering |
| Agent B2 | L5 (`SceneInteractionView`, its tests) | shared iOS |
| Agents C1–C3 | adopters (Archipelago and Prism; Ripple, Helix and Spires; Locksmith) | after A, B2 installed |
| Agent D | Fountain `Picking`, `Interaction`, `InputMap` | after A installed |
| Agent E | `BesselFountainInteractionTests`, fixtures | host tests |
| Agent F | Fountain `InputView`, lit drawing and shader variants | after B, D |
| Agent G | `BesselFountainInputTests`, `BesselFountainLookParityTests` | simulator tests |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits. At most ten agents
run at once. Adopters start only after their shared piece is installed and its tests pass. Each file has one writer.

## Complexity Tracking

| Item | Why needed | Simpler alternative rejected because |
|---|---|---|
| Nine lifts and their adoption in six earlier games in one game gate | Owner reuse ruling (2026-12-03): lift any helper a second game would copy | Copying them into Bessel Fountain adds another copy of several, against rule 13 |

## Analysis amendments (2026-12-06, /speckit-analyze)

Checked read-only against `VisualCoreScenes` (ScenePicker+TouchPick, SteppedCommit, SelectionHighlight, VertexCode,
MeshSelection, TwistControlGesture, TwistTouchHandling), `VisualCoreRendering` (HighlightUniforms, `GLSL/vc`,
ShaderBundleTests), `VisualCoreUI.SceneInteractionView`, the ExperiencesRound03 manifest, Bessel Fountain's Core, Scene
and Experience sources, and Gradient Locksmith's highlight path.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | the snapshot's part meshes are uncoded (codes live only in `FountainPartCodes.coded(_:level:setting:)`: crowns scale 32, lids, emitters and pump 16); T-011 built element frames "from the coded triangles" without naming the source | T-011 names `FountainPartCodes.coded` and the scales |
| A2 | LOW | verified as the contract uses them: `ScenePicker.touchHit(touch:viewport:camera:among:touchRadius:fallbackEligible:) -> (id, point, meshFallback)?`, `VertexCode.code(uvx:scale:)`, `Mesh.subMesh(triangles:)`, `BesselFountainReplay.digest(_:actions:)`, `BesselFountainPlay.stepped(_:setting:slot:dial:direction:) -> Result<FountainSetting, FountainRejectReason>`, `BesselFountainState`, `FountainStateUniforms(level:setting:)`, `FountainSceneCache.snapshot(setting:tier:)`, `FountainProgramClass` 0 … 6 (backdrop 6) | as assumed; no change |
| A3 | LOW | `BesselFountainLitDrawing.update(setting:)` already requests the snapshot at the look's tier and recodes only changed parts | the preview-tier clarification holds with no drawing change |
| A4 | LOW | `vc/highlight.glsl` is included only by Gradient Locksmith's highlight variants (and its parity test); adding `vc_highlightCoveredRange` adds unused text there; no raw-source digest of those variants is pinned | T-006 reruns Locksmith's parity and lit still classes on both runtimes |
| A5 | LOW | Color Alchemy Spires' `slot(atWorldX:kinds:)` returns a non-optional `Int`; the shared `SceneNearest.index` returns nil for an empty or non-finite input | the adopter keeps its signature and its prior answer for those inputs (stale assumption below) |
| A6 | LOW | identity check: one unique mechanic (a stepped mode or level dial of an emitter re-shaping the whole fountain, judged at crowns and lids) and one shader signature (a dial highlight selected by a code range inside one emitter part) | recorded (research D11); no change |
| A7 | LOW | thread affinity and memory: the controller, picking and input map are value types without GL; `update(setting:)` and `setHighlight(_:gain:)` make no GL call; GLSL ES 3.00 (no `#version` in sources); iOS 27.2/26.5; no device identity: consistent across the artifacts | recorded; no change |

Stale assumptions to verify before execution (each proven by a named test, not by this text):

- the sign of `RingTwist` with axis (0, −1, 0) makes a clockwise sweep +1 and the level dial's screen +x travel makes a
  right sweep +1 (research D3) — T-012;
- the adopters' bodies are bit-equal to the lifts (Prism's `occurrence`, Spires' `slot(atWorldX:)` on empty or
  non-finite input, Archipelago's `isCrown` boundary) — their pinned digests and tests (T-009);
- program classes 7 … 9 are free in the fountain's drawing and the base programs' preprocessed sources are unchanged
  (T-025, the R03-G07-05 still digests);
- baseline `git diff --stat c92a857d7 -- Packages` is empty at the start of implement (T-001).

Re-run: after these edits no CRITICAL or HIGH finding remains; coverage FR-001 … 012 and SC-001 … 008 each map to at
least one task (31 tasks, one [device]).

## Implement amendments (2026-12-06, /speckit-implement round 1)

- L1 `SceneHitSplit.isUpper` keeps Archipelago's `isCrown` rule byte for byte: it reads y only (NaN false, +∞ true),
  not "false for every non-finite input" as first sketched.
- L2: Prism Symphony keeps its own `occurrence` body. It compares square-rooted distances (an index can differ on
  near-ties within about 1 ulp), returns the last occurrence for a NaN point and returns a centre rather than an index,
  so adopting `SceneNearest` could move its pinned digests. Spires adopts with `?? 0`; Locksmith adopts with a
  non-finite placeholder for a pin without a peg centre.
- L4 `decimal` formats the exact binary value with `String(format:)`, so an exact tie rounds to even; it does not
  reuse `AssistiveStep.format`, whose main path rounds half away from zero.
- L5 `TwistSelectionOutput` exposes `feedback: [Feedback]` instead of `feedbackIsEmpty`, plus a driver-side
  `TwistSelectionState`; a new file holds it and `SceneInteractionView.swift` is unchanged.
- L7: Locksmith adopts `unitStep` at its commit mapping only; its pending guard `abs(count) <= 1` accepts 0 and stays.
- Highlight of an over-white part: a passed crown (crownCore 1.4) already fits to white, so adding gold cannot show
  (bf-input-27, 27b: no crown highlight changed a frame). An uncapped class whose highlighted sum reaches linear
  luminance 1 shows its role at full saturation instead (`FountainShading.saturatedIfWhite`, GLSL
  `bf_highlightSaturated`): the selected passed crown turns from white to deep gold. Capped classes are unchanged.
- bf-041's two crowns sit inside the water column at its start setting and are covered from the authored camera; the
  input and still tests record such levels (`PROBE input-crowns-covered`) instead of requiring a tap or a visible
  highlight there; the crowns stay reachable through their accessibility elements and keys.
