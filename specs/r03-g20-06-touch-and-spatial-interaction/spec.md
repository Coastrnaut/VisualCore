# Feature Specification: R03-G20-06 — Time-Lock Labyrinth: Touch and spatial interaction

**Feature Branch**: `r03-g20-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Draft, clarified (2026-12-27; O1 … O5 decided); corrected at plan, 2026-12-27 (plan.md, §Differences from
the spec and §Rulings of the lead) and at checklist, 2026-12-27 (findings F1 … F22 of checklists/interaction.md)

**Ledger gate**: R03-G20-06 (migration ledger, game feature of experience R03-G20) · FR-R03G2006-###,
SC-R03G2006-###, T-R03G2006-###

**Input**: the archived R03-G20-06 `/speckit-specify` prompt (round3.md line 21789) with the canonical overrides of the
invocation.
- Product intent: "Synchronize repeating gates with a moving light traveler."
- Hero art: clockwork doors pulse in offset temporal loops; deterministic timeline buffers, ghost trails and reversible
  deformation shaders.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Math basis: state[k+1] = F(state[k], actions[k]). In this game (R03-G20-01) a schedule says in which slots of a loop
  each gate is open; the step from tick t to t + 1 uses slot t mod L, so the whole run follows from the schedule.
- Solver basis: bounded time-expanded search with cycle memoization (R03-G20-02).

**Source provenance**: the archived specify prompt of R03-G20-06 (`python3 scripts/planning_index.py prompt --feature
R03-G20-06 --stage specify`); the R03-G20 design in `docs/archive/planning/rounds/round3.md` §20 (line 21338);
`docs/catalog/experience-catalog.json` (R03-G20, family "Temporal puzzles", premium); the committed Time-Lock Labyrinth
targets of R03-G20-01 … 05 (all recorded pass); the hand-over at the end of the R03-G20-05 tasks; the sibling touch
specifications R03-G17-06, R03-G18-06 and R03-G19-06 with their clarify answers and plan amendments; the shared code of
VisualCore and VisualCoreRendering, read on 2026-12-27 between HEAD `b3aacb771` and `f5620cd7c`.

**Three kinds of figures**, marked where they appear:
- **[M]**: computed on 2026-12-27 by the Python models in `.autonomy/private/lead-scripts/g2006/`. They read only the
  stored curriculum and write rules, layout, camera and picture out again; they do not run the Swift code.
  Self-checks: all 100 stored witnesses reach their targets and escape, and the model's picture of the five lit stills
  differs from the recorded PNGs by 0.004 per channel at most. The first model drew row 0 at the far edge, the game
  draws it at the near one: every figure of a place, a size or a picture was computed again (corrected at analyze,
  2026-12-27). They predict; the tests measure.
- **[L]**: read from the run-check log `R03-G20-05.sim-27-safety-x`.
- **To be measured**: everything else about the unbuilt feature. All behaviour below is a proposal until its test ran.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `TimeLockLabyrinthScene` and `TimeLockLabyrinthExperience` targets of
    `Packages/ExperiencesRound03`. It changes no shared package (corrected at plan, 2026-12-27).
  - It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no presenter, registration or
    `project.yml` link. Time-Lock Labyrinth becomes a registered candidate at R03-G20-10 and is integrated at X-R03-G20.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it. The
    source prompt's own price, "no IAP" and per-round device campaign are superseded. No advertising of any kind, no
    network, no accounts, no tracking.
- **No new input stack.** The feature is a thin layer over shared pieces.
  - Built today: the bounded orbit, `CameraGestureMap.standard`, `SphereFramer`, `ScreenProjection`; `ScenePicker` with
    exact hits and its 22-point fallback, `ScenePickCache`, `PickShape.codedMesh` and `codedBox`; the twist-control flow
    (`TwistControlGesture`, `TwistTarget`, `TwistControlSession`, `TwistTouchHandling`), whose `.control(time, twist:
    nil, limit: H)` is a stepped drag; `SceneInputRanges`, `SelectionHighlight`, `SceneSelectionCycle`, `SceneKeyInput`,
    `SceneHistoryCommandMap`, `SceneAnnouncements`, `SceneInputTestKit`; `HighlightUniforms` with
    `GLSL/vc/highlight.glsl`, `CodedPartCache`, `SceneInteractionView`, `PuzzlePanelRow` and `PuzzlePanelButton`.
  - Built by the three touch gates before this one: `TwistInputSettings`, `Pickable.coded` and
    `TwistControlSession.endForCommand()` (R03-G17-06); `DrawnStatePacer` and `SceneAnnouncements.finished`
    (R03-G18-06); `TickPacer`, `TickScrub`, `PuzzleSlotStrip`, `TickScrubSession` and `PuzzleTimeStrip` (R03-G19-06).
    This gate uses them and writes no copy (corrected at plan, 2026-12-27).
  - Not used: `RingTwist` and `SteppedCommit` (nothing is turned), the carry pieces (nothing is carried).
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, only after
  ImplementationLock-100 (`guard-device`); D3 is never updated from iPadOS 26.5. All system accessibility audits wait
  for that campaign. No simulator figure is a device measurement. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - **R03-G20-04** (pass 2026-12-26, record commit `ca0526fcd`): `TimeLockLabyrinthSceneCompiler` and
    `LabyrinthSceneCache`.
    - Layout: the grid lies in x and z; **time is height**. The echoes of tick t float at y = 1.60 + 0.25 t above their
      cells, so later is higher. The traveler is a sphere of radius 0.24 at y 0.40; a sentinel is a cube of 0.40 with a
      tag. A gate is a door frame (posts, lintel) with a pane; its dial lies flat above it at y 1.02 with inner radius
      0.22 and outer radius 0.40, slot 0 to −z, clockwise from above; an open slot is 0.18 tall, a closed one 0.06. The
      hub is a sphere on a free gate and a cube on a locked one. A path echo is a sphere where the traveler moved and a
      cube where it waited. The cursor rail floats at the front edge at the height of the shown tick.
    - `LabyrinthPartCodes` (scale 16) names slots and hub of a dial and the tick of an echo (`echoTick(y:)`).
      `camera(_:)` is the shared authored camera; the tick shown first is `focusTick` (arrival, contact or horizon).
  - **R03-G20-05** (pass 2026-12-27, record commit `ed5d548e5`): `TimeLockLabyrinthLitDrawing` on the shared keyed lit
    drawing.
    - `update(patterns:tick:)` cuts; `setTransition(from:to:frame:length:)` draws one frame of a step between adjacent
      ticks; the level's own step length is 16 … 20 frames (`transitionLength(variety:)`): 2, 28, 28, 27 and 15 levels
      [M].
    - `LabyrinthPresent` and `LabyrinthStateUniforms` are pure and give the drawn places during a step: traveler,
      sentinels, cursor, pointers and pane closure.
    - It has no settable camera and no highlight; this feature adds both. Five lit stills (tl-001, 021, 041, 061, 081)
      are stored with `docs/apps/time-lock-labyrinth/stills-lit/ios27/SHA256SUMS`.
- **Rules reused unchanged (R03-G20-01).**
  - Actions: `TimeLockLabyrinthPlay.apply(_:)` with `toggle(gate: "g<k>", slot:, tick:)`, `undo`, `redo`, `restart` and
    `commit`. A toggle costs one edit; everything else is free. Undo gives the edit back. A restart can be undone.
  - Refusals in this order: levelEnded, staleTick, unknownGate, badSlot, lockedGate, budgetExhausted, or nothingToUndo /
    nothingToRedo. Cues: `shakeGate`, `lockGate`, `flashBudget` or `none`.
  - `TimeLockLabyrinthRun.applied` is the one transition rule; `judge`, `readout` and `describe` are the one source of
    readings. A commit that does not escape gives `failedCommit` with caught or stranded; solved and impossible end
    play.
- **Handed-over rules this gate must keep** (R03-G20-05 tasks.md; R03-G19-06 contracts/shared.md):
  - at least 6 resting frames before a step in the opposite direction, and at least 10 frames between two cuts, whatever
    causes them; the frame index counts at most 60 a second. This game keeps 16 and 16, inside those rules
    (corrected at plan, 2026-12-27);
  - picking follows the moving traveler, sentinels, cursor and doors as drawn at the touch-down;
  - `TickPacer`, `TickScrub` and `PuzzleSlotStrip` are adopted; the game's own flashes are counted, start schedules too.

## Product meaning

A traveler of light follows a fixed path across a small dark board. Doors stand on the path, and every door follows its
own repeating loop: a dial above it shows in which beats it is open. Patrols slide to and fro. Above the board the
future floats in layers, one per tick: where the traveler will be, where it will have to wait, where the patrols pass.

This feature makes the clockwork physical:
- **Climb through time.** Put a finger on the floating echoes and slide. Up is later, down is earlier. Traveler, patrols
  and doors move to the tick under the cursor, and back over the same path.
- **Open or close a beat.** Tap a door or its dial. Its loop appears as a strip of large buttons, one per slot. A tap on
  a slot opens the door in that beat, or closes it, and the future above the board changes at once. That costs one edit.
- **Check.** When the traveler will reach the exit and stay there long enough without meeting a patrol, press Check.

A tap in the picture only reads. Nothing that only looks (a tap, a scrub, a camera move) costs anything or can spoil a
plan. The same is possible without touch: a hardware keyboard and VoiceOver reach every door, slot and tick, and undo,
redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G20-01, so the same action list
gives the same play state whatever the input method.

## What the model says about sizes [M]

Authored camera, target schedules, all 100 levels: 225 gates with 760 slots. The last row is the closest legal zoom
(figures corrected at analyze, 2026-12-27).

| Target | 390 × 844: min / median / max | 844 × 390 | 1,024 × 768 |
|---|---|---|---|
| dial, width | 17.1 / 24.9 / 43.6 pt | 13.8 / 21.7 / 42.1 | 27.1 / 42.8 / 82.9 |
| dial, height (foreshortened) | 10.2 / 15.2 / 25.7 pt | 8.6 / 14.5 / 29.8 | 17.0 / 28.5 / 58.6 |
| slot sector, width | 5.4 / 10.1 / 36.6 pt | 4.3 / 9.2 / 36.4 | 8.4 / 18.2 / 71.6 |
| slot sector, height | 1.8 / 4.4 / 12.6 pt | 1.6 / 4.7 / 15.6 | 3.1 / 9.2 / 30.6 |
| gate (door and dial), height | 27.6 / 40.7 / 70.6 pt | 22.3 / 35.8 / 70.7 | 43.9 / 70.6 / 139.2 |
| distance to the nearest other gate | 13.5 / 32.3 / 163.8 pt | 11.8 / 29.1 / 156.4 | 23.1 / 57.4 / 308.1 |
| traveler, diameter | 10.7 / 14.9 / 23.7 pt | 8.7 / 12.6 / 21.1 | 17.2 / 24.7 / 41.5 |
| path echo, diameter | 4.7 / 7.3 / 11.5 pt | 4.1 / 7.4 / 12.3 | 8.0 / 14.5 / 24.2 |
| distance of neighbouring ticks (straight up) | 5.5 / 8.2 / 12.5 pt | 5.0 / 7.5 / 11.6 | 9.9 / 14.8 / 22.8 |
| dial, width at yaw 0, pitch 1.2, distance 1.2 r | 48.3 / 76.1 / 149.4 pt | 22.3 / 35.2 / 69.0 | 44.0 / 69.3 / 136.0 |

- **No slot sector reaches 44 × 44 points in any of the three authored views** (0 of 760), and no whole gate does on the
  phone (0 of 225). So the picture cannot carry the edit; the slot strip (FR-R03G2006-004) does. The longest loop of the
  curriculum has 5 slots, 220 points; the rules' limit of 8 needs 352, one row on a 390-point window.
- Of the 205 gates that have a neighbour, 127 have it within 44 points on the phone and 58 within 22.
- At the target's focus tick every gate shows at least 164 square points and the traveler is never hidden. Echoes and
  cursor rail, with their 22-point surroundings, cover 5 … 13 % of the phone's picture (median 7 %); 84 … 92 % is
  neither a gate, a body nor time and orbits the camera.
- Edits: 1 … 9 in the stored witnesses, 362 in total; the longest is tl-100 with 9. Budgets are 5 … 11, at least 2 above
  the witness. Undo must go back over all edits and over restarts.
- 50 levels have one locked gate each. Horizons are 4 … 30, loops 2 … 5, gates 1 … 4, sentinels 1 … 3.

## Clarifications

### Session 2026-12-27

The lead decided these five under the owner's standing delegation. [M] marks a figure of the planning model.

- Q: In which direction does a time scrub run? → A: screen up is later, 24 points per tick (O1).
  - The echoes are stacked straight up, and the camera can never turn that stack over: its pitch stays within ± 1.2, so
    later is above in every allowed view [M]. In Pendulum Timeglass time runs to the right, so +x fitted there.
  - The longest scrub (tl-098's horizon 30) is 720 points, the median 264; 13 levels need more than 600 points, so a
    second stroke [M]. A scrub is relative, and the tick buttons and Shift-arrows jump.
  - The shared flow counts screen +x only. The controller hands it the touches of a scrub turned by a quarter turn,
    after the pick, so no shared code changes; orbit touches are not turned. The plan confirms this with a test.
  - Rejected: +x as in the sibling. One habit for both games, but across the drawn time.
  - Rejected: 12 points per tick. At most 360 points, but half the finger precision.
- Q: How long does the picture rest, and is a rest before opposite steps enough? → A: `turnRest` 16 and `cutGap` 16, no
  rest between steps the same way (corrected at plan, 2026-12-27), and each level at its own step length, never shorter:
  the input settings and the pacer of this game refuse a shorter one. The simulator count of SC-R03G2006-006 confirms
  it; if a series there shows more than 3 flashes the rests or the step length grow, never the bound (O2).
  - The first answer was a rest of 6 and a gap of 10. They fail already on a stored schedule: tl-071 at its start
    shows 4 flashes to and fro between ticks 9 and 10 and on a walk that turns, and on the walk still with a rest of
    12. With 16 and 16 no searched series is above 7 changes, 3 flashes [M] (corrected at plan and at analyze,
    2026-12-27).
  - To and fro over one step at the levels' own lengths, without a rest 49 target and 57 start steps reach 4 flashes;
    with 6 resting frames it is one start step (tl-071), with 16 none [M] (corrected at analyze, 2026-12-27). [L] shows
    two target steps: 4 without a rest, 3 with 6.
  - **The to-and-fro count is not enough.** A walk that goes on in one direction and then turns has no rest inside its
    straight part. At 16 frames per step, with every handed-over rest kept, three **start** schedules (tl-027, 035,
    071) reach 4 flashes with 6 resting frames; tl-071 still does with 16 [M] (corrected at analyze, 2026-12-27). So
    the step length is part of the safety rule here, not only of the look: `TickPacer` allows 16, this game must not.
  - At the levels' own step lengths (tl-071: 20) and a rest of 16 no walk of five steps is above 3 flashes, over all
    starts and targets [M]; five steps of at least 16 frames outlast every 60-frame window. The margin is one
    brightness change on tl-071 (7 changes, 8 make 4 flashes), also after an edit there, and two on the other levels
    searched. Longer rests do not widen it, 20 and 20 give 7 there too; a step 4 frames longer gives 6 [M] (corrected
    at analyze, 2026-12-27).
  - Rejected: `turnRest` 12 with `cutGap` 10, which fails on tl-071; and 14 with 14, which passes but shows 7 changes on
    two levels instead of one [M]. A turn now waits 0.27 s. If the simulator shows a fourth flash after a turn of
    several steps, the step grows first; after a cut, both rests become 20 (corrected at analyze, 2026-12-27).
  - Rejected: a rest also between steps the same way. A scrub then stutters, and the shared pacer needs a new parameter
    (corrected at plan, 2026-12-27).
- Q: What does a tap on an echo select? → A: only its tick; the selected gate and its strip stay (O3).
  - An echo belongs to the traveler or a sentinel, not to one gate, unlike the sibling's echoes. So the player can keep
    a gate open and look at the ticks where it matters.
  - Rejected: also select the gate the traveler enters or waits for at that tick. It would replace the player's
    selection on every reading, and at most ticks there is no such gate.
- Q: Does this gate add a "play the run" control? → A: no. Scrub, tick buttons and keys show the run here; a played run
  belongs to the screen gates R03-G20-07 … 10, on the same pacer. After a failed Check the contact tick is shown (O4).
  - Rejected: a Play button here. It would need a frame loop that this gate does not own. A run is 68 … 570 frames long
    at the levels' own step lengths [M].
- Q: Do traveler and sentinels get accessibility elements of their own? → A: no. The Time element reads all bodies of
  the shown tick; elements are the gates and Time, at most 5 in the curriculum and 7 by the rules (O5).
  - Rejected: one element per body. Up to 4 more, which move and overlap the gates' elements and offer no action.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Open or close a slot (Priority: P1)

The player taps a door, sees its loop as a row of large buttons, and taps a slot. The door is now open in that slot (or
closed), and the path of the traveler, the dial and the verdict show the new future at once.

**Why this priority**: the toggle is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of a scene tap and a strip press on a compiled level gives a known action list
and final fingerprint.

**Acceptance Scenarios**:

1. **Given** tl-001 at its start (one gate, loop 3, open in every slot), **When** gate 0 is tapped and slot 2 is pressed
   on the strip, **Then** exactly one `.toggle(gate: "g0", slot: 2, tick:)` is sent, one edit is spent, and the shown
   schedule is `TimeLockLabyrinthRun.applied` of the old one.
2. **Given** that state, **When** slot 2 is pressed again, **Then** a second toggle is sent, the slot is open again and
   two edits are spent; **When** Undo is used instead, **Then** the slot is open and the edit is given back.
3. **Given** tl-001 at its start, **When** slot 0 is pressed, **Then** the edit is spent, dial and strip change, the
   traveler's run stays the same, and the announcement says so ("the run is unchanged").
4. **Given** any picture and any selection, **When** a door, dial, echo, traveler, sentinel or the board is tapped,
   **Then** no action is sent.
5. **Given** the shown tick t before a toggle, **When** the toggle is accepted, **Then** the shown tick stays t.

---

### User Story 2 - Climb through time (Priority: P1)

The player slides a finger up the floating echoes. The cursor follows tick by tick, the traveler and the patrols move
forward and back, the doors open and close, and the readout names the tick, the slot and where every body is.

**Why this priority**: the puzzle is about future moments; the player must be able to look at them, and rewinding must
not be ambiguous.

**Independent test**: host transcripts of drags give the expected shown ticks, no action and an unchanged fingerprint.

**Acceptance Scenarios**:

1. **Given** tl-001 (horizon 6) with tick 2 shown, **When** the finger goes down on an echo and moves 48 points up,
   **Then** the wanted tick is 4; back to the start, it is 2; no action is sent.
2. **Given** that drag, **When** it goes on past the end, **Then** the wanted tick stays 6; downward it stops at 0.
3. **Given** a scrub in progress, **When** a second finger lands or the system cancels the touch, **Then** the wanted
   tick returns to the one before the scrub.
   - **When** a key, a strip button or an accessibility command arrives instead, **Then** the scrub is discarded in the
     same way, the command runs from the tick before the scrub, and moving or lifting the finger afterwards changes no
     tick, no selection and no play.
4. **Given** a solved or impossible level, **When** the echoes are scrubbed, **Then** the scrub works as before, so the
   player can look at the result.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap reads the part nearest the viewer under the finger: a door, a dial, an echo, the traveler or a sentinel. A drag
that starts anywhere but on the echoes or the cursor rail orbits the camera within limits; a pinch zooms within limits;
a double tap on empty space or "Reset view" returns to the authored view.

**Why this priority**: doors, bodies and echoes overlap in the picture; reading the right one is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** tl-076 at its start with tick 1 shown, in the authored view on a 390 × 844 window, where the dial of gate 0
   stands in front of the centre of sentinel 0 at (204, 505) [M] (corrected at analyze, 2026-12-27), **When** that point
   is tapped, **Then** gate 0 is selected and read, and the sentinel is not.
2. **Given** tl-026 with its target schedule, the same view, and the picture at frame 9 of the 18 of the step from
   tick 5 to 6, where the traveler is drawn at (236, 456) [M] (corrected at analyze, 2026-12-27), **When** that point
   is tapped, **Then** the traveler is read. The picture at rest at tick 5 or 6 would name gate 0 there [M].
3. **Given** tl-001 at its start in the same view with gate 0 selected, **When** the traveler's echo of tick 2 is tapped
   at its centre, **Then** tick 2 is the wanted tick, gate 0 stays selected, and the reading agrees with
   `TimeLockLabyrinthRun.describe(_:_:tick:)` of tick 2 in every fact.
4. **Given** a drag from empty space, a door, the traveler or a sentinel, **When** it moves, **Then** yaw and pitch
   change at π/600 rad per point within the limits; the play fingerprint and the wanted tick never change.
5. **Given** any selection, **When** empty space is tapped, **Then** the selection clears and the slot buttons close. A
   double tap there does both: its first tap clears the selection, its second resets the view.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every gate, slot and tick, toggles slots and uses
undo, redo, restart, check and reset view, with the same actions and costs as touch.

**Why this priority**: the app's accessibility promise; every experience is fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the same
action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected gate with slot s chosen, **When** Return is pressed, **Then** one toggle of slot s is sent and
   the gate's new reading is announced.
2. **Given** VoiceOver on a gate's element, **When** the user swipes up or down, **Then** the chosen slot moves by one
   and is read as open or closed, free of charge; the element's action "Open or close slot s" sends the toggle.
3. **Given** VoiceOver on the Time element, **When** the user swipes up or down, **Then** the wanted tick moves by one
   and is read.
4. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching action is chosen), **Then** undo,
   redo, restart or commit is sent once at the current action tick.

---

### User Story 5 - Clear answers and a calm picture (Priority: P2)

When the rules refuse an action, the player sees the cue and hears why, and nothing changes. However fast the player
scrubs, edits or changes direction, the picture never flashes; with Reduce Motion nothing slides.

**Why this priority**: refusals and frantic input are rare, but a refusal must never look like a broken control, and
flashing is a safety matter.

**Independent test**: one transcript per refusal reason surfaces its cue and text with an unchanged fingerprint; host
schedules and simulator frames of the fastest input sequences keep the flash rules.

**Acceptance Scenarios**:

1. **Given** tl-021 with its locked gate 1 selected, **When** a slot is pressed on its strip, **Then** `lockGate` and
   "Gate 1 is locked" are given once, no toggle is sent and no edit is spent. After the end of the play the toggle is
   sent, and the rules answer `levelEnded` (corrected at plan, 2026-12-27).
2. **Given** tl-001 (budget 6) after six accepted toggles, **When** a slot is pressed, **Then** the rules refuse with
   `budgetExhausted`; `flashBudget` and the shared no-moves text are given.
3. **Given** Reduce Motion and a finger that alternates between two ticks at every event, **When** 180 frames pass,
   **Then** any two changes of the picture are at least 16 frames apart (corrected at plan, 2026-12-27) and the last
   wanted tick is shown at rest at most 56 frames after it was last asked for.
4. **Given** Reduce Motion off and the same finger, **When** a step ends and the other direction is wanted, **Then** the
   opposite step starts only after the rest of O2.
5. **Given** Increase Contrast, **When** a gate is selected, **Then** its highlight uses the stronger gain and its strip
   shows open slots by shape and word, not by colour alone.

---

### Edge Cases

- **Tick and slot.** The step into tick t used slot (t − 1) mod L. At tick t the pointer, the pane and the "next" mark
  show slot t mod L, the one that acts next. Every reading names which of the two it means. Strip, words and readings
  follow the wanted tick at once; pointer, pane and bodies in the picture follow the drawn one.
- **A closed door around the traveler.** The traveler may stand in a doorway whose pane is drawn closed: the pane shows
  the next slot, and a door only stops the traveler that wants to enter. That is so at 283 of the 1,465 ticks of the
  target runs [M]. The reading says "at gate k", never "blocked", unless the traveler waited before it.
- **A toggle that changes nothing above the board.** Of the 578 single toggles of free slots from the starts, 317 leave
  the whole run unchanged, because the traveler never asks that slot [M]. The edit is spent; the text says so (US1).
- **At the last tick** no slot acts next; the strip marks none.
- **Echoes after the judgement.** The run is shown to the horizon also after a contact or an escape. A contact after the
  finished hold does not count, and a reading beyond the judgement says that the outcome was already decided. No stored
  target has such a contact [M]; the fixture `r03-g20-cx-after` has one.
- **On the exit but not solved.** In 24 starts the traveler is caught standing on the exit [M]. The text names the
  contact, not the exit.
- **Too late for the hold.** The rules call it stranded when the traveler never arrives and when it arrives too late to
  hold the exit. The texts must differ. No start and no single toggle of the curriculum gives the second case [M]; the
  test builds it (tl-001 with horizon 5 and its target schedule: arrival at tick 5, hold 1).
- **Second finger or system cancel during a scrub.** The wanted tick returns; no action was pending.
- **A command during a touch** (key, strip button, accessibility).
  - The command first ends what the touch holds: a scrub is discarded, a press selects nothing when it is lifted. Until
    all fingers are up the touch changes no tick, selection or play. A tap acts when it is lifted, so none waits for a
    double tap (corrected at plan, 2026-12-27). Then the command runs. An orbit or pinch that has begun may go on: it
    only moves the camera.
  - An accessibility action with an unknown id changes nothing, not even a touch in progress
    (corrected at plan, 2026-12-27).
- **A press on an echo that never moves 10 points** is a tap when it is lifted within 0.3 s: it makes the echo's tick
  the wanted tick. A longer press does nothing (corrected at plan, 2026-12-27). A drag's touch-down never jumps to the
  tick under it.
- **A finger at half a tick.** The travel in ticks is rounded to the nearest, half away from zero.
- **A scrub let go on its first tick** ends without a word; the tick stays and nothing is announced
  (corrected at plan, 2026-12-27).
- **A tap near several echoes.** Neighbouring ticks are 5.5 … 12.5 points apart on the phone [M], so a finger can hit
  the tick above or below. The reading names the tick, and "Earlier" and "Later" correct it. No edit is at risk.
- **A tap within 22 points of several gates.** A surface hit wins; without one, the nearest piece on the screen. The
  selection is shown and read, and Tab, the strip's header or zoom reach the neighbour. No edit is at risk.
- **Tap during a moving step.** The pick uses the picture as drawn: traveler, sentinels, cursor rail and panes at the
  present position of the step; everything else does not move. The reading of a tapped body is that of the wanted tick,
  the tick the strip and the words show.
- **A pane is see-through but solid to a tap.** A tap on it selects its gate, also where the traveler shines through. A
  pane that has rolled up is not hit where it is no longer drawn.
- **Hidden parts.** A slot, a hub or a floor tile may be hidden by another part. At the 100 starts and targets 13 of
  450 gate pictures show fewer than 8 pixels of the tile at 256 pixels, three at the least, and the traveler covers
  most of it while it stands there [M] (corrected at analyze, 2026-12-27). No tap has to reach a hidden part: strip
  and keys reach every slot.
- **Bright is not open.** Whether a slot or a door is open is told by its height, its pane, the light of its lintel and
  by words, never by brightness or by the floor tile. Under Increase Contrast a chosen closed slot is brighter (0.66
  encoded) than an open one without the highlight (0.31 … 0.52), and at the normal gain it is about as bright [M].
- **The lit floor tile** has the brass of the frame, not the light of an open door. It stays below the lintel's light:
  at most 0.66 against about 0.76 encoded for the dimmest [M]. It also covers the tint of a tile that the traveler has
  walked: at the strong gain both look alike. The gate's reading says it in words.
- **View from below** (pitch under 0). The board is no pickable, so a tap may read a part that the board hides. It costs
  nothing; "Reset view" returns.
- **Edits faster than the picture.** Each accepted toggle changes the play at once. The picture shows the newest state
  at the next allowed frame; states in between may never be drawn.
- **An edit during a step.** The step is finished in the old schedule, then the picture cuts; two schedules are never
  blended.
- **Reduce Motion switched during a step.** Switched on: the drawing shows the step's end at once, and the pacer counts
  its rests from the planned end of the step. This one change comes from the setting and may lie nearer than `cutGap` to
  the last one. Switched off: the next change by one tick is a step again, after `turnRest`.
- **An edit moves the picture's frame.** The contact mark can be the outermost part. In 71 levels one toggle of the
  start moves the centre of the authored view, by at most 0.01 units [M]. The orbit is framed once per level and window,
  so an edit never moves the camera.
- **A level change.** The selection clears; the shown tick becomes the new level's `focusTick`; the change is a cut and
  keeps the 16 frames. The new level gets a new drawing on the frame of that cut (corrected at plan, 2026-12-27). Until
  then the old picture stands, and what is wanted is the new level at its `focusTick` with nothing selected.
- **A picture of another level at touch-down.** The controller keeps its own level: the selection clears, a scrub
  returns to its start, and no part can be picked.
- **A part whose codes failed** is picked only as a whole: a dial gives its gate without a slot. Strip, keys and
  VoiceOver still reach every slot.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; the orbit is reframed at
  the next first touch-down (corrected at plan, 2026-12-27).
- **The frame index goes backwards.** The wanted state is not drawn at once. A step that runs shows its end, and the
  next change waits the longer of the two rests, 16 frames.
- **The camera nearer than the first view** (corrected at implement, 2026-12-27). A step seen from there is not safe, so
  every change is a cut until the camera is back at that distance or farther, or "Reset view" is used. Turning alone
  changes nothing. A step that runs when the camera comes nearer is played to its end. A turned view keeps its distance
  when the window goes upright; it is then nearer than that window's first view, and only cuts follow until the reset.
- **Lit drawing fell back to flat.** It uses the same camera. No highlight is drawn and every change is a cut: the
  caller asks the pacer as under Reduce Motion as soon as the drawing reports the fallback. Strip and readings are
  unchanged.
- **A refused drawing request** keeps the picture. The pacer counts it as a change and does not repeat it.
- **Stale tick.** The action tick is the presenter's counter, not the shown tick. An action that is not above the last
  accepted one is refused (`staleTick`), never retried and not announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2006-001** (controller): A pure, host-testable controller MUST turn pointer events, strip presses, key
  commands and accessibility commands, with the drawn picture at touch-down, into Time-Lock Labyrinth actions, a wanted
  tick, camera changes, selection, cues and announcements, with no screen. It is built on the shared twist-control flow.
  Selection, scrub and wanted tick in its output are the values after the input.
- **FR-R03G2006-002** (pick): A touch-down MUST pick at most one part through the shared picker, on the picture as drawn
  and with the camera and window it is drawn with. The nearest hit in depth wins.
  - Pickables: each dial split by its part codes into slots and hub; each door, frame and drawn pane together; the
    traveler; each sentinel with its tag; the echoes of the traveler and of each sentinel, one pickable per body, whose
    tick is read from the height of the hit (corrected at plan, 2026-12-27); the cursor rail.
  - Board, route tiles, sentinel rails, verdict marks and pointer spheres are not pickables, so they never hide a
    gate's touch radius.
  - During a step the places come from the drawing's own pure values (`LabyrinthPresent`, `LabyrinthStateUniforms`).
  - With no surface hit, the shared fallback takes the nearest piece within 22 points. The rail is the bar alone; a
    touch near a pointer sphere is a touch near its dial.
- **FR-R03G2006-003** (tap): A tap MUST select or read, MUST announce, and MUST send no action.
  - A door or hub selects gate k. A slot sector selects gate k and chooses slot s. An echo makes its tick the wanted
    tick and keeps the selection. Traveler, sentinel and cursor rail read themselves at the wanted tick and keep the
    selection. Empty space clears the selection. A double tap on empty space resets the view.
  - Readings MUST agree with `TimeLockLabyrinthRun.describe` and `readout`, name gates and sentinels by number, and
    never depend on colour.
- **FR-R03G2006-004** (slot strip): While a gate is selected, a slot strip MUST show one button per slot, 0 … L − 1,
  each at least 44 by 44 points, in one row up to L = 8 on a 390-point window at the default text size.
  - A button shows the slot number, "open" or "closed" by shape and word, a "next" mark on the slot that acts next, and
    the focus frame on the chosen slot.
  - A press MUST send exactly one `.toggle(gate: "g<k>", slot: s, tick:)`. On a locked gate it MUST send nothing while
    the play is open and give the cue and text of the rules' refusal; after the end it is sent and refused as
    `levelEnded` (corrected at plan, 2026-12-27).
  - "Earlier" and "Later" (44 points) MUST stay visible also without a selection and change the wanted tick by one, so
    no tick needs a target below 44 points. The strip is the shared `PuzzleSlotStrip` inside the shared
    `PuzzleTimeStrip`; the game passes texts only (corrected at plan, 2026-12-27).
- **FR-R03G2006-005** (scrub): A drag from an echo or the cursor rail, or from within 22 points of one when nothing else
  is nearer, MUST scrub: screen up is later (O1), `stepTravel` points per tick, rounded to the nearest and half away
  from zero, the wanted tick clamped to 0 … H.
  - A scrub is free, sends no action, works after the level ended, and returns to its first tick when discarded. Let go
    at 0 steps it ends silently (corrected at plan, 2026-12-27). A command during a scrub discards it, then runs; the
    rest of that touch changes nothing but, at most, the camera.
- **FR-R03G2006-006** (calm picture): Every change of the picture MUST go through one shared `TickPacer` that lives as
  long as the screen.
  - The first picture is drawn at once. The camera is not paced.
  - The picture is level, schedule, tick, selection, chosen slot and highlight gain together; without a selection the
    gain counts as 0, so that switching Increase Contrast then changes nothing. Wanted tick one away and nothing else
    changed: a step of the level's own `transitionLength`. Anything else, Reduce Motion, the flat fallback, or a camera
    nearer than the first view of the window: a cut. The camera counts because one step to and fro shows 4 flashes at
    1.53 radii [M]; cuts 16 frames apart are at most 4 changes in 60 frames, 2 flashes, at any angle (corrected at
    implement, 2026-12-27). A step that has begun is finished first. The newest wanted state wins and is at rest at most 56 frames after it was
    asked for (a step of 20, a rest of 16, a step of 20).
  - At least `cutGap` frames, 16, lie between two cuts and between a step's last frame and a cut, whatever causes them
    (corrected at plan, 2026-12-27). An opposite step, and any step after a cut, starts after at least `turnRest`
    frames, 16 (corrected at plan, 2026-12-27).
  - The caller supplies the frame index, at most 60 a second. A step MUST NOT be shorter than the level's own length; a
    shorter one is refused, not lengthened silently.
  - The rests are those of O2 until the simulator series of SC-R03G2006-006 confirm or raise them. If a sequence shows
    more than 3 flashes, the rests or the step length grow; the bound never does.
- **FR-R03G2006-007** (camera): Any other drag MUST orbit the bounded camera at π/600 rad per point, a pinch MUST change
  the distance within the limits, and "Reset view" MUST restore the authored view. Camera changes never change play
  state, wanted tick or selection.
  - The lit drawing and its flat fallback gain one settable camera. Panes are drawn from far to near for that camera.
    With no camera set the R03-G20-05 picture stays bit for bit.
- **FR-R03G2006-008** (highlight): The drawing MUST show the selected gate with the shared highlight: its door frame,
  the floor tile under it and its dial, with the chosen slot. On each still of a selection at least 60 pixels of the
  selected gate MUST rise by 0.05 or more in encoded luminance. The pane and the light of an open lintel are not
  highlighted, because they are light themselves (corrected at plan, 2026-12-27).
  - Under Increase Contrast the gain MUST rise from `highlightGain` to `contrastGain`, and the strip MUST outline open
    slots. Selection is always also given in words.
  - Every part that is not selected, the exit ring and the other tiles included, keeps its colour bit for bit: at
    strength 0 the raised cap is not applied.
  - A frame with no selection, no camera set and the size of the recorded stills is bit-identical to the R03-G20-05
    picture. Selection, chosen slot, shown tick and camera are never persisted.
- **FR-R03G2006-009** (keys): A keyboard map MUST give the same actions as touch for the same intent:
  - Tab and Shift-Tab: next or previous gate, locked ones included (wrapping); ↑ and ↓: next or previous slot of the
    selected gate (wrapping); Return: open or close the chosen slot;
  - → and ←: one tick later or earlier; Shift-→ and Shift-←: last or first tick;
  - Escape: clear; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check; 0: reset view.
  - ↑, ↓ or Return with nothing selected send nothing and announce "Select a gate first". Tab announces the same reading
    as a tap on that gate, ↑ and ↓ the chosen slot as open or closed, a tick key the reading of the new tick.
- **FR-R03G2006-010** (assistive elements): Accessibility MUST expose one adjustable element per gate, one adjustable
  Time element, the tick buttons, and the strip's buttons while it is open. "Reset view" is a custom action of the scene
  container, offered while the camera is moved; it is no element.
  - Gate: label "Gate k", value its reading and the chosen slot. Activate selects the gate and announces its reading as
    a tap does; it sends no action. Adjust moves the chosen slot and reads it; on a gate that is not selected it selects
    it first, at slot 0. Actions: "Open or close slot s", Undo, Redo, Restart, Check. A locked gate has the same
    element; the action gives the lock text. Focus alone selects nothing. An action with an unknown id changes nothing
    (corrected at plan, 2026-12-27).
  - Time: label "Time", value the reading of the shown tick with all bodies; adjust moves the wanted tick by one and
    reads it. Activate announces that reading again and changes nothing.
  - Frames come from the shared projection of the object's own vertices as drawn, grown to at least 44 × 44 points. In
    the authored phone view 109 of the 180 pairs of gate elements then overlap [M]; the order (gates by number, then
    Time) is fixed, so swiping reaches each one.
  - An object whose projection lies outside the view has no element until the camera brings it back. Keys and "Reset
    view" still reach everything.
- **FR-R03G2006-011** (refusals and cost): Every refused action MUST surface its cue and the text of the fixed table
  (§Replay, invalid actions, UI and limits), leave the play state unchanged, and never be retried. The same intent MUST
  cost the same whatever the input method: one edit per accepted toggle, nothing for anything else.
- **FR-R03G2006-012** (replay and reuse): Pointer, strip, keyboard and accessibility transcripts MUST replay
  deterministically to the same action list, fingerprint, shown tick and `TimeLockLabyrinthReplay` digest, on the host
  and on the iOS 27.2 simulator (iOS 26.5 at X-R03-G20).
  - Every piece another game would copy MUST live in VisualCore with `///` docs, an API baseline update and host tests;
    the reference regression MUST pass when VisualCore changes. This gate changes no shared code: the pieces came with
    R03-G17-06, R03-G18-06 and R03-G19-06 (corrected at plan, 2026-12-27).
  - Real GL stills of a selection, a chosen slot and a scrubbed tick MUST be captured offscreen for three levels and
    stored as PNG with their SHA-256. They are code-only procedural renderer output, never mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of screen travel per tick | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | emission added to the selection, factor of its role colour | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.16 [M] (corrected at plan, 2026-12-27) |
