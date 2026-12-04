# Feature Specification: R03-G03-06 — Prism Symphony: Touch and spatial interaction

**Feature Branch**: `r03-g03-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G03-06 (migration ledger, game feature of experience R03-G03) · FR-R03G0306-###,
SC-R03G0306-###, T-R03G0306-###

**Input**: the archived R03-G03-06 `/speckit-specify` prompt (round3.md, R03-G03 section) with the canonical
overrides of the invocation. Product intent: "Combine three color waveforms into a target spatial chord." Hero art:
rotating spectral wave tubes and rhythmic animated glow; GLSL hue transforms, procedural glass polygons, spline light
tubes and glow. Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive
alternatives." Math basis: a discrete hue index h in Z_12 with the edge transfer h_next = (h + δ) mod 12 and a
secondary glyph code; solver basis: constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing targets of `Packages/ExperiencesRound03`
  (experience R03-G03, plus Ripple Clockwork's adoption of a lifted piece) and shared sources to
  `Packages/VisualCore` and `Packages/VisualCoreRendering`. It adds no app target, bundle identifier, scheme or store
  listing. The app does not link the experience before its integration gate X-R03-G03, and the experience presenter
  is not part of this feature. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - R03-F08: the bounded orbit camera, the camera gesture map, object controls (`SceneControls`), scene
    accessibility and the HUD scale;
  - R03-F06: the scene picker, with exact mesh hits and the nearest hit in depth;
  - the shared gesture arbiter;
  - R03-G02-06's stepped-control kit: `SteppedDrag`, `ScreenAxis`, `RingTwist`, `SceneKeyModifiers`,
    `SceneKeyInput`, `SceneKeyBinding`, `SceneAnnouncements`, `SphereFraming`, `CameraGestureMap.standard`,
    `PickShape` and the iOS input bridge (`SceneInputView`).
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).** Prism Symphony is the third game with a stepped control under the
  finger (after Harmonic Helix and Ripple Clockwork), and the second whose control is a twist around a projected
  centre. Its gesture flow (pick once at touch-down; a tap selects; a twist from a control builds a pending step count
  and sends one action on release; anything else orbits; a pinch zooms; a double tap on empty space resets the view; a
  second pointer or a cancel discards the pending step; an ended level explains instead) is the same state machine as
  Ripple Clockwork's. That state machine is lifted into VisualCoreScenes as a shared twist-control gesture
  (proposal, final cut at plan), and Ripple Clockwork adopts it with its pinned transcript digest and its tests
  unchanged (the proof that the lift changed no behaviour). Anything else a second game would copy is lifted the same
  way.
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G03-04 (pass 2026-12-04): `PrismSymphonySceneCompiler` (parts voice, prism, ring and links with kind, index
    and mesh; a keyed n-gon per prism occurrence, turned by the setting index about the world x axis; colour roles;
    pinned scene digests), `PrismSceneCache` (each prism part per row, prism and setting index), `PrismSceneLayout`
    and the unlit drawing.
  - R03-G03-05 (pass 2026-12-04): the lit drawing and presentation (`PrismSymphonyLitDrawing`, `PrismLookTable` with
    four tiers, hue-wheel voice colouring, ring states from the judgement, the shared glow, `LitPartDrawing`), with
    lit stills identical on iOS 27.2 and 26.5.
- **Rules reused unchanged (R03-G03-01):** `PrismSymphonyPlay.apply(_:)` with the normalized actions `turn` (exactly
  ±1, wrapping), `set` (an index of the prism's allowed list), `undo`, `redo`, `restart` and `commit`, typed
  rejections (`RejectReason`; `RejectCue`: `shakePrism`, `lockPrism`, `flashBudget`, `none`) and the state
  fingerprint. A turn and a set cost one move each; undo, redo, restart and commit are free.

## Product meaning

Three voices of light run through glass prisms; each prism shifts the hue of every voice that passes through it by its
chosen transfer. Where the three voices meet at a chord ring, their hues must sound the ring's chord. This feature
makes the prisms physical: put a finger on a glass prism and twist it round the voices' direction, and the prism, the
voices behind it and the chord rings preview the new transfer place by place. On release the prism takes the new place
for one move, however many places the twist covered. A tap on a chord ring reads it out: which chord it wants and
whether it sounds now. The same moves are possible without touch: a hardware keyboard and VoiceOver reach every
adjustable prism, every chord ring, undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G03-01. The same action list
gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-04

- Q: How does a twist of k places become an action, given that a turn moves exactly one place? → A: the pending step
  count k (clamped to ±(n − 1), n the prism's allowed count) is applied on release as one `.turn(prism:by: k)` when
  k = ±1 and as one `.set(prism:index: (i + k) mod n)` otherwise (i the current index); both cost one move, so a
  twist, a keyboard pending step and a VoiceOver adjustment cost the same. k = 0 sends nothing. Rejected: k turns of
  ±1 (k moves for one gesture, the move-drain counterexample); always a set (a one-place twist would read as a
  "set" in replays and hints that speak of turns).
- Q: Which axis and centre does the twist use? → A: the prism's world x axis (the extrusion axis of its n-gon, about
  which the setting turns it) and the projected centre of the touched occurrence, through the shared `RingTwist`; the
  sense is +1 when +x points towards the camera. Within the touch radius of the centre, or for an occurrence whose
  projected radius is under the touch radius, screen +x travel is used (the shared fallback). Every occurrence of a
  shared prism (one prism in several voices' paths) turns together; touching any of them twists the prism.
  Rejected: a fixed screen-vertical drag (the polygon would not follow the finger); the voice direction as screen
  axis (a twist would fight an orbit).
- Q: How are the selection and the preview drawn? → A: both use the existing lit drawing. The selected prism's glass
  (every occurrence and bridge of it) adds `highlightGain` · its role emission before its cap, and its luminance cap
  rises from 0.25 to 0.40; a selected chord ring gets the same highlight. The CPU twin gains the same terms and the
  parity grid adds a highlighted prism and ring. The preview is the snapshot compiled at the pending setting through
  `PrismSceneCache` (only the touched prism's part changes), with the voices recoloured and the ring states judged at
  the pending setting, handed to the drawing's `update(snapshot:level:settings:)`. Rejected: an outline pass, a halo
  mesh, a ghost prism (blending order and doubled glow), a colour swap (breaks the glass role).
- Q: Is any interaction state persisted? → A: no. Selection, the pending step count and the camera live only for the
  session; a resumed level opens at the authored view with nothing selected. Persistence of play is R03-G03-08's.
- Q: What are the caps and fallbacks on the smallest device (D3)? → A:
  - **Picking cap:** one pick per touch-down over at most 24 prism parts (36 occurrences), 6 chord rings, 3 voice
    tubes and 1 link part: at most 34 pickables (the R03-G03-01 level limits), within the shared picker's limit.
  - **Rebuild cap:** a pending-step change rebuilds at most the touched prism's part and recolours the voices through
    it (at most 3), coalesced to one rebuild per frame, within the R03-G03-04 per-tier budgets.
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, the highlight is not drawn; the selection
    is still shown by the accessibility value and announced, and play continues.
- Q: What does the shared twist-control gesture flow of FR-R03G0306-012 cover, and what stays in each game? → A: a
  pure value type `TwistControlGesture<Control: Hashable & Sendable>` in `VisualCoreScenes` owns the phases (idle,
  press on a control with its `RingTwist` or nil, twisting with travel and last translation, camera drag, pinch,
  explaining, inert), the shared `GestureArbiter` over `GestureDeclaration.sceneDefaults`, `CameraGestureMap.standard`
  on a `BoundedOrbit`, the ring-or-screen-x travel and `SteppedDrag.steps(travel:stepTravel:limit:)`. The game gives a
  touch-down target (`.control(id, twist, limit)`, `.selectable(id)` for a part a tap selects but a drag orbits past,
  `.blocker`, `.empty`) and whether the level has ended; the flow returns outputs (select, pending k, commit k,
  discard pending, clear selection, camera changed, explain). The game maps a commit to its action (Ripple:
  `.turn(dial:by:)`; Prism: clarification 1) and owns picking, texts and previews. Ripple adopts it with its public
  API, transcript digest and tests unchanged. Rejected: copying Ripple's state machine into Prism (owner reuse ruling
  2026-12-03); a protocol the games conform to (state still duplicated per game); moving picking into the flow
  (pickable kinds differ per game).
- Q: Which gesture timings and thresholds apply? → A: exactly the shared ones: the arbiter's tap, double-tap and drag
  thresholds of `GestureDeclaration.sceneDefaults` (pinch 4, double tap 3, tap 2, drag 1), the camera map's π/600 rad
  per point, the input settings' step travel and touch radius; time reaches the flow only through `time(now:)`, so
  transcripts are clock-free. No Prism-only constant is added. Rejected: a longer drag slop for small prisms (the
  touch-radius fallback already covers them); a long-press to explain (not in the shared declarations).
- Q: What exact words read a ring? → A: the kind is `ChordKind`'s case name ("major", "minor", "diminished",
  "augmented", "suspended", "quartal"); a fixed root adds "on " + `HueStep.name` of the root (for example "on hue 4
  (triangle, two marks)"); any root adds nothing. The state word is "sounding" or "silent" from
  `PrismSymphonyField.judge` at the shown (not pending) setting; while a count is pending the value adds ", at pending
  setting sounding|silent". The texts are fixed English strings in the game's text table, tested verbatim. Rejected:
  note names (the hues are not pitches); colour names (colour-vision parity).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Twist a prism to change its transfer (Priority: P1)

The player touches an adjustable glass prism and twists it round the voices' direction. The prism is selected, and
the prism, the voices through it and the chord rings preview the new transfer while the finger moves. On release,
exactly one action is applied.

**Why this priority**: this is the game's core verb. Without it, nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the finger goes down on an occurrence of adjustable prism p (allowed count n,
   index i) and twists by k·24 points of arc (1 ≤ |k| ≤ n − 1), **Then** the preview shows prism p at index
   (i + k) mod n, the voices through p in their new hues and the rings in their new states, and no action is sent
   before release.
2. **Given** that twist, **When** the finger lifts, **Then** exactly one action is sent at the current tick —
   `.turn(prism: p, by: k)` for k = ±1, `.set(prism: p, index: (i + k) mod n)` otherwise — the play spends one move,
   and the preview ends.
3. **Given** a twist whose net travel rounds to 0 places, **When** the finger lifts, **Then** no action is sent and no
   move is spent.

---

### User Story 2 - Read a chord ring (Priority: P1)

A tap on a chord ring selects it and reads it out: its number, the chord it wants (kind and fixed root, if any) and
whether the three hues meeting there sound it now. Nothing is spent.

**Why this priority**: the rings are the goal of every level; a player must be able to learn what each ring wants
without guessing from colour alone (colour-vision parity).

**Independent test**: a transcript taps each ring of a level; the announcements and accessibility values equal the
fixed texts built from the level and the judgement, and the fingerprint is unchanged.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player taps chord ring j, **Then** ring j is selected and highlighted, and
   "Ring j: wants <kind> [on <root hue name>], sounding" or "…, silent" is announced, with no action sent.
2. **Given** a selected prism with a pending step count, **When** the player taps a ring, **Then** the pending step
   count is discarded without a move and the ring is selected.
3. **Given** a ring selected, **When** a later action changes whether it sounds, **Then** its accessibility value
   follows the new state on the next snapshot.

---

### User Story 3 - Pick the right part in depth, and look around (Priority: P1)

Where prisms, rings, voices and links overlap in the picture, the touch picks the part nearest the viewer under the
finger. A touch on a voice tube, a link, a fixed prism or empty space never changes a prism; a drag there orbits the
camera within limits, a pinch zooms within limits, and a double tap on empty space or "Reset view" returns to the
authored view.

**Why this priority**: chord rings surround the lanes in front of and behind prisms; a wrong pick turns the wrong prism
and costs a move, and the player must see how the voices meet.

**Independent test**: the picker resolves a fixed set of screen points to the expected part, and a camera transcript
keeps yaw, pitch and distance within the limits.

**Acceptance Scenarios**:

1. **Given** a chord ring that passes in front of a prism at a screen point, **When** that point is touched, **Then**
   the ring (the nearer hit along the view ray) is selected, not the prism.
2. **Given** a touch that hits a voice tube, the links or a fixed prism first, **When** it is dragged, **Then** no
   prism changes, and the drag orbits the camera at π/600 rad per point, clamped to the limits.
3. **Given** a moved camera, **When** the player double-taps empty space, **Then** the camera returns to the authored
   yaw, pitch and distance (immediately with Reduce Motion), and the play fingerprint is unchanged by every camera
   move.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard or VoiceOver selects a prism, sets a pending step count and applies it, sets a
prism directly to a transfer, reads a ring, and can undo, redo, restart, check and reset the view. Every input method
costs the same number of moves for the same result.

**Why this priority**: assistive parity is a store and accessibility requirement, and a launch rule of the app.

**Independent test**: the keyboard and accessibility command transcripts produce the same action lists as the touch
transcripts of story 1.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player presses Tab (or Shift-Tab) to reach prism p, then →/← k times and
   Return, **Then** the same single action is sent as for a twist of k places.
2. **Given** prism p selected, **When** the player presses digit d (1 ≤ d ≤ n) and Return, **Then** one
   one action is sent for the pending count that reaches place d, per clarification 1 (`.turn(prism: p, by: ±1)`
   when place d is one place away, otherwise `.set(prism: p, index: d − 1)`), or nothing when d − 1 is the current
   index; a digit above n does nothing.
3. **Given** VoiceOver, **When** the player focuses the element of prism p, swipes up k times and activates it,
   **Then** the same single action is sent; the element's value reads "transfer +δ, place i + 1 of n" plus "pending
   +k, transfer +δ′" while a step count is pending.
4. **Given** any input method, **When** the player chooses Undo, Redo, Restart, Check or Reset view (keyboard: ⌘Z,
   ⇧⌘Z, ⌘R, Space, 0; VoiceOver: custom actions), **Then** the matching action is sent (Reset view changes only the
   camera).

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When an action is refused, the player sees why, and nothing changes.

**Why this priority**: a silent refusal reads as a broken game.

**Independent test**: each refusal in a transcript yields its cue and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** no moves left, **When** a twist is applied, **Then** it is refused with `budgetExhausted`, the cue is
   `flashBudget`, the refusal is announced, and the fingerprint is unchanged.
2. **Given** a fixed prism, **When** the player twists it or a keyboard turn reaches it, **Then** no preview starts;
   a tap on it announces "Prism p is fixed: transfer +δ", and an action naming it (keyboard direct set) is refused with
   `fixedPrism` and the cue `lockPrism`.
3. **Given** a solved or failed level, **When** the player twists a prism, **Then** no preview starts, and the
   explanation for the ended level ("Solved — undo or restart to keep playing", or the failure text) is announced
   once per gesture.
4. **Given** nothing to undo, **When** Undo is chosen, **Then** it is refused with `nothingToUndo` and announced.

---

### Edge Cases

- **Second finger during a twist.** The twist is cancelled (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Very large twist.** The pending step count is clamped to ±(n − 1); a full turn back to the same place is never
  sent.
- **Prism seen end-on.** When the occurrence's projected radius is under the touch radius (22 points) or the finger
  went down within it of the centre, screen +x travel is used instead of the twist.
- **Prism seen from behind.** After an orbit that turns +x away from the camera, the twist sign flips with the
  prism's sense, so the key vertex always moves with the finger.
- **Shared prism.** A prism in several voices' paths has one occurrence per voice; touching any occurrence twists the
  one prism, and every occurrence previews together.
- **A blocked play.** A commit that did not solve leaves the play `blocked`; twists, sets and checks stay allowed.
- **Selection of a part the next level does not have.** The selection clears on the next snapshot.
- **View resize or rotation during a twist.** The twist continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn; the selection is still shown by the accessibility value
  and announced.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0306-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel;
  1–2 pointers) and the touch-down scene snapshot into Prism Symphony actions, camera changes, selection, a pending
  step count and feedback, with no screen.
- **FR-R03G0306-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Prism occurrences are picked as their glass meshes (the bridges count as their prism); chord
  rings as their ring tubes; voice tubes and the links block what lies behind them. The nearest hit in depth wins;
  with no surface hit, the shared screen fallback picks a prism occurrence or a ring within the shared minimum touch
  radius (22 points).
- **FR-R03G0306-003**: A drag from an adjustable prism MUST map the twist (arc travel around the touched occurrence's
  projected centre, signed by the prism's x-axis sense as seen from the camera) to a pending step count of
  round(travel ÷ 24 points), half away from zero, clamped to ±(n − 1). On release it MUST send exactly one action when
  the count k is not 0 — `.turn(prism:by: k)` for k = ±1, `.set(prism:index: (i + k) mod n)` otherwise — and nothing
  otherwise. The end-on fallback is screen +x travel.
- **FR-R03G0306-004**: A tap on a chord ring MUST select it and announce its number, its chord kind and fixed root (if
  any) and whether it sounds at the current setting (from `PrismSymphonyField.judge` only), in the fixed words of
  clarification 8; it MUST send no action.
- **FR-R03G0306-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0306-006**: Selection MUST be a single adjustable prism, a single ring, or none. Tapping an adjustable prism
  or a ring selects it; tapping empty space clears the selection and the pending step count; choosing another part
  discards the pending count without a move. The drawing MUST show the selected prism (every occurrence and bridge)
  or ring with a highlight that adds `highlightGain` · role emission and raises its luminance cap from 0.25 to 0.40
  (clarification 3); hues, ring states and the glow rules of R03-G03-05 are kept. Selection, the pending count and
  the camera are never persisted.
- **FR-R03G0306-007**: A keyboard map MUST provide:
  - Tab and Shift-Tab: next or previous adjustable prism (level order); R and Shift-R: next or previous ring;
  - → and ←: pending ±1; digits 1 … 9: a pending count that reaches place d (only for d ≤ n);
  - Return: apply the pending count; Escape: clear it;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart;
  - Space: check (commit);
  - 0: reset view.
  The keyboard path MUST produce the same actions as touch for the same intent.
- **FR-R03G0306-008**: Accessibility MUST expose one adjustable element per adjustable prism, one static element per
  fixed prism and per chord ring, plus the shared "Reset view" when the camera has moved:
  - **Prism label:** "Prism p", plus "fixed" for a fixed prism. **Value:** "transfer +δ, place i + 1 of n", plus
    "pending ±k, transfer +δ′" while a count is pending.
  - **Ring label:** "Ring j, <kind> [on <root hue name>]". **Value:** "sounding" or "silent".
  - **Increment and decrement:** adjust the pending count (adjustable prisms). **Activate:** applies it.
  - **Custom actions:** Undo, Redo, Restart, Check.
  Element frames MUST come from the shared projection of the part bounds; hidden parts give hidden elements.
- **FR-R03G0306-009**: Every refused action MUST surface its `RejectCue` and the announcement text of the fixed
  table, and MUST leave the play state unchanged. The interaction MUST never retry a refused action. `staleTick` is a
  caller timing fault: its cue is `none` and nothing is announced.
- **FR-R03G0306-010**: The same intent MUST cost the same moves whatever the input method: one move per applied
  pending count however many places it covers; no move for selection, ring reading, preview, camera or a cancelled
  gesture.
- **FR-R03G0306-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G03-02, on the host and on both simulator runtimes.
- **FR-R03G0306-012**: The twist-control gesture flow shared with Ripple Clockwork (`TwistControlGesture`,
  clarification 6) MUST live in VisualCore (`Packages/VisualCore`, pure), with `///` docs, an API baseline update and
  tests; Ripple Clockwork MUST adopt it with its public API, pinned transcript digest and tests unchanged; the
  reference regression MUST pass. Real GL stills of the prism
  highlight, the ring highlight and a pending-step preview MUST be captured offscreen on both simulator runtimes for
  three levels and stored as PNG evidence with their SHA-256; these are renderer output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc per place | 8 … 64 | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g03.input`. Fixed values, not settings: the camera rate (the shared
map's π/600 rad per point), the pending clamp ±(n − 1), the highlighted cap 0.40, and the shared recognizers' drag
start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Shared twist-control gesture** (VisualCore, proposal): the arbiter, the touch-down pick decision (control,
  blocker, empty), the twist travel and pending step count, release, cancel, the explaining phase and camera
  gestures, generic in the game's control identifier.
- **PrismInteraction state**: the shared gesture's phase plus the touch-down snapshot, the selection (prism or ring)
  and the pending step count.
- **PrismInteractionOutput**: the actions to apply, the camera, selection, the pending count, feedback cues and
  announcements.
- **Prism key commands** and the accessibility path (`select(prism:)`, `select(ring:)` and the per-part
  `SceneControls`): the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0306-001**: 12 of 12 scripted touch transcripts (4 levels ps-001, ps-021, ps-041, ps-081 × twist forward
  one place, twist back two or more places, cancelled twist) give exactly the expected action lists (a turn for one
  place, a set for more) and final fingerprints on the host and on both simulator runtimes.
- **SC-R03G0306-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part the CPU ray test names
  (nearest in depth); no touch on a voice, the links, a fixed prism or empty space produces an action.
- **SC-R03G0306-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0306-004**: Parity: keyboard (arrows and digits) and accessibility transcripts for the same intents as
  SC-001 produce identical action lists and move counts (12 of 12 each); each prism and ring has one accessibility
  element with the stated label, value and actions, and every ring reading equals the judgement.
- **SC-R03G0306-005**: Every refusal in a transcript of 9 refusal cases (one per `RejectReason`) surfaces its cue and
  the table's announcement (none for `staleTick`) and leaves the fingerprint unchanged (9 of 9).
- **SC-R03G0306-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. Ripple Clockwork's pinned
  transcript digest is unchanged after it adopts the shared gesture.
- **SC-R03G0306-007**: The highlight keeps the selected glass and ring within 15° of their role hue in the shading
  twin, raises their encoded luminance by at least 0.05 over the unselected part in the still, matches the GPU within
  2/255, and the R03-G03-05 glow, cap and flash rules still pass.
- **SC-R03G0306-008**: Stills of the prism selection, ring selection and pending-preview frames for 3 levels (ps-001,
  ps-041, ps-081) are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per
  channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is one float uniform in the existing GLSL ES 3.00 lit fragments, with no extension;
  the highlighted parts match their CPU twin within 2/255 on both runtimes (as FR-R03G0305-006).
- **Memory.** The interaction keeps one snapshot reference, one arbiter and one orbit (under 1 MB). Preview rebuilds
  stay within the R03-G03-04 per-tier budgets: a pending-step change rebuilds at most one prism part and recolours at
  most three voices.
- **Performance.** At most one pick per touch-down (≤ 34 pickables) and O(1) work per moved event. Latency and feel
  are measured only on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G03-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakePrism` shakes the prism preview for
  0.25 s, `lockPrism` shows a short lock mark, both not at all with Reduce Motion; `flashBudget` pulses the move
  counter) and announces the reason. It never changes state locally.
