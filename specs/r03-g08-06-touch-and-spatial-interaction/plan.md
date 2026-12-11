# Implementation Plan: R03-G08-06 — Phase Prism: Touch and spatial interaction

**Branch**: `r03-g08-06-touch-and-spatial-interaction` (spec directory only; work on `main`) | **Date**: 2026-12-10 |
**Spec**: [spec.md](spec.md)

## Summary

The feature has four parts and adds no target.

- **Lifts first (owner reuse ruling 2026-12-03; research D8).** The copy check of the seven earlier round-three
  interactions found six pieces Phase Prism would otherwise copy or write beside an earlier copy. They move into
  VisualCore, and the earlier games whose bodies are equal adopt them with their public API, pinned transcript
  digests, scene digests, stills and tests unchanged:
  - M1 `TwistControlSession.reframe(framer:viewport:)`, M2 `resetView()` returning "was moved", M3
    `SceneHistoryCommandMap.command(for:)`, M4 the history key titles, M5 `VertexCode.bounds(of:codes:scale:)`
    (VisualCoreScenes, pure);
  - M6 `SceneTestGeometry` in the shared input-test kit (test support, `#if DEBUG || VISUALCORE_AUTOMATION`).
- **Prism pure layer (`PhasePrismScene`).** Three files:
  - `PhasePrismPicking`: pickables, the ring, cage and facet split by nearest centre, the phase twist ring, targets,
    element pickables;
  - `PhasePrismInteraction`: the controller on `TwistControlGesture<PrismControl>`, selection, the pending step, the
    commit mapping, the preview setting, camera and feedback;
  - `PhasePrismInputMap`: key bindings, accessibility controls, readings, refusal and commit texts, settings.

  `PrismShading` gains the highlight term.
- **Prism iOS layer (`PhasePrismExperience`).** `PhasePrismInputView` on the shared `SceneInteractionView`, and the lit
  drawing's highlight variants (classes 7 … 10, `#define PRISM_HIGHLIGHT`) with `setHighlight(_:gain:)`.
- **Evidence.** Host transcripts, simulator adapter tests, highlight parity and real GL stills on iOS 27.2 and 26.5.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); GLSL ES 3.00 for the highlight variants (no `#version` in
  sources; the shared preamble adds it).
- **Dependencies:**
  - VisualCoreScenes already has `TwistControlGesture`, `TwistControlSession`, `TwistTouchHandling`, `GestureArbiter`,
    `ScenePicker` (`touchHit` with the mesh fallback), `BoundedOrbit`, `SphereFramer`, `CameraGestureMap`,
    `RingTwist` (camera form, `usable(at:touchRadius:)`), `SteppedCommit` (`resolve`, `unitStep`), `SceneNearest`,
    `SceneSelectionCycle`, `SceneKeyBinding`, `SceneHistoryCommand(Map)`, `SceneAnnouncements`, `SceneControls`,
    `SelectionHighlight` (`strength`, `raisedCap`, `covered(strength:want:code:)`), `SceneInputRanges`,
    `VertexCode.triangles(of:codes:scale:)` and the input-test kit. It gains M1–M6.
  - VisualCoreRendering has `HighlightUniforms.set(_:strength:code:)` and `vc/highlight.glsl`; VisualCoreUI has
    `SceneInputHost`, `SceneInputBridge`, `SceneInteractionView<Driver>`, `TwistSelectionOutput`.
  - `PhasePrismScene` already links VisualCoreScenes and VisualCoreMath (nothing to add).
  - `PhasePrismExperience` and its tests gain `VisualCoreUI` (iOS only), as the earlier games' did.
  - `PhasePrismSceneTests` gains a resource folder `Fixtures`.
