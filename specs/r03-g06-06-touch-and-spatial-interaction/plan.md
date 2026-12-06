# Implementation Plan: R03-G06-06 — Gradient Locksmith: Touch and spatial interaction

**Branch**: `r03-g06-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-05 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has four parts and adds no target.

- **Lifts first (owner reuse ruling 2026-12-03; research D8).** The round-three copy check found nine bodies that
  Gradient Locksmith would otherwise copy from the earlier interactions. They move into VisualCore and the earlier
  games adopt them with their public API, pinned transcript digests, scene digests, stills and tests unchanged:
  - L1–L7 are pure, in VisualCoreScenes: the ring twist from a camera with the near-centre rule, the wrapped place,
    selection cycling, the level-ended text, the settings check, the touch pick and the aspect reframe.
  - L8 is the highlight: `SelectionHighlight.raisedCap` and `covered` (VisualCoreScenes), plus `HighlightUniforms` and
    `vc/highlight.glsl` (VisualCoreRendering).
  - L9 is the input-view body: `SceneInteractionDriving` and `SceneInteractionView<Driver>` (VisualCoreUI).
- **Locksmith pure layer (`GradientLocksmithScene`).** It has three files:
  - `GradientLocksmithPicking`: pickables, the pin split, the twist ring per wheel, targets;
  - `GradientLocksmithInteraction`: the controller on `TwistControlGesture<LockControl>`, selection, the pending turn,
    the preview offsets, camera and feedback;
  - `GradientLocksmithInputMap`: key bindings, accessibility controls, readings, refusal and commit texts.

  `LockShading` gains the highlight term.
- **Locksmith iOS layer (`GradientLocksmithExperience`).** `GradientLocksmithInputView` on `SceneInteractionView`, and
  the lit drawing's highlight variants (classes 5 … 7, `#define LOCK_HIGHLIGHT`) with `setHighlight(_:gain:)`.
- **Evidence.** Host transcripts, simulator adapter tests, highlight parity and real GL stills on iOS 27.2 and 26.5.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the highlight variants.
- **Dependencies:**
  - VisualCoreScenes already has `TwistControlGesture`, `GestureArbiter`, `ScenePicker` (with
    `nearestProjectedMesh`), `BoundedOrbit`, `CameraGestureMap`, `SteppedDrag`, `RingTwist`, `SteppedCommit`,
    `SceneKeyBinding`, `SceneAnnouncements`, `SceneControls`, `SphereFraming`, `SelectionHighlight` and
    `SceneInputRanges`. It gains the L1–L8 additions and `SceneSelectionCycle`.
  - VisualCoreRendering gains `HighlightUniforms` and `vc/highlight.glsl`.
  - VisualCoreUI (`SceneInputHost`, `SceneInputBridge`) gains `SceneInteractionView`.
  - `GradientLocksmithScene` already links VisualCoreScenes, VisualCoreMath and GradientLocksmithCore.
  - `GradientLocksmithExperience` and its tests gain `VisualCoreUI` (iOS only), as the earlier games' did.
  - `GradientLocksmithSceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (spec clarification: nothing persisted).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "<the new test classes>"` (quickstart);
  - ci-local halves a and b of R03-G06-05 (b gains `GradientLocksmith`, which it already holds).
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5:
  - `Packages/VisualCoreRendering`: `VisualCoreUITests/SceneInteractionViewTests`, `SceneInputHostTests`, and
    `VisualCoreRenderingTests/HighlightUniformsTests` with the shader bundle test;
  - `Packages/ExperiencesRound03`: Gradient Locksmith's interaction, input, parity and lit still classes; the
    adopters' input, interaction, parity and still classes in their own chunks.

  The seven-step reference regression runs in two chunks because shared VisualCore files change (rule 13).
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS views compile to nothing there).
- **Performance goals:**
  - one pick per touch-down over at most 12 pickables, and O(1) other work per moved event;
  - a preview change hands the turned offsets to `update(offsets:)`, which recodes at most the moved wheel parts
    (at most 5) through `LockSceneCache`, coalesced per frame;
  - latency is device-only.
