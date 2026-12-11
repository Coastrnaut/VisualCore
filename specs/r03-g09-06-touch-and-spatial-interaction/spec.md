# Feature Specification: R03-G09-06 — Polar Waveglass: Touch and spatial interaction

**Feature Branch**: `r03-g09-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-06 (migration ledger, game feature of experience R03-G09) · FR-R03G0906-###,
SC-R03G0906-###, T-R03G0906-###

**Input**: the archived R03-G09-06 `/speckit-specify` prompt (round3.md line 10074) with the canonical overrides of
the invocation.
- Product intent: "Tune radial and angular wave modes to turn a disk into an iris pattern."
- Hero art: brilliant glasslike polar waves bloom into petal geometry; analytic oscillators, Fourier curve meshes,
  interference heightfields and emissive colour.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases. In this game these are angular harmonic
  lenses: petal count, amplitude and twist in whole 15° steps, summed into a rim of 24 integer spoke radii.
- Solver basis: bounded integer enumeration with an exact judgement.

Canonical overrides:

- **Packaging (ADR-0009).**
  - This feature adds sources to the existing Polar Waveglass targets of `Packages/ExperiencesRound03` (experience
    R03-G09). It adds shared sources to `Packages/VisualCore` only where a piece is lifted.
  - It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience before
    its integration gate X-R03-G09, and the experience presenter is not part of this feature.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls reuse the shared pieces
  already in VisualCore (source read 2026-12-11):
  - the bounded orbit camera, `CameraGestureMap.standard`, `GestureDeclaration.sceneDefaults` and the HUD scale;
  - the scene picker with exact mesh hits, the nearest hit in depth and its screen fallback;
  - the twist-control flow `TwistControlGesture` / `TwistTarget`. A Polar Waveglass move is one step of one dial of
    one lens (petals, amplitude or twist), exactly the stepped twist that flow carries.
  - `TwistControlSession` (with `reframe` and `resetView()`), `TwistTouchHandling` and
    `TwistGestureOutput.startsTwist(at:)`;
  - `RingTwist` (its camera form and `usable(at:touchRadius:)`), `SteppedCommit` (`resolve`, `wrap`, `unitStep`),
    `SceneInputRanges`, `SceneNearest`, `SceneSelectionCycle`, `SelectionHighlight`, `MeshSelection` and
    `VertexCode.bounds`;
  - `SceneKeyInput`, `SceneKeyModifiers`, the shared history commands and titles, `SceneAnnouncements` (with
    `levelEnded(failed:)`, `signed` and `decimal`), `SceneInputTestKit` with `SceneTestGeometry`;
  - in VisualCoreRendering, the highlight uniforms with `vc/highlight.glsl` and `LitShading.saturatedIfWhite`; in
    VisualCoreUI, `SceneInteractionView`.
  A shared piece is changed only after a failing test and an ADR.
- **Reuse first (owner rulings 2026-12-03).**
  - Polar Waveglass is the seventh twist-control consumer and the fifth lit game with a highlight.
  - Whatever its interaction would otherwise copy from an earlier game is lifted into VisualCore first. The earlier
    games adopt it with their pinned transcript digests unchanged.
  - The plan's copy check names the lifts (proposals until built). With none found, no shared code changes.
- **Device-only items:** touch latency, feel and VoiceOver on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G09-04 (pass 2026-12-11): `PolarWaveglassSceneCompiler` and its per-level cache.
    - World mapping: one radius unit is 1/64 world unit. The disk lies in z = 0 facing +z. Spoke j points at
      2π · j ÷ 24 counter-clockwise from +x. Lens i of L sits at (0.9 (i − (L − 1) ÷ 2), −(R + 0.9), 0).
    - Parts: frame 0; disk 0; rim 0, a tube of radius 0.035 at z = 0.05 with one sphere of radius 0.08 per crest at
      z = 0.12; lens i.
    - Lens i: a centre sphere of radius 0.10 when its twist turns, else a bevelled 0.18 cube; a pointer capsule
      0.28 long towards 2π · twist ÷ 24; `petals` marks on a ring of 0.22; `amplitude` marks below the hub at
      y − 0.38 − 0.10 k. A mark is a sphere when its dial turns, else a bevelled cube.
    - Gates 0: one post per gate on its spoke at z = 0.14. Shards 0: one band per shard at z = 0.09 + 0.0005 · shard.
    - The records: the rim (24 radii and the crests), the lenses (values and three adjustable flags), the gates
      (spoke, window, radius, crest, holds) and the shards (sector, band, swept low and high, crossed).
    - Also: bounds, pinned scene digests and five unlit stills per runtime.
  - R03-G09-05 (pass 2026-12-11): the lit drawing `PolarWaveglassLitDrawing`.
    - Look: `WaveglassLookTable` with four tiers; the rim emissive by its exact radius, with a shimmer of whole
      waves per turn; held crest beads and holding gates glowing; misplaced beads amber; stray beads and crossed shards
      red; the thin-film glass disk; five palette backdrops; the glow with Reduce Flashing.
    - `WaveglassPartCodes`:
      - rim at scale 16: code 0 the tube, c + 1 the c-th crest's bead;
      - gates at scale 16: g + 1;
      - shards at scale 32: s + 1;
      - lens i at scale 8: 0 the centre, 1 the pointer, 2 the petal marks, 3 the amplitude marks.
    - The CPU twin `WaveglassShading` with GLSL parity, `WaveglassStateUniforms` and a pinned look digest.
    - Five lit stills (pw-001, pw-021, pw-041, pw-061, pw-081) per runtime on iOS 27.2 and 26.5, stored with
      `SHA256SUMS`.
- **Rules reused unchanged (R03-G09-01).**
  - Actions: `PolarWaveglassPlay.apply(_:)` with the normalized actions `step(control:direction:tick:)` (control
    `lens<i>.petals`, `lens<i>.amplitude` or `lens<i>.twist`), `undo`, `redo`, `restart` and `commit`.
  - Typed refusals: `ActionRejected.Reason` is levelEnded, staleTick, unknownControl, badDirection, fixedDial,
    budgetExhausted, nothingToUndo or nothingToRedo. `ActionRejected.Cue` is `shakeDial`, `lockDial`, `flashBudget`
    or `none`.
  - `PolarWaveglassRim.stepped(_:_:variable:direction:)`: the one step rule. Petals and amplitude move cyclically
    in their sorted allowed lists; the twist moves on the ring of 24.
  - The judgement `PolarJudgement`: solved, gateMissed, crestOutsideWindow, strayCrest, shardCrossed or impossible.
    Also `PolarWaveglassRim.readout` and the state fingerprint.
  - Costs: a dial step costs one move; undo, redo, restart and commit are free. A commit that does not solve gives
    `failedCommit(judgement)` and changes nothing else. Solved and impossible end play.

## Product meaning

A glass disk is edged by a glowing rim. Its 24 spoke radii are the sum of up to four angular lenses below it.

Each lens has three dials:
- a twist dial: its centre and pointer, which turn in 15° steps;
- a petal dial: the marks on the ring around its hub;
- an amplitude dial: the column of marks below the hub.

The rim's crests, its highest spokes, carry beads. Gates on chosen spokes want a crest inside their window. Shards
in some sectors must not be crossed.

This feature makes the dials physical:
- Put a finger on a lens's pointer or centre and sweep round its hub. The pointer turns a step, and the rim, its
  crest beads, the gates and the shards show the new iris at once.
- Put a finger on its petal or amplitude marks and sweep sideways. The lens shows its next petal count or amplitude,
  and the iris re-forms.
- Let go, and the step is applied for one move.

A tap on a crest bead, a gate, a shard or the rim reads it out: which spoke, which radius, what it needs.

The same moves are possible without touch. A hardware keyboard and VoiceOver reach every dial, crest, gate and shard,
and undo, redo, restart, check and reset view.

The interaction never decides the rules. It only produces the normalized actions of R03-G09-01, so the same action
list gives the same play state whatever the input method.

## Clarifications

### Session 2026-12-11

- Q: How does each dial twist, how far does one gesture step it, and which way is +1? (source read 2026-12-11:
  `TwistControlGesture.swift`; `SteppedControls.swift` `RingTwist.init(centre:axis:radius:camera:viewport:…)`,
  `travel(at:delta:)` and `usable(at:touchRadius:)`; `SteppedCommit.swift`; `PolarWaveglassRim.stepped`; the lens
  layout in `PolarWaveglassSceneCompiler.swift`)
  → A: each steppable dial is a `TwistTarget.control(control, twist:, limit: 1)`.
  - Twist: the shared `RingTwist` camera form about world (0, 0, +1), centred on the lens hub (x_i, −(R + 0.9), 0)
    with radius 0.28, the pointer's length. Positive travel about +z is counter-clockwise as seen from the front, the
    direction in which spoke angles and the pointer's 2π · twist ÷ 24 grow. So a finger moving counter-clockwise
    round the hub gives +1.
  - When `usable(at:touchRadius:)` gives nil (the circle is smaller on screen than the touch radius, or edge-on), the
    shared rule reads screen +x travel: a sweep to the right is +1.
  - Petals and amplitude have no ring (twist nil). Their marks stand on a ring and in a column, not on a circle of
    their own. Screen +x applies: right is +1, the next allowed value.
  - The clamp ±1 makes any sweep a pending count of −1, 0 or +1. On release,
    `SteppedCommit.unitStep(current:count:places:)` gives the direction, and exactly one action is sent for ±1,
    nothing for nil. For the twist, current is the twist 0 … 23 and places 24. For petals or amplitude, current is the
    value's index in its allowed list and places is the list's length (2 … 6 for petals, 2 … 4 for amplitude).
  - A fixed dial is `.control(control, twist: nil, limit: 0)`: a tap selects and reads it, and a drag reports
    `.blocked` once and orbits.
  - Rejected:
    - one action per step of a long sweep (counterexample 3);
    - a vertical drag for the amplitude column (the shared flow has no axis-drag target, and a new one is a shared
      change without a failing test);
    - a ring twist for the petal marks (their ring of 0.22 crosses the pointer's circle, and the twist already owns the
      hub).
- Q: How are the merged lens, rim, gates and shards parts split into single dials, crests, gates and shards? (source
  read 2026-12-11: `WaveglassPartCodes.swift` codes and scales; `VertexCode+Triangles.swift`
  `triangles(of:codes:scale:)` and `bounds(of:codes:scale:)`; `MeshSelection.subMesh(triangles:)`;
  `ScenePicker+TouchPick.swift`)
  → A: by the R03-G09-05 part codes, not by positions.
  - Each coded piece becomes its own pickable mesh: `MeshSelection.subMesh(triangles: VertexCode.triangles(of:
    codes:scale:))` of the coded copy from `WaveglassPartCodes.codedParts`.
  - Lens i at scale 8: codes 0 … 1 (the centre and the pointer) are its twist dial, code 2 its petal dial and code 3
    its amplitude dial.
  - Rim at scale 16: code 0 is the tube; c + 1 is the bead of the c-th crest.
  - Gates at scale 16: g + 1. Shards at scale 32: s + 1.
  - The disk and the frame stay whole.
  - The scene picker's nearest hit in depth then names exactly one dial, crest, gate or shard, and its screen fallback
    uses the same sub-meshes. A tube hit is read at the spoke whose angle is nearest the hit point's angle
    (`SceneNearest`, ties to the lower spoke).
  - A part whose codes failed (`WaveglassLookError.codes`, all uv.x 0) is pickable only as a whole:
    - a lens as its twist dial;
    - the rim as the tube;
    - the gates part as gate 0 and the shards part as shard 0, both only when the level has exactly one.
    Otherwise it is not pickable, and the keyboard and VoiceOver still reach every item.
  - At most 1 frame, 1 disk, 13 rim pieces, 12 dials, 12 gates and 24 shards: 63 pickables.
  - Rejected:
    - nearest-centre splitting as in Phase Prism's rings: the pointer capsule passes through the petal ring and over
      petal marks, so centres are ambiguous (the code split is exact);
    - splitting the R03-G09-04 parts (it changes the scene digests).
- Q: At which quality tier is the preview compiled and what is rebuilt? (source read 2026-12-11:
  `PolarWaveglassSceneCompiler.swift` `PolarSceneCache.snapshot(setting:tier:)` and its keys;
  `PolarWaveglassLitDrawing.swift` `update(setting:)`)
  → A: the preview setting is `PolarWaveglassRim.stepped` of the shown setting. It is compiled through the drawing's
  `PolarSceneCache` at the tier the drawing is showing (the governor's current tier) and handed to the drawing's
  existing `update(setting:)`.
  - The cache keeps lens parts per (row, lens, petals, amplitude, twist) and builds the disk and rim per snapshot,
    while frame, gates and shards stay per row. A preview change builds at most the stepped lens part, the disk and
    the rim, and new state uniforms; the gates and shards keep their meshes.
  - Rebuilds are coalesced to one per frame. A tier change during a gesture recompiles the preview at the new tier.
  - Rejected:
    - always tier 0 (a denser mesh than the frame on a lowered tier);
    - turning the pointer by a model matrix (the compiler draws identity-model world meshes).
- Q: How is a selection highlighted, given lenses, the rim, gates and shards are merged coded parts? (source read
  2026-12-11: `SelectionHighlight.swift` `covered(strength:want:code:)` and `covered(strength:low:high:code:)`;
  `GLSL/vc/highlight.glsl`; `WaveglassPartCodes.swift`)
  → A: through the shared code-range coverage per part draw.
  - A twist dial covers lens codes 0 … 1 (`covered(strength:low: 0, high: 1, code:)`); petals cover code 2 and
    amplitude code 3.
  - A crest covers rim code c + 1, a gate gates code g + 1 and a shard shards code s + 1.
  - The highlight is the shared uniform added to `WaveglassShading` and the lit fragments through
    `vc/highlight.glsl`. On white-fitted classes (held beads, the solved rim) it applies
    `LitShading.saturatedIfWhite`, so a highlight stays visible.
  - With nothing selected the strength is 0, and the five R03-G09-05 lit stills stay byte-identical to their
    `SHA256SUMS` (SC-R03G0906-007).
  - When the lit drawing has fallen back to the unlit drawing, no highlight is drawn.
  - Rejected:
    - highlighting a whole lens (it does not say which dial);
    - a new code rule (the R03-G09-05 codes already name every piece).
- Q: Which timings, caps and persistence apply, down to the smallest device (D3)?
  → A: exactly the shared timings through `TwistControlGesture`: drag start 10 points, double tap 0.3 s, π/600 rad
  per point, and the input settings' step travel and touch radius.
  - Time reaches the flow only through `time(now:)`, so transcripts are clock-free.
  - No Polar Waveglass-only constant is added except the twist ring (hub centre, radius 0.28, axis +z).
  - One pick per touch-down over at most 63 pickables.
  - Nothing is persisted. Selection, a pending step and the camera live only for the session, and a resumed level
    opens at the authored view with nothing selected (persistence of play is R03-G09-08's).
  - Rejected: storing the camera per level (not in the save schema; a schema change belongs to the save feature).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sweep a dial (Priority: P1)

The player touches a lens's adjustable dial and sweeps: round the hub for the twist, sideways for the petals or the
amplitude. Once the sweep passes half a step, the dial shows its next value. The rim, the crest beads, the gates and
the shards re-form to it, showing whether they would be met. On release, exactly one step action is applied.

**Why this priority**: stepping a dial is the game's only move; without it nothing is playable by touch.

**Independent test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** a playing level and a lens i whose twist turns, **When** the finger goes down on its centre or pointer
   and sweeps counter-clockwise round its hub (the direction of increasing spoke angle) past the drag threshold and
   half a step of travel, **Then**:
   - the pending count is +1;
   - the preview shows `PolarWaveglassRim.stepped(level, setting, variable: (i, .twist), direction: +1)` with its
     rim, beads, gates and shards;
   - no action is sent before release.
2. **Given** that sweep, **When** the finger lifts, **Then** exactly one action `.step(control: "lens<i>.twist",
   direction: +1, tick:)` is sent at the current tick, one move is spent and the preview ends.
3. **Given** a touch on the petal marks of a lens whose petals turn, **When** it sweeps left past half a step and
   lifts, **Then** exactly one `.step(control: "lens<i>.petals", direction: −1, tick:)` is sent; the same holds for
   the amplitude marks and `lens<i>.amplitude`.
4. **Given** a sweep that went on past several steps, **When** the finger lifts, **Then** still exactly one step of
   ±1 is sent; a sweep brought back to 0 sends nothing and spends nothing.
5. **Given** a sweep that began on one dial and drifted over another dial (of the same or another lens), **When**
   the finger lifts, **Then** the step is for the dial taken at touch-down.

---

### User Story 2 - Fixed dials answer instead of moving (Priority: P1)

The player tries to turn a fixed twist (a lens with a lock cube instead of a centre sphere), or to change petals or
an amplitude whose allowed list has one entry (cube marks instead of spheres). Nothing moves; the dial shows why.

**Why this priority**: fixed dials are part of each puzzle; a player must learn why a dial refuses, or the level
reads as broken.

**Independent test**: host transcripts of these drags give no action, the cue, the announcement and an unchanged
fingerprint.

**Acceptance Scenarios**:

1. **Given** a lens whose twist is fixed, **When** its centre or pointer is dragged, **Then** no action is sent,
   `lockDial` and "Lens i + 1's twist is fixed" are given once, and the drag orbits the camera.
2. **Given** a lens with one allowed petal count (or amplitude), **When** those marks are dragged, **Then** no action
   is sent, `lockDial` and "Lens i + 1's petals are fixed" (or "Lens i + 1's amplitude is fixed") are given once, and
   the drag orbits.

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap on a lens dial selects and reads it; a tap on a crest bead, a gate or a shard selects and reads it; a tap on the
rim tube reads the radius at the nearest spoke. Where a bead, a gate post, the rim and shards overlap in the picture,
the touch picks the part nearest the viewer under the finger. A drag from the rim, the disk, the frame or empty space
orbits the camera within limits; a pinch zooms within limits; a double tap on empty space or "Reset view" returns to
the authored view.

**Why this priority**: the crests, gates and shards carry the puzzle; reading their radii exactly, and seeing the iris
from every side, is how the player plans.

**Independent test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** a crest bead that sits on a gate post in the authored view, **When** the touch lands on the bead,
   **Then** the bead is read (for example "Crest at spoke 6, 90°: radius 84, held by gate 1 (80 to 88)"). No action
   is sent, and the gate behind is not read.
2. **Given** a drag from empty space, **When** it moves, **Then**:
   - yaw and pitch change at π/600 rad per point within the orbit limits;
   - a pinch changes the distance within its limits;
   - a double tap on empty space restores the authored view exactly;
   - the play fingerprint never changes.
3. **Given** any selection, **When** empty space is tapped, **Then** the selection clears.

---

### User Story 4 - Play without touch (Priority: P1)

A player with a hardware keyboard, Switch Control or VoiceOver reaches every lens dial, crest, gate and shard, steps
dials, and uses undo, redo, restart, check and reset view, with the same actions and move costs as touch.

**Why this priority**: the app's accessibility promise; every experience must be fully playable without touch.

**Independent test**: keyboard and accessibility transcripts for the same intents as the touch transcripts give the
same action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected adjustable dial, **When** → (or ←) is pressed, **Then** one step +1 (or −1) of that dial is
   sent; one move is spent and the dial's reading is announced.
2. **Given** VoiceOver on a dial's element, **When** the user swipes up (or down), **Then** the same step as the
   keyboard is sent. On a fixed dial the adjustment gives the cue and text of User Story 2 and sends nothing.
3. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching custom action is chosen), **Then**
   undo, redo, restart or commit is sent once at the current tick.

---

### User Story 5 - Clear answers to impossible moves (Priority: P2)

When the rules refuse an action (no moves left, nothing to undo, the level ended), the player sees the cue and hears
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
- **Twist wrap.** A twist at 23 stepped +1 shows twist 0 (the rules' ring of 24); the preview shows it.
- **Petal and amplitude wrap.** A dial at its largest allowed value stepped +1 shows its smallest (the rules' cyclic
  step).
- **Which dial of a lens.** A lens is one part. Its R03-G09-05 codes split it into pickable pieces: the centre and the
  pointer (codes 0 … 1) are the twist dial, the petal marks (2) the petal dial, the amplitude marks (3) the amplitude
  dial. The nearest hit in depth names one.
- **Which crest.** The rim is one part, split by code: each crest's bead (c + 1) is its own pickable. A hit on the tube
  (code 0) reads the radius at the spoke nearest the hit point's angle (ties: the lower spoke).
- **Which gate, which shard.** The gates and the shards are one part each, split by code (g + 1, s + 1) into one
  pickable per gate and per shard.
- **A part whose codes failed.** A lens is picked as its twist dial and the rim as the tube. The gates or shards part
  is picked as item 0 only when the level has exactly one; otherwise it is not pickable. The keyboard and VoiceOver
  still reach every item.
- **The disk and the frame.** A tap does nothing; a drag orbits.
- **A failed commit.** A commit that did not solve leaves the play open with `failedCommit`; steps and checks stay
  allowed.
- **A crest that appears or vanishes in the preview.** Crest beads follow the previewed rim. A selected crest whose
  spoke is no longer a crest after an accepted step clears the selection. During a preview, a selected crest is
  highlighted only while its index exists in the previewed rim; the selection itself changes only on an accepted
  step.
- **Selection of a part the next level does not have.** The selection clears on the next level.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **Lit drawing fell back to unlit.** No highlight is drawn. The preview still shows the previewed setting, the
  selection is still shown by the accessibility value and announced, and play continues.
- **Stale tick.** Actions carry the presenter's tick. An action whose tick is not above the last accepted one is
  refused by the rules (`staleTick`); the interaction never retries it and announces nothing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0906-001**: A pure, host-testable gesture controller MUST turn pointer events and the touch-down scene
  snapshot into Polar Waveglass actions, camera changes, selection, a pending step, a preview and feedback, with no
  screen.
  - Inputs: down, move, up and cancel, with 1–2 pointers.
  - It is built on the shared twist-control flow `TwistControlGesture` in VisualCore.
- **FR-R03G0906-002**: A touch-down MUST pick at most one part through the shared scene picker on the touch-down
  snapshot and camera. The nearest hit in depth wins.
  - Lens, rim, gates and shards parts are split by their R03-G09-05 part codes into one pickable per dial, crest bead,
    tube, gate and shard (Edge Cases).
  - The disk and the frame stay whole.
  - With no surface hit, the shared screen fallback picks a lens dial, a crest, a gate or a shard within the shared
    minimum touch radius (22 points).
- **FR-R03G0906-003**: A drag from a steppable dial MUST twist it, clamped to ±1.
  - Twist: the shared ring twist about world +z through the pointer's circle (centre the hub, radius 0.28), so that
    counter-clockwise as seen from the front is +1, with the shared screen +x fallback.
  - Petals and amplitude: screen +x.
  - While twisting, the preview MUST show, at the drawing's current tier, `PolarWaveglassRim.stepped(level, setting,
    variable:, direction: k)` for a pending k = ±1, and the shown setting for k = 0.
  - On release with k ≠ 0, exactly one `.step(control:direction: k, tick:)` MUST be sent through `SteppedCommit`;
    nothing is sent otherwise.
- **FR-R03G0906-004**: A tap MUST select and announce, sending no action and agreeing with `PolarWaveglassRim` and the
  snapshot's records at the shown setting.
  - A twist dial: "Lens i + 1 twist t, d°" (d = 15 t), then "adjustable" or "fixed".
  - A petal dial: "Lens i + 1 petals p", then "k of n" when adjustable (its place in the allowed list), else "fixed".
  - An amplitude dial: "Lens i + 1 amplitude a", then "k of n" or "fixed".
  - A crest: "Crest at spoke s, d°: radius r", then one of:
    - "held by gate g + 1 (lo to hi)";
    - "misplaced, gate g + 1 wants lo to hi";
    - "stray, no gate here".
  - A gate: "Gate g + 1 at spoke s, d°, window lo to hi", then one of:
    - "holds, crest radius r";
    - "no crest here, radius r";
    - "crest radius r is outside".
  - A shard: "Shard s + 1, spokes a to a + 1, band lo to hi", then "clear" or "crossed, the rim sweeps low to high".
  - The rim tube (read, not selected): "Rim at spoke s, d°: radius r".
  - Radii are the rules' integer radius units; angles are 15 s degrees.
- **FR-R03G0906-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point. A pinch MUST
  change the distance within the limits. A double tap on empty space MUST reset the view. Camera changes MUST never
  change the play state.
- **FR-R03G0906-006**: Selection MUST be a single lens dial, a single crest, a single gate, a single shard, or none.
  - Tapping empty space clears it and any pending step.
  - The drawing MUST show the selection with the shared `SelectionHighlight` and highlight uniforms:
    - a selected twist dial: the lens's codes 0 and 1;
    - petals: code 2;
    - amplitude: code 3;
    - a crest: rim code c + 1;
    - a gate: gates code g + 1;
    - a shard: shards code s + 1.
  - The look rules of R03-G09-05 are kept. A frame with no selection and nothing pending is bit-identical to the
    R03-G09-05 picture.
  - Selection, the pending step and the camera are never persisted.
- **FR-R03G0906-007**: A keyboard map MUST provide these keys, producing the same actions as touch for the same
  intent:
  - Tab and Shift-Tab: the next or previous dial, in lens order and petals, amplitude, twist within a lens (wrapping);
  - C and Shift-C: the next or previous crest; G and Shift-G: gate; S and Shift-S: shard;
  - → and ←: a step of +1 or −1 of the selected dial. A fixed dial gives the cue and text of FR-R03G0906-009 and sends
    nothing.
  - Escape: clear the selection; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check (commit); 0: reset view.
  - With nothing selected, each forward key selects the first item of its kind and each Shift form the last.
  - Arrows with no dial selected send nothing and announce "Select a dial first".
- **FR-R03G0906-008**: Accessibility MUST expose one element per lens dial, one per crest, one per gate and one per
  shard, plus the shared "Reset view" when the camera has moved.
  - **Dial label:** "Lens i + 1 twist", "Lens i + 1 petals" or "Lens i + 1 amplitude". **Value:** the reading
    without the label.
  - **Adjust** (steppable dials): increment +1, decrement −1. **Custom actions:** Undo, Redo, Restart, Check.
  - **Fixed dials:** the same label and value; an adjustment gives the cue and text of User Story 2.
  - **Crest, gate and shard labels:** "Crest at spoke s", "Gate g + 1", "Shard s + 1". **Value:** their readings;
    static.
  - Element frames MUST come from the shared projection of their own coded vertices (`VertexCode.bounds`). Hidden
    parts give hidden elements.
- **FR-R03G0906-009**: Every refused action MUST surface its `ActionRejected.Cue` and the announcement text of the
  fixed table (§Replay, invalid actions, UI and limits), and MUST leave the play state unchanged.
  - The interaction MUST never retry a refused action.
  - `staleTick` is a caller timing fault: its cue is `none` and nothing is announced.
  - A blocked drag or adjustment on a fixed dial surfaces the same cue and text as the rules' refusal without sending
    an action.
- **FR-R03G0906-010**: The same intent MUST cost the same moves whatever the input method: one move per step; no move
  for selection, readings, preview, camera, a blocked drag or a cancelled sweep.
- **FR-R03G0906-011**: Pointer, keyboard and accessibility transcripts MUST replay deterministically: the same
  transcript on the same level gives the same action list, the same final fingerprint and the same replay digest of
  R03-G09-02, on the host and on both simulator runtimes.
- **FR-R03G0906-012**: Every piece Polar Waveglass's interaction would copy from an earlier game (found by the plan's
  copy check) MUST live in VisualCore: `Packages/VisualCore` for pure pieces, `Packages/VisualCoreRendering` for GPU
  and UIKit.
  - Each lifted piece has `///` docs, an API baseline update and host tests. The earlier games adopt it with their
    pinned transcript digests unchanged, and the reference regression MUST pass when VisualCore changes.
  - Real GL stills of a dial highlight, a crest highlight and a pending-step preview MUST be captured offscreen on
    both simulator runtimes for three levels. They are stored as PNG evidence with their SHA-256; they are renderer
    output, not mockups.

