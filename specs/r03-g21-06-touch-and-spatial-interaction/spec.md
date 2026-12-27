# Feature Specification: R03-G21-06 — Phase Garden: Touch and spatial interaction

**Feature Branch**: `r03-g21-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Clarified 2026-12-27, amended at plan 2026-12-27 (gain, petal ratio, brightness bounds, pickables)
at checklist 2026-12-27 (findings F1 … F22 of checklists/interaction.md) and at analyze 2026-12-27 (A1 … A17, listed
at the end of plan.md)

**Ledger gate**: R03-G21-06 (migration ledger, game feature of experience R03-G21) · FR-R03G2106-###,
SC-R03G2106-###, T-R03G2106-###

**Input**: the archived R03-G21-06 `/speckit-specify` prompt (round3.md, feature section from line 22850, header line
22854) with the canonical overrides of the invocation.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Controls of the design: "Edit events in a short loop to produce a future alignment".
- Math basis: state[k+1] = F(state[k], actions[k]). In this game (R03-G21-01) the edited events are gusts: slot s of the
  loop is calm or blows on one flower. The step from tick t to t + 1 uses slot t mod L, so the whole run follows from
  the loop.

**Source provenance**: the archived specify prompt of R03-G21-06 (`python3 scripts/planning_index.py prompt --feature
R03-G21-06 --stage specify`); the R03-G21 design in `docs/archive/planning/rounds/round3.md` §21 (line 22403);
`docs/catalog/experience-catalog.json` (R03-G21, family "Temporal puzzles", premium; numeric risk "ambiguous rewind
interface"); the committed Phase Garden targets and stored curriculum of R03-G21-01 … 05; the hand-overs of R03-G20-05
and R03-G21-05; the specifications of the sibling gates R03-G17-06, R03-G18-06 and R03-G19-06; the shared code of
VisualCore and VisualCoreRendering read on 2026-12-27 at HEAD `aa810881e`.

**Three kinds of figures**, marked where they appear:
- **[M]**: computed on 2026-12-27 by the Python models of this draft (`input_model.py`, `cases_model.py`,
  `highlight_model.py`, `flash_search.py`). They read the stored curriculum and use the independent rules, layout and
  raster models of R03-G21-05. They predict; the tests measure.
- **[L]**: recorded by an earlier gate (named at the place).
- **To be measured**: everything else about the unbuilt feature. All behaviour below is a proposal until its test ran.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `PhaseGardenScene` and `PhaseGardenExperience` targets of
    `Packages/ExperiencesRound03`. It adds shared sources only where a piece is lifted.
  - It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no presenter, registration or
    `project.yml` link. Phase Garden becomes a registered candidate at R03-G21-10 and is integrated at X-R03-G21.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it. The
    source prompt's own price, "no IAP" and per-round device campaign are superseded. No advertising of any kind, no
    network, no accounts, no tracking.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - `BoundedOrbit`, `OrbitCamera`, `CameraGestureMap.standard`, `GestureDeclaration.sceneDefaults`, `SphereFramer` and
    `ScreenProjection`;
  - `ScenePicker` with exact mesh hits and its 22-point screen fallback, `ScenePickCache`, `PickShape.codedMesh`;
  - the twist-control flow `TwistControlGesture` / `TwistTarget` / `TwistControlSession`. A scrub is the stepped drag
    that flow already carries: `.control(time, twist: nil, limit: H)`. Slots and flowers are `.selectable`;
  - `SceneInputRanges`, `SceneSelectionCycle`, `SelectionHighlight`, `SceneKeyInput`, `SceneHistoryCommandMap`,
    `SceneAnnouncements`, `SceneElement`, `SceneInteractionView`, `PuzzlePanelRow` / `PuzzlePanelButton`, and the
    highlight uniforms with `GLSL/vc/highlight.glsl`.
  - Not used: `RingTwist`, `SteppedCommit`, `CarryGesture` / `CarrySession` (nothing is turned on a ring or carried).
- **Reuse first (CLAUDE.md rule 13).** Pieces lifted by sibling gates are adopted here, not copied: `DrawnStatePacer`
  (R03-G18-06, `ba0c2c24f`), `TickPacer`, `TickScrub` and `PuzzleSlotStrip` (R03-G19-06, `23e16e274`), the shared input
  settings and `TwistControlSession.endForCommand()` (R03-G17-06, `40a437737`). They are committed; the three gates
  themselves are still pending in the ledger.
  - The second lift of R03-G19-06 (`7ba6db2d7`) is adopted too: `TickScrubSession` (wanted tick, scrub and the flag of
    an ended touch) and `PuzzleTimeStrip` (a strip with "Earlier" and "Later").
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, only after
  ImplementationLock-100 (`guard-device`); D3 is never updated from iPadOS 26.5. All system accessibility audits wait
  for that campaign. No simulator figure is a device measurement. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - **R03-G21-04** (pass; pass commit `920830de2`): `PhaseGardenSceneCompiler` and `BloomSceneCache`.
    - Layout: everything stands on spokes of a round bed, clockwise from the far side. In the middle lies the dial: one
      sector per slot (radius 0.30 … 0.70, 0.18 tall for a gust and 0.06 for calm) with a flower badge, and a mark at
      radius 0.85 (sphere free, cube locked). A pointer at radius 1.00 stands at slot t mod L.
    - The flower heads stand at radius 1.60. Behind each flower lies its future: the bead of tick t at radius
      2.40 + 0.40 t, higher the larger the phase, another shape when it blooms. A cursor ring marks the shown tick.
    - The verdict rings or the wilt frame show the physical judgement before Check is pressed. The tick shown first is
      `focusTick`; the authored camera does not depend on loop or tick.
  - **R03-G21-05** (pass; pass commit `535fe28a2`): `PhaseGardenLitDrawing` on the shared keyed lit drawing.
    - `update(gusts:tick:)` cuts. `setStep(from:to:frame:length:)` draws one frame of a step between adjacent ticks and
      cuts for anything else or under Reduce Motion; a step takes 16 … 20 frames.
    - Its camera is settable, nil being the authored one, and the petals are sorted again when it changes. It has no
      highlight, and its flat fallback keeps the authored camera whatever is set; this feature changes both.
    - Five lit stills (pg-001, 021, 041, 061, 081) have their hashes in
      `docs/apps/phase-garden/stills-lit/ios27/SHA256SUMS`.
- **Rules reused unchanged (R03-G21-01).**
  - Actions of `PhaseGardenPlay`: `setGust(slot: "s<k>", flower: "calm" | "f<k>", tick:)` costs one edit; `undo`,
    `redo`, `restart` and `commit` are free. Undo gives the edit back.
  - Refusals in this order: levelEnded, staleTick, unknownSlot, unknownFlower, lockedSlot, unchanged, budgetExhausted;
    or nothingToUndo / nothingToRedo. Cues: `shakeSlot`, `lockSlot`, `flashBudget` or `none`.
  - A solved or impossible play refuses **every** action, undo and restart included. A failed check keeps it open.
  - `PhaseGardenRun` is the one source of transitions, judgement and readings (`applied`, `judge`, `describe`).
- **Handed-over rules this gate must keep:**
  - at least 10 frames between two cuts and at least 6 resting frames before an opposite step;
  - the game counts its own flashes, from start loops too, before the pace is fixed;
  - the frame index advances at most 60 times a second;
  - picking follows the pointer, the cursor and the petals as drawn at the touch-down;
  - the pointer and the petal order stay legible when something is highlighted.

## Product meaning

A small round garden stands on a dark bed. In its middle lies a wind loop: a few slots that repeat for ever. In each
slot the wind rests or blows on one flower and pushes it one phase ahead. Behind every flower its future runs outward as
a row of beads, one per tick, and the beads where it blooms have a shape of their own. The aim is one tick at which all
flowers bloom together, before any of them wilts from blooming alone, and the garden must then hold.

This feature makes the garden physical:
- **Choose a slot, then choose the wind.** The loop lies under the picture as a row of large buttons, always visible. A
  press picks a slot. A second row then offers "calm" and one button per flower. A press there sets the slot and costs
  one edit. All trails change at once.
- **Scrub time.** Put a finger on the trails and slide. Right is later, left is earlier. The flowers open and close to
  the tick under the cursor ring, and back again.
- **Check.** When the garden will bloom together, press Check.

A tap on a slot, a flower or a bead reads it out. Nothing that only looks costs an edit or can spoil a plan. The same is
possible without touch: a hardware keyboard and VoiceOver reach every slot, flower, wind and tick.

The interaction never decides the rules. It only produces the normalized actions of R03-G21-01, so the same action list
gives the same play whatever the input method.

## What the model says about sizes [M]

Authored camera, all 100 levels, start loops: 540 slots, 280 flowers, 2,449 beads. Values are min / median / max in
points.

| Target | 390 × 844 | 844 × 390 | 1,024 × 768 |
|---|---|---|---|
| whole dial with its marks, width | 32.8 / 56.7 / 73.1 | 29.3 / 50.5 / 65.3 | 57.7 / 99.4 / 128.7 |
| whole dial with its marks, height | 11.7 / 20.4 / 26.3 | 10.8 / 18.9 / 24.7 | 21.3 / 37.2 / 48.6 |
| slot sector, width | 7.6 / 13.3 / 38.4 | 6.7 / 11.7 / 34.8 | 13.1 / 23.0 / 68.5 |
| slot sector, height | 5.8 / 9.2 / 21.7 | 5.1 / 8.4 / 19.9 | 10.1 / 16.6 / 39.2 |
| nearest other slot centre | 2.8 / 7.7 / 29.8 | 2.5 / 6.8 / 26.8 | 5.0 / 13.5 / 52.7 |
| flower, stem to tag, height | 18.5 / 31.4 / 45.3 | 16.2 / 27.4 / 43.3 | 31.8 / 53.9 / 85.3 |
| flower head, width | 14.8 / 25.1 / 36.9 | 12.9 / 22.3 / 36.1 | 25.5 / 43.8 / 71.1 |
| nearest other flower | 17.5 / 31.8 / 88.9 | 15.6 / 27.8 / 80.5 | 30.8 / 54.7 / 158.5 |
| trail bead, diameter | 2.5 / 4.2 / 7.6 | 1.9 / 3.8 / 8.3 | 3.8 / 7.5 / 16.3 |
| neighbouring ticks on one trail | 3.8 / 8.1 / 14.3 | 2.9 / 7.8 / 16.3 | 5.6 / 15.4 / 32.1 |
| slot pointer, diameter | 1.8 / 3.0 / 3.8 | 1.6 / 2.6 / 3.3 | 3.1 / 5.1 / 6.5 |

- **No slot reaches 44 × 44 points in the authored view on any of the three windows** (0 of 540). On the phone the
  centres of all 1,360 pairs of slots of one dial are nearer than 44 points. From above at the closest zoom 275 of 540
  sectors reach it in portrait, none in landscape. So the picture cannot carry the edit; the strip must.
- All bead centres lie inside the view on all three windows. 100 of the 280 trails run to the left on the screen, so
  "outward is later" would mean "left is later" for them.
- The curriculum: 2 flowers in 20 levels and 3 in 80; loops of 3, 4, 5, 7 and 8 slots, 20 levels each; horizon 3 … 16;
  187 locked slots in 96 levels; 0 … 5 pollen links. The stored witnesses need 311 edits, 1 … 6 per level and one per
  slot; budgets are 5 … 8, at least 2 above the witness. 96 starts wilt and 4 never meet; all 100 targets synchronize.
- In 208 of the 540 slots the wind blows at least twice within the horizon, so one edit moves several beads.

## Clarifications

### Session 2026-12-27

The lead decided these five under the owner's standing delegation. [M] marks a figure of the planning model.

- Q: Where does the player change the wind of a slot? → A: only on the two rows of 44-point buttons (slot, then wind),
  by key or by assistive action; a tap in the picture selects and reads (O1).
  - Rejected: a tap on a slot that cycles through the winds. Every step would cost an edit: the stored solutions would
    cost 609 edits instead of 311 and exceed the budget in 42 of 100 levels [M].
  - Rejected: select in the picture, then tap a flower to blow on it. Flower heads are a median 25 points wide on the
    phone [M], and one tap would mean "read" or "spend an edit" depending on the selection.
- Q: Along which direction does a time scrub run? → A: screen +x is later, 24 points per tick, whatever the camera
  shows, as in Pendulum Timeglass; the longest scrub of the curriculum is 384 points (O2).
  - Rejected: outward along the touched trail. A tick is only 4 … 14 points long there [M], the direction differs from
    flower to flower, and the shared flow would need a third travel form.
- Q: How long does the picture rest before a step the other way? → A: 6 frames, confirmed by the simulator count of
  SC-R03G2106-006; if a series there shows more than 3 flashes the rest grows, never the bound (O3).
  - All 748 steps of the start loops and all 748 of the target loops, to and fro [M]: 12 start steps and 161 target
    steps change a region by at least 0.1 (largest 0.474, pg-019 target, ticks 2 to 3), and none shows more than 2
    flashes.
  - Paced random play (60 series of 240 frames in each of 99 levels, with and without Reduce Motion) reaches 3 flashes
    and never more for every rest from 0 to 8 [M]. So the 10 frames between cuts set the worst case, without a margin.
    The search is not exhaustive and holds no level or highlight change; SC-R03G2106-006 has the plan repeat it with
    both.
  - Rejected: 8 frames. Single steps to and fro then show 1 flash instead of 2 [M], but the worst case stays the same
    and every reversal gets slower than in the sibling games.
- Q: How does the player see which slot acts next, when the slot pointer is only 1.8 … 3.8 points wide on the phone? →
  A: the button row marks that slot by a shape and the word "next", the reading names it, and the drawing already
  brightens its sector; the mesh and the recorded stills stay as they are (O4).
  - Rejected: a larger pointer. It changes the pins and stills of R03-G21-04 and R03-G21-05, and a zoomed-out player
    would still not read it.
- Q: Which words end a level? → A: the game's own two texts of the fixed table, because the shared solved text offers
  undo and restart, which this game refuses after the end; the text becomes shared when a second game needs it (O5).
  - Rejected: rules that let undo reopen a solved play. That would alter a recorded gate.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Set the wind of a slot (Priority: P1)

The player presses a slot of the loop, then "calm" or a flower. The dial, every trail and the verdict show the new
future at once.

**Why this priority**: it is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of strip presses on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** pg-001 at its start (2 flowers, 3 slots, gusts 0 2 2, budget 5), **When** slot 0 and then "flower 1" is
   pressed, **Then** exactly one `setGust(slot: "s0", flower: "f1", tick:)` is sent, one edit is spent, the loop is
   2 2 2 and both flowers bloom together at tick 3.
2. **Given** that state, **When** Undo is used, **Then** slot 0 is calm again and the edit is given back; **When**
   "calm" is pressed instead, **Then** slot 0 is calm and two edits are spent.
3. **Given** any picture and selection, **When** a slot, flower, bead, link or the bed is tapped in the picture or a
   slot is pressed on the strip, **Then** no action is sent.
4. **Given** the shown tick t before an edit, **When** the edit is accepted, **Then** the shown tick stays t.

---

### User Story 2 - Scrub time (Priority: P1)

The player slides a finger over the trails. The cursor ring follows tick by tick, flowers open, bloom and fold, and the
reading names the tick, the slot that led to it and the slot that acts next.

**Why this priority**: the puzzle is about a future moment. The catalog names an "ambiguous rewind interface" as this
family's risk.

**Independent test**: host transcripts of drags give the expected shown ticks, no action and an unchanged fingerprint.

**Acceptance Scenarios**:

1. **Given** pg-021 (horizon 5) with tick 2 shown, **When** the finger goes down on the trail field and moves 48 points
   to the right, **Then** the wanted tick is 4; back at the start it is 2; no action is sent.
2. **Given** that drag, **When** it goes on past the end, **Then** the wanted tick stays 5; to the left it stops at 0.
3. **Given** a scrub in progress, **When** a second finger lands or the system cancels the touch, **Then** the wanted
   tick returns to the one before the scrub.
   - **When** a key, a strip press or an accessibility command arrives instead, **Then** the scrub is discarded in the
     same way, the command runs from the tick before it, and moving or lifting the finger afterwards changes no tick, no
     selection and no play.
4. **Given** a solved or impossible play, **When** the trail field is scrubbed, **Then** the scrub works as before.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap selects and reads the nearest part under the finger: a slot, a flower or one bead. A drag that starts anywhere but
on the trail field orbits within limits; a pinch zooms within limits; a double tap on empty space or "Reset view"
returns to the authored view.

**Why this priority**: heads, trails and dial overlap in the picture; reading the right one is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** pg-002 at its start with tick 3 shown, a 390 × 844 window, touch radius 22 and the camera at yaw 0, pitch
   0.20 and the authored distance, where a raised petal of flower 1 stands in front of the bead of flower 0 at tick 0
   [M], **When** the touch lands on that bead's centre, **Then** flower 1 is selected and read, no bead is, and the
   wanted tick stays 3.
   - In the authored view the model finds no level in which the middle of a petal covers a bead's centre, so a clear
     case needs an orbit.
2. **Given** pg-001 at its start in the authored view on 390 × 844, touch radius 22, **When** the bead of flower 0 at
   tick 3 is tapped at its centre, **Then** flower 0 is selected, tick 3 is wanted, and the reading says that flower 0
   blooms alone there, reached by slot 2, next slot 0, and that it wilts.
3. **Given** a drag from the dial, a flower or empty space, **When** it moves, **Then** yaw and pitch change at π/600
   rad per point within the limits; fingerprint and shown tick never change.
4. **Given** any selection, **When** empty space is tapped, **Then** the selection clears and the wind row closes; the
   slot row stays.
   - A double tap on empty space does both: its first tap clears the selection, its second resets the view.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every slot, wind, flower and tick, and uses undo,
redo, restart, check and reset view, with the same actions and costs as touch.

**Why this priority**: the app's accessibility promise; every experience is fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the intents of the touch transcripts give the same
action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** slot 0 of pg-001 selected, **When** ↓ is pressed until "flower 1" is the candidate and then Return,
   **Then** one `setGust` is sent; moving the candidate was free and was read out each time.
2. **Given** VoiceOver on the wind loop's element, **When** the user swipes up or down, **Then** the selected slot moves
   by one and is read; the element's action "Blow on flower k" or "Calm" sends the edit.
3. **Given** VoiceOver on the time element, **When** the user swipes up or down, **Then** the wanted tick moves by one
   and is read.
4. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed or the matching action is chosen, **Then** undo, redo,
   restart or commit is sent once at the current action tick.

---

### User Story 5 - Clear answers and a calm picture (Priority: P2)

When the rules refuse an action, the player sees the cue and hears why, and nothing changes. However fast the player
scrubs, edits or changes direction, the picture never flashes; with Reduce Motion it never moves between ticks.

**Why this priority**: a refusal must never look like a broken control, and flashing is a safety matter.

**Independent test**: one transcript per refusal reason gives its cue and text with an unchanged fingerprint; host
series and simulator frames of the fastest input keep the flash rules.

**Acceptance Scenarios**:

1. **Given** pg-002 with its locked slot 0 selected, **When** a wind other than the one shown is pressed, **Then**
   `lockSlot` and "Slot 0 is locked" are given once and no edit is spent.
2. **Given** pg-001 after five accepted edits of slot 0, **When** a sixth is tried, **Then** the rules refuse with
   `budgetExhausted`; `flashBudget` and the shared no-moves text are given.
3. **Given** a finger or key that asks for another tick, loop, selection or level at every frame, **When** 180 frames
   pass, **Then** any two cuts are at least 10 frames apart, and the last wanted state is shown at rest at most 46
   frames after it last changed.
4. **Given** Reduce Motion off, **When** a step ends and the other direction is wanted, **Then** the opposite step
   starts only after `turnRest` frames.
5. **Given** a selected flower, normal or with Increase Contrast, **When** it is drawn, **Then** its raised and its low
   petals can still be told apart, so its phase can still be counted.

---

### Edge Cases

- **Tick and slot.** The step into tick t uses slot (t − 1) mod L. The slot marked "next" at tick t is t mod L and
  changes tick t + 1. At the last tick no slot acts next and the strip marks none. Strip and words follow the wanted
  tick at once; the pointer in the picture follows the drawn one.
- **A wind that is already set.** The press is sent, and the rules refuse it as `unchanged`: no edit, no cue, and the
  text says what the slot already does.
- **A locked slot** can be selected and read. A wind press is sent and refused by the rules, so the order of reasons (a
  finished level first) and the text have one source.
- **Two of three flowers bloom together** (pg-061 target, tick 3: flowers 0 and 2). For the rules both bloom alone. The
  reading says "bloomed together, but not with every flower", not just "alone".
- **A sync too late for the hold** and **no common bloom** are both `unsynced`. The text names neither as the cause.
- **A command during a touch** (key, strip press, accessibility). It first ends what the touch holds: a scrub is
  discarded, a press selects nothing when lifted. Until all fingers are up the touch changes no
  tick, selection or play. (A tap acts when it is lifted, so none waits for a double tap.) An orbit or pinch that has
  begun may go on.
- **An accessibility action for an unknown element** changes nothing at all, not even a running touch. The element is
  looked up before the touch is ended.
- **A press that never moves 10 points** is a tap when it is lifted within 0.3 s: on the trail field it reads the bead
  or goes to the nearest tick. Held longer it does nothing, on every part. The touch-down of a drag never jumps to the
  tick under it.
- **A scrub let go at 0 steps** ends with its tick unchanged and is not announced.
- **Tap during a moving step.** The pick uses the picture as drawn: pips, petals, corollas, ring and pointer at the
  present position of the step.
- **Several slots within 22 points** (every dial on the phone). A surface hit wins; without one, the nearest piece on
  the screen. The choice is shown and read, no edit is at risk, and the strip reaches the neighbour.
- **An edit during a step.** The step is finished in the old loop and the new loop follows by a cut; two loops are never
  blended.
- **Reduce Motion switched during a step.** Switched on: the drawing shows the step's end tick at once, and the pacer
  counts its rests from the planned end of the step. This one change comes from the setting, not from play, and may lie
  nearer than `cutGap` to the last cut. Switched off: the next change by one tick is a step again after `turnRest`.
- **Edits faster than the picture.** Each accepted edit changes the play at once. The picture shows the newest state at
  the next allowed frame; states in between may never be drawn.
- **A new level.** The selection clears, the wanted tick is that level's `focusTick`, and the change of the picture is a
  cut that keeps its distance like any other. Each level has its own controller and its own drawing; the pacer lives on.
  Until the cut is drawn the old picture stays, and nothing of the new level is handed to the old drawing.
- **Input with a picture or play of another level** clears the selection, puts a running scrub back to its start and
  picks nothing. The controller keeps its own level and a tick of that level.
- **A part that cannot be seen** (slot 1 of pg-081 lies behind petals at its start; a badge can lie behind its own
  flower) need not be reachable by a tap in the picture. Row, keys and element reach every slot.
- **An object outside the view** after an orbit has no accessibility element until it returns. Strip, keys and "Reset
  view" still reach everything.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; the orbit is
  reframed once no finger is down, never during the gesture.
- **The frame index goes backwards** (a presenter starts again). A new wanted state is never drawn at once; a running
  step shows its end and counts as finished, and the next change waits for the longer of `turnRest` and `cutGap`. The
  same index again means that no time has passed.
- **The camera nearer than the first view** (corrected at implement, 2026-12-27). A step seen from there leaves no
  margin, so every change is a cut until the camera is back at that distance or farther, or "Reset view" is used.
  Turning alone changes nothing. A step that runs when the camera comes nearer is played to its end. A turned view keeps
  its distance when the window goes upright; it is then nearer than that window's first view, and only cuts follow until
  the reset.
- **The lit drawing fell back to the flat one.** The same camera is used, no highlight is drawn and every change is a
  cut: the caller passes step length 0 to the pacer from then on. Otherwise the pacer would answer steps that the flat
  picture shows as jumps only 7 frames apart (arithmetic: rest 6, then frame 1 of the step back). A step that was
  running when it fell back shows its end at its last frame.
- **Stale tick.** The action tick is the presenter's counter, not the shown tick. A stale action is refused, never
  retried and not announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2106-001** (pure controller): A pure, host-testable controller MUST turn pointer events, strip presses, key
  commands and accessibility commands, with the touch-down snapshot, into Phase Garden actions, a wanted tick, camera
  changes, selection, cues and announcements, with no screen. It is built on the shared twist-control flow.
  - Every output MUST carry the selection, wanted tick and scrub as they are **after** the input, also for a command
    that changes them.
- **FR-R03G2106-002** (depth pick): A touch-down MUST pick at most one part through the shared picker, on the picture as
  drawn and with the camera and window it is drawn with. The nearest hit in depth wins.
  - Pickables: each slot (sector, badge and mark), each flower (stem, pips, petals, corolla and tag), each bead, the
    pointer, the cursor ring, and one flat, undrawn trail field from radius 2.20 to 0.20 beyond the last tick. The mark
    of a slot is found by its place, because its part code names only free or locked.
  - The pointer stands for the slot nearest to it as drawn; exactly half-way it stands for the later one. The ring
    belongs to the trail field.
  - Links, nudge beads, verdict and bed are no pickables; a link is read with its flowers.
  - With no surface hit, the shared fallback takes the nearest piece within `touchRadius`. The trail field and the
    cursor ring never win this fallback, so a drag that starts beside them orbits. The beads do win it, so near the end
    of a trail a drag beside the field still scrubs.
- **FR-R03G2106-003** (tap reads): A tap MUST select and announce and MUST send no action.
  - A slot part or the pointer selects that slot, its candidate wind being the one it has. A flower selects it. A bead
    selects its flower and makes its tick the wanted tick. The trail field makes the nearest tick the wanted tick and
    keeps the selection. Empty space clears the selection.
  - Readings MUST agree with `PhaseGardenRun` in every fact, name slots, flowers and ticks by number, and never depend
    on colour. A double tap on empty space resets the view.
- **FR-R03G2106-004** (button rows): A slot row MUST always show one button per slot, and while a slot is selected a
  wind row MUST show "calm" and one button per flower. Every button is at least 44 by 44 points.
  - A slot button shows number, wind (the flower's shape as a symbol, and a word), a lock symbol, a "next" mark on the
    slot that acts next at the wanted tick, and the focus frame. A press selects the slot, announces it and sends
    nothing. Symbols are decoration: the words carry the same facts for assistive technology.
  - A press on a wind MUST send exactly one `setGust` for the selected slot, whatever the slot already has.
  - Both rows are the shared `PuzzleSlotStrip`. Eight touching cells need 352 of the 366 points the panel leaves on a
    390-point window; five need 220. On a narrower window a row wraps.
  - "Earlier" and "Later" change the wanted tick by one, so no tick has a smaller target as its only way.
- **FR-R03G2106-005** (time scrub): A drag from the trail field, the cursor ring or a bead MUST scrub: screen +x is
  later, `stepTravel` points per tick, rounded half away from zero (12 of 24 points are one tick), clamped to 0 … H. A
  scrub is free, sends no action, works after the level ended, and returns to its first tick when discarded. A command
  during a scrub discards it, then runs; the rest of that touch changes nothing but, at most, the camera.
- **FR-R03G2106-006** (calm pacing): Every change of the picture MUST go through one frame-indexed `TickPacer`.
  - The picture is level, loop, tick, selection and highlight gain together. A change of any but the tick is a cut. The
    first picture is drawn at once. The camera is not paced: it follows the finger directly.
  - Wanted tick one away and nothing else changed: a step of 16 … 20 frames. Farther, under Reduce Motion, while the
    flat fallback draws, or while the camera is nearer than the first view of the window: a cut. A step that has begun
    is finished first. The newest wanted state wins.
  - The camera counts because steps seen from 1.2 radii come within one change of a fourth flash [M], and few levels
    were searched. Cuts 10 frames apart are at most 6 changes in 60 frames, 3 flashes, at any angle (corrected at
    implement, 2026-12-27).
  - A wanted state that no longer changes MUST be at rest on the screen after at most 46 frames with the standard
    settings (a step of 20, a rest of 6, a step of 20).
  - At least `cutGap` frames lie between two cuts and between a step's last frame and a cut, level changes included. An
    opposite step, and any step after a cut, starts after at least `turnRest` frames.
  - The frame index is supplied by the caller and advances at most 60 times a second.
- **FR-R03G2106-007** (camera): Any other drag MUST orbit the bounded camera at π/600 rad per point, a pinch MUST change
  the distance within the limits, and "Reset view" MUST restore the authored view. Camera changes never change play,
  shown tick or selection. The lit drawing and its flat fallback MUST use the same camera; with none set, both keep the
  R03-G21-05 picture bit for bit.
- **FR-R03G2106-008** (highlight): The drawing MUST show the selection with the shared highlight: a slot by its sector,
  badge and mark, a flower by its stem, tag, corolla, petals and beads.
  - Petals keep their order: at gain 0.2 and 0.8 the mean luminance of a flower's raised petals stays at least 1.5
    times that of its low ones, and so does each raised petal against a low one of the same film. (Single petals of
    different films stand at 1.31 or more without any highlight. The highlight brings every such pair closer to the 1.83
    of one film: a ratio may fall, but never below the smaller of its own value and 1.83. Research D5.) Alpha and
    far-to-near order do not change.
  - The badge keeps a ratio of at least 1.5 to its sector at gain 0.2 and 0.8, on the top faces with the sector in use
    at the wind crest, and between the means of their visible pixels. On side faces that look into the lamp the ratio is
    1.00 without a highlight and 1.28 at 0.2 [M]; on every normal
    that faces the camera the ratio MUST NOT fall below the smaller of 1.5 and its value without a highlight.
  - Under Increase Contrast the gain MUST rise from `highlightGain` to `contrastGain`. Selection is always also given in
    words. No highlight reaches the glow threshold 0.55: its luminance stops at 0.40, that of a sector at 0.26. Bloom
    light and present light come on top as before; the highlight adds nothing to them.
  - With nothing selected, no camera set and the same size the picture is bit-identical to R03-G21-05. Selection,
    candidate, shown tick and camera are never persisted.
- **FR-R03G2106-009** (keyboard): A keyboard map MUST give the same actions as touch for the same intent:
  - Tab and Shift-Tab: next or previous slot, locked ones included (wrapping); F and Shift-F: next or previous flower;
    ↑ and ↓: previous or next candidate wind (free, wrapping); Return: set it;
  - → and ←: one tick later or earlier; Shift-→ and Shift-←: last or first tick (a cut);
  - Escape: clear; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check; 0: reset view.
  - Every selecting or tick command announces what a tap on that object announces; ↑ and ↓ announce the candidate. ↑, ↓
    or Return with no slot selected send nothing and announce "Select a slot first".
- **FR-R03G2106-010** (assistive elements): Accessibility MUST expose one element per flower, one adjustable "Wind loop"
  element, one adjustable "Time" element (at most 6) and the strip's own buttons.
  - Flower: label "Flower k", value its reading; activate selects it and announces the reading as a tap does.
  - Wind loop: value the selected slot, its wind and whether it is locked or next. Adjust moves the selected slot; with
    none selected it selects slot 0. Activate announces the value. Actions: "Calm" and "Blow on flower k", then Undo,
    Redo, Restart, Check. A wind action with no slot selected announces "Select a slot first".
  - Time: value the reading of the wanted tick; adjust moves it by one; activate announces it again.
  - A strip button's activate is its press. Focus alone selects nothing and sends nothing.
  - An action for an unknown element id MUST change nothing: no selection, no tick, and a running touch goes on.
  - Frames come from the shared projection of the object's own vertices as drawn and are grown to at least 44 × 44
    points. An object outside the view has no element. "Reset view" is a container action while the camera is moved.
- **FR-R03G2106-011** (refusals and costs): Every refused action MUST surface its cue and the text of the fixed table
  (§Replay, invalid actions, UI and limits), leave the play unchanged, and never be retried. The same intent MUST cost
  the same whatever the input method: one edit per accepted `setGust`, nothing for anything else.
- **FR-R03G2106-012** (replay and evidence): Pointer, strip, keyboard and accessibility transcripts MUST replay
  deterministically to the same action list, fingerprint, shown tick and `PhaseGardenReplay` digest, on the host and on
  the iOS 27.2 simulator (iOS 26.5 at X-R03-G21).
  - Every piece another game would copy MUST live in VisualCore with `///` docs, an API baseline update and host tests;
    the reference regression MUST pass when VisualCore changes.
  - Real GL stills of a selected slot, a selected flower and a scrubbed tick MUST be captured offscreen for three levels
    and stored as PNG with their SHA-256. They are code-only procedural renderer output, never mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of screen x per tick | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | emission added to the selection, factor of its role colour | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.2 |
