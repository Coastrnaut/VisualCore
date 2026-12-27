# Feature Specification: R03-G19-06 — Pendulum Timeglass: Touch and spatial interaction

**Feature Branch**: `r03-g19-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Draft, amended at plan, corrected at checklist and at tasks (2026-12-27; K10: §Lift candidates, §Rejection)

**Ledger gate**: R03-G19-06 (migration ledger, game feature of experience R03-G19) · FR-R03G1906-###,
SC-R03G1906-###, T-R03G1906-###

**Input**: the archived R03-G19-06 `/speckit-specify` prompt (round3.md line 20724, feature section lines 20720 …
20793) with the canonical overrides of the invocation.
- Product intent: "Shift timelines to synchronize three moving pendulum shadows."
- Hero art: phase-offset ghosted machinery and stacked motion echoes; deterministic timeline buffers, ghost trails and
  reversible deformation shaders.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Math basis: state[k+1] = F(state[k], actions[k]). In this game (R03-G19-01) a schedule says in which slots of a loop
  each pendulum is held; the step from tick t to t + 1 uses slot t mod L, so the whole run follows from the schedule.
- Solver basis: bounded time-expanded search with cycle memoization (R03-G19-02).

**Source provenance**: the archived specify prompt of R03-G19-06 (`python3 scripts/planning_index.py prompt --feature
R03-G19-06 --stage specify`); the R03-G19 design in `docs/archive/planning/rounds/round3.md` §19 (line 20273; controls
"Edit events in a short loop to produce a future alignment"); `docs/catalog/experience-catalog.json` (R03-G19, family
"Temporal puzzles", premium; numeric risk "ambiguous rewind interface"); the committed Pendulum Timeglass targets of
R03-G19-01 … 05 (all recorded pass); Color Vaults' touch feature (R03-G16-06, record commit `f696a363d`) as the
pattern; the hand-overs of R03-G19-05 and R03-G20-05; the shared code of VisualCore and VisualCoreRendering read on
2026-12-27 between HEAD `2dbb27061` and `dc0ecec2c`.

**Three kinds of figures**, marked where they appear:
- **[M]**: computed on 2026-12-27 by an independent Python model, `.autonomy/private/lead-scripts/g1906/input_model.py`.
  It imports nothing from the repository and reads only the stored curriculum. Rules, layout and camera are written out
  again; as a self-check it reproduces all 100 stored targets as synced, and 19 contact and 81 unsynced starts. The
  other scripts of that folder are the plan's flash and pacer models. They predict; the tests measure.
- **[L]**: read from a run-check log: `R03-G19-05.sim-27-safety-x-r3` (this game) or `R03-G20-05.sim-27-safety-x`
  (Time-Lock Labyrinth).
- **To be measured**: everything else about the unbuilt feature. All behaviour below is a proposal until its test ran.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `PendulumTimeglassScene` and `PendulumTimeglassExperience` targets of
    `Packages/ExperiencesRound03`. It adds shared sources to `Packages/VisualCore` only where a piece is lifted.
  - It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no presenter, registration or
    `project.yml` link. Pendulum Timeglass becomes a registered candidate at R03-G19-10 and is integrated at X-R03-G19.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it. The
    source prompt's own price, "no IAP" and per-round device campaign are superseded. No advertising of any kind, no
    network, no accounts, no tracking.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - the bounded orbit (`BoundedOrbit`, `OrbitCamera`), `CameraGestureMap.standard`, `GestureDeclaration.sceneDefaults`,
    `SphereFramer` and `ScreenProjection`;
  - `ScenePicker` with exact mesh hits and its 22-point screen fallback, `ScenePickCache`, `Pickable.wholeMeshes`,
    `PickShape.codedMesh` and `PickShape.codedBox`;
  - the twist-control flow `TwistControlGesture` / `TwistTarget` / `TwistGestureOutput`, `TwistControlSession` and
    `TwistTouchHandling`. A scrub is exactly the stepped drag that flow carries: `.control(time, twist: nil, limit: H)`
    counts whole steps of screen +x travel. Dials and pendulums are `.selectable`;
  - `SceneInputRanges`, `SceneSelectionCycle`, `SelectionHighlight`, `SceneKeyInput`, `SceneKeyModifiers`,
    `SceneKeyBinding`, `SceneHistoryCommandMap`, `SceneAnnouncements` and `SceneInputTestKit.swift`;
  - in VisualCoreRendering, the highlight uniforms with `GLSL/vc/highlight.glsl`, and `CodedPartCache`; in VisualCoreUI,
    `SceneInteractionView` and `PuzzlePanelRow` / `PuzzlePanelButton` (at least 44 by 44 points).
  - Not used: `RingTwist` and `SteppedCommit` (nothing is turned on a ring), `CarryGesture` (nothing is carried), the
    handle kit of round two (continuous handles). A shared piece is changed only after a failing test and an ADR.
- **Reuse first (CLAUDE.md rule 13).** What this interaction would copy from an earlier game is lifted first and the
  earlier games adopt it with their pinned digests unchanged. What it adds and a second game would copy is written in
  VisualCore from the start (§Lift candidates).
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, only after
  ImplementationLock-100 (`guard-device`); D3 is never updated from iPadOS 26.5. All system accessibility audits wait
  for that campaign. No simulator figure is a device measurement. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - **R03-G19-04** (pass 2026-12-26, record commit `b0d93b04d`): `PendulumTimeglassSceneCompiler` and
    `TimeglassSceneCache` (256 parts).
    - Layout: x is the position on the line; the present stands at z 1.0; echo t lies at z = 0.20 − 0.5 t, so later
      ticks lie farther back. The dial of pendulum k lies flat at ((k − (n − 1) / 2), 0.10, 2.40) with inner radius 0.22
      and outer radius 0.40; slot 0 points to −z and slots run clockwise seen from above; a held slot is 0.18 tall, a
      free one 0.06. Bobs have radius 0.22 at y 0.62; a locked bob is a cube.
    - Parts, at most 18: ground, frame, marks, window, dial k, echoes k, pendulum k, cursor, verdict. A toggle rebuilds
      only dial k, echoes k, pendulum k and the verdict; a tick change the cursor and the pendulums that moved.
    - `PendulumTimeglassSceneCompiler.camera(_:)` is the shared authored camera; the tick shown first is `focusTick`.
  - **R03-G19-05** (pass 2026-12-27, record commit `8b724014a`): `PendulumTimeglassLitDrawing` on the shared keyed lit
    drawing.
    - `update(schedule:tick:)` cuts; `setTransition(from:to:frame:length:)` draws one frame of a step between adjacent
      ticks and cuts to the end for anything else or under Reduce Motion; the transition takes 16 … 20 frames
      (`TimeglassLook.transitionLength(variety:)`). A refused request keeps the picture (`sceneReason`).
    - `TimeglassPartCodes` at scale 16: dial codes 0 … L − 1 for the slots and L for the badge; mark code k; pendulum
      codes 0 shadow, 1 rod, 2 bob, 3 tag; `TimeglassPartCodes.echoTick(z:)` names an echo's tick.
    - It has no settable camera and no highlight; this feature adds both. Five lit stills (pt-001, 021, 041, 061, 081)
      are stored with `docs/apps/pendulum-timeglass/stills-lit/ios27/SHA256SUMS`.
- **Rules reused unchanged (R03-G19-01).**
  - Actions: `PendulumTimeglassPlay.apply(_:)` with `toggle(pendulum: "p<k>", slot:, tick:)`, `undo`, `redo`, `restart`
    and `commit`. A toggle costs one edit; everything else is free. Undo gives the edit back.
  - Refusals in this order: levelEnded, staleTick, unknownPendulum, badSlot, lockedPendulum, budgetExhausted, or
    nothingToUndo / nothingToRedo. Cues: `shakePendulum`, `lockPendulum`, `flashBudget` or `none`.
  - `PendulumTimeglassRun.applied` is the one transition rule; `judge`, `readout` and `describe` are the one source of
    readings. A commit that does not synchronize gives `failedCommit(judgement)`; solved and impossible end play.
- **Handed-over rules this gate must keep** (R03-G19-05 tasks.md §Hand-over; R03-G20-05 tasks.md §Hand-over):
  - at least 10 frames between two cuts, whatever causes them, with a test;
  - the flashes of opposite steps are counted, as R03-G20-05 counts them, before a pace is chosen;
  - the frame index advances at most 60 times a second.

## Product meaning

A row of pendulums swings over a dark bed. Behind them their future lies in ranks: one echo per tick, round where the
bob will move and square where it will be held. In front lies one small dial per pendulum: the slots of the loop, tall
where the pendulum is held still.

This feature makes the machine physical:
- **Scrub time.** Put a finger on the bed of echoes and slide. Right is later, left is earlier. The pendulums swing to
  the tick under the cursor, and back over the same path.
- **Hold or free a slot.** Tap a pendulum or its dial. Its loop appears as a strip of large buttons, one per slot. A
  tap on a slot holds the pendulum in it, or frees it, and every echo behind it moves at once. That costs one edit.
- **Check.** When every bob will stand on its mark at one tick of the window, press Check.

A tap on an echo, a mark or a pendulum reads it out. Nothing that only looks (a tap in the picture, a scrub, a camera
move) costs anything or can spoil a plan.

The same is possible without touch: a hardware keyboard and VoiceOver reach every pendulum, slot and tick, and undo,
redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G19-01, so the same action list
gives the same play state whatever the input method.

## What the model says about sizes [M]

Authored camera, all 100 levels, 236 dials with 881 slots; the last row is the closest legal zoom.

| Target | 390 × 844: min / median / max | 844 × 390 | 1,024 × 768 |
|---|---|---|---|
| dial, width | 11.4 / 16.6 / 47.1 pt | 10.4 / 15.5 / 46.4 | 20.4 / 30.5 / 91.3 |
| dial, height (foreshortened) | 4.1 / 6.3 / 20.4 pt | 3.9 / 6.7 / 24.7 | 7.7 / 13.3 / 48.6 |
| distance of neighbouring dials | 11.8 / 15.8 / 36.8 pt | 10.6 / 14.6 / 34.8 | 20.8 / 28.7 / 68.5 |
| slot sector, width | 3.5 / 7.2 / 37.0 pt | 3.1 / 6.7 / 35.3 | 6.1 / 13.3 / 69.5 |
| slot sector, height | 1.1 / 2.7 / 13.2 pt | 1.0 / 2.8 / 16.3 | 2.1 / 5.5 / 32.0 |
| bob, diameter | 5.8 / 12.1 / 24.0 pt | 4.9 / 11.0 / 21.7 | 9.6 / 21.6 / 42.8 |
| distance of neighbouring ticks | 4.2 / 8.3 / 15.1 pt | 3.7 / 7.0 / 12.2 | 7.3 / 13.8 / 24.1 |
| dial, width at pitch 1.2, distance 1.2 r | 39.9 / 57.8 / 146.3 pt | 18.4 / 26.7 / 67.6 | 36.3 / 52.6 / 133.1 |

- **No slot sector reaches 44 × 44 points in any view** (0 of 881). On the phone all 1,288 pairs of slot centres on one
  dial are nearer than 44 points, and no dial has both sides at 44.
- So the picture cannot carry the edit. The slot strip (FR-R03G1906-004) does, with real 44-point buttons; the longest
  loop of the curriculum needs 5 × 44 = 220 points, the rules' limit of 8 needs 352, so one row without gaps fits 390
  points. The shared panel row's gaps of 6 points would make 394, and the panel's own padding leaves 366,
  so the strip's cells touch.
- Edits: 1 … 9 in the stored witnesses, 366 in total; the longest is pt-100 with 9. Budgets are 5 … 11, at least 2 above
  the witness. A run of edits is therefore at most 11 long; undo must go back over all of them and over restarts (the
  shared history has no cap).

## Clarifications

### Session 2026-12-27

The lead decided these under the owner's standing delegation (CLAUDE.md rule 7).

- Q1: Where is a slot toggled? → A: Only on the slot strip, by key or by assistive action. A tap in the picture selects
  and reads, never edits. Every slot is a true 44-point target, and a missed tap cannot spend an edit.
  - Rejected: one tap on the dial's sector (median 7.2 × 2.7 points on the phone [M]; a near miss toggles the neighbour
    or another pendulum); a second tap on the selected sector (same target size, and an accidental double tap spends an
    edit).
- Q2: Along which direction does the scrub run? → A: Screen +x is later, 24 points per tick, whatever the camera shows.
  At the authored view later ticks do lie to the right (dx 17 … 93 points on the phone [M]), and the longest scrub is
  288 points (horizon 12 [M]).
  - Rejected: travel along the projected time axis: a tick is only 4 … 15 points long there [M], the axis reverses when
    the player orbits behind the machine, and the shared flow would need a third travel form.
- Q3: How does the picture follow a fast scrub? → A: The wanted tick is shown at once in words (cursor readout and
  strip). The picture plays a step when the wanted tick is one away and cuts to it when it is farther. A step that has
  begun is finished first.
  - Rejected: play every step in between (12 ticks take 192 … 240 frames, 3.2 … 4.0 s [M]); always cut (loses the
    reversible motion of R03-G19-05).
- Q4: How long does the picture rest before a step the other way? → A: 6 frames as the candidate, fixed only after this
  game's own count: a model search over all its steps, then the simulator. If any sequence shows more than 3 flashes,
  the rest grows; the bound never does. (At plan the model confirmed 6 for building: no searched case is above 3
  flashes. The worst step is pt-013 from its start schedule, ticks 1 to 2: 4 flashes without a rest at 16 frames per
  step [M]. The simulator still decides.)
  - Rejected: no rest, because R03-G19-05's count of 1 flash [L] covers a single 60-frame window of one step pair;
    Time-Lock Labyrinth shows 4 flashes without a rest and 3 with 6 frames [L].
- Q5: Is the pacer one shared type or two, and who builds what? → A: Two layers in VisualCore. `DrawnStatePacer`, built
  by R03-G18-06, holds the 10 frames between two changes and the latest wanted state. `TickPacer`, built by this gate,
  holds one `DrawnStatePacer` for its cuts and adds what only games with a time axis need: steps and the rest before an
  opposite step. R03-G20-06 and R03-G21-06 have received the same rule and adopt it. A frame index that goes backwards
  never draws at once in either layer.
  - Rejected: one type for both, because games without ticks would carry step lengths and rests they never use; two
    independent types, because the 10-frame rule would exist twice; a private copy here, lifted later (two migrations).

### Amended at plan, 2026-12-27

Rulings of the lead on the plan, and faults found in the sibling gate R03-G17-06. Each statement is corrected in place.

| Where | Before | Now |
|---|---|---|
| Q4, FR-006, SC-006 | rest 6 as a candidate; steps of the targets only | rest 6 for building; target **and start** schedules; five named simulator cases |
| Q5, FR-006 | silent on a frame index that goes backwards | it never draws at once; a running step ends, the count starts afresh |
| FR-006 | pacing of tick, edit and level changes | the highlight is part of the picture, so its changes are paced too |
| edge case "refused drawing request" | not counted by the pacer | counted, and not repeated |
| US1, FR-004, Lift candidates | the strip over the panel row, or in the game | `PuzzleSlotStrip` in VisualCoreUI with touching cells; R03-G20-06 adopts it |
| US3 scenario 1 | a bob in front of echoes in the authored view | no clear case in the authored view on 390 × 844 [M]; a named orbited view |
| US3 scenario 2 | the reading *is* `describe` | it agrees with `describe` in every fact |
| US2, FR-005, edge cases, SC-001 | silent on a command during a drag | the command ends the drag first; the rest of the touch does nothing |
| FR-009, FR-010 | silent on announcements and on activate | a command that selects reads like a tap; activate is defined per element |
| FR-010 | "Reset view" as an element | a container action; a hidden object has no element |
| FR-002, SC-001, SC-002, SC-004, SC-007 | window or camera partly unnamed | named |
| SC-005, US5 | refusal cases without levels | each names a level where it can happen |
| FR-006, Assumptions | at most 60 frame numbers a second as a rule only | also an assumption of the 10 frames, handed to R03-G19-10 |
| Input schema | six settings of this game | three come from the shared settings of R03-G17-06 |

### Corrected at checklist, 2026-12-27

Findings of the independent reader (`checklists/interaction.md`). Each statement is corrected in place.

| Finding | Where | Before | Now |
|---|---|---|---|
| F1, F2 | edge case "A command during a touch" | a tap "still waiting for its double tap" was ended too | no such state exists; only a touch with a finger down is ended, through the shared `endForCommand()` |
| F3 | FR-005 | silent on a scrub let go at its first tick | it ends, keeps its tick and announces nothing |
| F4 | SC-001 | scrub "to the last tick and back" | to tick 0 and back; the four levels start at their last tick |
| F6 | edge cases | silent on the change of level in the drawing | the old level stays until its successor's cut is answered |
| F7 | FR-004 | locked press refused locally at any time | only while play is open; after the end the rules answer |
| F8, F9 | edge cases | a press held long "is a tap"; a resize reframes at once | a press over 0.3 s does nothing; the orbit is reframed when no finger is down |
| F10 | SC-005 | "20 of 20" although an orbit has no key | the substitute of each gesture without a key is named |
| F11, F12 | FR-006, SC-006 | selection, gain, level and first state unpaced in the tests | all in the host series; camera moves named as not paced |
| F13 | SC-003 | no test for "Earlier" and "Later" | hosted in the game's own simulator test |
| F14 | FR-008, SC-007 | "no selection" alone was the condition of byte equality | also no camera set, 256 × 256 |
| F16 | Assumptions | silent | the shared solved text names undo and restart, which the rules refuse then; this game uses "Solved — this level is finished" |
| F20 | input schema, SC-007 | `highlightGain` 0.5 | 0.2: at 0.5 bob and tag already reach the cap, so 0.8 adds nothing [M] |

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Hold or free a slot (Priority: P1)

The player taps a pendulum, sees its loop as a row of large buttons, and taps a slot. The pendulum is now held in that
slot (or freed), and its echoes, its dial and the verdict show the new future at once.

**Why this priority**: the toggle is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of a scene tap and a strip press on a compiled level gives a known action list
and final fingerprint.

**Acceptance Scenarios**:

1. **Given** pt-001 at its start (one free pendulum, loop 2), **When** pendulum 0 is tapped and slot 0 is pressed on the
   strip, **Then** exactly one `.toggle(pendulum: "p0", slot: 0, tick:)` is sent, one edit is spent, and the shown
   schedule is `PendulumTimeglassRun.applied` of the old one.
2. **Given** that state, **When** slot 0 is pressed again, **Then** a second toggle is sent, the slot is free again and
   two edits are spent; **When** Undo is used instead, **Then** the slot is free and the edit is given back.
3. **Given** any picture and any selection, **When** a dial, pendulum, echo, mark or the bed is tapped, **Then** no
   action is sent.
4. **Given** the shown tick t before a toggle, **When** the toggle is accepted, **Then** the shown tick stays t.

---

### User Story 2 - Scrub time (Priority: P1)

The player slides a finger over the bed of echoes. The cursor follows tick by tick, the pendulums swing forward and
back, and the readout names the tick, the slot and where every bob stands.

**Why this priority**: the puzzle is about a future moment; the player must be able to look at it. The catalog names an
"ambiguous rewind interface" as this family's risk.

**Independent test**: host transcripts of drags give the expected shown ticks, no action and an unchanged fingerprint.

**Acceptance Scenarios**:

1. **Given** the shown tick 2 of a level with horizon 5, **When** the finger goes down on the bed of echoes and moves
   48 points to the right, **Then** the shown tick is 4; back to the start, it is 2; no action is sent.
2. **Given** that drag, **When** it goes on past the end, **Then** the shown tick stays 5; to the left it stops at 0.
3. **Given** a scrub in progress, **When** a second finger lands or the system cancels the touch, **Then** the shown
   tick returns to the one before the scrub.
   - **When** a key, a strip button or an accessibility command arrives instead, **Then** the scrub is discarded in the
     same way, the command runs from the tick before the scrub, and moving or lifting the finger afterwards changes no
     tick, no selection and no play.
4. **Given** a solved or impossible level, **When** the bed is scrubbed, **Then** the scrub works as before, so the
   player can look at the result.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap selects and reads the part nearest the viewer under the finger: a pendulum, a dial, one echo or a mark. A drag
that starts anywhere but on the bed of echoes orbits the camera within limits; a pinch zooms within limits; a double tap
on empty space or "Reset view" returns to the authored view.

**Why this priority**: bobs, echoes and marks overlap in the picture; reading the right one is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** pt-049 at its start with tick 1 shown, a 390 × 844 window and the camera at yaw 0, pitch 0.20 and the
   authored distance, where bob 0 stands in front of the echo of pendulum 0 at tick 1 [M], **When** the touch lands on
   the bob's centre, **Then** pendulum 0 is selected and read, and no echo is; the wanted tick stays 1.
   - In the authored view on that window a bob's rim at most touches an echo's centre (start schedules, all levels and
     ticks [M]), so a clear case needs an orbit.
2. **Given** pt-041 at its start in the authored view on 390 × 844, **When** the echo of pendulum 0 at tick 4 is tapped
   at its centre, **Then** pendulum 0 is selected, tick 4 is shown, and the reading agrees with
   `PendulumTimeglassRun.describe(_:_:tick:)` of tick 4 in every fact: positions, marks, held or free, contact.
3. **Given** a drag from empty space, a dial, a pendulum or a mark, **When** it moves, **Then** yaw and pitch change at
   π/600 rad per point within the limits; the play fingerprint and the shown tick never change.
4. **Given** any selection, **When** empty space is tapped, **Then** the selection clears and the strip closes.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every pendulum, slot and tick, toggles slots and
uses undo, redo, restart, check and reset view, with the same actions and costs as touch.

**Why this priority**: the app's accessibility promise; every experience is fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the same
action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected pendulum with slot s chosen, **When** Return is pressed, **Then** one toggle of slot s is sent
   and the pendulum's new reading is announced.
2. **Given** VoiceOver on a pendulum's element, **When** the user swipes up or down, **Then** the chosen slot moves by
   one and is read as held or free, free of charge; the element's action "Hold or free slot s" sends the toggle.
3. **Given** VoiceOver on the time element, **When** the user swipes up or down, **Then** the shown tick moves by one
   and is read.
4. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching action is chosen), **Then** undo,
   redo, restart or commit is sent once at the current action tick.

---

### User Story 5 - Clear answers and a calm picture (Priority: P2)

When the rules refuse an action, the player sees the cue and hears why, and nothing changes. However fast the player
scrubs, edits or switches direction, the picture never flashes; with Reduce Motion it never swings.

**Why this priority**: refusals and frantic input are rare, but a refusal must never look like a broken control, and
flashing is a safety matter.

**Independent test**: one transcript per refusal reason surfaces its cue and text with an unchanged fingerprint; host
schedules and simulator frames of the fastest input sequences keep the flash rules.

**Acceptance Scenarios**:

1. **Given** pt-021 with its locked pendulum 1 selected, **When** a slot is pressed on its strip, **Then**
   `lockPendulum` and "Pendulum k is locked" are given once, no toggle is accepted and no edit is spent.
2. **Given** pt-003 (budget 5) after five accepted toggles, **When** a slot is pressed, **Then** the rules refuse with
   `budgetExhausted`; `flashBudget` and the shared no-moves text are given.
3. **Given** Reduce Motion and a finger that alternates between two ticks at every event, **When** 180 frames pass,
   **Then** any two changes of the picture are at least 10 frames apart and the last wanted tick is shown at rest.
4. **Given** Reduce Motion off and the same finger, **When** a step ends and the other direction is wanted, **Then** the
   opposite step starts only after the chosen rest (Q4).
5. **Given** Increase Contrast, **When** a pendulum is selected, **Then** its highlight uses the stronger gain and its
   strip shows held slots by shape and word, not by colour alone.

---

### Edge Cases

- **Tick and slot.** The step into tick t uses slot (t − 1) mod L. Toggling the slot shown under the cursor at tick t
  (slot t mod L) changes echo t + 1, not echo t. The readout names the slot that acts next; the strip marks it.
- **One toggle, many ticks.** A slot acts once per loop. In 202 of the 347 slots of the curriculum it acts at least
  twice within the horizon [M], so several echoes change shape at one toggle.
- **At the last tick** no slot acts next; the strip marks none.
- **A shared position after the synced tick.** In pt-049 the target synchronizes at tick 7, and at tick 8 both bobs
  stand on position 4. The verdict stays synced; the reading of tick 8 states the shared position only as that tick's
  fact.
- **Two bobs swap places.** A contact lies between two ticks (pt-058 at its start, ticks 0 to 1). The reading of tick 1
  says "swap places"; during the step the bobs pass each other as R03-G19-05 draws them.
- **Second finger or system cancel during a scrub.** The shown tick returns; no action was pending.
- **A command during a touch** (key, strip button, accessibility; a second hand or a keyboard makes it possible).
  - The command first ends what the touch holds (shared `endForCommand()`, R03-G17-06): a scrub is discarded, a press
    selects nothing when it is lifted. Until all fingers are up the touch changes no tick, selection or play. Then the
    command runs.
  - A tap acts when it is lifted, so no tap waits for a second one. A second tap on empty space after a command can at
    most reset the view. (Corrected at checklist, 2026-12-27: F2.)
  - An orbit or pinch that has begun may go on: it only moves the camera.
- **A press on the bed that never moves 10 points** and is lifted within 0.3 s is a tap: it reads the echo or, beside
  one, goes to the nearest tick. Held longer it does nothing. A drag's touch-down never jumps to the tick under it.
- **A scrub let go at the tick it began on.** It ends there: the tick stays, nothing is announced, nothing is pending.
- **The next level.** The picture of the old level stays until the pacer answers the cut to the new one. In that frame
  the new drawing, snapshot, present and play go to the input view together. Until then a touch meets the old level.
- **Tap during a moving step.** The pick uses the picture as drawn: bobs, cursor and pointers at the present position of
  the step; everything else does not move.
- **A tap within 22 points of several dials.** On the phone neighbouring dials are a median 15.8 points apart [M]. A
  surface hit wins; without one, the nearest piece on the screen. The selection is shown and read, and Tab, the strip's
  header or zoom reach the neighbour. No edit is at risk.
- **Edits faster than the picture.** Each accepted toggle changes the play at once. The picture shows the newest state
  at the next allowed frame; states in between may never be drawn.
- **An edit during a step.** The step is finished in the old schedule or cut, never blended between two schedules.
- **Selection of a pendulum the next level does not have.** The selection clears; the shown tick becomes that level's
  `focusTick`.
- **A part whose codes failed** is picked only as a whole: a dial gives its pendulum without a slot. Strip, keys and
  VoiceOver still reach every slot.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates. The orbit is reframed
  when no finger is down, at the latest at the next touch-down.
- **The frame index goes backwards** (a presenter that starts again). Nothing is drawn at once. At rest the picture
  stays. A running step counts as finished: its end tick is shown, one jump in its own direction. From that frame the
  next cut waits the full `cutGap`, and the next step the longer of `turnRest` and `cutGap`, whatever its direction.
  The same index again means that no time has passed.
- **The camera nearer than the first view** (corrected at implement, 2026-12-27). A step seen from there is not safe, so
  every change is a cut until the camera is back at that distance or farther, or "Reset view" is used. Turning alone
  changes nothing. A step that runs when the camera comes nearer is played to its end. A turned view keeps its distance
  when the window goes upright; it is then nearer than that window's first view, and only cuts follow until the reset.
- **Lit drawing fell back to unlit.** No highlight is drawn and every change is a cut. Strip and readings are unchanged.
- **A refused drawing request** keeps the picture. The pacer counts it as a change and does not repeat it, so the next
  change waits at most one gap longer than it must.
- **Stale tick.** The action tick is the presenter's counter, not the shown tick. An action that is not above the last
  accepted one is refused (`staleTick`), never retried and not announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1906-001**: A pure, host-testable controller MUST turn pointer events, strip presses, key commands and
  accessibility commands, with the touch-down snapshot, into Pendulum Timeglass actions, a wanted tick, camera changes,
  selection, cues and announcements, with no screen. It is built on the shared twist-control flow.
- **FR-R03G1906-002**: A touch-down MUST pick at most one part through the shared picker, on the picture as drawn and
  with the camera and window it is drawn with. The nearest hit in depth wins.
  - Pickables: each dial split by its part codes into slots and badge; each pendulum as a whole; each echo by the ticks
    of `TimeglassPartCodes.echoTick(z:)`; each mark by its code; and one flat, undrawn time field over the bed of
    echoes, from half a tick before echo 0 to half a tick behind echo H, across the line's width.
  - Bed, beam, window rails and verdict are not pickables, so they never hide a dial's touch radius; a drag from them
    outside the time field orbits.
  - With no surface hit, the shared fallback takes the nearest piece within 22 points. The time field never wins this
    fallback; otherwise a drag that starts beside the bed would scrub instead of orbit.
- **FR-R03G1906-003**: A tap MUST select and announce and MUST send no action.
  - A pendulum, its badge or its mark selects pendulum k. A slot sector also chooses slot s. An echo selects pendulum k
    and makes its tick the wanted tick. The time field makes the nearest tick the wanted tick and keeps the selection.
    Empty space clears the selection.
  - Readings MUST agree with `PendulumTimeglassRun.describe` and `readout`, name pendulums by number, and never depend
    on colour. A double tap on empty space resets the view.
- **FR-R03G1906-004**: While a pendulum is selected, a slot strip MUST show one button per slot, 0 … L − 1, each at
  least 44 by 44 points and at least 44 points from its neighbours' centres, in one row up to L = 8 at the default text
  size.
  - A button shows the slot number, "held" or "free" by shape and word, a "next" mark on the slot that acts next, and
    the focus frame on the chosen slot.
  - A press MUST send exactly one `.toggle(pendulum: "p<k>", slot: s, tick:)`. On a locked pendulum it MUST send nothing
    and give the cue and text of the rules' refusal while play is open. After the end every toggle, a locked one too, is
    sent and refused by the rules as `levelEnded`, which they check first.
  - The strip is the shared `PuzzleSlotStrip` of VisualCoreUI. Its cells touch: eight need 352 of the 366 points the
    panel leaves on a 390-point window. On a narrower window it takes a second row.
  - Beside the slots, "Earlier" and "Later" change the wanted tick by one, so no tick needs a target below 44 points.
    They stand in a second row with the pendulum's name.
- **FR-R03G1906-005**: A drag from the time field or an echo MUST scrub: screen +x is later, `stepTravel` points per
  tick, the wanted tick clamped to 0 … H. A scrub is free, sends no action, works after the level ended, and returns to
  its first tick when discarded. A command during a scrub discards it, then runs; the rest of that touch changes nothing
  but, at most, the camera. When the last finger lifts, the scrub ends and its tick stays, also at 0 steps.
- **FR-R03G1906-006**: Every change of the picture MUST go through one frame-indexed pacer.
  - The picture is level, schedule, tick, selection and highlight gain together. A change of the highlight is a cut.
  - The first state is drawn at once and starts the count. Orbit, pinch and "Reset view" are not paced and are no cuts;
    they answer the finger directly.
  - Wanted tick one away and nothing else changed: a step of `transitionLength` frames (16 … 20) through
    `setTransition`. Farther, after an edit, an undo or a level change, under Reduce Motion, or while the camera is
    nearer than the first view of the window: a cut. A step that has begun is finished first.
  - The camera counts because steps seen from nearer flash too often: up to 5 flashes at 1.2 radii [M]. With cuts only,
    10 frames apart, 60 frames hold at most 6 changes of state, 3 flashes, at any angle (corrected at implement,
    2026-12-27).
  - At least 10 frames lie between two cuts and between a step's last frame and a cut, whatever causes them. An opposite
    step, and any step after a cut, starts after at least `turnRest` frames.
  - The newest wanted state wins. The frame index advances at most 60 times a second and is supplied by the caller.
  - A frame index that goes backwards never draws at once (§Edge Cases).
  - `turnRest` is 6 for building; the simulator series of SC-R03G1906-006 decide whether it stays.
- **FR-R03G1906-007**: Any other drag MUST orbit the bounded camera at π/600 rad per point, a pinch MUST change the
  distance within the limits, and "Reset view" MUST restore the authored view. Camera changes never change play state,
  shown tick or selection. The lit drawing gains a settable camera whose nil keeps the R03-G19-05 picture bit for bit.
- **FR-R03G1906-008**: The drawing MUST show the selected pendulum with the shared highlight: its dial, with the chosen
  slot, and its rod, bob and tag.
  - Under Increase Contrast the gain MUST rise from `highlightGain` to `contrastGain`, and the strip MUST outline held
    slots. Selection is always also given in words.
  - A frame with no selection, no camera set and the same size is bit-identical to the R03-G19-05 picture. Selection,
    chosen slot, shown tick and camera are never persisted.
- **FR-R03G1906-009**: A keyboard map MUST give the same actions as touch for the same intent:
  - Tab and Shift-Tab: next or previous pendulum, locked ones included (wrapping); ↑ and ↓: next or previous slot of the
    selected pendulum (wrapping); Return: hold or free the chosen slot;
  - → and ←: one tick later or earlier; Shift-→ and Shift-←: last or first tick (a cut);
  - Escape: clear; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check; 0: reset view.
  - ↑, ↓ or Return with nothing selected send nothing and announce "Select a pendulum first".
  - Tab and Shift-Tab announce the same reading as a tap on that pendulum. ↑ and ↓ announce the chosen slot as held or
    free; a tick key announces the reading of the new tick, as a tap on an echo does.
- **FR-R03G1906-010**: Accessibility MUST expose one adjustable element per pendulum, one adjustable time element and
  the strip's own buttons while it is open. "Reset view" is a custom action of the scene container, offered while the
  camera is moved; it is no element.
  - Pendulum: label "Pendulum k", value its reading and the chosen slot; adjust moves the chosen slot; actions "Hold or
    free slot s", Undo, Redo, Restart, Check. Locked pendulums have the same element; the action gives the lock text.
    - Activate (double tap) selects the pendulum and announces its reading exactly as a tap does; it sends no action.
      Adjusting a pendulum that is not selected selects it first, at slot 0. Focus alone selects nothing.
  - Time: label "Time", value the reading of the shown tick; adjust moves it by one. Activate announces that reading
    again and changes nothing.
  - A strip button's activate is its press.
  - An object whose projection lies outside the view has no element until the camera brings it back. Keys, the strip and
    "Reset view" still reach everything.
  - At most 4 pendulum elements and 1 time element; frames come from the shared projection of their own vertices.
- **FR-R03G1906-011**: Every refused action MUST surface its cue and the text of the fixed table (§Replay, invalid
  actions, UI and limits), leave the play state unchanged, and never be retried. The same intent MUST cost the same
  whatever the input method: one edit per accepted toggle, nothing for anything else.
- **FR-R03G1906-012**: Pointer, strip, keyboard and accessibility transcripts MUST replay deterministically to the same
  action list, fingerprint, shown tick and `PendulumTimeglassReplay` digest, on the host and on the iOS 27.2 simulator
  (iOS 26.5 at X-R03-G19).
  - Every piece another game would copy MUST live in VisualCore with `///` docs, an API baseline update and host tests;
    the reference regression MUST pass when VisualCore changes.
  - Real GL stills of a selection, a chosen slot and a scrubbed tick MUST be captured offscreen for three levels and
    stored as PNG with their SHA-256. They are code-only procedural renderer output, never mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of screen x per tick | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | emission added to the selection, factor of its role colour | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.2 (F20; to be measured) |
