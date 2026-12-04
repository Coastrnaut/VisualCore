# Implementation Plan: R03-G04-06 — Harmonic Archipelago: Touch and spatial interaction

**Branch**: `r03-g04-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-04 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has three parts and adds no target.

- **Shared applied-count mapping (VisualCore, clarification 5, FR-R03G0406-012).** Prism Symphony's private
  `commitAction`/`shifted` rule (a pending count k becomes one step for ±1, else one set to the wrapped place) moves
  into `VisualCoreScenes/SteppedCommit.swift` (pure). Prism Symphony adopts it with its public API, its pinned
  interaction digest (`7c525741…1344d`) and its tests unchanged.
- **Archipelago pure layer (`HarmonicArchipelagoScene`).** `HarmonicArchipelagoPicking` (pickables, targets, crown
  split, twist ring), `HarmonicArchipelagoInteraction` (pointer controller over the shared `TwistControlGesture`,
  selection, pending count, preview settings, camera, feedback) and `HarmonicArchipelagoInputMap` (key bindings,
  accessibility controls, bridge and refusal texts, input settings). `ArchipelagoShading` gains the
  selection terms and `selectionCap` (gain · role, cap raised to 0.40; analysis A3).
- **Archipelago iOS layer (`HarmonicArchipelagoExperience`).** `HarmonicArchipelagoInputView` over the shared
  `SceneInputBridge`, and the lit drawing's `u_select` uniform with `setSelection(_:gain:)`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the one uniform added to the lit fragments.
- **Dependencies:**
  - `VisualCoreScenes` already has `TwistControlGesture`, `TwistTarget`, `RingTwist`, `SteppedDrag`, `ScenePicker`
    (with `nearestProjectedMesh`), `BoundedOrbit`, `CameraGestureMap` and `PointerEvent`; it gains `SteppedCommit`.
  - `HarmonicArchipelagoScene` already links VisualCoreScenes, VisualCoreMath and HarmonicArchipelagoCore.
  - `HarmonicArchipelagoExperience` and its tests gain `VisualCoreUI` (iOS only), as Prism's did.
  - `HarmonicArchipelagoSceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (clarification 3).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter SteppedCommitTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter
    "HarmonicArchipelagoInteractionTests|HarmonicArchipelagoLookTests|PrismSymphonyInteractionTests"`.
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5 with `--package
  Packages/ExperiencesRound03`: `HarmonicArchipelagoSceneTests/HarmonicArchipelagoInteractionTests`,
  `HarmonicArchipelagoExperienceTests/HarmonicArchipelagoInputTests`,
  `HarmonicArchipelagoExperienceTests/HarmonicArchipelagoLookParityTests`,
  `PrismSymphonySceneTests/PrismSymphonyInteractionTests` and `PrismSymphonyExperienceTests/PrismSymphonyInputTests`.
  The interaction and input classes run on both runtimes because SC-R03G0406-001, 006 and 008 name them (the
  stills need the iOS 26 pass anyway; checklist CHK017); the seven-step reference regression runs in two chunks
  because a shared VisualCore file changes (rule 13).
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS view compiles to nothing there).
- **Performance goals:** one pick per touch-down over ≤ 25 pickables (clarification 6); O(1) per moved event; a
  pending change hands the pending settings to the drawing's `update(settings:)`, which rebuilds at most the touched
  island part and the membranes of its bridges (≤ 7), coalesced per frame; latency is device-only.
- **Constraints:** one action per gesture or press; deterministic transcripts; no clock reads in pure layers; one
  writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, one flow (arbiter, orbit, phase) and ≤ 25 pickables that reference the
  snapshot's part meshes (no copies): well under 1 MB. The preview reuses the drawing's `ArchipelagoSceneCache`.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G04.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the selection is a shader uniform; stills are renderer output |
| Reuse (XIII) | pass: the twist flow, picker, mesh fallback, arbiter, orbit, stepped kit, key bindings, announcements, bridge and accessibility are reused; the commit mapping is lifted from Prism, not copied |
| Truth separate from picture | pass: the controller only returns R03-G04-01 actions; the camera and preview never alter state |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via the bridge's grown frames |
| Evidence (IX) | pass: host and simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 16 transcripts, ≤ 160 pick points, 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/SteppedCommit.swift              (agent A) shared mapping, pure
Packages/VisualCore/Tests/VisualCoreScenesTests/SteppedCommitTests.swift      (agent A)
Packages/ExperiencesRound03/
  Package.swift                                                     (lead) VisualCoreUI, test resources
  PrismSymphony/Scene/PrismSymphonyInteraction.swift                (agent B, after A) adopt SteppedCommit
  HarmonicArchipelago/Scene/HarmonicArchipelagoPicking.swift        (agent C) pickables, target, crown split, twist
  HarmonicArchipelago/Scene/HarmonicArchipelagoInteraction.swift    (agent C) controller, settings, output, preview
  HarmonicArchipelago/Scene/HarmonicArchipelagoInputMap.swift       (agent C) key bindings, controls, texts
  HarmonicArchipelago/Scene/ArchipelagoShading.swift, HarmonicArchipelagoLook.swift (lead) selection terms
  HarmonicArchipelago/SceneTests/HarmonicArchipelagoInteractionTests.swift (agent D) transcripts, picking, refusals
  HarmonicArchipelago/SceneTests/Fixtures/interaction-transcripts.json     (agent D) schema 1
  HarmonicArchipelago/SceneTests/HarmonicArchipelagoLookTests.swift (lead) selection cases; digest unchanged
  HarmonicArchipelago/Experience/HarmonicArchipelagoInputView.swift (agent E) UIKit adapter
  HarmonicArchipelago/Experience/HarmonicArchipelagoLitDrawing.swift, HarmonicArchipelagoShaders.swift (agent E)
  HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoInputTests.swift      (agent F) input view, stills
  HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoLookParityTests.swift (agent F) selected island, membrane
docs/api/visualcore-public-api.txt                                  (lead) baseline
docs/apps/harmonic-archipelago/stills-input/<runtime>/*.png         (lead) evidence
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ HarmonicArchipelagoInputView ── ScenePointerIDs, SceneKeyCommands,
          │ PointerEvent                    │ ArchipelagoKeyCommand        SceneAccessibility (VisualCoreUI)
          ▼                                 ▼
 HarmonicArchipelagoInteraction ── first began ─▶ HarmonicArchipelagoPicking ─▶ ScenePicker (part meshes)
          │                                        │ hit y ≥ anchor.y + 0.04 → crown (RingTwist about +y)
          │                                        │ else rock (twist nil: screen +x)
          ▼                                        ▼
 TwistControlGesture<ArchipelagoControl> (VisualCoreScenes): GestureArbiter, BoundedOrbit + CameraGestureMap,
          │   ring/screen-x travel, SteppedDrag
          ▼ TwistGestureOutput {select, pending k, commit k, blocked, discard, clear, camera, explain}
   commit k ─▶ SteppedCommit.resolve(current:count:places:) ─▶ .step(±1) → tuneMode/tunePhase
          │                                                   .set(i)   → setMode/setPhase
          ▼
   ArchipelagoInteractionOutput { ≤1 HarmonicArchipelagoAction, selection, pending, cameraChanged, feedback }
          │                                          │
          ▼ caller (presenter later; tests now)      ▼
   HarmonicArchipelagoPlay.apply ─▶ state / ActionRejected ─▶ interaction.rejected(_:action:state:) ─▶ cue + text
          │
          ▼ previewSettings ─▶ HarmonicArchipelagoLitDrawing.update(settings:) + setSelection ─▶ GL
```

