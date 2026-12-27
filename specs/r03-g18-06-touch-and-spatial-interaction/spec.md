# Feature Specification: R03-G18-06 — Wavefront Weaver: Touch and spatial interaction

**Feature Branch**: `r03-g18-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Implemented on 2026-12-27

**Ledger gate**: R03-G18-06 (migration ledger, game feature of experience R03-G18) · FR-R03G1806-###,
SC-R03G1806-###, T-R03G1806-###

**Input**: the archived R03-G18-06 `/speckit-specify` prompt (round3.md line 19659) with the canonical overrides of
the invocation.
- Product intent: "Place wave sources so peak interference draws a target contour."
- Hero art: expanding translucent wave shells that converge into bright nodes; analytic oscillators, curve meshes,
  interference and emissive colour, all from code.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases. In this game (R03-G18-01) every source
  has a phase φ of 0 … 11 twelfths and one shared wavelength; a cell is a bright node exactly when every source
  arrives there at index 0 (`WavefrontWeaverField`).
- Solver basis: bounded integer enumeration (R03-G18-02). This feature computes no solution.

**Source provenance**: the archived specify prompt (`python3 scripts/planning_index.py prompt --feature R03-G18-06
--stage specify`); the R03-G18 design in `docs/archive/planning/rounds/round3.md`;
`docs/catalog/experience-catalog.json` (R03-G18, premium); the committed Wavefront Weaver targets of R03-G18-01 … 05
(all recorded pass); the recorded touch feature of Color Vaults (R03-G16-06, the model of this document) and the one
of Color Alchemy Spires (R03-G05-06, the only game that uses the shared carry flow today); the shared code of
VisualCore and VisualCoreRendering, read at HEAD `2dbb27061` on 2026-12-27.

**Where the figures come from**: every figure marked *(model)* was computed on 2026-12-27 by an independent Python
script (`<scratch>/g1806/model/g1806_model.py`, 100 levels, no Swift code) from the stored curriculum
`WavefrontWeaverCurriculum.json`, the published scene dimensions of R03-G18-04 and the authored camera. It is a
drafting model, not evidence: the gate's own tests must reproduce the figures it relies on. As a cross-check, its
bounds radii (2.615, 3.308 and 3.434 for ww-001, ww-041 and ww-081) agree with the ones that R03-G18-04 states as
about 2.62, 3.31 and 3.44. The feature is built since 2026-12-27; the measured values stand in `tasks.md`, §Measured
results.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `WavefrontWeaverScene` and `WavefrontWeaverExperience` targets of
    `Packages/ExperiencesRound03`, and shared sources to `Packages/VisualCore` only where a piece is lifted.
  - It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no presenter, registration or
    `project.yml` link. Wavefront Weaver becomes a registered candidate at R03-G18-10 and is integrated at X-R03-G18.
  - The experience is premium. Entitlement comes from the shared purchase controller and nothing here touches it. No
    advertising of any kind, no network, no account, no tracking.
- **No new input stack.** The following shared pieces are reused unchanged:
  - camera: `BoundedOrbit`, `OrbitCamera`, `SphereFramer`, `CameraGestureMap.standard`, `ScreenProjection`;
  - gestures: `GestureDeclaration.sceneDefaults` and the carry flow `CarryGesture` with `CarryTarget` and its events;
  - picking: `ScenePicker` with its touch fallback, `Pickable`, `PickShape.codedMesh`, `Mesh.subMesh(triangles:)`,
    `ScenePickCache`;
  - stepping: `RingTwist`, `SteppedCommit.unitStep`, `SceneInputRanges`;
  - selection: `SceneSelectionCycle`, `SelectionHighlight`, `VertexCode`; in VisualCoreRendering `HighlightUniforms`,
    `GLSL/vc/highlight.glsl`, `LitShading.saturatedIfWhite` and `CodedPartCache`;
  - keys and words: `SceneKeyInput`, `SceneKeyModifiers`, `SceneKeyBinding`, `SceneHistoryCommandMap`,
    `SceneAnnouncements`, `SceneElement.grown`;
  - in VisualCoreUI, `SceneInteractionView` and `SceneInputHost`; in the tests, `SceneTestGeometry`,
    `ScenePointerScript` and `FlashCounter`.
  The handle kit (`SpatialHandle`, `HandleDrag`, `ControlHistory`) is not used: it serves continuous handles, while
  every move here is one discrete step and the play already keeps its own undo and redo (`SnapshotHistory`). A shared
  piece is changed only after a failing test and an ADR.
- **Reuse first (CLAUDE.md rule 13).** What this interaction would copy from another game is lifted into VisualCore
  first, and the earlier game adopts it with its pinned transcript digests unchanged. The candidates known today are
  in §Lift candidates; the plan's copy check decides.
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, after
  ImplementationLock-100. D3 is never updated from iPadOS 26.5. No simulator figure is a device measurement.
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G18-04 (pass 2026-12-26, record commit `aa90e49d6`): `WavefrontWeaverSceneCompiler` and
    `WavefrontSceneCache`.
    - Layout: cell (x, y, z) stands at world (x − (sx − 1) ÷ 2, 0.70 + z, (sy − 1) ÷ 2 − y). Lattice +y points to
      world −z and lattice +z points up. The pitch is 1.
    - A source: a ball of radius 0.18 when movable or a bevelled cube of 0.32 when anchored; an oscillator ring of
      radius 0.30; a hand at angle 2πφ ÷ 12, so that phase +1 moves it clockwise seen from above; a ball tip when the
      dial turns, a cube tip when it is locked.
    - Rocks are cubes of 0.40. A target is a round ring and a forbidden cell a square frame under its cell. A bright
      node is a bead above its cell. The shells are translucent slabs clipped to the lattice walls.
    - Its plan (§Mitigations deferred) hands "a camera that frames the selected layer and touch" to this gate (clarify
      Q2). Scene digests and unlit stills are pinned.
  - R03-G18-05 (pass 2026-12-27, record commit `d90125983`): the lit drawing with four look tiers, the shell blend
    order that follows the eye, and the part codes (source body 0, oscillator 1, hand 2; shells by radius index).
    Ground, rocks, marks and nodes carry no code.
    - `WavefrontWeaverLitDrawing` already takes a camera (nil draws the authored view), a state, a beat, Reduce
      Motion and Reduce Flashing. It has no highlight.
    - Its hand-over to this gate: "at least 10 frames between two drawn state changes, also in replays and hints,
      with its test; the inputs beat, Reduce Motion and Reduce Flashing" (FR-R03G1806-010, 011).
    - Its second hand-over, `qualityTiers`, is answered in clarify Q5.
- **Rules reused unchanged (R03-G18-01):** `WavefrontWeaverAction`, `WavefrontWeaverPlay`, `WavefrontWeaverField`
  (its `applied` is the only transition rule), `ActionRejected` with its cues, and `WavefrontWeaverReplay`.

## Product meaning

The player stands in front of a small lattice of cells. Sources send out wave shells. The player slides a source one
cell at a time, or turns its phase dial one twelfth at a time, until bright nodes stand on every target ring and on no
forbidden frame. This feature makes that possible by touch, by keyboard and by VoiceOver, with the same moves and the
same costs in each, and lets the player walk round the lattice, look closer and take steps back.

What the stored levels ask of the input *(model)*:

| Fact | Value |
|---|---|
| Levels; sources | 100; 169 |
| Sources that only move, only turn, do both, do neither | 91, 53, 7, 18 |
| Levels with 1, 2 and 3 layers | 60, 27, 13 |
| Steps in the stored solutions | 415: 285 moves (40 of them between layers) and 130 turns |
| Longest stored solution | 9 steps (ww-099, ww-100), 10 actions with the check |
| Longest run of one repeated step | 5 turns (ww-100) |
| Budget | 5 … 11 steps |
| Most marks; most sources and marks together | 8; 11 |

## Clarifications

### Session 2026-12-27

The lead decided these under the owner's standing delegation (CLAUDE.md rule 7).

- Q1: Do moves and turns use one gesture flow or two? → A: One, the shared carry flow. Its sources are the balls and
  dials, its targets the steps, so one arbiter and one orbit exist and one drop gives one action per gesture.
  - Rejected: the twist flow for both, because it knows one axis and ±1 and cannot name six directions. Rejected: a
    carry flow and a twist flow side by side, because each owns an orbit and an arbiter that would need syncing.
- Q2: Does this gate need the layer camera that the plan of R03-G18-04 deferred to it? → A: No. Orbit, zoom and readings
  that name the cell and layer serve the 40 multi-layer levels, and the authored view shows some surface of every source
  at the start *(model)*. The deferral of R03-G18-04 is closed by this decision.
  - Rejected: a camera that moves on selection. It moves the picture without being asked, needs a Reduce Motion form and
    changes what a drag direction means between two drags.
- Q3: May a drag change the layer? → A: Yes, in the 40 levels with more than one layer, as a direction like any other.
  The smallest angle between drawn directions is 28.3° on the phone view, and a wrong preview can be taken back before
  release.
  - Rejected: layer changes only by key or button. 40 stored solution steps change the layer, and a touch player would
    meet a move that the lattice shows but does not allow.
- Q4: Where does the 10-frame pacer live, and who builds it? → A: In VisualCore, as a small pure type, built by this
  gate, which starts first. R03-G19-06 adopts it as the second caller, then the -06 gates of R03-G20 … G23.
  - Rejected: a game-local pacer lifted later, because the second game follows at once. Rejected: slowing the play
    itself, because actions would be lost or delayed.
- Q5: Which gate owns `qualityTiers`? → A: R03-G18-08 declares it with the experience core and proves it equal to the
  four looks of the table; R03-G18-10 checks it. This gate brings no presenter and no core type to hold it.
  - Rejected: declaring it here or in R03-G18-07, because neither has the type; the recorded games did it the same way.

### Amended at checklist, 2026-12-27

Findings of [checklists/interaction.md](checklists/interaction.md), worked into this text:

- F1: a command during a carry ends the carry; the release then sends nothing (§Edge Cases, FR-008).
- F2: a changed play or view size ends the carry too; the camera is framed at the next touch (§Edge Cases).
- F3: a touch-down picks, and measures its steps, on the snapshot that is drawn (FR-002).
- F4: the flat fallback draws with the same camera, whenever it is made (FR-006).
- F5: a new level reaches the input only together with its picture (§Edge Cases).
- F6: SC-007 is judged by the mean per role; grey roles have no hue to compare.
- F7: two sweeps on the tablet view prove the ring twist; no phone transcript reaches it (SC-001).
- F8: SC-003 compares the 8 different intents of SC-001.
- F9: each refusal names its level: 12 transcripts and the blocked drag (SC-005).
- F10: camera, interrupted and opposite-view transcripts have a number (SC-001, SC-004).
- F11: a selecting command and activate announce; keys on a fixed control or an ended play answer (FR-008, FR-009).
- F12: an ended play answers with the ended text for every source, fixed ones too (US5, FR-006).
- F13: a forbidden cell reads its arrivals too; numbers start at 0; parts are joined by ", " (FR-005).
- F14: SC-002 names its view, camera, state and touch radius.
- F15: ring or screen x is decided once, at touch-down (FR-004).
- F16: byte equality holds with no camera set (FR-007, SC-007).
- F17: "Reset view" is an action of the container, not an element (FR-009).
- F18: an object outside the view has no element until it is back in view (FR-009).
- F19: one set of numbers for pickables, projections and memory (§Non-functional guardrails).
- F20: the nine stills name their source, step and mark (SC-008).
- F21: what restart and undo do after the end is handed to R03-G18-10 (§Assumptions).
- F22: every requirement names its success criterion (§Traceability); elements and settings are measured.
- F23: the camera limits and the tap are given as numbers (FR-005, FR-006).
- F24: the file and caller lists agree with the plan (§Lift candidates, §Proposed files).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Slide a source one cell (Priority: P1)

The player puts a finger on a movable source and drags. The source steps to the neighbour cell that lies in the
direction of the drag, the shells and nodes show what that would do, and lifting the finger makes the move.

**Why this priority**: 98 of the 169 sources move, and moves are 285 of the 415 stored solution steps. Without this
the game cannot be played by touch.

**Independent test**: scripted drags on ww-021, ww-026 and ww-081 give exactly the expected moves and fingerprints.

**Acceptance scenarios**:

1. **Given** ww-021 at its start with source 0 at (3, 2, 0), **When** the player drags from it along the drawn −x
   direction and lifts, **Then** one move −x is sent, one step is spent and the source stands at (2, 2, 0).
2. **Given** the same start, **When** the finger travels three cells along −x before it lifts, **Then** still exactly
   one move −x is sent.
3. **Given** a drag that shows a preview, **When** the finger returns to where it started before it lifts, **Then**
   nothing is sent and the drawing returns to the play's state.
4. **Given** ww-061, which has two layers, **When** the player drags source 0 along the drawn −z direction, **Then**
   it steps to the layer below. In a level with one layer no drag means a layer change.

---

### User Story 2 - Turn a phase dial (Priority: P1)

The player puts a finger on a source whose dial turns and sweeps clockwise or anticlockwise. The hand steps by one
twelfth, the shells grow or shrink, and lifting the finger makes the turn.

**Why this priority**: 60 of the 169 sources turn, 52 of the 100 stored solutions use a turn, and turns are 130 of the
415 stored solution steps *(model)*.

**Independent test**: scripted sweeps on ww-001 and ww-026 give exactly the expected turns and fingerprints.

**Acceptance scenarios**:

1. **Given** ww-001 with source 0 at phase 11, **When** the player sweeps one step anticlockwise and lifts, **Then**
   one turn −1 is sent, the phase is 10 and one step is spent.
2. **Given** a source at phase 11, **When** it is turned +1, **Then** the preview and the play both show phase 0.
3. **Given** ww-026, whose source both moves and turns, **When** the drag starts on its ball, **Then** the source
   moves; **When** it starts on its ring or hand, **Then** the dial turns.
4. **Given** an anchored source with a locked dial, **When** the player drags from it, **Then** nothing is sent, the
   lock cue is given and the reason is announced.

---

### User Story 3 - Read the lattice by touch and look round it (Priority: P1)

The player taps a source, a target or a forbidden cell to select it and hear what it is and what arrives there. A drag
from anywhere else orbits the camera, a pinch changes the distance and a double tap on empty space restores the view.

**Why this priority**: shells overlap and layers stand behind each other. A player who cannot tell which part is
which, or cannot look behind it, cannot reason.

**Independent test**: 64 fixture points on each of 3 levels pick what an independent ray test names, and camera
transcripts leave the play fingerprint unchanged.

**Acceptance scenarios**:

1. **Given** a source seen through a wave shell, **When** the player taps it, **Then** the source is selected, never
   the shell.
2. **Given** a tap on a target ring, **When** it is recognised, **Then** the target's cell, whether it is a bright
   node, and each source's arrival are read, and no action is sent.
3. **Given** any camera, **When** the player drags from a rock, a shell or empty space, **Then** the view orbits
   within its limits and the play state does not change.
4. **Given** a moved camera, **When** the player double-taps empty space or chooses "Reset view", **Then** the
   authored view returns exactly.

---

### User Story 4 - Play without touching the lattice (Priority: P1)

A player who uses a keyboard, VoiceOver or Switch Control can select every source and mark, make every move and turn,
undo, redo, restart, check and reset the view.

**Why this priority**: the hit targets on a phone are small (§Hit targets) and some players do not drag at all. The
game must be complete without a drag.

**Independent test**: the stored solution of every one of the 100 levels is played by keyboard commands alone and
ends solved.

**Acceptance scenarios**:

1. **Given** a selected movable source, **When** an arrow key is pressed, **Then** the move along that lattice axis is
   sent, whatever the camera shows, and the source's reading is announced.
2. **Given** VoiceOver on a source whose dial turns, **When** the user swipes up or down, **Then** a turn of +1 or −1
   is sent. The custom actions of a movable source name the directions its lattice has.
3. **Given** any state, **When** the undo, redo, restart or check key or custom action is used, **Then** that action
   is sent once at the current tick.
4. **Given** nothing selected, **When** a move or turn key is pressed, **Then** nothing is sent and "Select a source
   first" is announced.

---

### User Story 5 - Clear answers and a calm picture (Priority: P2)

When the rules refuse a step, the player sees a cue, hears why, and nothing changes. However fast the player acts,
the picture never flickers.

**Why this priority**: refusals must not look like broken controls, and rapid changes of bright nodes are a safety
matter: the flash limit is a hard rule of the look gate.

**Independent test**: one transcript per refusal reason leaves the fingerprint unchanged, and the fastest scripted
input keeps at least 10 frames between two drawn state changes.

**Acceptance scenarios**:

1. **Given** ww-021 with source 0 brought to (1, 2, 0), **When** the player drags it onto the rock at (0, 2, 0),
   **Then** no preview is shown, the rules refuse the released move with `blockedCell`, the bump cue is given, "That
   cell is taken" is announced and no step is spent.
2. **Given** no steps left, **When** a legal step is tried, **Then** the budget cue is given and the shared no-moves
   text is announced.
3. **Given** a finger that scrubs to and fro between two cells every frame, **When** 60 frames are drawn, **Then** at
   most 6 of them change the drawn state, and the last requested state is drawn once 10 frames have passed.
4. **Given** a solved play, **When** any source is dragged, a fixed one included, **Then** nothing is previewed or
   sent, no lock cue is given and the ended text is announced once per gesture.

---

### Edge Cases

- **A command during a carry.** A key, button or accessibility command ends the carry first: the pending step is
  discarded, and the rest of that touch sends, selects, clears and announces nothing. Then the command runs. This holds
  for every command, Reset view included, and also for a finger that rests on a source or a mark before a drag. A
  finger that moves the camera, or rests on a rock or on nothing, may go on to move the camera.
- **Second finger during a drag.** The pending step is discarded, nothing is sent, and the pinch takes over.
- **Touch cancelled by the system, or the app leaves the foreground.** The preview ends and nothing is sent.
- **A drag off the lattice.** The step off the edge is a real direction. It shows no preview and the rules refuse it
  as `blockedCell`. The interaction never picks another direction in its place.
- **A drag for something the source cannot do.** A source with one free control answers every drag with that control:
  a ball with a locked hand moves even when the finger starts on the hand. Only the 7 sources with two controls
  (ww-026, ww-027, ww-028, ww-031, ww-032, ww-035, ww-038) distinguish ball and ring.
- **Stacked sources.** In ww-081 source 2 stands on the cell above source 1, in ww-100 source 0 above source 2. The
  nearest hit in depth names one; the keyboard and VoiceOver reach both.
- **A source inside another's shells.** On the 390 × 844 view 80 of the 169 sources are seen through at least one
  shell at the start *(model)*. Shells are never pickable.
- **A mark under a source.** Marks lie at the bottom of their cell. Between a source and the mark in front of it the
  exact hit decides; the near-miss fallback prefers controls (FR-R03G1806-002).
- **The camera is turned round.** A drag follows what is drawn, so its lattice direction depends on the view. The keys
  do not: they name lattice axes.
- **A view along an axis.** When an axis points at the eye its step is drawn very short and cannot be dragged
  reliably. A direction whose drawn step is under 8 points is left out of the drag; the keys still offer it.
- **Preview of a preview.** Every preview is one step from the play's state, never from the previewed one.
- **A preview that solves the level.** It only shows bright nodes. Nothing is solved until the player checks.
- **Level or play changed under a gesture.** The play counts as changed when its level, state, steps or outcome differ
  from those at the touch-down, for example by a replay or a hint. A carry or a press then ends without an action or a
  selection; a camera drag goes on. Another level also clears the selection.
- **Next level.** The old picture stays until the new one may be drawn (FR-R03G1806-010). Until then the input keeps
  the old level and does not get the new play, so no touch is judged against a picture that is not drawn.
- **View resize during a gesture.** A carry ends without an action as above, because its measured steps no longer fit.
  The camera is framed for the new size once no finger is down, at the latest at the next touch-down. No action is lost
  or doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn. The camera, the preview and the announcements still work.
- **Part codes failed on a source.** That source is picked as a whole. If it has two controls, touch moves it and the
  turn stays with the keys and VoiceOver.
- **Stale tick.** The rules refuse it with `staleTick`. The interaction neither retries nor announces it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1806-001**: A pure, host-testable controller MUST turn pointer events and the scene snapshot of the
  touch-down into Wavefront Weaver actions, camera changes, a selection, a pending step, a preview and feedback, with
  no screen, clock or random source. It MUST use one gesture flow and one orbit for moves and turns: the shared carry
  flow (clarify Q1).
- **FR-R03G1806-002**: A touch-down MUST pick at most one part, the nearest surface hit in depth, on the snapshot and
  camera that are drawn at that moment, also while a newer state waits for its frame. The drawn steps and the ring of
  that touch are measured on the same snapshot; previews, actions, readings and texts use the play.
  - Sources are controls. Target rings and forbidden frames are readable. A node bead reads as the mark in its
    cell; a bead in an unmarked cell blocks, as a rock does. Shells and the bed MUST never be pickable.
  - With no surface hit, the shared fallback MUST pick the nearest source within the touch radius, and, when there is
    none, the nearest mark within it.
- **FR-R03G1806-003**: A drag from a movable source MUST preview and send at most one step along one lattice axis.
  - Both directions of every axis longer than one cell are candidates, lattice edge included. A direction whose
    drawn step is shorter than 8 points is not.
  - The chosen direction is the candidate with the smallest angle to the finger's displacement since touch-down.
    There is none while the displacement along it is under `moveFraction` of its drawn step or under the shared drag
    start of 10 points.
  - The preview MUST be `WavefrontWeaverField.applied` of the play's state. A step the rules would refuse shows the
    play's state and no node change.
  - On release with a direction, exactly one `.move(source: "s<k>", axis:, tick:)` MUST be sent, legal or not, so that
    the rules are the only judge.
- **FR-R03G1806-004**: A drag from a source's dial MUST preview and send at most one turn of ±1. Clockwise seen from
  above is +1.
  - It reads the shared ring twist about the source's vertical axis (radius 0.30) when the ring reaches at least the
    touch radius on screen and the finger goes down at least that far from its centre. Otherwise screen +x is +1.
    That is decided once, at touch-down, for the whole gesture. During a ring sweep a move that ends within the touch
    radius of the centre adds nothing.
  - At the authored view of a 390 × 844 screen every source reads screen x (§Hit targets).
  - On release with a pending ±1, exactly one `.turn(source: "s<k>", direction:, tick:)` MUST be sent.
- **FR-R03G1806-005**: A tap (a touch that lifts within 0.3 s and 10 points) MUST select and read, and MUST send
  nothing. A longer press without a drag does nothing. The reading MUST agree with `WavefrontWeaverField` at the play's
  state.
  - A source: number, cell, phase in twelfths, "anchored" or "movable", "locked" or "turns".
  - A target: number, cell, "bright node" or "dark", and each source's arrival.
  - A forbidden cell: number, cell, "burning" or "quiet", and each source's arrival.
  - Names are by number and cell, never by colour. Numbers and cells count from 0, as in the Core's texts. The parts of
    a reading are joined by ", ", arrivals in source order.
- **FR-R03G1806-006**: A drag from anything that is not a usable source MUST orbit the bounded camera at π/600 rad per
  point, a pinch MUST change the distance, and a double tap on empty space MUST restore the authored view.
  - The limits are those of `SphereFraming`: yaw 0.6 ± π, pitch −1.2 … 1.2 rad, distance 1.2 … 4 bounding radii. For a
    portrait view the far limit grows with the authored distance.
  - A blocked source does not orbit: it gives its cue once per gesture, or the ended text on an ended play.
  - Camera changes MUST never change the play state. The picture and the picking MUST use the same camera, the flat
    fallback included, whenever it is made.
- **FR-R03G1806-007**: The selection MUST be one source, one mark or nothing, and MUST be drawn with the shared
  highlight.
  - A selected source lights its three codes; during a drag of a two-control source, only the part in use. A selected
    mark lights the one mark of its cell.
  - With increased contrast requested by the caller, the highlight gain MUST be 1.0 instead of the default. The
    luminance cap of the shared rule stays.
  - No state may be carried by the highlight or by colour alone. With nothing selected, nothing pending and no camera
    set, the picture MUST equal the one of R03-G18-05 byte for byte.
  - Selection, pending step and camera are never persisted.
- **FR-R03G1806-008**: A keyboard table MUST offer every action:

  | Keys | Effect |
  |---|---|
  | Tab, ⇧Tab | next or previous source, wrapping; all sources, fixed ones included |
  | C, ⇧C | next or previous mark: targets, then forbidden cells |
  | →, ← | move the selected source +x, −x |
  | ↑, ↓ | move it +y, −y |
  | ], [ | move it +z (up), −z (down) |
  | . , | turn its dial +1, −1 (full stop, comma) |
  | Escape | clear the selection and any pending step |
  | ⌘Z, ⇧⌘Z, ⌘R, Space, 0 | undo, redo, restart, check, reset view (the shared map) |

  - With nothing selected of its kind, a forward key selects the first and the Shift form the last. A command that
    selects announces the reading, as a tap does. Escape announces nothing.
  - A layer key in a level with one layer sends nothing and announces "This lattice has one layer".
  - A move key on an anchored source, or a turn key on a locked dial, sends nothing and gives `lockSource` with the
    reason's text. On an ended play every move and turn key sends nothing and gives the ended text instead.
  - Every other move key on a movable source is sent, and the rules judge it.
  - Any command during a carry ends the carry first (§Edge Cases).
- **FR-R03G1806-009**: Accessibility MUST expose one element per source and per mark in view: at most 4 + 16 = 20 by the
  rules, 11 in the stored levels. The container carries the shared action "Reset view" once the camera has moved.
  - Label "Source k", "Target k" or "Forbidden cell k"; value: the reading.
  - A source whose dial turns is adjustable by ±1. A movable source has one named action per direction its lattice
    has: "Move right", "left", "back", "forward", "up", "down" for +x, −x, +y, −y, +z, −z.
  - Activate selects the object and announces its reading. An adjustment or a named move selects its source first and
    then answers as the key does.
  - Every element has the actions Undo, Redo, Restart and Check.
  - Frames come from the projection of the element's own vertices, grown to at least 44 × 44 points. An object outside
    the view has no element until the camera brings it back; the keys still reach it, and "Reset view" shows it again.
- **FR-R03G1806-010**: Two changes of the drawn play state MUST be at least 10 frames apart, whatever asks for them:
  a preview, a move, a turn, undo, redo, restart, a new level, a replay or a hint.
  - The play applies an action at once; only the drawing waits. A later request replaces a waiting one, and the last
    one is always drawn. A replay or a hint that must show every step asks whether the drawing is ready before it
    gives the next step.
  - The first request on a new drawing is drawn at once. Frame numbers come from the caller; a number that did not
    rise counts as no time passed.
  - No setting, Reduce Motion and Reduce Flashing included, may shorten the interval.
- **FR-R03G1806-011**: The adapter MUST pass the caller's beat, Reduce Motion and Reduce Flashing to the lit drawing,
  and MUST apply a changed setting to the next drawn frame. The cues of a refused step MUST be delivered as names, so
  that the presenter can draw their Reduce Motion form.
- **FR-R03G1806-012**: Every refused action MUST surface its cue and the text of the fixed table (§Replay, invalid
  actions, UI and limits), MUST leave the play unchanged and MUST never be retried. The same intent MUST cost the same
  whatever the input: one step per move or turn; nothing for selecting, reading, previewing, looking round, undo,
  redo, restart, check, a blocked drag or a cancelled one. Equal transcripts MUST give equal action lists,
  fingerprints and `WavefrontWeaverReplay` digests on every run and platform.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `moveFraction` | share of the drawn step a drag must cover | 0.25 … 1.0 (new, this game) | 0.5 |
| `stepTravel` | points of arc, or of screen x, per dial step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points of the near-miss fallback | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | emission added to the selected part | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.5 |
| `increasedContrast` | flag from the caller | true, false | false |

A value that is not finite or out of range is refused with reason code `r3-g18.input` through the shared settings
check, and the earlier settings stay.

Per event the controller takes: phase, pointer id, location in points, timestamp (the shared `PointerEvent`); the view
size; the play; the current snapshot; the caller's tick. Per frame the drawing side takes: frame number, beat, Reduce
Motion, Reduce Flashing.

Fixed, not settings: one step per gesture; the 10-frame interval; the camera rate and limits; the 8-point shortest
drawn step; the shared drag start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **Weave control**: the ball of source k (moves) or the dial of source k (turns).
- **Weave step**: one lattice axis for a ball, or ±1 for a dial. It maps to exactly one action.
- **Weave pick**: a control, a source without a free control, a mark, a blocker (rock or unmarked bead) or nothing.
- **Weave interaction state**: the shared flow, the touch-down snapshot, the selection and the pending step.
- **Weave interaction output**: actions, camera, selection, state to draw, cues and announcements.
- **Drawn-state pacer**: the state drawn last and the frame its interval counts from; the waiting state is what the
  caller wants on each frame.
- **Weave key commands**: the closed set of non-touch inputs, shared by keys and accessibility.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1806-001**: 16 of 16 touch transcripts give exactly the expected actions and final fingerprints on the host
  and on the iOS 27.2 simulator (iOS 26.5 at X-R03-G18). They are 4 controls × 4 gestures: one step; a drag of three
  steps' length, still one action; a drag that returns, no action; and a different step. The view is 390 × 844, authored
  camera.

  | Control | One step and long drag | Different step |
  |---|---|---|
  | ww-001, dial of source 0 | −1 | +1 |
  | ww-021, ball of source 0 | −x | −y |
  | ww-026, ball of source 0 | −y | turn +1, started on its ring |
  | ww-081, ball of source 1 | −y | +y |

  Six more transcripts give exactly their expected actions:
  - two sweeps of ±1 along the ring of ww-001 on the 1024 × 768 view, where the ring twist is read and not screen x;
  - one drag of ww-021 along −x after an orbit by π, which sends −x;
  - three interrupted drags of ww-021 along −x: a second finger and a system cancel send nothing; an undo, with one
    accepted move before the drag, sends the undo and nothing at release.

- **SC-R03G1806-002**: On ww-001, ww-061 and ww-081 at their starts, on the 390 × 844 view with the authored camera and
  the default touch radius, 100 % of 64 points each (an 8 × 8 lattice over the projected scene box) pick what an
  independent ray test with the same near-miss rule names. No shell and no bed is ever picked, and no point that names a
  mark, a rock or nothing leads to an action.
- **SC-R03G1806-003**: The stored solutions of all 100 levels, played with keyboard commands only, reach a solved play
  in exactly their 415 steps and 100 checks. The 8 different intents of SC-001 (one step and a different step per
  control) give identical action lists and costs by touch, keyboard and accessibility. In all 100 start states the
  elements are exactly the level's sources and marks, each value equals the reading, and no visible frame is under
  44 × 44 points on the 390 × 844 view.
- **SC-R03G1806-004**: 6 of 6 camera transcripts on ww-001 and ww-081 (an orbit past both pitch limits, a pinch past
  both distance limits, a double tap on empty space after an orbit) keep yaw, pitch and distance within their limits at
  every event. The double tap and the Reset view command return the authored view exactly, and no fingerprint changes.
- **SC-R03G1806-005**: 13 of 13 refusals surface the table's cue and text and leave the fingerprint unchanged:

  | Case | Level and way |
  |---|---|
  | `levelEnded`, solved and impossible | ww-001 after its solution and check; `r03-g18-cx-parity`, rebuilt, after a check |
  | `staleTick`, `unknownSource`, `badDirection` | ww-001, forged actions |
  | `anchoredSource`; `lockedPhase` | ww-001, a forged move; ww-021, a forged turn |
  | `blockedCell`, rock and edge | ww-021: −x from (1, 2, 0); +x from the start |
  | `budgetExhausted` | ww-001, a sixth turn |
  | `nothingToUndo`, `nothingToRedo` | ww-001 at its start |
  | blocked drag, no action | ww-062, source 0 |

- **SC-R03G1806-006**: With a request for a new state on every one of 600 frames, any two drawn changes are at least
  10 frames apart, so at most 6 fall in any 60 frames; the last requested state is drawn at most 10 frames after the
  last request. This holds for a scrub, an undo and redo burst, a replay and a hint sequence, with Reduce Motion and
  Reduce Flashing on and off. A changed camera, beat, Reduce Motion or Reduce Flashing reaches the drawing on the next
  frame, also while a state waits. The rendered scrub between the start of ww-058 and its step +x shows at most 3
  flashes in any 60 frames by the shared `FlashCounter`.
- **SC-R03G1806-007**: At the default gain, and at 1.0 for increased contrast, the highlight:
  - raises the mean encoded luminance of each role it lights by at least 0.05, taken over the surfaces that face the
    viewer; the mean at 1.0 is not below the mean at 0.5 (for the two ring roles by at most 0.00001, because they reach
    the cap 0.40 at both gains; corrected at implement, 2026-12-27). Single samples of a woven ring that are already
    near white may rise less;
  - keeps the hue within 15° of the role's hue for roles with an encoded saturation of at least 0.10; the grey roles
    (hands, quiet frame, rings, blocks of sources 1 … 3) have no hue to compare and stay at a saturation of 0.10 or
    less;
  - matches its CPU twin within 2/255 and changes no pixel outside the selected part before the glow.
  With nothing selected and no camera set the five lit stills of R03-G18-05 stay byte-identical.
- **SC-R03G1806-008**: A selection, a pending move or turn, and a selected mark on each of ww-001, ww-061 and ww-081
  are captured from the GL renderer on iOS 27.2 and stored as 9 PNG files with their SHA-256 under
  `docs/apps/wavefront-weaver/stills-input/ios27/`. Selected are source 0, source 0 and source 1; pending are the turn
  −1, the move +y and the move −y of that source; the mark is target 0 on each. The iOS 26.5 captures, within 2/255, are
  made at X-R03-G18.

## Hit targets

The rule is at least 44 × 44 points or a written fallback. Drawn sizes at the authored view, 100 start states,
169 sources *(model; smallest, median, largest, in points)*:

| Measure | 390 × 844 | 1024 × 768 |
|---|---|---|
| Ball or cube, smaller side | 15.4, 20.6, 30.5 | 24.3, 36.5, 60.2 |
| Whole source (body, ring, hand), smaller side | 18.0, 27.3, 40.3 | 30.0, 48.2, 81.4 |
| Dial ring, reach from its centre | 10.4, 13.7, 18.6 | 16.4, 25.2, 39.4 |
| Dial rings that reach less than 22 points | 169 of 169 | 51 of 169 |
| Drawn length of one step, all candidate directions, smallest | 23.0 | 30.4 |
| Smallest angle between two candidate directions | 28.3° | 18.4° |
| Pairs of sources with centres under 44 points apart | 15 of 89 | 3 of 89 |

No source is drawn 44 points high and wide on a phone at the authored view. The written fallback, in order:

1. **Near-miss picking.** A touch within 22 points of a source, where it meets no other surface, takes that source: a
   circle of 44 points across. If only sources take part in the fallback, a source wins at least 64.0 % of its own
   44-point circle on the phone view (worst case ww-091, source 0) and 97.2 % in the median. If marks and rocks took
   part too, the worst case would be 41.5 % (ww-092, source 1) and three sources would fall under half *(model)*.
2. **One control per source where possible.** For 162 of 169 sources the whole drawn source stands for its only
   control, or for its lock cue. On the 7 two-control sources the ball wins 18 … 49 % and the ring 42 … 72 % of the
   circle *(model, with marks and rocks in the fallback)*.
3. **Zoom.** At the nearest allowed distance every dial ring reaches at least 27.8 points *(model)*.
4. **No drag at all.** Keys, VoiceOver and Switch Control reach every control. The presenter of R03-G18-10 adds
   on-screen step buttons of at least 44 × 44 points for the selected source, on the commands of this gate.

The 8-point limit and the angles above hold for upright phones and tablets. A phone on its side (844 × 390) draws
steps as short as 15.4 points *(model)*; it is judged with the presenter and is no fixture here.

## Non-functional guardrails

- **Determinism.** No clock, random source or device state is read. Time comes only from event timestamps, frame
  numbers and ticks. Shaders only show what the CPU decided.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 programs, with no extension. The
  look gate allows 32 uniform vectors per program. Its source and marks programs hold 12 and 25; with the three
  highlight scalars they are predicted at 15 and 28, asserted by the simulator tests. The marks part has no code: its
  program passes the cell index it already computes as the element code.
- **Memory.** One snapshot reference, one flow, one orbit, one drawn state: under 1 MB by arithmetic. A preview
  rebuilds at most the stepped source's part, its shells and the nodes (the existing scene cache).
- **Performance.** At most one pick per touch-down, at most 7 projections when a carry starts and none on a later move.
  At most one `applied`, one `judge` and one cached snapshot per change of the pending step. At most 26 pickables by the
  rules (4 sources × 2 parts, 16 marks, the rocks as one, the beads as one) and 16 in the stored levels, far under the
  picker's limit of 4,096. Latency is measured only on devices, after ImplementationLock-100.
- **Undo depth.** Every accepted move, turn and restart adds one undo entry. Between two restarts the depth is at most
  the budget: 11 in the stored levels, 60 by the rules. A restart is itself undoable and gives the steps back, so the
  list has no bound across many restarts. This gate adds no second history and no limit; it notes the fact.
- **Originality and licensing.** Code and shader change are written for this app. No third-party gesture library,
  image, model or texture.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent. Announcements
  are fixed English strings, localized later with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** Only R03-G18-01 actions are emitted. A game is replayed from its action list, never from pointer events.
  Pointer transcripts are test fixtures that prove the mapping.
- **Refusal table.** Shared texts of `SceneAnnouncements` are used wherever one fits.

  | Reason | Cue | Announcement |
  |---|---|---|
  | `levelEnded` | none | the shared ended text; for an impossible play "No arrangement draws this contour" |
  | `staleTick` | none | nothing |
  | `unknownSource`, `badDirection` | `shakeSource` | the shared "That move is not possible" |
  | `anchoredSource` | `lockSource` | "Source k is anchored" |
  | `lockedPhase` | `lockSource` | "The dial of source k is locked" |
  | `blockedCell` | `bumpCell` | "That cell is taken", or "The lattice ends there" at the edge |
  | `budgetExhausted` | `flashBudget` | the shared no-moves text |
  | `nothingToUndo`, `nothingToRedo` | none | the shared texts |

  A blocked drag on a source with no free control gives `lockSource` and "Source k is anchored and its dial is locked"
  without sending an action. The rules test the budget last, so a blocked cell is reported as blocked even with no
  steps left.
- **After an accepted action.** Move or turn: the source's reading, then "n of m targets bright" and, if any, "f
  forbidden cells burning". Undo, redo, restart: the selection's reading. Check: the shared text "Solved — this level is
  finished" (the rules refuse undo and restart then), or "Not
  solved yet" with the first dark target or, if none is dark, the first burning cell, by number and cell; for an
  impossible level "No arrangement draws this contour".
- **UI.** The pending step is drawn as the lattice after that step, shells and nodes included. The step counter, the
  44-point Undo, Redo, Restart and Check buttons, the step buttons and the drawing of the cues belong to the presenter
  of R03-G18-10; this gate delivers their commands, values and names.
- **Limits.** 2 pointers. One action per gesture, key press or adjustment. The rules bound the rest: sides 1 … 4, at
  most 64 cells, 4 sources, 16 rocks, 8 targets, 8 forbidden cells and a budget of 60.

## Counterexamples (real cases the interaction must catch)

1. **A shell in front of the source.** Picking the nearest surface over all drawn parts returns a wave shell at the
   centre of 80 of the 169 sources at the authored phone view, and 87 at 1024 × 768 *(model)*. The player would tap a
   source and turn the camera. Shells must be left out of picking, although they are drawn (SC-002).
2. **One action per cell passed.** In ww-021 source 0 starts at (3, 2, 0) with a rock at (0, 2, 0) and a budget of 7.
   If every cell passed by a long −x drag sent its own move, one sweep would spend two steps and then hit the rock.
   One gesture must give one step (SC-001, long drag).
3. **The nearest neighbour is not the direction of the drag.** Choosing the neighbour cell whose drawn centre is
   nearest to the finger misreads 178 of 10,968 straight drags of 1, 1.5, 2 and 3 steps on the phone view, and 376 at
   1024 × 768 *(model, every state of the stored solutions)*, because drawn axes meet at angles down to 18.4°. The
   angle rule of FR-003 reads every one of them right, since each lies exactly on its own axis; the host test repeats
   this over all levels.

A fourth case, for the pacer: the start of ww-058 burns a forbidden cell and one step +x puts it out, so a finger
scrubbing between these two states every frame would switch a bright node up to 60 times a second (SC-006).

## Impossible states

- An action from a drag that shows no pending step at release, or that a command interrupted.
- A pick made with another camera or another snapshot than the drawn ones.
- Two actions from one gesture, key press or adjustment.
- A step of more than one cell or one twelfth.
- A preview that no single legal step from the play's state reaches.
- A move for an anchored source or a turn for a locked dial sent by a drag.
- A picked shell or a picked bed.
- A reading that sends an action or disagrees with the rules' judgement.
- A camera change that alters the fingerprint.
- Two drawn state changes less than 10 frames apart, or a final state that is never drawn.
- An accessibility element for something the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the picker, the gesture arbiter, the carry flow, the ring twist, the highlight or
  the input view;
- adds a second action set, a second transition rule beside `WavefrontWeaverField.applied` or a second undo list;
- computes arrivals, nodes or judgements itself for readings or previews;
- keeps a game copy of a piece another game already holds instead of lifting it;
- repeats the scene of R03-G18-04 or the look of R03-G18-05.

## Lift candidates

| Piece | Callers | Proposal |
|---|---|---|
| Drawn-state pacer (10 frames, latest wins) | Wavefront Weaver; Photon Orchard (R03-G17-06); Pendulum Timeglass (R03-G19-06), then the -06 gates of R03-G20 … G23 | lift, built here (clarify Q4) |
| Carry session: the state kept round `CarryGesture` (pointers, touch-down snapshot, reframe, cancel) | Color Alchemy Spires (has it as game code); Wavefront Weaver | lift; Spires adopts it with its pins unchanged |
| Direction chooser: lattice axis from a drag | Wavefront Weaver only | keep in the game until a second caller exists |

## Traceability

| Requirement | Story | Criterion |
|---|---|---|
| FR-R03G1806-001 | all | SC-001, SC-003 |
| FR-R03G1806-002 | US3 | SC-002 |
| FR-R03G1806-003, 004 | US1, US2 | SC-001 |
| FR-R03G1806-005 | US3 | SC-002 (no action), SC-003 (readings) |
| FR-R03G1806-006 | US3 | SC-004 |
| FR-R03G1806-007 | US3 | SC-007, SC-008 |
| FR-R03G1806-008, 009 | US4 | SC-003 |
| FR-R03G1806-010, 011 | US5 | SC-006 |
| FR-R03G1806-012 | US5 | SC-001, SC-003, SC-005 |

## Exit gates

- Host tests: every lifted piece; controller, keyboard and accessibility transcripts; the 100 stored solutions by
  keyboard; readings; picking fixtures; settings and refusals; the pacer; the highlight twin; unchanged digests of any
  game that adopts a lift.
- Simulator tests on iOS 27.2, one pass: the adapter (touches, keys, elements, beat and both Reduce settings), the
  transcripts, highlight parity, uniform-vector counts, the rendered flash count and the nine stills. The parity and
  safety suites of R03-G18-05 and the input tests of Color Alchemy Spires run in the same pass, because their code is
  edited here. (Corrected at tasks, 2026-12-27.) The classes of Wavefront Weaver run on iOS 26.5 at X-R03-G18.
- ci-local, the API baseline and the reference regression in two chunks when VisualCore changes, docs and script
  tests; converge until nothing is appended.
- Evidence types: exit status of each run-check; replay proof of each fixture's action list by the Core; GL stills
  with SHA-256; the commit; the result bundle and its log; signed device samples only after ImplementationLock-100. A
  ticked box is never evidence.

## Proposed files

The list as proposed; plan §Files is the final cut, and it is built. Paths are under `Packages/ExperiencesRound03/WavefrontWeaver/` unless
they start with `Packages/` or `docs/`.

- `Packages/VisualCore/Sources/VisualCoreParameters/DrawnStatePacer.swift` and its tests (lift 1). It stands beside
  `TickBlend`, because the `TickPacer` of R03-G19-06 is built on it and `VisualCoreParameters` does not see
  `VisualCoreScenes`.
- `Packages/VisualCore/Sources/VisualCoreScenes/CarrySession.swift` and its tests (lift 2, if the copy check agrees).
- `Scene/WavefrontWeaverPicking.swift`: pickables from a snapshot, controls, marks, blockers.
- `Scene/WavefrontWeaverInteraction.swift`: the controller, the direction chooser, selection and pending step.
- `Scene/WavefrontWeaverInputMap.swift`: keys, accessibility commands, readings, refusal texts, settings.
- `SceneTests/WavefrontWeaverInteractionTests.swift`, `SceneTests/WavefrontWeaverReachTests.swift`,
  `SceneTests/WavefrontWeaverHighlightTwinTests.swift` and `SceneTests/Fixtures/interaction-transcripts.json`.
- `Experience/WavefrontWeaverInputView.swift`: the thin adapter over the shared input view.
- `Experience/WavefrontWeaverFrameDriver.swift`: the paced hand-over of each frame.
- `ExperienceTests/WavefrontWeaverInputTests.swift` and `ExperienceTests/WavefrontWeaverHighlightParityTests.swift`.
- `docs/apps/wavefront-weaver/stills-input/ios27/`: nine PNG files and `SHA256SUMS`.
- Edits: the shading twin, `Experience/WavefrontWeaverShaders.swift` and `Experience/WavefrontWeaverLitDrawing.swift`
  (highlight, and the camera handed to the fallback); `Experience/WavefrontWeaverGeometryDrawing.swift` (the camera);
  `Packages/ExperiencesRound03/Package.swift` (VisualCoreUI for the experience target, fixtures);
  Color Alchemy Spires where lift 2 replaces its copy; the `docs/api` baseline and `Packages/VisualCore/README.md` when
  VisualCore changes.

## Assumptions

- The presenter, frame loop, HUD, sounds and registration arrive at R03-G18-10. This feature supplies what they use.
- The caller supplies a tick that rises by at least 1 per applied action, a frame number that rises by 1 per drawn
  frame at 60 frames per second, and the system's contrast and motion settings.
- "10 frames" means drawn frames at 60 per second. A display that draws faster must scale its frame numbers; that
  belongs to the presenter.
- After the end the rules refuse every action, also the undo and restart that the shared ended text names. What the
  player gets then belongs to the presenter of R03-G18-10 (plan ruling O3).
- Moving, looking and reading are possible before every level is explained; onboarding and hints are R03-G18-07.
- The stored levels contain no impossible one *(model)*. Impossible plays use the test level `r03-g18-cx-parity` of
  R03-G18-01, rebuilt in the scene tests.
- No shared increased-contrast setting was found in either package on 2026-12-27, so it is a plain flag here.
