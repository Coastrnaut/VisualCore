# Feature Specification: R03-G17-06 — Photon Orchard: Touch and spatial interaction

**Feature Branch**: `r03-g17-06-touch-and-spatial-interaction` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Implemented on 2026-12-27; amended at checklist, corrected at tasks, at analyze and at implement

**Ledger gate**: R03-G17-06 (migration ledger, game feature of experience R03-G17) · FR-R03G1706-###,
SC-R03G1706-###, T-R03G1706-###

**Input**: the archived R03-G17-06 `/speckit-specify` prompt (round3.md line 18594) with the canonical overrides of
the invocation.
- Product intent: "Route colored beams to activate fruit in a 3D glass orchard."
- Hero art: floating crystalline fruits flare above dark foliage; GLSL hue transforms, procedural glass polygons,
  spline light tubes and glow.
- Feature contract: "Implement tap, drag, depth picking, undo, camera orbit and keyboard/assistive alternatives."
- Math basis: discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph code. In this game
  (R03-G17-01) a beam that enters prism k takes the hue h + δ_k and leaves along the prism's direction, one of the six
  lattice directions (`PhotonOrchardField.trace`). A fruit is ripe when beams arrive and all carry its target hue. The
  glyph is `HueStep.glyph` (spelled out by `HueStep.name`, for example "hue 7 (square, two marks)").
- Solver basis: constraint propagation and backtracking with a uniqueness proof (R03-G17-02).

**This document was written as a proposal and is built since 2026-12-27**; the measured values stand in `tasks.md`,
§Measured results. A figure here is either read from a named source, computed by the planning model (marked "(model)", see below) or marked "to be measured".

