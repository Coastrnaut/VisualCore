# Feature Specification: R03-G22-06 — Moire Observatory: Touch and spatial interaction

**Feature Branch**: `r03-g22-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Clarified 2026-12-27. The five open points of the draft are decided in §Clarifications (Q1 … Q5); the text
is written on these answers. Amended at plan on 2026-12-27; the changes are listed in §Amended at plan. Corrected at
checklist on 2026-12-27; §Corrected at checklist. SC-006 gained three flash cases at tasks (K1; plan.md).

**Ledger gate**: R03-G22-06 (migration ledger, game feature of experience R03-G22) · FR-R03G2206-###,
SC-R03G2206-###, T-R03G2206-###

**Input**: the archived R03-G22-06 `/speckit-specify` prompt (round3.md, feature section from line 23919) with the
canonical overrides of the invocation.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Controls of the design: "Rotate layered lattices until interference reveals hidden constellation points".
- Math basis: u(t) = Σ A_i sin(ω_i t + φ_i). In this game (R03-G22-01) the waves are gratings on a lattice of whole
  points: layer i lights point (x, y) when (a x + b y + o) mod p = 0. A star is a point that every layer lights.

**Source provenance**: the archived specify prompt of R03-G22-06 (`python3 scripts/planning_index.py prompt --feature
R03-G22-06 --stage specify`); the R03-G22 design in `docs/archive/planning/rounds/round3.md`;
`docs/catalog/experience-catalog.json` (R03-G22, premium); the committed Moire Observatory targets and stored
curriculum of R03-G22-01 … 05; the hand-over T-R03G2205-046; the specifications of the sibling gates R03-G17-06,
R03-G18-06, R03-G19-06 and R03-G21-06; the shared code of VisualCore and VisualCoreRendering read on 2026-12-27.

**Three kinds of figures**, marked where they appear:
- **[M]**: computed on 2026-12-27 by the Python models of this draft (`models/`: `input_model.py`, `cases_model.py`,
  `highlight_model.py`, `flash_model.py`; how to run them stands in `models/base.py`). They read the stored curriculum
  and stand on the rules, layout, shading and raster model of R03-G22-05. Counts of levels, dials and edits are exact.
  Sizes on the screen, light and flashes are **predicted**; the tests measure.
- **[L]**: measured or recorded by an earlier gate (named at the place).
- **To be measured**: everything else about the unbuilt feature. All behaviour below is a proposal until its test ran.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `MoireObservatoryScene` and `MoireObservatoryExperience` targets of
    `Packages/ExperiencesRound03`. It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no
    presenter, registration or `project.yml` link. The game becomes a registered candidate at R03-G22-10 and is
    integrated at X-R03-G22.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it. The
    source prompt's own price and per-round device campaign are superseded. No advertising, network, account, tracking.
- **No new input stack.** Touches, gestures, picking, camera and assistive controls reuse the shared pieces:
  - `BoundedOrbit`, `OrbitCamera`, `CameraGestureMap.standard`, `GestureDeclaration.sceneDefaults`, `SphereFramer`;
  - `ScenePicker` with its 22-point screen fallback, `ScenePickCache`, `Pickable.coded`;
  - the twist-control flow `TwistControlGesture` / `TwistTarget` / `TwistControlSession` with `TwistInputSettings`,
    `RingTwist`, `SteppedDrag` and `SteppedCommit`: a dial is `.control(dial, twist:, limit:)`;
  - `SceneSelectionCycle`, `SelectionHighlight`, `SceneKeyInput`, `SceneHistoryCommandMap`, `SceneAnnouncements`,
    `SceneElement`, `SceneInteractionView`, `PuzzleSlotStrip`, `BlendPacer` (R03-G23-06), and the highlight uniforms
    with `GLSL/vc/highlight.glsl`.
- **What is deliberately not used, because the game has no time and no slots:** `TickPacer`, `TickScrub`,
  `TickScrubSession`, `PuzzleTimeStrip`. What fits instead: a turned dial with a free preview, `BlendPacer` for the
  picture, and `PuzzleSlotStrip` as a plain row of equal cells (dials above, values below), as Phase Garden uses it for
  its second row. `CarryGesture` / `CarrySession` are not used either; nothing is carried.
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, only after
  ImplementationLock-100 (`guard-device`); D3 is never updated from iPadOS 26.5. All system accessibility audits wait
  for that campaign. No simulator figure is a device measurement. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - **R03-G22-04** (pass; pass commit `a3619c27b`): `MoireObservatorySceneCompiler` and its scene cache.
    - Layout: the sky is an upright board. In front of it stand the gratings, layer k at height 0.28 + 0.16 k; a star is
      a mast with a cap 0.28 in front of the last grating. Below the sky lies the console: one column per layer, the
      rotation dial (8 sectors) above, the offset dial (one sector per place of the period) below, the lock mark
      between them (ball free, cube locked). The sector in use stands higher. The needle in the upper dial shows the
      direction of the bars, the glyph in the lower one the layer.
    - Each dial's place is known: `dialPlaces(_:)` gives layer, dial, centre and radius (0.40 of the column width).
    - The verdict is drawn for the setting shown, not only after Check: gold rods when solved, a hoop on the first
      missing target, a red hoop on the first forbidden star; pips count stray stars.
  - **R03-G22-05** (pass; pass commit `9f66166b2`): `MoireObservatoryLitDrawing` on the shared keyed lit drawing.
    - `update(_:)` cuts. `setChange(from:to:frame:length:)` draws one frame of a change of **one dial**, by any number
      of places, and cuts for anything else or under Reduce Motion. The curriculum's changes take 22 … 27 frames.
    - Its camera is settable, nil being the authored one. It has no highlight, and its flat fallback keeps a square
      authored view whatever is set; this feature changes both.
    - Five lit stills (mo-001, 021, 041, 061, 081) have their hashes in
      `docs/apps/moire-observatory/stills-lit/ios27/SHA256SUMS`.
- **Rules reused unchanged (R03-G22-01).**
  - Actions of `MoireObservatoryPlay`: `setRotation(layer: "l<k>", value:, tick:)` and `setOffset(layer:value:tick:)`
    cost one edit **however far the dial moves**; `undo`, `redo`, `restart` and `commit` are free. Undo gives the edit
    back. Both dials wrap.
  - Refusals in this order: levelEnded, staleTick, unknownLayer, valueOutOfRange, lockedLayer, unchanged,
    budgetExhausted; or nothingToUndo / nothingToRedo. Cues: `shakeDial`, `lockDial`, `flashBudget` or `none`.
  - A solved or impossible play refuses **every** action, undo and restart included. A failed check keeps it open.
  - `MoireObservatorySky` is the one source of stars, judgement and readings.
- **Handed-over rules this gate must keep:** at least 10 frames between two cuts; no new edit cuts a running change
  sooner; at most 60 frame indices a second, also at 120 Hz; the visibility count of ruling R8 for a moving camera; the
  player's camera goes in through `camera`; what the flat fallback shows in a view narrower than high.

## Product meaning

A dark board carries a field of sky points. In front of it hang two to four gratings, and where the bars of all of them
cross a point, a star lights up. Below the sky lies a small console with two dials for each grating: the upper one turns
it, the lower one shifts it.

This feature makes the observatory physical:
- **Turn a dial.** Put a finger on a dial and turn it. The grating turns or shifts with the finger, the pattern of the
  crossings changes, and stars go out and light up. This is only a look: it is free. Lift the finger, and the value
  stays; that costs one edit, no matter how far the dial was turned. Turned back to where it was, it costs nothing.
- **Or press a value.** Under the picture stands a row with every dial of the level. Press a dial, then its value in the
  second row. One press on a value is one edit.
- **Check.** When every ringed point carries a star and no crossed-out point does, press Check.

A tap on a star or a point of the sky tells which gratings light it. Nothing that only looks costs an edit. The same is
possible without touch: a hardware keyboard and VoiceOver reach every dial, value and marked point.

The interaction never decides the rules. It only produces the normalized actions of R03-G22-01, so the same action list
gives the same play whatever the input method.

## What the model says about sizes [M]

All 100 levels, start settings, authored camera: 600 dials, 520 of them free; two for each of the 300 layers. Predicted
values, least / median / most in points.

| Target | 390 × 844 | 844 × 390 | 1,024 × 768 |
|---|---|---|---|
| dial, width | 32.9 / 38.4 / 46.9 | 25.7 / 33.2 / 47.7 | 50.6 / 65.3 / 93.9 |
| dial, height | 39.2 / 43.3 / 52.2 | 31.9 / 37.1 / 46.8 | 62.9 / 73.0 / 92.2 |
| nearest other dial, centre to centre | 44.7 / 49.2 / 57.7 | 36.7 / 42.4 / 53.2 | 72.4 / 83.5 / 104.8 |
| centre of a dial to its rim | 21.1 / 23.3 / 27.7 | 17.3 / 20.4 / 26.4 | 34.1 / 40.1 / 51.9 |
| one rotation sector, along the ring | 10.9 / 11.9 / 13.9 | 9.1 / 10.4 / 13.3 | 17.9 / 20.5 / 26.1 |
| one offset sector, along the ring | 14.1 / 24.6 / 36.3 | 11.6 / 22.7 / 33.3 | 22.9 / 44.7 / 65.7 |
| neighbouring sky points, across | 8.7 / 18.5 / 29.0 | 8.0 / 17.1 / 27.2 | 15.7 / 33.7 / 53.5 |
| cap of a star, width | 8.2 / 12.2 / 17.5 | 7.5 / 12.2 / 16.1 | 14.8 / 24.0 / 31.6 |

- On the iPad window every dial is at least 44 × 44 points as drawn. On the upright phone 574 of 600 are not, but no two
  dial centres are nearer than 44.7 points, so the picker's 22-point radius gives each dial a target of its own of 44
  points. On the sideways phone 365 of 600 dials have a neighbour nearer than 44 points: there the button rows are the
  sure way.
- **No single sector is a fair target** (10.9 points on the phone). A dial is turned as a whole; it is never set by
  tapping a sector.
- The curriculum: 2, 3 and 4 layers in 20, 60 and 20 levels; one locked layer in 40; so 2 or 3 free layers, 4 or 6 free
  dials. Periods 3 … 6; 16 … 144 sky points; 2 … 10 marked points. The stored solutions need 391 edits; budgets are 4 …
  8, always 2 or 3 above the solution. At most 12 stars at once, in the 491 settings of the solutions and in every other
  setting a player can reach (exact, checklist); eleven levels reach 12.
- Every one of the 391 stored edits moves its dial by a single place. A player does not know that: an edit of a
  rotation dial to any other value moves it 2.29 places on average.

## Clarifications

### Session 2026-12-27

The lead decided the five open points of the draft under the owner's standing delegation; O1 … O5 are now Q1 … Q5.

- **Q1: What does a turning dial show, and when is the edit spent?** → A: the picture follows the turn live, and
  lifting the finger sends one edit with the final value; back at the first value nothing is sent. Keys do the same: →
  and ← move the candidate, which the picture shows, and Return sends it.
  - Rejected: one edit per place while turning. A turn by four places would cost the whole budget of mo-001 (4) for what
    the rules sell as one edit; touch, key and button would then cost differently.
  - Rejected: show nothing until the finger is lifted. The design asks to rotate "until interference reveals" the
    points; a blind dial would turn that into guessing.
  - Consequence to accept: one dial can be tried in all its values for free. One dial alone solves only levels that need
    one edit, such as mo-001. Later levels need up to 6.
- **Q2: Which way does the finger turn a dial?** → A: around the dial, clockwise to the next higher value, 24
  points of travel along the ring per place, from 8 points off the centre outward; at the centre, or with the dial edge
  on, sideways travel (right is higher).
  - The twist rule of the first games needs 22 points from centre to rim. 88 of 600 dials miss that on the upright
    phone and 437 on the sideways one; at 8 points none does [M]. Photon Orchard uses the same 8.
  - Rejected: sideways travel only. It is simpler, but the raised sector then does not follow the finger.
  - Rejected: the sector under the finger is the value. A sector is 10.9 points wide.
- **Q3: What does a tap on the sky do?** → A: it reads the star or point and changes nothing, not even the
  selected dial.
  - Rejected: sky points as a second kind of selection. There is nothing to do with a selected point, the highlight
    would have to light parts of a few pixels, and the chosen dial would be lost each time the player looks.
- **Q4: Does the picture show the verdict before Check, also of a preview?** → A: yes, as R03-G22-04 and
  R03-G22-05 draw it and as Phase Garden and Pendulum Timeglass do; the words say "preview" until the value is set.
  - Rejected: hide hoop and rods until Check. Rings, stars and pips already show the same facts, the recorded stills
    would change, and a solved preview would look unsolved.
- **Q5: Which part of a selected dial is lit, and how strongly?** → A: the whole dial (all sectors with needle
  or glyph), each colour doubled (gain 1.0), normal and with Increase Contrast.
  - At gain 0.5, Photon Orchard's value, the lit dial stands only 0.018 above the lightest unlit dial of its level in
    mean encoded luminance; at 0.25 in 264 of 600 cases it is not lighter at all. At 1.0 it is at least 0.078 lighter
    (0.054 with Increase Contrast) [M].
  - Rejected: light only the raised sector (31 pixels at 256 × 256) or only needle or glyph. Earlier games showed that
    small lit parts are not found at once.
  - Rejected: also light the grating of the layer. Its bars cross every star, and the visibility rule of R03-G22-05
    leaves them no room. A lit plate behind the dial would be a new part and change the recorded stills.

## Amended at plan, 2026-12-27

| Id | Where | Change | Reason |
|---|---|---|---|
| P1 | §Edge Cases | a command during a turn drops the turn and its preview; it does not keep it | the shared `endForCommand()` discards a turn held by a finger |
| P2 | FR-004 | a turn counts from the value of the play and replaces a preview left by keys | the shared flow counts from 0 at each drag |
| P3 | FR-008, input schema, US5, SC-006, §Impossible states, counterexample 4, §Assumptions | 16 frames between starts instead of 10, lowest value 16; a selection waits for a running blend; at rest after 54 frames instead of 64 | 10 frames reach exactly 3 flashes, now also shown for a selection alone (research D1) |
| P4 | FR-010, SC-003 | criterion for the 44-point frames and what holds where they overlap | FR-010 had none |
| P5 | FR-003, §Contradictions, §Proposed files | the wrong "a stray star" is corrected in the Core's `describe`, with its test | one source of readings |
| P6 | SC-001, counterexample 1 | the far turn is four places, with values per level | "farthest value" was not defined |
| P7 | SC-006, SC-007 | cuts and blends are compared, not pixels; luminance without the glow; byte sums on iOS 27 | the beat moves; the glow's knee; lessons of the sibling gates |
| P8 | SC-007 | the blind look uses mo-082 with 12 stars, in both sizes, before stills are committed | the most crowded picture |
| P9 | FR-004 | lock mark of a locked layer; order of the two answers after the end | the shared flow would answer "locked" after the end |
| P10 | SC-006 | at most 2 flashes instead of 3 | the margin is asserted, not only planned |
| P11 | §Shared code, §Proposed files | the frame driver: a pure pacer of this game, no lift | comparison in research D2 |
| P12 | SC-006 | cases 3 and 4 named: mo-016 and mo-082 | the walks with the largest swings |
| P13 | FR-002 | what is picked during a blend; one pickable more, 47 and 311 | the drawing shows stars of two settings; the console is a blocker of its own |

## Corrected at checklist, 2026-12-27

| Id | Where | Change |
|---|---|---|
| F1 | contract §Experience | the code block of the lit drawing had two functions inside comments |
| F2 | §Edge Cases, FR-009, SC-001 | a command during a touch: what Escape, Return and an arrow still do, and that the rest of the touch clears nothing |
| F3 | FR-008, §Impossible states, counterexample 4 | the bound of 2 flashes counts the late swing of an earlier blend; that is why it is 16 and not 12 frames |
| F4 | FR-008, §Edge Cases, §Impossible states | changes that a system setting causes are named as exceptions |
| F5 | §Edge Cases, SC-006, §Handed to later gates | the flat fallback gets its length from the drawing, with tests |
| F6 | plan §CI groups | Moire Observatory moves to CI group i |
| F7 | plan §Run-checks, research D10 | the whole Core bundle runs after the change of `describe` |
| F8 | FR-010, SC-003 | overlaps on both phone windows, larger text, the frame of the sky, a dial seen from behind |
| F9 | §What the model says, FR-002, FR-007 | counts over all settings a player can reach, and during a blend |
| F10 | FR-007, SC-007 | a measured margin decides; what follows a wrong answer of the blind look |
| F11 | SC-005 | the assistive partner of a dropped turn |
| F12 | §Edge Cases, §Replay | a drag after the end does not orbit; arrows after the end |
| F13 | SC-006, §What the flash model says | one figure for the largest region change |
| F14 | FR-003, §Proposed files | the lock mark of a free layer; three files that were missing |

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn a dial (Priority: P1)

The player turns a dial with a finger. The grating follows, stars go out and light up, and lifting the finger keeps the
value for one edit.

**Why this priority**: it is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of drags on a compiled level gives a known action list and final fingerprint.

**Acceptance Scenarios**:

1. **Given** mo-001 at its start (5 × 6 points, periods 3 and 4, layer 0 at rotation 5), **When** the rotation dial of
   layer 0 is turned anticlockwise by 24 points of travel and let go, **Then** exactly one
   `setRotation(layer: "l0", value: 4, tick:)` is sent, one of 4 edits is spent, and all four targets carry a star.
2. **Given** that turn in progress, **When** the finger turns on to rotation 1 and back to 5 before it is lifted,
   **Then** nothing is sent and no edit is spent.
3. **Given** the start, **When** the dial is turned from rotation 5 to 1 (four places) and let go, **Then** one edit is
   sent and one is spent, as for one place.
4. **Given** a turn in progress, **When** a second finger lands or the system cancels the touch, **Then** the preview is
   dropped, the picture returns to the setting of the play, and nothing is sent.

---

### User Story 2 - Choose the value on the buttons (Priority: P1)

Under the picture stands a row of buttons, one for each dial. A press picks a dial and opens a second row with its
values. One press on a value sets it.

**Why this priority**: on a phone the dials are small, sideways nearer than 44 points to each other; no action may
have a smaller target as its only way.

**Independent test**: transcripts of button presses give the action lists of the touch transcripts; sizes are measured
in the simulator.

**Acceptance Scenarios**:

1. **Given** mo-001 at its start, **When** "layer 0, turn" and then "4" is pressed, **Then** the same single action is
   sent as in User Story 1 and the same edit is spent.
2. **Given** any selection, **When** a dial button is pressed, **Then** that dial is selected, lit in the picture and
   read out, and nothing is sent.
3. **Given** a dial with a preview set by key, **When** a value is pressed, **Then** exactly that value is sent once and
   the preview is gone.

---

### User Story 3 - Read the sky and look around (Priority: P1)

A tap on a star, a ringed or crossed-out point or any other point of the sky reads it: what it is, whether it is a star
and which gratings light it. A drag that starts anywhere but on a free dial orbits within limits; a pinch zooms; a
double tap on empty space or "Reset view" returns to the authored view.

**Why this priority**: caps, bars and points lie behind each other; knowing which grating misses a target is how the
player plans.

**Independent test**: host transcripts of taps on fixture points give the expected texts; camera transcripts keep the
limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** mo-001 at its target setting in the authored view on 390 × 844, **When** the cap of the star at point
   (0, 2) is tapped at its centre, **Then** that star is read. The board behind the cap's centre is at column −1,
   outside the sky [M], so the cap must win.
2. **Given** a grating bar between the finger and the board, **When** the sky is tapped there, **Then** the point of the
   board is read; bars and balls never take a tap.
3. **Given** a dial selected, **When** the sky is tapped, **Then** the dial stays selected and lit, and nothing is sent.
4. **Given** a drag from the sky, a locked dial or empty space, **When** it moves, **Then** yaw and pitch change at
   π/600 rad per point within the limits; the play never changes.
5. **Given** the camera behind the board, **When** the console is touched, **Then** no dial is taken; the drag orbits.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every dial, value and marked point, and uses
undo, redo, restart, check and reset view, with the same actions and costs as touch.

**Why this priority**: the app's accessibility promise; every experience is fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the intents of the touch transcripts give the same
action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** the rotation dial of layer 0 of mo-001 selected, **When** ← is pressed and then Return, **Then** one
   `setRotation` with value 4 is sent; the candidate was shown and read before, free of charge.
2. **Given** that dial, **When** ← is pressed four times and then Return, **Then** still one action with value 1 is
   sent.
3. **Given** VoiceOver on a dial's element, **When** the user swipes up or down, **Then** the candidate moves by one
   place and is read as a preview; the action "Set" sends it.
4. **Given** VoiceOver on the "Sky" element, **When** the user swipes, **Then** the next target, forbidden point or
   stray star is read.
5. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed or the matching action is chosen, **Then** undo, redo,
   restart or commit is sent once at the current action tick.

---

### User Story 5 - Clear answers and a calm picture (Priority: P2)

When the rules refuse an action, the player sees the cue and hears why, and nothing changes. However fast the player
turns, edits or changes direction, the picture never flashes; with Reduce Motion it never moves between two settings.

**Why this priority**: a refusal must never look like a broken control, and flashing is a safety matter.

**Independent test**: one transcript per refusal reason gives its cue and text with an unchanged fingerprint; host
series and simulator frames of the fastest input keep the flash rules.

**Acceptance Scenarios**:

1. **Given** mo-041 with its locked layer 1, **When** a drag starts on one of that layer's dials, **Then** `lockDial`
   and "Layer 1 is locked" are given once, the drag orbits, and no edit is spent.
2. **Given** mo-001 after four accepted edits, **When** a fifth is tried, **Then** the rules refuse with
   `budgetExhausted`; `flashBudget` and the shared no-moves text are given, and the picture shows the play's setting.
3. **Given** an input that asks for another setting, selection or level at every frame, **When** 180 frames pass,
   **Then** any two changes of the picture start at least 16 frames apart, and the last wanted state is at rest at most
   54 frames after it last changed.
4. **Given** a running change, **When** Reduce Motion is switched on, **Then** the picture shows the end of that change
   at once and stays there until the next change is due, which is not before the planned end of the blend.
5. **Given** any level at 256 × 256 pixels, **When** one of its dials is selected, **Then** that dial is the lightest of
   the console, and its raised sector can still be told from the others.

---

### Edge Cases

- **A turn past the end of a dial.** Both dials wrap. The count is limited to one turn less one place either way (7 for
  rotation, p − 1 for offset), so each value is reached both ways and the count
  never passes the limit. The shared gesture limits the count, not the travel: after a turn far beyond the limit the
  way back first uses up the excess (corrected at implement, 2026-12-27).
- **A turn over 0 places** ends without an action, a cue or an announcement other than the dial's reading.
- **A press on a dial that never moves 10 points** is a tap when lifted within 0.3 s: it selects and reads. Held longer
  it does nothing.
- **A preview left by keys.** It stays, is shown and read as "preview, not set" until Return or "Set" sends it, or
  Escape, another dial, a button press, undo, redo, restart or check drops it. Check judges the setting of the play,
  never a preview.
- **A command during a touch** (key, button, accessibility). It first ends what the touch holds: a turn in progress is
  dropped with its preview; a preview left by keys stays, unless this turn had replaced it: then it does not come back.
  Then the command runs, and it counts from the value of the play. Escape during a turn is used up by dropping the turn
  and keeps the selection; Return during a turn has nothing left to send. The rest of that touch does nothing: its lift
  sends nothing, selects nothing and clears nothing, also when it began on empty space. An orbit or pinch that has begun
  may go on.
- **The value that is already set**, pressed in the row: it is sent, the rules refuse it as `unchanged`: no edit, no
  cue.
- **A preview after the last edit is spent.** Turning is still free to look at. Letting go is sent and refused; the
  picture returns to the play's setting.
- **A finished level.** A drag on a dial, or an arrow, explains once that the level has ended and previews nothing.
  After such a drag the view stays still until the finger is lifted (shared flow). Taps, the sky and the camera work as
  before.
- **A dial behind something.** A cap or bar can cover a dial in a steep view: from pitch 0.6 upward the caps of some sky
  points reach over a dial in at least 87 levels [M]. The nearest hit wins; rows, keys and elements reach every dial.
- **A dial seen from behind or edge on.** The board hides it. It is no target, and the 22-point fallback must not
  reach it through the board. Half of all orbit directions look at the back [M].
- **Between two dials.** A surface hit wins; without one the nearest dial within `touchRadius`. The gap belongs to the
  nearer dial, so on the upright phone each has at least 44 points.
- **Two sky points under one finger.** Points are 8.7 … 29 points apart on the phone. The exact ray decides, and a wrong
  reading costs nothing. The Sky element and the S key reach each marked point.
- **A dial, star or point outside the view** has no accessibility element until it returns. Rows, keys and "Reset view"
  still work.
- **A change of several dials at once** (restart, a level with another setting) cannot be blended by the drawing: it
  is a cut with its distance.
- **Turning during a running change.** The running change is finished first; then the newest wanted value follows in one
  change, whatever lies between. Values passed in between may never be drawn.
- **Reduce Motion switched on during a change:** the drawing shows its end at once. This one jump comes from the
  setting, not from play, and may lie nearer than 16 frames to the change's start; the pacer counts on from that start,
  and the next change waits for the planned end of the blend. Switched off: the next change is a blend again.
- **Input with a picture or play of another level** clears selection and preview, sends nothing and picks nothing. The
  controller keeps its own level.
- **A new level.** Selection and preview clear, the camera returns to the authored view of the new level. The old
  picture stays until its running change is done and the cut is due; nothing of the new level is handed to the old
  drawing.
- **Restored play.** The play comes back as saved. The first picture shows its setting at once, nothing is selected, no
  preview exists and the view is the authored one, even if the app was left in the middle of a turn.
- **Fallback drawing** (no lit programs): same camera, same setting and preview. It has no highlight; row and words
  carry the selection.
  - Every change is a cut from the frame on which `fallbackReason` is set: the caller hands length 0 to the pacer. The
    drawing says so itself (`pacedLength`), so that no caller has to know the rule. A blend that runs at that moment
    stands still at its end, and the pacer waits for its planned end.
  - A change of selection still counts as a start there, although nothing is seen: it may hold back the next change by
    up to 15 frames. That is accepted; the pacer needs no second kind of state.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2206-001** (one controller): One value-type controller MUST map pointer, button, key and accessibility input
  to R03-G22-01 actions, selection, preview, camera, cues and announcements, with no screen. It is built on the shared
  twist-control flow. Every output MUST carry selection and preview as they are **after** the input.
- **FR-R03G2206-002** (depth pick): A touch-down MUST pick at most one part through the shared picker, on the setting as
  drawn and with the camera and window it is drawn with. The nearest hit wins. During a blend these are the dials of the
  setting it moves to and the stars of both settings, as the drawing shows them.
  - Pickables: each dial (its sectors, its needle or glyph and an undrawn disc over its hole, from `dialPlaces`), each
    lock mark (it stands for its layer and is read), each star (cap and mast) and one sky field over the board. Board
    rim, console and back are blockers. Gratings, tags, posts, rings, frame, pips and verdict are passed through.
  - A hit on the sky field stands for the nearest sky point. A hit on a star stands for that star.
  - With no surface hit, the shared fallback takes the nearest dial that faces the viewer, or star, within `touchRadius`
    (22 points or more). The sky field and blockers never win it. A surface hit on the console between two dials also
    asks the fallback, so that the gap belongs to a dial.
  - At most 47 pickables in the curriculum (16 + 4 + 24 + 3 [M]) at rest, in every setting a player can reach. During a
    blend the stars of both settings count: at most 24 stars and 66 pickables [M, checklist]. Under the rules 311 in
    both cases, because a star of both settings stands in it once; the picker takes 4,096.
- **FR-R03G2206-003** (tap reads): A tap MUST read and MUST send no action. On a dial it selects that dial; on a locked
  dial it reads the layer too. On a lock mark, of a free or a locked layer, it reads the layer and selects its rotation
  dial. On the sky it reads the point and keeps the selection. On empty space it clears selection and preview.
  - Readings MUST agree with `MoireObservatorySky` in every fact, name layers, values and points by number, and never
    depend on colour. A lit forbidden point MUST be called a forbidden star, not a stray one, by
    `MoireObservatorySky.describe(_:_:point:)` itself and by every text of this feature.
- **FR-R03G2206-004** (turning a dial): A drag that starts on a free dial of an open play MUST select it and preview
  the value the play has plus count, wrapped (a preview left by keys is replaced), where count is the travel around
  the ring at `stepTravel` points per place, rounded half away from zero and limited to places − 1 either way;
  clockwise is higher as seen from the front. Within 8 points of the centre or without a usable ring, travel to the
  right is higher.
  - Lifting the finger MUST send exactly one `setRotation` or `setOffset` with the final value, or nothing when the
    value is the play's. A preview MUST never change the play, its fingerprint or its history.
  - A drag from a dial or lock mark of a locked layer MUST give the cue and text once and then orbit. After the end of
    the play a drag on any dial, locked ones included, MUST give the text of `levelEnded` once instead.
- **FR-R03G2206-005** (button rows): A dial row MUST always show one button per dial of the level, locked ones included
  (4 … 8), and while a dial is selected a value row MUST show one button per value (8 for rotation, p for offset). Every
  button is at least 44 by 44 points.
  - A dial button shows the layer's glyph shape, "turn" or "shift", the value in use, a lock symbol, and the focus frame
    when selected. A value button shows its number and marks the value in use and a preview by different shapes and
    words. A press on a value MUST send exactly one action, whatever the dial has.
  - Both rows are the shared `PuzzleSlotStrip`. Eight touching cells need 352 of the 366 points the panel leaves on a
    390-point window. On a narrower window a row wraps.
- **FR-R03G2206-006** (camera): Any other drag MUST orbit the bounded camera at π/600 rad per point, a pinch MUST change
  the distance, "Reset view" and a double tap on empty space MUST restore the authored view. Limits are the shared ones:
  yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 … 4 radii of the scene (more in portrait).
  - Camera changes never change play, selection or preview, and are not paced: they follow the finger.
  - The lit drawing and its flat fallback MUST use the same camera and window shape; with none set, the lit drawing
    keeps the R03-G22-05 picture bit for bit. In a view narrower than high the fallback MUST show the whole scene.
- **FR-R03G2206-007** (highlight): The drawing MUST show the selected dial with the shared highlight on all its sectors
  and its needle or glyph: each colour times 1 + gain after its cap, so the raised sector keeps its ratio to the others.
  - At gain 1.0 the mean encoded luminance over the visible pixels of the dial MUST rise by at least 0.10 in the normal
    look and 0.08 with Increase Contrast (predicted least 0.134 and 0.102 [M]), at 256 × 256 and at 390 × 844 pixels.
    The brightest lit part reaches 0.40, below the 0.42 of a stray star; the glow of R03-G22-05 adds at most 0.0142.
  - The lit dial MUST be lighter in the mean than every other dial of its level by at least 0.04, encoded (predicted
    least 0.078 and 0.054 [M]; the parity test allows 0.008).
  - Bars, balls, tags, sky and stars are not lit. In the authored view no star of the 491 stored settings has a dial
    within 3 pixels at 256 × 256 [M], so there the star rules of R03-G22-05 hold with a highlight as without. In other
    settings a player can reach, two sky points come nearer, both 2.8 pixels by the box of the cap: (2, 0) of mo-069 and
    (3, 0) of mo-076 [M, checklist]. For them the figures of the next point apply.
  - **What is not claimed:** for these two points, and for a camera that looks down from pitch 0.6 or more, where caps
    pass in front of the dials. A target star then keeps a contrast of 1.72 against the lightest lit sector, but a stray
    star only 1.04 and a forbidden one less than 1. Its shape, the mast and the words still tell it; resetting the view
    separates them.
  - Selection is always also given by the focus frame of the row and in words. With nothing selected, no camera set and
    the same size the picture is bit-identical to R03-G22-05.
- **FR-R03G2206-008** (calm pacing): Every change of the picture MUST go through one frame-indexed paced state: level,
  setting with preview, selection and highlight gain. It is held by the shared `BlendPacer`.
  - A wanted setting that differs from the drawn one in one dial is a blend with the length R03-G22-05 gives (22 … 27
    frames in the curriculum). Any other setting, another level, Reduce Motion or the fallback: a cut.
  - A blend that has begun is finished first; then the newest wanted state follows. A change of selection or
    gain waits for the end of a running blend too; when it comes with a new setting it is lit from that blend's first
    frame. Row and words show the selection at once.
  - The start of any change (blend, cut or highlight) MUST lie at least `cutGap` frames after the start of the last one.
    With the standard 16 frames, 60 frames hold at most 4 starts. A blend that began before them may still swing a
    region inside them, so at most 5 swings and 2 flashes. The first picture is drawn at once.
  - **Exceptions, caused by a setting and not by play:** Reduce Motion switched on or a new quality tier ends a running
    blend at once; that is the late swing counted above, not a further one. Increase Contrast switched, or the lit
    programs lost, changes the look of the whole picture at once and is not paced: one swing more, so at most 3 flashes,
    the limit, in the second of the switch.
  - A wanted state that no longer changes MUST be at rest after at most twice the blend length, 54 frames.
  - The frame index is supplied by the caller and advances at most 60 times a second, also on a 120 Hz display. An index
    that falls back never draws the wanted state at once.
- **FR-R03G2206-009** (keyboard): A keyboard map MUST give the same actions as touch for the same intent:
  - Tab and Shift-Tab: next or previous dial, locked ones included (wrapping); → and ←: candidate one place higher or
    lower (free, wrapping, shown and read); Return: set it; Escape: drop the preview or the turn in progress, or with
    none of them the selection;
  - S and Shift-S: read the next or previous marked point or stray star;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check; 0: reset view.
  - →, ← or Return with no dial selected send nothing and announce "Select a dial first". Return without a preview sends
    nothing and reads the dial. → and ← on a locked dial give the cue and text of `lockedLayer` and preview nothing.
- **FR-R03G2206-010** (assistive elements): Accessibility MUST expose one adjustable element per dial, one adjustable
  "Sky" element (at most 9 together) and the buttons of the two rows.
  - Dial: label "Layer k, turn" or "Layer k, shift"; value: the value in use, "preview v, not set" when there is one,
    and "locked". Adjust selects the dial and moves the candidate by one place. Activate selects and reads. Actions:
    "Set", Undo, Redo, Restart, Check. A locked dial is static text with the history actions.
  - Sky: value: how many targets carry a star and the verdict in words; adjust reads the next marked point or stray
    star.
  - Focus alone selects nothing and sends nothing. An action for an unknown element id MUST change nothing, not even a
    running touch.
  - Frames come from the shared projection. The frame of every element in the view MUST be at least 44 × 44 points; the
    shared view grows a smaller one about its centre and pushes it back into the window. Grown frames of neighbouring
    dials overlap: 341 pairs upright, 656 sideways and 300 on the wide window, by 0.04, 0.15 and 0.09 of a frame at most
    (corrected at implement, 2026-12-27): the model boxed the projected ring, the shared projection boxes the corners
    of the world box.
    - An action goes to an element by its id, never by a place on the screen. At the default text size the centre of
      each dial MUST lie outside every other dial's frame. At larger text sizes the shared view grows frames up to 79
      points; then more of them overlap, sideways the centres may be covered too, and only order and id tell them apart.
    - The frame of the sky is the box of a slanted board: on mo-076 it holds the centre of one dial in both wide windows
      [M]. That is allowed; the dials come first.
    - A dial seen from behind keeps its element while its frame is in the window: the action needs no sight of it.
    - Order: the dials by layer, turn before shift, then the sky.
  - "Reset view" is a container action while the camera is moved.
- **FR-R03G2206-011** (refusals and costs): Every refused action MUST surface its cue and the text of the fixed table
  (§Replay, invalid actions, UI and limits), leave the play unchanged, drop the preview, and never be retried. The same
  intent MUST cost the same whatever the input method: one edit per accepted `setRotation` or `setOffset`, nothing for
  anything else.
- **FR-R03G2206-012** (replay, saving and evidence): Pointer, button, keyboard and accessibility transcripts MUST replay
  deterministically to the same action list, fingerprint and `MoireObservatoryReplay` digest, on the host and on the
  iOS 27.2 simulator (iOS 26.5 at X-R03-G22).
  - Only the play is saved. Selection, preview, camera, read point and pacing state MUST never be stored.
  - Real GL stills of a selected rotation dial, a selected offset dial and a previewed turn MUST be captured offscreen
    for three levels and stored as PNG with their SHA-256. They are code-only procedural renderer output, never mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of travel per place | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | light added to the selected dial, share of its own | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 1.0 |
| `contrastGain` | the same under Increase Contrast | `highlightGain` … 1.0 | 1.0 |
| `cutGap` | frames between the starts of two changes | 16 … 60 | 16 |

The first three are the shared input settings. Invalid or non-finite values are refused with reason code `r3-g22.input`.
The lower end of `cutGap` lies above the handed-over 10 frames, so no setting can take the margin away.

Fixed values, not settings: the 8 points round a dial's centre; the camera rate; drag start 10 points and double-tap
interval 0.3 s (shared recognizers); the rows' 44 points; clockwise = higher.

### Key Entities

- **PointerEvent** (shared, unchanged): phase, pointer id, location in points, timestamp.
- **Dial control**: a layer and one of its two dials, with the number of its places.
- **Selection**: one dial, or nothing.
- **Preview**: a dial with a value that is shown and read but not set; at most one, always of the selected dial.
- **Sky reading**: a sky point; an answer, not a state.
- **Drawn state**: level, setting with preview, selection and gain as the picture shows them, or a frame of a change.
- **Interaction output**: actions to apply, selection, preview, camera, cues and announcements, all after the input.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2206-001** (touch transcripts): 20 of 20 scripted touch transcripts give exactly the expected action lists
  and final fingerprints on the host and on iOS 27.2: four levels (mo-001, mo-021, mo-041, mo-081) × five gestures
  (one place and let go; four places on and let go; out and back; dropped by a second finger; orbit, then turn).
  Window 390 × 844, authored view, touch radius 22, the level's start.
  - "Four places on" turns the rotation dial of layer 0 by 96 points of travel, for one edit: 5 → 1 on mo-001, 7 → 3 on
    mo-021 and mo-081, 1 → 5 on mo-041. By key it is → four times and Return, by button one press.
  - The stored solutions of the four levels, played by turning dials, end solved with 1, 3, 4 and 6 edits.
  - One more transcript on mo-041 gives a key, a button press and an accessibility command, each during a turn: lifting
    the finger adds nothing. Two host cases beside it: Escape during a turn keeps the selection, and Tab during a press
    on empty space keeps the dial it chose after the lift. An accessibility action with an unknown id during a turn
    changes nothing.
- **SC-R03G2206-002** (picking): On three levels (mo-001, mo-041, mo-081) at their start, 390 × 844, authored view,
  touch radius 22, 100 % of 64 points per level (the 8 × 8 lattice of cell centres over the screen rectangle of the
  scene) pick what an independent ray test names. No tap in 192 sends an action.
  - Every star of the start and target settings of the three levels is picked at the centre of its cap. In the whole
    curriculum the board behind the cap's centre names another point for 457 of 510 stars at this size [M].
  - From behind (yaw 0.6 + π) no point of the console picks a dial, with and without the fallback.
- **SC-R03G2206-003** (target sizes): For 2 … 4 layers and periods 2 … 6, at 390, 375 and 320 points width and the
  default text size, every dial and value button is at least 44 × 44 points and none overlap. All 520 free dials and
  each of their values are reachable by row and by key. On 390 × 844 the centres of any two dials of a level are at
  least 44 points apart in the authored view.
  - Over all 100 levels at 390 × 844, 844 × 390 and 1,024 × 768 in the authored view, all 700 element frames are at
    least 44 × 44 points and inside the window, and the centre of every dial lies outside the frame of every other dial
    at the default text size (least distance measured on the host 20.1, 11.6 and 34.7 points). A sky frame over a
    dial's centre is counted and printed (predicted 0, 1 and 1). How many frames overlap is printed, not limited (341,
    656 and 300 pairs on the host, corrected at implement, 2026-12-27).
- **SC-R03G2206-004** (camera): Camera transcripts on mo-041 (390 × 844 and 844 × 390) keep yaw, pitch and distance
  within the limits for every event; a reset returns the authored view exactly; lit and flat drawing use the same camera
  after each event; no camera transcript changes the fingerprint. The flat drawing of mo-081 at 390 × 844 pixels leaves
  no vertex of the scene outside the view.
- **SC-R03G2206-005** (parity and refusals): Keyboard, button and accessibility transcripts of the intents of SC-001
  give identical action lists and edit counts (20 of 20 each). The partner of the orbit is "Reset view". The partner of
  the second finger is Escape by key; by accessibility, which has no Escape, it is one adjustment and the opposite one,
  back to the play's value. A transcript of 11 cases covers all nine refusal reasons: each gives its cue and text and an
  unchanged fingerprint.

  | Case | Level and state |
  |---|---|
  | `levelEnded`, solved | mo-001 after its solution and an accepted Check |
  | `levelEnded`, impossible | the fixture `r03-g22-cx-parity` after Check |
  | `staleTick` | mo-001, the tick of the last accepted action again (raw) |
  | `unknownLayer` | mo-001 (2 layers), a raw edit of "l2" |
  | `valueOutOfRange` | mo-001, a raw rotation of 8 |
  | `lockedLayer`, by drag and by value button | mo-041, layer 1 |
  | `unchanged` | mo-001 at its start, rotation of layer 0, "5" pressed |
  | `budgetExhausted` | mo-001 after four edits, a fifth pressed |
  | `nothingToUndo`, `nothingToRedo` | mo-001 at its start |

  "Raw" cases cannot come from the input itself. The test gives the action to the play and its refusal to the
  controller, so that the text table is covered as well.
- **SC-R03G2206-006** (calm picture):
  - Host, exact: under the fastest input (a new wanted state at every frame, 180 frames; alternating values of one dial,
    of two dials, selections, gains, levels, all mixed, wishes that replace each other while they wait, with and without
    Reduce Motion) no two changes start less than 16 frames apart, no blend is broken off by a new wish, and the last
    wanted state is at rest at most 54 frames after it last changed. Reduce Motion switched on and off during a change
    gives what the edge case says. A series whose length turns to 0 in the middle of a blend, as at a lost program,
    plays that blend to its end and then only cuts, 16 frames apart.
  - Simulator, iOS 27.2: 180 frames at 128 × 128, authored view, through the pacer, with and without Reduce Motion, in
    eight cases. Five have a new wish at every frame: mo-001, layer 0 to and fro between rotations 5 and 4; mo-001 with
    a seeded walk over all values of all its dials and over its selections; mo-016 after its first stored edit, layer 0
    to and fro between rotations 4 and 0 (the largest region change of the model, 0.21); mo-082 at its start with the
    selection changing between the shift dial of layer 3 and the turn dial of layer 1; mo-001 changing with mo-021.
    Three more cases replay the worst orders that the model found on settings a player made, with wishes that replace
    each other (research D1): on mo-015 and on mo-026 an edit, then restart and undo by turns; on mo-015 an edit with
    changing light and a restart. No 8 × 8 region flashes more than 2 times in any 60-frame window (shared
    `FlashCounter`); 3 is the limit of the safety rule and stays the margin. If a case shows more than 2, `cutGap` is
    raised and the series are run again; the bound is never raised. The largest region change is printed and, over the
    five first cases, is at least 0.1, so that an empty picture cannot pass. The cuts and blends the drawing took are
    compared with the pacer's answers; pixels are not, because the beat moves too. In one more test a drawing without
    its lit programs gives `pacedLength` 0, and 60 frames of alternating edits reach it as cuts only.
- **SC-R03G2206-007** (highlight and base stills): On iOS 27.2, authored view, mo-001, mo-041 and mo-081 at their start:
  - all luminance is read without the glow, whose soft knee adds up to 0.0142;
  - every dial, selected in turn, matches its CPU twin within 2/255 and keeps the bounds of FR-007 in both looks, over
    the visible pixels of the dial (186 or more at 256 × 256 [M]) that agree with the twin before the highlight. These
    are at least 90 % of them: a pixel on an outline may show its neighbour on the GPU (corrected at implement,
    2026-12-27);
  - the raised sector stays at least 2.2 times as luminous as the mean of the others (predicted 2.30 without and with
    the highlight [M]);
  - what decides is the measured margin of FR-007. In addition, before any still is committed, a person or agent who
    does not know the selection names the lit dial on mo-082, eight dials and 12 stars after its stored solution, one of
    the two most crowded pictures of the curriculum (mo-091 is the other), at 256 × 256 and at 390 × 844 pixels, from
    the picture alone, and says whether the stars can still be told apart; the answer is written into the task and into
    quickstart.md. The count of the stars is recorded and decides nothing here. After a wrong or unsure answer no still
    is committed: the own shape of R03-G22-07 is brought forward into this gate as a new task, and the look is repeated.
    The gain is not raised;
  - with nothing selected, no camera set and 256 × 256 the five R03-G22-05 stills are byte-identical to `SHA256SUMS` on
    iOS 27; on every version a picture before a highlight and after it was cleared is byte-identical.
- **SC-R03G2206-008** (replay and stills): A transcript replayed twice, and on host and iOS 27.2, gives the same action
  list, fingerprint and replay digest; the digest of the fixture transcripts is pinned. A play saved and restored
  during a turn equals the play before the turn. Nine stills (mo-001, mo-041, mo-081 × selected rotation dial,
  selected offset dial, previewed turn at rest) are stored at 256 × 256 with their SHA-256 under
  `docs/apps/moire-observatory/stills-input/ios27/`.

## What the flash model says [M]

Settings the player can make, not only stored ones: 80 walks in 20 levels (every fifth), 40 with random values of random
free dials and 40 to and fro on one dial, each 120 frames at 128 × 128 pixels with the glow of the first quality tier.
These walks hold no highlight change and no level change; the second table does.

| Picture | Walks by most flashes in 60 frames (0 / 1 / 2 / 3 / more) |
|---|---|
| random, blends one after another without a rest | 34 / 6 / 0 / 0 / 0 |
| random, cuts every 10 frames (Reduce Motion, fallback) | 30 / 5 / 5 / 0 / 0 |
| to and fro, blends without a rest | 31 / 7 / 2 / 0 / 0 |
| to and fro, cuts every 10 frames | 33 / 0 / 0 / 7 / 0 |

- The largest change of a region is 0.209 (mo-016; 0.210 in the run repeated at plan). A change of 0.1 counts as a
  swing; 18 of 80 walks have one.
- No blend swings a region of the picture twice, so no rest before an opposite turn is needed: 0, 6 and 10 frames of
  rest all stay at 2 flashes or fewer. This differs from Phase Garden, whose steps need 6.
- **Cuts to and fro reach 3 flashes, the limit, without a margin.** The 10 frames set the worst case and must never
  shrink. This feature uses 16 (FR-008).
- Lighting a dial changes a region by up to 0.150 (corrected at analyze; the first walks gave 0.121), which is a swing
  of its own. So the selection must be paced together with the setting, not beside it (FR-008). In regions that hold a
  dial a blend changes at most 0.095 after its first frame.

The model repeated at plan, with selection changes at gain 1.0, level changes and blends that meet a highlight: 66 walks
of 180 frames in 11 levels, every wish served as early as the rule allows (research.md D1).

| Frames between starts, order | Walks by most flashes in 60 frames (0 / 1 / 2 / 3 / more) |
|---|---|
| 10, selection may start in a blend | 38 / 25 / 2 / 1 / 0 |
| 10, everything waits for the blend | 40 / 25 / 0 / 1 / 0 |
| 10, cuts only | 35 / 27 / 3 / 1 / 0 |
| 16, everything waits for the blend | 43 / 22 / 1 / 0 / 0 |
| 16, cuts only | 40 / 24 / 2 / 0 / 0 |

- The 3 at a gap of 10 is a selection that alternates between two dials of mo-082, without any edit.

Both tables serve every wish in its turn. In play the newest wish wins, so a player can choose which picture follows
which. The search of the tasks step (research.md D1) took 393 settings that players reach by up to five edits, over all
100 levels, and 1,572 orders: at a gap of 16 at most 5 swings, 2 flashes. The 5 come from an edit followed by restart
and undo by turns.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps, caller ticks and the caller's frame index.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 programs, added as extra program
  variants, so the recorded base sources stay byte-identical. The uniform vectors are counted by the existing test
  (asserted limit 32).
- **Memory.** One snapshot reference, one flow, one orbit and one pacer: under 1 MB (to be measured). Resting pickables
  are cut once per snapshot; the scene cache does not grow.
- **Performance.** At most one pick per touch-down. A turn costs one picture change per blend, not per place, so fast
  input cannot queue work. R03-G22-05 predicts about one full rebuild per two edits [L]; this gate measures the
  rebuild on the host for the seeded walk of SC-006. Latency and feel are measured only on devices after
  ImplementationLock-100.
- **Short tests.** Transcripts and 180-frame series only; no soak or long replay; no wall-clock assertion on CI.
- **Originality and licensing.** Code and shader change are written for this app; no third-party library or asset.
- **Privacy, no ads.** No input is recorded, logged or sent. No analytics, ad SDK or tracking identifier. Texts are
  English strings in a fixed table, localized later with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G22-01 actions. A game is replayed from its action list, never from pointer
  events or previews. Pointer transcripts are fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. Only two answers are
  given without asking the rules, with the same cue and text: a drag or arrow on a locked dial, and a drag or arrow
  after the end. After the end the second one is given, for a locked dial too.
- **Refusal table** (shared `SceneAnnouncements` wherever one fits). The cue `none` means that no picture is drawn for
  it:

| Reason | Cue | Text |
|---|---|---|
| `levelEnded` | `none` | solved: `SceneAnnouncements.finished`, "Solved — this level is finished"; impossible: "No setting of the gratings shows this constellation" |
| `staleTick` | `none` | nothing |
| `unknownLayer`, `valueOutOfRange` | `shakeDial` | the shared not-possible text |
| `lockedLayer` | `lockDial` | "Layer k is locked" |
| `unchanged` | `none` | "Layer k is already turned to v" or "Layer k is already shifted to v" |
| `budgetExhausted` | `flashBudget` | the shared no-moves text |
| `nothingToUndo`, `nothingToRedo` | `none` | the shared texts |

- **After an accepted action.**
  - Edit: "Layer k turned to v" or "Layer k shifted to v", then the verdict the picture shows in words: "Every target
    is a star", "n of m targets are stars, point x, y is missing", "Forbidden star at x, y" or "s stray stars, a
    allowed".
  - Undo, redo or restart: "Undone", "Redone" or "Restarted", then the same verdict.
  - Check: solved and impossible give the texts above; a failed check gives "Not solved yet" and the verdict.
  - Candidate: "Preview: layer k turned to v, not set", then the verdict of the preview.
- **UI.** This gate supplies the two rows and the scene. The edit counter and the Undo, Redo, Restart and Check buttons
  belong to the later screen. At accessibility text sizes the rows wrap.
- **Limits.** At most 2 pointers; one action per lifted turn, press, key or custom action, none per adjustment; rules'
  limits: 2 … 4 layers, periods 2 … 6, sky 2 … 12 a side, budget 1 … 40.

## Counterexamples (real cases the interaction must catch)

1. **The ticking dial.** If every place a dial passes were an edit, turning layer 0 of mo-001 from rotation 5 to 1 would
   cost 4 of 4 edits instead of 1. The stored solutions would hide the fault, because each of their 391 edits moves by
   one place [M]; only a transcript with a far value finds it (US1 scenario 3, SC-001 "four places on", SC-005).
2. **The star that reads as another point.** Caps stand up to 1.04 in front of the board, and the authored view looks at
   them from the side. A pick that only asks the board names another point for 457 of 510 stars; for the star at (0, 2)
   of mo-001 it names column −1, outside the sky [M]. The reading would name the wrong gratings (SC-002).
3. **The highlight nobody sees.** At gain 0.25, a value inside the shared range, 264 of 600 selected dials are not
   lighter than another dial of the same level, because an offset dial shows more of its raised sector than a rotation
   dial does [M]. A test that only asks "does the dial get lighter" passes; the comparison with the other dials fails
   (SC-007).
4. **The trembling hand.** Under Reduce Motion every change is a cut. A finger trembling on the border between rotations
   5 and 4 can ask for a change at every frame, 30 flashes a second. With 10 frames between starts, 60 frames hold 6
   changes, so 3 flashes, the most that is allowed; the model reaches exactly 3, also when only the selection changes.
   With 16 frames they hold 4 changes, 2 flashes, also when a blend from before still swings. One path past the pacer
   may still break the rule (SC-006).

## Impossible states

- An action sent by a tap, a dial button, a running turn, a camera move or a change of selection or preview.
- Two actions from one lifted turn, press, key press or custom action; an action whose value is the play's own, except
  by a press on that value.
- An accepted edit of a locked layer, or an edit spent by a refusal.
- An accepted action of any kind after the play was solved or found impossible.
- A preview without a selected dial, of a locked dial, or outside the dial's places; two previews at once.
- A preview, selection or camera in the play, its fingerprint or a save.
- Two changes of the picture that start less than 16 frames apart (the jumps of FR-008 that a setting causes are ends of
  a change or a change of look, not starts), or a blend between settings that differ in two dials.
- A reading that disagrees with the shown setting, or a verdict shown in the picture but not in words.
- Lit and flat drawing seen from different cameras.
- A dial picked through the board from behind.

## Shared code and lifts

- **This gate changes nothing in VisualCore.** All pieces named above exist but `BlendPacer`, which the VisualCore
  window of R03-G23-06 brings; the tasks that need it wait for that commit.
- **The frame driver, decided at plan: no lift.** `WavefrontWeaverFrameDriver` only cuts, owns its drawing and lives on
  the main actor. This game needs blends of any length beside cuts and a part that runs on the host. That is the
  shared `BlendPacer` (corrected at analyze, A2; the plan had a pacer of this game's own). The game keeps its picture
  and the rule when a change blends; the drawing plays the pacer's answers.

## Handed to later gates

- **R03-G22-07:** real wiring of VoiceOver, Switch Control and the increased-contrast flag from `SystemAccessibility`;
  an own shape as a selection mark in the picture, if a look at the stills asks for one; the first-use hint that a
  dial is turned; haptics and sound for the cues.
- **R03-G22-08:** the experience core with saved play; nothing of selection, preview or camera goes into it. The first
  gate that brings a core declares `qualityTiers` equal to the four rows of the look table.
- **R03-G22-09:** golden pictures of selected and previewed states, the digest of the expanded shader variants.
- **R03-G22-10:** the presenter: one pacer kept across levels, at most 60 frame indices a second at 120 Hz, the pacer's
  length taken from the drawing on every frame, the four history buttons, drawing of the cues, full-screen looks at
  mo-066 and at the glyphs of the dials.
- **X-R03-G22:** every iOS 26.5 run. **Device campaign:** latency, feel, VoiceOver, hardware keyboards.

## Contradictions and gaps found (the source wins)

| Place | Says | Source or remedy |
|---|---|---|
| shared solved text | "undo or restart to keep playing" | this game refuses both after the end; `SceneAnnouncements.finished` is used |
| `MoireObservatorySky.describe(_:_:point:)` | a lit forbidden point is "forbidden, a stray star" | the rules judge it as a forbidden star, not as a stray; corrected in `describe` with its Core test (FR-003) |
| flat fallback drawing | keeps its own square authored view | gets the shared camera (FR-006) |
| R03-G22-05 flash statement | counts the stored edits and to and fro on nine of them | other settings, selection and level changes were not counted; §What the flash model says |
| archived design | two-finger orbit, an own app | the shared arbiter (one-finger orbit, pinch) and one app govern |

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the picker, the gesture arbiter, the twist-control flow, the highlight, the strip, the
  pacer or the input view;
- adds a second action set beside R03-G22-01's, or a second star or judgement rule for readings;
- adds a second blend between settings or a second flash counter;
- finds, at plan, that a recorded gate already provides this game's input.

On 2026-12-27 no input, picking or strip file exists for this game (source search).

## Exit gates

- Host tests: controller, row, keyboard and accessibility transcripts; readings; picking fixtures; refusals; pacer
  series.
- The flash model repeated at plan with highlight and level changes, recorded in research.md.
- Simulator tests on iOS 27.2, one pass: adapter, transcripts, highlight parity, flash series, row sizes, stills. The
  same classes run on iOS 26.5 at X-R03-G22.
- ci-local, docs and script tests; the reference regression and API baseline only if shared code changes; converge until
  nothing is appended.
- Evidence: the exit status of each run-check; independent replay proof (the Core replays each fixture's action list
  to the pinned digest); stills as PNG with SHA-256; the source hash (the commit); the simulator result bundle and
  log. A ticked Markdown box is never evidence.

## Proposed files

Paths lie in `Packages/ExperiencesRound03/MoireObservatory/` unless a full one is given.

- `Scene/MoireObservatoryPicking.swift`: pickables from the drawn snapshot, cut by part code, with dial discs and sky
  field.
- `Scene/MoireObservatoryInteraction.swift`: the controller, selection and preview.
- `Scene/MoireObservatoryInputMap.swift`: keys, accessibility commands, readings, texts, settings.
- `Experience/MoireObservatoryInputView.swift`: the thin adapter over the shared input view.
- `Experience/MoireObservatoryDialStrip.swift`: dial row and value row over the shared strip.
- `Scene/MoirePicture.swift`: the paced picture and its rule for a blend, without GL.
- `SceneTests/MoireObservatoryInteractionTests.swift`, `SceneTests/MoireObservatoryPacingTests.swift`,
  `SceneTests/MoireObservatoryHighlightTwinTests.swift` and `SceneTests/Fixtures/interaction-transcripts.json`.
- `ExperienceTests/MoireObservatoryInputTests.swift`, `…HighlightParityTests.swift`,
  `…LookPictureTests.swift` and `…PacingFlashTests.swift`;
  stills under `docs/apps/moire-observatory/stills-input/ios27/`.
- Edits: `Core/MoireObservatorySky.swift` with `CoreTests/MoireObservatorySkyTests.swift` (the reading of a forbidden
  star); `MoireShading.swift`, `MoirePartCodes.swift`, `MoireObservatoryShaders.swift` and
  `MoireObservatoryLitDrawing.swift` (highlight), `MoireObservatoryGeometryDrawing.swift` (camera);
  `Packages/ExperiencesRound03/Package.swift` (VisualCoreUI, fixture resources); `.github/workflows/ci.yml` (group i);
  `docs/automatedtesting.md` and `README.md`.

The final cut is the file table of plan.md.

## Assumptions

- The presenter (frame loop, screen and registration) arrives at later gates; this feature is tested with a scripted
  frame index of at most 60 a second. At 120 a second the 16 frames would allow 4 flashes.
- A picture change other than a blend is one step up or down in each region, and a blend passes each region once in one
  direction; the flash model checks the second on its walks, the simulator on its series. The bound of 2 flashes rests
  on this. At analyze it was searched for directly, light joined to the blend included (research D1).
- The sky of a level never changes size, so the authored view and the dial places do not depend on the setting.