### Input schema (proposal)

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (or screen x) per step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points (shared picker minimum) | 22 … 44 | 22 |
| `highlightGain` | emission added to the selected part, as a factor of its role colour | 0.0 … 1.0 | 0.5 |

Invalid values are refused with reason code `r3-g09.input` through the shared settings check.

These are fixed values, not settings:
- the camera rate (π/600 rad per point) and the step clamp ±1;
- the twist ring: hub centre, radius 0.28, axis +z;
- the highlighted cap (the shared one);
- the shared recognizers' drag start (10 points) and double-tap interval (0.3 s).

### Key Entities

- **PointerEvent** (shared, reused unchanged): phase, pointer id, location in points, timestamp. The tick is supplied
  by the caller.
- **Twist-control flow** (VisualCore, `TwistControlGesture<Control>`, reused unchanged).
- **Polar control** (proposal): one dial, the rules' `PolarVariable` (lens, dial). Its control id is the action's
  `control` (`lens<i>.petals`, `lens<i>.amplitude`, `lens<i>.twist`).
- **Polar pick**: what a point picks — a lens dial, a crest, a rim spoke, a gate, a shard, the disk, the frame or
  nothing.
- **Polar interaction state**: the gesture's phase plus the touch-down snapshot, the selection (dial, crest, gate or
  shard) and the pending step (dial and count).
