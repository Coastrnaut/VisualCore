# Feature Specification: R03-G02-06 — Ripple Clockwork: Touch and spatial interaction

**Feature Branch**: `r03-g02-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-06 (migration ledger, game feature of experience R03-G02) · FR-R03G0206-###,
SC-R03G0206-###, T-R03G0206-###

**Input**: the archived R03-G02-06 `/speckit-specify` prompt (round3.md, R03-G02 section) with the canonical
overrides of the invocation. Product intent: "Synchronize circular waves so particles hit target nodes at exact
times." Hero art: nested spectral ripples cross floating gear rings. Feature contract: "Implement tap, drag, depth
picking, undo, camera orbit and keyboard/assistive alternatives." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path
sampling with quantized ratios ωᵢ and phases φᵢ; solver basis: bounded integer-frequency enumeration and adaptive
swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing targets of `Packages/ExperiencesRound03`
  (experience R03-G02 only) and shared sources to `Packages/VisualCore` and `Packages/VisualCoreRendering`. It adds
  no app target, bundle identifier, scheme or store listing. The app does not link the experience before its
  integration gate X-R03-G02, and the experience presenter is not part of this feature. The experience is premium;
  entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - R03-F08: bounded orbit camera, camera gesture map, object controls (`SceneControls`), scene accessibility, HUD
    scale;
  - R03-F06: the scene picker, with exact tube, capsule, sphere and torus-mesh hits and the nearest hit in depth;
  - the shared gesture arbiter.
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner ruling 2026-12-03).** Ripple Clockwork is the second game with a stepped-dial interaction
  (after Harmonic Helix, R03-G01-06). Every helper both games need is lifted into VisualCore instead of being copied
  (the cut of clarification 2):
  - the stepped drag (travel → pending steps, round half away from zero, clamp ±(steps − 1));
  - the projected drag direction of a world axis at a point, with its short-axis fallback, and the signed twist
    around a projected centre;
  - the key modifiers and the key-binding lookup;
  - the refusal announcement table shape (reason → cue → text, `staleTick` silent);
  - the UIKit bridge that turns touches into pointer events, a key-binding table into `UIKeyCommand`s and
    `SceneControls` into accessibility elements.
  Harmonic Helix adopts the lifted pieces in this feature; its pinned transcript digest and its tests stay unchanged
  (the proof that the lift changed no behaviour).
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G02-04 (pass 2026-12-03): `RippleClockworkSceneCompiler` (parts path, gear, node, volume, particle with kind,
    index and mesh; colour roles; a pinned scene digest), `ClockSceneCache`, `ClockSceneFraming` and the unlit
    drawing.
  - R03-G02-05 (pass 2026-12-03): the lit drawing and presentation (`RippleClockworkLitDrawing`, `ClockLookTable`
    with four tiers, glow, the ripple sheet, the shared frame-time governor and base lighting), with lit stills per
    runtime.
- **Rules reused unchanged (R03-G02-01):** `RippleClockworkPlay.apply(_:)` with the normalized actions `turn`, `set`,
  `shift`, `undo`, `redo`, `restart` and `commit`, typed rejections (`RejectReason`, `RejectCue`: `shakeDial`,
  `lockGear`, `flashBudget`, `none`) and the state fingerprint. A turn, a set and a shift cost one move each; undo,
  redo and restart are free; a commit checks the timing.

## Clarifications

### Session 2026-12-03

- Q: How does a finger movement on a gear ring become dial steps? → A: by tangential arc travel around the ring's
  projected centre c (the gear centre projected with the touch-down camera). Each moved event adds Δp · t̂ to the
  travel, where t̂ is the screen tangent at the finger, anticlockwise on screen, multiplied by the ring's sense: +1
  when the ring axis n = normalize(0, −V, A) (the plane normal of the compiled ring (A cos θ, A sin θ, V sin θ)) points
  towards the camera, −1 otherwise. The pending turn is round(travel ÷ stepTravel), half away from zero, clamped to
  ±(steps − 1). When the finger is within the touch radius (22 points) of c, or the ring's projected extent is under
  22 points (edge-on), screen +x travel is used instead. Rejected: an angle locked to the phase (one revolution per
  dial turn; a 1,024-step dial would move a step per 0.35°); the drag direction of a fixed world axis (as Harmonic
  Helix; a ring has no long axis); always screen-horizontal (the ring would not follow the finger).
- Q: Which helpers move into VisualCore, and where does the game's interaction live? → A: the game's controller,
  picking and input map live in the pure `RippleClockworkScene` target (host-testable), the iOS target only bridges
  UIKit. Lifted into `VisualCoreScenes` (pure): the stepped drag (travel → steps, rounding, clamp), the screen
  projection helpers (projected direction of a world vector with its short-axis fallback; screen tangent and sense of
  a projected ring), the key modifiers and the key-binding lookup, and the refusal-announcement table (reason → cue →
  text, silent reasons). Lifted into `VisualCoreUI` (iOS): the input view that turns touches into `PointerEvent`s, a
  binding table into `UIKeyCommand`s and `SceneControls` into accessibility elements. Harmonic Helix adopts all of
  them with its pinned transcript digest unchanged. Rejected: copying Helix's files (owner ruling 2026-12-03); a
  generic "dial game" controller in VisualCore (the pick targets, previews and actions differ per game, and a
  generic state machine would need game callbacks for each).
- Q: How are the gear highlight and the pending preview drawn? → A: both use the existing lit drawing.
  - **Highlight:** a per-part uniform `highlight` (0 for unselected parts, `highlightGain` 0.5 for the selected ring)
    adds highlight · role emission to the ring class before its cap, and the selected ring's cap rises from 0.25 to
    0.40 (`ClockLook.highlightLuminanceCap`). The CPU twin gains the same terms and the parity grid adds a
    highlighted ring.
  - **Preview:** the snapshot compiled at the pending setting through `ClockSceneCache` (which rebuilds only the path
    part; rings and the particle move by transforms), handed to the drawing's `update(snapshot:)`.
  Rejected: an outline post-pass (a second effect chain); a halo mesh (new geometry and picking exceptions); a ghost
  ring (blending order and doubled glow); a colour swap (breaks the role hue).
- Q: Is any interaction state persisted? → A: no. Selection, pending turn and camera live only for the session; a
  resumed level opens at the authored view with nothing selected. Persistence of play is R03-G02-08's, and the level
  catalog is unchanged. Rejected: saving the camera per level (a schema change for a view reset with one tap).
- Q: What are the resource caps and fallback paths on the smallest device (D3)? → A:
  - **Picking cap:** one pick per touch-down over at most 8 rings (exact closed tubes from the ring samples), 12 nodes
    (spheres), 16 volumes (capsules), the path (a tube over at most 512 samples) and the particle (a sphere): at most
    38 pickables (the R03-G02-01 level limits), within the shared picker's limit; the curriculum uses at most 4, 2
    and 4.
  - **Rebuild cap:** a pending-step change rebuilds at most the path part, coalesced to one rebuild per frame, within
    the R03-G02-04 per-tier triangle and memory budgets.
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, the highlight is not drawn; the selection
    is still shown by the accessibility value and announced, and play continues.
  Device timing is measured only in the device campaign.

## Product meaning

Each gear ring carries a phase dial, a ratio selector, both or neither. The player turns dials and shifts ratios until
the particle, riding the summed waves, passes through every target node at its tick. This feature makes the gears
physical: put a finger on a glowing gear ring and twist it, and the ring and the particle's path preview the new phase
step by step. A ratio shifts with one press of the selected gear's Faster or Slower control. The same moves are
possible without touch: a hardware keyboard and VoiceOver reach every dial, every selector, undo, redo, restart, check
and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G02-01. The same action list
gives the same play state whatever the input method.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Twist a gear to turn its phase dial (Priority: P1)

The player touches a gear ring that carries a dial and twists it around its centre. The gear is selected, and the ring
and the particle's path preview the new phase while the finger moves. On release, exactly one turn is applied.

**Why this priority**: this is the game's core verb. Without it, nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the finger goes down on the ring of gear g with dial d(g) and moves along the
   ring's twist direction by k·24 points of arc (k ≥ 1), **Then** the preview shows dial d(g) at its current step + k
   (mod steps), and no action is sent before release.
2. **Given** that twist, **When** the finger lifts, **Then** exactly one `.turn(dial: d(g), by: k)` is sent at the
   current tick, the play spends one move, and the preview ends.
3. **Given** a twist whose net travel rounds to 0 steps, **When** the finger lifts, **Then** no action is sent and no
   move is spent.

---

### User Story 2 - Shift a gear's ratio (Priority: P1)

A selected gear that carries a ratio selector shows Faster and Slower controls. One press shifts the ratio by one
place, previewing nothing and costing one move, exactly as the rules define a shift.

**Why this priority**: from level rc-041 on, ratios are part of the solution; without a shift those levels cannot be
solved by touch.

**Independent test**: a transcript selects a gear and presses Faster and Slower; the action list holds the expected
`.shift` actions, and a press at either end of the allowed list is refused with `ratioOutOfRange`.

**Acceptance Scenarios**:

1. **Given** a selected gear with selector r at ratio index i, **When** Faster is pressed, **Then** one
   `.shift(selector: r, by: +1)` is sent and the play spends one move.
2. **Given** the selector at its last allowed ratio, **When** Faster is pressed, **Then** the shift is refused with
   `ratioOutOfRange`, the cue is `lockGear`, the refusal is announced, and the fingerprint is unchanged.
3. **Given** a selected gear without a selector, **When** the controls are shown, **Then** there is no Faster or
   Slower control for it, and the keyboard's ↑/↓ do nothing.

---

### User Story 3 - Pick the right gear in depth, and look around (Priority: P1)

Where rings, nodes, volumes and the path overlap in the picture, the touch picks the part nearest the viewer under the
finger. A touch on a node, a volume, the path, the particle, the ripple sheet or empty space never turns a dial; a drag
there orbits the camera within limits, a pinch zooms within limits, and a double tap on empty space or "Reset view"
returns to the authored view.

**Why this priority**: gears float at different depths; a wrong pick turns the wrong dial and costs a move, and the
player must see where the path meets a node.

**Independent test**: the picker resolves a fixed set of screen points to the expected part with a recorded reason,
and a camera transcript keeps yaw, pitch and distance within the limits.

**Acceptance Scenarios**:

1. **Given** two gear rings that overlap at a screen point, **When** that point is touched, **Then** the ring with the
   nearer hit along the view ray is selected.
2. **Given** a touch that hits a node, a volume or the path first, **When** it is dragged, **Then** no dial turns, and
   the drag orbits the camera at π/600 rad per point, clamped to the limits.
3. **Given** a moved camera, **When** the player double-taps empty space, **Then** the camera returns to the authored
   yaw, pitch and distance (immediately with Reduce Motion), and the play fingerprint is unchanged by every camera
   move.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard or VoiceOver selects a gear, sets a pending turn and applies it, shifts a ratio,
and can undo, redo, restart, check and reset the view. Every input method costs the same number of moves for the same
result.

**Why this priority**: assistive parity is a store and accessibility requirement, and a launch rule of the app.

**Independent test**: the keyboard and accessibility command transcripts produce the same action lists as the touch
transcripts of stories 1 and 2.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player presses Tab (or Shift-Tab) to reach gear g, then →/← k times and
   Return, **Then** one `.turn(dial: d(g), by: ±k)` is sent, exactly as for a twist of k steps.
2. **Given** VoiceOver, **When** the player focuses the element of gear g, swipes up k times and activates it,
   **Then** one `.turn(dial: d(g), by: k)` is sent; the element's value reads "phase step s of n, ratio q, pending
   +k" (the parts that apply).
3. **Given** any input method, **When** the player chooses Faster, Slower, Undo, Redo, Restart, Check or Reset view
   (keyboard: ↑, ↓, ⌘Z, ⇧⌘Z, ⌘R, Space, 0; VoiceOver: custom actions), **Then** the matching action is sent (Reset
   view changes only the camera).

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When an action is refused, the player sees why, and nothing changes.

**Why this priority**: a silent refusal reads as a broken game.

**Independent test**: each refusal in a transcript yields its cue and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** no moves left, **When** a turn or a shift is applied, **Then** it is refused with `budgetExhausted`, the
   cue is `flashBudget`, and the fingerprint is unchanged.
2. **Given** a solved or failed level, **When** the player twists a gear, **Then** no preview starts, and the
   explanation for the ended level ("Solved — undo or restart to keep playing", or the failure text) is announced
   once per gesture.
3. **Given** nothing to undo, **When** Undo is chosen, **Then** it is refused with `nothingToUndo` and announced.

---

### Edge Cases

- **Second finger during a twist.** The twist is cancelled (no action), and the pinch takes over the camera.
- **Touch cancelled by the system** (incoming call, control centre). The preview ends and no action is sent.
- **Very large twist.** The pending turn is clamped to ±(steps − 1); wrapping beyond a full turn is never sent.
- **Gear seen edge-on.** When the ring's projected radius is under the touch radius (22 points), the twist cannot be
  read around the centre; screen +x travel is used instead.
- **Gear seen from behind.** The twist sign follows the ring's sense as seen from the camera, so the rider (the next
  ring or the particle, which sits on the ring at the dial's phase) always moves with the finger.
- **Selection of a gear that the next level does not have.** The selection clears on the next snapshot.
- **View resize or rotation during a twist.** The twist continues in the new coordinates; no action is lost or
  doubled.
- **Moving gears.** Rings turn and the particle travels with the tick. Picking and the twist centre use the snapshot
  shown at touch-down for the whole gesture; animation never moves the pick target under the finger.
- **Lit drawing fell back to unlit.** No highlight is drawn; the selection is still shown by the accessibility value
  and announced.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`), and the interaction never retries it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0206-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel;
  1–2 pointers) and the touch-down scene snapshot into Ripple Clockwork actions, camera changes, selection, a pending
  turn and feedback, with no screen.
