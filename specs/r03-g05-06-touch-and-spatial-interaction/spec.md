# Feature Specification: R03-G05-06 — Color Alchemy Spires: Touch and spatial interaction

**Feature Branch**: `r03-g05-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G05-06 (migration ledger, game feature of experience R03-G05) · FR-R03G0506-###,
SC-R03G0506-###, T-R03G0506-###

**Input**: the archived R03-G05-06 `/speckit-specify` prompt (round3.md, R03-G05 section) with the canonical
overrides of the invocation. Product intent: "Stack color-transforming towers to turn incoming beams into a target
spectrum." Hero art: luminous radial gradients and faceted glass spires; GLSL hue transforms, procedural glass polygons,
spline light tubes and glow. Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and
keyboard/assistive alternatives." Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, a
secondary glyph code; solver basis: constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Color Alchemy Spires targets of
  `Packages/ExperiencesRound03` (experience R03-G05), and shared sources to `Packages/VisualCore` where a piece is
  lifted. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G05, and the experience presenter is not part of this feature. The experience is
  premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - R03-F08: the bounded orbit camera, the camera gesture map, object controls (`SceneControls`), scene
    accessibility and the HUD scale;
  - R03-F06: the scene picker, with exact mesh hits and the nearest hit in depth;
  - the shared gesture arbiter and `GestureDeclaration.sceneDefaults`;
  - R03-G02-06's stepped-control kit as far as it applies (`SceneKeyModifiers`, `SceneKeyInput`, `SceneKeyBinding`,
    `SceneAnnouncements`, `SphereFraming`, `CameraGestureMap.standard`, `PickShape`, the iOS input bridge
    `SceneInputView`);
  - R03-G03-06's twist-control gesture flow (`TwistControlGesture`) as the model of the touch-phase machine.
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).** Color Alchemy Spires is the first round-three game whose move is
  carrying a piece from one place to another (a disc from the tray to a plinth, or back), not stepping a control in
  place. The shared twist flow cannot express a drop target, so the touch-phase machine of a carry — pick up on a
  source, hover over targets, drop once on release — is written once in VisualCoreScenes (proposal `CarryGesture`, a
  sibling of `TwistControlGesture` on the same arbiter, orbit and camera map; final cut at plan) so that every later
  game that moves pieces uses it rather than copying it. Anything else a second game would copy is lifted the same
  way.
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G05-04 (pass 2026-12-05): `ColorAlchemySpiresSceneCompiler` (parts plinth, rock, fixed, beam and tray with
    kind, index, role and mesh; a plinth is its base merged with its discs bottom first; disc of kind k a polygon of
    k + 3 sides; beams through the cell centres at the height of their level; one tray part with a pad per kind and the
    discs left; pinned scene digests), `SpireSceneCache`, the authored camera (yaw 0.6, pitch 0.35, 2.2 radii, field of
    view π/3) and the unlit drawing.
  - R03-G05-05 (pass 2026-12-05): the lit drawing (`ColorAlchemySpiresLitDrawing`, `SpireLookTable` with four tiers,
    glass tinted by the kind's turn with the kind carried as a code, beam segments in their own hue, held beams pulsing
    with the shared glow, `LitPartDrawing`), the CPU twin `SpireShading` with GLSL parity within 1/255, and five lit
    stills identical on iOS 27.2 and 26.5.
- **Rules reused unchanged (R03-G05-01):** `ColorAlchemySpiresPlay.apply(_:)` with the normalized actions
  `place(cell:kind:)`, `lift(cell:)`, `undo`, `redo`, `restart` and `commit`, typed refusals (`SpireRejectReason`;
  `SpireCue`: `shakeSpire`, `lockSpire`, `flashTray`, `flashBudget`, `none`), the judgement (`SpireJudgement`: every
  beam's arrival and match, every same-height conflict, one reason) and the state fingerprint. A place and a lift cost
  one move each; undo, redo, restart and commit are free.

## Product meaning

A board of plinths, rocks and fixed spires is crossed by beams of coloured light. The player builds spires by
stacking glass discs from a tray; each disc kind turns a beam's hue by its own step on the twelve-step ring, and a
beam is turned only by the disc at its own height. This feature makes the discs physical: put a finger on a disc kind
in the tray and carry it to a plinth, and while the finger hovers there the plinth shows the disc on top and the beams
crossing it change colour to what they would become. Let go and the disc is placed for one move. Carry the top disc of
a spire back to the tray and it is lifted. The same moves are possible by tapping (a tray kind, then a plinth), and
without touch: a hardware keyboard and VoiceOver reach every cell, every tray kind, every beam, undo, redo, restart,
check and reset view. A tap on a beam reads it out: where it runs, which hue it arrives with and which it needs.

The interaction never decides the rules. It only produces the normalized actions of R03-G05-01. The same action list
gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-05

- Q: What shape does the shared carry flow take, and does it change the twist flow? → A: a new sibling in
  `VisualCoreScenes`, `CarryGesture<Source, Target>`, on the same `GestureArbiter` over
  `GestureDeclaration.sceneDefaults`, the same `BoundedOrbit` and `CameraGestureMap.standard`. The first touch-down
  asks the game once for a `CarryTarget` (`.source(S)` a tap selects and a drag carries, `.blockedSource(S)` a tap
  selects and a drag reports `.blocked(S)` once and orbits, `.selectable(S)`, `.blocker`, `.empty`); while carrying,
  every move asks the game for the drop target under the finger (`Target?`) and reports `.hover(target)` when it
  changes; release reports `.drop(source, target)` once when the last hover is not nil, else `.cancelCarry`; a second
  pointer, a cancel or `cancel()` discards the carry; while the game says the level has ended, a drag on a source
  reports `.explain` once and nothing is carried. Events: `select`, `hover`, `drop`, `blocked`, `cancelCarry`,
  `clearSelection`, `explain`. `TwistControlGesture` is not touched (no failing test, no ADR); its consumers' pinned
  transcript digests stay unchanged. Rejected: a drop mode inside `TwistControlGesture` (a shared change without a
  failing test); a game-local carry machine (the owner's reuse ruling).
- Q: Where do a beam reading and the preview take their truth? → A: both from the rules at the shown stacks. The held
  word is `ColorAlchemySpiresField.beamHolds(level, beam:, stacks:)` (the value the drawing's beam uniforms use),
  "holds" or "differs"; the arrival is the judgement's `arrivals[b]` and the need the beam's target, spoken as
  "hue h + 1". A test checks that the word equals `judgement.matches[b]` on every beam of cas-001, cas-021, cas-041
  and cas-081. The preview stacks are `ColorAlchemySpiresField.apply(move, to: stacks, in: level)` of the drop the
  finger is over (nil: no preview), compiled through `SpireSceneCache` (only the touched plinth part and the tray part
  are rebuilt; beam hues are re-traced per snapshot) and handed to the drawing's existing update. Rejected: a disc
  drawn at the finger (a floating part outside the compiler and its budgets); a ghost overlay (blending order and
  doubled glow).
- Q: How is the armed tray slot highlighted, given the tray is one part? → A: the highlight uniform of the tray part
  carries the armed kind's glass code (k + 1, the R03-G05-05 code in uv.x), and only vertices with that code (the
  slot's discs) get the highlight; the pads keep their stone look. A selected cell highlights its whole part; a
  selected beam its tube and end spheres. Rejected: highlighting the whole tray (it does not say which kind); splitting
  the tray into per-slot parts (it changes the R03-G05-04 scene digests).
- Q: Is any interaction state persisted? → A: no. Selection, the armed kind, a carry and the camera live only for the
  session; a resumed level opens at the authored view with nothing selected or armed. Persistence of play is
  R03-G05-08's.
- Q: Which timings, thresholds, caps and fallbacks apply, down to the smallest device (D3)? → A:
  - **Timings:** exactly the shared ones through `CarryGesture`: `GestureDeclaration.sceneDefaults` (drag start
    10 points, double tap 0.3 s), the camera map's π/600 rad per point, the input settings' touch radius; time reaches
    the flow only through `time(now:)`, so transcripts are clock-free. No Spires-only constant is added apart from the
    tray slot pitch already in R03-G05-04. Rejected: a long-press to pick up (not in the shared declarations).
  - **Picking cap:** one pick per touch-down and at most one per moved event while carrying, over at most 36 cell
    parts, 12 beams and 1 tray part (49 pickables, within the shared picker's 4,096).
  - **Rebuild cap:** a preview change rebuilds at most 1 plinth part and the tray part, coalesced to one rebuild per
    frame, within the R03-G05-04 per-tier budgets.
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, no highlight is drawn; the preview still
    shows the previewed stacks, the selection is shown by the accessibility value and announced, and play continues.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Carry a disc from the tray to a plinth (Priority: P1)

The player touches a disc kind in the tray and drags. While the finger is over a plinth that can take the disc, the
plinth shows the disc on top, the beams through it show their new hues, and the tray shows one disc fewer. On release
over that plinth, exactly one place action is applied.

**Why this priority**: placing is the game's main move; without it nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the finger goes down on tray kind k (with discs left) and moves past the drag
   threshold to over plinth c whose stack is not full, **Then** the preview shows plinth c with a disc of kind k on
   top, every beam re-traced at those stacks with its held state, and the tray at one disc fewer of kind k; no action is
   sent before release.
2. **Given** that carry, **When** the finger lifts over plinth c, **Then** exactly one action `.place(cell: c, kind: k)`
   is sent at the current tick, the play spends one move and the preview ends.
3. **Given** a carry that passed over other cells, **When** the finger lifts, **Then** only what is under the finger
   at release counts: over a cell the place is sent for that cell (a rock or a fixed spire is refused by the rules with
   its cue); over empty space, the tray or a beam no action is sent and no move is spent.

---

### User Story 2 - Lift a disc back into the tray (Priority: P1)

The player touches a plinth that holds discs and drags. While the finger is over the tray, the plinth shows its stack
without the top disc, the beams show their new hues, and the tray shows the disc back. On release over the tray,
exactly one lift action is applied.

**Why this priority**: lifting is the only way to correct a stack; a wrong place could not be undone except by the undo
history.

**Independent test**: a host transcript carries the top disc of a plinth to the tray and gives the expected action and
fingerprint.

**Acceptance Scenarios**:

1. **Given** plinth c with at least one disc, **When** the finger goes down on it and moves past the drag threshold to
   over the tray, **Then** the preview shows plinth c without its top disc, the beams re-traced and the tray with that
   disc back; no action is sent before release.
2. **Given** that carry, **When** the finger lifts over the tray, **Then** exactly one action `.lift(cell: c)` is sent
   and one move is spent; lifting over anything else sends nothing.
3. **Given** an empty plinth, a rock or a fixed spire, **When** it is dragged, **Then** the drag orbits the camera and
   no carry starts; a fixed spire also shows its lock cue (`lockSpire`) once.

---

### User Story 3 - Tap to place, read a beam, pick in depth and look around (Priority: P1)

A tap on a tray kind arms it; a tap on a plinth with a kind armed places that kind there. A tap on a plinth with
nothing armed selects it and reads its stack. A tap on a beam selects it and reads it. Where discs, spires, beams and
the tray overlap in the picture, the touch picks the part nearest the viewer under the finger. A drag from a rock, a
beam or empty space orbits the camera within limits; a pinch zooms within limits; a double tap on empty space or
"Reset view" returns to the authored view.

**Why this priority**: tap-to-place is the precise path for small boards and unsteady hands; beams pass in front of
plinths and a wrong pick places on the wrong cell and costs a move.

**Independent test**: the picker resolves a fixed set of screen points to the expected part, a camera transcript keeps
yaw, pitch and distance within the limits, and beam readings equal the judgement.

**Acceptance Scenarios**:

1. **Given** tray kind k armed, **When** the player taps plinth c, **Then** exactly one `.place(cell: c, kind: k)` is
   sent; kind k stays armed while discs of it are left, so the next tap places another.
2. **Given** plinth c selected with nothing armed, **When** the player taps the tray slot of the kind of c's top disc,
   **Then** exactly one `.lift(cell: c)` is sent; a tap on another tray slot arms that kind instead.
3. **Given** a playing level, **When** the player taps beam b, **Then** beam b is selected and highlighted, and its
   reading ("Beam b, row r west to east, level h: arrives hue a, needs hue t, holds" or "…, differs") is announced from
   the judgement at the shown stacks, with no action sent.
4. **Given** a beam that passes in front of a plinth's discs at a screen point, **When** that point is touched,
   **Then** the beam (the nearer hit along the view ray) is picked, not the plinth.
5. **Given** a moved camera, **When** the player double-taps empty space, **Then** the camera returns to the authored
   yaw, pitch and distance (immediately with Reduce Motion), and the play fingerprint is unchanged by every camera move.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard or VoiceOver moves over the board, arms a tray kind, places it, lifts a top disc,
reads a beam, and can undo, redo, restart, check and reset the view. Every input method costs the same number of moves
for the same result.

**Why this priority**: assistive parity is a store and accessibility requirement and a launch rule of the app.

**Independent test**: the keyboard and accessibility command transcripts produce the same action lists as the touch
transcripts of stories 1 to 3.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player moves to plinth c (arrow keys over the grid, or Tab and Shift-Tab over
   the plinths), presses digit d (1 ≤ d ≤ K, the tray's kind count) and Return, **Then** the same single
   `.place(cell: c, kind: d − 1)` is sent as for a carry; a digit above K does nothing.
2. **Given** plinth c selected, **When** the player presses Delete (Backspace), **Then** the same single
   `.lift(cell: c)` is sent as for a carry to the tray.
3. **Given** VoiceOver, **When** the player focuses the element of plinth c, swipes up or down to choose a kind and
   activates it, **Then** the same single place action is sent; its custom action "Lift top disc" sends the lift.
4. **Given** any input method, **When** the player chooses Undo, Redo, Restart, Check or Reset view (keyboard: ⌘Z,
   ⇧⌘Z, ⌘R, Space, 0; VoiceOver: custom actions), **Then** the matching action is sent (Reset view changes only the
   camera).

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When an action is refused, the player sees why, and nothing changes.

**Why this priority**: a silent refusal reads as a broken game.

**Independent test**: each refusal in a transcript yields its cue and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** no moves left, **When** a carry is dropped on a plinth, **Then** it is refused with `budgetExhausted`, the
   cue is `flashBudget`, the refusal is announced, and the fingerprint is unchanged.
2. **Given** a full plinth, a rock or a fixed spire, **When** a disc is dropped on it or tapped onto it, **Then** it is
   refused with `stackFull` (`shakeSpire`), `rock` (`shakeSpire`) or `fixedSpire` (`lockSpire`) and announced; the
   hover over such a cell shows no preview.
3. **Given** a tray kind with no disc left, **When** it is dragged, **Then** no carry starts, the cue `flashTray` is
   shown once, "Kind k: none left" is announced and the drag orbits; a keyboard or VoiceOver place of that kind is
   refused by the rules with `trayEmpty` (`flashTray`).
4. **Given** a solved or failed level, **When** the player carries or taps to place, **Then** no carry or preview
   starts, and the explanation for the ended level ("Solved — undo or restart to keep playing", or the failure text) is
   announced once per gesture.
5. **Given** nothing to undo, **When** Undo is chosen, **Then** it is refused with `nothingToUndo` and announced.

---

### Edge Cases

- **Second finger during a carry.** The carry is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Release over the source.** A carry from tray kind k dropped back over the tray, or a lift carry dropped back over
  its own plinth, sends nothing.
- **Plinth or top disc.** A plinth is one part (base and discs); any hit on it is the plinth, and a carry from it takes
  its top disc, the only disc the rules can lift.
- **Which tray slot.** The tray is one part; the slot is the one whose centre is nearest in world x to the hit point
  (slot k at x = (k − (K − 1) ÷ 2) · 0.90).
- **Hover over a cell that cannot take the disc.** A full stack, a rock or a fixed spire: no preview; release sends the
  place and the rules refuse it (User Story 5).
- **Hover moves between cells.** The preview follows the cell under the finger; at most one preview rebuild per frame.
- **Armed kind runs out.** After the last disc of the armed kind is placed, the kind is disarmed.
- **A blocked play.** A commit that did not solve leaves the play `blocked`; places, lifts and checks stay allowed.
- **Selection of a part the next level does not have.** The selection and the armed kind clear on the next level.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn; the carry preview still shows the previewed stacks, the
  selection is still shown by the accessibility value and announced, and play continues.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0506-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel; 1–2
  pointers) and the touch-down scene snapshot into Color Alchemy Spires actions, camera changes, selection, an armed
  kind, a carry preview and feedback, with no screen, on the shared carry gesture flow `CarryGesture` in VisualCore.
- **FR-R03G0506-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Plinths, rocks and fixed spires are picked as their part meshes, beams as their tubes and end
  spheres, the tray as one part split into slots by the hit's world x. The nearest hit in depth wins; with no surface
  hit, the shared screen fallback picks a plinth, a tray slot or a beam within the shared minimum touch radius
  (22 points). A drop target during a carry MUST be picked the same way at the finger's current location on the
  touch-down snapshot.
- **FR-R03G0506-003**: A drag from a tray slot with discs left, or from a plinth holding discs, MUST start a carry once
  it passes the shared drag threshold. While carrying, the preview MUST show the result the drop would have at the
  finger's current target: for a tray carry over a cell that can take the disc, the stacks with the disc placed; for a
  plinth carry over the tray, the stacks with the top disc lifted; otherwise no preview. On release exactly one action
  MUST be sent when the finger is over a cell (tray carry: `place` on that cell, unless it is the source) or over the
  tray (plinth carry: `lift` of the source), and nothing otherwise.
- **FR-R03G0506-004**: A tap on a tray slot MUST arm its kind (a tap on the armed slot disarms it; with a plinth
  selected whose top disc is of that kind, it lifts that disc instead; a slot with none left shows `flashTray` and
  announces "Kind k: none left"); a tap on a cell with a kind armed MUST send one `place` of the armed kind; a tap on a
  cell with nothing armed MUST select it and announce its reading. A tap on a beam MUST select it and announce its
  number, line, level and state at the shown stacks: "arrives hue a, needs hue t" followed by "holds" or "differs" from
  the same held state the drawing uses. Readings MUST send no action.
- **FR-R03G0506-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0506-006**: Selection MUST be a single cell, a single beam, or none, and at most one tray kind is armed.
  Tapping empty space clears the selection and the armed kind. The drawing MUST show the selected cell, the selected
  beam and the armed tray slot (its discs only) with a highlight that adds `highlightGain` · role emission and raises
  the luminance cap to 0.40 where its class cap is lower; beam hues, pulses, glow and the flash rules of R03-G05-05 are
  kept, and a frame with no selection, nothing armed and no carry is bit-identical to the R03-G05-05 picture. Selection,
  the armed kind, the carry and the camera are never persisted.
- **FR-R03G0506-007**: A keyboard map MUST provide:
  - arrow keys: move the selected cell to the orthogonal neighbour (any cell kind; no wrap); Tab and Shift-Tab: next or
    previous plinth (row-major); B and Shift-B: next or previous beam (level order);
  - digits 1 … 6: arm tray kind d − 1 (only for d ≤ K);
  - Return: place the armed kind on the selected cell; Delete (Backspace): lift the selected cell's top disc; Escape:
    disarm, then clear the selection;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart;
  - Space: check (commit);
  - 0: reset view.
  The keyboard path MUST produce the same actions as touch for the same intent.
- **FR-R03G0506-008**: Accessibility MUST expose one element per cell, one per tray kind and one per beam, plus the
  shared "Reset view" when the camera has moved:
  - **Plinth label:** "Plinth row r column c". **Value:** its stack bottom to top ("kind 2, kind 5", or "empty"), the
    free slots, and any same-height conflict naming it. **Adjust:** choose the kind to place among the kinds with
    discs left. **Activate:** place it. **Custom actions:** "Lift top disc" (when it holds discs), Undo, Redo, Restart,
    Check.
  - **Rock and fixed labels:** "Rock row r column c", "Fixed spire row r column c" with its stack; static.
  - **Tray kind label:** "Kind k, k + 3 sides, turns hue by t". **Value:** "n left", plus "armed" when armed.
    **Activate:** arm it (disarm when armed; with none left, the `flashTray` cue and "Kind k: none left").
  - **Beam label:** "Beam b, row r west to east" or "…, column c north to south", "level h". **Value:** the words of
    FR-R03G0506-004.
  Element frames MUST come from the shared projection of the part bounds (a tray kind's from its slot); hidden parts
  give hidden elements.
- **FR-R03G0506-009**: Every refused action MUST surface its `SpireCue` and the announcement text of the fixed table,
  and MUST leave the play state unchanged. The interaction MUST never retry a refused action. `staleTick` is a caller
  timing fault: its cue is `none` and nothing is announced.
- **FR-R03G0506-010**: The same intent MUST cost the same moves whatever the input method: one move per place or lift;
  no move for selection, arming, readings, preview, camera or a cancelled carry.
- **FR-R03G0506-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G05-02, on the host and on both simulator runtimes.
- **FR-R03G0506-012**: The carry gesture flow `CarryGesture` MUST live in VisualCore (`Packages/VisualCore`,
  pure), with `///` docs, an API baseline update and host tests; the twist-control flow and its consumers MUST stay
  unchanged (their transcript digests pinned), and the reference regression MUST pass. Real GL stills of the cell
  highlight, the beam highlight, the armed tray slot and a carry preview MUST be captured offscreen on both simulator
  runtimes for three levels and stored as PNG evidence with their SHA-256; these are renderer output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g05.input`. Fixed values, not settings: the camera rate (the shared
map's π/600 rad per point), the highlighted cap 0.40, the tray slot pitch 0.90, and the shared recognizers' drag start
(10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Carry gesture flow** (VisualCore, `CarryGesture<Source, Target>`): the shared touch-phase machine of
  pick-up-and-drop — touch-down `CarryTarget`, hover targets, one drop on release, taps, orbit, pinch and reset —
  game-agnostic (Clarifications, first answer).
- **SpirePick**: what a point picks — a cell, a tray slot, a beam or nothing.
- **SpireInteraction state**: the gesture's phase plus the touch-down snapshot, the selection (cell or beam), the armed
  kind and the carry with its current target.
- **SpireInteractionOutput**: the actions to apply, the camera, selection, armed kind, preview stacks, feedback cues
  and announcements.
- **Spire key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0506-001**: 16 of 16 scripted touch transcripts (4 levels cas-001, cas-021, cas-041, cas-081 × carry to a
  plinth, carry back to the tray, tap-arm then tap-place, cancelled carry) give exactly the expected action lists and
  final fingerprints on the host and on both simulator runtimes.
- **SC-R03G0506-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part (and tray slot) the CPU
  ray test names (nearest in depth); no touch on a rock, a beam or empty space produces an action.
- **SC-R03G0506-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0506-004**: Parity: keyboard and accessibility transcripts for the same intents as SC-001 produce identical
  action lists and move counts (16 of 16 each); each cell, tray kind and beam has one accessibility element with the
  stated label, value and actions, and every beam reading equals the judgement.
- **SC-R03G0506-005**: Every refusal in a transcript of 12 refusal cases (one per `SpireRejectReason`) surfaces its
  cue and the table's announcement (none for `staleTick`) and leaves the fingerprint unchanged (12 of 12).
- **SC-R03G0506-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. The twist-control consumers' pinned
  transcript digests are unchanged.
- **SC-R03G0506-007**: The highlight keeps the selected cell, beam and armed slot within 15° of their role hue in the
  shading twin, raises their encoded luminance by at least 0.05 over the unselected part in the still, matches the GPU
  within 2/255, leaves the five R03-G05-05 lit stills byte-identical with nothing selected, and the R03-G05-05 glow,
  cap and flash rules still pass.
- **SC-R03G0506-008**: Stills of the cell selection, beam selection, armed slot and carry preview for 3 levels
  (cas-001, cas-041, cas-081) are stored per runtime with their SHA-256 and differ between the runtimes by at most
  2/255 per channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is one float uniform in the existing GLSL ES 3.00 lit fragments, with no extension;
  the highlighted parts match their CPU twin within 2/255 on both runtimes (as FR-R03G0505-006).
- **Memory.** The interaction keeps one snapshot reference, one arbiter and one orbit (under 1 MB). A preview change
  rebuilds at most one plinth part and the tray part, and re-traces the beam hues, coalesced to one rebuild per frame,
  within the R03-G05-04 per-tier budgets.
- **Performance.** At most one pick per touch-down and one per moved event of a carry (at most 36 cells, 12 beams and
  the tray: 49 pickables, within the shared picker's 4,096) and O(1) other work per moved event. Latency and feel are
  measured only on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G05-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeSpire` shakes the spire for 0.25 s,
  `lockSpire` shows a short lock mark, both not at all with Reduce Motion; `flashTray` pulses the tray slot;
  `flashBudget` pulses the move counter) and announces the reason. It never changes state locally.