Prism after adoption:

```text
PrismSymphonyInteraction.commitAction ─▶ SteppedCommit.resolve(current: i, count: k, places: n)
   .step(k) → .turn(prism:by: k)   .set(j) → .set(prism:index: j)   (byte-identical outputs; digest unchanged)
```

Package dependency graph (no new edge in VisualCore; one new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (SteppedCommit, TwistControlGesture) ◀─ VisualCoreUI (SceneInputBridge)
HarmonicArchipelagoCore ◀─ HarmonicArchipelagoScene ◀─ HarmonicArchipelagoExperience ─+▶ VisualCoreUI
PrismSymphonyScene ─▶ VisualCoreScenes (already linked)
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The selection is one uniform per part draw, with no rebuild. The preview uses
the drawing's `update(settings:)`, which follows the R03-G04-05 lifecycle (only changed parts rebuilt, release on
memory warning through the shared `MemoryWarningObserver`, rebuild on context loss, `UnlitFallback`). The input view
owns no GL objects. The controller reads only snapshots and states; it never sees the drawing.

## Numeric stability

- Projection uses the shared `ScreenProjection` through `RingTwist`; a centre behind the camera, an edge-on axis
  (|cos| ≤ `RingTwist.edgeOnCosine`) or a projected extent under the touch radius (a crown seen nearly edge-on, at a
  camera pitch near 0) gives the screen +x fallback; Prism Symphony's manifest is rewritten
  (`check_package_manifest.py --experience r03-g03.prism-symphony --write`) with its adoption.