| `contrastGain` | the same under Increase Contrast | `highlightGain` … 1.0 | 0.8 (to be measured) |
| `turnRest` | frames before an opposite step and before a step after a cut | 6 … 60 | 16 (O2) [M] (corrected at plan, 2026-12-27) |
| `cutGap` | frames between two cuts | 10 … 60 | 16 (O2) [M] (corrected at plan, 2026-12-27) |

The first three are the shared `TwistInputSettings` of R03-G17-06 (corrected at plan, 2026-12-27). Invalid values are
refused with reason code `r3-g20.input`. The lower ends of the two pacing ranges are the handed-over rules, so no
setting can go below them.

Fixed values, not settings: the share of the highlight on the dial outside the chosen slot, 0.6, and on the floor tile,
2 (corrected at plan, 2026-12-27); the camera rate (π/600 rad per point); drag start 10 points and double-tap interval
0.3 s (shared recognizers); the strip's 44 points; the direction up = later.

### Key Entities

- **PointerEvent** (shared, unchanged): phase, pointer id, location in points, timestamp.
- **Labyrinth target**: gate k, slot (k, s), echo (body, t), traveler, sentinel j or the cursor rail.
- **Selection**: a gate with one chosen slot, or nothing.
- **Wanted tick and shown tick**: the tick the input asks for, and the tick or step the picture is at. Neither is part
  of the play, its fingerprint or its action ticks.
