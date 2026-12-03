# Feature Specification: R03-G01-06 — Harmonic Helix: Touch and spatial interaction

**Feature Branch**: `r03-g01-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-06 (migration ledger, game feature of experience R03-G01) · FR-R03G0106-###,
SC-R03G0106-###, T-R03G0106-###

**Input**: the archived R03-G01-06 `/speckit-specify` prompt (round3.md line 1554) with the canonical overrides of the
invocation. Product intent: "Adjust phase offsets so three spirals touch fixed target rings." Feature contract:
"Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives." Math basis:
u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing targets of `Packages/ExperiencesRound03`
  (experience R03-G01 only). It adds no app target, bundle identifier, scheme or store listing. The app does not link
  the experience before its integration gate X-R03-G01, and the experience presenter is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared adapters:
  - R03-F08: bounded orbit camera, camera gesture map, object controls, scene accessibility, HUD scale;
  - R03-F06: the scene picker, with exact tube, capsule and torus-mesh hits and the nearest hit in depth;
  - the shared gesture arbiter.
  A shared piece is changed only after a failing test and an ADR.
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G01-04 (pass 2026-12-03): `HarmonicHelixSceneCompiler` (parts with kind, index and mesh; colour roles; a
    pinned scene digest), `HelixSceneFraming` and the unlit drawing.
  - R03-G01-05 (pass 2026-12-03): the lit drawing and presentation (`HarmonicHelixLitDrawing`, glow per tier, look
    table, governor), with five lit stills per runtime.
- **Rules reused unchanged (R03-G01-01):** `HarmonicHelixPlay.apply(_:)` with the normalized actions `turn`, `set`,
  `undo`, `redo`, `restart` and `commit`, typed rejections (`RejectReason`, `RejectCue`) and the state fingerprint.
  A turn and a set cost one move each; undo, redo, restart and commit are free.

## Clarifications

### Session 2026-12-03

- Q: Which screen direction turns a spiral's dial? → A: the braid's long axis (world +z, along which every spiral
  rises), projected to the screen at the touch-down hit point. Travel along it counts positive steps, against it
  negative. When the projected axis is shorter than 0.25 of the projected world x unit at that point (the camera
  looks down the braid), the screen +x direction is used instead. Rejected: a circular twist around the spiral (thin
  tubes give no stable centre); always screen-horizontal (wrong when the braid stands vertical); the spiral's local
  tangent (it swings with every sample and reverses on loops).
- Q: Where does the interaction logic live? → A: in the pure `HarmonicHelixScene` target, beside the snapshot and
  framing it reads, so it is host-testable. The iOS target only bridges UIKit to it. Rejected: the Core target (it
  stays rules only, with no camera or picking); the Experience target (not host-testable).
- Q: How are the highlight and the pending preview drawn? → A: both use the existing lit drawing.
  - **Highlight:** a per-part uniform multiplies the selected spiral's emission (rim and core) by `highlightRim`
    (1.3). The CPU twin gains the same factor, and the parity grid adds a highlighted spiral. (Amended at implement:
    a rim-only factor raised the luminance by only 0.035; research D7, amendment 1.)
  - **Preview:** the snapshot compiled at the pending step through the R03-G01-04 scene cache, handed to
    `update(snapshot:)`, which rebuilds only that spiral's parts.
  Rejected: an outline post-pass (a second effect chain); a separate halo mesh (new geometry and new picking
  exceptions); a translucent ghost spiral (blending order and doubled glow).
- Q: Is any interaction state persisted? → A: no. Selection, pending turn and camera live only for the session. A
  resumed level opens at the authored view with nothing selected. Persistence of play is R03-G01-08's, and the level
  catalog is unchanged. Rejected: saving the camera per level (a schema change for a view the player resets with one
  tap).
- Q: What are the resource caps and fallback paths on the smallest device (D3)? → A:
  - **Rebuild cap:** a pending-step change rebuilds at most the parts of one spiral (its tube and its marker). Changes
    are coalesced to one rebuild per frame, and the R03-G01-04 per-tier triangle and memory budgets bound each
    rebuild.
  - **Picking cap:** picking tests at most the level's parts (≤ 3 spirals, ≤ 24 rings, ≤ 16 volumes) once per
    touch-down.
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, the highlight is not drawn. The selection
    is still shown by the accessibility value and announced, and play continues.
  Device timing is measured only in the device campaign.

## Product meaning

The player shifts the phase of each spiral until all three thread their target rings. This feature makes that shift
physical: put a finger on a glowing spiral, slide it, and watch the spiral roll along its axis, step by step. The same
moves are possible without touch: a hardware keyboard and VoiceOver reach every dial, undo, redo, restart, check and
reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G01-01. The same action list
gives the same play state whatever the input method.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn a spiral by dragging it (Priority: P1)

The player touches a spiral and drags. The touched spiral is selected and previews its new phase while the finger
moves. On release, exactly one turn is applied.

**Why this priority**: this is the game's core verb. Without it, nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the finger goes down on spiral s and moves along the drag direction of s by
   k·24 points (k ≥ 1), **Then** the preview shows dial d(s) at its current step + k (mod steps), and no action is
   sent before release.
2. **Given** that drag, **When** the finger lifts, **Then** exactly one `.turn(dial: d(s), by: k)` is sent at the
   current tick, the play spends one move, and the preview ends.
3. **Given** a drag whose net travel rounds to 0 steps, **When** the finger lifts, **Then** no action is sent and no
   move is spent.

---

### User Story 2 - Pick the right spiral in depth (Priority: P1)

Where spirals cross in the picture, the touch picks the spiral nearest the viewer under the finger. A touch on a ring,
a forbidden volume or empty space never turns a dial.

**Why this priority**: a wrong pick turns the wrong dial and costs a move.

**Independent test**: the picker resolves a fixed set of screen points to the expected part, with a recorded reason.

**Acceptance Scenarios**:

1. **Given** two spirals that overlap at a screen point, **When** that point is touched, **Then** the spiral with the
   nearer hit along the view ray is selected.
2. **Given** a touch that hits a ring or a volume first, **When** it is dragged, **Then** no dial turns, and the
   drag orbits the camera as on empty space.
3. **Given** a touch within 22 points of a spiral's centre line but on no surface, **When** it goes down, **Then**
   that spiral is selected (the shared picker's touch radius; the nearer in depth wins when two qualify).

---

### User Story 3 - Look around the braid (Priority: P1)

A drag on empty space orbits the camera within limits, a pinch zooms within limits, and a double tap on empty space
or "Reset view" returns to the authored view.

**Why this priority**: crossings hide each other; the player must see where a spiral meets its ring.

**Independent test**: a transcript moves the bounded orbit; yaw, pitch and distance stay within the limits, and a
reset returns exactly to the authored view.

**Acceptance Scenarios**:

1. **Given** the authored view, **When** the player drags on empty space by (dx, dy) points, **Then** yaw and pitch
   change by π/600 per point, clamped to the limits.
2. **Given** a moved camera, **When** the player double-taps empty space, **Then** the camera returns to the authored
   yaw, pitch and distance. With Reduce Motion, the return is immediate.
3. **Given** any camera move, **When** the play state is compared before and after, **Then** the fingerprint is
   unchanged (the camera is never game state).

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard or VoiceOver selects a dial, sets a pending turn, and applies it. They can also undo,
redo, restart, check and reset the view. Every input method costs the same number of moves for the same result.

**Why this priority**: assistive parity is a store and accessibility requirement, and a launch rule of the app.

**Independent test**: the keyboard and accessibility command transcripts produce the same action lists as the touch
transcript of story 1.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player presses Tab (or Shift-Tab) and then →/← k times and Return,
   **Then** one `.turn(dial: d, by: ±k)` is sent, exactly as for a drag of k steps.
2. **Given** VoiceOver, **When** the player focuses the spiral element of dial d, swipes up k times and activates it,
   **Then** one `.turn(dial: d, by: k)` is sent. The element's value reads "step s of n, pending +k".
3. **Given** any input method, **When** the player chooses Undo, Redo, Restart, Check or Reset view (keyboard:
   ⌘Z, ⇧⌘Z, ⌘R, Space, 0; VoiceOver: custom actions), **Then** the matching action is sent (Reset view changes only
   the camera).

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When an action is refused, the player sees why, and nothing changes.

**Why this priority**: a silent refusal reads as a broken game.

**Independent test**: each refusal in a transcript yields its cue and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** no moves left, **When** a turn is applied, **Then** it is refused with `budgetExhausted`, the cue is
   `flashBudget`, and the fingerprint is unchanged.
2. **Given** a solved level, **When** the player drags a spiral, **Then** no preview starts, the touch orbits nothing
   (it explains instead), and the explanation "Solved — undo or restart to keep playing" is announced once.
3. **Given** nothing to undo, **When** Undo is chosen, **Then** it is refused with `nothingToUndo` and announced.

---

### Edge Cases

- **Second finger during a dial drag.** The dial drag is cancelled (no action), and the pinch takes over the camera.
- **Touch cancelled by the system** (incoming call, control centre). The preview ends and no action is sent.
- **Very large drag.** The pending turn is clamped to ±(steps − 1); wrapping beyond a full turn is never sent.
- **Selection of a spiral whose dial was removed by a level change.** The selection clears on the next snapshot.
- **View resize or rotation during a drag.** The drag continues in the new coordinates; no action is lost or
  doubled.
- **Spin animation.** Picking uses the snapshot shown at touch-down for the whole gesture. Spin never moves the
  pick target under the finger.
- **Lit drawing fell back to unlit.** No highlight is drawn; the selection is still announced (clarification 5).
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`), and the interaction never retries it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0106-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel;
  1–2 pointers) and the touch-down scene snapshot into Harmonic Helix actions, camera changes, selection, a pending
  turn and feedback, with no screen.