- The crown split compares world y of the hit point with world(anchor).y + 0.04 (grid units / 16384, exact for the
  integer grid within 2⁻⁵² relative); a hit on the boundary counts as the crown.
- `SteppedDrag.steps` rounds half away from zero, clamps to the limit and returns 0 for non-finite travel.
- `SteppedCommit` wraps with ((i + k) mod n + n) mod n in Int arithmetic; |k| ≤ 15 (S ≤ 16).
- Non-finite event locations are ignored by the arbiter and never reach the step arithmetic.
- The selection term is clamped: gain 0 … 1, the raised cap 0.40 applied in place of the class cap; held membranes
  keep their uncapped emission (gain · role added), so the glow governor and Reduce Flashing limiter of R03-G04-05
  stay in charge of the result.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | `.empty` target, no feedback, no action |
| Snapshot of another level | selection and pending count cleared on the next `handle` |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Fixed island control dragged | `.blocked` → `lockIsland` cue and its text at drag start; no pending count |
| Level ended | drag explains ("Solved …" / "Out of moves …"); nothing pending |
| Lit drawing in fallback | selection skipped; announcement and accessibility value still made |
| Settings refused | a typed `ArchipelagoInputError` (`r3-g04.input`) at construction; the caller uses `.standard` |
| RingTwist nil (edge-on) | screen +x travel |
| Shared flow given non-finite input | ignored event; 0 steps |

## Pre-mortem: Wave mathematics visual complexity

Six months from now, players on ha-081 cannot tell which island they are tuning: eight crowns of up to ten lobes
float at different heights, seven glowing membranes cross between them, stones and storm capsules sit in the gaps,
and the interference cores shimmer with the beat. A twist on a crown seen from the side jumps several steps, a drag
meant for the rock turns the phase, and a bridge read by colour alone is ambiguous.

Mitigations here:

- exact depth picking on the part meshes; stones and storms block what lies behind them; the crown/rock split uses
  world height, not screen position (counterexample 3);
- the selection (gain 0.5, cap 0.40) lights the island before a move is spent, and the preview redraws its crown
  and its bridges' membranes at the pending setting;
- the edge-on fallback switches to screen +x, so a crown seen from the side never amplifies travel;
- bridge readings use numbers and words ("holds", "misses stone s"), never colour names;
- a count of 0 spends nothing; VoiceOver and the keyboard reach every island control and bridge without any pick.

