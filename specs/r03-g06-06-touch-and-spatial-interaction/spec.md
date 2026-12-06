# Feature Specification: R03-G06-06 — Gradient Locksmith: Touch and spatial interaction

**Feature Branch**: `r03-g06-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G06-06 (migration ledger, game feature of experience R03-G06) · FR-R03G0606-###,
SC-R03G0606-###, T-R03G0606-###

**Input**: the archived R03-G06-06 `/speckit-specify` prompt (round3.md, R03-G06 section) with the canonical
overrides of the invocation. Product intent: "Rotate color wheels around a 3D lock until matching hues align." Hero
art: iridescent concentric tori and saturated light rings; GLSL hue transforms, procedural glass polygons, spline light
tubes and glow. Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive
alternatives." Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, a secondary glyph
code; solver basis: constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Gradient Locksmith targets of
  `Packages/ExperiencesRound03` (experience R03-G06), and shared sources to `Packages/VisualCore` where a piece is
  lifted. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G06, and the experience presenter is not part of this feature. The experience is
  premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - R03-F08: the bounded orbit camera, the camera gesture map, object controls (`SceneControls`), scene
    accessibility and the HUD scale;
  - R03-F06: the scene picker, with exact mesh hits and the nearest hit in depth;
  - the shared gesture arbiter and `GestureDeclaration.sceneDefaults`;
  - R03-G02-06's stepped-control kit (`SteppedDrag`, `RingTwist`, `SceneKeyModifiers`, `SceneKeyInput`,
    `SceneKeyBinding`, `SceneAnnouncements`, `SphereFraming`, `CameraGestureMap.standard`, `PickShape`, the iOS input
    bridge `SceneInputView`);
  - R03-G03-06's twist-control gesture flow `TwistControlGesture` — Gradient Locksmith's move is the twist of a wheel
    about the lock's axis, exactly the stepped twist that flow was lifted for;
  - R03-G04-06's `SteppedCommit`, R03-G05-06's `SceneInputRanges` and the shared `SelectionHighlight`.
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).** Gradient Locksmith is the fourth twist-control consumer and the second
  lit game after Color Alchemy Spires. Whatever its interaction would otherwise copy from those games is lifted into
  VisualCore first and adopted by the earlier games with their pinned transcript digests unchanged. Already seen, three
  times, is the same wrapper around `RingTwist` (check the viewport, form the view-projection of an `OrbitCamera` for
  the viewport's aspect, pass the camera's eye and the touch radius): proposal a camera form of the ring twist in
  VisualCoreScenes, adopted by Ripple Clockwork, Prism Symphony and Harmonic Archipelago (final cut at plan, with any
  further copy the plan's copy check finds).
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G06-04 (pass 2026-12-05): `GradientLocksmithSceneCompiler` (y up, the lock on y = 0 centred on the origin;
    wheel w spans radii a_w = 0.50 + 0.60 w … a_w + 0.50; seam s at 1.05 + 0.60 s; spoke p at θ = 2π p ÷ S clockwise
    from north; parts wheel w (its sector blocks plus a handle for a free wheel or teeth for a geared one), belt w per
    geared wheel, one pins part with one peg per pin, one hub; spoke hues from `GradientLocksmithLock.shown`, pin
    records from `judge`), the per-level `LockSceneCache`, the authored camera (`SphereFraming.authoredCamera`: yaw
    0.6, pitch 0.35, 2.2 radii, field of view π/3) and pinned scene digests.
  - R03-G06-05 (pass 2026-12-06): the lit drawing (`GradientLocksmithLitDrawing`, `LockLookTable` with four tiers,
    iridescent glass wheels with the shared `GlassShading`, the pins and their glow from `LockPinUniforms`, the radial
    backdrop), `LockPartCodes` (wheel codes per spoke at scale 16, pin codes per pin at scale 64), the CPU twin
    `LockShading` with GLSL parity, and five lit stills (gl-001, gl-021, gl-041, gl-061, gl-081) byte-equal on iOS 27.2
    and 26.5.
- **Rules reused unchanged (R03-G06-01):** `GradientLocksmithPlay.apply(_:)` with the normalized actions
  `turn(wheel:direction:control:tick:)` (direction ±1, control `wheel.<n>`), `undo`, `redo`, `restart` and `commit`;
  typed refusals (`LockRejectReason`: levelEnded, staleTick, unknownControl, fixedWheel, gearedWheel, badDirection,
  budgetExhausted, nothingToUndo, nothingToRedo; `LockCue`: `shakeWheel`, `lockWheel`, `showDriver(wheel:)`,
  `flashBudget`, `none`); the judgement (`LockJudgement`: every pin's inner and outer hue and whether it holds, the
  conflicts and one reason) and the state fingerprint. A turn costs one move and drags every wheel geared on the
  turned wheel (`GradientLocksmithLock.turned`); undo, redo, restart and commit are free.

## Product meaning

A lock of up to six concentric wheels lies flat under a glass hub. Each wheel is painted with S coloured sectors;
pins stand on the seams between neighbouring wheels, and each pin demands that the outer hue be its inner hue turned
by its own step on the twelve-step ring. The core never turns; free wheels have a handle; geared wheels have teeth and
follow the wheel that drives them, with it or against it. This feature makes the wheels physical: put a finger on a
free wheel and sweep it round the lock, and the wheel — with every wheel geared on it — shows itself one sector on,
its pins lighting or dimming at the new hues. Let go and the turn is applied for one move. A tap on a pin reads it
out: which hues meet there and which step it needs. The same moves are possible without touch: a hardware keyboard and
VoiceOver reach every wheel, every pin, undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G06-01. The same action list
gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-05

- Q: How far does one gesture turn a wheel, given the rules only turn by ±1 per action? → A: one sector. A wheel is a
  `TwistTarget.control(wheel, twist:, limit: 1)`: the shared step clamp ±1 means a sweep of any length becomes a
  pending count of −1, 0 or +1, and release sends at most one `.turn(wheel:direction:control:tick:)` (one move).
  `SteppedCommit.resolve(current:count:places:)` with places S gives `.step(±1)` for every such count, so the mapping
  goes through the shared piece and never meets `.set` (the rules have no set action). Rejected: one turn action per
  step of a long sweep (one gesture spending several moves; counterexample 3); a game-local set action (outside the
  R03-G06-01 action set).
- Q: What does a drag on a fixed or a geared wheel do? → A: both are `.control(wheel, twist: nil, limit: 0)`: a tap
  selects the wheel and reads it; a drag reports `.blocked` once and orbits. The interaction surfaces the cue the rules
  would give without sending an action: a fixed wheel (the core included) `lockWheel` and "Wheel w is fixed"; a geared
  wheel `showDriver(wheel: d)` and "Wheel w follows wheel d — turn wheel d". Rejected: sending the turn so the rules
  refuse it (a refusal per drag, and a refused action in the action list of a touch transcript).
- Q: Which way is +1? → A: a +1 turn moves sector j from spoke (j + r) to spoke (j + r + 1), clockwise seen from above
  (R03-G06-04 spoke angles run clockwise from north). The ring twist is taken about world −y, so a finger moving
  clockwise round the lock as seen from above gives a positive count; the ring's radius is the wheel's mid radius
  a_w + 0.25 and its centre the lock centre at the wheel's top (y = the kind's height). A finger down within the touch
  radius of the projected lock centre, a lock seen edge-on or a ring smaller than the touch radius on screen reads
  screen +x travel instead (the shared rule).
- Q: Where do a pin reading and the preview take their truth? → A: both from the rules at the shown offsets. The pin
  reading uses `GradientLocksmithLock.judge(level, offsets:).pins[p]` (inner, outer, holds) and the pin's δ; hues are
  spoken by `HueStep.name` ("hue 4 (triangle, two marks)"), so every reading is colour-free. A test checks that the
  spoken held word equals `judge(...).pins[p].holds` and the drawn pin uniforms (`LockPinUniforms.held[p]`) for every
  pin of gl-001, gl-021, gl-041, gl-061 and gl-081. The preview offsets are `GradientLocksmithLock.turned(level,
  offsets:, wheel:, by: ±1)` (the turned wheel and every wheel geared on it), compiled through `LockSceneCache` (only
  the changed wheel parts are rebuilt; spoke hues and pin records are per snapshot) and handed to the drawing's existing
  update. Rejected: rotating the wheel mesh by a model matrix (the compiler draws identity-model world meshes, and the
  pins would not follow); a ghost overlay (blending order and doubled glow).
- Q: How is a selected pin highlighted, given the pins are one part? → A: the highlight uniform of the pins part
  carries the selected pin's code (p + 1, the R03-G06-05 pin code), and only vertices with that code get the
  highlight. A selected wheel highlights its whole part (blocks plus handle or teeth); a selected geared wheel also
  highlights its belt. Rejected: highlighting every pin (it does not say which); splitting the pins into per-pin parts
  (it changes the R03-G06-04 scene digests).
- Q: Is any interaction state persisted? → A: no. Selection, a pending turn and the camera live only for the session;
  a resumed level opens at the authored view with nothing selected. Persistence of play is R03-G06-08's.
- Q: Which timings, thresholds, caps and fallbacks apply, down to the smallest device (D3)? → A:
  - **Timings:** exactly the shared ones through `TwistControlGesture`: `GestureDeclaration.sceneDefaults` (drag start
    10 points, double tap 0.3 s), the camera map's π/600 rad per point, the input settings' step travel and touch
    radius; time reaches the flow only through `time(now:)`, so transcripts are clock-free. No Locksmith-only constant
    is added. Rejected: a long-press to select (not in the shared declarations).
  - **Picking cap:** one pick per touch-down over at most 6 wheel parts, 4 belt parts, 1 pins part and 1 hub (12
    pickables, within the shared picker's 4,096).
  - **Rebuild cap:** a preview change rebuilds at most the wheel parts the turn moves (at most 5: a free wheel and the
    wheels geared on it), coalesced to one rebuild per frame, within the R03-G06-04 per-tier budgets.
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, no highlight is drawn; the preview still
    shows the previewed offsets, the selection is shown by the accessibility value and announced, and play continues.

- Q: Which text and cue does each refusal give (the fixed table of FR-R03G0606-009)? → A (clarify 2026-12-05,
  recommended; the cues are the rules' own `ActionRejected.cue`): `levelEnded` — the shared `SceneAnnouncements.solved`
  for a solved play, `SceneAnnouncements.outOfMoves` for a failed one (as Harmonic Archipelago's `levelEndedText`);
  `staleTick` — nothing; `unknownControl`, `badDirection` — `SceneAnnouncements.notPossible`; `fixedWheel` — "Wheel
  w + 1 is fixed"; `gearedWheel` — "Wheel w + 1 follows wheel d + 1 — turn wheel d + 1"; `budgetExhausted` —
  `SceneAnnouncements.noMovesLeft`; `nothingToUndo` / `nothingToRedo` — the shared texts. Rejected: game-local copies
  of the shared texts (the reuse ruling); one generic text for every refusal (it hides the geared-wheel lesson).
- Q: What is announced after an accepted action? → A (clarify 2026-12-05, recommended): after a turn, the turned
  wheel's reading (FR-R03G0606-004); after undo, redo or restart, the selected wheel's or pin's reading, or nothing with
  no selection; after a commit, `SceneAnnouncements.solved` when solved, else for `blocked(.pinUnmet(seam: s, spoke:
  q))` "Not open yet — the pin at seam s + 1, spoke q + 1 differs" and for `blocked(.conflict(seam: s, spoke: q))` "Not
  open yet — seam s + 1, spoke q + 1 shows one hue on both sides" (`LockReason` verified in
  `GradientLocksmithLock.swift`). Rejected: announcing every pin after each turn (long VoiceOver queues on 60 pins);
  silence after a commit (a blind player cannot tell blocked from solved).
- Q: Does the interaction change geometry, normals, the scene digest or the look? → A (clarify 2026-12-05,
  recommended): no. Meshes, normals, part codes and scene digests of R03-G06-04/05 are unchanged; the preview is a
  normal `LockSceneCache.snapshot(offsets:tier:)` of the `turned` offsets; the highlight is one float uniform per part
  draw keyed by part (and, for the pins part, by the pin code), added to `LockShading` and the lit fragments. The five
  R03-G06-05 lit stills stay byte-identical with nothing selected (SC-R03G0606-007). Rejected: a separate outline pass
  (a second draw per part, outside the R03-G06-04 budgets); per-vertex highlight attributes (mesh rebuild on every
  selection).
- Q: Do the cited shared and game APIs exist as named? → A (clarify 2026-12-05, verified in source):
  `GradientLocksmithLock.turned(_:offsets:wheel:by:)`, `judge(_:offsets:)`, `LockPinUniforms.held`,
  `LockSceneCache.snapshot(offsets:tier:)`, `TwistTarget.control(_:twist:limit:)`, `SteppedDrag.steps(travel:
  stepTravel:limit:)` (round half away from zero, so a pending ±1 needs half a step of travel), `SteppedCommit.resolve(
  current:count:places:)`, `RingTwist.init?(centre:axis:radius:viewport:viewProjection:eye:minimumExtent:)` (its
  `travel` is 0 within `minimumExtent` of the centre), `SelectionHighlight<Key>` with `cap` 0.40, `SceneInputRanges`
  and `OrbitCamera` (VisualCoreMath). No contradiction with the spec was found. The three per-game ring-twist wrappers
  (`HarmonicArchipelagoPicking.twist(island:…)`, `PrismSymphonyPicking.twist(prism:…)`,
  `RippleClockworkPicking.twist(gear:…)`) each repeat the viewport check, `camera.viewProjection(aspect:)` and
  `camera.eye`: the lift of FR-R03G0606-012 is confirmed.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sweep a free wheel round the lock (Priority: P1)

The player touches a free wheel and sweeps the finger round the lock. Once the sweep passes half a step, the wheel and
every wheel geared on it show themselves one sector on, and the pins along their seams show whether they would hold.
On release, exactly one turn action is applied.

**Why this priority**: turning is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the finger goes down on free wheel w and moves clockwise round the lock (seen
   from above) past the drag threshold and half a step of travel, **Then** the pending count is +1, the preview shows
   the offsets `turned(level, offsets, wheel: w, by: +1)` (w and its geared wheels moved) and the pins at those
   offsets; no action is sent before release.
2. **Given** that sweep, **When** the finger lifts, **Then** exactly one action `.turn(wheel: w, direction: +1,
   control: "wheel.w", tick:)` is sent at the current tick, the play spends one move and the preview ends.
3. **Given** a sweep that went on round past several sectors, **When** the finger lifts, **Then** still exactly one
   turn of ±1 is sent (one move); a sweep brought back to 0 sends nothing and spends nothing.
4. **Given** a sweep that crossed other wheels on its way, **When** the finger lifts, **Then** the turn is for the wheel
   under the touch-down, not the wheel under the release.

---

### User Story 2 - Fixed and geared wheels answer instead of turning (Priority: P1)

The player tries to turn the core or another fixed wheel, or a geared wheel. Nothing turns; the wheel shows why and
the camera orbits instead.

**Why this priority**: geared wheels are the puzzle's twist; a player who drags a geared wheel must learn which wheel
drives it, or the level reads as broken.

**Independent test**: host transcripts of drags on a fixed and a geared wheel give no action, the cue, the
announcement and an unchanged fingerprint.

**Acceptance Scenarios**:

1. **Given** fixed wheel w (the core included), **When** it is dragged, **Then** no action is sent, the cue `lockWheel`
   and "Wheel w + 1 is fixed" are given once, and the drag orbits the camera.
2. **Given** geared wheel w driven by wheel d, **When** it is dragged, **Then** no action is sent, the cue
   `showDriver(wheel: d)` and "Wheel w + 1 follows wheel d + 1 — turn wheel d + 1" are given once, and the drag orbits.
3. **Given** either, **When** it is tapped, **Then** it is selected and its reading announced (FR-R03G0606-004); no
   action is sent.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap on a wheel selects it and reads it; a tap on a pin selects it and reads which hues meet there and what it needs;
a tap on a belt selects its geared wheel. Where pins, wheels, belts and the hub overlap in the picture, the touch picks
the part nearest the viewer under the finger. A drag from the hub, a pin or empty space orbits the camera within
limits; a pinch zooms within limits; a double tap on empty space or "Reset view" returns to the authored view.

**Why this priority**: the pins carry the whole puzzle; reading them precisely, and seeing the lock from every side,
is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a pin standing in front of an outer wheel in the authored view, **When** the touch lands on the pin,
   **Then** the pin is selected and read; no action is sent and the wheel behind is not selected.
2. **Given** a drag from empty space, **When** it moves, **Then** yaw and pitch change at π/600 rad per point within the
   orbit limits; a pinch changes the distance within its limits; a double tap on empty space restores the authored
   view exactly; the play fingerprint never changes.
3. **Given** a selected wheel or pin, **When** empty space is tapped, **Then** the selection clears.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every wheel and pin, turns free wheels, and
uses undo, redo, restart, check and reset view, with the same actions and move costs as touch.

**Why this priority**: the app's accessibility promise; every experience must be fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the
same action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected free wheel, **When** → (or ←) is pressed, **Then** one `.turn(direction: +1)` (or −1) is sent,
   one move is spent, and the reading of the wheel is announced.
2. **Given** VoiceOver on a free wheel's element, **When** the user swipes up (or down), **Then** the same turn as the
   keyboard is sent; on a fixed or geared wheel the adjustment gives the cue and text of User Story 2 and sends nothing.
3. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching custom action is chosen), **Then**
   undo, redo, restart or commit is sent once at the current tick.

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When the rules refuse an action — no moves left, nothing to undo, the level ended — the player sees the cue and hears
why, and the play state does not change.

**Why this priority**: refusals are rare but must never look like a broken control.

**Independent test**: one transcript per refusal reason surfaces its cue and text and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a play with its budget spent, **When** a turn is sent, **Then** the rules refuse it with
   `budgetExhausted`; the interaction shows `flashBudget` and announces "No moves left — undo or restart".
2. **Given** an empty undo list, **When** undo is sent, **Then** "Nothing to undo" is announced and nothing changes.
3. **Given** a refusal, **When** it is reported, **Then** the interaction never retries the action.
4. **Given** a solved or failed level, **When** a free wheel is swept, **Then** nothing is pending and the level-ended
   text is announced once per gesture.

---

### Edge Cases

- **Second finger during a sweep.** The pending turn is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Sweep back to the start.** A pending count that returns to 0 before release sends nothing.
- **Which pin.** The pins are one part; the pin is the one whose peg centre is nearest in world distance to the hit
  point (ties: the lower pin index).
- **Handle or teeth.** A wheel is one part (blocks plus handle or teeth); any hit on it is the wheel.
- **Belt.** A tap on belt w selects geared wheel w; a drag on a belt orbits.
- **Hub.** A tap on the hub does nothing; a drag on it orbits (the hub covers the lock centre, where no twist reads).
- **A blocked play.** A commit that did not open the lock leaves the play `blocked`; turns and checks stay allowed.
- **Selection of a part the next level does not have.** The selection clears on the next level.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn; the preview still shows the previewed offsets, the
  selection is still shown by the accessibility value and announced, and play continues.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0606-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel; 1–2
  pointers) and the touch-down scene snapshot into Gradient Locksmith actions, camera changes, selection, a pending
  turn, a preview and feedback, with no screen, on the shared twist-control flow `TwistControlGesture` in VisualCore.
- **FR-R03G0606-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Wheels are picked as their part meshes (blocks with handle or teeth), belts as their bars, the
  pins part split into pins by the hit's nearest peg centre, the hub as its sphere. The nearest hit in depth wins; with
  no surface hit, the shared screen fallback picks a wheel or a pin within the shared minimum touch radius
  (22 points).
- **FR-R03G0606-003**: A drag from a free wheel MUST twist it through the shared ring twist about world −y (radius
  a_w + 0.25, the clamp ±1); while twisting, the preview MUST show `GradientLocksmithLock.turned(level, offsets,
  wheel: w, by: k)` for a pending k = ±1 and the shown offsets for k = 0. On release with k ≠ 0, exactly one
  `.turn(wheel: w, direction: k, control: "wheel.<w>", tick:)` MUST be sent through `SteppedCommit`; nothing otherwise.
- **FR-R03G0606-004**: A tap on a wheel MUST select it and announce its reading: "Wheel w + 1", its kind ("fixed",
  "free", or "geared on wheel d + 1, with it" / "against it"), its offset "sector r of S" and the hues it shows at
  its pins' spokes; a tap on a pin MUST select it and announce "Pin p + 1, between wheel s + 1 and wheel s + 2, spoke
  q + 1: inner <hue>, needs <hue>, shows <hue>, holds" (or "differs") from the judgement at the shown offsets; a tap on
  a belt MUST select its geared wheel. Readings MUST send no action.
- **FR-R03G0606-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0606-006**: Selection MUST be a single wheel, a single pin, or none. Tapping empty space clears it and any
  pending turn. The drawing MUST show the selected wheel (with its belt when geared) and the selected pin (its peg only)
  with the shared `SelectionHighlight` (adds `highlightGain` · role emission and raises the luminance cap to 0.40
  where its class cap is lower); glass, pin glow and backdrop rules of R03-G06-05 are kept, and a frame with no
  selection and nothing pending is bit-identical to the R03-G06-05 picture. Selection, the pending turn and the camera
  are never persisted.
- **FR-R03G0606-007**: A keyboard map MUST provide:
  - ↑ and ↓: select the next wheel outward or inward (any kind; no wrap); Tab and Shift-Tab: next or previous free
    wheel (wrapping); P and Shift-P: next or previous pin (level order, wrapping);
  - → and ←: turn the selected wheel +1 or −1 (a fixed or geared wheel gives the cue and text of FR-R03G0606-009
    and sends nothing);
  - Escape: clear the selection;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart;
  - Space: check (commit);
  - 0: reset view.
  With nothing selected, ↑ selects wheel 1 (the core) and ↓ the outermost wheel, Tab and Shift-Tab the first or
  last free wheel, P and Shift-P pin 1 or the last pin; → and ← with no wheel selected send nothing and announce
  "Select a wheel first". The keyboard path MUST produce the same actions as touch for the same intent.
- **FR-R03G0606-008**: Accessibility MUST expose one element per wheel and one per pin, plus the shared "Reset view"
  when the camera has moved:
  - **Wheel label:** "Wheel w + 1". **Value:** the reading of FR-R03G0606-004 without the label. **Adjust**
    (free wheels): increment turns +1, decrement −1. **Custom actions:** Undo, Redo, Restart, Check.
  - **Fixed and geared wheels:** the same label and value; an adjustment gives the cue and text of User Story 2.
  - **Pin label:** "Pin p + 1". **Value:** the pin reading; static.
  Element frames MUST come from the shared projection of the part bounds (a pin's from its peg); hidden parts give
  hidden elements.
- **FR-R03G0606-009**: Every refused action MUST surface its `LockCue` and the announcement text of the fixed table,
  and MUST leave the play state unchanged. The interaction MUST never retry a refused action. `staleTick` is a caller
  timing fault: its cue is `none` and nothing is announced. A blocked drag or adjustment on a fixed or geared wheel
  surfaces the same cue and text as the rules' `fixedWheel` or `gearedWheel` refusal without sending an action.
- **FR-R03G0606-010**: The same intent MUST cost the same moves whatever the input method: one move per turn; no move
  for selection, readings, preview, camera, a blocked drag or a cancelled sweep.
- **FR-R03G0606-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G06-02, on the host and on both simulator runtimes.
- **FR-R03G0606-012**: Every piece Gradient Locksmith's interaction would copy from an earlier game (the lifts L1–L9
  of the plan's copy check: the ring twist from a camera with its near-centre rule, the wrapped place, selection
  cycling, the level-ended text, the settings check, the touch pick, the aspect reframe, the highlight cap, coverage,
  uniforms and GLSL, and the input-view body) MUST live in VisualCore (`Packages/VisualCore` pure;
  `Packages/VisualCoreRendering` for GPU and UIKit), with `///` docs, an API baseline update and host tests,
  adopted by the earlier games with their pinned transcript digests unchanged, and the reference regression MUST
  pass. Real GL stills of the wheel highlight, the pin highlight and a pending-turn preview MUST be captured offscreen
  on both simulator runtimes for three levels and stored as PNG evidence with their SHA-256; these are renderer
  output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (or screen x) per step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g06.input`. Fixed values, not settings: the camera rate (the shared
map's π/600 rad per point), the step clamp ±1, the highlighted cap 0.40, and the shared recognizers' drag start
(10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Twist-control flow** (VisualCore, `TwistControlGesture<Control>`, reused unchanged): the shared touch-phase
  machine of a stepped twist.
- **Ring twist from a camera** (VisualCore, proposal): the shared `RingTwist` formed from a world ring, an
  `OrbitCamera`, the viewport and the touch radius.
- **LockPick**: what a point picks — a wheel, a belt (its geared wheel), a pin, the hub or nothing.
- **Lock interaction state**: the gesture's phase plus the touch-down snapshot, the selection (wheel or pin) and the
  pending turn (wheel and count).
- **Lock interaction output**: the actions to apply, the camera, selection, preview offsets, feedback cues and
  announcements.
- **Lock key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0606-001**: 16 of 16 scripted touch transcripts (4 levels gl-001, gl-021, gl-041, gl-081 × sweep +1, sweep
  −1, long sweep (still one turn), sweep returned to 0) give exactly the expected action lists and final fingerprints on
  the host and on both simulator runtimes.
- **SC-R03G0606-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part (and pin) the CPU ray test
  names (nearest in depth); no touch on a pin, a belt, the hub or empty space produces an action.
- **SC-R03G0606-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0606-004**: Parity: keyboard and accessibility transcripts for the same intents as SC-001 produce identical
  action lists and move counts (16 of 16 each); each wheel and pin has one accessibility element with the stated
  label, value and actions, and every pin reading's held word equals the judgement and the drawn pin uniforms.
- **SC-R03G0606-005**: Every refusal in a transcript of 11 cases (one per `LockRejectReason` plus the blocked drags on a
  fixed and on a geared wheel) surfaces its cue and the table's announcement (none for `staleTick`) and leaves the
  fingerprint unchanged (11 of 11).
- **SC-R03G0606-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. The earlier twist-control consumers'
  pinned transcript digests are unchanged after they adopt the lifted pieces.
- **SC-R03G0606-007**: The highlight keeps the selected wheel and pin within 15° of their role hue in the shading
  twin, raises their encoded luminance by at least 0.05 over the unselected part in the still, matches the GPU within
  2/255, leaves the five R03-G06-05 lit stills byte-identical with nothing selected, and the R03-G06-05 glass, glow and
  cap rules still pass.
- **SC-R03G0606-008**: Stills of the wheel selection, pin selection and pending-turn preview for 3 levels (gl-001,
  gl-041, gl-081) are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per
  channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is one float uniform in the existing GLSL ES 3.00 lit fragments, with no extension;
  the highlighted parts match their CPU twin within 2/255 on both runtimes (as R03-G06-05).
- **Memory.** The interaction keeps one snapshot reference, one twist flow and one orbit (under 1 MB). A preview change
  rebuilds at most the wheel parts the turn moves, coalesced to one rebuild per frame, within the R03-G06-04 per-tier
  budgets.
- **Performance.** At most one pick per touch-down (at most 12 pickables, within the shared picker's 4,096) and O(1)
  other work per moved event. Latency and feel are measured only on devices after ImplementationLock-100; no simulator
  timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G06-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeWheel` shakes the wheel for 0.25 s,
  `lockWheel` shows a short lock mark, both not at all with Reduce Motion; `showDriver` highlights the driving wheel
  and its belt for 0.6 s, also with Reduce Motion (it does not move); `flashBudget` pulses the move counter) and
  announces the reason. It never changes state locally. The texts are the fixed table of the Clarifications (shared
  `SceneAnnouncements` wherever one fits).
