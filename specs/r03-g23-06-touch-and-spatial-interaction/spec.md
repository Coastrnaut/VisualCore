# Feature Specification: R03-G23-06 — Aurora Geode: Touch and spatial interaction

**Feature Branch**: `r03-g23-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Clarified on 2026-12-27. O1 … O5 are decided as recommended (§Clarifications). Amended at plan on
2026-12-27; the changes are listed in §Amended at plan. Corrected at checklist on 2026-12-27; §Corrected at checklist.

**Ledger gate**: R03-G23-06 (migration ledger, game feature of experience R03-G23) · FR-R03G2306-###,
SC-R03G2306-###, T-R03G2306-###

**Input**: the archived R03-G23-06 `/speckit-specify` prompt (round3.md, feature section from line 24984) with the
canonical overrides of the invocation.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Controls of the design: "Rotate/cut/exchange crystal solids to meet 3D geometry rules".
- Math basis: vertex planes n·x ≤ d. In this game (R03-G23-01) the crystal is fixed; the player moves and turns lights
  inside it. Each light sends three bands along lattice directions, and the facet a band meets first glows outside.

**Source provenance**: the archived specify prompt of R03-G23-06 (`python3 scripts/planning_index.py prompt --feature
R03-G23-06 --stage specify`); the R03-G23 design in `docs/archive/planning/rounds/round3.md`;
`docs/catalog/experience-catalog.json` (R03-G23, premium); the committed Aurora Geode targets and stored curriculum of
R03-G23-01 … 05; the hand-over T-R03G2305-052; the specifications of the sibling gates R03-G18-06, R03-G19-06,
R03-G20-06, R03-G21-06 and R03-G22-06; the shared code of VisualCore and VisualCoreRendering read on 2026-12-27.

**Three kinds of figures**, marked where they appear:
- **[M]**: computed on 2026-12-27 by the Python models of this draft (`models/`, list in §What the models are). They
  read the stored curriculum and stand on the rules, layout, look and ray caster of the R03-G23-05 plan model, with the
  committed level camera. Counts of levels, lights and edits are exact. Sizes on the screen, light and flashes are
  **predicted**; the tests measure.
- **[L]**: measured or recorded by an earlier gate (named at the place).
- **To be measured**: everything else about the unbuilt feature. All behaviour below is a proposal until its test ran.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `AuroraGeodeScene` and `AuroraGeodeExperience` targets of
    `Packages/ExperiencesRound03`. It adds no app target, bundle identifier, XcodeGen scheme or store listing, and no
    presenter, registration or `project.yml` link. The game becomes a registered candidate at R03-G23-10 and is
    integrated at X-R03-G23.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it. The
    source prompt's own price and per-round device campaign are superseded. No advertising, network, account, tracking.
- **No new input stack.** Touches, gestures, picking, camera and assistive controls reuse the shared pieces:
  - `CarryGesture` / `CarrySession` with a control as source and a value as drop target, as Wavefront Weaver uses it for
    a source that can both move and turn;
  - `HandlePicker` (nearest centre within 22 points) for lights and badges, `ScenePicker` with its screen fallback for
    the rods, which are capsules; `HandleDrag` on a plane for the movement of the finger over the lattice;
  - `BoundedOrbit`, `OrbitCamera`, `CameraGestureMap.standard`, `GestureDeclaration.sceneDefaults`, `SphereFramer`;
  - `SceneSelectionCycle`, `SelectionHighlight`, `SceneKeyInput`, `SceneHistoryCommandMap`, `SceneAnnouncements`,
    `SceneElement`, `SceneInteractionView`, `PuzzleSlotStrip`; and `BlendPacer`, lifted by this gate. The highlight is
    two programs of this game (P11), not the shared `GLSL/vc/highlight.glsl`.
- **What is deliberately not used:** `TickPacer`, `TickScrub`, `TickScrubSession`, `PuzzleTimeStrip` (the game has no
  time axis); `TwistControlSession` (it knows turning only, and a second flow beside the carry flow would need a second
  arbiter); mesh pickables cut by part codes (§What a touch means).
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, only after
  ImplementationLock-100 (`guard-device`); D3 is never updated from iPadOS 26.5. All system accessibility audits wait
  for that campaign. No simulator figure is a device measurement. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - **R03-G23-04** (pass; pass commit `4add7c198`): `AuroraGeodeSceneCompiler` and its scene cache.
    - Layout: the crystal is a slab on a round bed, seen from above and in front; x is east, north is away from the
      viewer. Lights hang at height 0.65 over the lattice points: a ball (radius 0.20) when free, a block when locked;
      dots on top give the number. Three rods leave each light with a sign for the band; they end at a facet.
    - Outside each facet hang the curtains of the aurora, one lane per band, 0.30 apart. In front of them lie the badges
      of the target.
  - **R03-G23-05** (pass; pass commit `65e290bd5`): `AuroraGeodeLitDrawing`.
    - `update(setting:)` cuts. `setStep(from:to:frame:length:undo:)` draws one frame of a step between **any** two
      settings of a level; the curriculum's steps take 22 … 27 frames. Under Reduce Motion it cuts.
    - Its camera is settable (`setCamera`, nil = the level camera), its flat fallback keeps a view of its own and cannot
      step, and there is no highlight. This feature changes the last two.
    - Five lit stills (ag-001, 021, 041, 061, 081) have their hashes in
      `docs/apps/aurora-geode/stills-lit/ios27/SHA256SUMS`.
- **Rules reused unchanged (R03-G23-01).**
  - Actions of `AuroraGeodePlay`: `turn(source: "s<k>", aim:, tick:)` sets one of eight aims and costs one edit
    **however far** the light turns; `step(source:, direction:, tick:)` moves a light to one of its eight neighbours,
    keeps the aim and costs one edit; `undo`, `redo`, `restart` and `commit` are free.
  - Refusals in this order: levelEnded, staleTick, unknownSource, valueOutOfRange, lockedSource, unchanged,
    outsideCrystal, occupied, budgetExhausted; or nothingToUndo / nothingToRedo. Cues: `shakeSource`, `lockSource`,
    `bumpFacet`, `flashBudget` or `none`.
  - A solved or impossible play refuses **every** action, undo and restart included. A failed check keeps it open.
  - `AuroraGeodeCrystal` is the one source of bands, auroras, judgement and readings.
- **Handed-over rules this gate must keep:** at least 10 frames between two cuts; at least 20 between two step starts
  (both are too few; 36 and 16, §Amended at plan); at most 60 frame indices a second, also at 120 Hz; the
  level camera is the centre of the orbit.

## Product meaning

A crystal lies on a dark bed. Inside it hang one to three lights. Each light sends a fan of three coloured beams, and
where a beam leaves the crystal, a curtain of aurora rises outside. Badges on the ground show which colours each side of
the crystal should glow in.

This feature makes the lights physical:
- **Move a light.** Put a finger on a light and pull it towards a neighbouring place. The light goes there, its fan with
  it, and the aurora changes. Lift the finger, and it stays: one edit.
- **Turn a light.** Put a finger on one of its beams and swing it round. The fan follows in eight directions. Lift the
  finger: one edit, no matter how far it was turned.
- **Only looking is free.** Until the finger is lifted nothing is spent. Moved back to where it was, it costs nothing.
- **Or press a button.** Under the picture every light has two buttons, "aim" and "move". Press one, then a direction in
  the second row. One press on a direction is one edit.
- **Check.** When every badge glows and no other colour does, press Check.

A tap on a side of the crystal tells which colours it wants and which light sends what. Nothing that only looks costs an
edit. The same is possible without touch: a hardware keyboard and VoiceOver reach every light, direction and side.

The interaction never decides the rules. It only produces the normalized actions of R03-G23-01, so the same action list
gives the same play whatever the input method.

## What the models say about sizes [M]

All 100 levels, level camera. For each level the smallest value of a kind is taken; the table gives least / median /
most over the levels, in points. Two lights: over the stored path of each level and six edited settings per level.

| Distance or size | 390 × 844 | 844 × 390 | 1,024 × 768 |
|---|---|---|---|
| one place east or west | 25.1 / 32.8 / 41.8 | 21.4 / 28.4 / 36.5 | 42.2 / 56.0 / 71.9 |
| one place north or south | 20.3 / 27.2 / 35.2 | 16.7 / 23.5 / 30.7 | 33.0 / 46.3 / 60.4 |
| a free light, width | 10.6 / 13.6 / 17.3 | 9.6 / 12.2 / 15.5 | 18.8 / 24.1 / 30.5 |
| two lights, centre to centre | 22.0 / 30.9 / 67.5 | 18.8 / 27.8 / 59.7 | 37.0 / 54.8 / 117.6 |
| a light to the end of its longest rod | 25.1 / 47.5 / 91.9 | 21.4 / 42.4 / 79.4 | 42.2 / 83.5 / 156.3 |
| middles of two facets | 52.0 / 79.2 / 151.2 | 45.8 / 68.7 / 134.0 | 90.2 / 135.3 / 263.8 |
| two badge lanes of one facet | 6.5 / 8.6 / 10.7 | 5.6 / 7.5 / 9.5 | 11.1 / 14.8 / 18.7 |

- **No light is a fair target as drawn**, and one place is under 44 points in all 100 levels on both phone views. A
  light therefore gets a zone of 22 points about its centre. In 73 of the 80 levels with two or more lights (upright;
  74 sideways) two zones can overlap; the nearer centre wins, so a light keeps at least 11 points (9 sideways) on the
  side of its neighbour. There the button rows are the sure way.
- **No single badge or curtain is a target**; a facet is read as a whole.
- The curriculum: 1, 2 and 3 lights in 20, 40 and 40 levels; one or two locked lights in 72. So **72 levels have one
  free light and 28 have two**. 4 … 8 facets, 8 … 40 lattice points. The stored solutions need 311 edits (107 turns, 204
  steps, 1 … 6 per level); budgets are 4 … 8, always 2 or 3 above the solution.
- Of the 1,024 neighbour places of the free lights at the start, 628 can be entered, 332 lie outside and 64 are taken.
- 16 levels can be solved by one edit and 23 more by two, so a free look can show their end (O1).

## What a touch means [M]

One order decides, always on the setting as drawn:

1. **A light**: the nearest light centre within 22 points.
2. **A fan or a facet**, whichever is nearer: the nearest rod or the nearest badge lane within 22 points; at the same
   distance the facet. A rod's distance is always that to its drawn centre line. Among rods, those of free lights are
   asked before those of locked ones, also when the finger lies on the locked one. Of several rods under the finger the
   front one counts. All three lanes of a facet count, with a badge or without.
3. Otherwise nothing: a drag is the camera's.

- With this order each of 8,580 badges reads its facet when tapped at its centre (stored paths and edited settings,
  level camera, upright). Sideways a light takes 27 of them in 7 levels. "Fan before facet" would lose most badges,
  because a rod ends 0.70 lattice steps, about 20 points, from the badge that it feeds.
- A pick by depth alone would be wrong here. At the centre of a badge the nearest drawn part is a curtain in 865 of
  5,316 cases in 84 levels; the glass must let the finger through. At the middle of a rod another
  light's rod lies in front in 65 of 3,439 cases in 32 levels. At the centre of a light the light itself is always in
  front (1,441 of 1,441), also at the lowest pitch of O5.
- In 1,322 poses of free lights (stored path and six edited settings per level) a length of at least 3 points of rod
  turns the light on 390 × 844, 170 in the middle case. In 36 poses in 20 levels it is less than 22 points (sideways 56
  in 26 levels, and in one pose none): a light close to its facet, or among others. There the buttons turn it.
- In 79 levels some setting puts a rod of a free light on the line of another light's rod. Without "free first" the
  finger would get the lock cue for a beam it can see and turn.
- At least 87 % of the view stays free for the camera (upright; 88 % sideways).

## Clarifications

### Session 2026-12-27

The lead decided under the owner's standing delegation; the reasons and the rejected alternatives stand below.

- Q: What does a dragged light show, and when is the edit spent? → A: The picture follows live; lifting the finger
  spends one edit (O1). That some levels can be solved by looking at one edit is accepted: the choice is the puzzle.
- Q: How does the finger choose between moving and turning? → A: By where it lands, light or fan (O2).
- Q: What is lit on a selected light? → A: A halo on the crystal's floor, with "aim" also its rods and signs (O3). A
  blind look at the halo on the real renderer comes before any still is recorded.
- Q: How far apart must two changes of the picture start? → A: 30 frames after a step start, 12 after a cut (O4).
  **Corrected at plan to 36 and 16**: the repeated search reaches 3 flashes with 30 and 12 (P1). The
  bound asserted by the tests is 2 flashes. The plan repeats the search for all levels, for selected lights, for edited
  settings and for wishes that replace each other, because a sibling game's worst case needed exactly that.
- Q: Where may the camera go? → A: Around the level camera, pitch 0.6 … 1.2 (O5). The shared framing gets the angles and
  the pitch range as parameters; Snowflake Foundry and Geode Locksmith are measured against the same parameters at plan.

### The five points and their alternatives

- **O1: What does a dragged light show, and when is the edit spent?**
  - **Recommended:** the picture follows live, lifting the finger sends one edit, back at the first value nothing is
    sent. Keys do the same: → and ← move the candidate, Return sends it. One drag moves a light by one place.
  - Rejected: one edit per value passed. The half turn of ag-001 from east to west would cost 4 of 5 edits for what the
    rules sell as one; touch, key and button would then cost differently.
  - Rejected: a drag over several places as several edits. A slip would spend the budget; one place is one edit.
  - Rejected: show nothing until the finger is lifted. The design asks for a preview of a wrong action.
  - Consequence to accept: single edits can be tried for free; 16 levels can be solved by looking at one edit [M].
- **O2: How does the finger choose between moving and turning?**
  - **Recommended:** by where it lands: on the light it moves it, on the fan it turns it. The fan follows the angle of
    the finger about the light, 45 degrees per aim, measured on the lattice plane.
  - Rejected: a switch "move / turn". Most first drags would do the wrong thing, and the state is easy to forget.
  - Rejected: 24 points of travel per aim, as dials of other games have it. At the end of a rod 45 degrees are 20 … 72
    points [M]; the fan would run ahead of or behind the finger.
  - Rejected: a ring to grab around the light. It would cover the neighbouring places, 20 … 42 points away.
- **O3: What is lit on a selected light?**
  - **Recommended:** a halo on the crystal's floor round the foot of the light (0.30 … 0.50 lattice steps, level 0.40);
    and, when "aim" is selected, also its rods and rod signs (0.25 to 0.40).
  - The light itself is already at 0.589 … 0.651, above the shared highlight cap of 0.40; it has no room.
  - Rods alone: contrast 1.5 to their own unlit state, and on ag-088 only 33 pixels of them are free at 256 × 256. The
    halo has at least 68 pixels and a contrast of at least 4.48 for all 220 lights of the start settings [M].
  - Rejected: a brighter ball (it would shine through the glow), a new solid part (it changes the recorded stills).
- **O4: How far apart must two changes of the picture start?**
  - **Recommended:** 30 frames after the start of a step (never before it ends), 12 after a cut. Superseded by P1: 36
    and 16.
  - With steps right after one another, 22 or 24 frames apart, ag-010 with one light going to and fro reaches 3 flashes,
    the bound, even without any highlight; with 30 frames none of these cases exceeds 2 (the exact search of the plan
    does). Cuts every 10 frames reach 3 in 37 of 50 levels when the selection changes, every 12 frames 2 [M].
  - Rejected: 20 and 10 as handed over. The bound would hold without a margin.
  - Rejected: longer steps. The look of R03-G23-05 and its stills are recorded, and one step would feel slow.
- **O5: Where may the camera go?**
  - **Recommended:** around the level camera (yaw 0, pitch 1.0): yaw 0 ± π, pitch 0.6 … 1.2, distance as shared. The
    shared framing gets the authored angles and the pitch range as parameters (a small lift).
  - The shared limits start at yaw 0.6 and pitch 0.35 and reach pitch −1.2. "Reset view" would then not return to this
    game's first view, and the eye could go under the bed. At pitch 0.35 one place away from the viewer is only
    7.7 … 13.9 points long; at 0.6 it is 13.0 … 23.2 (sideways 10.2 … 19.9), above the 10 points of a drag [M].
  - Rejected: limits made in the game. The shared framer would need a second copy of its portrait rule.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Move and turn a light (Priority: P1)

The player pulls a light to the next place or swings its fan round. Beams and aurora follow, and lifting the finger
keeps the change for one edit.

**Why this priority**: these are the game's only two moves; without them nothing is playable by touch.

**Independent test**: a host transcript of drags on a compiled level gives a known action list and final fingerprint.

**Acceptance Scenarios**:

1. **Given** ag-001 at its start (light 0 at 1.1, aim east, one target side: west), **When** a rod is swung half round
   to the west and let go, **Then** exactly one `turn(source: "s0", aim: 4, tick:)` is sent and one of 5 edits is spent.
2. **Given** that state, **When** the light is pulled to the north and let go, **Then** exactly one
   `step(source: "s0", direction: 2, tick:)` is sent, and Check ends the level as solved.
3. **Given** a light held over a neighbouring place, **When** the finger goes back before it is lifted, **Then** nothing
   is sent and no edit is spent.
4. **Given** a drag in progress, **When** a second finger lands or the system cancels the touch, **Then** the preview is
   dropped, the picture returns to the setting of the play, and nothing is sent.
5. **Given** ag-001 at its start, **When** the light is pulled to the south, where the crystal ends, and let go,
   **Then** the picture has not moved, the step is refused with `bumpFacet` and a text, and no edit is spent.

---

### User Story 2 - Choose the direction on the buttons (Priority: P1)

Under the picture stands a row with two buttons per light, "aim" and "move". A press picks one and opens a second row
with the eight directions. One press on a direction does it.

**Why this priority**: on a phone the lights are small and near each other; no action may have a smaller target as its
only way.

**Independent test**: transcripts of button presses give the action lists of the touch transcripts; sizes are measured
in the simulator.

**Acceptance Scenarios**:

1. **Given** ag-001 at its start, **When** "light 1, aim" and then "west" is pressed, **Then** the same single action is
   sent as in User Story 1 and the same edit is spent.
2. **Given** any selection, **When** a light's button is pressed, **Then** it is selected, lit in the picture and read
   out, and nothing is sent.
3. **Given** a preview set by key, **When** a direction is pressed, **Then** exactly that direction is sent once and the
   preview is gone.

---

### User Story 3 - Read the crystal and look around (Priority: P1)

A tap on a light or its fan selects and reads it; a tap on a side of the crystal reads what it wants and gets. A drag
that starts elsewhere orbits within limits; a pinch zooms; a double tap on empty space or "Reset view" returns to the
first view.

**Why this priority**: knowing which light feeds which side is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected texts; camera transcripts keep the
limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** ag-081 at its start on 390 × 844, **When** a badge that stands behind a curtain is tapped at its centre,
   **Then** its facet is read, not the curtain and not the camera.
2. **Given** a light selected, **When** a facet is tapped, **Then** the light stays selected and lit, nothing is sent.
3. **Given** a drag from a facet, from empty space or from a locked light after its cue, **When** it moves, **Then** yaw
   and pitch change at π/600 rad per point within the limits; the play never changes.
4. **Given** a moved camera, **When** "Reset view" is chosen, **Then** target, distance, yaw and pitch equal those of
   the level camera exactly.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every light, direction and facet, and uses undo,
redo, restart, check and reset view, with the same actions and costs as touch.

**Why this priority**: the app's accessibility promise; every experience is fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the intents of the touch transcripts give the same
action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** the aim of light 1 of ag-001 selected (east), **When** → is pressed four times and then Return, **Then**
   one `turn` with aim 4 is sent; each candidate was shown and read before, free of charge.
2. **Given** the move of that light selected, **When** → is pressed once, **Then** the candidate is north, the first
   direction of the row, and Return sends that step.
3. **Given** VoiceOver on a light's element, **When** the user swipes up or down, **Then** the candidate moves by one
   direction and is read as a preview; the action "Set" sends it.
4. **Given** VoiceOver on the "Crystal" element, **When** the user swipes, **Then** the next facet is read.
5. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed or the matching action is chosen, **Then** undo, redo,
   restart or commit is sent once at the current action tick.

---

### User Story 5 - Clear answers and a calm picture (Priority: P2)

When the rules refuse an action, the player sees the cue and hears why, and nothing changes. However fast the player
moves, turns or selects, the picture never flashes; with Reduce Motion it never moves between two settings.

**Why this priority**: a refusal must never look like a broken control, and flashing is a safety matter.

**Independent test**: one transcript per refusal reason gives its cue and text with an unchanged fingerprint; host
series and simulator frames of the fastest input keep the flash rules.

**Acceptance Scenarios**:

1. **Given** ag-041 with its locked light, **When** a drag starts on it, **Then** `lockSource` and "Light 1 is locked"
   are given once, the drag orbits, and no edit is spent.
2. **Given** ag-001 after five accepted edits, **When** a sixth is tried, **Then** the rules refuse with
   `budgetExhausted`; `flashBudget` and the shared no-moves text are given, and the picture shows the play's setting.
3. **Given** an input that asks for another setting, selection or level at every frame, **When** 180 frames pass,
   **Then** no change starts less than 36 frames after a step's start or 16 after a cut, and the last wanted state is at
   rest at most 79 frames after it last changed.
4. **Given** a running step, **When** Reduce Motion is switched on, **Then** the picture shows the end of that step at
   once and stays there until the next change is due.
5. **Given** any level at 256 × 256 pixels, **When** one of its lights is selected, **Then** a halo is seen round that
   light and round no other.

---

### Edge Cases

- **A press that never moves 10 points** is a tap when lifted within 0.3 s; held longer it does nothing.
- **A pull towards a place outside or taken** previews nothing. Lifting sends the step, the rules refuse it, and the cue
  says why. The interaction does not judge places itself.
- **A turn through a full circle** ends at the first aim: nothing is sent. The count needs no limit, because the aim is
  absolute.
- **A finger that comes nearer than 8 points to the light's centre while turning** keeps the last aim; there the angle
  means nothing.
- **A pull on a light that reaches past the neighbour** stays at the neighbour. The next place needs a second drag.
- **A preview left by keys.** It stays, also while a finger only looks, is shown and read as "preview, not set" until
  Return or "Set" sends it, or Escape, a tap on empty space, another control, a press on a direction, a pull or swing,
  undo, redo, restart or check drops it. A press on the button of the same control keeps it. A place outside or taken
  stays a preview in words. Arrows of a "move" go round the eight directions and never back to none; Escape does that.
  Check judges the setting of the play, never a preview.
- **A command during a touch** (key, button, accessibility). It first ends the touch: the preview held by the finger
  goes, then the command runs. A preview set by keys is not the touch's; the command treats it as without a touch. The
  rest of that touch, until every finger is lifted, selects, clears, previews and sends nothing; only a camera drag that
  already runs goes on.
  - **Escape during a pull or a swing** is used up by dropping it: the selection stays. During any other touch it acts
    as without one.
  - **Return** then finds no preview: it sends nothing and reads the control. **An arrow** counts from the value in use.
  - A pull or swing replaces a preview left by keys. When it is dropped, by whatever cause, that older preview does not
    come back.
  - The shared call `forget()` drops the pull and marks the touch as suppressed. It does not end a press on empty space,
    whose lift would clear the selection that the command just made; the controller therefore drops every event of a
    suppressed touch.
  - An unknown element id is looked up before all that and changes nothing, not even the touch.
- **The aim that is already set**, pressed in the row: it is sent, the rules refuse it as `unchanged`: no edit, no cue.
- **A preview after the last edit is spent.** Looking stays free. Letting go is sent and refused; the picture returns.
- **A finished level.** A drag on a light tells once that the level has ended and previews nothing. The rules' answer
  `levelEnded` comes before "locked", so a locked light gives the same text then. Taps and the camera work as before.
- **A light whose fan is short.** In 20 levels some pose leaves less than 22 points of rod to touch [M]; row, keys and
  elements turn it.
- **A change while zoomed in.** It is a cut, as with Reduce Motion (FR-008). At the distance of the level camera or
  farther away, whatever the angle, a change of one light is a step again.
- **A window turned after an orbit.** The orbit keeps its distance. From landscape to portrait this is nearer than the
  new level camera, so changes are cuts until "Reset view" or a pinch outwards. A view at rest moves to the new level
  camera and keeps its steps.
- **A light or facet outside the view** (zoomed in) has no accessibility element until it returns. Rows, keys and "Reset
  view" still work.
- **A change of several lights at once** (restart, or an undo and the next one before the picture has moved) is a cut.
  The drawing could blend it, but one such blend can swing a region three times [M]. Another level is a cut as well.
- **A new light together with a new setting.** The light changes first, by a cut at the shown setting; the step follows
  16 frames later. A player who pulls an unselected light therefore sees it lit first and moving a quarter of a second
  later; words and rows do not wait. Where changes are cuts (Reduce Motion, fallback, near camera), light and setting
  change in one cut.
- **Wishes during a running step.** The step is finished first; then the newest wanted state follows in one change.
  States passed in between may never be drawn.
- **Reduce Motion switched on during a step:** the drawing shows its end at once. This one jump comes from the setting,
  not from play; the pacer counts on from the start of the step. Switched off: the next change is a step again.
- **Input with a picture or play of another level** clears selection and preview, sends nothing and picks nothing.
- **A new level.** Selection and preview clear, the camera returns to the level camera of the new level. The old picture
  stays until the cut is due; the new drawing is made on that frame. A drawing holds one level.
- **Restored play.** The first picture shows its setting at once, nothing is selected, the view is the level camera.
- **Fallback drawing** (no lit programs): same camera, same setting and preview, every change a cut from the first frame
  on which the drawing reports its `fallbackReason`. It has no highlight; row and words carry the selection.
- **The orbit is reframed only while no finger is down.** A window that turns during a drag drops the drag.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2306-001** (one controller): One value-type controller MUST map pointer, button, key and accessibility input
  to R03-G23-01 actions, selection, preview, camera, cues and announcements, with no screen. It is built on the shared
  carry flow. Every output MUST carry selection and preview as they are **after** the input.
- **FR-R03G2306-002** (depth pick): A touch-down MUST pick at most one thing, in the order of §What a touch means, on
  the setting as drawn and with the camera and window it is drawn with. During a step that is the setting it leads to.
  - Lights and facets: nearest projected centre within `touchRadius`, equal distances by depth, then by the lower index.
  - Fans: the rods as capsules of their drawn radius; a ray hit counts by depth, without one the nearest centre line
    within `touchRadius`. Free lights are asked first. A lane at the same or a smaller distance wins over a rod; the
    rod's distance is then always the one to its projected centre line, never 0 for a hit.
  - Curtains, marks, panes, pins, plate, ring and bed never take a touch and never block one.
  - At most 4 lights, 12 rods and 24 lanes under the rules (3, 9 and 24 in the curriculum).
- **FR-R03G2306-003** (tap reads): A tap MUST read and MUST send no action. On a light it selects "move", on a fan "aim"
  of that light, locked ones included. On a facet it reads and keeps the selection. On empty space it clears selection
  and preview.
  - Readings MUST agree with `AuroraGeodeCrystal` in every fact, name lights, directions and bands in words, and never
    depend on colour.
- **FR-R03G2306-004** (dragging): In an open play a drag that starts on a free light MUST select "move" and preview the
  neighbour in whose direction the finger went; one that starts on its fan MUST select "aim" and preview the aim it had
  plus the angle of the finger about the light, rounded to eighths.
  - Both are measured on the plane of the lights through the camera of the touch-down. A move needs at least half a
    lattice step and 10 points.
  - Lifting the finger MUST send exactly one `step` or `turn`, or nothing at the first value. A preview MUST never
    change the play, its fingerprint or its history.
  - A drag from a locked light or its fan MUST give the cue and text once and then orbit. After the end of the play a
    drag on any light MUST give the text of `levelEnded` once.
- **FR-R03G2306-005** (button rows): A control row MUST always show "aim" and "move" for every light of the level,
  locked ones included (2 … 6 in the curriculum, 8 under the rules), and while one is selected a direction row MUST show
  eight buttons, clockwise from north. Every button is at least 44 by 44 points.
  - A control button shows the number of the light, the kind, a lock symbol, and the focus frame when selected. A
    direction button shows an arrow and its compass name; aim in use and preview are marked by different shapes and
    words. The arrow is turned with the camera to the nearest eighth, so it points as the light will go on the screen.
  - A press on a direction MUST send exactly one action. Both rows are the shared `PuzzleSlotStrip`; eight touching
    cells need 352 of the 366 points of the panel on a 390-point window. On a narrower window a row wraps.
- **FR-R03G2306-006** (camera): Any other drag MUST orbit the bounded camera at π/600 rad per point, a pinch MUST change
  the distance, "Reset view" and a double tap on empty space MUST restore target, distance, yaw and pitch of the level
  camera exactly. Limits: yaw 0 ± π, pitch 0.6 … 1.2, distance 1.2 … 4 radii (more in portrait).
  - Camera changes never change play, selection or preview, and are not paced: they follow the finger.
  - The lit drawing and its flat fallback MUST use the same camera and window shape; with none set, both keep their
    recorded pictures bit for bit.
- **FR-R03G2306-007** (highlight): The drawing MUST show the selected light with a halo of luminance 0.40 × gain on the
  floor of the crystal, 0.30 … 0.50 lattice steps from its axis, and with "aim" selected also its rods and rod signs,
  each colour times 1 + 0.6 × gain and at most 0.40. The halo moves with the light during a step.
  - At gain 1 the halo MUST have a contrast of at least 4 to the unlit floor and at least 60 changed pixels at 256 × 256
    for every light of the start settings (predicted least 4.48 and 68 [M]).
  - Halo and raised rods are two further programs, the slab's and the fan's text with one more uniform vector each
    (predicted at most 26 of 32); the nine recorded texts do not change.
  - Light, badges, curtains and pins are not lit. Selection is always also given by the row and in words.
  - **What is not claimed:** that the rods alone show the selection; that the halo is visible from every camera
    position.
  - With nothing selected, no camera set and 256 × 256 pixels on iOS 27.2 the picture is bit-identical to R03-G23-05.
- **FR-R03G2306-008** (calm pacing): Every change of the picture MUST go through one frame-indexed paced state: level,
  setting with preview, selected control and gain (0 with nothing selected). It is held by the shared `BlendPacer`.
  - A wanted setting that differs from the drawn one in exactly one light of the same level is a step with the length
    R03-G23-05 gives. A new selection or gain wanted with it is a cut of its own before the step. Everything else,
    Reduce Motion, the fallback or a camera nearer than the level camera: a cut.
  - No change MUST start before `stepGap` frames after the start of a step nor before its end, nor before `cutGap`
    frames after a cut. The first picture is drawn at once. A wish equal to the picture costs nothing.
  - A wanted state that no longer changes MUST be at rest after at most 63 frames (36 and a step of 27), or 79
    when light and setting both changed (16 more).
  - **Near camera.** While the camera is nearer to the centre than the level camera of the window, no step starts; every
    change is a cut. A step near the camera swings a region up to four times by itself, so an edit to and fro gives 4
    flashes, above the safety bound of 3 (ag-010 at 1.2 radii [M], research D2). A cut swings a region once from any
    camera. A step that already runs is finished: when the player zooms in during it, up to 3 flashes are possible
    (arithmetic, §What the flash model says), the safety bound.
  - The caller supplies the frame index, at most 60 a second, also on a 120 Hz display. An index that falls back never
    draws the wanted state at once. The caller MUST ask the drawing on every frame whether it can step, and MUST pass
    length 0 as soon as it reports a `fallbackReason`.
- **FR-R03G2306-009** (keyboard): A keyboard map MUST give the same actions as touch for the same intent:
  - Tab and Shift-Tab: next or previous control, locked ones included (wrapping); → and ←: candidate one direction
    clockwise or anticlockwise (free, wrapping, shown and read; a move starts at north for → and at north-west for ←);
    Return: set it; Escape: drop the preview, or with none the selection;
  - F and Shift-F: read the next or previous facet;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check; 0: reset view.
  - A key during a touch first drops the preview held by the finger, then does this; Escape is used up by that (§Edge
    Cases).
  - →, ← or Return with nothing selected send nothing and announce "Select a light first". Return without a preview
    sends nothing. → and ← on a locked light give the cue and text of `lockedSource` and preview nothing. After the end
    → and ← give the text of `levelEnded` on every light and preview nothing; there Return has nothing to send.
- **FR-R03G2306-010** (assistive elements): Accessibility MUST expose two adjustable elements per light, one adjustable
  "Crystal" element (at most 7 in the curriculum, 9 under the rules) and the buttons of the two rows.
  - Light: label "Light k, aim" or "Light k, move"; value: aim or place in use, "preview, not set" when there is one,
    and "locked". Adjust selects the control and moves the candidate. Activate selects and reads. Actions: "Set", Undo,
    Redo, Restart, Check. A locked light is static text with the history actions.
  - Crystal: value: how many targets glow and the verdict in words; adjust reads the next facet.
  - An action during a touch first drops the preview held by the finger, after its element id was found.
  - Focus alone selects nothing and sends nothing. An action for an unknown element id MUST change nothing.
  - Frames come from the shared projection, "move" from the ball, "aim" from the fan, "Crystal" from the slab, and are
    grown about their centre to at least 44 × 44 points. Frames may overlap; an action goes by element id. "Reset view"
    is a container action with an id of its own while the camera is moved.
- **FR-R03G2306-011** (refusals and costs): Every refused action MUST surface its cue and the text of the fixed table
  (§Replay, invalid actions, UI and limits), leave the play unchanged, drop the preview, and never be retried. The same
  intent MUST cost the same whatever the input method: one edit per accepted `turn` or `step`, nothing for anything
  else.
- **FR-R03G2306-012** (replay, saving and evidence): Pointer, button, keyboard and accessibility transcripts MUST replay
  deterministically to the same action list, fingerprint and `AuroraGeodeReplay` digest, on the host and on the iOS 27.2
  simulator (iOS 26.5 at X-R03-G23).
  - Only the play is saved. Selection, preview, camera and pacing state MUST never be stored.
  - Real GL stills of a selected aim, a selected move and a previewed step MUST be captured offscreen for three levels
    and stored as PNG with their SHA-256. They are code-only procedural renderer output, never mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `touchRadius` | points (shared picker minimum) | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `moveFraction` | share of a lattice step that means a move | 0.25 … 1.0 | 0.5 |
| `highlightGain` | strength of halo and rods | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 1.0 |
| `stepGap` | frames from a step's start to the next change | 36 … 90 | 36 |
| `cutGap` | frames from a cut to the next change | 16 … 60 | 16 |

Invalid or non-finite values are refused with reason code `r3-g23.input`. The lower ends of the two gaps are the values
of P1, so no setting can go below them.

Fixed values, not settings: 45 degrees per aim; the 8 points round a light's centre while turning; the halo's radii; the
camera rate; drag start 10 points and double-tap interval 0.3 s (shared recognizers); the rows' 44 points.

### Key Entities

- **PointerEvent** (shared, unchanged): phase, pointer id, location in points, timestamp.
- **Control**: a light and "aim" or "move".
- **Selection**: one control, or nothing.
- **Preview**: a control with a direction that is shown and read but not set; at most one, always of the selection.
- **Facet reading**: an answer, not a state.
- **Drawn state**: level, setting with preview, selection and gain as the picture shows them, or a frame of a step.
- **Interaction output**: actions to apply, selection, preview, camera, cues and announcements, all after the input.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2306-001** (touch transcripts): 20 of 20 scripted touch transcripts give exactly the expected action lists
  and final fingerprints on the host and on iOS 27.2: four levels (ag-001, ag-021, ag-041, ag-081) × five gestures (half
  turn and let go; one place and let go; out and back; dropped by a second finger; orbit, then one place). Window 390 ×
  844, level camera, touch radius 22, the level's start, the free light with the lowest number.
  - The stored solutions of the four levels, played by dragging, end solved with 2, 2, 3 and 5 edits. The stored
    solutions of all 100 levels, played through the button map on the host, end solved with 311 edits together.
  - One more transcript on ag-041 gives a key, a button press and an accessibility command, each during a drag: lifting
    the finger adds nothing. Three more host cases there: Escape during a drag drops it and keeps the selection; Tab
    during a press on empty space selects, and the lift clears nothing; a preview left by keys, then a drag dropped by a
    second finger, leaves no preview. An accessibility action with an unknown id during a drag changes nothing.
- **SC-R03G2306-002** (picking): On ag-001, ag-041 and ag-081 at their start, 390 × 844, with the level camera
  and again at pitch 0.6, 100 % of 64 points per level (cell centres of an 8 × 8 lattice over the screen rectangle of
  the bed; 192 points for each of the two cameras) pick what an independent test of the order in FR-002 names. No tap
  sends an action.
  - Every badge of the three levels, tapped at its centre in the level camera, reads its facet. A test of the drawn
    parts by depth would name a curtain for badges of 84 of the 100 levels [M], on ag-081 for three of 13.
- **SC-R03G2306-003** (target sizes): For 1 … 4 lights, at 390, 375 and 320 points width and the default text size,
  every button of both rows is at least 44 × 44 points and none overlap. All 128 free lights and each of their eight
  directions are reachable by row and by key.
  - Accessibility frames: at the default text size, on 390 × 844 and 844 × 390 at the level camera, for the start
    settings of all 100 levels and every setting of their stored solutions, every element's frame is at least 44 × 44
    points and lies in the window. Overlaps are counted and recorded, not forbidden [M: 0 frames too small, 0 outside].
  - Direction row: its order is clockwise from north, titles and actions stay fixed. For the 8 directions and yaws of 0,
    45, … 315 degrees and 22 degrees on either side of each, at pitch 0.6, 1.0 and 1.2, the arrow lies within 40 degrees
    of the direction the light goes on the screen [M: at most 36], and the eight arrows are different.
- **SC-R03G2306-004** (camera): Camera transcripts on ag-041 (390 × 844 and 844 × 390) keep yaw, pitch and distance
  within the limits for every event; a reset gives `AuroraGeodeStep.levelCamera` in target, distance, yaw and pitch
  exactly; lit and flat drawing use the same camera after each event; no camera transcript changes the fingerprint.
- **SC-R03G2306-005** (parity and refusals): Keyboard, button and accessibility transcripts of the intents of SC-001
  give identical action lists and edit counts (20 of 20 each). Substitutes for gestures that a route does not have:
  "Reset view" for the orbit; for the second finger Escape by key, and selecting the other control of the same light by
  button or assistive action. The button route has no "Reset view" of its own; its transcripts send that command as the
  later screen's button will. A transcript of 13 cases covers all eleven refusal reasons: each gives its cue and text
  and an unchanged fingerprint.

  | Case | Level and state |
  |---|---|
  | `levelEnded`, solved | ag-001 after its solution and an accepted Check |
  | `levelEnded`, impossible | the fixture `r03-g23-cx-opposite` after Check |
  | `staleTick` | ag-001, the tick of the last accepted action again (raw) |
  | `unknownSource` | ag-001 (one light), a raw turn of "s1" |
  | `valueOutOfRange` | ag-001, a raw aim of 8 |
  | `lockedSource`, by drag and by direction button | ag-041, light 0 of the rules |
  | `unchanged` | ag-001 at its start, "east" pressed for its aim |
  | `outsideCrystal` | ag-001 at its start, a pull to the south |
  | `occupied` | ag-021 at its start, light "s1" pulled to the north |
  | `budgetExhausted` | ag-001 after five edits, a sixth pressed |
  | `nothingToUndo`, `nothingToRedo` | ag-001 at its start |

  "Raw" cases cannot come from the input itself. The test gives the action to the play and its refusal to the
  controller, so that the text table is covered as well.
- **SC-R03G2306-006** (calm picture):
  - Host, exact: under the fastest input (a new wanted state at every frame, 180 frames; alternating values of one
    light, of two lights, selections, gains, levels, all mixed, with and without Reduce Motion) the gaps of FR-008 hold,
    no step is broken off by a new wish, and the last wanted state is at rest at most 79 frames after it last changed.
    With the camera of the controller at 1.2 radii every answer is a cut; at the level camera's distance and pitch 0.6 a
    change of one light is a step.
  - Simulator, iOS 27.2: 180 frames at 128 × 128, level camera, first quality tier, gain 1, the glow on and the beat
    running from index 0, through the pacer, with and without Reduce Motion, in six cases. Five are the worst orders the
    exact search found, played in a loop, each wish served on the first frame the rule allows (first the state before
    the arrow at rest; the pictures are given to the pacer directly, because some of them follow only when one wish
    replaces another); the sixth is a seeded walk over legal edits with changing selections on ag-013.

    | Case | Level | Order of wishes (place / aim of the light) |
    |---|---|---|
    | 1 | ag-002 | light 0 steps 1.1 → 1.2 unlit; its halo on, off, on; back |
    | 2 | ag-026 | "move" of light 0 lit, it steps 2.2 → 1.1 (light 1 at 1.2/6); "aim" of light 1; nothing; "aim" of light 1 |
    | 3 | ag-083 | the same with light 0 from 2.3 to 2.1 |
    | 4 | ag-021 | light 0 steps 1.3 → 3.3 unlit; then 2.3/3 2.2/0 with "move" of light 0, and 3.3/3 2.2/7 unlit, in turn (cuts) |
    | 5 | ag-080, ag-013 | light 0 steps 3.4/7 → 1.2/6 lit (a wish that replaces others); ag-013; ag-080 at its start; ag-013 |

    Case 2 is also played with gaps of 30 and 12 (a `BlendPacer` made with them; the settings refuse them), for the
    record only: the model predicts 3 flashes. And case 2 is played once with the camera at 1.2 radii and pitch 0.6,
    where every change is a cut. No 8 × 8 region flashes more than 2 times in any 60-frame window (shared
    `FlashCounter`; the safety bound is 3). The largest region change over all cases is at least 0.1, so that an empty
    picture cannot pass. The starts in the pacer's answers are compared with the pacing rule; the beat moves the picture
    on every frame, so counting changed frames would prove nothing.
- **SC-R03G2306-007** (highlight and base stills): On iOS 27.2, level camera, 256 × 256, ag-001, ag-041, ag-081 and
  ag-088 at their start:
  - every light, selected in turn, matches its CPU twin within 2/255 and keeps contrast and pixel count of FR-007,
    measured without the glow;
  - **before any still is recorded**, a person or agent who does not know the selection names the lit light on ag-088
    from pictures of the real renderer, at 256 × 256 and at 390 × 844, for each of its three lights; the answers are
    written down, then the key is read.
    - Shown: six pictures with neutral names, one after the other in full size, "move" selected (the halo alone, the
      weaker of the two), in each size ordered by the SHA-256 of the files' bytes, so that nobody chose or knows the
      order; if both sizes then have the same order of lights, one is reversed. No unselected picture, no key, no file
      name or log
      that tells the light.
    - Told: that three lights hang in a crystal, that in each picture one of them is selected, and to say which one by
      its place in the picture, how sure, and by what it was seen. Not told: that the mark is a ring on the floor, how
      often each light comes, or this specification. An agent opens the six files only.
    - A wrong or an unsure answer counts as wrong. It stops the stills and brings the selection shape of R03-G23-07
    forward;
  - after the selection is cleared, the picture equals the one before it; with nothing selected and no camera set the
    five R03-G23-05 stills are byte-identical to `SHA256SUMS`.
- **SC-R03G2306-008** (replay and stills): A transcript replayed twice, and on host and iOS 27.2, gives the same action
  list, fingerprint and replay digest; the digest of the fixture transcripts is pinned. A play saved and restored during
  a drag equals the play before the drag. Nine stills (ag-001, ag-041, ag-081 × selected aim, selected move, previewed
  step at rest) are stored at 256 × 256 with their SHA-256 under `docs/apps/aurora-geode/stills-input/ios27/`.

## What the flash model says [M]

**Superseded for the two gaps by research D2 (P1).** This table holds samples of orders. The plan's search is exact over
every order and finds 3 flashes at 30 and 12.

128 × 128 pixels, 8 × 8 regions, the glow of the first quality tier, no beat, windows of 60 frames. Settings are those
of the stored paths and settings a player can edit to. A change of 0.1 of a region's luminance is a swing, two swings
are a flash. "Halo" cases change the lit light as well.

| Fastest input | Cases | Most flashes in 60 frames |
|---|---|---|
| cuts every 12 frames: the edit that changes most curtains, the selection, both | 3 × 50 levels | 2 (in 89 of 150) |
| the same every 10 frames | 3 × 50 levels | **3** (in 89 of 150) |
| two levels in turn, cuts every 12 / 10 frames | 49 pairs | 2 / **3** |
| one light to and fro, steps 22 frames apart, no halo at all (ag-010, ag-001, ag-037) | 3 levels | **3**, 1, 1 |
| the same with halo | 3 levels | **3**, 2, **3** |
| the same, starts 30 frames apart, with halo | 3 levels | 2, 1, 2 |
| steps 30 frames apart, then no, one or two cuts of the selection 12 apart; walks of different edits | 290 cases in 28 levels | 2 |

- The largest change of a region is 0.354 (ag-013, a walk; two levels in turn reach the same).
- One place to and fro is the worst input: a bright ball passes through a region, so one step can swing it twice. That
  is why steps need a longer gap than cuts.
- The halo alone changes a region by up to 0.181 and is a swing of its own. So the selection is paced together with the
  setting, not beside it.
- **What the bound of 2 leaves out, said plainly.** There is no spare swing at 36 and 16: 5 of at most 5. The exact
  search holds the beat still, looks from the level camera, in a square window, in the first quality tier. Samples at
  the checklist found nothing above 5 for the beat, the lower tiers and a tilted camera, but 8 swings, 4 flashes, near
  the camera; therefore FR-008 cuts there. Outside the pacer lie: the camera itself, a switch of the quality tier and
  Reduce Motion switched on during a step. Each such switch is at most one swing more (arithmetic), so at most 3
  flashes, the safety bound. A step that starts at the level camera and is finished near it swings a region up to four
  times; with what fits beside it in 60 frames, two swings of the step before and one cut, or two cuts, that is at most
  7 swings, 3 flashes (arithmetic). 264 samples in 8 levels at 1.2 radii reached 5 swings [M]. R03-G23-10 measures the
  six cases on the full screen, in all tiers and with an orbited
  camera; the device campaign repeats them.
- An argument covers what the cases do not: 60 frames hold at most 5 cuts 12 apart, each at most one swing per region,
  so at most 2 flashes. For steps there is no such proof; 28 of 100 levels were computed, and one picture stands for 2
  or 3 frames. The plan repeats the model with all levels; the simulator decides.

## What the models are

Folder `models/`, standard Python without packages, run from the repository's root. `agrules`, `agterms`, `aglook`,
`agscene`, `agstep` and `agray` come from the R03-G23-05 plan model, brought to the committed values (curtain top 0.06,
frame drop 0.10), with a halo and raised rods added. New: `agview` (camera, legal edits), `agflash` (pictures and
flashes), and one `run_…` file per section: `sizes`, `picks`, `cover`, `order`, `mark` (highlight), `flash`, `pace` and
`mix` (flashes), `cases` (levels named in the tests). Recorded outputs: `mark_all.txt`, `flash_cuts.txt`,
`flash_steps.txt`, `mix_first.txt`, `mix_a.txt`, `mix_b.txt`.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps, caller ticks and the caller's frame index.
- **Portability.** The highlight comes as extra variants of the existing GLSL ES 3.00 programs, so the recorded base
  sources stay byte-identical; at strength 0 the base expression runs. The uniform vectors are counted by the existing
  test (asserted limit 32).
- **Memory.** One snapshot reference, one flow, one orbit and one pacer: under 1 MB (to be measured). No mesh is cut or
  kept for picking; the scene cache does not grow.
- **Performance.** At most one pick per touch-down, over at most 40 points and capsules. A drag costs one picture change
  per step, not per direction, so fast input cannot queue work. Latency and feel are measured only on devices after
  ImplementationLock-100.
- **Short tests.** Transcripts and 180-frame series only; no soak or long replay; no wall-clock assertion on CI.
- **Originality and licensing.** Code and shader change are written for this app; no third-party library or asset.
- **Privacy, no ads.** No input is recorded, logged or sent. No analytics, ad SDK or tracking identifier. Texts are
  English strings in a fixed table, localized later with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G23-01 actions. A game is replayed from its action list, never from pointer
  events or previews. Pointer transcripts are fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. Only two answers are
  given without asking the rules, with the same cue and text: a drag or arrow on a locked light while the play is open,
  and a drag or arrow on any light after the end.
- **Refusal table** (shared `SceneAnnouncements` wherever one fits). Lights are counted from 1, as their dots show,
  and bands from 1 as well (circle 1, triangle 2, square 3; corrected at implement, 2026-12-27):

| Reason | Cue | Text |
|---|---|---|
| `levelEnded` | `none` | solved: `SceneAnnouncements.finished`, "Solved — this level is finished"; impossible: "No setting of the lights gives this aurora" |
| `staleTick` | `none` | nothing |
| `unknownSource`, `valueOutOfRange` | `shakeSource` | the shared not-possible text |
| `lockedSource` | `lockSource` | "Light k is locked" |
| `unchanged` | `none` | "Light k already points d" |
| `outsideCrystal` | `bumpFacet` | "Light k cannot leave the crystal" |
| `occupied` | `bumpFacet` | "Another light is there" |
| `budgetExhausted` | `flashBudget` | the shared no-moves text |
| `nothingToUndo`, `nothingToRedo` | `none` | the shared texts |

- **After an accepted action.**
  - Edit: "Light k points d" or "Light k moved d", then the verdict in words: "Every target glows", "n of m targets
    glow, band b at the d side is dark" or "A stray glow of band b at the d side".
  - Undo, redo or restart: "Undone", "Redone" or "Restarted", then the same verdict.
  - Check: solved and impossible give the texts above; a failed check gives "Not solved yet" and the verdict.
  - Candidate: "Preview: light k points d, not set", then the verdict of the preview; for a place outside or taken only
    "not possible there".
- **UI.** This gate supplies the two rows and the scene. The edit counter and the Undo, Redo, Restart and Check buttons
  belong to the later screen. At accessibility text sizes the rows wrap.
- **Limits.** At most 2 pointers; one action per lifted drag, press, key or custom action, none per adjustment; rules'
  limits: 1 … 4 lights, lattice 4 … 10 a side, at most 81 places, budget 1 … 40.

## Counterexamples (real cases the interaction must catch)

1. **The gap that was handed over.** Steps may start 20 frames apart by the hand-over of R03-G23-05, which measured one
   edit of ag-021. On ag-010 a player who sends the light one place to and fro at that pace (22 frames per step) gets 3
   flashes in 60 frames, with no highlight at all [M]. A test on ag-021 passes; the case ag-010 fails (SC-006).
2. **The badge behind glass.** On ag-081 the badge of band 1 on the north-east side stands behind a curtain in the first
   view. A pick by depth reads the curtain or gives the drag to nothing; so do badges in 84 of 100 levels [M] (SC-002).
3. **The reset that goes elsewhere.** The shared framing resets to yaw 0.6 and pitch 0.35; the scene of this game is
   framed at yaw 0 and pitch 1.0. A controller built on it unchanged jumps on the first touch, and picking and picture
   disagree. A test that compares the camera with the framer's own first orbit passes; one that compares it with
   `levelCamera` fails (SC-004).
4. **The lit rods nobody sees.** On ag-088 the rods of light 2 have 33 free pixels at 256 × 256, at a contrast of 1.5 to
   their unlit state [M]. A test that only asks "did a pixel get lighter" passes; naming the light from the still fails
   (SC-007).
5. **The ticking fan.** If each of the eight directions passed were an edit, the first move of ag-001, a half turn,
   would cost 4 of 5 edits (US1 scenario 1, SC-001 "half turn").

## Impossible states

- An action sent by a tap, a control button, a running drag, a camera move or a change of selection or preview.
- Two actions from one lifted drag, press, key press or custom action; a `turn` whose aim is the play's own, except by a
  press on that direction.
- An accepted edit of a locked light, or an edit spent by a refusal.
- An accepted action of any kind after the play was solved or found impossible.
- A preview without a selected control, of a locked light, or drawn at a place outside the crystal or on another light;
  two previews at once.
- A preview, selection or camera in the play, its fingerprint or a save.
- A change of the picture that starts before the gap of the last one is over, or a step broken off by a wish.
- A drawing that is given a setting of another level.
- A reading that disagrees with the shown setting, or a verdict shown in the picture but not in words.
- Lit and flat drawing seen from different cameras; an eye below the bed.

## Shared code and lifts

- **Two lifts, decided at plan (P10)**: `SphereView` for the framing and `BlendPacer`, in one VisualCore window.
- **First lift (O5):** authored yaw, authored pitch and the pitch range as parameters of
  `SphereFraming.orbitLimits`, its portrait form and `SphereFramer`, with today's values as defaults, so every other
  game keeps its bits. It needs tests, the API baseline and the reference regression. Snowflake Foundry (R03-G24) and
  Geode Locksmith (R03-G25) start at yaw 0 and pitch 1.0 and 1.1; both can use the same parameter (research D1).
- **Second lift:** the pacer that keeps one paced picture and plays its steps. R03-G22-06 planned a private one and
  named the second game that blends as the trigger. The frame driver of Wavefront Weaver only cuts and stays where it
  is.
- Not lifted: Wavefront Weaver's `WeaveStepChooser` (drawn directions of a 3D lattice). On one plane the shared
  `HandleDrag` gives direction and angle without a second copy.

## Handed to later gates

- **R03-G23-07:** if it adds a look for Increase Contrast, the flash statement of that switch (today only the gain could
  change, and at gain 1 nothing does); real wiring of VoiceOver, Switch Control and increased contrast; when
  `showsVerdict` is true; the first-use hint that a light is pulled and a beam is swung; haptics and sound for the cues.
- **R03-G23-08:** the experience core with saved play; nothing of selection, preview or camera goes into it.
  `qualityTiers` equal the four rows of the look table.
- **R03-G23-09:** golden pictures of selected and previewed states, the digest of the expanded shader variants.
- **R03-G23-10:** the presenter: one pacer kept across levels, at most 60 frame indices a second at 120 Hz, the history
  buttons, drawing of the cues, a look at the halo on a full screen; the flash cases of SC-006 on the full screen, in
  all four quality tiers and with an orbited and a near camera; the flat fallback asks for cuts as Reduce Motion does.
- **X-R03-G23:** every iOS 26.5 run. **Device campaign:** latency, feel, VoiceOver, hardware keyboards.

## Contradictions and gaps found (the source wins)

| Place | Says | Source or remedy |
|---|---|---|
| hand-over T-R03G2305-052 | 20 frames between two step starts, 10 between two cuts | [M] shows 3 flashes at 22 and at 10; this gate asks for 36 and 16 (P1) |
| R03-G23-05 flash statement | bound shown for the second edit of ag-021 to and fro | says nothing about a light that changes its place; the cases of SC-006 are other levels |
| `SphereFraming.orbitLimits`, `SphereFramer` | first view yaw 0.6, pitch 0.35 | `AuroraGeodeStep.levelCamera`: yaw 0, pitch 1.0 (O5) |
| flat fallback drawing | keeps a camera of its own from the snapshot, cannot step | gets the shared camera; every change is a cut |
| R03-G23-05 hand-over in its text | lights **and lattice points** are picked | a lattice point has nothing to do or read, and lies 20 … 42 points from the next; only lights, fans and facets are touched |
| shared solved text | "undo or restart to keep playing" | this game refuses both after the end; `SceneAnnouncements.finished` is used |
| archived design, controls | rotate, cut and exchange crystal solids | R03-G23-01: the crystal is fixed, lights move and turn |
| archived design, win rule | tolerance predicates, "held for 5 fixed ticks" | exact integers, judged by `commit` |
| archived design, input | two-finger orbit; an own app and folders | the shared arbiter (one-finger orbit, pinch) and one app govern |
| archived design | pause, undo and retry are always supported | the rules refuse undo and restart after the end; a new play starts the level again (R03-G23-10) |

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the pickers, the gesture arbiter, the carry flow, the highlight, the strip, the pacer
  or the input view;
- adds a second action set beside R03-G23-01's, or a second ray or judgement rule for readings;
- adds a second blend between settings or a second flash counter;
- finds, at plan, that a recorded gate already provides this game's input.

On 2026-12-27 no input, picking or strip file exists for this game (source search).

## Exit gates

- Host tests: controller, row, keyboard and accessibility transcripts; readings; picking fixtures; refusals; pacer
  series.
- The flash model repeated at plan with all 100 levels, recorded in research.md.
- Simulator tests on iOS 27.2, one pass: adapter, transcripts, flash series first, then highlight parity, row sizes and
  stills. The same classes run on iOS 26.5 at X-R03-G23.
- ci-local, docs and script tests; the reference regression and API baseline for the lift; converge until nothing is
  appended.
- Evidence: the exit status of each run-check; independent replay proof (the Core replays each fixture's action list to
  the pinned digest); stills as PNG with SHA-256; the source hash (the commit); the simulator result bundle and log. A
  ticked Markdown box is never evidence.

## Proposed files

Paths lie in `Packages/ExperiencesRound03/AuroraGeode/` unless a full one is given.

- `Scene/AuroraGeodePicking.swift`: lights, rods and lanes from the drawn setting, and the order of a touch.
- `Scene/AuroraGeodeInteraction.swift`: the controller, selection and preview.
- `Scene/AuroraGeodeInputMap.swift`: keys, accessibility commands, readings, texts, settings.
- `Experience/AuroraGeodeInputView.swift`: the thin adapter over the shared input view.
- `Experience/AuroraGeodeLightStrip.swift`: control row and direction row over the shared strip.
- `SceneTests/AuroraGeodeInteractionTests.swift`, `SceneTests/AuroraGeodePickingTests.swift`,
  `SceneTests/AuroraGeodePacingTests.swift` and `SceneTests/Fixtures/interaction-transcripts.json` (fields `method`
  and `during` for every case).
- `ExperienceTests/AuroraGeodeInputTests.swift`, `…HighlightParityTests.swift` and `…PacingFlashTests.swift`; stills
  under `docs/apps/aurora-geode/stills-input/ios27/`.
- Edits: `AuroraGeodeShading.swift`, `AuroraGeodeShaders.swift` and `AuroraGeodeLitDrawing.swift` (highlight, also
  during a step), `AuroraGeodeGeometryDrawing.swift` (camera); `Packages/ExperiencesRound03/Package.swift`
  (VisualCoreUI, fixture resources); for the lift `SphereFraming.swift`, `SphereFramer.swift` and their tests in
  `Packages/VisualCore` with the API baseline; `docs/automatedtesting.md` and `README.md`.

The final cut is the file table of plan.md.

## Amended at plan, 2026-12-27

| Id | Where | Change | Reason |
|---|---|---|---|
| P1 | O4, FR-008, input schema, US5, SC-006, §Impossible states by reference | 36 frames after a step start and 16 after a cut instead of 30 and 12, also as lowest values; at rest after 63 or 79 frames instead of 57 | the exact search reaches 3 flashes at 30 and 12 in 58 levels, and at 30 and 16 in 10 (research D2) |
| P2 | FR-008, §Edge Cases | a new light is a cut of its own before the step, not part of its first frame | together they swing a region a seventh time |
| P3 | FR-008, §Edge Cases | a step only when exactly one light differs; a restart is a cut | ag-069: a blend of two lights swings one region three times |
| P4 | §Edge Cases, FR-009, FR-010 | a command drops the preview a finger holds, never one set by keys for that reason; the shared call is named | all places say the same as the shared session |
| P5 | FR-010, SC-003 | criteria for the 44-point frames and for the turned arrows; frames may overlap | neither had one |
| P6 | FR-006, FR-008, §Edge Cases | the caller asks for cuts from the frame of the `fallbackReason`; both drawings without a camera stay as recorded | the flat drawing cannot step |
| P7 | SC-007 | the blind look comes before stills, on the real renderer, for all three lights of ag-088 | condition of the clarification |
| P8 | SC-006 | six cases, five of them the worst orders of the exact search; case 2 also with the old gaps for the record | the old cases were samples |
| P9 | FR-002 | during a step the pick uses the setting it leads to | the drawing hands out that one snapshot |
| P10 | §Shared code, §Proposed files | two lifts in one window; no frame driver in the game | research D1, D3 |
| P11 | FR-007 | two further programs instead of an addition to the slab's | the recorded texts stay byte-identical |
| P12 | US1 to O5 text | one line shortened | it had 121 characters |

## Corrected at checklist, 2026-12-27

| Id | Where | Change |
|---|---|---|
| F1 | FR-008, §Edge Cases, SC-006, §What the flash model says | nearer than the level camera every change is a cut; a step seen from near gives up to 4 flashes [M] |
| F2 | contract §Programs | the new programs are 10 and 11 with a class stride of 12; number 10 would have been the pins, 9 is asserted unknown |
| F3 | §Edge Cases, FR-009, SC-001 | a command during a touch: Escape, Return and arrows, a press on empty space, a replaced preview |
| F4 | contract §Programs; plan | the nine shader digests are printed before the first shader edit |
| F5 | contract, `BlendPacer` | its answers are complete and it is tested with the gaps of both games |
| F6 | US3, FR-006; contract, `SphereView` | what "exactly" compares; the test holds its own copy of the old expressions |
| F7 | §What the flash model says, §Handed to later gates, §Contradictions | what the bound leaves out, and the gates that measure it; 30 and 12 removed as a demand |
| F8 | SC-006 | tier, glow, beat, start and pacer of the six cases; case 2 also from near |
| F9 | SC-007 | the order of the blind look |
| F10 | §Edge Cases, FR-009, §Replay, SC-005 | arrows after the end; partners of the second finger and the orbit on every route |
| F11 | plan §Run-checks | switches, folders, CPU time, filter of group h |
| F12 | §Edge Cases | a pulled light is lit first and moves 16 frames later |

## Corrected at analyze, 2026-12-27

The full list, A1 … A16, stands at the end of plan.md.

| Id | Where | Change |
|---|---|---|
| A3 | FR-008, §What the flash model says | a step finished near the camera: at most 3 flashes, said plainly |
| A4, A5 | FR-002, §What a touch means | free rods first, also on a locked rod; the rod's distance is that to its centre line; the front rod of several |
| A11 | §Edge Cases | a window turned after an orbit |
| A12 | SC-007 | order of the pictures by their SHA-256 |
| A15 | §Canonical overrides, SC-002, §Proposed files | shared pieces really used; two cameras; no field `access` |

## Assumptions

- The presenter (frame loop, screen and registration) arrives at later gates; this feature is tested with a scripted
  frame index of at most 60 a second. At 120 a second the same gaps would allow twice the flashes.
- The level camera depends on the level only, never on the setting, so no edit moves the view.
- A cut is one step up or down in each region. The camera is moved by the player's finger and is not counted as a flash;
  what the picture does while the camera stands somewhere else is counted (FR-008).