- **Drawn picture**: snapshot, present (tick and share of the step), camera and window of the frame on the screen.
- **Tick pacer, tick scrub** (shared): the paced picture; the start tick plus signed steps, clamped to 0 … H.
- **Interaction output**: actions to apply, wanted tick, camera, selection, cues and announcements.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2006-001**: 20 of 20 scripted touch transcripts give exactly the expected action lists, wanted ticks and
  final fingerprints on the host and on iOS 27.2: four levels (tl-001, tl-021, tl-041, tl-081) × five gestures (select
  and toggle; toggle and undo; scrub to the last tick and back; scrub discarded by a second finger; orbit then toggle).
  Window 390 × 844, touch radius 22; each starts in the authored view at the level's start with its `focusTick` shown.
  - The stored witnesses of the four levels, played through the strip, end solved.
  - One more transcript on tl-041 gives a key, a strip press and an accessibility command, each during a scrub: each
    time the tick returns first, then exactly the command's result follows, and lifting the finger adds nothing.
- **SC-R03G2006-002**: On three levels (tl-001, tl-026, tl-081), at their start with `focusTick` shown, in the authored
  view on a 390 × 844 window with touch radius 22, 100 % of 64 fixture points per level (the 8 × 8 lattice of cell
  centres over the screen rectangle of the projected scene box) pick what an independent ray test names: the nearest
  surface, else the nearest piece within 22 points, else nothing. No tap in 192 sends an action.
  - US3 scenarios 1 and 2 pass on the same window; in scenario 2 a pick on either picture at rest must fail the test.
  - No case asks for a tap on a hidden slot. The selection of all slots is proven by SC-R03G2006-003.