- **FR-R03G0206-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Gear rings are picked as their ring meshes; nodes, volumes, the path and the particle block
  what lies behind them; the ripple sheet is not pickable (it lies under the scene). The nearest hit in depth wins;
  with no surface hit, the shared screen fallback picks a gear ring within the shared minimum touch radius
  (22 points).
- **FR-R03G0206-003**: A drag from a gear ring with a dial MUST map the twist (arc travel around the ring's projected
  centre, signed by the gear's rotation sense as seen from the camera) to a pending turn of
  round(travel ÷ 24 points) steps, half away from zero, clamped to ±(steps − 1). It MUST send exactly one `.turn` on
  release when the pending turn is non-zero, and nothing otherwise. The edge-on fallback is screen +x travel.
- **FR-R03G0206-004**: A selected gear with a ratio selector MUST offer Faster (+1) and Slower (−1). Each press MUST
  send exactly one `.shift(selector:by:)` and nothing is previewed. A gear without a selector offers neither.
- **FR-R03G0206-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0206-006**: Selection MUST be a single gear or none. Tapping a gear ring with a dial or a selector selects
  it; tapping empty space clears the selection and the pending turn. The drawing MUST show the selected gear ring with
  a highlight that adds `highlightGain` · role emission and raises its luminance cap from 0.25 to 0.40 (clarification
  3); it keeps its role hue and the glow rules of R03-G02-05. Selection, pending turn and camera are never persisted.
- **FR-R03G0206-007**: A keyboard map MUST provide:
  - Tab and Shift-Tab: next or previous controllable gear;
  - → and ←: pending ±1;
  - Return: apply the pending turn;
  - Escape: clear the pending turn;
  - ↑ and ↓: Faster and Slower (selector gears only);
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart;
  - Space: check (commit);
  - 0: reset view.
  The keyboard path MUST produce the same actions as touch for the same intent.
- **FR-R03G0206-008**: Accessibility MUST expose one adjustable element per controllable gear, plus the shared "Reset
  view" when the camera has moved:
  - **Label:** "Gear n" and its controls: "phase dial", "ratio selector" or "phase dial and ratio selector"
    (every ring shares the one gear colour role of R03-G02-04).
  - **Value:** "phase step s of n" (dial gears), "ratio q" (selector gears), plus "pending ±k" while a turn is
    pending.
  - **Increment and decrement:** adjust the pending turn (dial gears) or shift the ratio (selector-only gears).
  - **Activate:** applies the pending turn.
  - **Custom actions:** Faster and Slower (selector gears), Undo, Redo, Restart, Check.
  Element frames MUST come from the shared projection of the ring bounds; hidden parts give hidden elements.
- **FR-R03G0206-009**: Every refused action MUST surface its `RejectCue` and the announcement text of the fixed
  table, and MUST leave the play state unchanged. The interaction MUST never retry a refused action. `staleTick` is a
  caller timing fault: its cue is `none` and nothing is announced.
- **FR-R03G0206-010**: The same intent MUST cost the same moves whatever the input method: one move per applied turn
  however many steps it covers, one per shift; no move for selection, preview, camera or a cancelled gesture.
- **FR-R03G0206-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G02-02, on the host and on both simulator runtimes.
- **FR-R03G0206-012**: The helpers that Harmonic Helix and Ripple Clockwork both need (stepped drag, projected drag
  direction and twist, key modifiers and bindings, refusal table shape, the UIKit input bridge) MUST live in VisualCore
  (pure parts in `Packages/VisualCore`, UIKit in `Packages/VisualCoreRendering`), with `///` docs, an API baseline
  update and tests. Harmonic Helix MUST adopt them with its pinned transcript digest unchanged. Real GL stills of the
  gear highlight and of a pending-turn preview MUST be captured offscreen on both simulator runtimes for three levels
  and stored as PNG evidence with their SHA-256; these are renderer output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc per step | 8 … 64 | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected ring, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g02.input`. Fixed values, not settings: the camera rate (the shared
map's π/600 rad per point), the pending-turn clamp ±(steps − 1), the shift amount ±1, and the shared recognizers'
drag start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase (began, moved, ended, cancelled), pointer id, location in
  points, timestamp. The tick is supplied by the caller.
- **ClockInteraction state**: idle, gear press, twist, camera drag, pinch, or explaining. It holds the touch-down
  snapshot, the selected gear and the pending turn.
- **ClockInteractionOutput**: the actions to apply, the camera, selection, the pending turn, feedback cues and
  announcements.
- **Clock key commands** and the accessibility path (`select(gear:)` plus the per-gear `SceneControls`): the closed
  sets of non-touch inputs.
- **Shared stepped-control kit** (VisualCore, proposal): stepped drag, projected direction and twist, key modifiers
  and bindings, refusal table, iOS input bridge.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0206-001**: 12 of 12 scripted touch transcripts (4 levels rc-001, rc-021, rc-042, rc-081 × twist forward,
  twist back, cancelled twist) give exactly the expected action lists and final fingerprints on the host and on both
  simulator runtimes.
- **SC-R03G0206-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part the CPU ray test names
  (nearest in depth); no touch on a node, a volume, the path, the particle, the sheet or empty space produces a turn
  or a shift.
- **SC-R03G0206-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0206-004**: Parity: keyboard and accessibility transcripts for the same intents as SC-001 plus 4 shift
  intents on rc-042 and rc-081 produce identical action lists and move counts (16 of 16); each controllable gear has
  one accessibility element with the stated label, value and actions.
- **SC-R03G0206-005**: Every refusal in a transcript of 9 refusal cases (one per `RejectReason`) surfaces its cue and
  the table's announcement (none for `staleTick`) and leaves the fingerprint unchanged (9 of 9).
- **SC-R03G0206-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. Harmonic Helix's pinned transcript
  digest is unchanged after it adopts the shared kit.
- **SC-R03G0206-007**: The highlight keeps the selected ring's mean hue within 15° of its role hue in the shading twin,
  moves the ring's mean hue in the presented still closer to its role hue than the unselected ring's, raises its
  encoded luminance by at least 0.05 over the unselected ring in the still, and the R03-G02-05 glow and cap rules
  still pass.
- **SC-R03G0206-008**: Stills of the selection and pending-preview frames for 3 levels (rc-001, rc-042, rc-081) are
  stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is one float uniform in the existing GLSL ES 3.00 lit fragment, with no extension;
  the highlighted ring matches its CPU twin within 2/255 on both runtimes (as FR-R03G0205-003).
- **Memory.** The interaction keeps one snapshot reference, one arbiter and one orbit (under 1 MB). Preview rebuilds
  stay within the R03-G02-04 per-tier budgets: a pending-step change rebuilds at most the path part (through
  `ClockSceneCache`, which builds the path only on a changed setting); ring and particle moves are transforms.
- **Performance.** At most one pick per touch-down (≤ 38 pickables, clarification 5) and O(1) work per moved event.
  Latency and feel are measured only on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G02-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeDial` shakes the ring's preview for
  0.25 s, `lockGear` holds the ring with a short tick mark, both not at all with Reduce Motion; `flashBudget` pulses
  the move counter) and announces the reason. It never changes state locally.