- **Polar interaction output**: the actions to apply, the camera, selection, preview setting, feedback cues and
  announcements.
- **Polar key commands** and the accessibility path: the closed sets of non-touch inputs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0906-001**: 16 of 16 scripted touch transcripts give exactly the expected action lists and final
  fingerprints on the host and on both simulator runtimes. The transcripts are 4 levels (pw-001, pw-021, pw-041,
  pw-081) × 4 gestures:
  - a twist sweep +1;
  - a long twist sweep, still one step;
  - a sweep returned to 0;
  - a petal or amplitude sweep −1 on pw-021, pw-041 and pw-081, or a twist sweep −1 on pw-001, whose only adjustable
    dial is its twist.
- **SC-R03G0906-002**: Depth picking on 3 levels (pw-001, pw-041, pw-081): 100 % of 64 fixture points per level pick
  the dial, crest, rim spoke, gate, shard, disk or frame the CPU ray test names (nearest in depth). No touch on a
  crest, a gate, a shard, the rim, the disk, the frame or empty space produces an action.
- **SC-R03G0906-003**: Camera transcripts keep yaw, pitch and distance within the limits for every event, a reset
  returns the authored view exactly, and the play fingerprint is unchanged by any camera transcript.
- **SC-R03G0906-004**: Parity:
  - keyboard and accessibility transcripts for the same intents as SC-001 produce identical action lists and move
    counts (16 of 16 each);
  - on the five fixture levels (pw-001, pw-021, pw-041, pw-061, pw-081) each dial, crest, gate and shard has one
    accessibility element with the stated label, value and actions;
  - every crest, gate and shard reading's state word equals the judgement and the drawn state uniforms.
