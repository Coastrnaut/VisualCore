# Feature Specification: R03-G07-06 — Bessel Fountain: Touch and spatial interaction

**Feature Branch**: `r03-g07-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-06 (migration ledger, game feature of experience R03-G07) · FR-R03G0706-###,
SC-R03G0706-###, T-R03G0706-###

**Input**: the archived R03-G07-06 `/speckit-specify` prompt (round3.md, R03-G07 section) with the canonical
overrides of the invocation. Product intent: "Choose radial wave modes that raise a fountain into a target
sculpture." Hero art: concentric liquid-looking waves form a glowing tower; analytic oscillators, Fourier curve
meshes, interference heightfields and emissive colour. Feature contract: "Implement tap, drag, depth picking, undo,
camera orbit and keyboard/assistive alternatives." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and
phases (in this game: a sum of radial drum modes at signed integer levels); solver basis: bounded integer enumeration
with an exact judgement.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Bessel Fountain targets of
  `Packages/ExperiencesRound03` (experience R03-G07), and shared sources to `Packages/VisualCore` where a piece is
  lifted. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G07, and the experience presenter is not part of this feature. The experience is
  premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces:
  - R03-F08: the bounded orbit camera, the camera gesture map, object controls, scene accessibility and the HUD scale;
  - R03-F06: the scene picker, with exact mesh hits and the nearest hit in depth;
  - the shared gesture arbiter and `GestureDeclaration.sceneDefaults`;
  - R03-G02-06's stepped-control kit (`SteppedDrag`, `RingTwist`, `SceneKeyModifiers`, `SceneKeyInput`,
    `SceneKeyBinding`, `SceneAnnouncements`, `SphereFraming`, `CameraGestureMap.standard`, `PickShape`, the iOS input
    bridge);
  - R03-G03-06's twist-control flow `TwistControlGesture` — a Bessel Fountain move is one step of one dial of one
    emitter, exactly the stepped twist that flow carries;
  - R03-G04-06's `SteppedCommit`, R03-G05-06's `SceneInputRanges` and `SelectionHighlight`, and R03-G06-06's lifts
    (the ring twist from a camera, the wrapped place, selection cycling, the level-ended text, the settings check, the
    touch pick, the aspect reframe, the highlight uniforms and `vc/highlight.glsl`, the input-view body).
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).** Bessel Fountain is the fifth twist-control consumer and the third lit
  game with a highlight. Whatever its interaction would otherwise copy from an earlier game is lifted into VisualCore
  first and adopted by the earlier games with their pinned transcript digests unchanged. The plan's copy check
  (research D8) names nine lifts: L1 the height split of a hit (adopted by Harmonic Archipelago), L2 nearest of n
  with radial distance (Color Alchemy Spires, Gradient Locksmith; Prism Symphony where equal), L3 signed numbers
  (Prism Symphony, Ripple Clockwork, Harmonic Archipelago, Harmonic Helix), L4 two-decimal numbers, L5 the quiet-output
  rule of the input views (those four and Gradient Locksmith), L6 the twist start of a gesture output and L7 the
  one-step commit (Gradient Locksmith), L8 the code-range highlight and L9 the triangles of a code range (proposals
  until built).
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G07-04 (pass 2026-12-06): `BesselFountainSceneCompiler` (y up, the basin on y = 0 centred on the origin; ring
    k at radius 0.25 k; slot s's emitter at radius 4.80, θ = π/4 + s · π/2 clockwise from north; its stand a plinth of
    radius 0.36 and height b = 0.10 / 0.16 / 0.28 for a fixed / amplitude / full slot, then a lock cube (fixed) or a
    level column to b + 0.14 L + 0.08; m mode beads (radius 0.06) at y = b + 0.06 on a circle of radius 0.24 about the
    emitter's axis; |ℓ| level beads above the stand, spheres for ℓ > 0 and discs for ℓ < 0; the pump's P tiles at
    radius 5.60 centred on north; parts basin, fountain, crowns, lids, emitter 0 … N − 1 and pump), the per-level
    `FountainSceneCache`, the authored camera (`SphereFraming.authoredCamera` of the snapshot's bounds) and pinned
    scene digests.
  - R03-G07-05 (pass 2026-12-06): the lit drawing (`BesselFountainLitDrawing`, `FountainLookTable` with four tiers,
    the height-glow sheet with its ripple and rising blaze, gold passed and dim unpassed crowns, amber touched lids,
    cyan and magenta level beads, used pump tiles), `FountainPartCodes` (crown c code c + 1 at scale 32; slab s code
    s + 1; emitter stand code 0, mode beads 1 … m, level beads m + 1 … m + |ℓ|; pump tile j code j + 1), the CPU twin
    `FountainShading` with GLSL parity, the state uniforms from `judge`, and five lit stills (bf-001, bf-021, bf-041,
    bf-061, bf-081) byte-equal on iOS 27.2 and 26.5.
- **Rules reused unchanged (R03-G07-01):** `BesselFountainPlay.apply(_:)` with the normalized actions
  `step(slot:dial:direction:control:tick:)` (dial `mode` or `level`, direction ±1, control `slot.<s>.<dial>`), `undo`,
  `redo`, `restart` and `commit`; typed refusals (`FountainRejectReason`: levelEnded, staleTick, unknownControl,
  fixedSlot, modeLocked, badDirection, budgetExhausted, levelLimit, pumpOverrun, nothingToUndo, nothingToRedo;
  `FountainCue`: `shakeSlot`, `lockSlot`, `flashPump`, `flashBudget`, `none`); `BesselFountainPlay.stepped(_:setting:
  slot:dial:direction:)` (the one place for the mode wrap, ±L and the pump); the judgement (`FountainJudgement`: every
  ring height, every crown's state, every lid contact, the pump in use, one reason) and the state fingerprint. A step
  costs one move; undo, redo, restart and commit are free. A mode step wraps over the slot's allowed modes and keeps
  the level; a level step keeps the mode.

## Product meaning

A round basin of glowing water is driven by up to four emitters standing round its rim. Each emitter plays one radial
drum mode at a signed level: its ring of mode beads shows which mode, its column of beads shows how strongly and with
which sign. Crowns over some rings must be reached, lids over others must not be touched, and the pump limits the
total level. This feature makes the emitters physical: put a finger on an emitter's plinth and sweep sideways, and the
emitter shows its next mode while the whole fountain reshapes to it; put a finger on its column and sweep, and the
emitter shows one level more or less, the water rising or falling in terraces. Let go and the step is applied for one
move. A tap on a crown, a lid, the water or the pump reads it out: what it needs and what it has now. The same moves are
possible without touch: a hardware keyboard and VoiceOver reach every dial of every emitter, every crown and lid, the
pump, undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G07-01. The same action list
gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-06

- Q: Which dial does a touch on an emitter take, given one emitter part carries two dials? → A: the height of the hit
  point decides (as Harmonic Archipelago's crown and rock). A hit at a world height below b + 0.12 (the plinth and the
  mode-bead ring, whose beads span b … b + 0.12) is the slot's mode dial; at or above it (the lock, the column and the
  level beads) its level dial. The screen fallback (no surface hit within the touch radius) takes the mode dial.
  Rejected: two separate pickables per emitter (it splits the R03-G07-04 emitter part and changes its scene digests);
  a long press to switch dials (not in the shared declarations).
- Q: How far does one gesture step a dial, given the rules only step by ±1 per action? → A: one step. Each dial is a
  `TwistTarget.control(control, twist:, limit: 1)`: the shared clamp ±1 makes a sweep of any length a pending count of
  −1, 0 or +1, and release sends at most one `.step(slot:dial:direction:control:tick:)` (one move).
  `SteppedCommit.resolve(current:count:places:)` gives `.step(±1)` for every such count (places: the slot's mode count
  for the mode dial, 2L + 1 for the level dial), so the mapping goes through the shared piece and never meets `.set`.
  Rejected: one step action per step of a long sweep (counterexample 3).
- Q: Which sweep direction is +1? → A: the mode dial is a ring twist about world −y through the mode-bead circle
  (centre the emitter's axis at y = b + 0.06, radius 0.24), so a finger moving clockwise round the emitter, seen from
  above, gives +1 (the next mode; mode beads are laid clockwise from north). At the authored distance that ring is
  smaller on screen than the touch radius, and then, as for a ring seen edge-on, the shared rule reads screen +x
  travel: a sweep to the right is +1. The level dial has no ring: its travel is screen +x (twist nil), a sweep to the
  right is +1 (one level up). Rejected: a vertical drag for the level (the shared flow has no axis-drag target, and a
  new one is a shared change without a failing test).
- Q: What does a drag on a dial that cannot step do? → A: it is `.control(control, twist: nil, limit: 0)`: a tap
  selects it and reads it; a drag reports `.blocked` once and orbits. The interaction surfaces the cue and text the
  rules would give without sending an action: both dials of a fixed slot `lockSlot` and "Slot s + 1 is fixed"; the
  mode dial of an amplitude slot `lockSlot` and "Slot s + 1 plays one mode — change its level". Rejected: sending the
  step so the rules refuse it (a refusal per drag, and a refused action in a touch transcript's action list).
- Q: What happens when the pending step would break the level limit or the pump? → A: the pending setting is
  `BesselFountainPlay.stepped(level, setting:, slot:, dial:, direction: k)`. When it fails (`levelLimit`,
  `pumpOverrun`), the preview keeps the shown setting and the reason's cue is shown once per gesture (`shakeSlot` for
  the limit, `flashPump` for the pump); on release nothing is sent and the reason's text is announced. The keyboard and
  accessibility paths check the same way before sending. Play-level refusals (`budgetExhausted`, `levelEnded`,
  `staleTick`) come only from `apply`. Rejected: sending the step so the rules refuse it (a refused action in the list
  for a refusal the interaction can predict exactly).
- Q: Where do readings and the preview take their truth? → A: from the rules at the shown setting.
  - Crown reading: `BesselFountainBasin.judge(level, setting:).crowns[c]` (passed or not), the crown's ring, low and
    high, and the height of its ring, spoken in height units divided by 1,024 with two decimals ("height 1.25").
  - Lid reading: the slab's rings, ceiling and whether `lidContacts` names a lid of the slab.
  - Water reading: the ring nearest the hit point and its height. Pump reading: "Pump n of P in use".
  - A test checks, for every crown and slab of bf-001, bf-021, bf-041, bf-061 and bf-081, that the spoken state word
    equals the judgement and the drawn state uniforms (`FountainStateUniforms(level:setting:)`).
  - The preview setting is compiled through `FountainSceneCache` (only the fountain, the stepped emitter and, when
    Σ |level| changes, the pump are rebuilt) and handed to the drawing's existing update. Rejected: moving beads by a
    model matrix (the compiler draws identity-model world meshes); a ghost fountain (blending order and doubled glow).
- Q: How is a selection highlighted, given crowns, lids and beads are merged parts? → A: by part code, as Gradient
  Locksmith's pins. A selected mode dial highlights its emitter's mode beads (codes 1 … m); a selected level dial its
  level beads (codes m + 1 … m + |ℓ|) and, at level 0, its column (code 0 vertices above b + 0.12 cannot be told
  apart by code, so a level-0 level dial highlights the whole stand); a selected crown its code c + 1; a selected
  slab its code s + 1. Rejected: highlighting a whole merged part (it does not say which crown); splitting parts (it
  changes the R03-G07-04 scene digests).
- Q: Is any interaction state persisted? → A: no. Selection, a pending step and the camera live only for the session;
  a resumed level opens at the authored view with nothing selected. Persistence of play is R03-G07-08's.
- Q: Which timings, thresholds, caps and fallbacks apply, down to the smallest device (D3)? → A:
  - **Timings:** exactly the shared ones through `TwistControlGesture` (drag start 10 points, double tap 0.3 s, the
    camera map's π/600 rad per point, the input settings' step travel and touch radius); time reaches the flow only
    through `time(now:)`, so transcripts are clock-free. No Fountain-only constant is added except the dial split height
    b + 0.12.
  - **Picking cap:** one pick per touch-down over at most 1 basin, 1 fountain, 1 crowns part, 1 lids part, 4 emitters
    and 1 pump (9 pickables, within the shared picker's 4,096).
  - **Rebuild cap:** a preview change rebuilds at most the fountain, one emitter and the pump, coalesced to one rebuild
    per frame, within the R03-G07-04 per-tier budgets (emitter parts are cached per term).
  - **Fallback:** when the lit drawing has fallen back to the unlit drawing, no highlight is drawn; the preview still
    shows the previewed setting, the selection is shown by the accessibility value and announced, and play continues.
- Q: Which text and cue does each refusal give (the fixed table of FR-R03G0706-009)? → A (the cues are the rules' own
  `ActionRejected.cue`): `levelEnded` — the ended-level text (`SceneAnnouncements.levelEnded(failed:)` for a solved
  play or one failed with `noMovesLeft`; "No setting raises this fountain" for one failed with `impossible`);
  `staleTick` — nothing; `unknownControl`, `badDirection` —
  `SceneAnnouncements.notPossible`; `fixedSlot` — "Slot s + 1 is fixed"; `modeLocked` — "Slot s + 1 plays one mode —
  change its level"; `levelLimit` — "Slot s + 1 is at its limit, level ±L"; `pumpOverrun` — "The pump is full — lower
  another slot first"; `budgetExhausted` — `SceneAnnouncements.noMovesLeft`; `nothingToUndo` / `nothingToRedo` — the
  shared texts. Rejected: game-local copies of shared texts; one generic text for every refusal.
- Q: What is announced after an accepted action? → A: after a step, the stepped dial's reading (FR-R03G0706-004);
  after undo, redo or restart, the selection's reading, or nothing with no selection; after a commit,
  `SceneAnnouncements.solved` when it rises, for `blocked(.crownUnmet(ring: k))` "Not risen yet — the crown at ring
  k is not reached", for `blocked(.lidContact(lid: l, ring: k))` "Not risen yet — lid l + 1 touches the water at ring
  k", for `failed(.noMovesLeft)` `SceneAnnouncements.outOfMoves`, and for `failed(.impossible)` "No setting raises
  this fountain". Rejected: announcing every crown after each step (long VoiceOver queues).
- Q: Does the interaction change geometry, normals, the scene digest or the look? → A: no. Meshes, normals, part
  codes and scene digests of R03-G07-04/05 are unchanged; the preview is a normal `FountainSceneCache` snapshot of the
  `stepped` setting; the highlight is the shared highlight uniform per part draw, keyed by part and code range, added
  to `FountainShading` and the lit fragments through `vc/highlight.glsl`. The five R03-G07-05 lit stills stay
  byte-identical with nothing selected (SC-R03G0706-007).
- Q: The shared `SceneAnnouncements.levelEnded(failed:)` gives the out-of-moves text for every failed play, but a
  Bessel Fountain play can also fail as `FountainFailure.impossible` (a certified-impossible level); which text does
  an ended level give? (source read 2026-12-06: `SceneAnnouncements+LevelEnded.swift`, `BesselFountainPlay.swift`)
  → A: the shared function for a solved play and for `noMovesLeft`; the game's one extra text "No setting raises this
  fountain" for `impossible`, in the fixed table and checked by the refusal transcript (SC-R03G0706-005). Rejected:
  the out-of-moves text for an impossible level (it tells the player to undo, which cannot help); changing the shared
  function (a shared change without a failing test in another game).
- Q: How do the dials meet `SteppedCommit.resolve(current:count:places:)`, which returns nil unless 0 ≤ current <
  places and places ≥ 2? (source read 2026-12-06: `SteppedCommit.swift`) → A: the mode dial's current is the index of
  the slot's mode in its allowed list and places is that list's length (2 … 5 for a full slot); the level dial's
  current is level + L and places is 2L + 1 (3 … 7). A dial that cannot step (fixed slot, amplitude slot's mode) has
  limit 0, so resolve is never called for it. A host test runs every dial of the five fixture levels through
  resolve with counts −1, 0, +1 and expects `.step(±1)` or nil, never `.set`. Rejected: a local ±1 mapping beside
  the shared one.
- Q: At which quality tier is the preview compiled, given `FountainSceneCache.snapshot(setting:tier:)` needs one?
  (source read 2026-12-06: `BesselFountainSceneCompiler.swift`) → A: at the tier the drawing is showing (the shared
  governor's current tier), so the preview and the shown frame never differ in mesh density; a tier change during a
  gesture recompiles the preview at the new tier. Rejected: always tier 0 (a denser mesh than the frame on a lowered
  tier, and a visible jump at release).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sweep an emitter's dial (Priority: P1)

The player touches an emitter's plinth (its mode dial) or its column (its level dial) and sweeps sideways. Once the
sweep passes half a step, the emitter shows the next mode or level and the whole fountain reshapes to it, the crowns
and lids showing whether they would be met. On release, exactly one step action is applied.

**Why this priority**: stepping a dial is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level and a full slot s, **When** the finger goes down on its plinth and moves right past the
   drag threshold and half a step of travel, **Then** the pending count is +1, the preview shows `stepped(level,
   setting:, slot: s, dial: .mode, direction: +1)` with its heights, crown and lid states; no action is sent before
   release.
2. **Given** that sweep, **When** the finger lifts, **Then** exactly one action `.step(slot: s, dial: .mode,
   direction: +1, control: "slot.s.mode", tick:)` is sent at the current tick, one move is spent and the preview ends.
3. **Given** a touch on the column of an amplitude or full slot, **When** it sweeps left past half a step and lifts,
   **Then** exactly one `.step(slot: s, dial: .level, direction: −1, …)` is sent.
4. **Given** a sweep that went on past several steps, **When** the finger lifts, **Then** still exactly one step of ±1
   is sent; a sweep brought back to 0 sends nothing and spends nothing.
5. **Given** a sweep that began on the column and drifted down over the plinth, **When** the finger lifts, **Then** the
   step is for the level dial taken at touch-down.

---

### User Story 2 - Locked dials and impossible steps answer instead of moving (Priority: P1)

The player tries to step a fixed slot, the mode of an amplitude slot, a level past its limit or a level the pump
cannot feed. Nothing moves; the emitter or the pump shows why.

**Why this priority**: the limit and the pump are the puzzle's constraints; a player must learn why a dial refuses,
or the level reads as broken.

**Independent test**: host transcripts of these drags give no action, the cue, the announcement and an unchanged
fingerprint.

**Acceptance Scenarios**:

1. **Given** a fixed slot, **When** either dial is dragged, **Then** no action is sent, `lockSlot` and "Slot s + 1 is
   fixed" are given once, and the drag orbits the camera.
2. **Given** an amplitude slot, **When** its plinth is dragged, **Then** no action is sent, `lockSlot` and "Slot s + 1
   plays one mode — change its level" are given once, and the drag orbits.
3. **Given** a level dial at level L, **When** it is swept right past half a step and released, **Then** the preview
   keeps the shown setting, `shakeSlot` is shown once, "Slot s + 1 is at its limit, level +L" is announced and nothing
   is sent.
4. **Given** a level step that would take Σ |level| above the pump, **When** it is swept and released, **Then**
   `flashPump` is shown once, "The pump is full — lower another slot first" is announced and nothing is sent.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap on an emitter selects the dial under the touch and reads the slot; a tap on a crown, a lid, the water or the pump
reads it. Where beads, crowns, lids, the water and the rim overlap in the picture, the touch picks the part nearest the
viewer under the finger. A drag from a crown, a lid, the water, the rim, the pump or empty space orbits the camera
within limits; a pinch zooms within limits; a double tap on empty space or "Reset view" returns to the authored view.

**Why this priority**: crowns and lids carry the puzzle; reading them precisely, and seeing the fountain from every
side, is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a crown standing in front of the water in the authored view, **When** the touch lands on the crown,
   **Then** the crown is selected and read ("Crown at ring k: needs 0.50 to 1.25, height 0.75, reached"); no action is
   sent and the water behind is not read.
2. **Given** a drag from empty space, **When** it moves, **Then** yaw and pitch change at π/600 rad per point within
   the orbit limits; a pinch changes the distance within its limits; a double tap on empty space restores the authored
   view exactly; the play fingerprint never changes.
3. **Given** any selection, **When** empty space is tapped, **Then** the selection clears.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every dial of every emitter, every crown and
lid and the pump, steps dials, and uses undo, redo, restart, check and reset view, with the same actions and move
costs as touch.

**Why this priority**: the app's accessibility promise; every experience must be fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the
same action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected slot, **When** → (or ←) is pressed, **Then** one mode step +1 (or −1) is sent; ↑ (or ↓) sends
   one level step +1 (or −1); one move is spent and the dial's reading is announced.
2. **Given** VoiceOver on a dial's element, **When** the user swipes up (or down), **Then** the same step as the
   keyboard is sent; on a locked dial, at the limit or with a full pump the adjustment gives the cue and text of User
   Story 2 and sends nothing.
3. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching custom action is chosen), **Then**
   undo, redo, restart or commit is sent once at the current tick.

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When the rules refuse an action — no moves left, nothing to undo, the level ended — the player sees the cue and hears
why, and the play state does not change.

**Why this priority**: refusals are rare but must never look like a broken control.

**Independent test**: one transcript per refusal reason surfaces its cue and text and leaves the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a play with its budget spent, **When** a step is sent, **Then** the rules refuse it with
   `budgetExhausted`; the interaction shows `flashBudget` and announces the shared no-moves text.
2. **Given** an empty undo list, **When** undo is sent, **Then** the shared nothing-to-undo text is announced and
   nothing changes.
3. **Given** a refusal, **When** it is reported, **Then** the interaction never retries the action.
4. **Given** a solved or failed level, **When** a dial is swept, **Then** nothing is pending and the level-ended text
   is announced once per gesture.

---

### Edge Cases

- **Second finger during a sweep.** The pending step is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Sweep back to the start.** A pending count that returns to 0 before release sends nothing.
- **Which crown.** The crowns are one part; the crown is the one whose ring radius is nearest the hit point's distance
  from the basin's axis (ties: the lower crown index).
- **Which slab.** The lids are one part; the slab is the one whose radial span holds the hit point's distance from the
  axis, else the nearest span (ties: the lower slab index).
- **Which ring of the water.** The ring whose radius is nearest the hit point's distance from the axis.
- **A level of 0.** The level column has no beads; a touch on the column still takes the level dial.
- **A level that changes sign.** The level beads change from spheres to discs (R03-G07-04); the preview shows it.
- **The rim and the pump.** A tap on the rim does nothing; a tap on the pump reads it; a drag on either orbits.
- **A blocked play.** A commit that did not raise the fountain leaves the play `blocked`; steps and checks stay
  allowed.
- **Selection of a part the next level does not have.** The selection clears on the next level.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn; the preview still shows the previewed setting, the
  selection is still shown by the accessibility value and announced, and play continues.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is lower than the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0706-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel; 1–2
  pointers) and the touch-down scene snapshot into Bessel Fountain actions, camera changes, selection, a pending step,
  a preview and feedback, with no screen, on the shared twist-control flow `TwistControlGesture` in VisualCore.
- **FR-R03G0706-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. Emitters are split into their mode and level dials by the hit height (below b + 0.12: mode); the
  crowns part is split into crowns and the lids part into slabs by the hit point's distance from the axis; the water
  gives its nearest ring. The nearest hit in depth wins; with no surface hit, the shared screen fallback picks an
  emitter (its mode dial), a crown or a slab within the shared minimum touch radius (22 points).
- **FR-R03G0706-003**: A drag from a steppable dial MUST twist it (mode: the shared ring twist about world −y through
  the mode-bead circle, with the shared screen +x fallback; level: screen +x), clamp ±1. While twisting, the
  preview MUST show, at the drawing's current tier, `BesselFountainPlay.stepped(level, setting:, slot:, dial:,
  direction: k)` for a pending k = ±1 that the rules accept, and the shown setting for k = 0 or a refused k. On
  release with an accepted k ≠ 0, exactly one `.step(slot:dial:direction: k, control: "slot.<s>.<dial>", tick:)`
  MUST be sent through `SteppedCommit`; nothing otherwise.
- **FR-R03G0706-004**: A tap on an emitter MUST select the dial under the touch and announce the slot's reading:
  "Slot s + 1", its kind ("fixed", "level only" or "mode and level"), "mode m, k of M" and "level ℓ of ±L" (signed,
  "level 0" at rest); a tap on a crown MUST select it and announce "Crown at ring k: needs <low> to <high>, height <h>,
  reached" (or "not reached"); a tap on a lid MUST select its slab and announce "Lid over rings a to b: ceiling <c>,
  clear" (or "touched at ring k"); a tap on the water MUST announce "Ring k: height <h>" without selecting; a tap on
  the pump MUST announce "Pump n of P in use". Heights are spoken in height units ÷ 1,024 with two decimals. Readings
  MUST send no action and MUST agree with `judge` at the shown setting.
- **FR-R03G0706-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0706-006**: Selection MUST be a single dial, a single crown, a single slab, or none. Tapping empty space
  clears it and any pending step. The drawing MUST show the selected dial's beads (or a level-0 level dial's stand),
  the selected crown and the selected slab with the shared `SelectionHighlight` and highlight uniforms; the look rules
  of R03-G07-05 are kept, and a frame with no selection and nothing pending is bit-identical to the R03-G07-05
  picture. Selection, the pending step and the camera are never persisted.
- **FR-R03G0706-007**: A keyboard map MUST provide:
  - Tab and Shift-Tab: next or previous slot (wrapping); C and Shift-C: next or previous crown; L and Shift-L: next or
    previous slab (level order, wrapping);
  - → and ←: mode step +1 or −1 of the selected slot; ↑ and ↓: level step +1 or −1 (a locked dial, the limit or a
    full pump gives the cue and text of FR-R03G0706-009 and sends nothing);
  - Escape: clear the selection; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check (commit); 0: reset view.
  With nothing selected, Tab selects slot 1 and Shift-Tab the last slot, C and L the first crown or slab and their
  Shift forms the last; arrows with no slot selected send nothing and announce "Select a slot first". The keyboard
  path MUST produce the same actions as touch for the same intent.
- **FR-R03G0706-008**: Accessibility MUST expose, per slot, one element for its mode dial and one for its level dial
  (a fixed slot one static element), one element per crown, one per slab, one for the pump, plus the shared "Reset
  view" when the camera has moved:
  - **Dial label:** "Slot s + 1 mode" or "Slot s + 1 level". **Value:** the slot's reading without the label.
    **Adjust** (steppable dials): increment +1, decrement −1. **Custom actions:** Undo, Redo, Restart, Check.
  - **Locked dials:** the same label and value; an adjustment gives the cue and text of User Story 2.
  - **Crown, slab and pump labels:** "Crown at ring k", "Lid over rings a to b", "Pump". **Value:** their readings;
    static.
  Element frames MUST come from the shared projection of the part bounds (a crown's and slab's from their own coded
  vertices); hidden parts give hidden elements.
- **FR-R03G0706-009**: Every refused action MUST surface its `FountainCue` and the announcement text of the fixed
  table, and MUST leave the play state unchanged. The interaction MUST never retry a refused action. `staleTick` is a
  caller timing fault: its cue is `none` and nothing is announced. A blocked drag or adjustment on a locked dial, and a
  pending step that `stepped` refuses (`levelLimit`, `pumpOverrun`), surface the same cue and text as the rules'
  refusal without sending an action.
- **FR-R03G0706-010**: The same intent MUST cost the same moves whatever the input method: one move per step; no move
  for selection, readings, preview, camera, a blocked drag, a refused pending step or a cancelled sweep.
- **FR-R03G0706-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G07-02, on the host and on both simulator runtimes.
- **FR-R03G0706-012**: Every piece Bessel Fountain's interaction would copy from an earlier game (found by the plan's
  copy check) MUST live in VisualCore (`Packages/VisualCore` pure; `Packages/VisualCoreRendering` for GPU and UIKit),
  with `///` docs, an API baseline update and host tests, adopted by the earlier games with their pinned transcript
  digests unchanged, and the reference regression MUST pass. Real GL stills of a dial highlight, a crown highlight and a
  pending-step preview MUST be captured offscreen on both simulator runtimes for three levels and stored as PNG evidence
  with their SHA-256; these are renderer output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (or screen x) per step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g07.input` through the shared settings check. Fixed values, not
settings: the camera rate (π/600 rad per point), the step clamp ±1, the dial split height b + 0.12, the highlighted
cap 0.40, and the shared recognizers' drag start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Twist-control flow** (VisualCore, `TwistControlGesture<Control>`, reused unchanged).
- **FountainControl** (proposal): one dial, a slot and `FountainDial` (mode or level); its control id is the rules'
  `controlID(slot:dial:)`.
- **FountainPick**: what a point picks — a dial, a crown, a slab, a ring of the water, the pump, the rim or nothing.
- **Fountain interaction state**: the gesture's phase plus the touch-down snapshot, the selection (dial, crown or slab)
  and the pending step (dial and count).
- **Fountain interaction output**: the actions to apply, the camera, selection, preview setting, feedback cues and
  announcements.
- **Fountain key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0706-001**: 16 of 16 scripted touch transcripts (4 levels bf-001, bf-021, bf-041, bf-081 × mode sweep +1,
  level sweep −1, long sweep (still one step), sweep returned to 0) give exactly the expected action lists and final
  fingerprints on the host and on both simulator runtimes.
- **SC-R03G0706-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part, dial, crown or slab the CPU
  ray test names (nearest in depth); no touch on a crown, a lid, the water, the rim, the pump or empty space produces
  an action.
- **SC-R03G0706-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0706-004**: Parity: keyboard and accessibility transcripts for the same intents as SC-001 produce identical
  action lists and move counts (16 of 16 each); each dial, crown, slab and the pump has one accessibility element with
  the stated label, value and actions, and every crown and slab reading's state word equals the judgement and the
  drawn state uniforms.
- **SC-R03G0706-005**: Every refusal in a transcript of 13 cases (one per `FountainRejectReason` plus the blocked drags
  on a fixed slot and on an amplitude slot's mode dial) surfaces its cue and the table's announcement (none for
  `staleTick`) and leaves the fingerprint unchanged (13 of 13); `levelLimit` and `pumpOverrun` are reached both by a
  release and by a key press, with no action sent.
- **SC-R03G0706-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. The earlier twist-control consumers'
  pinned transcript digests are unchanged after they adopt any lifted piece.
- **SC-R03G0706-007**: The highlight keeps the selected beads, crown and slab within 15° of their role hue in the
  shading twin, raises their encoded luminance by at least 0.05 over the unselected part in the still, matches the GPU
  within 2/255, leaves the five R03-G07-05 lit stills byte-identical with nothing selected, and the R03-G07-05 caps and
  glow rules still pass.
- **SC-R03G0706-008**: Stills of a dial selection, a crown selection and a pending-step preview for 3 levels (bf-001,
  bf-041, bf-081) are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per
  channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 lit fragments, with no extension;
  highlighted parts match their CPU twin within 2/255 on both runtimes (as R03-G07-05).
- **Memory.** The interaction keeps one snapshot reference, one twist flow and one orbit (under 1 MB). A preview
  change rebuilds at most the fountain, one emitter and the pump, coalesced to one rebuild per frame.
- **Performance.** At most one pick per touch-down (at most 9 pickables) and O(1) other work per moved event, plus one
  `stepped` and one `judge` per change of the pending count. Latency and feel are measured only on devices after
  ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G07-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeSlot` shakes the emitter for 0.25 s,
  `lockSlot` shows a lock mark over the plinth for 0.5 s, with Reduce Motion the shake is omitted and the lock mark
  is shown without fading; `flashPump` pulses the pump tiles and `flashBudget` the move counter once for 0.5 s, with
  Reduce Motion as a static highlight for 0.5 s) and announces the reason. It never
  changes state locally. The texts are the fixed table of the Clarifications (shared `SceneAnnouncements` wherever one
  fits).