| `contrastGain` | the same under Increase Contrast | `highlightGain` … 1.0 | 0.8 (to be measured) |
| `turnRest` | frames before an opposite step | 6 … 60 | 6 |
| `cutGap` | frames between two cuts | 10 … 60 | 10 |

The first three are the shared input settings that R03-G17-06 lifts. Invalid or non-finite values are refused with
reason code `r3-g21.input`. The lower ends of the pacing ranges are the handed-over rules, so no setting can go below
them.

Fixed values, not settings: the camera rate; drag start 10 points and double-tap interval 0.3 s (shared recognizers);
the strip's 44 points; the direction +x = later.

### Key Entities

- **PointerEvent** (shared, unchanged): phase, pointer id, location in points, timestamp.
- **Garden control**: a slot, a flower, a bead (flower, tick), the pointer, or the trail field with its cursor ring.
- **Selection**: a slot with a candidate wind, a flower, or nothing.
- **Wanted tick and shown tick**: the tick the input asks for, and the tick or step the picture is at. Neither is part
  of the play, its fingerprint or its action ticks.
- **Tick pacer** (shared): gives per frame "hold", "cut to" or "frame j of the step from a to b".
- **Interaction output**: actions to apply, wanted tick, camera, selection, cues and announcements, all as they are
  after the input.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2106-001** (touch transcripts): 20 of 20 scripted touch transcripts give exactly the expected action lists,
  shown ticks and final fingerprints on the host and on iOS 27.2: four levels (pg-001, pg-021, pg-041, pg-081) × five
  gestures (select and set; set and undo; scrub to the last tick and back; scrub discarded by a second finger; orbit
  then set). Window 390 × 844, authored view, touch radius 22, the level's start with its `focusTick` shown.
  - The stored witnesses of the four levels, played through the strip, end solved.
  - One more transcript on pg-041 gives a key, a strip press and an accessibility command, each during a scrub: the tick
    returns first, then exactly the command's result follows, and lifting the finger adds nothing. A fourth step gives
    an accessibility action with an unknown id during a scrub: nothing changes and the scrub goes on.
  - For every selecting or tick command the output already holds the new selection and tick.