- **SC-R03G2006-003**: For every loop length 2 … 8 at 390 points width and the default text size, every slot button and
  both tick buttons are at least 44 × 44 points and do not overlap. Every slot of every level (760 in the curriculum) is
  reachable by strip and by key. No action has a target below 44 points as its only way.
- **SC-R03G2006-004**: Camera transcripts on tl-041 (390 × 844 and 844 × 390, from the authored view) keep yaw, pitch
  and distance within the limits for every event, a reset returns the authored view exactly, and no camera or scrub
  transcript changes the fingerprint.
  - On tl-061 (three gates) at yaw 0.6 and yaw 0.6 + π the panes are drawn from far to near, and lit and flat drawing
    project the same vertex within 0.5 points of each other.
- **SC-R03G2006-005**: Keyboard and accessibility transcripts of the intents of SC-001 give identical action lists and
  edit counts (20 of 20 each; the counterpart of a second finger is a returned tick, that of an orbit is "Reset view"
  (corrected at plan, 2026-12-27)). One more case gives an accessibility action with an unknown id during a scrub:
  nothing changes, and the scrub goes on (corrected at plan, 2026-12-27). A transcript of 11 cases covers all eight
  refusal reasons: 11 of 11 give their cue and text and an unchanged fingerprint.

  | Case | Level and state |
  |---|---|
  | `levelEnded`, solved | tl-001 after its witness and an accepted Check |
  | `levelEnded`, impossible | the fixture `r03-g20-cx-swap` after Check |
  | `staleTick` | tl-001, the tick of the last accepted action again |
  | `unknownGate` | tl-001 (one gate), a raw toggle of "g1" |
  | `badSlot` | tl-001 (loop 3), a raw toggle of slot 3 |
  | `lockedGate` | tl-021 (gate 1 locked), a raw toggle of "g1" |
  | locked strip press | tl-021, gate 1 selected |
  | `budgetExhausted` | tl-001 (budget 6) after six toggles of slot 0 |
  | `nothingToUndo` | tl-001 at its start |
  | `nothingToRedo` | tl-001 at its start |
  | undo after the end | tl-001 solved, then ⌘Z: refused with `levelEnded` |

  "Raw" cases cannot come from the input itself. The test gives the action to the play and its refusal to the
  controller, so that the text table is covered as well.