- **UI.**
  - The pending-turn preview is drawn as the lock at the previewed offsets, pins included.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers; at most 6 wheels, 60 pins and the rules' limits (R03-G06-01); one action per
  gesture, key press or adjustment.

## Counterexamples (real cases the interaction must catch)

1. **Pin in front of a wheel.** At the authored pitch (0.35) the pegs on the seams stand in front of the outer wheel's
   blocks behind them. A screen-space nearest-centre pick chooses the wheel, and a drag that began on the pin turns
   it. The depth pick must choose the pin: a tap reads it, a drag orbits (SC-002).
2. **Turn the wheel under the release.** A sweep that begins on wheel 2 and drifts outward over wheel 3 must turn
   wheel 2, the wheel under the touch-down, not the wheel under the finger at release (SC-001).
3. **One move per step of a long sweep.** If each sector passed by a long sweep sent its own turn, one gesture would
   spend several moves and could empty the budget unseen. The clamp ±1 makes one gesture at most one turn (SC-001
   "long sweep").

## Impossible states

- An action sent from a sweep whose pending count was 0 at release.
- Two actions from one gesture, key press or adjustment.
- A turn action for a fixed or geared wheel sent by the interaction.
- A pin reading that sends an action or disagrees with the drawn held state or the judgement.
- A camera change that alters the fingerprint.
- A preview of offsets the rules could not reach (every preview is `turned` of the shown offsets).
- An accessibility element for a part the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker, the gesture
arbiter, R03-G02-06's kit, R03-G03-06's twist-control flow or R03-G04-06's stepped commit; if it adds a second action
set beside R03-G06-01's; or if it writes inside the game a piece an earlier game already holds (it lifts that piece
instead). It only maps inputs onto them.