- **SC-R03G2106-002** (picking): On three levels (pg-001, pg-041, pg-081) at their start with `focusTick` shown, 390 ×
  844, authored view, touch radius 22, 100 % of 64 points per level (the 8 × 8 lattice of cell centres over the screen
  rectangle of the projected scene box) pick what an independent ray test names: the nearest surface, else the nearest
  piece but the trail field within 22 points, else nothing. No tap in 192 sends an action.
  - On the same window and radius: the orbited case of US3 scenario 1; and a drag that starts 20 points outside the
    trail field, in the direction 150 degrees clockwise from the far side, orbits. (No bead lies within 22 points there
    on any level; near the ends of the trails one does [M].)
  - In pg-001 at frame 10 of the 19 of the step from tick 2 to 3 (progress 0.54), three touches name the pickable they
    are drawn on [M]: the pointer, which stands for slot 0 there and for slot 2 at rest; the ring at 150 degrees, by its
    own id, where at both rest ticks only the field lies; and the tip of flower 0's opening petal 6, where at both rest
    ticks the bed lies. Before about frame 9 petals hide the pointer.
  - A part that the ray test does not find at any point is not demanded of a tap; the selection of all slots is proven
    through row, keys and element.
- **SC-R03G2106-003** (button sizes): For every loop length 2 … 8 and 2 … 4 flowers, at 390, 375 and 320 points width
  and the default text size, every slot, wind and tick button is at least 44 × 44 points and none overlap. All 540 slots
  of the curriculum and each of their winds are reachable by strip and by key. No action has a smaller target as its
  only way.