- **SC-R03G0906-005**: A transcript of 11 cases covers each `ActionRejected.Reason` plus the blocked drags on a fixed
  twist, fixed petals and a fixed amplitude. In 11 of 11, the case surfaces its cue and the table's announcement (none
  for `staleTick`) and leaves the fingerprint unchanged.
- **SC-R03G0906-006**: A transcript replayed twice, and on the host and both simulators, gives the same action list,
  fingerprint and replay digest. The digest of the fixture transcripts is pinned. The earlier twist-control consumers'
  pinned transcript digests are unchanged after they adopt any lifted piece.
- **SC-R03G0906-007**: The highlight:
  - keeps the selected dial, crest, gate and shard within 15° of their role hue in the shading twin. A role below HSV
    saturation 0.10 (near-grey metal) has no stable hue; its added light's saturation stays ≤ 0.25 instead;
  - raises their encoded luminance by at least 0.05 over the unselected part in the still. A class already fitted to
    white (a held bead, the solved rim) instead raises the mean saturation of its changed pixels by at least 0.05;
  - matches the GPU within 2/255;
  - leaves the five R03-G09-05 lit stills byte-identical with nothing selected (their `SHA256SUMS`);
  - keeps the R03-G09-05 caps and glow rules passing.
- **SC-R03G0906-008**: Stills of a dial selection, a crest selection and a pending-step preview for 3 levels (pw-001,
  pw-041, pw-081) are stored per runtime with their SHA-256. They differ between the runtimes by at most 2/255 per
  channel.

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps and caller ticks.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 lit fragments, with no extension.
  Highlighted parts match their CPU twin within 2/255 on both runtimes (as R03-G09-05).