**Source provenance**:
- the archived specify prompt of R03-G17-06 (`python3 scripts/planning_index.py prompt --feature R03-G17-06 --stage
  specify`) and the R03-G17 design in `docs/archive/planning/rounds/round3.md` §17 (controls "Match spectral state in 3D
  without conflicting colors", "Minimum control size 44×44pt unless a physical-size, accessibility-audited alternative
  is provided");
- `docs/catalog/experience-catalog.json` (R03-G17, family "Chromatic logic", premium);
- the committed Photon Orchard targets of R03-G17-01 … 05 (all recorded pass);
- the recorded touch feature of Color Vaults (R03-G16-06, pass, record commit `f696a363d`) as the pattern, and the
  earlier recorded ones of R03-G01 … G09 through it;
- the shared code of VisualCore and VisualCoreRendering, read at HEAD `5fbe1c5ee` on 2026-12-27.

**Planning model.** Figures marked "(model)" come from an independent Python script (standard library only,
`<scratch>/g1706/model/`). It reads `PhotonOrchardCurriculum.json`, applies the rules, the R03-G17-04 layout and the
authored camera of `SphereFraming`, and casts rays through simplified shapes: unbevelled lanterns, exact spheres, badges
without marks. It reproduces that all 100 stored targets solve and no start does. It is a planning aid, not evidence;
the plan's probe measures the same quantities on the real meshes.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).**
  - This feature adds sources to the existing `PhotonOrchardScene` and `PhotonOrchardExperience` targets of
    `Packages/ExperiencesRound03` (experience R03-G17), and shared sources to `Packages/VisualCore` only where a piece
    is lifted.
  - It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no presenter,
    registration or `project.yml` link: Photon Orchard becomes a registered candidate at R03-G17-10 and is integrated
    at X-R03-G17.
  - The experience is premium. Entitlement comes from the shared purchase controller, and nothing here touches it. No
    advertising of any kind, no network, no account, no tracking.
- **No new input stack.** Touches, gestures, picking, the camera and assistive controls use the shared pieces already
  in VisualCore, unchanged but for one additive method (L5; source read 2026-12-27):
  - the bounded orbit camera: `BoundedOrbit`, `OrbitCamera`, `SphereFramer`, `CameraGestureMap.standard`,
    `GestureDeclaration.sceneDefaults`, `ScreenProjection`;
  - the scene picker: `ScenePicker` (`touchHit`, minimum touch radius 22 points), `Pickable`, `PickShape.codedMesh`,
    `PickShape.codedBox`, `Mesh.subMesh(triangles:)`, `ScenePickCache`;
  - the twist-control flow: `TwistControlGesture`, `TwistTarget`, `TwistControlSession`, `TwistTouchHandling`,
    `RingTwist`, `SteppedCommit.unitStep`. A Photon Orchard move is one direction step of one prism
    (`PhotonOrchardAction.turn(prism:direction:tick:)`, direction ±1), exactly the stepped twist this flow carries.
    `TwistControlSession` gains `endForCommand()` (L5), and nothing that exists in it changes;
  - `SceneInputRanges`, `SceneSelectionCycle`, `SelectionHighlight`, `SceneKeyInput`, `SceneKeyBinding`,
    `SceneHistoryCommandMap`, `SceneAnnouncements`, `SceneElement.grown`, `SceneTestGeometry`;
  - in VisualCoreRendering, `HighlightUniforms` with `GLSL/vc/highlight.glsl`, `CodedPartCache` and
    `SphereFraming.farToNear`; in VisualCoreUI, `SceneInteractionView`.

  Not used: the handle kit (`SpatialHandle`, `HandleDrag`, `ControlHistory`), which serves continuous handles, and the
  carry flow (`CarryGesture`), since no object of this game changes its cell. Undo and redo are the play's own
  (`SnapshotHistory`). Additive lifts are
  approved by constitution II (owner instruction of 2026-11-10); L5 also has a failing test first (`cv-undo-red`). A
  change of existing shared behaviour still needs a failing test and an ADR.
- **Reuse first (CLAUDE.md rule 13).** What this game would otherwise copy from an earlier one is lifted first (§Lift
  candidates). Earlier games that adopt a lift keep their pinned digests.
- **Device-only items:** touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3, after
  ImplementationLock-100 (`guard-device`); D3 is never updated from iPadOS 26.5. No simulator figure is a device
  measurement. **Owner-only items:** none.
- **Runtimes.** Interface evidence is one pass on the iOS 27.2 simulator; iOS 26.5 runs at X-R03-G17.
- **Prior completions (traceability, the last two):**
  - R03-G17-04 (pass 2026-12-26, record commit `23d393089`): `PhotonOrchardSceneCompiler` and its per-level
    `PhotonSceneCache`.
    - Layout: cell (x, y, z) of a lattice (s_x, s_y, s_z) is centred at (x − (s_x − 1) ÷ 2, 0.70 + z,
      (s_y − 1) ÷ 2 − y). So lattice +x is world +x, lattice +y is world −z and lattice +z is world up.
    - Prism k: a triangular glass body (circumradius 0.30, height 0.50) and a pointer 0.40 from the cell centre along
      the prism's direction: a sphere of radius 0.07 when it turns, a cube of edge 0.13 when pinned.
    - Fruit crystals (radius 0.24) and lanterns (edge 0.44) carry a hue badge above them; leaves are star tufts of
      radius 0.40 merged into one part; beams are tubes of radius 0.05; the ground slab spans y 0 … 0.10.
    - A turn rebuilds the turned prism's part, the beams and the flares only.
    - Its plan deferred "a camera that frames the selected layer and touch" to this gate (Q3).
  - R03-G17-05 (pass 2026-12-27, record commit `874da9dc9`): the lit drawing `PhotonOrchardLitDrawing`.
    - `OrchardPartCodes` at scale 16: emitter e's lantern 2e, its badge and marks 2e + 1; fruit i's crystal 2i, its
      badge and marks 2i + 1; prism body 0, pointer 1; crowns j. Ground, foliage and beams carry no code.
    - Prism bodies are translucent (opacity 0.50), so the beam's bend shows through; they are drawn far to near.
    - Five lit stills (po-001, po-021, po-041, po-061, po-081) under `docs/apps/photon-orchard/stills-lit/ios27/`; look
      digest `a0113e2c…1b044b`.
    - Its hand-over to R03-G17-06 … 10 names one duty: `qualityTiers` equals the four looks (§Quality tiers).
- **Rules reused unchanged (R03-G17-01).**
  - Actions: `PhotonOrchardPlay.apply(_:)` with `turn(prism:direction:tick:)` (prism id `p<k>`), `undo`, `redo`,
    `restart` and `commit`.
  - Typed refusals: `ActionRejected.Reason` is levelEnded, staleTick, unknownPrism, badDirection, pinnedPrism,
    budgetExhausted, nothingToUndo or nothingToRedo; its cue is `shakePrism`, `lockPrism`, `flashBudget` or `none`.
  - `PhotonOrchardField.turned(_:_:_:)` is the one turn rule. A prism steps through the fixed order +x, +y, +z, −x, −y,
    −z and wraps; no turn is refused for where the beams then go.
  - The judgement `PhotonJudgement`: solved, unripe(dark:bruised:lost:) or impossible; `readout`, the three `describe`
    texts and the play fingerprint.
  - Costs: a turn costs one move; undo, redo, restart and commit are free. A commit that does not solve gives
    `failedCommit` and changes nothing else. Solved and impossible end play.

## Clarifications

### Session 2026-12-27

The lead decided these under the owner's standing delegation (CLAUDE.md rule 7).

- Q1: Which ring does a prism turn on, and when is it usable? → A: The ring about world (1, 1, 1), counter-clockwise =
  +1, used from an extent of 8 points on. Seen along that line the turning order +x, +y, +z, −x, −y, −z is a regular
  hexagon; the authored view looks 17.9° off it, and the order holds for 180 of 180 turnable prisms in all three windows
  (model). With the sibling's 22-point rule only 6 of 180 prisms would keep the ring on a phone.
  - Rejected: screen +x for every prism (ignores the pointer the player sees going round); the 22-point rule; the
    nearest direction under the finger (a drop could be up to 3 steps away, which one action cannot express).
- Q2: Can a beam be touched? → A: No. A beam is read at its lantern ("arrives at fruit i", "lost at a leaf"); a touch on
  a tube reaches the object behind. Leaves can be read, not selected.
  - Rejected: beams as solid targets (counterexample 2); beams as a second pass when nothing else is hit (they would
    beat the 22-point reach of a prism next to them).
- Q3: What answers a target below 44 points? → A: The written fallback of §Hit targets, with four 44-point command
  buttons at R03-G17-10, and no automatic camera. The deferral of R03-G17-04 is closed by this decision.
  - Rejected: a camera that moves to the selected layer (the picture moves without being asked, and Reduce Motion would
    need a cut); a larger default touch radius (87 of 180 prisms have a neighbour within 44 points on a phone).
- Q4: Where does the 10-frame spacing live, and who builds it? → A: In VisualCore, as a small pure value between
  controller and drawing, fed with the frame index. R03-G18-06 builds it; this gate adopts it and tests it with its own
  pictures. The presenter of R03-G17-10 uses it for play, replays and hints.
  - Rejected: inside the controller (it knows no frames, and replays do not pass through it); inside the lit drawing
    (its tests and stills need immediate updates); delaying the action itself (play would lag); a second pacer here.
- Q5: Which lifts happen in this gate? → A: L2, and L3 for Photon Orchard and Color Vaults only. L1 is adopted from
  R03-G18-06. The other games keep their input settings until they are touched.
  - Rejected: no lift (rule 13); adoption of L3 by all eight games now (public types of recorded games would change for
    no behaviour).
  - Amended at checklist (plan ruling O3): L4, the coded pieces of a merged part and the blocker mesh, is lifted too;
    Color Vaults adopts it in the same commit.

### Amended by the lead after the checklist, 2026-12-27

- L5 `TwistControlSession.endForCommand()` is lifted; Color Vaults and Photon Orchard adopt it. Six recorded twist games
  with the same fault get the same call and one test each in a repair commit of this gate (contracts/shared.md, L5).

### Corrected at tasks, 2026-12-27

- L5 and the repair commit are named in §Lift candidates, §Exit gates and §Proposed files. The repair reads eight games:
  the six above, Ripple Clockwork, which uses the shared gesture without the session, and since analyze Harmonic Helix.
- Ruling of the lead: in Ripple Clockwork a command ends the sweep, and the count stays a visible, spoken pending turn
  like one set by key (contracts/shared.md, L5).
- The transcript after an orbit by π is not a view from the opposite octant (§Edge Cases, "View from another side").
- The text of a lost beam is tested on `r03-g17-cx-loop`, rebuilt in the scene tests (§Assumptions).

### Corrected at analyze, 2026-12-27

- Harmonic Helix has the same fault in a touch flow of its own and joins the repair: eight recorded games.
- Ripple Clockwork's ruling holds for Harmonic Helix too: the count of a sweep that a command ends stays a pending turn.
- L5 is an additive method of a shared piece; the rule for changes of shared pieces is stated exactly ("No new
  input stack" above).

### Amended at checklist, 2026-12-27

The lead accepted the 20 findings of [checklists/interaction.md](checklists/interaction.md):

- F1: a command during a sweep ends the sweep; the release then sends nothing (§Edge Cases, FR-007).
- F2: a new level is a spaced change; the drawn state holds the level's fingerprint (§Edge Cases, FR-011).
- F3: the frame index counts at 60 per second (§Drawn-change spacing, §Assumptions).
- F4: a ripe crystal of hue 2 … 6 is the known exception of SC-007.
- F5: a touch-down picks on the snapshot that is drawn, not on one that waits (FR-002).
- F6: lift L4 is named (Q5, §Lift candidates, §Proposed files).
- F7: a pinned prism answers "pinned" on an ended level too (US5, FR-009).
- F8: a selecting command and VoiceOver's activate announce the reading (FR-007, FR-008).
- F9: `pinnedPrism` is refused on po-081; the impossible fixture is `r03-g17-cx-twin` (SC-005).
- F10: camera, interrupted and opposite-view transcripts have a number (SC-001, SC-003, SC-006).
- F11: SC-002 names its window, view and touch radius.
- F12: the flat fallback draws with the same camera, whenever it is made (FR-005).
- F13: "Reset view" is an action of the container, not an element (FR-008).
- F14: an object outside the view has no element until it is back in view (FR-008).
- F15: at most 34 pickables, 35 with the ground, in every document.
- F16: the quickstart runs the tests of L4.
- F17: several arriving hues are joined by " and " (§Readings).
- F18: the 8 points round the ring's centre are judged at touch-down (FR-003).
- F19: the camera limits are given as numbers (FR-005).
- F20: bit-identity holds for the authored camera (FR-006).

## Product meaning

A small glass orchard floats over a dark bed. Lanterns send coloured beams along the lattice. Where a beam enters a
glass prism it bends to the prism's direction and its hue moves on round the wheel. A crystalline fruit flares when only
light of its own hue reaches it.

This feature makes the prisms physical:
- Put a finger on a prism and sweep round it. Its pointer jumps to the next of six directions, and beams, fruits and
  crowns show the new orchard at once.
- Let go, and the turn is applied for one move.

A tap on a prism, a fruit or a lantern reads it out: where it points, what it needs, where its beam ends. The same moves
are possible with a hardware keyboard, VoiceOver, Switch Control and plain buttons.

The interaction never decides the rules. It only produces the normalized actions of R03-G17-01, so the same action list
gives the same play state whatever the input method.

## Decisions taken in this draft

Each follows the recorded sibling gate or a source fact. The five choices of the clarify session
are in §Clarifications.

- **One turn per gesture.** The pending count is clamped to ±1. The action set has only single steps; sending several
  would spend several moves in one gesture. Rejected: one action per 60° passed (edge case "Long sweep").
- **A whole prism is one target.** Body and pointer name prism k. Rejected: pointer only (radius 0.07, far smaller than
  a finger).
- **Pinned prisms answer.** A tap selects and reads them; a drag gives `lockPrism` and "Prism k is pinned" once, then
  orbits. Rejected: unpickable pinned prisms (the player could not learn why they do not turn).
- **Arrow keys need a selected prism.** Without one they send nothing and announce "Select a prism first".
- **One finger orbits from anything that does not turn; two fingers pinch.** This is the shared flow every recorded
  round-three game uses. The archived design asks for a two-finger orbit; its purpose, no camera movement while a target
  is held, is met because a captured prism never orbits. Rejected: a second gesture map for one game.
- **Preview at the drawing's own tier**, through `PhotonOrchardLitDrawing.update(setting:)`. Rejected: a second preview
  cache.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sweep a prism (Priority: P1)

The player touches a turnable prism and sweeps round it. Once the sweep passes half a step, the pointer shows the next
direction and the beams, fruits and crowns show what would happen. On release, exactly one turn is applied.

**Why this priority**: turning a prism is the game's only move; without it nothing is playable by touch.

**Independent Test**: a host transcript of pointer events on a compiled level gives a known action list and final
fingerprint.

**Acceptance Scenarios**:

1. **Given** po-001 at its start (prism 0 points to +z, fruit 0 is dark), **When** the finger goes down on prism 0 and
   sweeps counter-clockwise round it past the drag threshold and half a step of travel, **Then**:
   - the pending count is +1;
   - the preview shows `PhotonOrchardField.turned(level, setting, turn)` for (prism 0, +1): the pointer at −x and fruit
     0 ripe (model: this turn solves the level);
   - no action is sent before release.
2. **Given** that sweep, **When** the finger lifts, **Then** exactly one `.turn(prism: "p0", direction: +1, tick:)` is
   sent at the current tick, one move is spent and the preview ends.
3. **Given** a clockwise sweep past half a step, **When** the finger lifts, **Then** exactly one turn with direction −1
   is sent.
4. **Given** a sweep that went on past several steps, **When** the finger lifts, **Then** still exactly one turn of ±1
   is sent; a sweep brought back to 0 sends nothing and spends nothing.
5. **Given** a sweep that began on prism k and drifted over another prism, **When** the finger lifts, **Then** the turn
   is for prism k, taken at touch-down.

---

### User Story 2 - Pinned prisms answer instead of moving (Priority: P1)

The player tries to turn a pinned prism (a steel cube pointer instead of a glowing sphere). Nothing moves; the game says
why.

**Why this priority**: the curriculum holds 155 pinned prisms beside 180 turnable ones (model); a silent refusal would
read as a broken control.

**Independent Test**: host transcripts of these drags give no action, the cue, the text and an unchanged fingerprint.

**Acceptance Scenarios**:

1. **Given** po-081, whose prism 0 is pinned, **When** it is dragged, **Then** no action is sent, `lockPrism` and
   "Prism 0 is pinned" are given once, and the drag orbits the camera.
2. **Given** a pinned prism, **When** it is tapped, **Then** it is selected and read, ending with "pinned".

---

### User Story 3 - Tap to read, pick in depth and look around (Priority: P1)

A tap on a prism, a fruit or a lantern selects and reads it; a tap on a leaf reads the leaf. Where objects stand behind
one another, the touch takes the nearest solid object under the finger. A drag from anything that does not turn orbits
the camera within limits; a pinch zooms within limits; a double tap on empty space or "Reset view" returns to the
authored view.

**Why this priority**: directions, shifts and target hues carry the puzzle, and a three-dimensional lattice cannot be
read from one side only.

**Independent Test**: host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

**Acceptance Scenarios**:

1. **Given** po-061 at its start in the authored view on a 390 × 844 view, **When** the touch lands where prism 1 stands
   in front of lantern 1 (near (171, 369), 1.45 world units apart; model), **Then** prism 1 is read, not the lantern,
   and no action is sent.
2. **Given** a drag from empty space, **When** it moves, **Then**:
   - yaw and pitch change at π/600 rad per point within the orbit limits, and a pinch changes the distance within its
     limits;
   - a double tap on empty space restores the authored view exactly;
   - the play fingerprint never changes.
3. **Given** a beam that runs in front of a prism, **When** the touch lands on both, **Then** the prism is picked (Q2).
4. **Given** any selection, **When** empty space or the ground is tapped, **Then** the selection clears.

---

### User Story 4 - Play without precise touch (Priority: P1)

A player with a hardware keyboard, Switch Control, VoiceOver or only large buttons reaches every prism, fruit and
lantern, turns prisms, and uses undo, redo, restart, check and reset view, with the same actions and costs as touch.

**Why this priority**: every experience must be fully playable without touch; and on a phone most prisms are drawn
smaller than 44 points (§Hit targets), so this path is also the written fallback for small targets.

**Independent Test**: keyboard, button-command and accessibility transcripts for the same intents as the touch
transcripts give the same action lists and fingerprints.

**Acceptance Scenarios**:

1. **Given** a selected turnable prism, **When** → (or ←) is pressed, **Then** one turn +1 (or −1) of that prism is
   sent, one move is spent and the prism's new reading is announced.
2. **Given** VoiceOver on a prism's element, **When** the user swipes up (or down), **Then** the same turn is sent. On a
   pinned prism the adjustment gives the cue and text of User Story 2 and sends nothing.
3. **Given** any state, **When** ⌘Z, ⇧⌘Z, ⌘R or Space is pressed (or the matching custom action is chosen), **Then**
   undo, redo, restart or commit is sent once at the current tick.
4. **Given** no selection, **When** the "next prism" command and then the "turn forward" command are sent, **Then**
   prism 0 is selected and one turn +1 is sent if it turns.

---

### User Story 5 - Clear answers to impossible moves, and a calm picture (Priority: P2)

When the rules refuse an action, the player sees the cue and hears why, and nothing changes. However fast the player
works, the picture never flashes.

**Why this priority**: refusals are rare but must never look like a fault, and a trembling finger must not make an
orchard blaze on and off.

**Independent Test**: one transcript per refusal reason gives its cue and text with an unchanged fingerprint; a wanted
setting that alternates every frame gives drawn changes at least 10 frames apart.

**Acceptance Scenarios**:

1. **Given** a play with its budget spent, **When** a turn is sent, **Then** the rules refuse it with
   `budgetExhausted`; `flashBudget` and the shared no-moves text are given.
2. **Given** an empty undo list, **When** undo is sent, **Then** the shared nothing-to-undo text is announced.
3. **Given** a refusal, **When** it is reported, **Then** the interaction never retries the action.
4. **Given** a level that ended, **When** a turnable prism is swept, **Then** nothing is pending and the level-ended
text
   is announced once per gesture. A pinned prism answers as in User Story 2 also on an ended level, for a drag, a key
   and an adjustment.
5. **Given** a finger that trembles across the half-step mark of prism 0 in po-001, **When** the preview alternates
   between the dark and the solved orchard, **Then** the drawn picture changes at most once in 10 frames and ends on the
   last wanted state.

---

### Edge Cases

- **Second finger during a sweep.** The pending turn is discarded (no action), and the pinch takes over the camera.
- **Touch cancelled by the system.** The preview ends and no action is sent.
- **A command during a sweep.** A key, button or accessibility command ends the sweep first: the pending turn is
  discarded, and the rest of that touch sends nothing, selects nothing and does not orbit. Then the command runs. This
  holds for every command, Reset view included, and also for a finger that rests on an object before a drag. A camera
  drag or pinch that is already running goes on.
- **Direction wrap.** −z turned +1 is +x and +x turned −1 is −z; the preview shows it.
- **Long sweep.** Once round a prism passes six steps. Six actions would exceed po-001's budget of 5 (stored
  curriculum) and end on the starting direction; the clamp ±1 sends one.
- **A turn that changes nothing visible in the fruits.** Accepted and costs one move, as the rules say. At the starts
  and targets, 330 of 720 single turns change no fruit's state, 381 change one and 9 change two (model).
- **View from another side.** The six directions run round the screen in turning order only while the eye looks from the
  octant of the authored view or from the opposite one, a quarter of the yaw and pitch range (model). From elsewhere
  a step may jump across the ring. The preview shows the result before release (Q1). The transcript after an orbit by π
  (SC-001) keeps the pitch, so its eye is in neither octant: it checks the travel along the ring, not the order on
  screen.
- **Finger down within 8 points of the prism's centre.** The ring gives no direction; screen +x travel applies for the
  whole gesture: right is +1.
- **Ground.** Seen from above it lies behind everything and is not a target: a tap there is a tap on empty space, and
  the 22-point reach of nearby objects still works. When the eye is below the slab's top (possible in all 100 levels at
  the lowest pitch; model), the slab hides what is above it: it stops the pick and behaves as empty space.