- **UI.**
  - The pending turn is drawn as the ring and the particle's path at the pending step.
  - The move counter shows "moves left n".
  - Faster and Slower (selector gears), Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled
    with Dynamic Type.
- **Limits.** At most 2 pointers; at most 8 gears and the rules' dial and selector limits (R03-G02-01); a pending turn
  of at most ±(steps − 1); one action per gesture or press.

## Counterexamples (real cases the interaction must catch)

1. **Rings in depth.** In rc-081, two gear rings overlap in the authored view. A screen-space nearest-centre pick
   chooses the far ring. The depth pick must choose the near one (SC-002).
2. **Move drain by keyboard.** If each arrow press were a turn, a 5-step change would cost 5 moves by keyboard but 1
   by twist. The pending-turn model makes both cost 1 (SC-004, FR-010).
3. **Gear seen from behind.** After an orbit past 90°, a screen-anticlockwise twist mapped straight to +steps moves
   the rider on the ring against the finger. The sign must follow the ring's sense as seen from the camera (FR-003).

## Impossible states

- A turn sent while no dial gear is selected; a shift sent for a gear without a selector.
- Two actions from one gesture.
- A camera change that alters the fingerprint.
- A pending turn outside ±(steps − 1).
- An accessibility element for a gear the level does not have, or a Faster/Slower control on a gear without a
  selector.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker or the gesture