- **Storage:** none (spec clarification 5: nothing persisted).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter "<the lift test classes>"`; ci-local halves
  a and b (Phase Prism is in half b's filter; the adopters are split over both).
- **Simulator testing:** `scripts/xcodebuild_package.py` on sim-27.2 and sim-26.5 in parallel:
  - `Packages/VisualCoreRendering`: `VisualCoreUITests` when an input-view adopter changes behaviour (none expected:
    M4 changes only where a title string comes from);
  - `Packages/ExperiencesRound03`: Phase Prism's interaction, input, parity and lit still classes; the adopters'
    changed input classes in their own chunks.

  The seven-step reference regression runs in two chunks because shared VisualCore files change (rule 13).
- **Target platforms:** iOS 26+; macOS host for the pure layers (the iOS views compile to nothing there).
- **Performance goals:** one pick per touch-down over at most 33 pickables and O(1) other work per moved event, plus
  one `stepped` and one `judge` per change of the pending count; a preview change rebuilds at most the stepped chamber
  or source part and the light, rings and cages parts through `PrismSceneCache`, coalesced per frame; latency is
  device-only.
- **Constraints:** one action per gesture, key press or adjustment; deterministic transcripts; no clock reads in pure
  layers; one writer per file; shared pieces with `///` docs and an API baseline update.
- **Memory budget:** one snapshot reference, one flow (arbiter, orbit, phase) and at most 33 pickables referencing the
  snapshot's meshes: well under 1 MB. The preview reuses the drawing's cache (R03-G08-05 budget). At most four
  highlight variant programs, built on first use.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G08.
- **Device automation:** prepared but disabled (`VC_RUN_AUDITS` stays off). Touch latency, VoiceOver and hardware
  keyboards on D1–D3 come after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside existing packages and targets |
| Visuals are code (IV) | pass: the highlight is a shader variant uniform; the preview is the compiler's own parts; stills are renderer output |
| Reuse (XIII) | pass: the twist flow, picker, orbit, key bindings, announcements, highlight and input view are reused; the six pieces the game would copy are lifted and adopted |
| Truth separate from picture | pass: the controller only returns R03-G08-01 actions; the camera and preview never alter state; the preview is `stepped` of the shown setting |
| Accessibility | pass: keyboard and VoiceOver parity by one command path; 44-pt targets via the bridge's grown frames |
| Evidence (IX) | pass: host and simulator runtimes; latency and feel device-only |
| Implementation before devices (V) | pass |
| Short tests | pass: 16 transcripts, 192 pick points (64 × 3 levels), 3 stills per kind |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/
  TwistControlSession+Reframe.swift    (agent A) M1 new
  TwistControlGesture.swift, CarryGesture.swift (agent A) M2 resetView -> Bool
  SceneHistoryCommand.swift            (agent A) M3, M4
  VertexCode+Triangles.swift           (agent A) M5 bounds
  SceneInputTestKit.swift              (agent B) M6 SceneTestGeometry