- **FR-R03G0106-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Spirals are picked as their tubes; rings and volumes block what lies behind them. The nearest
  hit in depth wins; with no surface hit, the shared screen fallback picks a spiral within the shared minimum
  touch radius (22 points).
- **FR-R03G0106-003**: A drag from a spiral MUST map travel along its drag direction (clarification 1) to a pending
  turn of round(travel / 24 points) steps, clamped to ±(steps − 1). It MUST send exactly one `.turn` on release when
  the pending turn is non-zero, and nothing otherwise.
- **FR-R03G0106-004**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0106-005**: Selection MUST be a single dial or none. Tapping a spiral selects its dial; tapping empty space
  clears the selection. The drawing MUST show the selected spiral with a highlight: its emission is raised, it
  keeps its role hue, and it stays under the glow cap of R03-G01-05. Selection, pending turn and camera are never
  persisted (clarification 4).
- **FR-R03G0106-006**: A keyboard map MUST provide:
  - Tab and Shift-Tab: next or previous dial;
  - → and ←: pending ±1;
  - Return: apply the pending turn;
  - Escape: clear the pending turn;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart;
  - Space: check (commit);
  - 0: reset view.
  The keyboard path MUST produce the same actions as touch for the same intent.
- **FR-R03G0106-007**: Accessibility MUST expose one adjustable element per dial, plus the shared "Reset view" when
  the camera has moved:
  - **Label:** the spiral's role colour name and number.
  - **Value:** "step s of n", plus "pending ±k" while a turn is pending.
  - **Increment and decrement:** adjust the pending turn.
  - **Activate:** applies it.
  - **Custom actions:** Undo, Redo, Restart, Check.
  Element frames MUST come from the shared projection of the spiral bounds; hidden parts give hidden elements.
