# Feature Specification: R03-F08 — Touch control, camera and accessibility adapter (Round 3)

**Feature Branch**: `r03-f08-touch-control-camera-and-accessibil` (spec directory only; work stays on `main`)

**Created**: 2026-12-02

**Status**: Draft

**Ledger gate**: R03-F08 (migration ledger, shared round feature) · FR-R03F08-###, SC-R03F08-###, T-R03F08-###

**Input**: the archived R3-F08 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md) with the canonical
overrides of the invocation.

Canonical overrides:

- **Disposition (Auto-Creator.md section 13, row Rnn-F08): extend.** This feature adds touch, camera and accessibility
  adapters on top of two earlier features:
  - R02-F22 (feature 222: spatial controls and analytic picking);
  - R02-F26 (feature 226: games input, accessibility and haptics contract).

  The existing pieces are reused without change: the camera, handles, gesture arbiter, feedback planners, preferences
  and clue encodings.
- **Superseded source items:**
  - "no IAP": the single USD 1.99 non-consumable of UA-F08 is the only purchase.
  - A completed earlier device campaign as a prerequisite: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
- **Device-only items:** each of these is recorded in the device campaign after ImplementationLock-100:
  - the gesture feel on D1–D3;
  - VoiceOver navigation with real speech;
  - the system accessibility audits (owner ruling: audits wait for devices).
- **Owner-only:** none.
- **Who the users are:**
  - The engineer writing the 25 Round 3 games. That engineer needs one bounded 3D camera, one mapping from gestures to
    the camera, one way to give every picked 3D object a label and an action for VoiceOver, discrete alternatives for
    continuous dials, colour-independent clues on 3D surfaces, and HUD scaling with text size. Today the engineer writes
    all of this privately in each game.
  - The player who uses VoiceOver, Switch Control, Reduce Motion, larger text, or colour filters, and who must be able
    to complete every level. Switch Control reaches the same accessibility elements and actions as VoiceOver.
- **Consumers named by the source:** Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires.
- **Coverage:** all 25 Round 3 games. Their catalog `design.controls` fall into four kinds:
  - tune harmonics and phase (Wave mathematics, 12 games);
  - match spectral states (Chromatic logic, 7 games);
  - edit events in a loop (Temporal puzzles, 3 games);
  - rotate, cut or exchange solids (Crystal solids, 3 games).
- **What exists today (read-only audit of 2026-12-02; signatures verified):**
  - **Camera:** `OrbitCamera` (VisualCoreMath). It holds target, distance, yaw and pitch (pitch clamped to ±89°), and
    provides `orbit`, `zoom` and `ray(ndc:aspect:)`. It has no yaw limits, presets, reset, pan or Reduce Motion rule.
  - **Feature 222 (VisualCoreScenes):** `SpatialHandle`, `HandlePicker` (22-point touch radius), `HandleDrag`,
    `ControlHistory` (undo and redo), `AssistiveStep` (a discrete step alternative) and `SpatialControlError`.
  - **Feature 226:**
    - `GestureArbiter`, with `GestureKind` tap, doubleTap, longPress, drag, pinch and rotate (VisualCoreScenes);
    - `GestureAlternatives.missing` (VisualCoreExperience);
    - `AnnouncementPlanner`, `HapticPlanner`, `StateSign`, `stateSignProblems` and
      `transitionDuration(_:reduceMotion:)` (VisualCoreSimulation);
    - `ExperienceFeedback` (VisualCoreExperienceHost).
  - **Preferences:** `AccessibilityPreferences` with Reduce Motion, Reduce Flashing and colour-vision choice.
  - **Clues:**
    - `CodedState` and `CodedStateSet` (8 shapes, 4 patterns, separation checks);
    - `ColorVisionCondition.simulate` and `PaletteSeparation`;
    - `vc/clue.glsl` (`vc_clueShape`, `vc_cluePattern`, `vc_clueCoverage`, `vc_clueOutline`) and `ClueBadge`.

    All of these are 2D.
  - **Picking:** `ScenePicker` (R03-F06).
  - **Not present:**
    - a bounded orbit with limits, an authored preset and reset (26 Round 2 games each keep a private `*Orbit`);
    - a mapping from gestures to the camera;
    - a description that maps a picked object to a labelled action;
    - a shared VoiceOver element model for 3D objects;
    - a binding of discrete alternatives to dials;
    - clues on 3D surfaces;
    - HUD scaling with Dynamic Type beyond `ClueBadge`.