- **Memory.** The interaction keeps one snapshot reference, one twist flow and one orbit (under 1 MB). A preview
  change rebuilds at most the stepped lens part, the disk and the rim; the gates and shards keep their meshes and
  change only state uniforms. Rebuilds are coalesced to one per frame.
- **Performance.** At most one pick per touch-down, and O(1) other work per moved event plus one `stepped` and one
  `judge` per change of the pending count.
  - The pickables are at most 1 frame, 1 disk, 13 rim pieces (tube and 12 crest beads), 12 lens dials, 12 gates and
    24 shards: 63, within the shared picker's 4,096. Their sub-meshes are cut once per snapshot.
  - Latency and feel are measured only on devices after ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** The code and shader change are written for this app. There are no third-party
  gesture libraries, assets or textures.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. There are
  no analytics, ad SDKs or tracking identifiers. Announcements are English strings in a fixed table, localized later
  with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G09-01 actions. A game is replayed from its action list, never from
  pointer events. Pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue and announces the reason. It never changes
  state locally.
  - `shakeDial` shakes the touched dial for 0.25 s. With Reduce Motion the shake is omitted.
  - `lockDial` shows a lock mark over the dial for 0.5 s. With Reduce Motion the mark is shown without fading.
  - `flashBudget` pulses the move counter once for 0.5 s. With Reduce Motion it is a static highlight for 0.5 s.