- **FR-R03G0106-008**: Every refused action MUST surface its `RejectCue` and the announcement text of the fixed
  table, and MUST leave the play state unchanged. The interaction MUST never retry a refused action. The one
  exception is `staleTick`: it is a caller timing fault, never a player's move, so its cue is `none` and nothing is
  announced.
- **FR-R03G0106-009**: The same intent MUST cost the same moves whatever the input method: one move per applied turn,
  however many steps it covers; no move for selection, preview, camera or a cancelled gesture.
- **FR-R03G0106-010**: Pointer, keyboard and accessibility transcripts MUST replay deterministically:
  - the same transcript on the same level gives the same action list, the same final fingerprint and the same
    replay digest of R03-G01-02;
  - the same holds on the host and on both simulator runtimes.
- **FR-R03G0106-011**: An iOS input adapter MUST bridge UIKit to the pure controller:
  - touches become pointer events in view points;
  - `UIKeyCommand`s cover the keyboard map;
  - accessibility elements come through the shared scene accessibility.
  The controller's minimum touch target MUST follow the shared HUD scale (44 points, enlarged with Dynamic Type).
- **FR-R03G0106-012**: Real GL stills of the selection highlight and of a pending-turn preview MUST be captured
  offscreen on both simulator runtimes for three levels and stored as PNG evidence with their SHA-256. These are
  renderer output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points per step | 8 … 64 | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightRim` | emission factor (rim and core) of the selected spiral | 1.0 … 1.5 | 1.3 |

Invalid values are refused with reason code `r3-g01.input`. Two values are fixed, not settings: the camera rate is
the shared map's π/600 rad per point, and a pending turn is always clamped to ±(steps − 1). The drag start
(10 points) and the double-tap interval (0.3 s) are the shared recognizers' defaults and are not settings of this
game (research D2).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase (began, moved, ended, cancelled), pointer id, location in
  points, timestamp. The tick is supplied by the caller.
- **HelixInteractionState**: idle, spiral press, dial drag, camera drag, pinch, or explaining. It holds the
  touch-down snapshot, the selected dial and the pending turn.
- **HelixInteractionOutput**: the actions to apply, the camera, selection, the pending turn, feedback cues and
  announcements.
- **HelixKeyCommand** and the accessibility path (`select(dial:)` plus the per-dial `SceneControls` with increment,
  decrement, activate and custom actions): the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0106-001**: 12 of 12 scripted touch transcripts (4 levels × turn forward, turn back, cancelled drag)
  give exactly the expected action lists and final fingerprints on the host and on both simulator runtimes.
- **SC-R03G0106-002**: Depth picking:
  - on 3 levels, 100 % of 64 fixture points pick the part the CPU ray test names (nearest in depth);
  - no touch on a ring, a volume or empty space ever produces a turn.
- **SC-R03G0106-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, and a
  reset returns the authored view exactly. The play fingerprint is unchanged by any camera transcript.
- **SC-R03G0106-004**: Parity:
  - keyboard and accessibility transcripts for the same intents as SC-001 produce identical action lists and move
    counts (12 of 12);
  - each dial has one accessibility element with the stated label, value and actions.
- **SC-R03G0106-005**: Every refusal in a transcript of 8 refusal cases surfaces its cue and the table's
  announcement (none for `staleTick`) and leaves the fingerprint unchanged (8 of 8).
- **SC-R03G0106-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest. The digest of the fixture transcripts is pinned.
- **SC-R03G0106-007**: The highlight keeps the selected spiral's hue within 15°. Its luminance rises by at least 0.05
  over the unselected spiral in the still, and the glow cap rules still pass.
- **SC-R03G0106-008**: Stills of the selection and pending-preview frames for 3 levels are stored per runtime with
  their SHA-256, and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks. The same transcript gives the same outputs on the host and both simulator runtimes
  (SC-006).
- **Portability.** The highlight is one float uniform in the existing GLSL ES 3.00 lit fragment, with no extension.
  The highlighted spiral matches its CPU twin within 2/255 on both runtimes (as FR-R03G0105-003).
- **Memory.** The interaction keeps one snapshot reference, one arbiter and one orbit (under 1 MB). The pickables add
  at most 3 × 512 samples. Preview rebuilds stay within the R03-G01-04 per-tier budgets, at most one spiral's parts
  per frame.
- **Performance.** At most one pick per touch-down and O(1) work per moved event. Latency and feel are measured only
  on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this game. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched (the shared purchase controller). No input is recorded,
  logged or sent anywhere. There are no analytics, ad SDKs or tracking identifiers. Announcements are English strings
  in a fixed table, localized later with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G01-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeDial` shakes the spiral's preview
  for 0.25 s, or not at all with Reduce Motion; `flashBudget` pulses the move counter) and announces the reason. It
  never changes state locally.