## Clarifications

### Session 2026-12-02

- Q: How do gesture outcomes move the camera, given that the arbiter reports cumulative values? → A: The gesture map
  keeps the last drag translation and the pinch start distance per gesture. Drag `[x, y, dx, dy]` (cumulative)
  applies the change since the previous outcome: yaw += Δdx · k and pitch −= Δdy · k (drag right turns right, drag up
  tilts up), with k = π/600 rad per point by default (a 600-point drag is 180°). Pinch `[scale]` sets distance =
  startDistance / scale, clamped. Double tap resets. Rotate `[angle]` maps to yaw only when the scene opts in. Began
  stores the start, ended and cancelled forget it. Rejected: treating cumulative values as deltas (the camera would
  accelerate during a drag); inertia (motion the player did not make, and against Reduce Motion).
- Q: What are an object's element frame and visibility, given that objects are `ScenePicker` shapes? → A: Each
  shape's bounding box is computed (sphere, box, capsule, tube and ribbon, polytope, mesh, and the union of an
  instance list's transformed boxes). The frame is the screen rectangle of the 8 projected corners, ignoring corners
  behind the camera, clipped to the viewport. An object is hidden when its box centre is behind the camera or its
  rectangle lies entirely outside the viewport. One element per described id, so an instance list is one element.
  Rejected: one element per instance (a 64-crystal lattice would flood VoiceOver; games describe instances as separate
  ids when each needs its own element).
- Q: How are 2D clues placed on 3D surfaces? → A: Triplanar by the dominant normal axis: the object-space position is
  projected onto the two other axes, divided by the cell size and wrapped into a cell −1…1 (`p = 2 · fract(q /
  cell) − 1`, y up). The existing `vc_clueCoverage` / `ClueReference.coverage` is evaluated there. The GLSL lives in
  `vc/clue3d.glsl` (including `vc/clue.glsl`). The CPU twin `SurfaceClue` lives in VisualCoreParameters, next to
  `ClueReference`, using `SIMD3<Double>` because that module has no dependencies. Rejected: UV-mapped clues (Round 3
  meshes have no shared UV convention for clues); a new clue alphabet (the existing 8 shapes × 4 patterns are already
  separation-checked).
- Q: Where does the HUD scale live and how does it grow? → A: A pure `HUDScale` in VisualCoreExperience, a module the
  host and the games already use. Text size is a step relative to the default (the default is 0; smaller sizes are
  negative; the largest accessibility size is +8). The factor is 1.0 for steps ≤ 0 and 1 + 0.1 · step above, capped at
  the maximum (≤ 2.0, default 1.8). Touch target = max(44, 44 · factor). The mapping from the platform's text sizes to
  steps lives in VisualCoreUI. Rejected: shrinking the HUD below the default for small text (the touch targets would
  drop under 44 points).
- Q: Where do VoiceOver elements get their actions, and is "Reset view" per object? → A: A scene container element
  model lists the object elements plus one container action "Reset view", present only when the camera has been
  moved. Each object's kind sets its traits: button → button; adjustable → adjustable (increment and decrement);
  toggle → button + selected state. Named actions are custom actions. All of them call one handler with
  `(id, action name)`. Rejected: per-object reset (the camera is scene-wide).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One bounded camera that every Round 3 scene can use (Priority: P1)

The engineer declares a scene's camera: the authored view, the yaw, pitch and distance ranges, and the target. The
player can orbit and zoom with gestures within those limits, and a double tap returns the view to the authored one. The
camera never shows the scene from an unreadable angle. Under Reduce Motion, a reset snaps straight to the authored view
instead of animating.

**Independent Test**: on the host, a sequence of fixed gesture outcomes is applied to a bounded camera. The camera
always stays inside its limits. A double tap restores the authored view exactly. A reset takes 0 seconds under Reduce
Motion and the declared duration otherwise. The ray through a screen point matches the existing projection.