- **Refusal table (proposal; shared `SceneAnnouncements` wherever one fits).**
  - `levelEnded`: the ended-level text. That is `SceneAnnouncements.levelEnded(failed: false)` for a solved play and
    "No setting solves this iris" for an impossible one.
  - `staleTick`: nothing.
  - `unknownControl`, `badDirection`: `SceneAnnouncements.notPossible`.
  - `fixedDial`: "Lens i + 1's twist is fixed", "Lens i + 1's petals are fixed" or "Lens i + 1's amplitude is fixed".
  - `budgetExhausted`: `SceneAnnouncements.noMovesLeft`.
  - `nothingToUndo`, `nothingToRedo`: the shared texts.
- **After an accepted action (proposal).**
  - After a step: the stepped dial's reading.
  - After undo, redo or restart: the selection's reading (nothing with no selection).
  - After a commit:
    - solved: `SceneAnnouncements.solved`;
    - `gateMissed`: "Not solved yet — no crest at gate g + 1";
    - `crestOutsideWindow`: "Not solved yet — the crest at gate g + 1 has radius r, outside lo to hi";
    - `strayCrest`: "Not solved yet — a stray crest at spoke s, radius r";
    - `shardCrossed`: "Not solved yet — the rim crosses shard s + 1 from low to high";
    - impossible: "No setting solves this iris".