- **UI.**
  - The pending turn is drawn as a preview of the spiral at the pending step.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.**
  - At most 2 pointers.
  - At most 8 dials and 1,024 steps (R03-G01-01).
  - A pending turn of at most ±(steps − 1).
  - One action per gesture.

## Counterexamples (real cases the interaction must catch)

1. **Crossing spirals.** In hh-061, spirals 1 and 2 cross in the authored view. A screen-space nearest-centre pick
   chooses the far spiral. The depth pick must choose the near one (SC-002).
2. **Move drain by keyboard.** If each arrow press were a turn, a 5-step change would cost 5 moves by keyboard but 1
   by drag. The pending-turn model makes both cost 1 (SC-004, FR-009).
3. **Ring under the finger.** A drag that starts on a ring in front of a spiral must not turn that spiral (US2 AC2).

## Impossible states

- A turn sent while no dial is selected.
- Two actions from one gesture.
- A camera change that alters the fingerprint.
- A pending turn outside ±(steps − 1).
- An accessibility element for a dial the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker or the gesture
arbiter, or if it adds a second action set beside R03-G01-01's. It only maps inputs onto them.

## Exit gates

- Host tests: the controller, keyboard and accessibility transcripts, picking fixtures and input refusals.
- Simulator tests on iOS 27.2 and 26.5: the iOS adapter (touch bridging, key commands, accessibility elements) and
  the highlight and preview stills.
- ci-local, the reference regression (two chunks), docs and script tests; converge until nothing is appended.

## Proposed files (not yet built)

- `HarmonicHelix/Scene/HarmonicHelixInteraction.swift`: the pointer controller, selection and pending turn.
- `HarmonicHelix/Scene/HarmonicHelixInputMap.swift`: the keyboard map, accessibility commands and input settings.
- `HarmonicHelix/Scene/HarmonicHelixPicking.swift`: pickables from a snapshot, plus a drag direction per spiral.
- `HarmonicHelix/SceneTests/HarmonicHelixInteractionTests.swift`: host transcripts.
- `HarmonicHelix/Experience/HarmonicHelixInputView.swift`: the UIKit bridge, key commands and accessibility.
- `HarmonicHelix/ExperienceTests/HarmonicHelixInputTests.swift`: simulator adapter tests and stills.
- Edits:
  - `HarmonicHelixLitDrawing.swift` and `HarmonicHelixShaders.swift`: the selection highlight and the pending
    preview;
  - `Package.swift`: dependencies.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- The highlight is a uniform change, not new geometry. The pending preview is the snapshot compiled at the pending
  step (reusing the scene cache of R03-G01-04); see clarification 3.
- Colour role names (cyan, magenta, gold) come from the R03-G01-04 roles.