- **SC-R03G2006-006**: Calm picture.
  - Host, exact: under the fastest legal input (a new wanted state at every frame, 180 frames; alternating ticks,
    alternating edits, selections, gains and levels, all mixed, long runs one way and back, with and without Reduce
    Motion) no two cuts are less than 16 frames apart (corrected at plan, 2026-12-27), no opposite step starts before
    its rest, no step is shorter than the level's own length, and the last wanted state is at rest at most 56 frames
    after it was last asked for. A frame index that falls back never draws the wanted state at once. Reduce Motion
    switched on and off at frame 10 of a step gives the changes of §Edge Cases.
  - Model, before the pace is fixed: every step to and fro and every walk of five steps, for the 100 targets and the 100
    starts (done for this draft, O2), and mixed edits, steps and highlights, also on edited schedules, at plan; the
    result is recorded in research.md, §D3 (corrected at plan, 2026-12-27).
  - Simulator, iOS 27.2: 180 frames at 128 × 128 in the authored view through the pacer, with and without Reduce Motion,
    in eight cases (corrected at checklist and at analyze, 2026-12-27). A new wish is asked for on the frame after the
    last one is taken: when the shown state, or the end of the running step, equals it. Each row returns to its own
    start and is repeated to the end of the series. The changes are the most the model finds in one region within 60
    frames, with motion [M]:

    | # | Level, schedule, tick | One round of wishes | Changes | Why |
    |---|---|---|---|---|
    | 1 | tl-015 target, 3 | one on, one back | 4 | the largest change of a step, 0.74 |
    | 2 | tl-071 start, 10 | one on, two back, one on | 7 | the worst series found |
    | 3 | tl-027 start, 5 | two on, two back | 6 | a turn after two steps |
    | 4 | tl-078 target, 8 | two on, two back | 6 | the same on three gates |
    | 5 | tl-019 target, 1 | one on, one back | 4 | a case of [L] |
    | 6 | tl-015 target, 5 | slot 1 of gate 0 toggled | 4 | the largest change of an edit, 0.70 |
    | 7 | tl-043 start, 5 | slot 0 of gate 1 toggled, one on, two back, one on, toggled again | 6 | an edited schedule |
    | 8 | tl-027 start, 5, gain 0.8 | two on, one back, slot 1 of gate 0 selected, cleared, one back | 6 | a highlight |

    The beat of the look runs with the frame index. No
    8 × 8 region flashes more than 3 times in any 60-frame window (shared
    `FlashCounter`); the largest region change is printed and, over the eight cases together, at least 0.1. In each case
    the frames of the cuts and steps that `LabyrinthPicturePacer` answered equal the list the pacing rule gives, so a
    pacer that never answers fails; and on every frame what the drawing holds (scene, present, highlight) equals what
    was answered. Neither pixels nor the drawn state alone give that list: the beat moves the picture on every frame,
    the first frame of a step still has the old place, and a cut of the selection changes no place (corrected at
    analyze, 2026-12-27). Two more cases stand nearer than the first view (corrected at implement, 2026-12-27): tl-071
    start, one step on and back from tick 9 at 1.53 radii, and tl-015 start, two on and two back from tick 3 at 1.2.
    Each is drawn near from the first frame, where only cuts come, and once with the camera coming nearer inside a
    running step; at most 3 flashes.
