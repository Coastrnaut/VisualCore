# Feature Specification: R03-G04-06 — Harmonic Archipelago: Touch and spatial interaction

**Feature Branch**: `r03-g04-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-06 (migration ledger, game feature of experience R03-G04) · FR-R03G0406-###,
SC-R03G0406-###, T-R03G0406-###

**Input**: the archived R03-G04-06 `/speckit-specify` prompt (round3.md, R03-G04 section) with the canonical
overrides of the invocation. Product intent: "Tune waves across floating islands to build temporary bridges." Hero
art: glowing wave membranes form ephemeral walkways; analytic oscillators, Fourier curve meshes, interference
heightfields and emissive colour. Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and
keyboard/assistive alternatives." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) and 3D path sampling, with quantized
mode ratios and phases; solver basis: bounded integer-frequency enumeration and swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Harmonic Archipelago targets of
  `Packages/ExperiencesRound03` (experience R03-G04), and shared sources to `Packages/VisualCore` with the adoption by
  the earlier games where a piece is lifted. It adds no app target, bundle identifier, scheme or store listing. The
  app does not link the experience before its integration gate X-R03-G04, and the experience presenter is not part
  of this feature. The experience is premium; entitlement comes from the shared purchase controller, and nothing here
  touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - R03-F08: the bounded orbit camera, the camera gesture map, object controls (`SceneControls`), scene
    accessibility and the HUD scale;
  - R03-F06: the scene picker, with exact mesh hits and the nearest hit in depth;
  - the shared gesture arbiter;
  - R03-G02-06's stepped-control kit (`SteppedDrag`, `ScreenAxis`, `RingTwist`, `SceneKeyModifiers`,
    `SceneKeyInput`, `SceneKeyBinding`, `SceneAnnouncements`, `SphereFraming`, `CameraGestureMap.standard`,
    `PickShape`, the iOS input bridge `SceneInputView`);
  - R03-G03-06's shared twist-control gesture flow (`TwistControlGesture`, `TwistTarget`, `TwistGestureEvent`).
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).** Harmonic Archipelago is the fourth game with stepped controls under the
  finger. Its gesture flow is `TwistControlGesture` as it stands. Prism Symphony's mapping of an applied pending count
  to an action (a one-place change is a tune, a longer one a set to the wrapped place) would be copied a second time,
  so it is lifted into VisualCoreScenes (proposal `SteppedCommit`, final cut at plan) and Prism adopts it with its
  transcript digest and tests unchanged. Anything else a second game would copy is lifted the same way.
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G04-04 (pass 2026-12-04): `HarmonicArchipelagoSceneCompiler` (parts island, membrane, stones and storm with
    kind, index and mesh; per island a floating rock merged with an oscillator crown lying flat in the world xz
    plane, whose lobes show the mode and whose key vertex turns with the phase step about world +y; a membrane strip
    per bridge; pinned scene digests), `ArchipelagoSceneCache`, the authored camera (yaw 0.6, pitch 0.35, 2.2 radii,
    field of view π/3) and the unlit drawing.
  - R03-G04-05 (pass 2026-12-04): the lit drawing (`HarmonicArchipelagoLitDrawing`, `ArchipelagoLookTable` with four
    tiers, interference-driven membrane cores, ghost membranes, the shared glow, `LitPartDrawing`), the CPU twin
    `ArchipelagoShading` with GLSL parity 0/255, and five lit stills identical on iOS 27.2 and 26.5.
- **Rules reused unchanged (R03-G04-01):** `HarmonicArchipelagoPlay.apply(_:)` with the normalized actions
  `tuneMode` and `tunePhase` (exactly ±1, wrapping), `setMode` (an index of the island's allowed modes), `setPhase` (a
  step of the island's phase ring), `undo`, `redo`, `restart` and `commit`, typed refusals (`ArchipelagoRejection`;
  `ArchipelagoCue`: `shakeIsland`, `lockIsland`, `flashBudget`, `none`) and the state fingerprint. A tune and a set
  cost one move each; undo, redo, restart and commit are free.

## Product meaning

Floating islands each carry an oscillator: a crown whose lobes count its mode and whose key points at its phase.
Every bridge between two islands is the standing wave their oscillators make, and it holds only when it passes its
stepping stones in order, keeps clear of storms and keeps its distance from other bridges. This feature makes the
oscillators physical: put a finger on an island's crown and twist it round, and the crown's key, the bridges it feeds
and their glow preview the new phase step by step. Drag sideways on the island's rock and the crown previews more or
fewer lobes, place by place through the island's allowed modes. On release the island takes the new value for one
move, however many places the gesture covered. A tap on a bridge reads it out: which islands it joins and whether it
holds now, or what breaks it. The same moves are possible without touch: a hardware keyboard and VoiceOver reach every
adjustable mode and phase, every bridge, undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G04-01. The same action list
gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-04

- Q: Where does a bridge reading take its state word, given that the drawing and the judgement are two sources? → A:
  the state word is what the drawing shows, `ArchipelagoMembraneStates(level:settings:).held[b]` at the shown setting:
  "holds" or "unsafe". When the judgement's first failure (`HarmonicArchipelagoField.judge`, its `reason`) names
  bridge b, its detail follows: "misses stone s", "touches storm v" or "crosses bridge c". The two agree by
  construction (the membrane states are computed from the same judgement); a test checks the agreement on every
  bridge of ha-001, ha-021, ha-041 and ha-081. Rejected: the judgement alone (a reading could differ from the glow the
  player sees); the first failing tick's text for every bridge (it names only one bridge).
- Q: How are the crown, the rock, the twist ring and the preview defined? → A:
  - **Split:** the hit's world point (`PickResult.point`) at or above world(anchor).y + 0.04 is the crown, below it
    the rock (the crown sits at world(anchor) + (0, 0.08, 0) with depth 0.08, so its faces are at + 0.04 and
    + 0.12). Rejected: a separate crown pickable (two pickables per island, and a crown hit through the rock).
  - **Twist:** `RingTwist(centre: world(anchor) + (0, 0.08, 0), axis: +y, radius: 0.42 …)` (0.42 is the crown's
    outer vertex radius, `crownOuter`); nil when the ring is edge-on, which falls back to screen +x travel (the
    shared fallback). The rock uses `twist: nil` (screen +x). The control id is the proposal
    `ArchipelagoControl(island:kind:)`, kind `.mode` or `.phase`,
    passed as `TwistTarget.control(_, twist:, limit:)` with limit S − 1 or n − 1; a membrane is `.selectable`, a
    stone or storm `.blocker`, nothing `.empty`.
  - **Sense:** a phase step turns the crown's vertices counter-clockwise in the outline plane; after the outline map
    (a, b, c) → (a, c, −b) that is a positive right-handed turn about world +y. `RingTwist` derives the sign from
    axis +y and the eye, so from the authored camera (pitch 0.35, above) a counter-clockwise finger twist gives
    k > 0 and the crown follows the finger; a host test checks it from above and from below.
  - **Preview:** the pending setting is compiled through `ArchipelagoSceneCache` (only the touched island part and
    the membranes of its bridges change) with membrane states at the pending setting, handed to the drawing's
    existing update. Rejected: a ghost crown (blending order and doubled glow); an outline pass.
- Q: Is any interaction state persisted? → A: no. Selection, the pending count and the camera live only for the
  session; a resumed level opens at the authored view with nothing selected. Persistence of play is R03-G04-08's.
- Q: Which gesture timings and thresholds apply? → A: exactly the shared ones: `GestureDeclaration.sceneDefaults`
  through `TwistControlGesture`, the camera map's π/600 rad per point, the input settings' step travel and touch
  radius; time reaches the flow only through `time(now:)`, so transcripts are clock-free. No Archipelago-only
  constant is added apart from the crown split height. Rejected: a long-press to explain (not in the shared
  declarations); a separate mode drag threshold.
- Q: What does the shared applied-count mapping (`SteppedCommit`) look like, and who adopts it? → A: a pure enum in
  `VisualCoreScenes`: `SteppedCommit.resolve(current: Int, count: Int, places: Int) -> SteppedCommit.Outcome?`, nil for
  k = 0, places < 2 or current outside 0 ..< places (implemented as research D1), outcomes `.step(k)` (k = ±1) and
  `.set(index:)` ((current + k) wrapped into 0 ..< places), k clamped to ±(places − 1) first; documented, in the API
  baseline, with host tests. Prism Symphony's `commitAction` adopts it with its pinned transcript digest unchanged;
  Harmonic Archipelago maps `.step` to tuneMode/tunePhase and `.set` to setMode/setPhase. Rejected: a per-game copy
  (owner reuse ruling 2026-12-03); a generic action closure (the outcome is clearer to test).
- Q: What are the caps and fallbacks on the smallest device (D3)? → A:
  - **Picking cap:** one pick per touch-down over the scene parts: at most 8 island parts, 8 membranes, 8 stone parts
    (one per bridge with stones) and 1 storm part, so at most 25 pickables, within the shared picker's 4,096.
  - **Rebuild cap:** a pending change rebuilds at most 1 island part and the membranes of its bridges (at most 7),
    coalesced to one rebuild per frame, within the R03-G04-04 per-tier budgets.
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, the highlight is not drawn; the
    selection is still shown by the accessibility value and announced, and play continues.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Twist a crown to change an island's phase (Priority: P1)

The player touches an island's crown and twists it round. The island is selected, and the crown's key, the bridges of
that island and their states preview the new phase while the finger moves. On release, exactly one action is applied.

**Why this priority**: phase is the finer of the two controls and the one most levels turn on; without it nothing is
playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the finger goes down on the crown of island i (phase ring of S steps, step s)
   and twists by k · 24 points of arc (1 ≤ |k| ≤ S − 1), **Then** the preview shows island i at step (s + k) mod S,
   its bridges recomputed at that step and their states judged there, and no action is sent before release.
2. **Given** that twist, **When** the finger lifts, **Then** exactly one action is sent at the current tick —
   `.tunePhase(island: i, by: k)` for k = ±1, `.setPhase(island: i, step: (s + k) mod S)` otherwise — the play spends
   one move, and the preview ends.
3. **Given** a twist whose net travel rounds to 0 places, **When** the finger lifts, **Then** no action is sent and no
   move is spent.

---

### User Story 2 - Drag a rock to change an island's mode (Priority: P1)

The player touches an island's rock (below its crown) and drags sideways. The crown previews more or fewer lobes
through the island's allowed modes, with its bridges recomputed; on release one action is applied.

**Why this priority**: the mode is the island's other control; a level whose answer needs a mode change is unplayable
without it.

**Independent test**: a host transcript drags the rock of an island with several allowed modes and gives the expected
action and fingerprint.

**Acceptance Scenarios**:

1. **Given** island i with n allowed modes at place a, **When** the finger goes down on its rock and moves k · 24
   points along screen +x (1 ≤ |k| ≤ n − 1), **Then** the preview shows the mode at place (a + k) mod n, and no action
   is sent before release.
2. **Given** that drag, **When** the finger lifts, **Then** exactly one action is sent — `.tuneMode(island: i, by: k)`
   for k = ±1, `.setMode(island: i, index: (a + k) mod n)` otherwise — and one move is spent.
3. **Given** an island with one allowed mode, **When** its rock is dragged, **Then** the drag orbits the camera and no
   preview starts; given an island with one phase step, a twist on its crown likewise orbits.

---

### User Story 3 - Read a bridge, pick in depth and look around (Priority: P1)

A tap on a bridge membrane selects it and reads it out. Where islands, membranes, stones and storms overlap in the
picture, the touch picks the part nearest the viewer under the finger. A drag from a stone, a storm, a fixed control or
empty space orbits the camera within limits; a pinch zooms within limits; a double tap on empty space or "Reset view"
returns to the authored view.

**Why this priority**: membranes arch in front of and behind islands; a wrong pick tunes the wrong island and costs a
move, and the player must see how the bridges pass their stones.

**Independent test**: the picker resolves a fixed set of screen points to the expected part, a camera transcript keeps
yaw, pitch and distance within the limits, and bridge readings equal the judgement.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player taps bridge b, **Then** bridge b is selected and highlighted, and
   "Bridge b, island x to island y: holds" or "…: misses stone s", "…: touches storm v" or "…: crosses bridge c" is
   announced from the judgement at the shown setting, with no action sent.
2. **Given** a membrane that passes in front of an island's crown at a screen point, **When** that point is touched,
   **Then** the membrane (the nearer hit along the view ray) is selected, not the island.
3. **Given** a moved camera, **When** the player double-taps empty space, **Then** the camera returns to the authored
   yaw, pitch and distance (immediately with Reduce Motion), and the play fingerprint is unchanged by every camera move.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard or VoiceOver selects an island, sets a pending mode or phase count and applies it,
sets a mode directly, reads a bridge, and can undo, redo, restart, check and reset the view. Every input method costs
the same number of moves for the same result.

**Why this priority**: assistive parity is a store and accessibility requirement and a launch rule of the app.

**Independent test**: the keyboard and accessibility command transcripts produce the same action lists as the touch
transcripts of stories 1 and 2.

**Acceptance Scenarios**:

1. **Given** a playing level, **When** the player presses Tab (or Shift-Tab) to reach island i, then → or ← k times
   and Return, **Then** the same single phase action is sent as for a twist of k places; ↑ or ↓ k times and Return
   send the same single mode action as a rock drag of k places.
2. **Given** island i selected, **When** the player presses digit d (1 ≤ d ≤ n, n the allowed mode count) and Return,
   **Then** one mode action is sent for the pending count that reaches place d, by the same mapping, or nothing when d
   is the current place; a digit above n does nothing.
3. **Given** VoiceOver, **When** the player focuses the phase element of island i, swipes up k times and activates it,
   **Then** the same single action is sent; the mode element behaves the same for the mode.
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
2. **Given** an island fixed in both controls, **When** the player taps it, **Then** "Island i is fixed: mode m, step s
   + 1" is announced (research D7); a keyboard direct set naming a fixed control is refused with `fixedIsland` and the
   cue `lockIsland`.
3. **Given** a solved or failed level, **When** the player twists a crown or drags a rock, **Then** no preview starts,
   and the explanation for the ended level ("Solved — undo or restart to keep playing", or the failure text) is
   announced once per gesture.
4. **Given** nothing to undo, **When** Undo is chosen, **Then** it is refused with `nothingToUndo` and announced.

---

### Edge Cases

- **Second finger during a gesture.** The pending count is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Very large gesture.** The pending count is clamped to ±(S − 1) for a phase and ±(n − 1) for a mode; a full turn
  back to the same place is never sent.
- **Crown seen edge-on.** The crown lies flat in the xz plane; at low pitch its projection is thin. When the crown is
  seen exactly edge-on (the shared `RingTwist.edgeOnCosine` bound), its projected rim extent is under the touch
  radius (22 points), or the finger went down within it of the centre, screen +x travel is used instead of the twist
  (the shared fallback). The extent is the farthest projected rim point, so a thin but wide crown still twists.
- **Crown seen from below.** If an orbit brings the eye below the crown plane, the twist sign follows +y's sense as
  seen from the camera, so the key always moves with the finger.
- **Crown or rock.** The island part is one mesh; the hit's height decides: a hit at or above the crown's lower face
  (anchor height + 0.04 world units) is the crown, below it the rock. On an island with one adjustable
  control, a crown hit gives the phase control, or the mode control when the phase is fixed (S = 1); a rock hit
  gives the mode control, or `.blocked` with cue `lockIsland` when the mode is fixed (implemented rule, plan
  §Implementation decisions; no curriculum island has exactly one control, a hand-built level tests it).
- **Pending on one control, input on the other.** A mode key while a phase count is pending (or the reverse) discards
  the pending count without a move and starts the other.
- **A blocked play.** A commit that did not solve leaves the play `blocked`; tunes, sets and checks stay allowed.
- **Selection of a part the next level does not have.** The selection clears on the next snapshot.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn; the selection is still shown by the accessibility value
  and announced.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0406-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel;
  1–2 pointers) and the touch-down scene snapshot into Harmonic Archipelago actions, camera changes, selection, a
  pending count and feedback, with no screen, on the shared `TwistControlGesture`.
- **FR-R03G0406-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Islands are picked as their merged rock-and-crown mesh, split into crown and rock by the hit
  height (edge case "Crown or rock"); membranes as their strips; stones and storms block what lies behind them. The
  nearest hit in depth wins; with no surface hit, the shared screen fallback picks a crown or a membrane within the
  shared minimum touch radius (22 points).
- **FR-R03G0406-003**: A drag from a crown of an island with more than one phase step MUST map the twist (arc travel
  around the crown's projected centre, signed by world +y's sense as seen from the camera) to a pending count of
  round(travel ÷ 24 points), half away from zero, clamped to ±(S − 1). A drag from a rock of an island with more than
  one allowed mode MUST map screen +x travel the same way, clamped to ±(n − 1). On release exactly one action MUST be
  sent when the count k is not 0 — a tune by k for k = ±1, a set to the wrapped place otherwise — and nothing
  otherwise. The end-on fallback is screen +x travel.
- **FR-R03G0406-004**: A tap on a membrane MUST select its bridge and announce its number, its two islands and its
  state at the shown setting: "holds" or "unsafe" from the membrane states the drawing uses, followed by the
  judgement's first reason when it names this bridge ("misses stone s", "touches storm v", "crosses bridge c"). It
  MUST send no action.
- **FR-R03G0406-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0406-006**: Selection MUST be a single island, a single bridge, or none. Tapping an island or a membrane
  selects it; tapping empty space clears the selection and the pending count; choosing another part discards the
  pending count without a move. The drawing MUST show the selected island (rock and crown) or membrane with a
  highlight that adds `highlightGain` · role emission and raises its luminance cap to 0.40 where its class cap is
  lower; membrane states, interference cores, ghosts and the glow rules of R03-G04-05 are kept, and a frame with no
  selection is bit-identical to the R03-G04-05 picture. Selection, the pending count and the camera are never
  persisted.
- **FR-R03G0406-007**: A keyboard map MUST provide:
  - Tab and Shift-Tab: next or previous island with an adjustable control (level order); B and Shift-B: next or
    previous bridge;
  - → and ←: pending phase ±1; ↑ and ↓: pending mode ±1; digits 1 … 8: a pending mode count that reaches place d
    (only for d ≤ n);
  - Return: apply the pending count; Escape: clear it;
  - ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart;
  - Space: check (commit);
  - 0: reset view.
  The keyboard path MUST produce the same actions as touch for the same intent.
- **FR-R03G0406-008**: Accessibility MUST expose, per island, one adjustable element per adjustable control (mode,
  phase) or one static element when the island is fixed in both, one static element per bridge, plus the shared
  "Reset view" when the camera has moved:
  - **Mode label:** "Island i mode". **Value:** "mode m, place a + 1 of n", plus "pending ±k, mode m′" while a count
    is pending.
  - **Phase label:** "Island i phase". **Value:** "step s + 1 of S", plus "pending ±k, step s′ + 1" while pending.
  - **Bridge label:** "Bridge b, island x to island y". **Value:** the state words of FR-R03G0406-004.
  - **Increment and decrement:** adjust the pending count. **Activate:** applies it.
  - **Custom actions:** Undo, Redo, Restart, Check.
  Element frames MUST come from the shared projection of the part bounds; hidden parts give hidden elements.
- **FR-R03G0406-009**: Every refused action MUST surface its `ArchipelagoCue` and the announcement text of the fixed
  table, and MUST leave the play state unchanged. The interaction MUST never retry a refused action. `staleTick` is a
  caller timing fault: its cue is `none` and nothing is announced.
- **FR-R03G0406-010**: The same intent MUST cost the same moves whatever the input method: one move per applied
  pending count however many places it covers; no move for selection, bridge reading, preview, camera or a cancelled
  gesture.
- **FR-R03G0406-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G04-02, on the host and on both simulator runtimes.
- **FR-R03G0406-012**: The applied-count mapping shared with Prism Symphony (proposal `SteppedCommit`) MUST live in
  VisualCore (`Packages/VisualCore`, pure), with `///` docs, an API baseline update and tests; Prism Symphony MUST
  adopt it with its public API, pinned transcript digest and tests unchanged; the reference regression MUST pass. Real
  GL stills of the island highlight, the bridge highlight and a pending-phase preview MUST be captured offscreen on
  both simulator runtimes for three levels and stored as PNG evidence with their SHA-256; these are renderer output,
  not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (crown) or screen x (rock) per place | 8 … 64 | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g04.input`. Fixed values, not settings: the camera rate (the shared
map's π/600 rad per point), the pending clamps ±(S − 1) and ±(n − 1), the highlighted cap 0.40, the crown split height
(anchor + 0.04), and the shared recognizers' drag start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **ArchipelagoControl**: an island index and a control kind (mode or phase), the `Control` of the shared twist
  gesture.
- **ArchipelagoInteraction state**: the shared gesture's phase plus the touch-down snapshot, the selection (island or
  bridge) and the pending count with its control.
- **ArchipelagoInteractionOutput**: the actions to apply, the camera, selection, the pending count, feedback cues and
  announcements.
- **Shared applied-count mapping** (VisualCore, proposal): the pending count k, the current place and the place count
  to a tune by ±1, a set to the wrapped place, or nothing.
- **Archipelago key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0406-001**: 16 of 16 scripted touch transcripts (4 levels ha-001, ha-021, ha-041, ha-081 × phase twist
  one place, phase twist two or more places, mode drag, cancelled gesture) give exactly the expected action lists (a
  tune for one place, a set for more) and final fingerprints on the host and on both simulator runtimes; a level with
  no multi-mode island uses a second phase twist in place of the mode drag.
- **SC-R03G0406-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part (and crown or rock) the
  CPU ray test names (nearest in depth); no touch on a stone, a storm or empty space produces an action.
- **SC-R03G0406-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0406-004**: Parity: keyboard (arrows and digits) and accessibility transcripts for the same intents as
  SC-001 produce identical action lists and move counts (16 of 16 each); each control and bridge has one accessibility
  element with the stated label, value and actions, and every bridge reading equals the judgement.
- **SC-R03G0406-005**: Every refusal in a transcript of 10 refusal cases (one per `ArchipelagoRejection`) surfaces its
  cue and the table's announcement (none for `staleTick`) and leaves the fingerprint unchanged (10 of 10).
- **SC-R03G0406-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. Prism Symphony's pinned transcript
  digest is unchanged after it adopts the shared mapping.
- **SC-R03G0406-007**: The highlight keeps the selected island and membrane within 15° of their role hue in the
  shading twin, raises their encoded luminance by at least 0.05 over the unselected part in the still, matches the GPU
  within 2/255, leaves the five R03-G04-05 lit stills byte-identical with nothing selected, and the R03-G04-05 glow,
  cap and flash rules still pass.
- **SC-R03G0406-008**: Stills of the island selection, bridge selection and pending-phase preview for 3 levels
  (ha-001, ha-041, ha-081) are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255
  per channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is one float uniform in the existing GLSL ES 3.00 lit fragments, with no extension;
  the highlighted parts match their CPU twin within 2/255 on both runtimes (as FR-R03G0405-006).
- **Memory.** The interaction keeps one snapshot reference, one arbiter and one orbit (under 1 MB). A pending-count
  change rebuilds at most the touched island's part and the membranes of its bridges (at most 7), coalesced to one
  rebuild per frame, within the R03-G04-04 per-tier budgets.
- **Performance.** At most one pick per touch-down (at most 8 island parts, 8 membranes, 8 stone parts and 1 storm
  part: 25 pickables, within the shared picker's limit) and O(1) work per moved event. Latency and feel are
  measured only on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G04-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeIsland` shakes the island preview for
  0.25 s, `lockIsland` shows a short lock mark, both not at all with Reduce Motion; `flashBudget` pulses the move
  counter) and announces the reason. It never changes state locally.