arbiter; if it adds a second action set beside R03-G02-01's; or if it copies a helper of Harmonic Helix's interaction
into Ripple Clockwork instead of lifting it into VisualCore. It only maps inputs onto them.

## Exit gates

- Host tests: the shared kit, the controller, keyboard and accessibility transcripts, picking fixtures, input
  refusals, and Harmonic Helix's unchanged transcript digest.
- Simulator tests on iOS 27.2 and 26.5: the shared iOS bridge, Ripple's adapter (touch bridging, key commands,
  accessibility elements), Harmonic Helix's input tests, and the highlight and preview stills.
- ci-local, the reference regression (two chunks), API baseline, docs and script tests; converge until nothing is
  appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's
  action list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the
  simulator run log and result bundle summary; later, signed device samples after ImplementationLock-100. A ticked
  Markdown box is never evidence.

## Proposed files (not yet built)

- Shared (proposal, final cut at plan):
  - `Packages/VisualCore/Sources/VisualCoreScenes/SteppedControls.swift`: stepped drag, projected direction and
    twist, key modifiers and bindings, refusal table shape;
  - `Packages/VisualCore/Tests/VisualCoreScenesTests/SteppedControlsTests.swift`;
  - `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInputView.swift`: the UIKit bridge;
  - tests for the bridge in the VisualCoreRendering iOS test target.