- **SC-R03G2006-007**: In the authored view at the size of the recorded stills, on the levels of SC-008, the highlight
  matches its CPU twin within 2/255 on iOS 27.2, raises the mean encoded luminance over all visible pixels of the whole
  selection by at least 0.05 over the unselected still (predicted least 0.094 [M]), and of each visible part by more
  than 0; a part without a visible pixel is not asked, and the light of an open lintel is no selected part (corrected at
  plan, 2026-12-27); under Increase Contrast each of these parts rises more; unselected parts keep the caps of
  R03-G20-05, a selected part that gives no light stays at or below 0.40 linear, and no such pixel reaches the glow
  threshold of 0.55 linear (corrected at checklist, 2026-12-27); at least 60 pixels rise by 0.05 or more on each
  selection still (predicted least 111 [M]); with nothing selected, no camera set and 256 × 256 pixels the five
  R03-G20-05 stills are byte-identical to their `SHA256SUMS`. Twin, cap and threshold are read from frames without the
  glow. The recorded sums belong to iOS 27; every version compares the frame before a highlight with the frame after it
  was cleared (corrected at tasks, 2026-12-27). No test demands that a tile, hub or slot is visible: another part can
  hide it (corrected at plan, 2026-12-27).
- **SC-R03G2006-008**: A transcript replayed twice, and on host and iOS 27.2, gives the same action list, fingerprint
  and replay digest; the digest of the fixture transcripts is pinned. Nine stills (three levels tl-001, tl-041, tl-081 ×
  selection, chosen slot, scrubbed tick) are stored with their SHA-256 under
  `docs/apps/time-lock-labyrinth/stills-input/ios27/`; iOS 26.5 and the comparison (at most 2/255) follow at X-R03-G20.
  - All nine show the level's start in the authored view at 256 × 256 with gain 0.16. Selection: gate 0 of tl-001 and
    gate 1 of tl-041 and tl-081, slot 0. Chosen slot: the same gate, slot 1. Scrubbed tick: nothing selected, in the
    middle of the step after `focusTick`: tl-001 4 to 5 at frame 8 of 16, tl-041 8 to 9 and tl-081 4 to 5 at frame 10 of
    19 (corrected at checklist, 2026-12-27).

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps, caller ticks and the caller's frame index.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 fragments, with no extension, added
  as extra program variants so the recorded base sources stay byte-identical. The base programs declare at most 20
  uniform vectors (R03-G20-05; asserted limit 32); the variants are counted by the same rule and test.