Packages/VisualCore/Tests/VisualCoreScenesTests/
  TwistSessionReframeTests, ResetViewMovedTests, SceneHistoryTitleTests, VertexCodeBoundsTests (agent A);
  SceneTestGeometryTests (agent B)
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) VisualCoreUI, test resources
  BesselFountain, GradientLocksmith, HarmonicArchipelago: Scene/*Interaction, *InputMap, *Picking (Fountain M5);
    Experience/*InputView; SceneTests/*InteractionTests             (agent C1, after A, B) M1–M6
  PrismSymphony, RippleClockwork, HarmonicHelix, ColorAlchemySpires: Scene/*Interaction, *InputMap;
    Experience/*InputView; SceneTests/*InteractionTests             (agent C2, after A, B) M2–M4, M6
  PhasePrism/Scene/PhasePrismPicking.swift                         (agent D, after A) picking, targets
  PhasePrism/Scene/PhasePrismInteraction.swift                     (agent D) controller, output, preview
  PhasePrism/Scene/PhasePrismInputMap.swift                        (agent D) bindings, controls, texts, settings
  PhasePrism/Scene/PrismShading.swift, PhasePrismLook.swift        (lead) highlight term and role
  PhasePrism/SceneTests/PhasePrismInteractionTests.swift           (agent E) transcripts, picking, refusals
  PhasePrism/SceneTests/Fixtures/interaction-transcripts.json      (agent E) schema 1
  PhasePrism/SceneTests/PhasePrismLookTests.swift                  (lead) highlight twin cases; digests unchanged
  PhasePrism/Experience/PhasePrismInputView.swift                  (agent F, after D) UIKit adapter
  PhasePrism/Experience/PhasePrismLitDrawing.swift, PhasePrismShaders.swift (agent F) variants, setHighlight
  PhasePrism/ExperienceTests/PhasePrismInputTests.swift            (agent G) input view, stills
  PhasePrism/ExperienceTests/PhasePrismLookParityTests.swift       (agent G) highlighted chamber, ring, cage
docs/api/visualcore-public-api.txt                                 (lead) baseline
docs/apps/phase-prism/stills-input/<runtime>/*.png                 (lead) evidence
docs/apps/<game>/package-manifest.json                             (lead) rewritten for each changed packaged game
```

## Architecture and data flow

```text
UITouch / UIKeyCommand / UIAccessibility ──▶ PhasePrismInputView : SceneInteractionView<Interaction>
          │ PointerEvent                       (SceneInputHost: touch ids, focus/resign, element refresh)
          ▼
 PhasePrismInteraction ── first began ─▶ PhasePrismPicking.pick ─▶ ScenePicker.touchHit (shared)
          │                               │ chamber i / source p hit → dial
          │                               │ rings / cages / light p hit → ring, cage, facet by nearest centre
          │                               ▼ target(_:) → TwistTarget<PrismControl>
          │                                 steppable dial: .control(.dial(v), twist: hub ring | nil, limit: 1)
          │                                 locked dial: .control(.dial(v), nil, 0)
          │                                 ring, cage, bead: .selectable; frame: .blocker
          ▼
 TwistControlGesture<PrismControl> (unchanged): arbiter, BoundedOrbit + CameraGestureMap, SteppedDrag clamp ±1
          ▼ events {select, pending, commit, blocked, discardPending, clearSelection, explain}, camera
   pending(v, k) ─▶ preview = stepped(level, setting, v, k)
   commit(v, k)  ─▶ SteppedCommit.unitStep(current, k, places) = ±1 and stepped ≠ nil
                    ─▶ .phase(chamber: i, direction: k, tick) | .harmonic(packet: p, direction: k, tick)
   blocked(v)    ─▶ lockDial + text (no action)
   select(bead)  ─▶ reading (selection unchanged)
          ▼
   PrismInteractionOutput { ≤1 action, selection, pending, cameraChanged, feedback }
          │                                            │
          ▼ caller (presenter later; tests now)        ▼ previewSetting(state)
   PhasePrismPlay.apply ─▶ state ─▶ accepted(_:state:) ─▶ reading / commit text
                         └▶ PrismRejection ─▶ rejected(_:action:state:) ─▶ cue + text
          ▼
   PhasePrismLitDrawing.update(setting:) + setHighlight(selection, gain) ─▶ GL (variant classes 7 … 10)
```

Package dependency graph (no new edge in VisualCore; one new edge marked +):

```text
VisualCoreMath ◀─ VisualCoreScenes (M1–M6) ◀─ VisualCoreRendering (HighlightUniforms, vc/highlight.glsl)
                                         ◀─ VisualCoreUI (SceneInputHost, SceneInteractionView)
PhasePrismCore ◀─ PhasePrismScene ◀─ PhasePrismExperience ─+▶ VisualCoreUI
```

## Context lifecycle and CPU/renderer isolation

The pure layers hold no GPU objects. The highlight is the shared highlight uniforms per variant draw, with no mesh
rebuild. A highlight change moves only the highlighted part's renderer to its variant class. The preview uses the
drawing's `update(setting:)`, which follows the R03-G08-05 lifecycle: only changed parts are rebuilt through
`PrismSceneCache`; release on memory warning; rebuild on context loss; the unlit fallback. The input view owns no GL
objects; `SceneInputHost` owns only notification tokens, removed when the view leaves its window. The controller reads
only snapshots and states; it never sees the drawing.

## Numeric stability

- **Nearest splits.** Ring and facet centres are at least min(lane pitch 1, packet pitch 0.44, row pitch 0.90) = 0.44
  apart, cages (z ignored) at least 0.90 apart; squared distances compared in Double at magnitudes ≤ 8 have error
  ~1e-15, far below the margins (0.22, 0.45); ties go to the lower index (`SceneNearest`).
- **Twist ring.** The hub circle (radius 0.16) is usually below the shared minimum extent at the authored distance, so
  the travel is screen +x; the clockwise rule applies when the camera zooms close enough.
- **Pending count.** `SteppedDrag` rounds half away from zero and clamps to ±1, so half a step of travel (12 points at
  the default 24) arms ±1.
- **Highlight strength.** `SelectionHighlight.strength(_:)` is 0 for a non-finite or non-positive gain and min(gain, 1)
  otherwise; strength 0 takes exactly the unhighlighted path, so the output is bit-equal.
- **Codes.** Ring codes are decoded at scale 32 (≤ 25 codes), cage codes at 16 (≤ 13), compared in integers after
  rounding (R03-G08-05 part codes).
- **Fractions in texts.** n and 4^k are integers (4^8 = 65,536); no floating point enters a reading.

## Fail-closed paths

| Failure | Result |
|---|---|
| Pick throws (invalid pickable) | touch hit nil → `.none` → `.empty` target; no action |
| Snapshot or state of another level | selection and pending cleared on the next `handle`; the touch already down sends nothing more |
| Refused action | feedback only; state unchanged; no retry; `staleTick` silent |
| Drag on a locked dial | `.blocked` → `lockDial` and the text once; drag orbits; no action |
| `unitStep` or `stepped` nil at commit | nothing sent (cannot occur for a steppable dial; a test forges it) |
| Level ended | a twist explains once (ended-level text); nothing pending |
| Preview compile throws | the preview keeps the shown setting; the pending count still commits on release |
| Lit drawing in fallback | highlight skipped; preview, announcement and accessibility value still made |
| Settings refused | a typed `PrismInputError` (`r3-g08.input`) at construction; the caller uses `.standard` |
| Shared flow given non-finite input | ignored event |
| Adopter behaviour drifts in a lift | its pinned transcript, scene or still digest fails; the lift is corrected, never the pin |

## Pre-mortem: Wave mathematics visual complexity

Six months from now, players on pp-081 turn the wrong chamber. Six lanes, six layers, two packets with six traps: the
crystal is a dense lattice of glass bodies, glowing beads at every lit facet, gold rings and red cages; the chambers sit
on the back plane behind the beads of both packets, and a bead in front steals the touch meant for a chamber's hub. A
sweep meant for the harmonic of packet 2 starts on a bead; a locked chamber seems dead; a reading by colour alone
(cyan or magenta, gold or red) is useless to a colour-blind player; a full sweep round a hub turns the pointer four
times and spends four moves for nothing.

Mitigations here:

- exact depth picking on the part meshes, so a bead in front wins only where it is in front (counterexample 1), and the
  dial taken at touch-down (counterexample 2); orbiting the crystal or Tab reaches any chamber;
- the clamp ±1, so a wild sweep costs one move at most (counterexample 3);
- the preview draws the real result (the stepped pointer or harmonic marks and every bead, ring and cage re-lit)
  before a move is spent;
- the highlight (gain 0.5) marks the selected chamber, source, ring or cage only;
- a locked dial says why ("is fixed", "has one harmonic");
- readings use numbers and words ("9 of 16", "lit", "dark", "packet 2"), never colour names alone;
- VoiceOver and the keyboard reach every chamber, source, ring and cage without any pick.

Early warning: the picking fixtures on pp-081 and pp-041 (beads in front of chambers, three packets on one facet) in
SC-R03G0806-002, and the "sweep from a chamber drifting onto a bead" transcript.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `PrismShading`, `PhasePrismLook`, `PhasePrismLookTests`, API baseline, manifests, docs, stills, ledger | shared edits, runs, ticks, commits |
| Agent A | M1–M5 sources and tests | shared pure |
| Agent B | M6 (`SceneInputTestKit`, its tests) | shared test support |
| Agents C1, C2 | adopters (Fountain, Locksmith, Archipelago; Prism Symphony, Ripple, Helix, Spires) | after A, B installed |
| Agent D | Prism `Picking`, `Interaction`, `InputMap` | after A installed |
| Agent E | `PhasePrismInteractionTests`, fixtures | host tests |
| Agent F | Prism `InputView`, lit drawing and shader variants | after D |
| Agent G | `PhasePrismInputTests`, `PhasePrismLookParityTests` | simulator tests |

Agents draft in isolated scratchpad copies. The lead installs, builds, retests, ticks and commits. At most ten agents
run at once. Adopters start only after their shared piece is installed and its tests pass. Each file has one writer.

## Complexity Tracking

| Item | Why needed | Simpler alternative rejected because |
|---|---|---|
| Six lifts and their adoption in seven earlier games in one game gate | Owner reuse ruling (2026-12-03): lift any helper a second game would copy | Copying them into Phase Prism adds another copy of each, against rule 13 |

## Analysis amendments (2026-12-10, /speckit-analyze)

Checked read-only against `VisualCoreScenes` (TwistControlSession, TwistControlGesture, CarryGesture,
SceneHistoryCommand, VertexCode+Triangles, MeshBounds, SceneInputTestKit), `vc/highlight.glsl`, the ExperiencesRound03
manifest, Phase Prism's Core (`PhasePrismCrystal.stepped`, `PhasePrismPlay`, `PhasePrismReplay`), Scene
(`PhasePrismSceneCompiler`, `PhasePrismScene`, `PrismPartCodes`) and Experience (`PhasePrismShaders`) sources, and
Bessel Fountain's picking file.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | `MeshBounds` is an enum (`.empty`, `.box(min:max:)`), not a struct; M5 was drafted to return `MeshBounds?` | M5 returns `MeshBounds` (`.empty` when no triangle is coded); contract, research D8 and T-003 corrected; M6's `rayHitsBox` takes `min`/`max` as the adopters' bodies do |
| A2 | MEDIUM | pp-021 has two chambers, both adjustable: T-014 listed fixed chambers of "pp-021 … pp-081" | T-014 names pp-041, pp-061 and pp-081 for fixed chambers and pp-001's and pp-021's one-harmonic sources |
| A3 | LOW | M2 changes the result type of two public functions from `Void` to `Bool`; with `@discardableResult` every call site compiles unchanged, but the API baseline lines change | T-008 updates the baseline; no ADR (an addition of information, not a behaviour change) |
| A4 | LOW | verified as the contract uses them: `TwistControlSession.pointers` and `.orbit` (M1 body), `SphereFramer.reframe(_:viewport:pointersDown:)`, `TwistControlSession.rebuild(orbit:)`, `SceneHistoryCommand` and `SceneHistoryCommandMap` (no title yet), `SceneInputTestKit.swift` already under `#if DEBUG \|\| VISUALCORE_AUTOMATION`, `vc_highlightCovered` (single code; no GLSL change needed), `PhasePrismSceneCompiler.pointerDirection` (dial 0 … 3 up, right, down, left: clockwise), `chamberCentre`, `facetCentre`, `PrismPartCodes.coded(_:snapshot:level:)`, programs 0 … 6 in `PhasePrismShaders` | as assumed; no change |
| A5 | LOW | `stepped` returns nil for a fixed chamber or a one-harmonic packet and never refuses otherwise; the only rules refusals a step can meet are `budgetExhausted`, `levelEnded`, `staleTick` | research D4 and the copy-check note hold; no pending-refusal path |
| A6 | LOW | identity check: one unique mechanic (a quarter-turn phase dial or a harmonic dial re-lighting every bead below by interference, judged at rings and cages) and one shader signature (one target ring or trap cage highlighted by its code inside a merged part) | recorded (research D11); no change |
| A7 | LOW | thread affinity and memory: the controller, picking and input map are value types without GL; `update(setting:)` and `setHighlight(_:gain:)` make no GL call; GLSL ES 3.00 (no `#version` in sources); iOS 27.2 and 26.5; no device identity: consistent across the artifacts | recorded; no change |

Stale assumptions to verify before execution (each proven by a named test, not by this text):

- `RingTwist` with axis (0, 0, −1) makes a clockwise sweep seen from the front +1, and a right sweep with the fallback
  +1 (research D3) — T-012;
- the adopters' bodies are equal to M1–M6 (each adopter's pinned digests and tests, T-007); a body found unequal keeps
  its own and the reason is recorded here;
- program classes 7 … 10 are free in Phase Prism's drawing and the base programs' preprocessed sources are unchanged
  (T-025, the R03-G08-05 still and look digests);
- baseline `git diff --stat 9ce62ff15 -- Packages` is empty at the start of implement (T-001).

Re-run: after these edits no CRITICAL or HIGH finding remains; coverage FR-001 … 012 and SC-001 … 008 each map to at
least one task (31 tasks, one [device]).

## Implement amendments (2026-12-10, round 1)

| ID | Finding | Resolution |
|---|---|---|
| I1 | Phase Prism's full ring (and a bead) is uncapped: a highlight over white needs Bessel Fountain's `saturatedIfWhite`, which a second game would copy | lift M7: `LitShading.saturatedIfWhite(_:role:)` (VisualCoreShaderSource) with GLSL twin `vc_saturatedIfWhite` in the new `vc/saturate.glsl` (no includer's expanded source changes); `SaturatedIfWhiteTests` (host) and `SaturateParityTests` (GPU, 2/255); Fountain adopts it (agent C1) |
| I2 | M6's real bodies: `rayHitsBox` returns `Bool`, `triangleEntry` takes one triangle; labels are positional | contract corrected; a mesh overload added; Helix keeps `triangleHit` |
| I3 | `highlightRole` needs the packet (source and bead roles are packet colours) and takes the tier's `PrismLook` | signature `highlightRole(_:look:packet:) -> SIMD3<Double>` |
| I4 | the hue helpers of three look tests duplicate `HueReading` up to the grey threshold (1e-12 vs 1e-9, 0 vs nil) | Phase Prism's tests use `HueReading`; no new lift |
| I5 | adopting M7 in Bessel Fountain's GLSL (`vc_saturatedIfWhite` in place of `bf_highlightSaturated`) changes the expanded source of its five highlight programs (emitter, crowns, lids and the two clue variants) | those five shader-source pins are re-recorded; the arithmetic is identical, so the look digest, the highlight parity and every still hash must stay unchanged (T-007 evidence) |
| I6 | kept copies: Fountain's `codedPoints`/`box` (the dial pickables split points by height), every `partEntry` (chunk walk), Helix `triangleHit`, Spires' `reframe` (a `CarryGesture`), Ripple's and Spires' `.named` arms (extra commands), Helix's `.resetView` (no gesture); `FirstViewTests` `screen`/`inside` copies are outside D8 | recorded; no change |
| I7 | counterexample 1 needs two packets lit on one facet; pp-061 and pp-081 light different lanes at their start (the fixtures note's "pp-081 two packets on shared facets" does not hold) | the front-bead test searches every multi-packet curriculum level at its start and target settings; first witness pp-069 at its start (after 17 settings) |
| I8 | SC-007's 15° hue bound cannot hold for a near-grey role (frosted chamber 0.053, steel metal 0.082 HSV saturation): a near-grey colour has no stable hue | `PhasePrismLookTests` checks roles below saturation 0.10 by the added light's saturation (≤ 0.25) instead of the hue bound; every other role keeps the 15° bound (converge round 1, T-032/T-033) |
| I9 | a full target ring already fits to white, so its highlight (lift M7, `saturatedIfWhite`) lowers the encoded luminance of its pixels (pp-041: −0.076) while turning them gold | the still check accepts, for a full ring only, a mean saturation rise ≥ 0.05 on the changed pixels instead of the luminance rise (pp-041: +0.30 on iOS 27.2 and 26.5); chamber, source, cage and unfilled rings keep the ≥ 0.05 luminance rise |
