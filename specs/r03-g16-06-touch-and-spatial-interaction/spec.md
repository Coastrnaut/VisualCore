# Feature Specification: R03-G16-06 — Color Vaults: Touch and spatial interaction

**Feature Branch**: `r03-g16-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G16-06 (migration ledger, game feature of experience R03-G16) · FR-R03G1606-###,
SC-R03G1606-###, T-R03G1606-###

**Input**: the archived R03-G16-06 `/speckit-specify` prompt (round3.md line 17529) with the canonical overrides of
the invocation.
- Product intent: "Route light through nested chambers with subtractive filter gates."
- Hero art: colourful refracted-looking pools inside faceted rooms; GLSL hue transforms, procedural glass polygons,
  spline light tubes and glow.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Math basis: discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph code. In this game
  (R03-G16-01) chamber k shows its parent's hue plus its gate's shift δ_k (`ColorVaultsField.hues`); it is lit when
  its parent is lit and its hue lies off its gate's filter arc (`ColorVaultsField.lit`, by `HueStep.isOnArc`). The
  glyph is `HueStep.glyph` (spelled out by `HueStep.name`, for example "hue 4 (triangle, two marks)").
- Solver basis: constraint propagation and backtracking with a uniqueness proof (R03-G16-02).

**Source provenance**: the archived specify prompt of R03-G16-06 (`python3 scripts/planning_index.py prompt --feature
R03-G16-06 --stage specify`); the R03-G16 design in `docs/archive/planning/rounds/round3.md` §16 (controls "Match
spectral state in 3D without conflicting colors"); `docs/catalog/experience-catalog.json` (R03-G16, family "Chromatic
logic", premium); the committed Color Vaults targets of R03-G16-01 … 05 (all recorded pass); the recorded touch
features of Polar Waveglass (R03-G09-06, the latest recorded -06, commits `83f0ab333` … `fa9f3b898`) and Gradient
Locksmith (R03-G06-06, the closest move model: a stepped wheel about the vertical axis) as the pattern; the shared
code of VisualCore and VisualCoreRendering read at HEAD `c2a675fc2`. The numbers below were compared with the installed
code and the run-check logs on 2026-12-26 (tasks.md §Reconcile amendments).

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `ColorVaultsScene` and `ColorVaultsExperience` targets of
    `Packages/ExperiencesRound03` (experience R03-G16). It adds shared sources to `Packages/VisualCore` only where a
    piece is lifted.
  - It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no presenter,
    registration or `project.yml` link: Color Vaults becomes a registered candidate at R03-G16-10 and is integrated
    at X-R03-G16.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it.
    No advertising of any kind, no network, no tracking.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces
  already in VisualCore (source read 2026-12-26):
  - the bounded orbit camera (`BoundedOrbit`, `OrbitCamera`), `CameraGestureMap.standard`,
    `GestureDeclaration.sceneDefaults`, `SphereFramer` and `ScreenProjection`;
  - the scene picker (`ScenePicker`, `Pickable`, `PickShape`) with exact mesh hits, the nearest hit in depth and its
    screen fallback (`ScenePicker+TouchPick.swift`, minimum touch radius 22 points); the coded pick shapes
    `PickShape.codedMesh(_:codes:scale:)` and `PickShape.codedBox(_:codes:scale:)` (lift L1 of R03-G09-06) and
    `Mesh.subMesh(triangles:)` for the clash-bar slices (Clarifications Q3, amended);
  - the twist-control flow `TwistControlGesture` / `TwistTarget` / `TwistGestureOutput`. A Color Vaults move is one
    hue step of one gate (`ColorVaultsAction.turn(gate:direction:tick:)`, direction ±1), exactly the stepped twist
    that flow carries;
  - `TwistControlSession` (with `reframe` and `resetView()`), `TwistTouchHandling`,
    `TwistGestureOutput.startsTwist(at:)`;
  - `RingTwist` (its camera form and `usable(at:touchRadius:)`), `SteppedCommit` (`resolve`, `wrap`, `unitStep`),
    `SceneInputRanges`, `SceneNearest`, `SceneSelectionCycle`, `SelectionHighlight` and `VertexCode.bounds(of:codes:
    scale:)` / `VertexCode.triangles(of:codes:scale:)`;
  - `SceneKeyInput`, `SceneKeyModifiers`, `SceneKeyBinding`, `SceneHistoryCommandMap`, `SceneAnnouncements` (with
    `levelEnded(failed:)` and `signed`), `SceneTestGeometry` of `SceneInputTestKit.swift`;
  - in VisualCoreRendering, the highlight uniforms with `GLSL/vc/highlight.glsl`, `LitShading.saturatedIfWhite` and
    `CodedPartCache`; in VisualCoreUI, `SceneInteractionView`.
  The handle kit (`SpatialHandle`, `HandleKind`, `HandlePicker`, `HandleDrag`, `DragConstraint`, `ControlHistory`) is
  not used: it serves continuous handles (round two), while every Color Vaults move is a discrete ±1 step and the
  play already keeps its own undo and redo (`SnapshotHistory`). A shared piece is changed only after a failing test
  and an ADR.
- **Reuse first (CLAUDE.md rule 13, owner rulings 2026-12-03).**
  - Color Vaults is the seventh twist-control consumer (after Prism Symphony, Harmonic Archipelago, Gradient
    Locksmith, Bessel Fountain, Phase Prism and Polar Waveglass) and the sixth lit game with a highlight.
  - Whatever its interaction would otherwise copy from an earlier game is lifted into VisualCore first. The earlier
    games adopt it with their pinned transcript digests unchanged.
  - The plan's copy check named one lift, L1 (`ScenePickCache.swift`), built and adopted by Polar Waveglass.
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3 (after
  ImplementationLock-100, `guard-device`); D3 is never updated from iPadOS 26.5, and no simulator figure is a device
  measurement.
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G16-04 (pass 2026-12-26, record commit `054ed5ba8`): `ColorVaultsSceneCompiler` and its per-level
    `VaultSceneCache`.
    - Layout (`ColorVaultsSceneCompiler.layout`): chamber 0 at (0, 0) with circumradius 4.0; each child j of c of
      chamber k at 0.5 R toward φ = π/2 + 2π j ÷ c, circumradius 0.38 R, depth d + 1; floors span y 0.14 d …
      0.14 d + 0.10. North is −z. A room of depth 3 has circumradius 4 · 0.38³ ≈ 0.219.
    - Parts, in order: vault 0 (every chamber's hexagonal floor prism, merged); gate k for k = 1 … n − 1 (a ring of 12
      hue tiles between 1.04 r and 1.12 r, tall 0.18 r where the hue lies on the gate's filter arc, else 0.06 r, and
      a pointer at radius 1.08 r on the tile of the chamber's hue: a sphere of 0.06 r when the gate turns, a bevelled
      cube of 0.12 r when pinned); lights 0 (one spline tube per lit inner chamber, only when one is lit); targets 0
      (one beacon per targeted inner chamber); clashes 0 (one bar of radius 0.03 per clashing wall, only when one
      clashes).
    - Hue angle (`ColorVaultsSceneCompiler.hueAngle`): π/2 − 2π h ÷ 12, hue 0 north and hues clockwise seen from
      above.
    - The records: chambers (parent, depth, hue, lit), gates (shift, filter start and width, pinned, blocked), the
      lit inner chambers, the targets (stored target, holds), the clashing walls and the judgement text; bounds,
      pinned scene digests and five unlit stills per runtime under `docs/apps/color-vaults/stills/<runtime>/`.
    - The cache keeps the vault and targets meshes per detail row and each gate mesh per (row, gate, hue of its
      chamber), at most 256 per row; lights, clashes and records are built per snapshot.
  - R03-G16-05 (pass 2026-12-26, record commit `11c185818`): the lit drawing `ColorVaultsLitDrawing` on the shared
    keyed lit part drawing.
    - Look: `VaultLookTable` with four tiers, `VaultShading` (the CPU twin), `VaultStateUniforms`, five palettes, the
      glow with Reduce Flashing, a beat with Reduce Motion.
    - `VaultPartCodes` at scale 16: vault code c for chamber c; gate k codes 0 … 11 for the tiles and 12
      (`VaultPartCodes.pointerCode`) for the pointer; lights code j for the j-th lit inner chamber's tube; targets
      code t for the t-th targeted inner chamber's beacon; clashes not coded. A part whose coding fails is drawn with
      code 0 everywhere and named in `codeReason`.
    - `ColorVaultsLitDrawing.update(setting:)` hands a new setting through the drawing's own `VaultSceneCache`.
    - Five lit stills (cv-001, cv-021, cv-041, cv-061, cv-081 at their target settings) per runtime on iOS 27.2 and
      26.5 under `docs/apps/color-vaults/stills-lit/<runtime>/` with `SHA256SUMS`.
- **Rules reused unchanged (R03-G16-01).**
  - Actions: `ColorVaultsPlay.apply(_:)` with the normalized actions `turn(gate:direction:tick:)` (gate id `g<k>`,
    `ColorVaultsField.gateID`), `undo`, `redo`, `restart` and `commit`.
  - Typed refusals: `ActionRejected.Reason` is levelEnded, staleTick, unknownGate, badDirection, pinnedGate,
    budgetExhausted, nothingToUndo or nothingToRedo. `ActionRejected.Cue` is `shakeGate`, `lockGate`, `flashBudget`
    or `none`.
  - `ColorVaultsField.turned(_:_:_:)`: the one turn rule. The shift moves on the ring of 12 (11 + 1 → 0); no gate
    dial stops; a turn is never refused for what the vault then shows.
  - The judgement `VaultJudgement`: solved, unmatched(astray:leaks:clashes:) or impossible. Also
    `ColorVaultsField.readout`, `describe(_:_:chamber:)`, `describe(_:_:gate:)` and the play fingerprint.
  - Costs: a turn costs one move; undo, redo, restart and commit are free. A commit that does not solve gives
    `failedCommit(judgement)` and changes nothing else. Solved and impossible end play.

## Product meaning

A faceted vault holds up to twelve nested rooms. Light of one hue enters the outer vault. Each inner room is entered
through a gate: a ring of twelve glass hue tiles round the room with a pointer on the tile of the hue that room shows.
The gate shifts the hue it receives from the room around it; its tall filter tiles absorb the hues they cover, so a
room whose hue falls on its own filter stays dark, and so does everything inside it. Beacons over some rooms show the
hue (or darkness) the room must show, and two neighbouring lit rooms of one hue clash.

This feature makes the gates physical:
- Put a finger on a turnable gate (its ring or its pointer) and sweep round the room. The pointer moves one tile, and
  the room, every room inside it, the light tubes, the beacons and the clash bars show the new vault at once.
- Let go, and the turn is applied for one move.

A tap on a gate, a room floor, a beacon or a light tube reads it out: which hue, lit or dark, what it needs. A tap on a
clash bar names the two rooms that clash.

The same moves are possible without touch. A hardware keyboard and VoiceOver reach every gate and every room, and
undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G16-01, so the same action
list gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-26

Resolved by the lead under the owner's standing delegation, each with the recommended option of the specify draft;
the rejected alternatives are kept so the choice can be tested and revisited.

- Q: Which way is +1, and on which ring does a gate twist? → A: the shared `RingTwist` camera form about world
  (0, −1, 0), centred on the room's centre (x_k, bottom_k, z_k) with radius 1.08 r_k (the pointer's circle). A +1
  turn raises the room's hue by one and moves the pointer one tile clockwise seen from above (`hueAngle` runs
  clockwise), so a finger moving clockwise round the room seen from above gives +1, the rule Gradient Locksmith's
  wheels use (R03-G06-06 clarification). When the ring gives no direction (a deep room's ring smaller on screen than
  the touch radius, a ring seen edge-on, or a finger within 8 points of the ring's projected centre), screen +x
  travel applies: right is +1.
  Rejected: screen-space vertical drags (ignore the ring the player sees); a per-gate axis through the pointer (no
  shared form exists for it); counter-clockwise +1 (contradicts the hue order drawn by R03-G16-05).
- Q: What does a pick on a room select? → A: a room is selected by its floor (vault code c), its beacon (targets
  code t) or its light tube (lights code j); all three name chamber c. A gate part k (tiles and pointer) names gate k
  as a whole; each gate is its own part, so its picking needs no code split.
  Rejected: floor only (beacons and tubes would be dead to taps); tile-level gate picks (a tile choice is not a
  move in this game).
- Q: Can clash bars be selected? → A: no. A tap on a bar reads the clash and leaves the selection as it was (as
  Polar Waveglass's rim tube). The clashes part stays uncoded, as R03-G16-05 drew it, so each bar is picked through
  its own `PickShape.curve` built from the layout and the snapshot's clash records (radius 0.03, the bar's own), and
  no highlight is drawn for it.
  Rejected: coding the clashes part (changes the R03-G16-05 part codes and its pinned look); ignoring bars (a clash
  would have no spoken reading).
  Amended 2026-12-26 (checklist F5; plan open point O6, the lead's ruling): a bar is picked by its own triangle
  slice of the clashes part (`.mesh` of the b-th equal slice, `Mesh.subMesh(triangles:)`), not by a
  `PickShape.curve`. The slice is the drawn capsule itself, and as a mesh it joins gates, floors, tubes and beacons
  in the one screen fallback ranked by screen distance (a `.tube` would take the picker's own thin-shape fallback
  first, ahead of a nearer gate). A clashes part whose triangle count is not a multiple of its bar count gives no
  bar pickables (fail closed). Selection and highlight rules are unchanged.
- Q: What do a pinned gate, and arrow keys without a selected gate, do? → A: a pinned gate is
  `.control(gate, twist: nil, limit: 0)`: a tap selects and reads it; a drag reports `lockGate` and "Gate k is
  pinned" once, then orbits. Arrow keys with a room or nothing selected send nothing and announce "Select a gate
  first".
  Rejected: making pinned gates unpickable (the player could not learn why they do not turn); arrows turning the
  last-used gate (an invisible target).
- Q: At which quality tier is the drag preview compiled? → A: the preview setting is `ColorVaultsField.turned` of
  the shown setting, handed to the drawing's existing `ColorVaultsLitDrawing.update(setting:)` and so compiled
  through its `VaultSceneCache` at the tier it is showing; rebuilds are coalesced to one per frame. A preview
  rebuilds only the gate meshes of the turned gate's subtree at hues not cached, the lights and the clashes.
  Rejected: a fixed low tier for previews (a visible pop on release); a second preview cache (duplicates the
  R03-G16-05 cache and its memory bound).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sweep a gate (Priority: P1)

The player touches a turnable gate and sweeps round its room. Once the sweep passes half a step, the pointer shows
the next hue. The room and every room inside it re-colour, light tubes appear or vanish, and beacons and clash bars
show whether the targets would be met. On release, exactly one turn action is applied.

**Why this priority**: turning a gate is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level and a turnable gate k, **When** the finger goes down on its ring or pointer and sweeps
   clockwise round the room seen from above past the drag threshold and half a step of travel, **Then**:
   - the pending count is +1;
   - the preview shows `ColorVaultsField.turned(level, setting, turn)` for the turn (gate k, +1), with its rooms,
     pointers, tubes, beacons and clash bars;
   - no action is sent before release.
2. **Given** that sweep, **When** the finger lifts, **Then** exactly one action `.turn(gate: "g<k>", direction: +1,
   tick:)` is sent at the current tick, one move is spent and the preview ends.
3. **Given** a sweep counter-clockwise past half a step (or to the left where the ring is too small on screen),
   **When** the finger lifts, **Then** exactly one `.turn(gate: "g<k>", direction: −1, tick:)` is sent.
4. **Given** a sweep that went on past several steps, **When** the finger lifts, **Then** still exactly one turn of ±1
   is sent; a sweep brought back to 0 sends nothing and spends nothing.
5. **Given** a sweep that began on gate k and drifted over another gate's ring, **When** the finger lifts, **Then**
   the turn is for gate k, taken at touch-down.

---

### User Story 2 - Pinned gates answer instead of moving (Priority: P1)

The player tries to turn a pinned gate (a cube pointer instead of a sphere). Nothing moves; the gate shows why.

**Why this priority**: pinned gates are part of each puzzle, and their pointers still move when a gate around them
turns; a player must learn why such a gate refuses, or the level reads as broken.

**Independent test**: host transcripts of these drags give no action, the cue, the announcement and an unchanged
fingerprint.

**Acceptance Scenarios**:

1. **Given** a pinned gate k, **When** its ring or pointer is dragged, **Then** no action is sent, `lockGate` and
   "Gate k is pinned" are given once, and the drag orbits the camera.
2. **Given** cv-021 (gate 1 turnable, gates 2, 3 and 4 pinned inside room 1), after an accepted turn of gate 1,
   **When** pinned gate 2's moved pointer is dragged, **Then** the result is that of scenario 1: neither gate 1 nor
   gate 2 is turned.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap on a gate selects and reads it; a tap on a room floor, its beacon or its light tube selects and reads the room;
a tap on a clash bar reads the clash. Where a nested room's floor, its beacon, a tube and the floor of the room around
it overlap in the picture, the touch picks the part nearest the viewer under the finger. A drag from the outer floor
of a room with no gate under the finger, from empty space or from a clash bar orbits the camera within limits; a pinch
zooms within limits; a double tap on empty space or "Reset view" returns to the authored view.

**Why this priority**: hues, filters, targets and clashes carry the puzzle; reading them exactly, and seeing the
nested rooms from every side, is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a nested room whose floor lies inside the floor of the room around it in the authored view, **When** the
   touch lands inside the nested room, **Then** the nested room is read (for example "Chamber 3, inside chamber 2,
   hue 7 (square, two marks), lit, target dark, leaks", cv-081 at its start). No action is sent, and the outer room is
   not read.
2. **Given** a drag from empty space, **When** it moves, **Then**:
   - yaw and pitch change at π/600 rad per point within the orbit limits;
   - a pinch changes the distance within its limits;
   - a double tap on empty space restores the authored view exactly;
   - the play fingerprint never changes.
3. **Given** any selection, **When** empty space is tapped, **Then** the selection clears.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every gate and room, turns gates, and uses
undo, redo, restart, check and reset view, with the same actions and move costs as touch.

**Why this priority**: the app's accessibility promise; every experience must be fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the
same action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected turnable gate, **When** → (or ←) is pressed, **Then** one turn +1 (or −1) of that gate is
   sent; one move is spent and the gate's reading is announced.
2. **Given** VoiceOver on a gate's element, **When** the user swipes up (or down), **Then** the same turn as the
   keyboard is sent. On a pinned gate the adjustment gives the cue and text of User Story 2 and sends nothing.
3. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching custom action is chosen), **Then**
   undo, redo, restart or commit is sent once at the current tick.

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When the rules refuse an action (no moves left, nothing to undo, the level ended), the player sees the cue and hears
why, and the play state does not change.

**Why this priority**: refusals are rare but must never look like a broken control.

**Independent test**: one transcript per refusal reason surfaces its cue and text and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a play with its budget spent, **When** a turn is sent, **Then** the rules refuse it with
   `budgetExhausted`; the interaction shows `flashBudget` and announces the shared no-moves text.
2. **Given** an empty undo list, **When** undo is sent, **Then** the shared nothing-to-undo text is announced and
   nothing changes.
3. **Given** a refusal, **When** it is reported, **Then** the interaction never retries the action.
4. **Given** a solved level or a level that ended `impossible`, **When** a gate is swept, **Then** nothing is pending
   and the level-ended text is announced once per gesture.

---

### Edge Cases

- **Second finger during a sweep.** The pending turn is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Sweep back to the start.** A pending count that returns to 0 before release sends nothing.
- **Shift wrap.** A shift of 11 turned +1 shows shift 0 (the rules' ring of 12); the pointer moves one tile on, and
  the preview shows it.
- **A turn moves a whole subtree.** Turning gate k changes the hue of room k and of every room inside it, so every
  pointer in that subtree moves, pinned ones included. The preview shows all of them; a pinned pointer that moved
  stays pinned (User Story 2, scenario 2).
- **Parts that appear or vanish.** The lights part exists only while an inner room is lit and the clashes part only
  while a wall clashes. A preview may add or remove tubes and bars; picking always uses the touch-down snapshot.
- **A dark room's gate.** Turning the gate of a room that its parent leaves dark is accepted and costs a move
  (R03-G16-01 clarification 5); the preview shows no change of light, and the reading says "no light reaches it".
- **Which room.** Nested floors overlap in the picture. The nearest hit in depth names one: a nested floor lies 0.14
  higher than its parent's, and its beacon and tube stand above it.
- **Which gate.** Each gate is its own part; its tiles and pointer name gate k. A deep room's ring may be smaller on
  screen than the touch radius; the twist then reads screen +x (Clarifications Q1). The screen fallback runs only
  where the finger meets no surface at all, so over a floor a deep gate must be hit itself: the player zooms in, or
  uses the keyboard or VoiceOver, which reach every gate without a pick (US4).
- **A part whose codes failed.** The vault, lights or targets part (`VaultLookError.codes`, code 0 everywhere) is
  picked only as a whole: the vault part as chamber 0, the lights part and the targets part only when the level has
  exactly one lit inner room or one target; otherwise it only blocks (when both only block, they are one merged
  blocker). Gate parts need no codes. The keyboard and VoiceOver still reach every gate and room.
- **The backdrop and empty space.** A tap clears the selection; a drag orbits.
- **A failed commit.** A commit that did not solve leaves the play open with `failedCommit`; turns and checks stay
  allowed.
- **Selection of a part the next level does not have.** The selection clears on the next level.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn. The preview still shows the previewed setting, the
  selection is still shown by the accessibility value and announced, and play continues.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is not above the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1606-001**: A pure, host-testable gesture controller MUST turn pointer events and the touch-down scene
  snapshot into Color Vaults actions, camera changes, selection, a pending turn, a preview and feedback, with no
  screen.
  - Inputs: down, move, up and cancel, with 1–2 pointers.
  - It is built on the shared twist-control flow `TwistControlGesture` in VisualCore.
- **FR-R03G1606-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. The nearest hit in depth wins.
  - Each gate part is one pickable for its gate. The vault, lights and targets parts are split by their R03-G16-05
    part codes into one pickable per room floor, light tube and beacon (Edge Cases). Each clash bar is its own mesh
    pickable, the b-th equal triangle slice of the clashes part (Clarifications Q3, amended).
  - With no surface hit, the shared screen fallback picks a gate, a room or a clash bar within the shared minimum
    touch radius (22 points).
- **FR-R03G1606-003**: A drag from a turnable gate MUST twist it, clamped to ±1.
  - The shared ring twist about world −y through the pointer's circle (centre the room's centre, radius 1.08 r), so
    that clockwise seen from above is +1, with the shared screen +x fallback (Clarifications Q1).
  - While twisting, the preview MUST show, at the drawing's current tier, `ColorVaultsField.turned(level, setting,
    turn)` for a pending c = ±1, turn being `DialTurn(control: k, direction: c)` unwrapped (the initializer is
    failable; nil previews and sends nothing), and the shown setting for c = 0.
  - On release with c ≠ 0, exactly one `.turn(gate: "g<k>", direction: c, tick:)` MUST be sent through
    `SteppedCommit` (current the shift 0 … 11, places 12); nothing is sent otherwise.
- **FR-R03G1606-004**: A tap MUST select and announce, sending no action and agreeing with `ColorVaultsField.readout`
  and the snapshot's records at the shown setting.
  - A gate: "Gate k into chamber k: shift s, pointer on <hue name>", then the filter ("clear glass" or "filter of w
    hues from hue a"), then one of "passes light", "absorbs this hue, chamber k is dark" or "no light reaches it",
    then "turnable" or "pinned".
  - A room (floor, beacon or tube): "Chamber c" (or "Outer vault"), "inside chamber p" (left out for the outer
    vault, which has no parent), its hue name, "lit" or "dark", then "no target" or "target <hue name or dark>,
    holds / astray / leaks", then "clashes with chamber b" for each clashing wall it is part of.
  - A clash bar (read, not selected): "Clash: chambers a and b are both lit <hue name>".
  - Hue names are `HueStep.name` (number and glyph), so no reading depends on colour.
  - The parts of a reading are joined by ", " (data-model.md §Readings).
- **FR-R03G1606-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
  - The lit drawing MUST draw with the camera the picking uses: it gains a settable camera whose nil keeps the
    authored view of R03-G16-05 bit for bit.
- **FR-R03G1606-006**: Selection MUST be a single gate, a single room, or none.
  - Tapping empty space clears it and any pending turn. A sweep selects its gate without reading it.
  - The drawing MUST show the selection with the shared `SelectionHighlight` and highlight uniforms:
    - a selected gate: gate part k, codes 0 … 12 (its tiles and pointer);
    - a selected room: vault code c, and its beacon's targets code t when it has a target.
  - The look rules of R03-G16-05 are kept. A frame with no selection and nothing pending is bit-identical to the
    R03-G16-05 picture.
  - Selection, the pending turn and the camera are never persisted.
- **FR-R03G1606-007**: A keyboard map MUST provide these keys, producing the same actions as touch for the same
  intent:
  - Tab and Shift-Tab: the next or previous gate in chamber order 1 … n − 1, pinned included (wrapping);
  - C and Shift-C: the next or previous room in chamber order 0 … n − 1 (wrapping);
  - → and ←: a turn of +1 or −1 of the selected gate. A pinned gate gives the cue and text of FR-R03G1606-009 and
    sends nothing.
  - Escape: clear the selection; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check (commit); 0: reset view.
  - With nothing selected, each forward key selects the first item of its kind and each Shift form the last.
  - Arrows with no gate selected send nothing and announce "Select a gate first".
- **FR-R03G1606-008**: Accessibility MUST expose one element per gate and one per room, plus the shared "Reset view"
  when the camera has moved.
  - **Gate label:** "Gate k". **Value:** the reading without the label.
  - **Adjust** (turnable gates): increment +1, decrement −1.
  - **Pinned gates:** the same label and value; an adjustment gives the cue and text of User Story 2.
  - **Room labels:** "Outer vault" or "Chamber c". **Value:** the room reading; static.
  - **Custom actions** on every gate and room element, pinned gates included: Undo, Redo, Restart, Check
    (data-model.md §Accessibility elements).
  - Element frames MUST come from the shared projection of their own vertices (`PickShape.codedBox` of the whole gate
    part and of the room's floor code). Hidden parts give hidden elements. At most 11 gate and 12 room
    elements.
- **FR-R03G1606-009**: Every refused action MUST surface its `ActionRejected.Cue` and the announcement text of the
  fixed table (§Replay, invalid actions, UI and limits), and MUST leave the play state unchanged.
  - The interaction MUST never retry a refused action.
  - `staleTick` is a caller timing fault: its cue is `none` and nothing is announced.
  - A blocked drag or adjustment on a pinned gate surfaces the same cue and text as the rules' refusal without
    sending an action.
- **FR-R03G1606-010**: The same intent MUST cost the same moves whatever the input method: one move per turn; no move
  for selection, readings, preview, camera, a blocked drag or a cancelled sweep.
- **FR-R03G1606-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G16-02 (`ColorVaultsReplay.digest`), on the host and on the iOS 27.2 simulator; the iOS 26.5 run is made at
  X-R03-G16 (plan open point O3, the lead's ruling under the owner's faster-gates rule).
- **FR-R03G1606-012**: Every piece Color Vaults' interaction would copy from an earlier game (found by the plan's
  copy check) MUST live in VisualCore: `Packages/VisualCore` for pure pieces, `Packages/VisualCoreRendering` for GPU
  and UIKit.
  - Each lifted piece has `///` docs, an API baseline update and host tests. The earlier games adopt it with their
    pinned transcript digests unchanged, and the reference regression MUST pass when VisualCore changes.
  - Real GL stills of a gate highlight, a room highlight and a pending-turn preview MUST be captured offscreen on
    the iOS 27.2 simulator for three levels (the iOS 26.5 stills at X-R03-G16). They are stored as PNG evidence with
    their SHA-256; they are renderer output, not mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (or screen x) per step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.5 |