- **SC-R03G2106-004** (camera limits): Camera transcripts on pg-041 (390 × 844 and 844 × 390, from the authored view)
  keep yaw, pitch and distance within the limits for every event; a reset returns the authored view exactly; lit and
  flat drawing use the same camera after each event; and no camera or scrub transcript changes the fingerprint.
- **SC-R03G2106-005** (parity and refusals): Keyboard and accessibility transcripts of the intents of SC-001 give
  identical action lists and edit counts (20 of 20 each). The partner of the orbit, which no key has, is "Reset view";
  the partner of a scrub discarded by a second finger is the same number of ticks moved there and back. In the authored
  view on 390 × 844 every element of the 100 levels is at least 44 × 44 points and there are at most 6. A transcript of
  10 cases covers all nine refusal reasons, `levelEnded` on a solved and on an impossible play: 10 of 10 give their cue
  and text and an unchanged fingerprint.

  | Case | Level and state |
  |---|---|
  | `levelEnded`, solved | pg-001 after its witness and an accepted Check |
  | `levelEnded`, impossible | the fixture `r03-g21-cx-wilt` after Check |
  | `staleTick` | pg-001, the tick of the last accepted action again (raw) |
  | `unknownSlot` | pg-001 (3 slots), a raw edit of "s3" |
  | `unknownFlower` | pg-001 (2 flowers), a raw edit to "f2" |
  | `lockedSlot` | pg-002, locked slot 0 selected, another wind pressed |
  | `unchanged` | pg-001 at its start, slot 0 selected, "calm" pressed |
  | `budgetExhausted` | pg-001 after five edits of slot 0, a sixth pressed |
  | `nothingToUndo`, `nothingToRedo` | pg-001 at its start |

  "Raw" cases cannot come from the input itself. The test gives the action to the play and its refusal to the
  controller, so that the text table is covered as well.