Early warning: the picking fixtures on ha-081 and ha-041 (dense membranes, stones in front of crowns) in
SC-R03G0406-002, and the edge-on transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ArchipelagoShading`, `HarmonicArchipelagoLook`, `HarmonicArchipelagoLookTests`, API baseline, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | `SteppedCommit.swift` and its tests | shared pure mapping |
| Agent B | `PrismSymphonyInteraction.swift` | Prism adopts the mapping (after A installed); digest unchanged |
| Agent C | Archipelago `Picking`, `Interaction`, `InputMap` | pure layer (after A installed) |
| Agent D | `HarmonicArchipelagoInteractionTests.swift`, fixtures | host tests |
| Agent E | `HarmonicArchipelagoInputView.swift`, `LitDrawing` and `Shaders` edits | iOS adapter, selection uniform |
| Agent F | `HarmonicArchipelagoInputTests.swift`, `HarmonicArchipelagoLookParityTests.swift` | simulator tests, parity cases |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits.

## Analysis amendments (2026-12-04, /speckit-analyze)

Checked read-only against `VisualCoreScenes` (TwistControlGesture, SceneControls, SteppedControls, ScenePicker),
`PrismSymphonyInteraction`, `HarmonicArchipelagoPlay`, the scene compiler, `ArchipelagoShading`, the lit drawing,
its shaders and the parity test.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | the key table was counted as 17 kinds in 24 bindings; the listed commands are 16 kinds in 23 bindings (8 digits) | data-model.md, research D6, T-016 and CHK002 corrected |
| A2 | MEDIUM | T-021 and the contract named shader source pins and golden frames, which Harmonic Archipelago does not have before R03-G04-09 | both now name the five R03-G04-05 lit stills, byte-identical at select 0 (SC-007) |
| A3 | LOW | the cap 0.40 was placed in `ArchipelagoLook`, but the shader header makes `ArchipelagoShading` the one owner of shading constants | renamed `ArchipelagoShading.selectionCap` in research, data-model, contract and T-006 |
| A4 | LOW | the lit fragments are one program per class (`HA_CLASS`), and the parity test draws its own fragment from `ha_shadeLinear` | `u_select` goes in the shared look header; agent F passes `select` through the parity fragment (T-022) |
| A5 | LOW | `TwistControlGesture.handle(_:viewport:target:ended:)` takes a non-escaping target closure; `ControlKind.staticElement` exists | as the contract assumes; no change |

Re-run after the edits: no CRITICAL or HIGH finding remains. Second pass (2026-12-04): A1–A5 consistent across
spec, research, data-model, contract, quickstart, checklist and tasks; one LOW drift (the summary still named
`ArchipelagoLook` for the selection terms) corrected.

## Implementation decisions (2026-12-04, /speckit-implement)

- The lead wrote `SteppedCommit` and its tests and the Prism adoption (agents A and B folded into the lead's first
  commit); Prism's interaction digest `7c525741…` is unchanged on the host and on iOS 27.
- Crown and rock (agent C): a crown hit gives the phase control when the island has S ≥ 2 steps, otherwise its
  mode control; a rock hit always gives the mode control, and a fixed one gives `.blocked` (cue `lockIsland`). A key
  or accessibility command on a fixed control gives the same cue and the fixed text and sends no action.
- Element ids: mode element i, phase element 400 + i (`HarmonicArchipelagoPicking.phaseElementBase`), bridge
  100 + b. `elementPickables` frames both elements of an island by its part and is never handed to the picker.
- The gesture flow is `TwistControlGesture<ArchipelagoGestureID>` inside `HarmonicArchipelagoInteraction`;
  `HarmonicArchipelagoLook.swift` needed no change (the selection terms live in `ArchipelagoShading`).
- The input view delivers a `time(now:)` output only when it carries an action, a camera change or feedback, or
  changes the selection or pending step (as Prism's view); the parity test applies the same rule to the pure path.
- Finding: the shared authored framing (`SphereFraming.authoredCamera`, 2.2 radii, vertical field of view π/3) fits
  the bounding sphere vertically only; at the 390 × 844 portrait phone viewport the horizontal half-angle is about
  15°, so side islands project outside the view (ha-041 island 0 at NDC x −1.8 … −1.1). The orbit and zoom reach
  them, every accessibility element stays reachable, and the drag test takes the first adjustable island the
  authored view shows. Changing the framing would change the pinned R03-G04-05 look digest and lit stills, which
  this gate keeps unchanged; an aspect-aware framing in `SphereFraming` (shared by every round-three game) is
  carried to R03-G04-07 (onboarding and accessibility), where the first view of a level is specified.

## Complexity Tracking

None.
