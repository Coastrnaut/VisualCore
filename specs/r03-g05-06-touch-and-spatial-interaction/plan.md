# Implementation Plan: R03-G05-06 — Color Alchemy Spires: Touch and spatial interaction

**Branch**: `r03-g05-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-05 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has four parts and adds no target.

- **Shared carry flow (VisualCoreScenes, clarification 1, FR-R03G0506-012).** `CarryGesture<Source, Target>` is the
  touch-phase machine of pick-up-and-drop: one `GestureArbiter` over `GestureDeclaration.sceneDefaults`, the
  `BoundedOrbit` with `CameraGestureMap.standard`, a touch-down `CarryTarget`, hover targets asked of the game on
  every carrying move, one drop on release. `TwistControlGesture` is not touched.
- **Shared selection and input pieces (owner reuse ruling 2026-12-03; research D8, D9).** Four games already repeat
  the same selection-gain clamp, the same raised cap 0.40 and the same input-setting ranges and checks, and four
  input views repeat the same UIKit plumbing (touch ids, focus and resign observers, the accessibility refresh that
  updates elements in place). Color Alchemy Spires would be the fifth copy, so these are lifted first:
  `SelectionHighlight` and `SceneInputRanges` (VisualCoreScenes, pure) and `SceneInputHost` (VisualCoreUI, iOS).
  Prism Symphony, Ripple Clockwork, Harmonic Archipelago and Harmonic Helix adopt them with their public API, pinned
  digests, stills and tests unchanged.
- **Spires pure layer (`ColorAlchemySpiresScene`).** `ColorAlchemySpiresPicking` (pickables, tray slot split, targets),
  `ColorAlchemySpiresInteraction` (pointer controller over `CarryGesture`, selection, armed kind, carry preview,
  camera, feedback) and `ColorAlchemySpiresInputMap` (key bindings, accessibility controls, readings, refusal texts,
  input settings). `SpireShading` gains the highlight term (gain · role, cap raised to `SelectionHighlight.cap`) and
  the code-limited tray highlight.
- **Spires iOS layer (`ColorAlchemySpiresExperience`).** `ColorAlchemySpiresInputView` over `SceneInputHost` and the
  shared bridge, and the lit drawing's `u_highlight` and `u_highlightCode` uniforms with `setHighlight(_:gain:)`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the two uniforms added to the lit fragments.
- **Dependencies:**
  - `VisualCoreScenes` already has `GestureArbiter`, `GestureDeclaration.sceneDefaults`, `ScenePicker` (with
    `nearestProjectedMesh`), `BoundedOrbit`, `CameraGestureMap`, `PointerEvent`, `SceneKeyBinding`,
    `SceneAnnouncements` and `SceneControls`; it gains `CarryGesture`, `SelectionHighlight` and `SceneInputRanges`.
  - `VisualCoreUI` already has `SceneInputBridge` (`ScenePointerIDs`, `SceneKeyCommands`, `SceneAccessibility`,
    `SceneTextSize`); it gains `SceneInputHost`.
  - `ColorAlchemySpiresScene` already links VisualCoreScenes, VisualCoreMath and ColorAlchemySpiresCore.
  - `ColorAlchemySpiresExperience` and its tests gain `VisualCoreUI` (iOS only), as the earlier games' did.
  - `ColorAlchemySpiresSceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (clarification 4).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "CarryGestureTests|SelectionHighlightTests|SceneInputRangesTests"`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter "ColorAlchemySpires|PrismSymphony|RippleClockwork|HarmonicArchipelago|HarmonicHelix"`
    (ci-local-a and ci-local-b of R03-G05-05).
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5:
  - `Packages/VisualCoreRendering`: `VisualCoreUITests/SceneInputHostTests` and `SceneInputBridgeTests`;
  - `Packages/ExperiencesRound03`: `ColorAlchemySpiresSceneTests/ColorAlchemySpiresInteractionTests`,
    `ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests`,
    `ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLookParityTests`, and the four adopters' `*InputTests`,
    `*InteractionTests` and `*LookParityTests` classes.
  The interaction and input classes run on both runtimes because SC-R03G0506-001, 006 and 008 name them; the
  seven-step reference regression runs in two chunks because shared VisualCore files change (rule 13).
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS views compile to nothing there).
- **Performance goals:** one pick per touch-down and at most one per carrying move over ≤ 49 pickables
  (clarification 5); O(1) other work per moved event; a preview change hands the preview stacks to the drawing's
  `update(stacks:)`, which rebuilds at most one plinth part and the tray part through `SpireSceneCache`, coalesced
  per frame; latency is device-only.