- **Constraints:** one action per gesture, key press or adjustment; deterministic transcripts; no clock reads in pure
  layers; one writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, one flow (arbiter, orbit, phase) and at most 12 pickables referencing the
  snapshot's meshes: well under 1 MB. The preview reuses the drawing's cache.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G06.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader variant uniform; the preview is the compiler's own parts; stills are renderer output |
| Reuse (XIII) | pass: the twist flow, picker, orbit, key bindings, announcements and bridge are reused; nine bodies the game would copy are lifted, and the earlier copies adopt them |
| Truth separate from picture | pass: the controller only returns R03-G06-01 actions; the camera and preview never alter state |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via the bridge's grown frames |
| Evidence (IX) | pass: host and simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 16 transcripts, 192 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/
  SteppedControls.swift            (agent A) L1 RingTwist camera init, usable(at:touchRadius:)
  SteppedCommit.swift              (agent A) L2 wrap(_:places:)
  SceneSelectionCycle.swift        (agent A) L3 new
  SceneAnnouncements+LevelEnded.swift (agent B) L4 new: SceneAnnouncements.levelEnded(failed:)
  SceneInputRanges.swift           (agent B) L5 firstRefusal(_:)
  ScenePicker+TouchPick.swift      (agent B) L6 new
  SphereFraming.swift              (agent B) L7 reframed(_:centre:radius:aspect:)
  SelectionHighlight.swift         (agent B) L8 raisedCap, covered