- **UI.**
  - The pending-step preview is drawn as the fountain at the previewed setting, emitter beads, heights, crowns, lids
    and pump included.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers; at most 4 slots (8 dials), 17 crowns, 8 slabs and the rules' limits (R03-G07-01);
  one action per gesture, key press or adjustment.

## Counterexamples (real cases the interaction must catch)

1. **Crown in front of the water.** In the authored view a crown sleeve over an inner ring stands in front of the
   water sheet behind it. A screen-space nearest-centre pick chooses the water and reads a ring; the depth pick must
   choose the crown and read it (SC-002).
2. **The dial under the release.** A sweep that begins on an emitter's column and drifts down over its plinth must step
   the level dial taken at touch-down, not the mode dial under the finger at release (SC-001).
3. **One move per step of a long sweep.** If each step passed by a long sweep sent its own action, one gesture would
   spend several moves — and, on the level dial, run into the limit or the pump unseen. The clamp ±1 makes one
   gesture at most one step (SC-001 "long sweep").

## Impossible states

- An action sent from a sweep whose pending count was 0 at release.
- Two actions from one gesture, key press or adjustment.
- A step action for a locked dial, or one that `stepped` refuses, sent by the interaction.
- A reading that sends an action or disagrees with the drawn state or the judgement.
- A camera change that alters the fingerprint.
- A preview of a setting the rules could not reach (every preview is `stepped` of the shown setting).
- An accessibility element for a part or dial the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the R03-F08 adapters, the R03-F06 picker, the gesture
arbiter, R03-G02-06's kit, R03-G03-06's twist-control flow, R03-G04-06's stepped commit or R03-G06-06's lifts; if it
adds a second action set beside R03-G07-01's or a second step rule beside `stepped`; or if it writes inside the game a
piece an earlier game already holds (it lifts that piece instead). It only maps inputs onto them.