- **Leaves.** A leaf in front of a prism takes the touch: it is read, nothing is selected, a drag orbits. It never
  wins the 22-point reach.
- **A part whose codes failed** (`OrchardLookError.codes`). An uncoded prism part is still prism k as a whole. The
  emitters or fruits part names its object only when the level has exactly one; otherwise it only blocks. The keyboard
  and VoiceOver still reach everything.
- **A leaf part that cannot be cut into equal leaves.** No leaf is named; the part blocks as a whole.
- **A failed commit.** Play stays open; turns and checks stay allowed.
- **Next level.** The selection and the pending turn start afresh. The spacing goes on: the first picture of the new
  level is a drawn change like any other, and the caller keeps its pacer.
- **A frame index that does not rise.** The same index again means that no time has passed. A lower index keeps the
  drawn
  state and counts the 10 frames afresh from the lower number.
- **View resize or rotation during a gesture.** The gesture continues in the new coordinates; no action is lost or
  doubled.
- **The lit drawing fell back to unlit.** No highlight is drawn; the preview, the readings and play go on.
- **Stale tick.** Refused by the rules (`staleTick`); never retried, nothing announced.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1706-001**: A pure, host-testable gesture controller MUST turn pointer events and the touch-down scene
  snapshot into Photon Orchard actions, camera changes, selection, a pending turn, a preview and feedback, with no
  screen. Inputs are down, move, up and cancel with 1–2 pointers. It is built on the shared twist-control flow.