- `RippleClockwork/Scene/RippleClockworkInteraction.swift`: the pointer controller, selection and pending turn.
- `RippleClockwork/Scene/RippleClockworkInputMap.swift`: the keyboard map, accessibility commands, refusal texts and
  input settings.
- `RippleClockwork/Scene/RippleClockworkPicking.swift`: pickables from a snapshot, twist centre and sense per gear.
- `RippleClockwork/SceneTests/RippleClockworkInteractionTests.swift`: host transcripts.
- `RippleClockwork/Experience/RippleClockworkInputView.swift`: the thin Ripple adapter over the shared bridge.
- `RippleClockwork/ExperienceTests/RippleClockworkInputTests.swift`: simulator adapter tests and stills.
- Edits:
  - `RippleClockworkLitDrawing.swift` and `RippleClockworkShaders.swift`: the ring highlight and the pending preview;
  - Harmonic Helix interaction, input map, picking and input view: adopt the shared kit;
  - `Package.swift`: dependencies; `docs/api` baseline.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- The highlight is a uniform change, not new geometry. The pending preview is the snapshot compiled at the pending
  setting through `ClockSceneCache`.
- Gears are numbered from 1 in level order; all rings share the gear colour role of R03-G02-04.
- A ring's sense is its plane normal n = normalize(0, −V, A) (the compiled ring (A cos θ, A sin θ, V sin θ)); a dial
  step adds 65,536 ÷ steps phase units, which moves the rider anticlockwise as seen looking down n, so the twist sign
  is positive for an anticlockwise finger seen from the +n side. Gear i's ring is centred at
  `RippleClockworkField.position(gears 0 … i − 1, tick)` ÷ 1,024, so a dial change also moves every later ring and
  the particle.