- **Memory.** One snapshot reference, one flow, one orbit and one pacer: under 1 MB (to be measured). Pickables are cut
  once per snapshot; only the moving bodies, the rail and the panes are placed anew at a touch-down.
- **Performance.** At most one pick per touch-down. Work per moved event is O(1) besides the reading; a toggle compiles
  one cached snapshot. At most one picture change per allowed frame, so fast input cannot queue work.
  - Pickables: at most 41 in the curriculum (five level starts, tl-099 among them) and 75 under the rules [M], within the
    picker's 4,096 (corrected at plan, 2026-12-27). Latency and feel are measured only on devices after
    ImplementationLock-100.
- **Short tests.** Transcripts and 180-frame series only; no soak or long replay; no wall-clock assertion on CI.
- **Originality and licensing.** Code and shader change are written for this app; no third-party library, asset or
  texture.
- **Privacy, no ads.** No input is recorded, logged or sent. No analytics, ad SDK or tracking identifier. Texts are
  English strings in a fixed table, localized later with the app's strings.
- **Quality tiers.** `qualityTiers` equal to the four rows of the look table belongs to the first gate that brings the
  experience core, at the latest R03-G20-10 (hand-over). This gate brings none.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G20-01 actions. A game is replayed from its action list, never from pointer
  events or shown ticks. Pointer transcripts are fixtures that prove the mapping. State snapshots and hashes stay those
  of R03-G20-02.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. It never changes
  state locally. This gate delivers cue names; the later screen draws them (R03-G20-07 … 10).
- **Refusal table** (shared `SceneAnnouncements` wherever one fits):

| Reason | Cue | Text |
|---|---|---|
| `levelEnded` | `none` | solved: `SceneAnnouncements.finished`, "Solved — this level is finished"; impossible: "No schedule leads out of this labyrinth" |
| `staleTick` | `none` | nothing |
| `unknownGate`, `badSlot` | `shakeGate` | the shared not-possible text |
| `lockedGate` | `lockGate` | "Gate k is locked" |
| `budgetExhausted` | `flashBudget` | the shared no-moves text |
| `nothingToUndo`, `nothingToRedo` | `none` | the shared texts |

- **After an accepted action.**
  - After a toggle: "Slot s open" or "Slot s closed", then the gate's reading, and "the run is unchanged" when it is.
  - After undo, redo or restart: the selected gate's reading, or "Undone", "Redone", "Restarted" with none.
  - After a commit: solved gives the solved text of the table. Caught gives "Not solved yet — the traveler and sentinel
    j share a cell at tick t" or "… swap places at tick t", and tick t becomes the wanted tick. Stranded gives "Not
    solved yet — the traveler does not reach the exit by tick H" or "… reaches the exit at tick a, too late to hold it".
    Impossible gives the text above.
  - The shared solved text invites the player to undo or restart to keep playing. These rules refuse both after the end,
    so the game uses the shared `finished` text of R03-G18-06 (L3).
- **UI.** This gate supplies the slot strip, the two tick buttons and the scene. The edit counter, Undo, Redo, Restart
  and Check buttons belong to the later screen. At accessibility text sizes the strip stacks through the shared panel
  row.
- **Limits.** At most 2 pointers; one action per press, key or adjustment; rules' limits: 1 … 6 gates, 1 … 3 sentinels,
  loop 2 … 8, horizon 1 … 120, hold 0 … 6, budget 1 … 40. At horizon 120 a scrub needs several strokes; Shift-arrows
  and a tap jump.