- **FR-R03G1706-002**: A touch-down MUST pick at most one object through the shared scene picker on the snapshot and
  camera that are drawn at that moment; the nearest solid object in depth wins.
  - While a drawn change waits (FR-R03G1706-011), the finger meets what the player sees. Actions, readings and texts use
    the play.
  - Prism k is its whole part. Fruits and lanterns are cut from their merged parts by the R03-G17-05 codes (2i … 2i + 1
    and 2e … 2e + 1). Leaf l is the l-th equal triangle slice of the foliage part.
  - Beams and crowns are not targets: a touch on them reaches the object behind (Q2).
  - With no surface hit, the shared screen fallback picks the nearest prism, fruit or lantern within the touch radius
    (22 points). The ground follows §Edge Cases.
- **FR-R03G1706-003**: A drag from a turnable prism MUST twist it, clamped to ±1.
  - The shared ring twist about world (1, 1, 1), centred on the prism's cell centre, with radius 0.40 · √(2/3) ≈ 0.327
    (the circle the six pointer places lie over). Counter-clockwise seen from the authored view is +1 (Q1).
  - The ring is used when its extent on screen is at least 8 points and the finger goes down at least 8 points from its
    centre; otherwise screen +x travel applies for the whole gesture. During a ring sweep, a move that ends within 8
    points of the centre adds nothing.
  - While twisting, the preview MUST show `PhotonOrchardField.turned(level, setting, turn)` for a pending ±1 and the
    play's setting for 0.
  - On release with a pending count, exactly one `.turn(prism: "p<k>", direction:, tick:)` MUST be sent through
    `SteppedCommit.unitStep` (current the direction 0 … 5, places 6); nothing is sent otherwise.
- **FR-R03G1706-004**: A tap MUST select and announce, sending no action and agreeing with `PhotonOrchardField.readout`
  at the play's setting. The texts are in §Readings. No reading depends on colour.