| `contrastGain` | the same under Increase Contrast | `highlightGain` … 1.0 | 0.8 (to be measured) |
| `turnRest` | frames before an opposite step | 6 … 60 | 6 (after the count, Q4) |
| `cutGap` | frames between two cuts | 10 … 60 | 10 |

The first three are the shared `TwistInputSettings` that R03-G17-06 lifts; the last three belong to this game.
Invalid values are refused with reason code `r3-g19.input`. The lower ends of the two pacing ranges are the handed-over
rules, so no setting can go below them.

Fixed values, not settings: the camera rate (π/600 rad per point); drag start 10 points and double-tap interval 0.3 s
(shared recognizers); the strip's 44 points; the direction +x = later.

### Key Entities

- **PointerEvent** (shared, unchanged): phase, pointer id, location in points, timestamp.
- **Timeglass control**: a pendulum k, a slot (k, s), an echo (k, t), a mark k or the time field.
- **Selection**: a pendulum with one chosen slot, or nothing.
- **Wanted tick and shown tick**: the tick the input asks for, and the tick or step the picture is at. Neither is part
  of the play, its fingerprint or its action ticks.
- **Tick pacer** (shared piece over R03-G18-06's `DrawnStatePacer`): current picture, wanted state, frame of the last
  change; gives per frame
  "hold", "cut to" or "frame j of the step from a to b".
- **Interaction output**: actions to apply, wanted tick, camera, selection, cues and announcements.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1906-001**: 20 of 20 scripted touch transcripts give exactly the expected action lists, shown ticks and final
  fingerprints on the host and on iOS 27.2: four levels (pt-001, pt-021, pt-041, pt-081) × five gestures (select and
  toggle; toggle and undo; scrub to tick 0 and back; scrub discarded by a second finger; orbit then toggle).
  Window 390 × 844; each starts in the authored view at the level's start with its `focusTick` shown.
  - On all four levels that is the last tick, H, so a scrub has room only to the left. A scrub to tick 0 takes 24 H
    points (up to 240 here), in one stroke or several inside the window. The discarded scrub is at least 2 ticks to the
    left when the second finger lands. (Corrected at checklist, 2026-12-27: F4.)
  - The stored witnesses of the four levels, played through the strip, end solved.
  - One more transcript on pt-041 gives a key, a strip press and an accessibility command, each during a scrub: each
    time the tick returns first, then exactly the command's result follows, and lifting the finger adds nothing.
- **SC-R03G1906-002**: On three levels (pt-001, pt-049, pt-081), at their start with `focusTick` shown, in the authored
  view on a 390 × 844 window, 100 % of 64 fixture points per level (the 8 × 8 lattice
  of cell centres over the screen rectangle of the projected scene box) pick what an independent ray test
  names: the nearest surface, else the nearest piece but the time field within 22 points, else nothing. No tap
  in 192 sends an action. The orbited case of US3 scenario 1 and a drag that starts 20 points beside the field are
  tested on the same window.
- **SC-R03G1906-003**: For every loop length 2 … 8 at 390 points width and the default text size, every slot button and
  both tick buttons are at least 44 × 44 points and do not overlap (the slots in the shared strip's test, slots and tick
  buttons together in the game's own, both hosted at 366 points). Every slot of every level (881 in the curriculum) is
  reachable by strip and by key. No action has a target below 44 points as its only way.
- **SC-R03G1906-004**: Camera transcripts on pt-041 (390 × 844 and 844 × 390, from the authored view) keep yaw, pitch
  and distance within the limits for every event, a reset returns the authored view exactly, and no camera or scrub
  transcript changes the fingerprint.
- **SC-R03G1906-005**: Keyboard and accessibility transcripts of the intents of SC-001 give identical action lists and
  edit counts (20 of 20 each). A gesture without a key has a named substitute: an orbit is "Reset view" (key 0), and a
  scrub discarded by a second finger is the same number of tick moves and back. A transcript of 10 cases covers all
  eight refusal reasons, `levelEnded` on a solved and on an impossible play, and the locked strip press: 10 of 10 give
  their cue and text and an unchanged fingerprint.

  | Case | Level and state |
  |---|---|
  | `levelEnded`, solved | pt-001 after its witness and an accepted Check |
  | `levelEnded`, impossible | the fixture `r03-g19-cx-swap` after Check |
  | `staleTick` | pt-001, the tick of the last accepted action again |
  | `unknownPendulum` | pt-001 (one pendulum), a raw toggle of "p1" |
  | `badSlot` | pt-001 (loop 2), a raw toggle of slot 2 |
  | `lockedPendulum` | pt-021 (pendulum 1 locked), a raw toggle of "p1" |
  | locked strip press | pt-021, pendulum 1 selected |
  | `budgetExhausted` | pt-003 (budget 5) after five toggles of slot 0 |
  | `nothingToUndo`, `nothingToRedo` | pt-001 at its start |

  "Raw" cases cannot come from the input itself. The test gives the action to the play and its refusal to the
  controller, so that the text table is covered as well.
- **SC-R03G1906-006**: Calm picture.
  - Host, exact: under the fastest legal input (a new wanted state at every frame, 180 frames; alternating ticks,
    alternating edits, both mixed, with and without Reduce Motion) no two cuts are less than 10 frames apart, no
    opposite step starts before `turnRest`, and the last wanted state is reached. The same holds for alternating
    selections, for selections mixed with ticks, for a change of gain and for a change of level (F11), and the first
    state is drawn on the first frame.
    A frame index that falls back, once and again and again, never draws at once and keeps the rests.
  - Model, before the pace is chosen: all steps of the 100 targets and of the 100 start schedules to and fro, with 0, 2,
    4, 6 and 8 resting frames; the result is recorded in research.md.
  - Simulator, iOS 27.2: 180 frames at 128 × 128 in the authored view through the pacer, with and without Reduce Motion,
    in five cases: pt-033 target, ticks 2 and 3; pt-013 start, ticks 1 and 2; pt-032 target, ticks 1 and 2; pt-053
    target at tick 1 with slot 0 of pendulum 1 toggled; pt-013 target at tick 2 with slot 0 of pendulum 0 toggled. No
    8 × 8 region flashes more than 3
    times in any 60-frame window (shared `FlashCounter`), and the largest region change is printed
    and, over the five cases together, at least 0.1.
    Three more cases, the worst orders of wishes after a toggle found by the model (research D15), keep the same bound.
    So do two cases nearer than the first view (corrected at implement, 2026-12-27): pt-011 start, ticks 2, 1, 0, 1,
    2 at 1.2 radii, and pt-032 target with slot 0 of pendulum 0 selected, ticks 2, 1, 2, 3 at 1.53. Each is drawn near
    from the first frame, where only cuts come, and once with the camera coming nearer inside a running step.
- **SC-R03G1906-007**: In the authored view at the size of the recorded stills, on the levels of SC-008, the highlight
  matches its CPU twin within 2/255 on iOS 27.2 and raises the mean encoded luminance of each selected part (chosen
  slot, rest of the dial, badge, rod, bob, tag; each with at least 8 visible pixels)
  by at least 0.05 over the unselected
  still, and by more under Increase Contrast. An unselected part keeps the caps and glow rules of R03-G19-05, and a
  selected part stays at or below 0.40 linear luminance, under the glow threshold 0.55 (A2: above the soft start 0.275,
  so it may glow by at most 3.6 % of its light). With nothing selected, no camera set and 256 × 256 pixels the five
  R03-G19-05 stills are byte-identical to their `SHA256SUMS`.
  - Predicted for the three levels [M]: at 0.2 every part of pendulum 0 gains 0.055 … 0.18. The
    badges of the other pendulums gain 0.041 … 0.045, but at still size they show at most 3 pixels, so they only have
    to rise (corrected at implement, 2026-12-27). At `contrastGain` 0.8 each gains more; at 0.5 bob and tag stand at the
    0.40 cap and 0.8 adds nothing.
- **SC-R03G1906-008**: A transcript replayed twice, and on host and iOS 27.2, gives the same action list, fingerprint
  and replay digest; the digest of the fixture transcripts is pinned. Nine stills (three levels pt-001, pt-041, pt-081 ×
  selection, chosen slot, scrubbed tick) are stored with their SHA-256 under
  `docs/apps/pendulum-timeglass/stills-input/ios27/`; iOS 26.5 and the comparison (at most 2/255) follow at X-R03-G19.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps, caller ticks and the caller's frame index.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 fragments, with no extension, added
  as extra program variants so the recorded base sources stay byte-identical. Dial and pendulum programs declare 19 and
  16 uniform vectors today (asserted limit 32); the variants are counted by the same rule and test.
- **Memory.** One snapshot reference, one flow, one orbit and one pacer: under 1 MB (to be measured). The pickables of
  the largest level are cut once per snapshot; the scene cache keeps its 256 parts.
- **Performance.** At most one pick per touch-down. Work per moved event is O(1) besides the reading; a toggle compiles
  one cached snapshot. At most one picture change per allowed frame, so fast input cannot queue work.
  - Pickables: at most 20 slots, 44 echoes, 4 badges, 4 pendulums, 4 marks and the time field in the curriculum, 77 in
    total as a sum of per-kind maxima [M]; under the rules at most 32 + 484 + 4 + 4 + 4 + 1 = 529, within the picker's
    4,096.
  - Latency and feel are measured only on devices after ImplementationLock-100.
- **Short tests.** Transcripts and 180-frame series only; no soak or long replay; no wall-clock assertion on CI.
- **Originality and licensing.** Code and shader change are written for this app; no third-party library, asset or
  texture.
- **Privacy, no ads.** No input is recorded, logged or sent. No analytics, ad SDK or tracking identifier. Texts are
  English strings in a fixed table, localized later with the app's strings.
- **Quality tiers.** `qualityTiers` equal to the number of rows of the look table (four) belongs to the first gate that
  brings `PendulumTimeglassExperienceCore`. This gate brings none. By Color Vaults' precedent (its core came with
  R03-G16-08, commit `d0aad615d`) that is **R03-G19-08**, which also adds the equality test.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G19-01 actions. A game is replayed from its action list, never from pointer
  events or shown ticks. Pointer transcripts are fixtures that prove the mapping. State snapshots and hashes stay those
  of R03-G19-02.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. It never changes
  state locally. This gate delivers cue names; the later screen draws them with the shared presentation (R03-G19-07 …
  10): `shakePendulum`, `lockPendulum`, `flashBudget`.
- **Refusal table** (shared `SceneAnnouncements` wherever one fits):

| Reason | Cue | Text |
|---|---|---|
| `levelEnded` | `none` | `SceneAnnouncements.finished`, "Solved — this level is finished", for a solved play; "No schedule synchronizes this machine" for an impossible one |
| `staleTick` | `none` | nothing |
| `unknownPendulum`, `badSlot` | `shakePendulum` | the shared not-possible text |
| `lockedPendulum` | `lockPendulum` | "Pendulum k is locked" |
| `budgetExhausted` | `flashBudget` | the shared no-moves text |
| `nothingToUndo`, `nothingToRedo` | `none` | the shared texts |

- **After an accepted action.**
  - After a toggle: "Slot s held" or "Slot s free", then the pendulum's reading.
  - After undo, redo or restart: the selected pendulum's reading, or "Undone", "Redone", "Restarted" with none.
  - After a commit: solved gives "Solved — this level is finished"; contact gives "Not solved yet — pendulums a and b
    share a
    position at tick t" or "… swap places at tick t"; unsynced gives "Not solved yet — no tick of the window has every
    bob on its mark"; impossible gives the text above. A contact also makes its tick the wanted tick.
- **UI.** This gate supplies the slot strip with its two tick buttons and the scene. The edit counter, Undo, Redo,
  Restart and Check buttons belong to the later screen. At accessibility text sizes the strip stacks through the shared
  panel row.
- **Limits.** At most 2 pointers; one action per press, key or adjustment; rules' limits: 1 … 4 pendulums, loop 2 … 8,
  horizon 1 … 120, budget 1 … 40. At horizon 120 a scrub needs several strokes; Shift-arrows and a tap jump.

## Counterexamples (real cases the interaction must catch)

1. **The neighbour's slot.** In pt-081 (4 pendulums, loop 4) a dial is 13.6 × 5.0 points on the phone, and each of its
   16 slots has another slot's centre within 44 points [M]. If a tap in the picture toggled, a finger one point off
   would hold the wrong slot or the wrong pendulum and spend an edit of 11. A tap must only select; the edit must come
   from a 44-point button (SC-002, SC-003).
2. **The slot under the cursor is not the slot of this echo.** In pt-033 (loop 3) at tick 3 the slot that acts next is
   0; the echo of tick 3 was made by slot 2. An interface that took "tick mod L" for the slot of the tapped echo would
   toggle slot 0, which acts into ticks 1 and 4, instead of slot 2, which acts into tick 3. The reading of an echo must
   therefore say how it was reached ("tick 3, reached by slot 2, next slot 0"), and the strip must mark as next only the
   slot that acts next (SC-001, SC-002).
3. **The frantic finger.** Under Reduce Motion every tick change is a cut. A finger trembling across a step boundary can
   ask for a change at every frame: 60 changes, 30 flashes a second. With a cut every 10 frames 60 frames hold 6
   changes, 3 flashes, the most that is allowed; at 9 frames there are 7, one short of a fourth flash. With motion on,
   opposite steps without a rest reach 4 flashes in the sister game [L]. R03-G19-05's test covers one 60-frame window
   only (SC-006).

A fourth case guards the readings: in pt-049 a contact-like tick 8 follows the synced tick 7. A check that looked at the
shown tick would refuse a solved machine; only the rules' judgement counts.

## Impossible states

- An action sent by a tap in the picture, a scrub, a camera move, or a change of selection or chosen slot.
- Two actions from one press, key press or adjustment.
- An accepted toggle of a locked pendulum, or an edit spent by a refusal.
- A shown or wanted tick outside 0 … H, or one that is stored in the play, its fingerprint or a save.
- Two cuts less than 10 frames apart, or an opposite step before its rest.
- A step drawn between two ticks that are not adjacent, or blended between two schedules.
- A reading that disagrees with the drawn state or the judgement.
- A camera change that alters fingerprint, tick or selection.
- A strip for no pendulum, or with a slot the loop does not have.

## Lift candidates

- **`TickPacer` (new, in VisualCore, pure, over `DrawnStatePacer`; Q5).** Callers: Pendulum Timeglass (this gate) and
  Time-Lock Labyrinth
  (R03-G20-06, whose hand-over holds the same two numbers); Phase Garden (R03-G21-06) is the third.
  `TickBlend` stays the only blend.
  - Both specifications name `TickPacer`, `TickScrub` and `PuzzleSlotStrip` as adopted from this gate. (Corrected at
    tasks, 2026-12-27: K10.)
- **`TickScrub` (new, small).** The clamp of start tick plus pending steps to 0 … H, the discard and the time field's
  nearest tick. Callers: this gate and R03-G20-06. It has its own file in VisualCoreScenes, because input and drawing do
  not know each other; the nearest tick is `TimeglassPartCodes.echoTick(z:)`.
- **`PuzzleSlotStrip` (new, in VisualCoreUI, with its own touching cells).** Callers: this gate and R03-G20-06, which
  MUST adopt it (its doors have dials of up to 8 slots too). The layout is generic and the texts are passed in. The
  second row uses `PuzzlePanelRow` / `PuzzlePanelButton`.
- No earlier game's code is copied; the plan runs the copy check against Color Vaults and Polar Waveglass.

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the picker, the gesture arbiter, the twist-control flow, the highlight, the panel
  button or the input view;
- adds a second action set beside R03-G19-01's, a second transition rule beside `PendulumTimeglassRun.applied`, or a
  second run or judgement for readings;
- adds a second blend beside `TickBlend` or a second flash counter;
- finds, at plan, that another recorded gate already provides the tick pacer or the strip (then it adopts that piece);
- writes inside the game a piece an earlier game already holds.

On 2026-12-27 R03-G20-06 and R03-G21-06 have a specification but no source, and both adopt this gate's three pieces. No
scrub, pacer or input file exists for this game (source search; corrected at tasks: K10).

## Exit gates

- Host tests: any shared piece; controller, strip, keyboard and accessibility transcripts; readings; picking fixtures;
  refusals; pacer schedules; unchanged digests of earlier games when VisualCore changes.
- The flash model search recorded before `turnRest` is fixed.
- Simulator tests on iOS 27.2, one pass: adapter, transcripts, highlight parity, flash series, strip sizes, stills. The
  same classes run on iOS 26.5 at X-R03-G19.
- ci-local, the reference regression in two chunks when VisualCore changes, API baseline, docs and script tests;
  converge until nothing is appended.
- Evidence: the exit status of each run-check; independent replay proof (the Core replays each fixture's action list to
  the pinned digest); stills as PNG with SHA-256; the source hash (the commit); the simulator result bundle and log;
  later, device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files

- `Packages/VisualCore/Sources/VisualCoreParameters/TickPacer.swift` with
  `Packages/VisualCore/Tests/VisualCoreParametersTests/TickPacerTests.swift`: the shared pacer over `DrawnStatePacer`
  (Q5).
- `Packages/VisualCore/Sources/VisualCoreScenes/TickScrub.swift` and
  `Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleSlotStrip.swift`, each with its tests.
- `PendulumTimeglass/Scene/PendulumTimeglassPicking.swift`: pickables from a snapshot, split by code and tick; the
  field.
- `PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`: the controller, selection, chosen slot, wanted tick.
- `PendulumTimeglass/Scene/PendulumTimeglassInputMap.swift`: keys, accessibility commands, texts, settings.
- `PendulumTimeglass/Experience/PendulumTimeglassInputView.swift`: the thin adapter over the shared input view.
- `PendulumTimeglass/Experience/PendulumTimeglassSlotStrip.swift`: the game's wrapper of the shared strip.
- `PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`, `PendulumTimeglassHighlightTwinTests.swift`
  and `Fixtures/interaction-transcripts.json`.
- `PendulumTimeglass/ExperienceTests/PendulumTimeglassInputTests.swift` and
  `PendulumTimeglassHighlightParityTests.swift`; stills under `docs/apps/pendulum-timeglass/stills-input/ios27/`.
- Edits: `TimeglassShading.swift`, `PendulumTimeglassShaders.swift` and `PendulumTimeglassLitDrawing.swift` (highlight,
  settable camera); `Packages/ExperiencesRound03/Package.swift` (VisualCoreUI, fixture resources); the `docs/api`
  baseline; `docs/automatedtesting.md` and `README.md`.

Paths without a package prefix lie in `Packages/ExperiencesRound03/`. The final cut is the file table of plan.md.

## Assumptions

- The presenter (frame loop, screen and registration) arrives at later gates; this feature supplies the pieces it
  composes and is tested with a scripted frame index.
- The frame index counts at most 60 a second. The 10 frames between two cuts, and every flash count here, are safe only
  then: at 120 a second the same 10 frames would allow 6 flashes. The presenter of R03-G19-10 must keep this, also on
  120 Hz displays.
- The caller supplies action ticks that increase by at least 1 per applied action, and the settings Reduce Motion and
  Increase Contrast.
- Pendulums and slots are named by index from 0, as `PendulumTimeglassRun.describe` does.
- The product intent speaks of three pendulums; the curriculum has 1, 2, 3 and 4 in 20, 40, 24 and 16 levels
  (R03-G19-04), and this feature serves all.
- The impossible play of SC-005 uses the R03-G19-01 fixture `r03-g19-cx-swap` (`certifiedImpossible`), rebuilt in the
  scene tests; the stored curriculum holds no impossible level.
- The shared solved text says "Solved — undo or restart to keep playing", but these rules refuse both after the end.
  This gate therefore uses `SceneAnnouncements.finished` of R03-G18-06 (L3). (F16, 2026-12-27.)
- Rings of pt-061 and badge corners of pt-081 that cannot be read at 256 px are repaired by the clue marks of
  R03-G19-07, not here.