- **Constraints:** one action per gesture, tap or press; deterministic transcripts; no clock reads in pure layers;
  one writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, one flow (arbiter, orbit, phase) and ≤ 49 pickables that reference the
  snapshot's part meshes (no copies): well under 1 MB. The preview reuses the drawing's `SpireSceneCache`.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G05.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader uniform; the preview is the compiler's own parts; stills are renderer output |
| Reuse (XIII) | pass: the picker, mesh fallback, arbiter, orbit, key bindings, announcements, bridge and accessibility are reused; the carry flow is written once in VisualCore; the selection clamp, cap, input ranges and input-view plumbing are lifted from four games, not copied a fifth time |
| Truth separate from picture | pass: the controller only returns R03-G05-01 actions; the camera and preview never alter state |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via the bridge's grown frames |
| Evidence (IX) | pass: host and simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 16 transcripts, ≤ 192 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/CarryGesture.swift               (agent A) shared carry flow, pure
Packages/VisualCore/Tests/VisualCoreScenesTests/CarryGestureTests.swift       (agent A)
Packages/VisualCore/Sources/VisualCoreScenes/SelectionHighlight.swift         (agent B) clamp, cap, selected key
Packages/VisualCore/Sources/VisualCoreScenes/SceneInputRanges.swift           (agent B) shared setting ranges, check
Packages/VisualCore/Tests/VisualCoreScenesTests/SelectionHighlightTests.swift (agent B)
Packages/VisualCore/Tests/VisualCoreScenesTests/SceneInputRangesTests.swift   (agent B)
Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInputHost.swift        (agent C) touch ids, observers, refresh
Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInputHostTests.swift (agent C)
Packages/ExperiencesRound03/
  Package.swift                                                     (lead) VisualCoreUI, test resources
  PrismSymphony/…Interaction.swift, …LitDrawing.swift               (agent G, after B) adopt SelectionHighlight, ranges
  RippleClockwork/…Interaction.swift, …LitDrawing.swift             (agent G, after B)
  HarmonicArchipelago/…Interaction.swift, …LitDrawing.swift, ArchipelagoShading.swift (agent G, after B)
  HarmonicHelix/…Interaction.swift                                  (agent G, after B) ranges only (its rim stays)
  PrismSymphony/…InputView.swift, RippleClockwork/…InputView.swift  (agent H, after C) adopt SceneInputHost
  HarmonicArchipelago/…InputView.swift, HarmonicHelix/…InputView.swift (agent I, after C)
  ColorAlchemySpires/Scene/ColorAlchemySpiresPicking.swift          (agent D, after A, B) pickables, slot split
  ColorAlchemySpires/Scene/ColorAlchemySpiresInteraction.swift      (agent D) controller, settings, output, preview
  ColorAlchemySpires/Scene/ColorAlchemySpiresInputMap.swift         (agent D) key bindings, controls, texts
  ColorAlchemySpires/Scene/SpireShading.swift, ColorAlchemySpiresLook.swift (lead) highlight term
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift   (agent E) transcripts, picking, refusals
  ColorAlchemySpires/SceneTests/Fixtures/interaction-transcripts.json      (agent E) schema 1
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresLookTests.swift   (lead) highlight cases; digest unchanged
  ColorAlchemySpires/Experience/ColorAlchemySpiresInputView.swift   (agent F, after C, D) UIKit adapter
  ColorAlchemySpires/Experience/ColorAlchemySpiresLitDrawing.swift, ColorAlchemySpiresShaders.swift (agent F)
  ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresInputTests.swift      (agent K) input view, stills
  ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift (agent K) highlighted cell, beam, slot