- **UI.**
  - The pending count is drawn as the island, its crown and its bridges at the pending setting.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers; at most 8 islands, 8 bridges and the rules' limits (R03-G04-01); a pending count of
  at most ±(S − 1) or ±(n − 1); one action per gesture or key press.

## Counterexamples (real cases the interaction must catch)

1. **Membrane in front of a crown.** A bridge arches above the line between its islands, so in the authored view
   (pitch 0.35) a membrane passes in front of the crown of an island behind it. A screen-space nearest-centre pick
   chooses the crown. The depth pick must choose the membrane (SC-002).
2. **Move drain by keyboard.** If each arrow press were a tune, a five-step phase change on a 16-step ring would cost
   5 moves by keyboard but 1 by twist. The pending-count model makes both cost 1 (one set) (SC-004, FR-010).
3. **Crown or rock by screen position.** Splitting crown from rock by the screen distance to the projected crown
   centre picks the crown for a touch on the rock's upper half when the camera looks down steeply, and turns the phase
   when the player meant the mode. The split must use the hit's world height (FR-002).

## Impossible states

- An action sent while no island is selected; an action naming a fixed control from a gesture.
- Two actions from one gesture or one key press.
- A bridge reading that sends an action or disagrees with the drawn membrane state or the judgement.
- A camera change that alters the fingerprint.
- A pending count outside its clamp, or pending counts on two controls at once.
- An accessibility element for a part the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker, the gesture
arbiter, R03-G02-06's stepped-control kit or R03-G03-06's twist-control gesture; if it adds a second action set beside
R03-G04-01's; or if it copies Prism Symphony's applied-count mapping instead of lifting it into VisualCore. It only
maps inputs onto them.