- **UI.**
  - The carry preview is drawn as the board and tray at the previewed stacks.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers; at most 36 cells, 12 beams, 6 tray kinds and the rules' limits (R03-G05-01); one
  action per gesture, tap or key press.

## Counterexamples (real cases the interaction must catch)

1. **Beam in front of a plinth.** A beam at level 1 or 2 runs through the disc slots in front of the plinths of the row
   behind it in the authored view (pitch 0.35). A screen-space nearest-centre pick chooses the plinth and a tap places
   a disc on it. The depth pick must choose the beam and send nothing (SC-002).
2. **Drop on the wrong cell after passing over it.** A carry that passes over plinth A on its way to plinth B must place
   on B, the cell under the finger at release, not the first cell it hovered (SC-001).
3. **Lift by dropping anywhere.** If releasing a plinth carry anywhere off its plinth lifted the disc, a carry abandoned
   over empty space would spend a move. Only a drop over the tray lifts (FR-003, SC-001 "cancelled carry").

## Impossible states

- An action sent from a carry whose release was not over a cell (tray carry) or the tray (plinth carry).
- Two actions from one gesture, tap or key press.
- A beam reading that sends an action or disagrees with the drawn held state or the judgement.
- A camera change that alters the fingerprint.
- A carry from an empty plinth, a rock, a fixed spire or an empty tray kind; an armed kind with no disc left.
- An accessibility element for a part the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker, the gesture
arbiter, R03-G02-06's kit or R03-G03-06's twist-control gesture; if it adds a second action set beside R03-G05-01's;
or if it writes its carry flow inside the game instead of in VisualCore. It only maps inputs onto them.