docs/api/visualcore-public-api.txt                                  (lead) baseline
docs/apps/color-alchemy-spires/stills-input/<runtime>/*.png         (lead) evidence
docs/apps/<game>/package-manifest.json                              (lead) rewritten for each adopter
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ ColorAlchemySpiresInputView ── SceneInputHost (touch ids, focus and
          │ PointerEvent                    │ SpireKeyCommand                 resign observers, element refresh)
          ▼                                 ▼
 ColorAlchemySpiresInteraction ── first began ─▶ ColorAlchemySpiresPicking ─▶ ScenePicker (part meshes)
          │                                       │ tray hit → slot by world x; cell, beam by part index
          │ carrying move ─▶ dropTarget(at:) ─────┘ (same picker, touch-down snapshot)
          ▼
 CarryGesture<SpireSource, SpireDrop> (VisualCoreScenes): GestureArbiter, BoundedOrbit + CameraGestureMap
          ▼ CarryGestureOutput {select, hover, drop, blocked, cancelCarry, clearSelection, explain, camera}
   drop(.tray(k), .cell(c))   ─▶ .place(cell: c, kind: k)
   drop(.plinth(c), .tray)    ─▶ .lift(cell: c)
   tap  armed k, .cell(c)     ─▶ .place(cell: c, kind: k);  tap .tray(k) with plinth c selected, top kind k ─▶ .lift
          ▼
   SpireInteractionOutput { ≤1 ColorAlchemySpiresAction, selection, armed, preview, cameraChanged, feedback }
          │                                          │
          ▼ caller (presenter later; tests now)      ▼
   ColorAlchemySpiresPlay.apply ─▶ state / ActionRejected ─▶ interaction.rejected(_:action:state:) ─▶ cue + text
          │
          ▼ previewStacks(state) ─▶ ColorAlchemySpiresLitDrawing.update(stacks:) + setHighlight ─▶ GL
```

Adopters after the lifts:

```text
Prism / Ripple / Archipelago lit drawings: setHighlight / setSelection ─▶ SelectionHighlight.set(_:gain:)
   (same clamp, same per-part gain; byte-identical uniforms; stills unchanged)
ArchipelagoShading.selectionCap ─▶ SelectionHighlight.cap (0.40, unchanged)
*InputSettings ranges and checks ─▶ SceneInputRanges (same ranges, same order, same typed errors)
*InputView touch forwarding, observers, refreshAccessibility ─▶ SceneInputHost (same outputs, same element models)
```

Package dependency graph (no new edge in VisualCore; one new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (CarryGesture, SelectionHighlight, SceneInputRanges) ◀─ VisualCoreUI
                                                                     (SceneInputBridge, SceneInputHost)
ColorAlchemySpiresCore ◀─ ColorAlchemySpiresScene ◀─ ColorAlchemySpiresExperience ─+▶ VisualCoreUI
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The highlight is two uniforms per part draw, with no rebuild. The preview uses
the drawing's `update(stacks:)`, which follows the R03-G05-05 lifecycle (only changed parts rebuilt through
`LitPartDrawing` and `SpireSceneCache`, release on memory warning, rebuild on context loss, the unlit fallback). The
input views own no GL objects; `SceneInputHost` owns only notification tokens, removed when the view leaves its
window. The controller reads only snapshots and states; it never sees the drawing.

## Numeric stability

- The tray slot of a hit is argmin over k of |x − (k − (K − 1) ÷ 2) · 0.90|, ties to the lower k; x is the hit point's
  world x (the tray is centred at x 0 by R03-G05-04).
- Drop targets are picked on the touch-down snapshot (the preview never changes what the finger can hit).
- Non-finite event locations are ignored by the arbiter and never reach picking.
- `SelectionHighlight.strength(_:)` is 0 for a non-finite or non-positive gain and min(gain, 1) otherwise (the rule
  four games already apply); the highlight term adds strength · role before the cap and raises the class cap to
  `SelectionHighlight.cap` 0.40 only where the class cap is lower (stone 0.18, glass 0.25, tip 0.25, rock 0.08);
  held beams keep their uncapped emission with strength · role added, so the glow governor and the Reduce Flashing
  limiter of R03-G05-05 stay in charge; strength 0 takes exactly the unhighlighted path, so the output is bit-equal.
- The tray highlight compares the decoded code (int(uv.x · 8 + 0.5), clamped 0 … 7) with `u_highlightCode`
  (k + 1, or −1 for none) in integers.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | `.empty` target or nil drop target, no feedback, no action |
| Snapshot of another level | selection, armed kind and carry cleared on the next `handle` |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Drag on an empty tray kind or a fixed spire | `.blocked` → `flashTray` or `lockSpire` cue and its text at drag start; no carry |
| Level ended | drag explains ("Solved …" / "Out of moves …"); nothing carried |
| Drop over the source or no target | `.cancelCarry`; no action |
| Lit drawing in fallback | highlight skipped; preview, announcement and accessibility value still made |
| Settings refused | a typed `SpireInputError` (`r3-g05.input`) at construction; the caller uses `.standard` |
| Shared flow given non-finite input | ignored event |

## Pre-mortem: Chromatic logic visual complexity

Six months from now, players on cas-081 cannot tell which plinth will take the disc: thirty-six cells, three disc
levels, twelve glowing beams in twelve hues crossing every row and column, glass discs whose tint is a hue too, and a
pulse travelling along the held beams. A carry over the dense middle flickers between cells, a beam in front of a
plinth steals the drop, and a reading by colour alone is useless to a colour-blind player.

Mitigations here:

- exact depth picking on the part meshes; the drop target is the part under the finger at release, picked on the
  touch-down snapshot (counterexample 2);
- a beam picked for a drop is not a cell, so the carry shows no preview and a release sends nothing
  (counterexample 1);
- the preview draws the real result (the disc on the plinth, the re-traced beam hues, the tray count) before a move is
  spent, and the highlight (gain 0.5, cap 0.40) marks the cell, beam or armed slot;
- tap-to-place gives a precise path without dragging across the board;
- readings use numbers, side counts and "holds" or "differs", never colour names; VoiceOver and the keyboard reach
  every cell, tray kind and beam without any pick.

Early warning: the picking fixtures on cas-081 and cas-041 (beams at levels 1 and 2 in front of plinths) in
SC-R03G0506-002, and the "drop after passing" transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `SpireShading`, `ColorAlchemySpiresLook`, `ColorAlchemySpiresLookTests`, API baseline, manifests, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `CarryGesture.swift` and its tests | shared pure flow |
| Agent B | `SelectionHighlight.swift`, `SceneInputRanges.swift` and their tests | shared pure pieces |
| Agent C | `SceneInputHost.swift` and its tests | shared iOS plumbing |
| Agent D | Spires `Picking`, `Interaction`, `InputMap` | pure layer (after A, B installed) |
| Agent E | `ColorAlchemySpiresInteractionTests.swift`, fixtures | host tests |
| Agent F | `ColorAlchemySpiresInputView.swift`, `LitDrawing` and `Shaders` edits | iOS adapter, highlight uniforms (after C, D) |
| Agent G | the four adopters' interaction settings and lit drawings, `ArchipelagoShading` | adopt B (after B installed) |
| Agent H | Prism and Ripple input views | adopt C (after C installed) |
| Agent I | Archipelago and Helix input views | adopt C (after C installed) |
| Agent K | `ColorAlchemySpiresInputTests.swift`, `ColorAlchemySpiresLookParityTests.swift` | simulator tests, parity cases |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits. At most ten agents
run at once; G, H and I start only after their shared piece is installed and its tests pass.

## Analysis amendments (2026-12-05, /speckit-analyze)

Checked read-only against `VisualCoreScenes` (TwistControlGesture, SceneControls, SteppedControls, SphereFraming,
PointerTracker, ScenePicker), the four adopters' interactions, lit drawings and input views, `ColorAlchemySpiresPlay`,
`ColorAlchemySpiresField`, `ColorAlchemySpiresReplay`, the scene compiler and the lit drawing.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | the authored view is aspect-framed since R03-G04-07 (`SphereFraming.authoredCamera(centre:radius:aspect:)`, `adaptedAspect`), and the earlier interactions re-frame with `reframe(viewport:)`; the spec's "authored view" and T-019's reset target named only the aspect-free camera | the authored view is the aspect-framed one; the controller re-frames as Harmonic Archipelago's (contract `reframe(viewport:)`); T-019 asserts the reset against `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot bounds |
| A2 | LOW | Harmonic Helix highlights with a rim factor (`setHighlight(spiral:factor:)`, `HelixInputSettings.highlightRim`), not a gain clamp | Helix adopts only `SceneInputRanges` for step travel and touch radius (as plan and T-009 say); its rim stays |
| A3 | LOW | T-025 named "the R03-G05-02 replay digest" without its function | it is `ColorAlchemySpiresReplay.digest(_:actions:)` |
| A4 | LOW | T-007 uses a test entry `events(locations:phase:timestamps:)` absent from the contract | added to the contract as an internal entry of `SceneInputHost` |
| A5 | LOW | `PointerPhase`, `ControlAction`, `ObjectControl` and `ControlKind` exist with the names the contract uses; `ColorAlchemySpiresLitDrawing.update(stacks:)` rebuilds only changed parts through the cache | as assumed; no change |

| A6 | LOW | converge 1 (implementation): with the highlight branch inside the shared part programs, cas-001's R03-G05-05 lit still changed bytes although the arithmetic was equal | the uniforms, overloads and branch sit inside `#ifdef CAS_HIGHLIGHT`; three variant classes 4 … 6 draw only the highlighted parts; a highlight change moves those parts' renderers to the variant class (no mesh recoded; at most 3 programs built), proven by `highlight-rebuild-27` (T-034) |

Coverage: 12 of 12 FRs and 8 of 8 SCs have tasks (FR-012 and SC-006 through T-003 … T-010; SC-008 through T-028 and
T-029). No constitution conflict. Re-run after the edits: no CRITICAL or HIGH finding remains.

## Complexity Tracking

None.