## Exit gates

- Host tests: the lifted shared pieces, the controller, keyboard and accessibility transcripts, wheel and pin readings,
  picking fixtures, input refusals, and the earlier twist-control consumers' unchanged transcript digests.
- Simulator tests on iOS 27.2 and 26.5: Gradient Locksmith's adapter (touch bridging, key commands, accessibility
  elements), the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks), API baseline, docs and script tests; converge until nothing is
  appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's action
  list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the simulator run
  log; later, signed device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files (not yet built)

- Shared (proposal, final cut at plan):
  - the lifts L1–L9 and their tests in `Packages/VisualCore` (VisualCoreScenes) and `Packages/VisualCoreRendering`
    (VisualCoreRendering, `vc/highlight.glsl`, VisualCoreUI), file by file in plan.md §Project Structure;
- `GradientLocksmith/Scene/GradientLocksmithInteraction.swift`: the controller on the shared flow, selection and
  pending turn.
- `GradientLocksmith/Scene/GradientLocksmithInputMap.swift`: the keyboard map, accessibility commands, refusal and
  reading texts and input settings.
- `GradientLocksmith/Scene/GradientLocksmithPicking.swift`: pickables from a snapshot, the pin split, the twist ring per
  wheel.
- `GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift`: host transcripts.
- `GradientLocksmith/Experience/GradientLocksmithInputView.swift`: the thin adapter over the shared bridge.
- `GradientLocksmith/ExperienceTests/GradientLocksmithInputTests.swift`: simulator adapter tests, highlight parity and
  stills.
- Edits:
  - `LockShading.swift`, `GradientLocksmithShaders.swift` and `GradientLocksmithLitDrawing.swift`: the highlight and
    the preview offsets;
  - Prism Symphony, Ripple Clockwork, Harmonic Archipelago, Harmonic Helix and Color Alchemy Spires: adopt the
    lifts that replace their copies (plan §Project Structure);
  - `Package.swift`: dependencies; `docs/api` baseline.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Wheels, pins, seams and spokes are numbered from 1 in texts; actions use the 0-based level indices. Hues are spoken by
  `HueStep.name` (number and glyph), so every reading is colour-free.
- The replay digest of R03-G06-02 is the Core's existing digest of an action list; the interaction adds none of its
  own.
- The rules' own `describe` texts (0-based, for the Core's tests) are not spoken; the interaction's fixed table is.