- **UI.**
  - The pending-step preview is drawn as the iris at the previewed setting: the stepped pointer or marks, the rim, its
    crest beads, the gates and the shards.
  - The move counter shows "moves left n".
  - Undo, Redo, Restart and Check are 44-point buttons in the shared HUD, scaled with Dynamic Type.
- **Limits.** At most 2 pointers, and one action per gesture, key press or adjustment. The rules' limits
  (R03-G09-01) bound the scene: at most 4 lenses (12 dials), 12 crests, 12 gates and 24 shards.

## Counterexamples (real cases the interaction must catch)

1. **A crest bead on its gate post.**
   - A held crest's bead (sphere radius 0.08 at z = 0.12) sits on the gate's post (radius 0.035 at z = 0.14) on the
     same spoke. In the authored front view their projections overlap.
   - A screen-space nearest-centre pick between the bead's and the post's centres can choose either; the depth pick
     reads what is in front under the finger.
   - The bead must be read where the finger meets the bead's surface first (SC-002).
2. **The dial under the release.** A sweep that begins on lens i's petal marks and drifts over its pointer (or another
   lens) must step lens i's petals, taken at touch-down. The dial under the finger at release must not be stepped
   (SC-001).
3. **One move per step of a long sweep.** If each 15° passed by a long twist sweep sent its own action, a full turn
   round the hub would send 24 steps, spend 24 moves and end on the same twist. The clamp ±1 makes one gesture at most
   one step (SC-001 "long sweep").