Invalid values are refused with reason code `r3-g16.input` through the shared settings check.

These are fixed values, not settings:
- the camera rate (π/600 rad per point) and the step clamp ±1;
- the gate ring: room centre, radius 1.08 r, axis −y;
- the highlighted cap (the shared one);
- the shared recognizers' drag start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Twist-control flow** (VisualCore, `TwistControlGesture<Control>`, reused unchanged).
- **Vault control** (`VaultControl`): a gate k (1 … n − 1), a room c or a clash bar b. A gate's action names it by
  `ColorVaultsField.gateID` ("g<k>").
- **Vault pick**: what a point picks — a gate, a room (by floor, beacon or tube), a clash bar, or nothing.
- **Vault interaction state**: the gesture's phase plus the touch-down snapshot, the selection (gate or room) and the
  pending turn (gate and count).
- **Vault interaction output**: the actions to apply, the camera, selection, preview setting, feedback cues and
  announcements.
- **Vault key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1606-001**: 16 of 16 scripted touch transcripts give exactly the expected action lists and final
  fingerprints on the host and on the iOS 27.2 simulator (iOS 26.5 at X-R03-G16, plan open point O3). The
  transcripts are 4 levels (cv-001, cv-021, cv-041, cv-081) × 4 gestures, the first three on gate 1 of each level:
  - a gate sweep +1;
  - a long gate sweep, still one turn;
  - a sweep returned to 0;
  - a sweep −1: on gate 1 (depth 1) of cv-001 and cv-021, on gate 3 (depth 2) of cv-041, and on gate 6 (depth 3) of
    cv-081. Both of those rings are below the touch radius on the 390 × 844 view (21.06 and 8.18 points, research D0),
    so these two sweeps read screen x (plan open point O5, the lead's ruling).
  A sweep starts at a point of the gate that the CPU ray test names as that gate by a surface hit (research D9), since
  a pointer's centre can be hidden by a room in front of it.
- **SC-R03G1606-002**: Depth picking on 3 levels (cv-001, cv-041, cv-081) at their start settings: 100 % of 64
  fixture points per level (the 8 × 8 lattice of cell centres over the screen rectangle of the projected scene box,
  research D9) pick the gate, room, clash bar or nothing the CPU ray test names: the nearest surface hit in depth,
  else the piece whose projected triangles come nearest within 22 points (FR-002's fallback), else nothing. One more
  point on cv-001's start clash bar, where that test names the bar, picks the bar. No touch on a room, a clash bar or
  empty space produces an action.
- **SC-R03G1606-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G1606-004**: Parity:
  - keyboard and accessibility transcripts for the same intents as SC-001 produce identical action lists and move
    counts (16 of 16 each);
  - on the five fixture levels (cv-001, cv-021, cv-041, cv-061, cv-081) each gate and room has one accessibility
    element with the stated label, value and actions;
  - every gate and room reading's state words equal `ColorVaultsField.readout`, the judgement and the drawn state
    uniforms.
- **SC-R03G1606-005**: A transcript of 10 cases covers each `ActionRejected.Reason` (levelEnded on a solved and on an
  impossible play) plus the blocked drag on a pinned gate. In 10 of 10, the case surfaces its cue and the table's
  announcement (none for `staleTick`) and leaves the fingerprint unchanged.
- **SC-R03G1606-006**: A transcript replayed twice, and on the host and the iOS 27.2 simulator (iOS 26.5 at
  X-R03-G16), gives the same action list, fingerprint and replay digest. The digest of the fixture transcripts is
  pinned. The earlier twist-control consumers' pinned transcript digests are unchanged after they adopt any lifted
  piece.
- **SC-R03G1606-007**: The highlight:
  - keeps the selected gate and room within 15° of their role hue in the shading twin. A role below HSV saturation
    0.10 (near-grey glass or steel) has no stable hue; its added light's saturation stays ≤ 0.25 instead;
  - raises their encoded luminance by at least 0.05 over the unselected part in the still. A class already fitted to
    white instead raises the mean saturation of its changed pixels by at least 0.05. The held star of a dark target
    is exempt: it is a near-white neutral mark, a hue on it would state a false target, and the selection shows on the
    room's floor; the star only never gets darker by more than 0.02. In the twin a solved floor, whose pool centre alone
    is fitted to white, is judged by its area-weighted mean luminance rise (at least 0.05 per tier and hue);
  - matches the GPU within 2/255 (iOS 27.2 here, iOS 26.5 at X-R03-G16);
  - leaves the five R03-G16-05 lit stills byte-identical with nothing selected (their `SHA256SUMS`);
  - keeps the R03-G16-05 caps and glow rules passing.
- **SC-R03G1606-008**: Stills of a gate selection, a room selection and a pending-turn preview for 3 levels (cv-001,
  cv-041, cv-081) are stored for iOS 27.2 with their SHA-256 (`docs/apps/color-vaults/stills-input/ios27/`). The
  iOS 26.5 stills and their comparison (at most 2/255 per channel between the runtimes) are made at X-R03-G16 (plan
  open point O3, the lead's ruling).

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 lit fragments, with no extension.
  Highlighted parts match their CPU twin within 2/255 (as R03-G16-05), on iOS 27.2 in this gate and on iOS 26.5 at
  X-R03-G16. The highlight variants keep R03-G16-05's budget of at most 44 uniform vectors per program, counted as
  there; the recorded base programs hold vault 41, gate 29 and targets 28, and with the three highlight scalars the
  variants measure 44, 32 and 31. The simulator tests assert the limit per variant class (`PROBE uniform-vectors`).
- **Memory.** The interaction keeps one snapshot reference, one twist flow and one orbit (under 1 MB). A preview
  change rebuilds at most the gate meshes of the turned gate's subtree at hues not cached, the lights and the
  clashes; the vault and targets keep their meshes. Rebuilds are coalesced to one per frame.
- **Performance.** At most one pick per touch-down, and O(chambers) other work per moved event (the level check of the
  play and the snapshot) plus one `turned`, one `judge` and one cached snapshot per change of the pending count.
  - The pickables are at most 12 room floors, 11 gates, 11 tubes, 11 beacons and 21 clash bars: 66, within the
    shared picker's 4,096 (`ScenePicker.maxPickables`). Their sub-meshes are cut once per snapshot.
  - Latency and feel are measured only on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G16-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. It never changes
  state locally. This feature delivers the cue values; the presenter of R03-G16-10 draws them:
  - `shakeGate` shakes the touched gate's ring for 0.25 s. With Reduce Motion the shake is omitted.
  - `lockGate` shows a lock mark over the gate for 0.5 s. With Reduce Motion the mark is shown without fading.
  - `flashBudget` pulses the move counter once for 0.5 s. With Reduce Motion it is a static highlight for 0.5 s.
  - Note 2026-12-26 (R03-G16-07, Q5): the screen draws these cues with the shared presentation, a 0.25 s wobble and the
    shared pulse, instead of a lock mark and 0.5 s; this gate delivers the cue names only.
- **Refusal table (shared `SceneAnnouncements` wherever one fits).**
  - `levelEnded`: `SceneAnnouncements.levelEnded(failed: false)` for a solved play and "No setting lights this vault"
    for an impossible one.
  - `staleTick`: nothing.
  - `unknownGate`, `badDirection`: `SceneAnnouncements.notPossible`.
  - `pinnedGate`: "Gate k is pinned".
  - `budgetExhausted`: `SceneAnnouncements.noMovesLeft`.
  - `nothingToUndo`, `nothingToRedo`: the shared texts.
- **After an accepted action.**
  - After a turn: the turned gate's reading.
  - After undo, redo or restart: the selection's reading (nothing with no selection).
  - After a commit:
    - solved: `SceneAnnouncements.solved`;
    - unmatched, by the first failing list of the judgement:
      - astray: "Not solved yet — chamber a shows <hue name>, wants <hue name>" (or "is dark, wants <hue name>");
      - leaks: "Not solved yet — chamber a is lit, wants dark";
      - clashes: "Not solved yet — chambers a and b are both lit <hue name>";
    - impossible: "No setting lights this vault".
- **UI** (the move counter and the buttons belong to the presenter of R03-G16-10).
  - The pending-turn preview is drawn as the vault at the previewed setting: the moved pointers, the room colours, the
    tubes, the beacons and the clash bars.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers, and one action per gesture, key press or adjustment. The rules' limits
  (R03-G16-01) bound the scene: 2 … 12 rooms, depth at most 3, 1 … 4 turnable gates, at most 21 walls.

## Counterexamples (real cases the interaction must catch)

1. **A nested room over its parent's floor.**
   - In cv-081 room 3 lies inside room 2, inside room 1, inside the outer vault; seen from the authored view all four
     floors overlap where room 3 stands, and room 3's beacon and tube stand above them.
   - A screen-space nearest-centre pick can choose the wrong room: room 3's centre lies 0.5 · r_2 ≈ 0.29 north of
     room 2's (room 2's only child sits at φ = π/2, and north is −z), while room 3's circumradius is ≈ 0.22, so on
     the south part of room 3's floor (more than ≈ 0.14 south of its centre) room 2's centre is the nearer one. The
     depth pick reads what is in front under the finger.
   - Room 3 must be read where the finger meets its floor first (SC-002).
2. **The pinned pointer that moved.** In cv-021, turning gate 1 moves the pointers of pinned gates 2, 3 and 4 with it
   (their rooms' hues follow room 1's). A drag on gate 2's moved pointer must give `lockGate` and "Gate 2 is pinned";
   it must not turn gate 1 because gate 1's turn moved it, nor gate 2 (SC-005).
3. **One move per step of a long sweep.** If each tile passed by a long sweep sent its own action, a full sweep round
   a room would send 12 turns, spend 12 moves (more than cv-001's budget of 7) and end on the same shift. The clamp ±1
   makes one gesture at most one turn (SC-001 "long sweep").

## Impossible states

- An action sent from a sweep whose pending count was 0 at release.
- Two actions from one gesture, key press or adjustment.
- A turn action for a pinned gate, or for the outer vault, sent by the interaction.
- A reading that sends an action or disagrees with the drawn state or the judgement.
- A camera change that alters the fingerprint.
- A preview of a setting the rules could not reach (every preview is `turned` of the shown setting).
- An accessibility element for a gate or room the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the scene picker, the gesture arbiter, the twist-control flow, the stepped commit,
  the ring twist, the highlight or the input view;
- adds a second action set beside R03-G16-01's or a second turn rule beside `ColorVaultsField.turned`;
- re-implements a hue, light or judgement computation beside `ColorVaultsField` for readings or previews;
- writes inside the game a piece an earlier game already holds (it lifts that piece instead).

It only maps inputs onto them.

## Exit gates

- Host tests:
  - any lifted shared piece;
  - the controller, keyboard and accessibility transcripts;
  - gate, room and clash readings;
  - picking fixtures and input refusals;
  - the earlier twist-control consumers' unchanged transcript digests.
- Simulator tests on iOS 27.2 (one pass): Color Vaults' adapter (touch bridging, key commands, accessibility
  elements), the interaction transcripts, the highlight parity, and the highlight and preview stills. The same
  classes run on iOS 26.5 at X-R03-G16, with SC-008's cross-runtime still comparison.
- ci-local, the reference regression (two chunks) when VisualCore changes, API baseline, docs and script tests;
  converge until nothing is appended.
- Evidence types:
  - the exit status of each run-check;
  - independent replay proof: the Core replays each fixture's action list to the pinned digest;
  - final render stills (PNG with SHA-256);
  - the source hash (the commit), the simulator result bundle (xcresult) and its run log;
  - later, signed device samples after ImplementationLock-100.
  A ticked Markdown box is never evidence.

## Proposed files (built 2026-12-26)

- Shared lift L1 (plan open point O1, the lead's ruling): `ScenePickCache<Key>` and `Pickable.wholeMeshes(_:)` in
  `Packages/VisualCore/Sources/VisualCoreScenes/ScenePickCache.swift` with tests, adopted by Polar Waveglass with
  its pinned interaction, scene, look and still pins unchanged. The `noHighlight` literal is not lifted (O2).
- `ColorVaults/Scene/ColorVaultsPicking.swift`: pickables from a snapshot, the room split by part code, the clash
  bars, the gate ring per gate.
- `ColorVaults/Scene/ColorVaultsInteraction.swift`: the controller on the shared flow, selection and pending turn.
- `ColorVaults/Scene/ColorVaultsInputMap.swift`: the keyboard map, accessibility commands, refusal and reading texts
  and input settings.
- `ColorVaults/SceneTests/ColorVaultsInteractionTests.swift` and `ColorVaults/SceneTests/Fixtures/`
  `interaction-transcripts.json`: host transcripts.
- `ColorVaults/Experience/ColorVaultsInputView.swift`: the thin adapter over the shared input-view body.
- `ColorVaults/SceneTests/ColorVaultsHighlightTwinTests.swift`: the highlight term of the shading twin (host).
- `ColorVaults/ExperienceTests/ColorVaultsInputTests.swift`: simulator adapter tests and stills; stills under
  `docs/apps/color-vaults/stills-input/ios27/`.
- `ColorVaults/ExperienceTests/ColorVaultsHighlightParityTests.swift`: the highlight parity against the twin and the
  uniform-vector counts of the variants.
- Edits:
  - `VaultShading.swift`, `ColorVaultsShaders.swift` and `ColorVaultsLitDrawing.swift`: the highlight; the drawing
    also gains the settable camera (the preview uses its existing `update(setting:)`);
  - any earlier game whose copy a lift replaces;
  - `Packages/ExperiencesRound03/Package.swift` dependencies (VisualCoreUI for the experience target);
  - the `docs/api` baseline when VisualCore changes.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Gates and rooms are named by their chamber index in texts, as `ColorVaultsField.describe` does (the outer vault is
  chamber 0, gate k enters chamber k); actions use the gate id "g<k>".
- The replay digest of R03-G16-02 is the Core's existing `ColorVaultsReplay.digest`; the interaction adds none of
  its own.
- Colour is never the only carrier. A room's hue is carried by its pointer's tile and its glyph name, and the states
  of targets and clashes by words in every reading.
- The impossible-play cases use the R03-G16-01 fixture level `r03-g16-cx-clash` (`certifiedImpossible`), rebuilt in
  the scene tests; the stored curriculum holds no impossible level.