- **UI.**
  - The pending count is drawn as the prism, its voices and the rings at the pending setting.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers; at most 24 prisms (36 occurrences), 6 rings and the rules' limits (R03-G03-01); a
  pending count of at most ±(n − 1); one action per gesture or key press.

## Counterexamples (real cases the interaction must catch)

1. **Ring in front of a prism.** A chord ring of radius 1.4 surrounds the three lanes at its column, so in the authored
   view of ps-041 its tube passes in front of prisms near that column. A screen-space nearest-centre pick chooses the
   prism behind the ring. The depth pick must choose the ring (SC-002).
2. **Move drain by keyboard.** If each arrow press were a turn, a three-place change would cost 3 moves by keyboard but
   1 by twist. The pending-count model makes both cost 1 (one set) (SC-004, FR-010).
3. **Prism seen from behind.** After an orbit that turns +x away from the camera, a screen-anticlockwise twist mapped
   straight to +places turns the key vertex against the finger. The sign must follow the prism's sense as seen from
   the camera (FR-003).

## Impossible states

- An action sent while no adjustable prism is selected; an action naming a fixed prism from a twist.
- Two actions from one gesture or one key press.
- A ring reading that sends an action or disagrees with the judgement.
- A camera change that alters the fingerprint.
- A pending count outside ±(n − 1).
- An accessibility element for a part the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker, the gesture
arbiter or R03-G02-06's stepped-control kit; if it adds a second action set beside R03-G03-01's; or if it copies
Ripple Clockwork's gesture flow into Prism Symphony instead of lifting it into VisualCore. It only maps inputs onto
them.