- **FR-R03G1706-005**: A drag from anything else MUST orbit the bounded camera at π/600 rad per point; a pinch MUST
  change the distance; a double tap on empty space MUST reset the view. Camera changes MUST never change the play state.
  - The limits are those of `SphereFraming`: yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r with r the bounding
    radius. In a portrait view the far limit is max(4 r, d · 4 ÷ 2.2), d being the authored distance of that view.
  - The lit drawing MUST draw with the camera the picking uses. It gains a settable camera whose nil keeps the
    R03-G17-05 picture bit for bit. The flat fallback MUST draw with the same camera, also when it is made after an
    orbit.
  - When that camera's eye moves, the translucent prism bodies MUST be ordered far to near again from the new eye.
    Today the order is derived only when a snapshot is handed over, from the authored eye.
- **FR-R03G1706-006**: Selection MUST be one prism, one fruit, one lantern or none.
  - Tapping empty space clears it and any pending turn. A sweep selects its prism without reading it.
  - The drawing MUST show it with the shared `SelectionHighlight` and highlight uniforms: a prism's body and pointer; a
    fruit's crystal, badge and marks; a lantern with its badge and marks.
  - With the system setting Increase Contrast the highlight gain MUST be 1.0 instead of the default.
  - A frame with no selection, nothing pending and the authored camera (or none set) is bit-identical to the R03-G17-05
    picture.
  - Selection, the pending turn and the camera are never persisted.
- **FR-R03G1706-007**: A keyboard map MUST provide these keys, giving the same actions as touch for the same intent:
  - Tab and Shift-Tab: the next or previous prism 0 … P − 1, pinned included (wrapping);
  - F and Shift-F: the next or previous fruit; L and Shift-L: the next or previous lantern (wrapping);
  - → and ←: a turn of +1 or −1 of the selected prism; a pinned one answers as in FR-R03G1706-009;
  - Escape: clear the selection; ⌘Z: undo; ⇧⌘Z: redo; ⌘R: restart; Space: check (commit); 0: reset view.
  - With nothing selected, a forward key selects the first of its kind and the Shift form the last. Arrows with no prism
    selected send nothing and announce "Select a prism first".
  - A command that selects announces the reading of the selected object, as a tap does.
  - Any command during a sweep ends the sweep first (§Edge Cases).
- **FR-R03G1706-008**: Accessibility MUST expose one element per prism, fruit and lantern in view: at most 8 + 6 + 4 =
  18
  by the rules. The container carries the shared action "Reset view" when the camera has moved.
  - Labels "Prism k", "Fruit i", "Lantern e"; the value is the reading without the label.
  - Turnable prisms are adjustable (increment +1, decrement −1); on a pinned prism an adjustment gives the cue and text
    of User Story 2. Fruits and lanterns are static.
  - Activate selects the object and announces its reading. An adjustment selects its prism first.
  - Every element carries the custom actions Undo, Redo, Restart and Check.
  - Frames come from the shared projection of the object's own vertices and are grown to at least 44 × 44 points
    (`SceneElement.grown`). An object outside the view has no element until the camera brings it back; the keyboard
    commands still reach it, and "Reset view" shows it again.
  - The commands of FR-R03G1706-007 MUST be callable without a keyboard, so that the presenter can offer them as
    44-point buttons (§Hit targets).
- **FR-R03G1706-009**: Every refused action MUST surface its `ActionRejected.Cue` and the text of the refusal table, and
  MUST leave the play state unchanged. The interaction MUST never retry. `staleTick` is a caller timing fault: cue
  `none`, no text. A blocked drag, key or adjustment on a pinned prism gives the cue and text of `pinnedPrism` without
  sending an action, also on an ended level.
- **FR-R03G1706-010**: The same intent MUST cost the same moves whatever the input method, and transcripts MUST replay
  deterministically: the same transcript on the same level gives the same action list, final fingerprint and
  `PhotonOrchardReplay.digest`, on the host and the iOS 27.2 simulator (iOS 26.5 at X-R03-G17). Selection, readings,
  preview, camera, a blocked drag and a cancelled sweep cost nothing.
- **FR-R03G1706-011**: Two drawn changes of the orchard's state MUST be at least 10 frames apart, whatever causes them:
  preview, turn, undo, redo, restart, held keys, a new level, a replay or a hint.
  - The drawn state is the level (by its fingerprint), the shown setting and the selection together; one pacer spaces
    all
    three. The first change after a pause is drawn at once. A change wanted too early waits; only the latest wanted
    state
    is drawn.
  - Frames are counted at 60 per second (§Assumptions).
  - The rules, the texts and the cues never wait. Camera changes and the beam's pulse are not state changes.
- **FR-R03G1706-012**: Every piece this interaction would copy from an earlier game MUST live in VisualCore, with `///`
  docs, an API baseline update and host tests; adopters keep their pinned digests, and the reference regression MUST
  pass when VisualCore changes. Real GL stills of a prism highlight, a fruit highlight and a pending-turn preview MUST
  be captured offscreen on the iOS 27.2 simulator and stored as PNG with their SHA-256. They are renderer output, not
  mockups.