- **SC-R03G2106-006** (calm picture): Calm picture.
  - Host, exact: under the fastest input (a new wanted state at every frame, 180 frames; alternating ticks, alternating
    edits, alternating selections and gains, alternating levels, all mixed, with and without Reduce Motion) no two cuts
    are less than 10 frames apart, no opposite step starts before `turnRest`, and the last wanted state is at rest at
    most 46 frames after it last changed. A frame index that falls back never draws the wanted state at once. Reduce
    Motion switched on and off during a step gives what the edge case says.
  - Model, at plan: the counts of the clarification on the rest, repeated with level changes and highlight changes in
    the random series; the result is recorded in research.md D2.
  - Simulator, iOS 27.2: 180 frames at 128 × 128, authored view, through the pacer, with and without Reduce Motion, in
    five cases: pg-019 target, ticks 2 and 3; pg-002 target, ticks 3 and 4; pg-002 start, ticks 3 and 4; pg-001 at tick
    3 with slot 0 changing between calm and flower 1; pg-001 target at tick 3 changing with pg-002 target at tick 3. No
    8 × 8 region flashes more than 3 times in any 60-frame window (shared `FlashCounter`). The beat runs with the frame
    index and nothing is selected. The largest region change is printed and, over all cases together, is at least 0.1.
    Each case also compares the frames on which the picture changed with the list the pacing rule gives, so that a pacer
    that never answers cannot pass.
    One more case stands nearer than the first view (corrected at implement, 2026-12-27): pg-019 at 1.2 radii, cuts at
    tick 3 between the target with flower 1 selected and the start, then the target with nothing selected and tick 2. It
    is drawn near from the first frame, where only cuts come, and once with the camera coming nearer inside the step to
    tick 2; at most 3 flashes.