## Impossible states

- An action sent from a sweep whose pending count was 0 at release.
- Two actions from one gesture, key press or adjustment.
- A step action for a fixed dial sent by the interaction.
- A reading that sends an action or disagrees with the drawn state or the judgement.
- A camera change that alters the fingerprint.
- A preview of a setting the rules could not reach (every preview is `stepped` of the shown setting).
- An accessibility element for a dial, crest, gate or shard the level and setting do not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the scene picker, the gesture arbiter, the twist-control flow, the stepped commit,
  the ring twist, the highlight or the input view;
- adds a second action set beside R03-G09-01's or a second step rule beside `stepped`;
- writes inside the game a piece an earlier game already holds (it lifts that piece instead).

It only maps inputs onto them.

## Exit gates

- Host tests:
  - any lifted shared piece;
  - the controller, keyboard and accessibility transcripts;
  - dial, crest, gate, shard and rim readings;
  - picking fixtures and input refusals;
  - the earlier twist-control consumers' unchanged transcript digests.
- Simulator tests on iOS 27.2 and 26.5: Polar Waveglass's adapter (touch bridging, key commands, accessibility
  elements), the highlight parity, and the highlight and preview stills.
- ci-local, the reference regression (two chunks) when VisualCore changes, API baseline, docs and script tests;
  converge until nothing is appended.
- Evidence types:
  - the exit status of each run-check;
  - independent replay proof: the Core replays each fixture's action list to the pinned digest;
  - final render stills (PNG with SHA-256);
  - the source hash (the commit) and the simulator run log;
  - later, signed device samples after ImplementationLock-100.
  A ticked Markdown box is never evidence.

## Proposed files (not yet built)

- Shared lifts, if the plan's copy check finds any, in `Packages/VisualCore` with tests, adopted by the earlier
  twist-control consumers where their bodies are equal.
- `PolarWaveglass/Scene/PolarWaveglassInteraction.swift`: the controller on the shared flow, selection and pending
  step.
- `PolarWaveglass/Scene/PolarWaveglassInputMap.swift`: the keyboard map, accessibility commands, refusal and reading
  texts and input settings.
- `PolarWaveglass/Scene/PolarWaveglassPicking.swift`: pickables from a snapshot, the lens, rim, gate and shard split,
  the twist ring per lens.
- `PolarWaveglass/SceneTests/PolarWaveglassInteractionTests.swift`: host transcripts.
- `PolarWaveglass/Experience/PolarWaveglassInputView.swift`: the thin adapter over the shared input-view body.
- `PolarWaveglass/ExperienceTests/PolarWaveglassInputTests.swift`: simulator adapter tests, highlight parity and
  stills.
- Edits:
  - `WaveglassShading.swift`, `PolarWaveglassShaders.swift` and `PolarWaveglassLitDrawing.swift`: the highlight and
    the preview setting;
  - any earlier game whose copy a lift replaces;
  - `Package.swift` dependencies;
  - the `docs/api` baseline when VisualCore changes.

## Assumptions

- The presenter (frame loop, HUD and app registration) arrives at the integration gate. This feature supplies the
  pieces it composes.
- The caller supplies ticks that increase by at least 1 per applied action.
- Lenses, gates and shards are numbered from 1 in texts. Spokes are numbered 0 … 23 as the level does, with their
  angle in degrees. Actions use the 0-based level indices.
- The replay digest of R03-G09-02 is the Core's existing digest of an action list; the interaction adds none of its
  own.
- Colour is never the only carrier. A dial's value is carried by its pointer direction and mark count, and the states
  of crests, gates and shards by words in every reading.