## Counterexamples (real cases the interaction must catch)

1. **The neighbour's slot.** In tl-081 (3 gates, loop 4) the dial of gate 0 is 20.4 × 12.7 points on the phone and its
   slot 0 only 9.5 × 3.4 points [M]. If a tap in the picture toggled, a finger two points off would open the wrong slot
   and spend an edit of 8. A tap must only select; the edit must come from a 44-point button (SC-002, SC-003).
2. **The slot under the pointer is not the slot that let the traveler in.** In tl-001 with its target schedule the
   traveler waits before gate 0 at ticks 3 and 4 and enters at tick 5. Slot 1 let it in (4 mod 3). At tick 5 pointer and
   pane show slot 2, which is closed. An interface that took "tick mod L" for the slot of this echo would toggle slot 2,
   and the traveler would enter at tick 3 instead (corrected at implementation, 2026-12-27). The reading must say "tick 5, entered gate 0 through slot 1, next slot 2", and the
   strip must mark only the slot that acts next (SC-001, SC-005).
3. **A long scrub that turns back.**
   In tl-071 at its start (loop 3) the finger goes from tick 10 one tick on, two back and two on. Only the turns have a
   rest; the two steps each way follow without one. With 16 frames per step this shows 4 flashes in 60 frames although
   every handed-over rest is kept, with 12 and even 16 frames [M]. At the level's own 20 frames and a rest of 16 it is 3
   (corrected at analyze, 2026-12-27). A test
   that only goes to and fro over one step, as R03-G20-05's does, never sees it (SC-006).

A fourth case guards the texts: 317 of the 578 single toggles from the starts change nothing above the board [M]. A
player who hears only "Slot 0 closed" would look for a change that is not there (US1 scenario 3).

## Impossible states

- An action sent by a tap in the picture, a scrub, a camera move, or a change of selection or chosen slot.
- Two actions from one press, key press or adjustment.
- An accepted toggle of a locked gate, or an edit spent by a refusal.
- A shown or wanted tick outside 0 … H, or one that is stored in the play, its fingerprint or a save.
- Two cuts less than 16 frames apart (corrected at plan, 2026-12-27), an opposite step before its rest, or a step
  shorter than the level's own length.
- A step drawn between two ticks that are not adjacent, or blended between two schedules.
- A pick on a place where the part is no longer, or not yet, drawn.
- A reading that disagrees with the drawn state or the judgement.
- A camera change that alters fingerprint, tick or selection, or an edit that moves the camera.
- A strip for no gate, or with a slot the loop does not have.

## Lift candidates

- **Adopted, not written here**: `TickPacer`, `TickScrub`, `PuzzleSlotStrip`, `TickScrubSession`, `PuzzleTimeStrip`
  (R03-G19-06), `DrawnStatePacer` (R03-G18-06), the settings, coded pickables and the command end of R03-G17-06
  (corrected at plan, 2026-12-27).
- **New shared code: none.** The plan found that the scrub's touches can be turned in the controller, and that no rest
  between steps the same way is needed (corrected at plan, 2026-12-27).
- The far-to-near order of panes for a settable camera is the shared `SphereFraming.farToNear(_:eye:)`, which this game
  calls already (corrected at plan, 2026-12-27).

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the picker, the gesture arbiter, the twist-control flow, the highlight, the pacer, the
  scrub, the strip, the panel button or the input view;
- adds a second action set beside R03-G20-01's, a second transition rule beside `TimeLockLabyrinthRun.applied`, or a
  second run or judgement for readings;
- adds a second blend beside `TickBlend`, a second flash counter, or a second computation of the drawn places beside
  `LabyrinthStateUniforms`;
- writes inside the game a piece an earlier game already holds.

On 2026-12-27 no spec directory of R03-G20-06 and no scrub, picking or input file of this game exists (source search).

## Exit gates

- Before implement: the shared pieces of R03-G17-06, R03-G18-06 and R03-G19-06 stand in the sources with their tests.
  They do (corrected at plan, 2026-12-27). Those three gates are recorded before this one is recorded (corrected at
  checklist, 2026-12-27).
- Host tests: controller, strip, keyboard and accessibility transcripts; readings; picking fixtures at rest and during a
  step; refusals; pacer schedules (corrected at plan, 2026-12-27).
- The flash model with mixed edits and steps recorded before the pace is fixed.
- Simulator tests on iOS 27.2, one pass: adapter, transcripts, highlight parity, flash series, strip sizes, stills. The
  same classes run on iOS 26.5 at X-R03-G20.
- ci-local, docs and script tests; no reference regression and no API update, because no shared code changes
  (corrected at plan, 2026-12-27); converge until nothing is appended.
- Evidence: the exit status of each run-check; independent replay proof (the Core replays each fixture's action list to
  the pinned digest); stills as PNG with SHA-256; the source hash (the commit); the simulator result bundle and log;
  later, device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files

- `TimeLockLabyrinth/Scene/TimeLockLabyrinthPicking.swift`: pickables from the drawn picture, split by code and tick.
- `TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`: the controller, selection, chosen slot, wanted tick.
- `TimeLockLabyrinth/Scene/TimeLockLabyrinthPacing.swift`: step length of a level, picture content, the one use of the
  shared pacer (corrected at plan, 2026-12-27).
- `TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift`: keys, accessibility commands, texts, settings.
- `TimeLockLabyrinth/Experience/TimeLockLabyrinthInputView.swift`: the thin adapter over the shared input view.
- `TimeLockLabyrinth/Experience/TimeLockLabyrinthSlotStrip.swift`: the game's wrapper of the shared strip, with the tick
  buttons.
- `TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`, `TimeLockLabyrinthPickingTests.swift`,
  `TimeLockLabyrinthPacingTests.swift`, `TimeLockLabyrinthHighlightTwinTests.swift` and
  `Fixtures/interaction-transcripts.json` (corrected at plan, 2026-12-27).
- `TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthInputTests.swift`, `TimeLockLabyrinthPacingFlashTests.swift` and
  `TimeLockLabyrinthHighlightParityTests.swift` (corrected at plan, 2026-12-27); stills under
  `docs/apps/time-lock-labyrinth/stills-input/ios27/`.
- Edits: `LabyrinthShading.swift`, the game's GLSL file, `TimeLockLabyrinthLitDrawing.swift` and
  `TimeLockLabyrinthGeometryDrawing.swift` (highlight, settable camera, pane order);
  `Packages/ExperiencesRound03/Package.swift` (VisualCoreUI, fixture resources); `docs/automatedtesting.md` and
  `README.md`; one line of `TimeLockLabyrinthLookParityTests.swift`; no `docs/api` change
  (corrected at plan, 2026-12-27).

Paths without a package prefix lie in `Packages/ExperiencesRound03/`. The final cut is the file table of plan.md.

## Assumptions

- The presenter (frame loop, screen and registration) arrives at later gates; this feature supplies the pieces it
  composes and is tested with a scripted frame index.
- The frame index counts at most 60 a second. Every flash count here is safe only then; the presenter of R03-G20-10 must
  keep this, also on 120 Hz displays.
- The caller supplies action ticks that increase by at least 1 per applied action, and the settings Reduce Motion and
  Increase Contrast.
- Gates, slots, ticks and sentinels are named by index from 0, as `TimeLockLabyrinthRun.describe` does.
- The names and signatures of the shared pieces are those of the sources of 2026-12-27 (API 6,686 declarations)
  (corrected at plan, 2026-12-27).
- The impossible play of SC-005 uses the R03-G20-01 fixture `r03-g20-cx-swap` (`certifiedImpossible`), rebuilt in the
  scene tests; the stored curriculum holds no impossible level.