## Exit gates

- Host tests: the shared carry flow, the controller, keyboard and accessibility transcripts, beam and plinth readings,
  picking fixtures, input refusals, and the twist-control consumers' unchanged transcript digests.
- Simulator tests on iOS 27.2 and 26.5: Color Alchemy Spires' adapter (touch bridging, key commands, accessibility
  elements), the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks), API baseline, docs and script tests; converge until nothing is
  appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's action
  list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the simulator run
  log; later, signed device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files (not yet built)

- Shared (proposal, final cut at plan):
  - `Packages/VisualCore/Sources/VisualCoreScenes/CarryGesture.swift`: the carry gesture flow;
  - `Packages/VisualCore/Tests/VisualCoreScenesTests/CarryGestureTests.swift`.
- `ColorAlchemySpires/Scene/ColorAlchemySpiresInteraction.swift`: the controller on the shared flow, selection, armed
  kind and carry preview.
- `ColorAlchemySpires/Scene/ColorAlchemySpiresInputMap.swift`: the keyboard map, accessibility commands, refusal and
  reading texts and input settings.
- `ColorAlchemySpires/Scene/ColorAlchemySpiresPicking.swift`: pickables from a snapshot, the tray slot split.
- `ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift`: host transcripts.
- `ColorAlchemySpires/Experience/ColorAlchemySpiresInputView.swift`: the thin adapter over the shared bridge.
- `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresInputTests.swift`: simulator adapter tests, highlight parity
  and stills.
- Edits:
  - `SpireShading.swift`, `SpireBeamShading.swift`, `ColorAlchemySpiresShaders.swift` and
    `ColorAlchemySpiresLitDrawing.swift`: the highlight and the carry preview;
  - `Package.swift`: dependencies; `docs/api` baseline.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Rows, columns, beams and kinds are numbered from 1 in texts; actions use the 0-based level indices. Hues are spoken
  as "hue h" with h 1 … 12, and disc kinds by number and side count, so every reading is colour-free.
- Tap-to-place keeps the armed kind until its discs run out or the player disarms it, so building a spire of one kind
  across several cells costs no extra taps.