## Exit gates

- Host tests: the shared twist-control gesture, the controller, keyboard and accessibility transcripts, ring
  readings, picking fixtures, input refusals, and Ripple Clockwork's unchanged transcript digest.
- Simulator tests on iOS 27.2 and 26.5: Prism's adapter (touch bridging, key commands, accessibility elements),
  Ripple's input tests, the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks), API baseline, docs and script tests; converge until nothing is
  appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's
  action list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the
  simulator run log; later, signed device samples after ImplementationLock-100. A ticked Markdown box is never
  evidence.

## Proposed files (not yet built)

- Shared (proposal, final cut at plan):
  - `Packages/VisualCore/Sources/VisualCoreScenes/TwistControlGesture.swift`: the shared gesture flow;
  - `Packages/VisualCore/Tests/VisualCoreScenesTests/TwistControlGestureTests.swift`.
- `PrismSymphony/Scene/PrismSymphonyInteraction.swift`: the controller on the shared gesture, selection and pending
  count.
- `PrismSymphony/Scene/PrismSymphonyInputMap.swift`: the keyboard map, accessibility commands, refusal and ring
  texts and input settings.
- `PrismSymphony/Scene/PrismSymphonyPicking.swift`: pickables from a snapshot, twist centre and sense per occurrence.
- `PrismSymphony/SceneTests/PrismSymphonyInteractionTests.swift`: host transcripts.
- `PrismSymphony/Experience/PrismSymphonyInputView.swift`: the thin adapter over the shared bridge.
- `PrismSymphony/ExperienceTests/PrismSymphonyInputTests.swift`: simulator adapter tests, highlight parity and stills.
- Edits:
  - `PrismShading.swift`, `PrismSymphonyShaders.swift` and `PrismSymphonyLitDrawing.swift`: the highlight and the
    pending preview;
  - Ripple Clockwork's interaction: adopt the shared gesture;
  - `Package.swift`: dependencies; `docs/api` baseline.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Prisms and rings are numbered from 1 in level order in texts; actions use the 0-based level indices.
- A setting index i turns a prism's n-gon by 2π i ÷ n about +x (R03-G03-04), so a positive count turns the key vertex
  anticlockwise as seen from the +x side; the twist sign is positive for an anticlockwise finger seen from that side.
- Hues and roots are spoken by the shared `HueStep.name` ("hue 4 (triangle, two marks)", R03-G03-01), so every
  reading is colour-free; chord kinds by their R03-G03-01 names.