### Input schema

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | points of arc (or screen x) per step | 8 … 64 (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | points, the picker's reach beyond a surface | 22 … 44 (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | emission added to the selected object, as a factor of its role colour | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.5 |

A value that is not finite or lies outside its range is refused with reason code `r3-g17.input` through the shared
settings check.

A pointer event (shared `PointerEvent`) has a phase (began, moved, ended, cancelled), a pointer id, a location in points
and a timestamp; the caller supplies the tick (an integer above the last accepted one). An event with a location or
timestamp that is not finite is ignored.

Fixed values, not settings: the camera rate π/600 rad per point; the step clamp ±1; the ring (axis (1, 1, 1), radius
0.40 · √(2/3), reach 8 points); 10 frames between drawn changes; the recognizers' drag start (10 points) and double-tap
interval (0.3 s).

### Key Entities

- **Orchard control**: what a touch can name: a prism, a fruit, a lantern or a leaf (read only).
- **Orchard pick**: a control, a blocker or nothing.
- **Orchard interaction state**: the shared session, the snapshot drawn at touch-down, the selection (prism, fruit or
  lantern)
  and the pending turn (prism and count).
- **Orchard interaction output**: at most one action, the selection, the pending turn, whether the camera moved, cues
  and announcements.
- **Orchard key commands**: the closed set of non-touch commands, used by keys, buttons and assistive technology.
- **Drawn-state pacer** (R03-G18-06's shared piece): the last drawn state and the frame its 10 frames are counted from.
  The caller gives the wanted state on every frame.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1706-001**: 16 of 16 scripted touch transcripts give exactly the expected action lists and final
  fingerprints on the host and on the iOS 27.2 simulator: po-001, po-021, po-041 and po-081 × 4 gestures on a 390 × 844
  view.
  - On prism 0 of the first three levels and prism 1 of po-081: a sweep +1; a long sweep, still one turn; a sweep
    returned to 0.
  - A sweep −1 on prism 0 of po-001 and po-021, prism 1 of po-041 and prism 3 of po-081.
  - All use the ring (extents 13.3 … 23.1 points there; model, to be measured). Two more transcripts cover screen x: a
    drag right and a drag left that start within 8 points of the centre.
  - Four more, on po-001: a sweep +1 after an orbit by π, which sends +1; and three interrupted sweeps (second finger,
    system cancel, undo pressed during the sweep), which send no turn. All six are run and pinned like the 16.
- **SC-R03G1706-002**: Depth picking on po-001, po-061 and po-081 at their starts, in the authored view on a 390 × 844
  view with the default touch radius: for 64 of 64 fixture points per level (the cell centres of an 8 × 8 lattice over
  the projected box of the objects), the pick equals what an independent CPU ray test names: the nearest surface, else
  the object nearest within 22 points, else nothing. Three more points must also agree: prism 1 before lantern 1
  (po-061), prism 3 behind a beam (po-084) and leaf 0 before prism 4 (po-067). No
  tap produces an action.
- **SC-R03G1706-003**: Six of six camera transcripts on po-001 and po-081 (orbit past both pitch limits, pinch past both
  distance limits, double tap on empty space) keep yaw, pitch and distance within the limits for every event; a reset
  returns the authored view exactly; the play fingerprint is unchanged by every one; and after every camera change the
  prism bodies are drawn in the far-to-near order of the new eye.
- **SC-R03G1706-004**: Parity: keyboard and accessibility transcripts for the 16 intents of SC-001 give identical action
  lists and move counts (16 of 16 each). On po-001, po-021, po-041, po-061 and po-081, every prism, fruit and lantern
  has, in the authored view, one element with the stated label, value and actions and a frame of at least 44 × 44
  points, and every reading's
  state words equal `readout` and the judgement.
- **SC-R03G1706-005**: 10 of 10 refusal cases give their cue and text (none for `staleTick`) and leave the fingerprint
  unchanged: each of the 8 reasons, with levelEnded on a solved and on an impossible play, plus the blocked drag on
  po-081's prism 0. `pinnedPrism` is sent as a raw rule action on po-081's prism 0, the impossible play is
  `r03-g17-cx-twin`, and the other reasons use po-001.
- **SC-R03G1706-006**: Each transcript replayed twice, and on the host and the iOS 27.2 simulator, gives the same action
  list, fingerprint and replay digest; the digest over all 38 transcripts of the fixture file is
  pinned. Pinned digests of games that adopt a
  lift are unchanged.
- **SC-R03G1706-007**: The highlight, for stills of a prism selection, a fruit selection and a pending-turn preview on
  po-001, po-041 and po-081 (nine PNGs with SHA-256 under `docs/apps/photon-orchard/stills-input/ios27/`):
  - raises the mean encoded luminance of the selected object by at least 0.05; a ripe crystal near white is judged by
    its
    mean saturation instead (at least 0.05). Known exception (plan ruling O1): a ripe crystal of hue 2 … 6 may stay
    below
    both. For it the badge above the crystal rises by at least 0.05, and its reading is announced;
  - adds light within 15° of the role hue in the CPU twin at the default gain 0.5 (measured on highlighted minus plain,
    linear, as Color Vaults does; the final colour of a lantern holds film and white light and is not judged); a role
    colour of saturation below 0.10 keeps its added light at saturation 0.25 or less. A prism body with a film (tiers
    with `filmShare` above 0) is judged by its final colour instead: never more saturated than the larger of its plain
    colour and the role (corrected at implement, 2026-12-27: the cap also scales the coloured film, so the difference
    there shows the film and no tint);
  - matches the twin within 2/255 on the GPU, seen through prism glass as well;
  - leaves the five lit stills of R03-G17-05 byte-identical with nothing selected and the authored camera.
- **SC-R03G1706-008**: With a wanted state that alternates every frame for 120 frames (po-001, prism 0, dark and
  solved): drawn changes are at least 10 frames apart, at most 6 fall in any 60-frame window (arithmetic:
  ⌊59 ÷ 10⌋ + 1), the last wanted state is reached within 10 frames, and the shared flash counter finds
  at most 3 flashes per 8 × 8 region in any 60 frames at 128 × 128 pixels on iOS 27.2. A change of level between two
  levels with equal directions and no selection also counts as a change and waits.

## Hit targets (planning model)

Sizes of the 180 turnable prisms of the curriculum at their starts, in the first view of each window (model; to be
measured by the plan's probe):

| Quantity | 390 × 844 | 844 × 390 | 1024 × 768 |
|---|---|---|---|
| shorter side of the drawn box, points: least / median / most | 18.3 / 27.0 / 46.8 | 14.9 / 25.9 / 49.0 | 29.4 / 51.0 / 96.5 |
| prisms drawn at least 44 points in both directions | 1 of 180 | 4 of 180 | 125 of 180 |
| touchable area, with the 22-point reach, at least 44 × 44 = 1,936 square points | 148 of 180 | 134 of 180 | 176 of 180 |
| least touchable area, square points | 436 | 620 | 1,413 |
| nearest other prism's centre closer than 44 points | 87 of 180 | 97 of 180 | 14 of 180 |
| reach 44 points by zooming in at the authored angles, whole prism in view | 171 of 180 | 118 of 180 | 180 of 180 |
| ring extent at least 22 points / at least 8 points | 6 / 180 | 6 / 180 | 163 / 180 |

So the drawn prisms do **not** meet 44 points on a phone, and the 22-point reach does not close the gap everywhere. No
prism is fully hidden at its start (the least visible share is 0.06). **Written fallback**, in the order a player meets
it:
1. the 22-point reach, and pinch zoom;
2. selecting without aiming: "previous prism", "next prism", "turn back" and "turn forward" as 44-point buttons. This
   gate delivers the commands and their test; the presenter of R03-G17-10 draws the buttons (hand-over);
3. the hardware keyboard, and VoiceOver or Switch Control elements of at least 44 points.

Two grown accessibility frames may overlap; assistive technology still reaches each element in order.

## Drawn-change spacing

R03-G17-05 measured flash safety for the beam's pulse only and handed no spacing rule over. Its sibling R03-G18-05
(Wavefront Weaver, same family and state-driven glow) did: "at least 10 frames between two drawn state changes, also in
replays and hints". The rule applies here too: one turn can light or darken a fruit and, when it solves, every crown.
Six changes in 60 frames are at most three flashes, the limit of the shared flash counter. The limit is meant per
second,
so the frame index counts at 60 per second: a display that draws faster scales it.

A change waits at most 9 frames, 0.15 s at 60 frames per second (arithmetic). The longest stored solution is 9 turns
(po-097 … po-100), so a replay needs at least 80 frames from its first to its last change.

## Quality tiers

`qualityTiers` equal to the four looks belongs to **R03-G17-08**, the first gate that brings an experience core. Every
recorded core that names its gate (for example Gradient Locksmith R03-G06-08, Polar Waveglass R03-G09-08, Color Vaults
R03-G16-08) arrived there. R03-G17-05 names "R03-G17-06/07" in its spec and "R03-G17-06 … 10" in its tasks; this gate
has no core and declares nothing. The duty is handed on: the core's `qualityTiers` equals
`OrchardLookTable.standard.looks.count` (4), with a package test.

## Readings

Parts are joined by ", ". They use the words of `PhotonOrchardField.describe`; indices count from 0 as there.

| Object | Reading |
|---|---|
| prism k | "Prism k at (x, y, z), pointing <direction>, shift s", then "light enters" or "no light enters", then "turnable" or "pinned" |
| fruit i | "Fruit i at (x, y, z), target <hue name>", then "ripe", "dark" or "bruised", then "no light arrives" or "arriving <hue names, joined by " and ">" in lantern order |
| lantern e | "Lantern e at (x, y, z), sends <hue name> toward <direction>", then "arrives at fruit i", "lost out of the orchard", "lost at a leaf", "lost at an emitter" or "lost in a loop", then "final <hue name>" |
| leaf l (read, never selected) | "Leaf at (x, y, z), blocks light" |

Directions are `LatticeAxis.name` ("+x" … "-z"); hue names are `HueStep.name` (number, glyph and marks). Example, po-001
at its start: "Prism 0 at (1, 0, 0), pointing +z, shift 0, light enters, turnable".

## Non-functional guardrails

- **Determinism.** The interaction reads no clock, no random source and no device state. Time comes only from event
  timestamps, caller ticks and caller frame indices.
- **Portability.** The highlight is the shared uniform in the existing GLSL ES 3.00 fragments, with no extension. The
  variants keep the limit of R03-G17-05, at most 32 uniform vectors per program (measured there: at most 21); the
  highlight adds three scalars. To be measured.
- **Memory.** One snapshot reference, one twist session, one orbit and one drawn-change record: under 1 MB (to be
  confirmed at plan). A preview rebuilds what a turn rebuilds: one prism part per new direction, the beams, the flares.
- **Performance.** At most one pick per touch-down over at most 8 prisms + 6 fruits + 4 lanterns + 16 leaves + 1 ground
  = 35 pickables (at most 17 in the curriculum, counting the ground; model), within the shared 4,096. The ground is in
  the list only while the eye is below its top, because a surface hit comes before the 22-point reach (plan A2). Per
  moved event O(1) work, plus one turned setting and one cached snapshot when the pending count changes. Latency is
  measured only on
  devices after ImplementationLock-100.
- **Accessibility settings.** Reduce Motion: no inertia (there is none), no shake cue, an immediate view reset. Increase
  Contrast: highlight gain 1.0. Reduce Flashing keeps its R03-G17-05 rules; the 10-frame spacing always holds.
- **Originality and licensing.** All code and shader changes are written for this app; no third-party gesture library,
  asset or texture.
- **Paid content, privacy, no ads.** Entitlement is untouched. No input is recorded, logged or sent anywhere. Texts are
  English strings in one fixed table.

## Replay, invalid actions, UI and limits

- **Replay.** The interaction emits only R03-G17-01 actions. A game is replayed from its action list, never from pointer
  events; pointer transcripts are test fixtures that prove the mapping.
- **Invalid actions.** The rules refuse; the interaction reports the cue and the text and changes nothing. The presenter
  of R03-G17-10 draws the cues with the shared presentation: `shakePrism` (omitted under Reduce Motion), `lockPrism`,
  `flashBudget`.

| Reason | Cue | Text |
|---|---|---|
| `levelEnded` | none | `SceneAnnouncements.levelEnded(failed: false)` when solved; "No setting ripens this orchard" when impossible |
| `staleTick` | none | nothing |
| `unknownPrism`, `badDirection` | `shakePrism` | `SceneAnnouncements.notPossible` |
| `pinnedPrism` | `lockPrism` | "Prism k is pinned" |
| `budgetExhausted` | `flashBudget` | `SceneAnnouncements.noMovesLeft` |
| `nothingToUndo`, `nothingToRedo` | none | the shared texts |

- **After an accepted action.** After a turn: the turned prism's reading. After undo, redo or restart: the selection's
  reading (nothing without one). After a commit: `SceneAnnouncements.solved`; or, by the first list of the judgement
  that is not empty, "Not solved yet — fruit i is dark", "Not solved yet — fruit i is bruised" or "Not solved yet — the
  beam of lantern e is lost"; or "No setting ripens this orchard".
- **UI** (drawn by the presenter of R03-G17-10). "Moves left n"; Undo, Redo, Restart, Check and the four selection and
  turn buttons of §Hit targets, each at least 44 points and scaled with Dynamic Type.
- **Limits.** At most 2 pointers, and one action per gesture, key press, button or adjustment. The rules bound the scene
  (R03-G17-01): 1 … 8 prisms of which 1 … 4 turn, 1 … 6 fruits, 1 … 4 lanterns, 0 … 16 leaves, budget 1 … 60. In the
  curriculum the longest solution is 9 turns and the largest budget 11 (stored curriculum).
- **Undo depth.** `SnapshotHistory` has no limit. Turns between two restarts are bounded by the budget, so at most 11
  undos lead back to the last restart in the curriculum (60 by the rules); each restart adds one undoable step.

## Counterexamples (real cases the interaction must catch)

1. **A prism in front of a lantern.** In po-061 at its start, seen in the authored view at 390 × 844, prism 1 covers
   part of lantern 1, 1.45 world units behind it. Choosing the object whose centre is nearest on screen fails: of 404
   sampled surface points of that level 13 lie nearer to another object's centre, 8 of them on prism 1 and nearer to
   lantern 1 (model). Over all levels 656 of 29,102 points fail that way, and 70 of 100 starts have objects stacked in
   depth. The depth pick must read what the finger sees (SC-002).
2. **A beam in front of a prism.** In po-084 at its start, two beams cross in front of turnable prism 3 and cover 147 of
   its 445 visible points (33 %; model). A picker that treats tubes as solid objects would answer a third of the touches
   on that prism with a beam, and the sweep would orbit the camera instead of turning the prism (SC-002).
3. **A trembling finger that flashes the orchard.** In po-001 one +1 turn of prism 0 solves the level. A finger resting
   on the half-step mark can flip the preview between the dark and the blazing orchard on every frame: 60 changes, 30
   flashes in 60 frames, ten times the limit of 3. The spacing rule draws at most 6 (SC-008).

## Impossible states

- An action sent from a sweep whose pending count was 0 at release.
- Two actions from one gesture, key press, button or adjustment.
- A turn action for a pinned prism sent by the interaction.
- A reading that sends an action or disagrees with the readout or the judgement.
- A turn sent by the release of a sweep that a command ended.
- A camera change that alters the fingerprint, or a pick made with another camera or another snapshot than the drawn
  ones.
- A preview of a setting the rules could not reach (every preview is `turned` of the play's setting).
- Two drawn state changes fewer than 10 frames apart, a change of level included.
- An accessibility element for an object the level does not have.

## Lift candidates

Found by reading the sources; the plan's copy check decided (Q5) and added L4; the lead added L5. None is built.

| Candidate | What would be copied | Callers |
|---|---|---|
| L1 drawn-state pacer, a pure value (state type generic, 10 frames); built by R03-G18-06, adopted here (Q4) | nothing exists before that gate; the second game to need it would copy it | Photon Orchard; Wavefront Weaver at R03-G18-06 (hand-over of R03-G18-05). R03-G19-05 … R03-G22-05 hand similar rules to their -06 gates |
| L2 equal triangle slices of a merged part as pickables | `ColorVaultsPicking.bars(_:count:)` | Color Vaults' clash bars; Photon Orchard's leaves |
| L3 the three input settings (step travel, touch radius, highlight gain) with their check | the body of `VaultInputSettings`; eight recorded games hold these three fields | Color Vaults; Photon Orchard |
| L4 coded pieces of a merged part as pickables; one mesh of several that only block (plan ruling O3) | `ColorVaultsPicking.pieces(_:count:base:)` and `blockerMesh(_:)` | Color Vaults; Photon Orchard |
| L5 the end of a sweep or press by a command, `TwistControlSession.endForCommand()` | the same two calls at the head of every command path | Color Vaults; Photon Orchard; in the repair commit Prism Symphony, Phase Prism, Polar Waveglass, Bessel Fountain, Harmonic Archipelago, Gradient Locksmith |

Not a candidate: the six-direction ring (axis (1, 1, 1)). Wavefront Weaver, the only other user of `LatticeAxis` today,
moves sources along the axes and turns no direction, so there is no second caller. It stays in the game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it:
- re-implements the orbit camera, the scene picker, the gesture arbiter, the twist-control flow, the stepped commit, the
  ring twist, the highlight or the input view;
- adds a second action set beside R03-G17-01's or a second turn rule beside `PhotonOrchardField.turned`;
- computes a beam, a hue or a judgement of its own for readings or previews;
- writes inside the game a piece an earlier game already holds (it lifts that piece instead);
- could be reused for Color Vaults by renaming: the six-direction ring, transparent beams and leaves are what differ.

## Exit gates

- Host tests: every lifted piece; controller, keyboard, command and accessibility transcripts; readings; picking
  fixtures; input refusals; the drawn-change spacing; unchanged pinned digests of adopting games.
- The repair commit of the recorded twist games: the test "undo during a sweep sends no turn on release" fails before
  and passes after the repair in each repaired game; Ripple Clockwork and Harmonic Helix are repaired when their test
  fails. Every recorded pin stays, and the eight package manifests are renewed in the same commit.
- Simulator tests on iOS 27.2 (one pass): the input view (touches, key commands, elements), the transcripts, the
  highlight's parity and uniform counts, prism order after an orbit, the flash count, and the nine stills. The same
  classes run on iOS 26.5 at X-R03-G17, with a still comparison of at most 2/255 per channel.
- ci-local, the reference regression in two chunks when VisualCore changes, API baseline, document checks and script
  tests; converge until nothing is appended.
- Evidence types: the exit status of each run-check; an independent replay of every fixture's action list by the Core;
  stills (PNG with SHA-256); the commit; the simulator result bundle and log; later, device samples after
  ImplementationLock-100. A ticked box is never evidence.

## Proposed files (none built)

- `Packages/VisualCore/Sources/VisualCoreScenes/`: one new file per accepted lift, with tests (final names at plan):
  `Pickable+Slices.swift` (L2, L4), `Mesh+MergedOrFirst.swift` (L4), `TwistInputSettings.swift` (L3); L5 is one
  method in the existing `TwistControlSession.swift`. L1 is
  `DrawnStatePacer.swift` of R03-G18-06 (in `VisualCoreParameters`).
- `PhotonOrchard/Scene/PhotonOrchardPicking.swift`: the pickables of a snapshot, the prism's ring, the pick's target.
- `PhotonOrchard/Scene/PhotonOrchardInteraction.swift`: the controller, selection and pending turn.
- `PhotonOrchard/Scene/PhotonOrchardInputMap.swift`: keys and commands, elements, readings, refusal texts, settings.
- `PhotonOrchard/Experience/PhotonOrchardInputView.swift`: the thin adapter over `SceneInteractionView`.
- `PhotonOrchard/SceneTests/PhotonOrchardInteractionTests.swift` with `Fixtures/interaction-transcripts.json`, and
  `PhotonOrchard/SceneTests/PhotonOrchardHighlightTwinTests.swift`.
- `PhotonOrchard/ExperienceTests/PhotonOrchardInputTests.swift` and `PhotonOrchardHighlightParityTests.swift`.
- `docs/apps/photon-orchard/stills-input/ios27/`: nine PNGs and `SHA256SUMS`.
- Repair commit (L5): the input map and the interaction suite of the eight recorded twist games, and their
  `docs/apps/<game>/package-manifest.json`.
- Edits: `OrchardShading.swift`, `PhotonOrchardShaders.swift` and `PhotonOrchardLitDrawing.swift` (highlight, settable
  camera, prism order from its eye); `ColorVaultsPicking.swift` and `ColorVaultsInputMap.swift` where a lift replaces
  their copy; `Packages/ExperiencesRound03/Package.swift` (VisualCoreUI for the experience target, the fixture
  resource); the `docs/api` baseline; `README.md` and `docs/automatedtesting.md`.

Paths beginning with `PhotonOrchard/` are under `Packages/ExperiencesRound03/`.

## Traceability

| Requirement | User story | Success criterion |
|---|---|---|
| FR-R03G1706-001, 003 | US1 | SC-001, SC-006 |
| FR-R03G1706-002 | US1, US3 | SC-002 |
| FR-R03G1706-004 | US2, US3 | SC-002, SC-004 |
| FR-R03G1706-005 | US3 | SC-003 |
| FR-R03G1706-006 | US3 | SC-007 |
| FR-R03G1706-007, 008 | US4 | SC-004 |
| FR-R03G1706-009 | US2, US5 | SC-005 |
| FR-R03G1706-010 | US1, US4 | SC-001, SC-004, SC-006 |
| FR-R03G1706-011 | US5 | SC-008 |
| FR-R03G1706-012 | all | SC-006, SC-007 |

**Handed on**: R03-G17-07 — the colour-free clue of a prism's shift, onboarding. R03-G17-08 — `qualityTiers` 4.
R03-G17-10 — the presenter: the cues, the 44-point buttons, the drawn-state pacer kept over a level change, the frame
index at 60 per second, the drawn snapshot for the input view, Increase Contrast. X-R03-G17 — the iOS 26.5 runs.

## Assumptions

- The presenter (frame loop, HUD, registration) arrives later; this feature supplies the pieces it composes.
- The caller supplies ticks that rise by at least 1 per applied action, and a frame index that counts frames at 60 per
  second. At 60 or fewer drawn frames per second it rises by 1 per drawn frame; a faster display scales it. That belongs
  to the presenter of R03-G17-10.
- The authored view of `SphereFraming` stays yaw 0.6 and pitch 0.35; another view would change the model's figures and
  the reason for the ring axis.
- The figures marked "(model)" use simplified shapes; if the plan's probe on real meshes contradicts one, the probe wins
  and this text is corrected.
- The impossible-play cases use `r03-g17-cx-twin` of the R03-G17-01 tests, rebuilt in the scene tests; the stored
  curriculum holds no impossible level. The text of a lost beam alone uses `r03-g17-cx-loop` in the same way: no stored
  level was found that loses a beam with every fruit ripe. The probe confirms its start with the Swift core first.