## Exit gates

- Host tests: any lifted shared piece, the controller, keyboard and accessibility transcripts, dial, crown, slab, water
  and pump readings, picking fixtures, input refusals, and the earlier twist-control consumers' unchanged transcript
  digests.
- Simulator tests on iOS 27.2 and 26.5: Bessel Fountain's adapter (touch bridging, key commands, accessibility
  elements), the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks) when VisualCore changes, API baseline, docs and script tests;
  converge until nothing is appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's action
  list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the simulator run
  log; later, signed device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files (not yet built)

- Shared (proposal): the lifts L1–L9 of research D8 with tests, in `Packages/VisualCore` (VisualCoreScenes) and
  `Packages/VisualCoreRendering` (`HighlightUniforms`, `vc/highlight.glsl`, VisualCoreUI `SceneInteractionView`).
- `BesselFountain/Scene/BesselFountainInteraction.swift`: the controller on the shared flow, selection and pending
  step.
- `BesselFountain/Scene/BesselFountainInputMap.swift`: the keyboard map, accessibility commands, refusal and reading
  texts and input settings.
- `BesselFountain/Scene/BesselFountainPicking.swift`: pickables from a snapshot, the dial split, the crown, slab and
  ring split, the twist ring per mode dial.
- `BesselFountain/SceneTests/BesselFountainInteractionTests.swift`: host transcripts.
- `BesselFountain/Experience/BesselFountainInputView.swift`: the thin adapter over the shared input-view body.
- `BesselFountain/ExperienceTests/BesselFountainInputTests.swift`: simulator adapter tests, highlight parity and
  stills.
- Edits:
  - `FountainShading.swift`, `BesselFountainShaders.swift` and `BesselFountainLitDrawing.swift`: the highlight and the
    preview setting;
  - any earlier game whose copy a lift replaces (plan §Project Structure);
  - `Package.swift`: dependencies; `docs/api` baseline when VisualCore changes.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Slots, crowns' rings, lids and pump tiles are numbered in texts as stated (slots and lids from 1, rings by their own
  index 0 … R as the level does); actions use the 0-based level indices.
- The replay digest of R03-G07-02 is the Core's existing digest of an action list; the interaction adds none of its
  own.
- The rules' own `describe` texts are not spoken; the interaction's fixed table is.
- Colour is never the only carrier: mode by bead count, level by bead count and shape (sphere or disc), crown and lid
  states by words in every reading.