**Acceptance Scenarios**:

1. **Given** a camera with yaw −60°…60°, **When** the player drags far to the right, **Then** yaw stops at 60°.
2. **Given** any orbit state, **When** the player double-taps, **Then** the camera equals the authored view.

### User Story 2 - Every picked 3D object has a meaning and an action (Priority: P1)

The engineer describes each pickable object once. The description gives its id, label, current value text, the
gameplay action of a tap, and, for dials, its increment and decrement actions. A tap that the picker resolves to an
object triggers that object's action. The same description feeds VoiceOver.

**Independent Test**:

- A fixed scene of 6 objects is described.
- A pick of each object yields its action.
- A pick of nothing yields no action.
- An object with no description is reported as missing, never silently ignored.

### User Story 3 - VoiceOver players reach and operate every object (Priority: P1)

A VoiceOver player swipes through the scene's objects in a stable reading order (declared order, then by screen
position). The player hears each object's label and value. The player adjusts dials by swiping up and down, and
triggers object actions by double-tapping or through named actions. Each element's frame follows the object on screen.

**Independent Test**:

- From the descriptions and a camera, the element model gives one element per object in the declared order.
- Each element has its label, value, adjustability and named actions.
- Each element has a frame equal to the screen bounds of the object's projected box.
- An object behind the camera or off screen is hidden.
- A simulator test builds the platform accessibility elements and reads them back.

### User Story 4 - Continuous dials have discrete, undoable alternatives (Priority: P2)

A harmonic, phase or rotation dial has a discrete step alternative that reaches every value the game accepts. Each
step is recorded so that it can be undone.

**Independent Test**:

- A phase dial with 12 steps reaches all 12 values by increments.
- Each change is recorded in the history, and undo restores the previous value.
- Steps clamp at the ends.
- A step to an exact value lands on that value.

### User Story 5 - Colour-independent clues on 3D surfaces and HUD scaling (Priority: P2)

Spectral and crystal states are drawn on 3D surfaces with the existing shape and pattern clues, so a colour-blind
player can tell states apart. HUD text and touch targets grow with the player's text size, within limits.

**Independent Test**:

- A GL frame of 4 cubes, each with a different clue, is drawn on both simulator runtimes. The clue patterns differ
  measurably between faces, and each face's clue coverage matches the 2D clue function evaluated at the face's surface
  coordinates.
- The HUD scale is 1.0 at the default text size, rises with larger sizes, stays capped at the stated maximum, and never
  gives a touch target under 44 points.

### Edge Cases

- **Degenerate camera input:** non-finite gesture values are ignored. A camera declared with min > max, a non-finite
  limit, or an authored view outside its own limits is refused.
- **Pinch past the distance range:** pinching past the range clamps it.
- **Rotate gesture:** a rotate gesture is not mapped unless the scene opts in.
- **Overlapping objects:** VoiceOver order follows the declaration, never depth.
- **Hidden objects:** an object hidden behind the camera gets no element, so focus never lands on an invisible object.
- **Missing descriptions:** a pickable without a description is a reported problem. A description whose id matches no
  pickable is also reported.
- **Values at the ends:** a dial at its maximum does not increment, and the value is announced unchanged.
- **Reduce Motion:** camera resets and focus moves snap instead of animating. Reduce Flashing is honoured by the games'
  own lights, not here.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F08-001**: A bounded orbit MUST hold yaw, pitch and distance within declared ranges. It MUST have an
  authored view inside those ranges, provide `reset`, report whether the view was moved, and produce the existing
  `OrbitCamera` for drawing and rays.
- **FR-R03F08-002**: A camera gesture map MUST turn gesture outcomes into camera changes:
  - drag → yaw and pitch, at a declared number of radians per point;
  - pinch → distance;
  - double tap → reset.

  It MUST ignore non-finite values and gestures the scene has not opted into.
- **FR-R03F08-003**: The reset transition MUST last 0 seconds under Reduce Motion, using the existing
  `transitionDuration`, and the declared duration otherwise.