Packages/VisualCore/Tests/VisualCoreScenesTests/
  RingTwistCameraTests.swift, SteppedCommitWrapTests.swift, SceneSelectionCycleTests.swift            (agent A)
  SceneAnnouncementsLevelEndedTests.swift, SceneInputRangesRefusalTests.swift,
  ScenePickerTouchPickTests.swift, SphereFramingReframedTests.swift, SelectionHighlightCoverageTests.swift (agent B)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/HighlightUniforms.swift   (agent C) L8
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/highlight.glsl     (agent C) L8
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HighlightUniformsTests.swift (agent C; GPU parity)
Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInteractionView.swift       (agent D) L9
Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInteractionViewTests.swift (agent D)
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) VisualCoreUI, test resources
  PrismSymphony/Scene/*Picking, *Interaction, *InputMap; Experience/*Shaders   (agent E, after A, B, C) L1–L6, L8
  RippleClockwork/Scene/*Picking, *Interaction, *InputMap; Experience/*Shaders (agent E)
  HarmonicArchipelago/Scene/*Picking, *Interaction, *InputMap                  (agent F, after A, B) L1–L7
  HarmonicHelix/Scene/*Picking, *Interaction, *InputMap                        (agent F) L2–L4, L6
  ColorAlchemySpires/Scene/*Picking, *Interaction, *InputMap; Experience/*Shaders (agent G, after A, B, C) L3–L8
  PrismSymphony, HarmonicArchipelago, ColorAlchemySpires Experience/*InputView (agent H, after D) L9
  GradientLocksmith/Scene/GradientLocksmithPicking.swift               (agent I, after A, B) picking, targets
  GradientLocksmith/Scene/GradientLocksmithInteraction.swift           (agent I) controller, settings, output
  GradientLocksmith/Scene/GradientLocksmithInputMap.swift              (agent I) bindings, controls, texts
  GradientLocksmith/Scene/LockShading.swift, GradientLocksmithLook.swift (lead) highlight term
  GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift (agent J) transcripts, picking, refusals
  GradientLocksmith/SceneTests/Fixtures/interaction-transcripts.json   (agent J) schema 1
  GradientLocksmith/SceneTests/GradientLocksmithLookTests.swift        (lead) highlight twin cases; digests unchanged
  GradientLocksmith/Experience/GradientLocksmithInputView.swift        (agent K, after D, I) UIKit adapter
  GradientLocksmith/Experience/GradientLocksmithLitDrawing.swift, GradientLocksmithShaders.swift (agent K) variants
  GradientLocksmith/ExperienceTests/GradientLocksmithInputTests.swift  (agent K2) input view, stills
  GradientLocksmith/ExperienceTests/GradientLocksmithLookParityTests.swift (agent K2) highlighted wheel, pin, belt
docs/api/visualcore-public-api.txt                                     (lead) baseline
docs/apps/gradient-locksmith/stills-input/<runtime>/*.png              (lead) evidence
docs/apps/<game>/package-manifest.json                                 (lead) rewritten for each changed game
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ GradientLocksmithInputView : SceneInteractionView<Interaction>
          │ PointerEvent                       (SceneInputHost: touch ids, focus/resign, element refresh)
          ▼
 GradientLocksmithInteraction ── first began ─▶ GradientLocksmithPicking.pick ─▶ ScenePicker.touchPick (L6)
          │                                     │ pins hit → nearest peg; wheel, belt, hub by id
          │                                     ▼ target(_:) → TwistTarget<LockControl>
          │                                       free wheel: .control(w, twist: RingTwist(camera form, L1)
          │                                                    .usable(at:touchRadius:), limit: 1)
          │                                       fixed/geared: .control(w, nil, 0)
          │                                       pin, belt: .selectable; hub: .blocker
          ▼
 TwistControlGesture<LockControl> (unchanged): arbiter, BoundedOrbit + CameraGestureMap, SteppedDrag clamp ±1
          ▼ events {select, pending, commit, blocked, discardPending, clearSelection, explain}, camera
   commit(w, k)  ─▶ SteppedCommit.resolve(r_w, k, S) = .step(k) ─▶ .turn(wheel: w, direction: k, "wheel.w", tick)
   blocked(w)    ─▶ cue lockWheel | showDriver(d) + text (no action)
          ▼
   LockInteractionOutput { ≤1 action, selection, pending, cameraChanged, feedback }
          │                                            │
          ▼ caller (presenter later; tests now)        ▼ previewOffsets(state) = turned(level, offsets, w, k)
   GradientLocksmithPlay.apply ─▶ state ─▶ accepted(_:state:) ─▶ reading / commit text
                                 └▶ ActionRejected ─▶ rejected(_:action:state:) ─▶ cue + text
          ▼
   GradientLocksmithLitDrawing.update(offsets:) + setHighlight(selection, gain) ─▶ GL (variant classes 5 … 7)
```

Adopters after the lifts:

```text
Prism / Ripple / Archipelago picking .twist(...)       ─▶ RingTwist(camera form) + usable(at:touchRadius:)   L1
five games' wrapped place, cycling, level-ended text   ─▶ SteppedCommit.wrap, SceneSelectionCycle,
                                                          SceneAnnouncements.levelEnded                      L2–L4
three settings inits (not Archipelago's)              ─▶ SceneInputRanges.firstRefusal (same order, errors) L5
five *Picking target bodies                            ─▶ ScenePicker.touchPick (same fallback predicates)  L6
Archipelago / Spires reframe                           ─▶ SphereFraming.reframed                            L7
Spires highlight cap, writer, GLSL want blocks         ─▶ SelectionHighlight.raisedCap/covered,
   Prism / Ripple strength writers                        HighlightUniforms, vc_highlightCovered            L8
Prism / Archipelago / Spires input views               ─▶ SceneInteractionView<Driver>                      L9
```

Package dependency graph (no new edge in VisualCore; one new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (L1–L8 pure) ◀─ VisualCoreRendering (HighlightUniforms, vc/highlight.glsl)
                                               ◀─ VisualCoreUI (SceneInputHost, SceneInteractionView)
GradientLocksmithCore ◀─ GradientLocksmithScene ◀─ GradientLocksmithExperience ─+▶ VisualCoreUI
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The highlight is two uniforms per variant draw, with no mesh rebuild. A
highlight change moves only the highlighted parts' renderers to their variant class (at most three variant programs
built, shared per class). The preview uses the drawing's `update(offsets:)`, which follows the R03-G06-05 lifecycle:
only moved wheels are recoded through `LockSceneCache`; release on memory warning; rebuild on context loss; the unlit
fallback. The input views own no GL objects; `SceneInputHost` owns only notification tokens, removed when the view
leaves its window. The controller reads only snapshots and states; it never sees the drawing.

## Numeric stability

- **Pin split.** The pin of a pins hit is argmin over p of |hit − c_p|², ties to the lower p. The peg centre c_p is
  at the pin's seam radius and spoke angle, at the peg's mid height. With S ≤ 12 and seams 0.60 apart, neighbouring
  pegs are at least 2 · 1.05 · sin(π/12) ≈ 0.54 apart, far above Double error.
- **Twist ring.** The ring sits at y = 0.18 with radius a_w + 0.25 ≥ 0.75. The camera's authored pitch is 0.35 rad,
  so the ring's projected extent is well above the touch radius on D3's smallest viewport. Edge-on views fall back to
  screen +x travel through `RingTwist`'s own guard.
- **Pending count.** `SteppedDrag` rounds half away from zero and clamps to ±1, so a sweep of half a step travel
  (12 points at the default 24) arms ±1.
- **Highlight strength.** `SelectionHighlight.strength(_:)` is 0 for a non-finite or non-positive gain and min(gain, 1)
  otherwise. The highlight term adds strength · role before the cap and raises the class cap with `raisedCap`.
  Strength 0 takes exactly the unhighlighted path, so the output is bit-equal.
- **Pin code.** `vc_highlightCovered` compares the decoded pin code (`vc_vertexCode(uv.x, 64)`) with
  int(floor(u_highlightCode + 0.5)) in integers.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | `touchPick` nil → `.none` → `.empty` target; no action |
| Snapshot or state of another level | selection and pending cleared on the next `handle`; the touch already down sends nothing more |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Drag on a fixed or geared wheel | `.blocked` → `lockWheel` or `showDriver(d)` and the text once; drag orbits; no action |
| Level ended | a twist explains once (`SceneAnnouncements.levelEnded`); nothing pending |
| `SteppedCommit` gives `.set` or nil | nothing sent (cannot occur with limit 1; a test forges it) |
| Lit drawing in fallback | highlight skipped; preview, announcement and accessibility value still made |
| Settings refused | a typed `LockInputError` (`r3-g06.input`) at construction; the caller uses `.standard` |
| Shared flow given non-finite input | ignored event |
| Adopter behaviour drifts in a lift | its pinned transcript, scene or still digest fails; the lift is corrected, never the pin |

## Pre-mortem: Chromatic logic visual complexity

Six months from now, players on gl-081 turn the wrong wheel. Six concentric glass rings in twelve iridescent hues lie
under a glass hub, with pegs glowing on every seam and gold belts crossing above. A sweep that starts on a thin outer
ring lands on its neighbour, and a peg in front of a ring steals the touch. A geared wheel seems dead, and a reading
by colour alone is useless to a colour-blind player.

Mitigations here:

- exact depth picking on the part meshes; the turned wheel is the one under the touch-down (counterexamples 1 and 2);
- the clamp ±1, so a wild sweep costs one move at most (counterexample 3);
- the preview draws the real result (the turned wheel, its geared followers and the re-judged pins) before a move is
  spent;
- the highlight (gain 0.5, cap 0.40) marks the wheel and its belt, or the single peg;
- a geared wheel names its driver and flashes it (`showDriver`) instead of doing nothing;
- readings use numbers, glyph names and "holds" or "differs", never colour names;
- VoiceOver and the keyboard reach every wheel and pin without any pick.

Early warning: the picking fixtures on gl-081 and gl-041 (pegs in front of outer wheels) in SC-R03G0606-002, and the
"sweep drifting outward" transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `LockShading`, `GradientLocksmithLook`, `GradientLocksmithLookTests`, API baseline, manifests, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | L1–L3 sources and tests | shared pure |
| Agent B | L4–L8 pure sources and tests | shared pure |
| Agent C | `HighlightUniforms`, `vc/highlight.glsl`, their tests | shared rendering |
| Agent D | `SceneInteractionView` and its tests | shared iOS |
| Agent E | Prism and Ripple adoption (scene files, shaders) | after A, B, C installed |
| Agent F | Archipelago and Helix adoption (scene files) | after A, B installed |
| Agent G | Spires adoption (scene files, shaders) | after A, B, C installed |
| Agent H | Prism, Archipelago and Spires input views on `SceneInteractionView` | after D installed |
| Agent I | Locksmith `Picking`, `Interaction`, `InputMap` | after A, B installed |
| Agent J | `GradientLocksmithInteractionTests`, fixtures | host tests |
| Agent K | Locksmith `InputView`, lit drawing and shader variants | after D, I |
| Agent K2 | `GradientLocksmithInputTests`, `GradientLocksmithLookParityTests` | simulator tests |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits. At most ten agents
run at once. Adopters start only after their shared piece is installed and its tests pass. Each adopter's file has one
writer: E, F, G and H never share a file. Any input view that H rewrites is untouched by E, F and G.

## Complexity Tracking

| Item | Why needed | Simpler alternative rejected because |
|---|---|---|
| Nine lifts and their adoption in five games in one game gate | Owner reuse ruling (2026-12-03): lift any helper a second game would copy | Copying them into Gradient Locksmith adds a sixth copy of several, against rule 13 |

## Analysis amendments (2026-12-05, /speckit-analyze)

Checked read-only against `VisualCoreScenes` (SteppedControls, SteppedCommit, SceneInputRanges, SelectionHighlight,
SphereFraming, ScenePicker, ScenePicker+MeshFallback, TwistControlGesture, SceneControls),
`VisualCoreMath.OrbitCamera`, `VisualCoreRendering` (ShaderBundle, `GLSL/vc`, ShaderBundleTests),
`VisualCoreUI.SceneInputHost`, the ExperiencesRound03 manifest, Gradient Locksmith's Scene and Experience sources,
and Color Alchemy Spires' highlight path.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | HIGH | `SceneAnnouncements` is declared in `SteppedControls.swift` (line 236), not `SceneControls.swift`; that file is agent A's (L1 `RingTwist`), so L4 would give it two writers | L4 goes into a new file `SceneAnnouncements+LevelEnded.swift` (agent B); plan structure, tasks ownership and the contract updated |
| A2 | MEDIUM | the lit drawing draws by `GradientLocksmithShaders.programOrder` [4, 0, 1, 2, 3] from `programSources`; T-028 did not say the variants join both | T-028: 5, 6, 7 appended to `programOrder` and `programSources`; base classes 0 … 4 (backdrop 4) unchanged, so the five R03-G06-05 programs keep their preprocessed sources |
| A3 | LOW | a new `vc/*.glsl` must be added to the explicit include list of `ShaderBundleTests.swift` (last: `vc/glass.glsl`, R03-G06-05); T-007 named "the shader bundle test" without its file or owner | T-007 names the file; agent C owns that one-line addition |
| A4 | LOW | verified as the contract uses them: `ScenePicker.minimumTouchRadius` 22, `pick(touch:viewport:viewProjection:among:touchRadius:)` throws `ScenePickError` below it, `nearestProjectedMesh(touch:viewport:viewProjection:…)`, `PickShape.sphere(center:radius:)` and `.mesh`, `SelectionHighlightCap.value` 0.40, `SteppedCommit.resolve(current:count:places:)`, `SceneInputRanges` touch radius 22 … 44, step travel 8 … 64, highlight gain 0 … 1, `SceneKeyBinding` (SteppedControls.swift), `ObjectControl`/`ControlAction` (SceneControls.swift), `LockShading.color(class:normal:toViewer:…)`/`linear(…)`, `OrbitCamera.eye`/`view()`/`projection(aspect:)` for the L1 camera form | as assumed; no change |
| A5 | LOW | manifest: `GradientLocksmithScene` already depends on `VisualCoreScenes`; `GradientLocksmithExperience` lacks `VisualCoreUI`; `GradientLocksmithSceneTests` has no resources | T-002 already adds both; no change |
| A6 | LOW | identity check: one unique mechanic (stepped twist of a free wheel that drags its geared wheels, judged at pins on the seams) and one shader signature (a per-pin highlight selected by pin code inside the single merged pins part, `LOCK_HIGHLIGHT` variant 6) — no other game highlights by element code inside one part | recorded; no change |
| A7 | LOW | thread affinity and memory: the controller, picking and input map are value types without GL; `update(offsets:)` and `setHighlight(_:gain:)` make no GL call (renderers rebuilt at the next draw on the GL context's thread, as Spires); bundles, path layout, iOS 27.2/26.5 runtimes, GLSL ES 3.00 (no `#version` in sources), no device identity: consistent across the artifacts | recorded; no change |

Stale assumptions to verify before execution (each proven by a named test, not by this text):

- the sign of `RingTwist.travel` (sense · delta · perp(p − c)/|p − c|, perp(x, y) = (y, −x), screen y down) with axis
  (0, −1, 0) makes a clockwise sweep +1 (research D3) — T-003's camera-form case and T-015's quarter-circle sweep;
  if it is −1 the axis becomes +y (no sign flip outside the shared piece) and D3 is amended;
- the earlier games' adopted bodies are bit-equal to the lifts — their pinned digests and stills (T-011, T-012);
- program classes 5 … 7 are free in the lock's drawing and the base programs' preprocessed sources are unchanged
  (T-028, the R03-G06-05 still digests);
- baseline `git diff --stat 7fe273e2a -- Packages` is empty at the start of implement (T-001).

Re-run: after these edits no CRITICAL or HIGH finding remains; coverage FR-001 … 012 and SC-001 … 008 each map to at
least one task (33 tasks, one [device]).

### Implement round 1 amendments (2026-12-05)

| ID | Finding | Resolution |
|---|---|---|
| I1 | L5: Prism, Ripple and Spires check each field (finite and in range together) in field order; Archipelago checks every field finite first; the two orders refuse differently when an out-of-range field precedes a non-finite one | `firstRefusal` takes the per-field order; Archipelago keeps its body (adoptions stay bit-equal) |
| I2 | L6: Archipelago's crown rule must know whether the mesh fallback supplied the hit | `ScenePicker.touchHit(…) -> (id, point, meshFallback)?` added; `touchPick` delegates to it |
| I3 | L8: `covered` compares the rounded want ⌊want + 0.5⌋ (as Spires' GLSL), not the raw float | the CPU twin and `vc_highlightCovered` both round; parity rows pin want −0.25 |
| I4 | LockShading pins role: the stem colour would shift a ring's hue past 15° | ring and dim add their hue colour, the stem silver (research D6) |
| I5 | L9: the three views' `time` filters compare the output with the driver before the call; their reframe and key tables are part of the shared body; an actor-isolated protocol would isolate the pure Scene interactions | `SceneInteractionDriving` is not actor-isolated and adds `camera`, `reframe(viewport:)` (default no-op), `keyBindings`, `keyTitle(_:)`, `resetViewCommand` and `isQuiet(_:before:)`; the view sets its driver through `replaceDriver(_:)` and `setScene(snapshot:state:tick:)` (agent D's NOTES drive agent H) |
| I6 | L8 in Ripple: its `setHighlight` did not cap a gain above 1; `HighlightUniforms.set` writes min(gain, 1) | adopted: the only callers pass 0 or `SelectionHighlight.strength` (0 … 1), so every written value is unchanged; the doc says so |
| I7 | L8 GLSL in Spires: `vc/highlight.glsl` expands into the shared `partMain`, which changes the pinned raw-source digests of eight Spires fragments (`ColorAlchemySpiresGoldenFrameTests`) and two source assertions of R03-G05-06 | Spires adopts only the Swift side of L8 (`raisedCap`, `HighlightUniforms`); its two GLSL `want` blocks stay (sealed pins are never re-recorded, rule 10); Gradient Locksmith is the include's first user |

## Implement round 2 amendments (2026-12-05)

- I8 (T-036): `SphereFramer.reframe` refuses while a pointer is down; Harmonic Archipelago, which lacked that guard,
  now has it through the shared body (no test reframed mid-touch, so no pin moved).
- I9 (T-037): only the history names, bindings and the nudge and digit place are shared; the undo, redo, restart,
  check and reset-view arms stay per game (Gradient Locksmith passes control labels, Color Alchemy Spires keeps its
  pending state, each resets its own camera flow). Color Alchemy Spires' digits arm a kind and do not use `place`.
- I10 (T-040): Ripple Clockwork keeps its own lit lifecycle: a sheet build failure leaves its other parts lit, and its
  part-build counters exclude the sheet; it adopts only `GlowLitScene`. Harmonic Helix's lit drawing now builds through
  `LitPartDrawing`; on the never-taken failure paths an include expansion error reports as a compile error.
- I11 (T-039): when a still cannot be written to the folder, the shared `StillProbe.publish` prints no PROBE line
  (the copies printed first); stills are written only on demand, so no evidence run is affected.
- I12 (evidence): a whole-game simulator pass is three runs (every class but the still and memory suites, the still
  suites, the memory suites); together they fail `releaseAndRebuild` with `.readback` (docs/automatedtesting.md).

## Implement round 3 amendments (2026-12-05)

- I13 (T-043): a public protocol over a public interaction struct needs public witnesses, so `session`, `lastState`,
  `lastTick` and `apply(_:state:tick:)` of Gradient Locksmith, Harmonic Archipelago and Prism Symphony (and
  Archipelago's `ArchipelagoGestureID`) are public now; Prism Symphony declares its no-op `reframe(viewport:)` itself
  because `TwistTouchHandling` and `SceneInteractionDriving` both give a default.
- I14 (T-045, T-046): the shared F015 body and the accessibility parity runner report their expectations after the
  whole script instead of between steps; the assertions, their texts and every PROBE line are unchanged.
- I15 (T-044): Harmonic Helix's checkpoint now reads the core digest, then the frame, then the accessibility text (the
  shared order); the frame drawing does not touch the accessibility elements, so its PROBE lines are unchanged.

## Implement round 4 amendments (2026-12-05)

- I16 (T-048, T-049, T-052): the shared element, camera-drag and highlight-parity checks return their failure texts
  and the games record each with `Issue.record`; the texts are byte-identical, only the report kind changes.
- I17 (T-049): Ripple Clockwork's camera drag checks only the orbit and the names (no Reset view step), so it keeps its
  own short body; Gradient Locksmith, Color Alchemy Spires and Harmonic Archipelago share `checkCameraDrag` through
  `CameraDragStyle`.
- I18 (T-053): the F011 accessibility-turn body is shared by all five round-three games that had it (the task named
  two; Prism Symphony, Harmonic Archipelago and Color Alchemy Spires had the same body and adopt it too).

## Implement round 5 amendments (2026-12-06)

- I19 (T-056, supersedes I17): Harmonic Helix and Ripple Clockwork share `SceneAccessibilityProbe.checkOrbitDrag`
  (orbit moved, no action, orbit equals the pure one), which reads the view's orbit through its driver.