## Exit gates

- Host tests: the shared applied-count mapping, the controller, keyboard and accessibility transcripts, bridge
  readings, picking fixtures, input refusals, and Prism Symphony's unchanged transcript digest.
- Simulator tests on iOS 27.2 and 26.5: Harmonic Archipelago's adapter (touch bridging, key commands, accessibility
  elements), Prism's input tests, the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks), API baseline, docs and script tests; converge until nothing is
  appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's action
  list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the simulator run
  log; later, signed device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files (not yet built)

- Shared (proposal, final cut at plan):
  - `Packages/VisualCore/Sources/VisualCoreScenes/SteppedCommit.swift`: the applied-count mapping;
  - `Packages/VisualCore/Tests/VisualCoreScenesTests/SteppedCommitTests.swift`.
- `HarmonicArchipelago/Scene/HarmonicArchipelagoInteraction.swift`: the controller on the shared gesture, selection and
  pending count.
- `HarmonicArchipelago/Scene/HarmonicArchipelagoInputMap.swift`: the keyboard map, accessibility commands, refusal
  and bridge texts and input settings.
- `HarmonicArchipelago/Scene/HarmonicArchipelagoPicking.swift`: pickables from a snapshot, the crown split, twist
  centre and sense per island.
- `HarmonicArchipelago/SceneTests/HarmonicArchipelagoInteractionTests.swift`: host transcripts.
- `HarmonicArchipelago/Experience/HarmonicArchipelagoInputView.swift`: the thin adapter over the shared bridge.
- `HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoInputTests.swift`: simulator adapter tests, highlight parity
  and stills.
- Edits:
  - `ArchipelagoShading.swift`, `HarmonicArchipelagoShaders.swift` and `HarmonicArchipelagoLitDrawing.swift`: the
    highlight and the pending preview;
  - Prism Symphony's interaction: adopt the shared mapping;
  - `Package.swift`: dependencies; `docs/api` baseline.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Islands and bridges are numbered from 1 in level order in texts; actions use the 0-based level indices.
- A phase step s turns the crown's key vertex by 2π s ÷ S about world +y (R03-G04-04), so a positive count turns the
  key anticlockwise as seen from above; the twist sign is positive for an anticlockwise finger seen from above.
- A mode is spoken by its mode number ("mode 3"), and islands, stones and storms by their numbers, so every reading
  is colour-free.