- **FR-R03F08-004**: An object control description MUST give each object an id (matching its pickable), label, value
  text and kind:
  - `button`, with one activation action;
  - `adjustable`, with increment and decrement;
  - `toggle`;

  plus optional named actions.
- **FR-R03F08-005**: Resolving a pick MUST return the action of the picked object's description. It returns nothing
  for an empty pick. A check MUST report pickables without descriptions and descriptions without pickables.
- **FR-R03F08-006**: An accessibility element model MUST give one element per visible object, in declared order, with:
  - label, value and traits;
  - adjustability and named actions;
  - a screen frame computed from the object's projected bounds.

  Objects behind the camera or entirely off screen MUST be hidden.
- **FR-R03F08-007**: A platform adapter in VisualCoreUI MUST create accessibility elements from the model, wiring
  increment, decrement, activate and named actions to the game's action handler.
- **FR-R03F08-008**: A dial control MUST bind the existing `AssistiveStep` to `ControlHistory`. Every change is
  recorded and undoable, values clamp at the ends, and the dial reaches every discrete value.
- **FR-R03F08-009**: A GLSL library function MUST apply the existing 2D clue shapes and patterns to 3D surfaces, with
  a CPU twin for testing. It MUST be drawn on both runtimes with measurably different faces.
- **FR-R03F08-010**: A HUD scale MUST map the player's text size to a factor of 1.0 at the default, rising, capped at
  the stated maximum. Touch targets MUST be at least 44 points.
- **FR-R03F08-011**: Every input MUST be validated, and invalid input MUST be refused with a typed error and a reason
  code (`r3-f08.*`): invalid ranges, an authored view outside its ranges, a duplicate id, an empty label, a step
  outside its range, and a non-finite scale.
- **FR-R03F08-012**:
  - Existing types MUST keep their behaviour.
  - Every new public declaration MUST be documented and appear in the API baseline.
  - The API check MUST show only added lines.
  - The reference regression MUST pass in two chunks.
  - An audit document MUST map the four control kinds to the reused and new pieces.

### Input schema (proposals)

- **Orbit limits:**
  - `yaw` and `pitch` ranges, in radians and finite, with pitch inside ±89°;
  - a `distance` range inside the existing range;
  - the authored `target`, `yaw`, `pitch`, `distance` and field of view.
- **Gesture map:** radians per point for yaw and for pitch, pinch sensitivity, enabled gestures (drag, pinch,
  doubleTap, and optionally rotate), and the reset duration in seconds.
- **Object control:** `id` (an integer of 0 or more, unique), `label` (non-empty), `value` (text), `kind` (button,
  adjustable or toggle), named `actions`, and an optional `hint`.
- **Dial:** `name`, `start`, `step`, `range` and `history depth`, all passed through to the existing types.
- **HUD scale:** the text-size step (0 = default through the largest accessibility size) and the maximum factor (at
  most 2.0).

Impossible states, each refused:

- an orbit outside its limits after any operation;
- an element for a hidden object;
- two descriptions with one id;
- an adjustable object without increment and decrement;
- a HUD target under 44 points.

### Key Entities

- **Bounded orbit**: the limits, the authored view, the current view, and whether the view was moved.
- **Camera gesture map**: the sensitivities and the enabled gestures.
- **Object control**: id, label, value, kind and actions.
- **Accessibility element (model)**: id, label, value, traits, actions, frame and whether it is hidden.
- **Dial control**: the step and the history.
- **Surface clue**: shape, pattern and surface coordinates.
- **HUD scale**: the factor and the minimum target.

## Success Criteria *(mandatory)*

- **SC-R03F08-001**: Over 1,000 fixed gesture outcomes, the camera stays inside its limits 100% of the time. A double
  tap restores the authored view exactly. Reset durations are 0 seconds under Reduce Motion and the declared value
  otherwise.
- **SC-R03F08-002**: For a scene of 6 described objects, all 6 picks yield their action and an empty pick yields none.
  The check reports 1 undescribed pickable and 1 orphan description in the altered case.