- **SC-R03G2106-007** (highlight and base stills): In the authored view at the size of the recorded stills, on the
  levels of SC-008, on iOS 27.2:
  - The highlight matches its CPU twin within 2/255.
  - For the six selection stills of SC-008 (slot 1, 3, 4 and flower 1 on pg-001, 041, 081) the mean encoded luminance
    over **all visible pixels of the whole selection** rises by at least 0.05 at gain 0.2 (predicted least 0.063 [M])
    and by more at 0.8. Pixels lit by bloom or present light are left out.
  - For every other slot and flower, and for each single piece (sector, badge, mark, stem, tag, corolla, raised petals,
    low petals, bead), the mean only has to rise, with the same pixels left out. A bound of 0.05 is not demanded there:
    the model gives 0.036 for low petals, and with fewer than 8 visible pixels a mean says little. A part without a
    visible pixel is not tested.
  - For every palette and flower the ratios of FR-008 hold at both gains. No highlighted pixel that is free of bloom and
    present light reaches the glow threshold; this is read from the picture before the glow (the soft knee adds at most
    0.0142 afterwards).
  - With nothing selected, no camera set and 256 × 256 the five R03-G21-05 stills are byte-identical to their
    `SHA256SUMS`. The sums were made on iOS 27, so only that major version compares them.
