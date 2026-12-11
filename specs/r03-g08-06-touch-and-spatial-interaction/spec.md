# Feature Specification: R03-G08-06 — Phase Prism: Touch and spatial interaction

**Feature Branch**: `r03-g08-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-10

**Status**: Draft

**Ledger gate**: R03-G08-06 (migration ledger, game feature of experience R03-G08) · FR-R03G0806-###,
SC-R03G0806-###, T-R03G0806-###

**Input**: the archived R03-G08-06 `/speckit-specify` prompt (round3.md, R03-G08 section) with the canonical
overrides of the invocation. Product intent: "Route coherent light packets through wave-splitting chambers." Hero art:
interference beads light up along crystal facets; analytic oscillators, Fourier curve meshes, interference heightfields
and emissive colour. Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive
alternatives." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases (in this game: quarter-turn
phases of coherent packets and integer harmonics, exact intensities n ÷ 4^k); solver basis: bounded integer enumeration
with an exact judgement.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Phase Prism targets of
  `Packages/ExperiencesRound03` (experience R03-G08), and shared sources to `Packages/VisualCore` only where a piece is
  lifted. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G08, and the experience presenter is not part of this feature. The experience is
  premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces already
  in VisualCore (source read 2026-12-10):
  - the bounded orbit camera, `CameraGestureMap.standard`, `GestureDeclaration.sceneDefaults` and the HUD scale;
  - the scene picker with exact mesh hits, the nearest hit in depth and `ScenePicker.touchPick(touch:viewport:camera:
    among:…)` with its screen fallback;
  - the twist-control flow `TwistControlGesture` / `TwistTarget` (a Phase Prism move is one step of one dial — a
    chamber's phase or a packet's harmonic — exactly the stepped twist that flow carries), `TwistControlSession`,
    `TwistTouchHandling` and `TwistGestureOutput.startsTwist(at:)`;
  - `RingTwist` (its camera form and `usable(at:touchRadius:)`), `SteppedCommit` (`resolve`, `wrap`, `unitStep`),
    `SceneInputRanges`, `SceneNearest`, `SceneSelectionCycle`, `SceneHitSplit`, `SelectionHighlight`, `MeshSelection`,
    `SceneKeyInput`, `SceneKeyModifiers`, `SceneAnnouncements` (with `levelEnded(failed:)`, `signed`, `decimal`) and
    `SceneInputTestKit`;
  - in VisualCoreRendering, the highlight uniforms with `vc/highlight.glsl` and VisualCoreUI's `SceneInteractionView`.
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).** Phase Prism is the sixth twist-control consumer and the fourth lit game
  with a highlight. Whatever its interaction would otherwise copy from an earlier game is lifted into VisualCore first
  and adopted by the earlier games with their pinned transcript digests unchanged. The plan's copy check names the lifts
  (proposals until built); with none found, no shared code changes.
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G08-04 (pass 2026-12-10): `PhasePrismSceneCompiler` and `PrismSceneCache` (y up, centred on the origin; lane l
    at x = l − (lanes − 1) ÷ 2; facet row k at y = 0.90 (layers ÷ 2 − k); a chamber of layer k halfway between rows
    k − 1 and k on the back plane z = −0.80 with its hub at z + 0.16 and a pointer of length 0.16 pointing up, right,
    down or left for dial 0, 1, 2, 3; packet p at z = 0.44 (p − (P − 1) ÷ 2); source p an emitter sphere with harmonic
    marks and, when adjustable, a collar; light p one sphere per lit facet of radius 0.05 + 0.11 √n ÷ 2^k; one rings
    part with a band per target bead, one cages part with four bars per trap, one frame part of lane guides), the
    records (chambers, lights, rings, cages, the judgement line), bounds and pinned scene digests.
  - R03-G08-05 (pass 2026-12-10): the lit drawing (`PhasePrismLitDrawing`, `PrismLookTable` with four tiers, emissive
    beads by exact intensity with a shimmer, gold full and dim rings, red lit cages, thin-film glass chambers by dial,
    five palette backdrops, the glow with Reduce Flashing), `PrismPartCodes` (light p code f + 1 per lit facet at scale
    64; rings code r + 1 at 32; cages code t + 1 at 16; chamber codes 0 body, 1 arm marks, 2 hub or lock, 3 pointer at
    8; source codes 0 emitter, 1 harmonic marks, 2 collar at 8), the CPU twin `PrismShading` with GLSL parity,
    `PrismStateUniforms`, a pinned look digest and five lit stills (pp-001, pp-021, pp-041, pp-061, pp-081) on iOS
    27.2 and 26.5.
- **Rules reused unchanged (R03-G08-01):** `PhasePrismPlay.apply(_:)` with the normalized actions
  `phase(chamber:direction:tick:)` (control `chamber.<i>`), `harmonic(packet:direction:tick:)` (control
  `harmonic.<p>`), `undo`, `redo`, `restart` and `commit`; typed refusals (`PrismRejectReason`: levelEnded, staleTick,
  unknownControl, badDirection, fixedChamber, harmonicLocked, budgetExhausted, nothingToUndo, nothingToRedo;
  `PrismCue`: `shakeDial`, `lockDial`, `flashBudget`, `none`); `PhasePrismCrystal.stepped(_:_:variable:direction:)`
  (the one place for the phase wrap on the ring of 4 and the cyclic harmonic step over the sorted allowed list); the
  judgement `PrismJudgement` (solved, beadDim, trapLit, impossible), `readout(_:_:packet:)` and the state fingerprint.
  A dial step costs one move; undo, redo, restart and commit are free. A commit that does not solve gives
  `failedCommit(judgement)` and changes nothing else; solved and impossible end play.

## Product meaning

A crystal of glass chambers splits coherent light packets across lanes, layer by layer. Each adjustable chamber has a
phase dial whose pointer shows a quarter turn; each source with more than one allowed harmonic has a harmonic dial
shown by its marks. Beads light up on the facets with exact intensities; target rings want full light, trap cages want
none. This feature makes the dials physical: put a finger on a chamber and sweep it round its hub, and the pointer turns
a quarter while every bead below re-lights to the new interference; put a finger on a source and sweep sideways, and
it shows its next harmonic. Let go and the step is applied for one move. A tap on a bead, a ring or a cage reads it
out: which packet, how much light, what it needs. The same moves are possible without touch: a hardware keyboard and
VoiceOver reach every chamber, source, ring and cage, undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G08-01. The same action list
gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-10

- Q: How does a phase dial twist, how far does one gesture step it, and which way is +1? (source read 2026-12-10:
  `TwistControlGesture.swift`, `SteppedControls.swift` `RingTwist.usable(at:touchRadius:)`, `SteppedCommit.swift`)
  → A: each steppable dial is a `TwistTarget.control(control, twist:, limit: 1)`. A chamber's phase dial twists with
  the shared `RingTwist` camera form about world (0, 0, −1) centred on its hub (z −0.64) with radius 0.16, the
  pointer's circle, so a finger moving clockwise round the hub as seen from the front gives +1 (dials 0 … 3 point up,
  right, down, left). When `usable(at:touchRadius:)` gives nil (the circle is smaller on screen than the touch radius
  or edge-on), the shared rule reads screen +x travel: a sweep to the right is +1. A source's harmonic dial has no
  ring (twist nil): screen +x, right is +1 (the next allowed harmonic). The clamp ±1 makes any sweep a pending count of
  −1, 0 or +1; on release `SteppedCommit.unitStep(current:count:places:)` gives the direction (current the dial 0 … 3
  and places 4 for a phase; current the harmonic's index in its allowed list and places its length 2 … 4 for a
  harmonic), and exactly one action is sent for ±1, nothing for nil. A fixed chamber or a one-harmonic source is
  `.control(control, twist: nil, limit: 0)`: a tap selects and reads it, a drag reports `.blocked` once and orbits.
  Rejected: one action per step of a long sweep (counterexample 3); a vertical drag for the harmonic (the shared flow
  has no axis-drag target; a new one is a shared change without a failing test).
- Q: How are the merged rings, cages and light parts split into single rings, traps and facets? (source read
  2026-12-10: `SceneNearest.swift`, `PhasePrismSceneCompiler.swift` world mapping) → A: by the hit point and the
  records, through the shared `SceneNearest.index(of:among:)` (ties to the lower index): a ring is the target bead
  (packet then bead order) whose centre (x_l, y_k, z_p) is nearest the hit point; a cage is the trap whose centre
  (x_l, y_k, 0) is nearest the hit point with z set to 0 (the bars surround every packet); a facet of light p is the
  lit facet (numerator above 0, row-major) whose centre is nearest. The screen fallback (no surface hit within the
  touch radius) uses the same rule at the fallback part's nearest point. Chambers and sources are one part each and
  need no split. A ring reading's state word is the record's `full`; a cage's is the record's `lit` with its first
  lighting `packet`. Rejected: splitting the R03-G08-04 parts (it changes the scene digests); a game-local nearest
  rule (the shared one exists).
- Q: At which quality tier is the preview compiled and what is rebuilt? (source read 2026-12-10:
  `PhasePrismSceneCompiler.swift` `PrismSceneCache.snapshot(setting:tier:)`, `PhasePrismLitDrawing.swift`
  `update(setting:)`) → A: the preview setting is `PhasePrismCrystal.stepped` of the shown setting, compiled through the
  drawing's `PrismSceneCache` at the tier the drawing is showing (the governor's current tier) and handed to the
  drawing's existing `update(setting:)`; the cache keeps chamber parts per (row, chamber, dial) and source parts per
  (row, packet, harmonic), so a preview change builds at most the stepped chamber or source part and the light, rings
  and cages parts, coalesced to one rebuild per frame. A tier change during a gesture recompiles the preview at the new
  tier. Rejected: always tier 0 (a denser mesh than the frame on a lowered tier); turning the pointer by a model matrix
  (the compiler draws identity-model world meshes).
- Q: How is a selection highlighted, given rings and cages are merged parts? (source read 2026-12-10:
  `SelectionHighlight.swift` `strength(for:)`, `covered(strength:want:code:)`; `PrismPartCodes.swift`) → A: a selected
  chamber or source highlights its whole part (`strength(for:)`, one part per dial); a selected ring highlights its
  code r + 1 in the rings part (scale 32) and a selected cage its code t + 1 in the cages part (scale 16), both
  through `covered(strength:want:code:)`. The highlight is the shared uniform per part draw added to `PrismShading` and
  the lit fragments through `vc/highlight.glsl`; with nothing selected the strength is 0 and the five R03-G08-05 lit
  stills stay byte-identical (SC-R03G0806-007). When the lit drawing has fallen back to the unlit drawing, no highlight
  is drawn. Rejected: highlighting the whole rings or cages part (it does not say which); a new code range rule (one
  code per ring and cage suffices).
- Q: Which timings, caps and persistence apply, down to the smallest device (D3)? → A: exactly the shared timings
  through `TwistControlGesture` (drag start 10 points, double tap 0.3 s, π/600 rad per point, the input settings' step
  travel and touch radius); time reaches the flow only through `time(now:)`, so transcripts are clock-free, and no
  Phase Prism-only constant is added except the phase ring (hub centre, radius 0.16, axis −z). One pick per touch-down
  over at most 33 pickables (1 frame, 24 chambers, 3 sources, 3 lights, 1 rings, 1 cages). Nothing is persisted:
  selection, a pending step and the camera live only for the session; a resumed level opens at the authored view with
  nothing selected (persistence of play is R03-G08-08's). Rejected: storing the camera per level (not in the save
  schema; a schema change belongs to the save feature).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sweep a dial (Priority: P1)

The player touches an adjustable chamber and sweeps round its hub, or touches an adjustable source and sweeps
sideways. Once the sweep passes half a step, the dial shows its next value and the light of every packet below
re-lights to it, rings and cages showing whether they would be met. On release, exactly one step action is applied.

**Why this priority**: stepping a dial is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level and an adjustable chamber i, **When** the finger goes down on it and sweeps clockwise
   round its hub past the drag threshold and half a step of travel, **Then** the pending count is +1 and the preview
   shows `stepped(level, setting, variable: .chamber(i), direction: +1)` with its beads, rings and cages; no action is
   sent before release.
2. **Given** that sweep, **When** the finger lifts, **Then** exactly one action `.phase(chamber: i, direction: +1,
   tick:)` is sent at the current tick, one move is spent and the preview ends.
3. **Given** a touch on an adjustable source p, **When** it sweeps left past half a step and lifts, **Then** exactly
   one `.harmonic(packet: p, direction: −1, tick:)` is sent.
4. **Given** a sweep that went on past several steps, **When** the finger lifts, **Then** still exactly one step of
   ±1 is sent; a sweep brought back to 0 sends nothing and spends nothing.
5. **Given** a sweep that began on chamber i and drifted over chamber j, **When** the finger lifts, **Then** the step
   is for chamber i, taken at touch-down.

---

### User Story 2 - Locked dials answer instead of moving (Priority: P1)

The player tries to turn a fixed chamber (one with a lock instead of a hub) or to change the harmonic of a source with
one allowed harmonic. Nothing moves; the dial shows why.

**Why this priority**: fixed chambers and locked harmonics are part of each puzzle; a player must learn why a dial
refuses, or the level reads as broken.

**Independent test**: host transcripts of these drags give no action, the cue, the announcement and an unchanged
fingerprint.

**Acceptance Scenarios**:

1. **Given** a fixed chamber, **When** it is dragged, **Then** no action is sent, `lockDial` and "Chamber i + 1 is
   fixed" are given once, and the drag orbits the camera.
2. **Given** a source with one allowed harmonic, **When** it is dragged, **Then** no action is sent, `lockDial` and
   "Packet p + 1 has one harmonic" are given once, and the drag orbits.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap on a chamber or a source selects its dial and reads it; a tap on a target ring or a trap cage selects and reads
it; a tap on a light bead reads that facet's light. Where beads of several packets, rings, cages and chambers overlap
in the picture, the touch picks the part nearest the viewer under the finger. A drag from a bead, a ring, a cage, a
guide or empty space orbits the camera within limits; a pinch zooms within limits; a double tap on empty space or
"Reset view" returns to the authored view.

**Why this priority**: the beads, rings and cages carry the puzzle; reading them exactly, and seeing the crystal from
every side, is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** three packets sharing a facet in the authored view, **When** the touch lands on the front bead, **Then**
   the front packet's light at that facet is read ("Packet 3 amber, layer 2, lane 1: 9 of 16"); no action is sent and
   the beads behind are not read.
2. **Given** a drag from empty space, **When** it moves, **Then** yaw and pitch change at π/600 rad per point within
   the orbit limits; a pinch changes the distance within its limits; a double tap on empty space restores the
   authored view exactly; the play fingerprint never changes.
3. **Given** any selection, **When** empty space is tapped, **Then** the selection clears.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every chamber, source, ring and cage, steps
dials, and uses undo, redo, restart, check and reset view, with the same actions and move costs as touch.

**Why this priority**: the app's accessibility promise; every experience must be fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the
same action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected adjustable chamber or source, **When** → (or ←) is pressed, **Then** one step +1 (or −1) of
   that dial is sent; one move is spent and the dial's reading is announced.
2. **Given** VoiceOver on a dial's element, **When** the user swipes up (or down), **Then** the same step as the
   keyboard is sent; on a locked dial the adjustment gives the cue and text of User Story 2 and sends nothing.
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
4. **Given** a solved or impossible level, **When** a dial is swept, **Then** nothing is pending and the level-ended
   text is announced once per gesture.

---

### Edge Cases

- **Second finger during a sweep.** The pending step is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **Sweep back to the start.** A pending count that returns to 0 before release sends nothing.
- **Phase wrap.** A chamber at dial 3 stepped +1 shows dial 0 (the rules' wrap); the preview shows it.
- **Harmonic wrap.** A source at its largest allowed harmonic stepped +1 shows its smallest (the rules' cyclic step).
- **Which ring.** The rings are one part; the ring is the one whose bead centre is nearest the hit point (ties: the
  lower ring index, packet then bead order).
- **Which cage.** The cages are one part; the cage is the trap whose facet centre (x_l, y_k) is nearest the hit
  point's (x, y) (ties: the lower trap index).
- **Which light.** A light part is one packet's beads; the facet is the lit facet whose centre is nearest the hit point
  (ties: the lower facet index).
- **A dark facet.** It has no bead and is not pickable; its light is read through the ring or cage that stands there, or
  by keyboard, VoiceOver or orbiting.
- **The frame.** A tap on a lane guide does nothing; a drag on it orbits.
- **A failed commit.** A commit that did not solve leaves the play open with `failedCommit`; steps and checks stay
  allowed.
- **Selection of a part the next level does not have.** The selection clears on the next level.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn; the preview still shows the previewed setting, the
  selection is still shown by the accessibility value and announced, and play continues.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is not above the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0806-001**: A pure, host-testable gesture controller MUST turn pointer events (down, move, up, cancel; 1–2
  pointers) and the touch-down scene snapshot into Phase Prism actions, camera changes, selection, a pending step, a
  preview and feedback, with no screen, on the shared twist-control flow `TwistControlGesture` in VisualCore.
- **FR-R03G0806-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. A chamber part gives its phase dial; a source part its harmonic dial; the rings part is split
  into rings, the cages part into traps and a light part into facets by the nearest centre (Edge Cases). The nearest
  hit in depth wins; with no surface hit, the shared screen fallback picks a chamber, a source, a ring or a cage within
  the shared minimum touch radius (22 points).
- **FR-R03G0806-003**: A drag from a steppable dial MUST twist it (phase: the shared ring twist about world −z through
  the pointer circle — centre the hub, radius 0.16 — so that clockwise as seen from the front is +1, with the shared
  screen +x fallback; harmonic: screen +x), clamp ±1. While twisting, the preview MUST show, at the drawing's current
  tier, `PhasePrismCrystal.stepped(level, setting, variable:, direction: k)` for a pending k = ±1, and the shown
  setting for k = 0. On release with k ≠ 0, exactly one `.phase(chamber:direction: k, tick:)` or
  `.harmonic(packet:direction: k, tick:)` MUST be sent through `SteppedCommit`; nothing otherwise.
- **FR-R03G0806-004**: A tap MUST select and announce, sending no action and agreeing with `PhasePrismCrystal` at the
  shown setting:
  - a chamber: "Chamber i + 1, layer k, lanes a and a + 1", its kind ("fixed" or "adjustable"), "arm m" and "pointer
    <up|right|down|left>, d of 4";
  - a source: "Packet p + 1 <colour>, lane l", "harmonic h" and, when adjustable, "k of n" (else "fixed");
  - a ring: "Bead for packet p + 1 at layer k, lane l: needs full, has n of 4^k, lit" (or "dim");
  - a cage: "Trap at layer k, lane l: dark" (or "lit by packet p + 1, n of 4^k", the first packet in order that lights
    it);
  - a light bead (read, not selected): "Packet p + 1 <colour>, layer k, lane l: n of 4^k".
  Intensities are spoken as exact fractions "n of 4^k" with 4^k written out ("9 of 16"); full light is "full".
- **FR-R03G0806-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0806-006**: Selection MUST be a single dial (chamber or source), a single ring, a single cage, or none.
  Tapping empty space clears it and any pending step. The drawing MUST show the selected chamber or source (its whole
  part), the selected ring (its code) and the selected cage (its code) with the shared `SelectionHighlight` and
  highlight uniforms; the look rules of R03-G08-05 are kept, and a frame with no selection and nothing pending is
  bit-identical to the R03-G08-05 picture. Selection, the pending step and the camera are never persisted.
- **FR-R03G0806-007**: A keyboard map MUST provide:
  - Tab and Shift-Tab: next or previous chamber (index order, wrapping); P and Shift-P: next or previous source; B and
    Shift-B: next or previous ring; T and Shift-T: next or previous cage;
  - → and ←: step +1 or −1 of the selected chamber or source (a locked dial gives the cue and text of
    FR-R03G0806-009 and sends nothing);
  - Escape: clear the selection; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check (commit); 0: reset view.
  With nothing selected, each forward key selects the first item of its kind and each Shift form the last; arrows with
  no dial selected send nothing and announce "Select a chamber or a source first". The keyboard path MUST produce the
  same actions as touch for the same intent.
- **FR-R03G0806-008**: Accessibility MUST expose one element per chamber, one per source, one per ring, one per cage,
  plus the shared "Reset view" when the camera has moved:
  - **Dial label:** "Chamber i + 1" or "Packet p + 1". **Value:** the reading without the label. **Adjust**
    (steppable dials): increment +1, decrement −1. **Custom actions:** Undo, Redo, Restart, Check.
  - **Locked dials:** the same label and value; an adjustment gives the cue and text of User Story 2.
  - **Ring and cage labels:** "Bead for packet p + 1 at layer k, lane l", "Trap at layer k, lane l". **Value:** their
    readings; static.
  Element frames MUST come from the shared projection of the part bounds (a ring's and a cage's from their own coded
  vertices); hidden parts give hidden elements.
- **FR-R03G0806-009**: Every refused action MUST surface its `PrismCue` and the announcement text of the fixed table
  (§Replay, invalid actions, UI and limits), and MUST leave the play state unchanged. The interaction MUST never retry a
  refused action. `staleTick` is a caller timing fault: its cue is `none` and nothing is announced. A blocked drag or
  adjustment on a locked dial surfaces the same cue and text as the rules' refusal without sending an action.
- **FR-R03G0806-010**: The same intent MUST cost the same moves whatever the input method: one move per step; no move
  for selection, readings, preview, camera, a blocked drag or a cancelled sweep.
- **FR-R03G0806-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G08-02, on the host and on both simulator runtimes.
- **FR-R03G0806-012**: Every piece Phase Prism's interaction would copy from an earlier game (found by the plan's copy
  check) MUST live in VisualCore (`Packages/VisualCore` pure; `Packages/VisualCoreRendering` for GPU and UIKit), with
  `///` docs, an API baseline update and host tests, adopted by the earlier games with their pinned transcript digests
  unchanged, and the reference regression MUST pass when VisualCore changes. Real GL stills of a dial highlight, a
  ring highlight and a pending-step preview MUST be captured offscreen on both simulator runtimes for three levels and
  stored as PNG evidence with their SHA-256; these are renderer output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (or screen x) per step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g08.input` through the shared settings check. Fixed values, not
settings: the camera rate (π/600 rad per point), the step clamp ±1, the phase ring (hub centre, radius 0.16, axis −z),
the highlighted cap (the shared one), and the shared recognizers' drag start (10 points) and double-tap interval
(0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Twist-control flow** (VisualCore, `TwistControlGesture<Control>`, reused unchanged).
- **PrismControl** (proposal): one dial, the rules' `PrismVariable` (`.chamber(i)` or `.harmonic(packet: p)`); its
  control id is the action's `control` (`chamber.<i>`, `harmonic.<p>`).
- **PrismPick**: what a point picks — a dial, a ring, a cage, a facet of a light, the frame or nothing.
- **Prism interaction state**: the gesture's phase plus the touch-down snapshot, the selection (dial, ring or cage) and
  the pending step (dial and count).
- **Prism interaction output**: the actions to apply, the camera, selection, preview setting, feedback cues and
  announcements.
- **Prism key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0806-001**: 16 of 16 scripted touch transcripts (4 levels pp-001, pp-021, pp-041, pp-081 × phase sweep +1,
  long phase sweep (still one step), sweep returned to 0, and a harmonic sweep −1 on pp-041 and pp-081 or a phase sweep
  −1 on pp-001 and pp-021, which have no adjustable source) give exactly the expected action lists and final
  fingerprints on the host and on both simulator runtimes.
- **SC-R03G0806-002**: Depth picking: on 3 levels, 100 % of 64 fixture points pick the part, dial, ring, cage or facet
  the CPU ray test names (nearest in depth); no touch on a bead, a ring, a cage, a guide or empty space produces an
  action.
- **SC-R03G0806-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0806-004**: Parity: keyboard and accessibility transcripts for the same intents as SC-001 produce identical
  action lists and move counts (16 of 16 each); each chamber, source, ring and cage has one accessibility element with
  the stated label, value and actions, and every ring and cage reading's state word equals the judgement and the drawn
  state uniforms on the five fixture levels.
- **SC-R03G0806-005**: Every refusal in a transcript of 11 cases (one per `PrismRejectReason` plus the blocked drags
  on a fixed chamber and on a locked source) surfaces its cue and the table's announcement (none for `staleTick`) and
  leaves the fingerprint unchanged (11 of 11).
- **SC-R03G0806-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest; the digest of the fixture transcripts is pinned. The earlier twist-control consumers'
  pinned transcript digests are unchanged after they adopt any lifted piece.
- **SC-R03G0806-007**: The highlight keeps the selected chamber, source, ring and cage within 15° of their role hue in
  the shading twin, raises their encoded luminance by at least 0.05 over the unselected part in the still, matches the
  GPU within 2/255, leaves the five R03-G08-05 lit stills byte-identical with nothing selected, and the R03-G08-05 caps
  and glow rules still pass.
- **SC-R03G0806-008**: Stills of a dial selection, a ring selection and a pending-step preview for 3 levels (pp-001,
  pp-041, pp-081) are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per
  channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 lit fragments, with no extension;
  highlighted parts match their CPU twin within 2/255 on both runtimes (as R03-G08-05).
- **Memory.** The interaction keeps one snapshot reference, one twist flow and one orbit (under 1 MB). A preview change
  rebuilds at most the stepped chamber or source part and the light, rings and cages parts, coalesced to one rebuild per
  frame.
- **Performance.** At most one pick per touch-down (at most 1 frame, 24 chambers, 3 sources, 3 lights, 1 rings and 1
  cages part: 33 pickables, within the shared picker's 4,096) and O(1) other work per moved event, plus one `stepped`
  and one `judge` per change of the pending count. Latency and feel are measured only on devices after
  ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G08-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue (`shakeDial` shakes the touched dial for
  0.25 s, `lockDial` shows a lock mark over it for 0.5 s; with Reduce Motion the shake is omitted and the lock mark is
  shown without fading; `flashBudget` pulses the move counter once for 0.5 s, with Reduce Motion as a static highlight
  for 0.5 s) and announces the reason. It never changes state locally.
- **Refusal table (proposal; shared `SceneAnnouncements` wherever one fits).** `levelEnded`: the ended-level text
  (`SceneAnnouncements.levelEnded(failed: false)` for a solved play, "No setting solves this crystal" for an impossible
  one); `staleTick`: nothing; `unknownControl`, `badDirection`: `SceneAnnouncements.notPossible`; `fixedChamber`:
  "Chamber i + 1 is fixed"; `harmonicLocked`: "Packet p + 1 has one harmonic"; `budgetExhausted`:
  `SceneAnnouncements.noMovesLeft`; `nothingToUndo`, `nothingToRedo`: the shared texts.
- **After an accepted action (proposal).** After a step, the stepped dial's reading; after undo, redo or restart, the
  selection's reading (nothing with no selection); after a commit, `SceneAnnouncements.solved` when solved, "Not solved
  yet — packet p + 1's bead at layer k, lane l has n of 4^k" for `beadDim`, "Not solved yet — packet p + 1 lights the
  trap at layer k, lane l" for `trapLit`, and "No setting solves this crystal" for `impossible`.
- **UI.**
  - The pending-step preview is drawn as the crystal at the previewed setting: the stepped pointer or harmonic marks,
    and every bead, ring and cage re-lit.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers; at most 24 chambers (8 adjustable), 3 sources, 24 rings and 12 cages (the rules'
  limits, R03-G08-01); one action per gesture, key press or adjustment.

## Counterexamples (real cases the interaction must catch)

1. **Beads of three packets on one facet.** Packets stand at z = −0.44, 0 and 0.44, so in the authored front view the
   front packet's bead at a facet hides the others' at the same (x, y). A screen-space nearest-centre pick chooses any
   of them and reads the wrong packet; the depth pick must read the front packet (SC-002).
2. **The dial under the release.** A sweep that begins on chamber i and drifts over chamber j must step chamber i, taken
   at touch-down, not the chamber under the finger at release (SC-001).
3. **One move per step of a long sweep.** If each quarter turn passed by a long sweep sent its own action, a full turn
   round the hub would send four steps, spend four moves and end on the same pointer. The clamp ±1 makes one gesture at
   most one step (SC-001 "long sweep").

## Impossible states

- An action sent from a sweep whose pending count was 0 at release.
- Two actions from one gesture, key press or adjustment.
- A step action for a fixed chamber or a locked source sent by the interaction.
- A reading that sends an action or disagrees with the drawn state or the judgement.
- A camera change that alters the fingerprint.
- A preview of a setting the rules could not reach (every preview is `stepped` of the shown setting).
- An accessibility element for a part or dial the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the orbit camera, the scene picker, the gesture arbiter,
the twist-control flow, the stepped commit, the ring twist, the highlight or the input view; if it adds a second action
set beside R03-G08-01's or a second step rule beside `stepped`; or if it writes inside the game a piece an earlier game
already holds (it lifts that piece instead). It only maps inputs onto them.

## Exit gates

- Host tests: any lifted shared piece, the controller, keyboard and accessibility transcripts, chamber, source, ring,
  cage and light readings, picking fixtures, input refusals, and the earlier twist-control consumers' unchanged
  transcript digests.
- Simulator tests on iOS 27.2 and 26.5: Phase Prism's adapter (touch bridging, key commands, accessibility elements),
  the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks) when VisualCore changes, API baseline, docs and script tests;
  converge until nothing is appended.
- Evidence types: the exit status of each run-check; independent replay proof (the Core replays each fixture's action
  list to the pinned digest); final render stills (PNG with SHA-256); the source hash (the commit); the simulator run
  log; later, signed device samples after ImplementationLock-100. A ticked Markdown box is never evidence.

## Proposed files (not yet built)

- Shared (proposal; research D8): M1 `TwistControlSession.reframe(framer:viewport:)`, M2 `resetView()` returning
  whether the view had moved, M3 `SceneHistoryCommandMap.command(for:)`, M4 the history key titles, M5
  `VertexCode.bounds(of:codes:scale:)` and M6 `SceneTestGeometry` in the shared input-test kit, with tests, in
  `Packages/VisualCore`; adopted by Bessel Fountain, Gradient Locksmith, Harmonic Archipelago, Prism Symphony, Ripple
  Clockwork, Harmonic Helix and Color Alchemy Spires where their bodies are equal.
- `PhasePrism/Scene/PhasePrismInteraction.swift`: the controller on the shared flow, selection and pending step.
- `PhasePrism/Scene/PhasePrismInputMap.swift`: the keyboard map, accessibility commands, refusal and reading texts and
  input settings.
- `PhasePrism/Scene/PhasePrismPicking.swift`: pickables from a snapshot, the ring, cage and facet split, the twist ring
  per chamber.
- `PhasePrism/SceneTests/PhasePrismInteractionTests.swift`: host transcripts.
- `PhasePrism/Experience/PhasePrismInputView.swift`: the thin adapter over the shared input-view body.
- `PhasePrism/ExperienceTests/PhasePrismInputTests.swift`: simulator adapter tests, highlight parity and stills.
- Edits: `PrismShading.swift`, `PhasePrismShaders.swift` and `PhasePrismLitDrawing.swift` (the highlight and the preview
  setting); any earlier game whose copy a lift replaces; `Package.swift` dependencies; the `docs/api` baseline when
  VisualCore changes.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Chambers, packets and traps are numbered from 1 in texts; layers by their own index 1 … layers and lanes 0 … lanes − 1
  as the level does; actions use the 0-based level indices.
- Packet colours are named by the R03-G08-05 table (packet 0 cyan, 1 magenta, 2 amber).
- The replay digest of R03-G08-02 is the Core's existing digest of an action list; the interaction adds none of its
  own.
- Colour is never the only carrier: a dial's value by pointer direction and mark count, ring and cage states and
  intensities by words in every reading.