- **SC-R03F08-003**: The element model gives 6 elements in declared order, each with its label, value and actions.
  Each frame equals the projected screen box within 0.5 points. 1 object placed behind the camera is hidden.
- **SC-R03F08-004**: On both simulator runtimes, the platform elements read back the same labels, values, traits and
  custom action names as the model, for 6 of 6 objects.
- **SC-R03F08-005**: A 12-step phase dial reaches 12 of 12 values. Every change is undoable. The ends clamp.
- **SC-R03F08-006**: For the surface clues, 4 of 4 clue faces differ from each other by at least 10% of their pixels
  on both runtimes. GPU coverage equals the CPU twin within 2 out of 255 at a fixed set of at least 64 sample points.
- **SC-R03F08-007**: The HUD scale is 1.0 at the default, non-decreasing over all text sizes, and at most the maximum.
  0 targets are under 44 points. At least 8 invalid-input cases each throw their typed error.
- **SC-R03F08-008**: The API check shows only added lines and 0 undocumented declarations. The reference regression
  passes 7 of 7. The audit names 4 of 4 control kinds.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the camera and the element model are pure functions of their inputs. Gesture sequences are
  fixed in tests. Camera state is presentation, never gameplay truth, so it is not part of snapshots or replays. A
  game may persist its view in its own snapshot if its own spec says so.
- **Invalid action:** invalid descriptions or limits are refused with a typed error when the scene is set up. Invalid
  gesture values are ignored. Actions on a hidden object cannot be reached.
- **UI behaviour:**
  - VoiceOver order, labels, values and actions come from the descriptions.
  - A "Reset view" action is offered as a named action of the scene container.
  - Under Reduce Motion, nothing animates.
  - HUD text and targets scale with text size.
- **Limits:**
  - at most 1,024 described objects per scene (equal to the existing handle limit);
  - camera ranges within the existing `OrbitCamera` limits;
  - a HUD factor of at most 2.0;
  - GL frames of at most 256 × 256.

## Counterexamples (real cases the feature must catch)

1. **Dragging past the pole.** A player drags upward continuously. Without a pitch limit the camera flips over the pole
   and the solid appears upside down. The bounded orbit stops at its declared maximum pitch.
2. **A ghost on VoiceOver.** A Temporal puzzles ghost snapshot is behind the camera after an orbit. Its accessibility
   element still exists and VoiceOver focuses an invisible object. The element model hides it.
3. **States told apart only by colour.** Two Chromatic logic states differ only in hue (red and green). Under the
   red–cyan colour-vision simulation they are nearly identical. The surface clues give them different shapes or
   patterns, and their faces differ by at least 10% of their pixels.

## Rejection as a duplicate

The feature is closed as reuse if the audit shows shared types already exist for a bounded camera, a gesture map, an
element model for 3D objects, dial bindings and surface clues. In that case only the audit and adapters are added. The
feature never adds a second camera type, a second gesture arbiter or a second clue encoding.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge each run with their skills.
- The host tests and the simulator tests (accessibility elements and clue frames on both runtimes) pass with run-check
  evidence.
- The API check and the reference regression in two chunks pass.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreScenes/BoundedOrbit.swift`: the bounded orbit and the camera gesture map.
- `Packages/VisualCore/Sources/VisualCoreScenes/SceneControls.swift`: object control descriptions, pick resolution,
  the accessibility element model, and the dial control.
- `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneAccessibility.swift`: the platform element adapter.
- `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/clue3d.glsl` and its CPU twin in
  `Packages/VisualCore/Sources/VisualCoreParameters/SurfaceClue.swift`.
- `Packages/VisualCore/Sources/VisualCoreExperience/HUDScale.swift`: the HUD scale (clarification 4).
- Tests for each, and `docs/architecture/controls-audit-round3.md`.

## Assumptions

- Gesture feel, VoiceOver speech and the system audits are device items; simulators verify structure, not feel.
- Round 2 games keep their private orbits; migrating them is not in scope.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` (the specify prompt);
  - `docs/catalog/experience-catalog.json` (families and controls);
  - Auto-Creator.md section 13 (the disposition);
  - features 222 and 226 (the prior completions).