- **SC-R03G2106-008** (replay and stills): A transcript replayed twice, and on host and iOS 27.2, gives the same action
  list, fingerprint and replay digest; the digest of the fixture transcripts is pinned. Nine stills (pg-001, pg-041,
  pg-081 × selected slot, selected flower, scrubbed tick) are stored with their SHA-256 under
  `docs/apps/phase-garden/stills-input/ios27/`; iOS 26.5 and the comparison (at most 2/255) follow at X-R03-G21.
  - All nine: 256 × 256, authored view, the level's start loop, the look of the recorded stills. Selections stand at the
    first tick shown with gain 0.2; the scrub stills show the last tick with nothing selected.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps, caller ticks and the caller's frame index.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 fragments, with no extension, added
  as extra program variants, so the recorded base sources stay byte-identical. The largest programs declare 18 and 17
  uniform vectors today (asserted limit 32); the variants are counted by the same rule and test.
- **Memory.** One snapshot reference, one flow, one orbit and one pacer: under 1 MB (to be measured). Resting pickables
  are cut once per snapshot; the scene cache does not grow.
- **Performance.** At most one pick per touch-down. Work per moved event is O(1) besides the reading. At most one
  picture change per allowed frame, so fast input cannot queue work.
  - Pickables: at most 81 in the curriculum (pg-096: sector, badge and mark of 8 slots, 3 flowers, 51 beads, field, ring
    and pointer [M]); under the rules at most 24 + 4 + 484 + 3 = 515, within the picker's 4,096.
  - Latency and feel are measured only on devices after ImplementationLock-100.
- **Short tests.** Transcripts and 180-frame series only; no soak or long replay; no wall-clock assertion on CI.
- **Originality and licensing.** Code and shader change are written for this app; no third-party library, asset or
  texture.
- **Privacy, no ads.** No input is recorded, logged or sent. No analytics, ad SDK or tracking identifier. Texts are
  English strings in a fixed table, localized later with the app's strings.
- **Quality tiers.** `qualityTiers` equal to the four rows of the look table belongs to the first gate that brings an
  experience core. This gate brings none.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G21-01 actions. A game is replayed from its action list, never from pointer
  events or shown ticks. Pointer transcripts are fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. It never changes
  state locally. This gate delivers cue names; the later screen draws them.
- **Refusal table** (shared `SceneAnnouncements` wherever one fits). The cue `none` is reported like the others; it
  means that no picture is drawn for it:

| Reason | Cue | Text |
|---|---|---|
| `levelEnded` | `none` | solved: `SceneAnnouncements.finished` (R03-G18-06, L3), "Solved — this level is finished"; impossible: "No wind loop makes this garden bloom together" |
| `staleTick` | `none` | nothing |
| `unknownSlot`, `unknownFlower` | `shakeSlot` | the shared not-possible text |
| `lockedSlot` | `lockSlot` | "Slot s is locked" |
| `unchanged` | `none` | "Slot s is already calm" or "Slot s already blows on flower k" |
| `budgetExhausted` | `flashBudget` | the shared no-moves text |
| `nothingToUndo`, `nothingToRedo` | `none` | the shared texts |

- **After an accepted action.**
  - Edit: "Slot s blows on flower k" or "Slot s is calm", then the verdict the picture shows in words: "All flowers
    bloom together at tick t", "Flower k wilts at tick t" or "The flowers do not bloom together and hold in time".
  - Undo, redo or restart: "Undone", "Redone" or "Restarted", then the same verdict.
  - Check: solved and impossible give the texts above. A failed check gives "Not solved yet" and the verdict; a wilt
    also makes its tick the wanted tick.
- **UI.** This gate supplies the two strip rows with the tick buttons and the scene. The edit counter and the Undo,
  Redo, Restart and Check buttons belong to the later screen. At accessibility text sizes the rows stack.
- **Limits.** At most 2 pointers; one action per press, key or custom action, none per adjustment; rules' limits: 2 … 4
  flowers, loop 2 … 8, horizon 1 … 120, budget 1 … 40. At horizon 120 a scrub needs several strokes; Shift-arrows and a
  tap jump.

## Counterexamples (real cases the interaction must catch)

1. **The cycling slot.** If one tap stepped a slot from calm to flower 0 to flower 1 …, each step would be an edit. The
   stored solution of pg-041 needs 3 edits of 6; by cycling it needs 7 and cannot be played. In pg-100 it is 13 against
   a budget of 8, and 42 of 100 levels exceed their budget [M]. The wind must be chosen directly, one press, one edit
   (US1, SC-001).
2. **The next slot is not the slot that caused this bead.** At its start pg-021 (4 slots, 0 and 3 locked) wilts at tick
   3. The slot shown as next at tick 3 is 3: locked, and it acts only on tick 4. The bead of tick 3 was reached by slot
   2, which is free and part of the stored solution. An interface that took "tick mod L" for the cause would send the
   player to a locked slot. The reading must say "reached by slot 2, next slot 3" (SC-001, SC-002).
3. **The frantic finger.** Under Reduce Motion every tick change is a cut. A finger trembling across a step boundary can
   ask for a change at every frame: 30 flashes a second. With a cut every 10 frames, 60 frames hold 6 changes, 3
   flashes, the most that is allowed. R03-G21-05 counted one step pair of one target loop only [L]. Random paced play
   reaches exactly 3 in the model [M], so a gap of 9, or one path past the pacer, may break the rule (SC-006).

A fourth case guards the highlight: added at gain 0.5 as in the earlier games, it lifts raised and low petals of some
flowers to the same capped luminance (ratio 1.00 instead of at least 1.83 [M]). The selected flower's phase could then
no longer be counted. The added light and the cap of a petal must therefore follow its own brightness share (SC-007).

## Impossible states

- An action sent by a tap in the picture, a slot press, a scrub, a camera move or a change of selection or candidate.
- Two actions from one press, key press or custom action.
- An accepted edit of a locked slot, or an edit spent by a refusal.
- An accepted action of any kind after the play was solved or found impossible.
- A shown or wanted tick outside 0 … H, or one that is stored in the play, its fingerprint or a save.
- Two cuts less than 10 frames apart, or an opposite step before its rest.
- A step drawn between two ticks that are not adjacent, or blended between two loops.
- A reading that disagrees with the drawn state or the judgement, or a verdict shown in the picture but not in words.
- A camera change that alters fingerprint, tick or selection; lit and flat drawing seen from different cameras.
- A wind row without a selected slot, or a strip with a slot or flower the level does not have.

## Lift candidates

- **Adopted, built by siblings:** `DrawnStatePacer`, `TickPacer`, `TickScrub`, `PuzzleSlotStrip`, the shared input
  settings and `TwistControlSession.endForCommand()`, `TickScrubSession` and `PuzzleTimeStrip`, all committed. Phase
  Garden needs no change to them: the wind row is a second strip, and the level is part of the pacer's content. No
  private copy is made.
- **Highlight by brightness share:** the rule "added light and cap follow the part's own brightness share" is a shared
  highlight option only if a second game needs it; until then it is one line of this game's shading and its twin.
- **Cutting a merged part by place** (a slot's mark): the marks get pick codes from their vertex runs, then the shared
  `Pickable.coded` of R03-G17-06 cuts them. There is no own cut.
- **No other new shared code is needed** by this draft.

## Contradictions found (the source wins)

| Document | Says | Source |
|---|---|---|
| shared solved text | "undo or restart to keep playing" | `PhaseGardenPlay` refuses both after the end (`levelEnded`) |
| archived design §21 | two-finger orbit, an own app and module folder | the shared arbiter (one-finger orbit, pinch) and one app govern |
| R03-G21-05 flash statement | 2 flashes for a step to and fro | true for the one step pair it measured; starts and other steps were never counted |
| R03-G21-05 hand-over | `qualityTiers` at R03-G21-10 | sibling precedent is the first gate with an experience core (R03-G21-08); the plan settles it |

Gaps in the source that this feature must work around or close, not contradictions:
- the part code of a slot's mark says only free or locked, not which slot;
- the flat fallback ignores the camera set on the lit drawing;
- `describe(_:_:tick:)` says "alone" also when two of three flowers bloom together.

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the picker, the gesture arbiter, the twist-control flow, the highlight, the strip, the
  scrub, the pacer or the input view;
- adds a second action set beside R03-G21-01's, a second transition rule beside `PhaseGardenRun.applied`, or a second
  run or judgement for readings;
- adds a second step blend or a second flash counter;
- finds, at plan, that a recorded gate already provides Phase Garden's input;
- writes inside the game a piece an earlier game already holds.

On 2026-12-27 no input, picking or strip file exists for this game (source search).

## Exit gates

- Host tests: controller, strip, keyboard and accessibility transcripts; readings; picking fixtures; refusals; pacer
  series; any shared piece, with unchanged digests of earlier games when VisualCore changes.
- The flash model search recorded before `turnRest` is fixed.
- Simulator tests on iOS 27.2, one pass: adapter, transcripts, highlight parity, flash series, strip sizes, stills. The
  same classes run on iOS 26.5 at X-R03-G21.
- ci-local, the reference regression in two chunks when VisualCore changes, API baseline, docs and script tests;
  converge until nothing is appended.
- Evidence: the exit status of each run-check; independent replay proof (the Core replays each fixture's action list to
  the pinned digest); stills as PNG with SHA-256; the source hash (the commit); the simulator result bundle and log;
  later, device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files

- `PhaseGarden/Scene/PhaseGardenPicking.swift`: pickables from the drawn snapshot and step, cut by code, place and tick.
- `PhaseGarden/Scene/PhaseGardenInteraction.swift`: the controller, selection, candidate, wanted tick.
- `PhaseGarden/Scene/PhaseGardenInputMap.swift`: keys, accessibility commands, readings, texts, settings.
- `PhaseGarden/Experience/PhaseGardenInputView.swift`: the thin adapter over the shared input view.
- `PhaseGarden/Experience/PhaseGardenLoopStrip.swift`: slot row, wind row and tick buttons over the shared strip.
- `PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`, `PhaseGardenHighlightTwinTests.swift` and
  `Fixtures/interaction-transcripts.json`.
- `PhaseGarden/ExperienceTests/PhaseGardenInputTests.swift` and `PhaseGardenHighlightParityTests.swift`; stills under
  `docs/apps/phase-garden/stills-input/ios27/`.
- Edits: `BloomShading.swift`, `PhaseGardenShaders.swift` and `PhaseGardenLitDrawing.swift` (highlight, the drawn step
  readable for picking), `PhaseGardenGeometryDrawing.swift` (camera); `Packages/ExperiencesRound03/Package.swift`
  (VisualCoreUI, fixture resources); the `docs/api` baseline when shared code changes; `docs/automatedtesting.md` and
  `README.md`.

Paths without a package prefix lie in `Packages/ExperiencesRound03/`. The final cut is the file table of plan.md.

## Assumptions

- The presenter (frame loop, screen and registration) arrives at later gates; this feature supplies the pieces it
  composes and is tested with a scripted frame index.
- The frame index counts at most 60 a second. The 10 frames and every flash count here are safe only then: at 120 a
  second they would allow 6 flashes. The presenter of R03-G21-10 must keep this, also on 120 Hz displays.
- The commits of R03-G17-06, R03-G18-06 and R03-G19-06 that hold the adopted pieces are in HEAD. Nothing here waits for
  the ledger record of those gates. If one of them still changes an adopted piece, the host and simulator rows of this
  gate are repeated on the new HEAD.
- The caller supplies action ticks that increase by at least 1 per applied action, and the settings Reduce Motion and
  Increase Contrast.
- Slots and flowers are named by index from 0, as `PhaseGardenRun.describe` does.
- The impossible play of SC-005 uses the fixture `r03-g21-cx-wilt`; the stored curriculum holds no impossible level.
- The stored curriculum has 2 or 3 flowers; the rules allow 4, and this feature serves all.
