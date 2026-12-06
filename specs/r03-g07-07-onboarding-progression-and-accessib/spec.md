# Feature Specification: R03-G07-07 — Bessel Fountain: Onboarding, progression and accessibility

**Feature Branch**: `r03-g07-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-07 (migration ledger, game feature of experience R03-G07) · FR-R03G0707-###,
SC-R03G0707-###, T-R03G0707-###

**Input**: the archived R03-G07-07 `/speckit-specify` prompt (`python3 scripts/planning_index.py prompt --feature
R03-G07-07 --stage specify --override`) with the canonical overrides of the invocation. Product intent: "Choose radial
wave modes that raise a fountain into a target sculpture." Feature contract: "Build multi-step tutorial, level
selection, reliable feedback, reduce flashing, color-independent clues." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i)
with quantized ratios and phases (in this game: a sum of radial drum modes at signed integer levels); solver basis:
bounded integer enumeration with an exact judgement.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Bessel Fountain targets of
  `Packages/ExperiencesRound03` (experience R03-G07) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G07, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts already in VisualCore are reused unchanged
  (modelled on R03-G06-07, the sixth round-three game that adopted them):
  - `LevelProgressRules`, `LevelProgress<Rules>` (with `ideaCard(levelID:notes:enabled:)` and
    `cardNotes(catalogNotes:)`), `LevelOpenRefusal`, `LevelProgressError`, `LevelList<Rules>`, `LevelState`,
    `LevelListEntry` and `HintLadder` (VisualCoreSimulation);
  - `GuideHintRoute` with `GuidePlayEnd` (the hint dispatch lifted in R03-G06-07) (VisualCoreSimulation);
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` with
    `restored(contract:events:step:)` and `instruction(in:levels:levelID:enabled:text:)` (VisualCoreSimulation);
  - `GuideSentences` (`outOfMoves`, `nothingToAcknowledge`, `notEnoughMoves`, `noAnswerInTime`,
    `marksNeedRenderer(_:)`, `clueNotice(_:cluesOn:fallbackActive:)`) (VisualCoreSimulation);
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort` (with `heldBeat(_:)`), `GuideCameraTransition`,
    `GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration` and `GuideCelebrationClock` (VisualCoreExperience),
    and the guide panel with its note line and the level list view (VisualCoreUI);
  - `ClueShape`, `CluePattern` and `SurfaceClue` with its GLSL twin `vc_clueSurface` (`vc/clue3d.glsl`,
    VisualCoreParameters, R03-F08) and the per-draw clue uniform writer `SurfaceClueUniforms` (VisualCoreRendering,
    R03-G04-07);
  - the aspect-aware first view of `SphereFraming` and the shared `SphereFramer` (R03-G04-07, R03-G06-06), already
    used by the R03-G07-06 interaction.

  Any further body Bessel Fountain would otherwise copy from an earlier game is lifted the same way (decided in the
  plan; candidates are named under "Proposed files").
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  `FlashLimiterModel` (VisualCoreEffectsGraph) and `GlowSetting.graph(reduceFlashing:)`; `AccessibilityChoice`
  (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements` (with the R03-G07-06 `signed` and
  `decimal` numbers).
- **Persistence is R03-G07-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G07-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G07-05 (pass 2026-12-06): the lit look — the water sheet with its height glow, ripple and rising blaze; gold
    crowns that shine when passed and stay dim (linear colour capped at 0.25) when not; frosted lid panes tinted amber
    when touched; cool-white mode beads, cyan level spheres for a positive level and magenta discs for a negative one;
    pump tiles lit when used; the part codes of `FountainPartCodes` (crown c code c + 1, slab s code s + 1, emitter
    stand 0, mode beads 1 … m, level beads m + 1 … m + |ℓ|, pump tile j code j + 1); the CPU twin `FountainShading`
    and its GLSL mirror, `setReduceMotion` holding the beat at 0, `setReduceFlashing`, five lit stills.
  - R03-G07-06 (pass 2026-12-06): the pure interaction controller on the shared twist-control flow (sweep an emitter's
    plinth to step its mode, its column to step its level, one step per gesture with a live preview of the reshaped
    fountain; blocked dials of fixed and amplitude slots shown without an action; the level limit and pump predicted
    before sending), depth picking split by height, a bounded orbit with an aspect-kept reset, the code-range highlight
    with three highlight variants of the lit programs, the 16-key keyboard map, the VoiceOver elements (an adjustable
    element per dial, a static element per crown, slab and the pump; readings "Crown at ring 3: needs 0.50 to 1.25,
    height 0.75, reached", "Lid over rings 4 to 6: ceiling 1.50, touched at ring 5", "Pump 3 of 6 in use"), the
    UIKit input view and pinned interaction digests.
- **Content reused unchanged (R03-G07-03):** the 100-level curriculum `bf-001` … `bf-100` in 5 bands of 20
  (one-crown, two-slots, mode-dials, binding-pump, wide-basins). Each band opens with 2 authored levels carrying a
  teaching idea and a note (ideas `oneCrown`, `lower`, `twoSlots`, `lid`, `modeDial`, `fixedSlot`, `pumpBinds`,
  `trough`, `wideBasin`, `practice`); every entry carries its certified witness, contrast and budget. Basins have 8,
  12 or 16 rings; levels have 1 … 4 emitter slots (fixed, amplitude or full), 1 … 6 crowns and 0 … 4 lids; the
  longest witness is 12 steps.
- **Rules reused unchanged (R03-G07-01, R03-G07-02):** `BesselFountainPlay.apply(_:)` with the actions
  `step(slot:dial:direction:control:tick:)` (one move), `undo`, `redo`, `restart` and `commit`; statuses `playing`,
  `solved`, `blocked(crownUnmet(ring:) | lidContact(lid:ring:))` and `failed(noMovesLeft | impossible)`; refusals
  (`FountainRejectReason`) with their cues `shakeSlot`, `lockSlot`, `flashPump`, `flashBudget` and `none`; the
  judgement `BesselFountainBasin.judge(_:setting:)` (ring heights, crown states, lid contacts, pump in use, one
  reason); `BesselFountainSolver.solve(_:start:budget:)` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target setting and the ±1 steps
  (`FountainMove`: slot, dial, direction) that reach it from the start it was given.

## Clarifications

### Session 2026-12-06

Five questions, answered autonomously under the owner's standing delegation (resolve every open choice with
deterministic behaviour and existing project patterns, record the rejected alternatives). Public APIs checked in code
on 2026-12-06: `FountainWitness` (`target: FountainSetting`, `steps: [FountainMove]` with `slot`, `dial`,
`direction`, `stepCount`), `BesselFountainSolver.solve(_:start:budget:)`, `BesselFountainBasin.judge(_:setting:)`
(`crowns: [FountainCrownState]` with `crown`, `height`, `passed`), `FountainReason` (`crownUnmet(ring:)`,
`lidContact(lid:ring:)`), `FountainCue` (`shakeSlot`, `lockSlot`, `flashPump`, `flashBudget`, `none`), the scene
constants of `BesselFountainSceneCompiler` (ring pitch 0.25, height scale 2⁻¹², sleeve half width 0.05 and margin
0.01, slab margin 0.10 and thickness 0.05), `GuideRefusalCue` (`shake`, `lock`, `flashBudget`, `none`) and
`SurfaceClue` with `ClueShape` and `CluePattern`.

- Q: Which clue does each crown and lid carry, and how large is a clue cell? → A: a crown carries circle solid while
  reached, triangle stripes while too low (the triangle points up: raise the water) and square stripes while too high
  (a cap: lower it); a lid slab carries ring dots while clear and plus crosshatch while touched. Cells come from the
  scene geometry: a crown cell is 0.10 world units (the sleeve's width, 2 × 0.05, so one glyph spans a sleeve's
  height of 0.11 … 0.15 for the catalog's windows); a slab cell is 0.15 (its top face is at least 0.20 wide); both use
  antialias 0.08 cell units and darken the linear colour by 0.45 × coverage, as Harmonic Archipelago and Gradient
  Locksmith do. Rejected: a clue only on unmet crowns (a reached crown would read as an unclued part); arrows drawn as
  meshes (geometry changes the R03-G07-04 scene digests); one cell for both (a slab's thin side shows only fragments
  either way, its top face carries the glyph).
- Q: When is a crown too low or too high, and what distance does its value speak? → A: from the judgement at the drawn
  setting: too low when its ring's height is below `low`, too high when above `high`, reached otherwise (the
  judgement's `passed`); the distance is `low − height` or `height − high` in height units ÷ 1,024, two decimals
  ("raise by 0.25"). An unreadable setting (never reached in play: a wrong length or a mode outside the table) passes no
  crown and gives every crown the too-low clue and no distance clause. Rejected: the distance to the window's centre
  (it names a target the player need not reach); the distance in levels (a level moves every ring by a different
  height).
- Q: How do the hint sentences word a mode step, a level target and the step count? → A: a mode step +1 is "forward"
  (the next mode in the slot's allowed list, wrapping, as `BesselFountainPlay.stepped` does), −1 "back"; a level step
  +1 is "Raise …", −1 "Lower …". The level-3 target is the witness target's term of that slot, "Set slot s to mode m,
  level ℓ (k steps)." with ℓ by the shared signed numbers ("+2", "−1", "0") and k the number of the witness's steps
  whose slot is s (mode and level steps together; "(1 step)" for one). For an amplitude slot (one mode) the mode is
  still named. Rejected: naming the mode by its list index (the beads show the mode number); a separate sentence per
  dial (two hints for one slot).
- Q: Which points must the first view keep 22 points inside the edges? → A: from the start snapshot, every crown's
  sleeve at mid-height (y of (low + high) ÷ 2) at its ring radius in the four directions θ = 0, π/2, π, 3π/2 (the axis
  point for a ring-0 crown), the top centre of every emitter's plinth (the slot centre at y = b) and the top centre of
  every pump tile, projected with the shared aspect-aware authored camera of the snapshot's bounding sphere at the
  view's aspect (`SphereFraming.authoredCamera(centre:radius:aspect:)`, the camera the R03-G07-06 interaction resets
  to). Rejected: every vertex (the rim may touch the margin without hiding a control); the crowns' visibility (bf-041's
  inner crowns are covered by the fountain at the authored view, which framing cannot change).
- Q: How is the `flashPump` cue presented, given the lit drawing draws no pump flash? → A: through the shared
  `flashBudget` presentation applied to the HUD's pump readout ("Pump n of P"): it pulses normally and takes the bold
  outlined style for 1 s with Reduce Flashing; the pump tiles in the scene never flash. Rejected: a pump-tile flash in
  the shader (a new luminance step that Reduce Flashing would have to remove again); mapping it to `none` (a
  predicted pump overrun would lose its only visual cue).

## Product meaning

A new player meets a round basin of glowing water with up to four emitters standing on its rim. Without a manual, the
player must learn that an emitter's level steps up and down one at a time, that a negative level is not "less water"
but the same wave turned over (it lifts the rings the positive level sinks), that two emitters add their waves, that a
full emitter's mode dial changes the ring pattern, that a fixed emitter never changes, that the pump limits the total
level, that a crown wants the water inside its window and a lid wants it below its ceiling, and that a crown below the
water line asks for a trough. This feature teaches that by playing, lets the player choose where to play next among
100 levels, explains every outcome in plain words, and makes the game fully playable for players who cannot rely on
colour or brightness, who are sensitive to flashing or motion, who use VoiceOver, or who hold the phone upright.

Today a crown's state is shown by gold glow against a dim gold, a touched lid by an amber tint on frosted glass, and the
fountain's rise by a blaze. Whether an unmet crown needs the water higher or lower is not shown at all. Both must become
readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Bessel Fountain. Level 1 shows one short instruction at a time. Each instruction completes
when the player does what it asks, and the next one appears. When a band's authored level introduces a new idea (two
emitters, a lid, the mode dial, a fixed emitter, a binding pump, a trough, a wide basin, a practice level), a one-line
card names the idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the step-and-check loop, nor that a level can go below
zero.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Sweep sideways on an emitter's column
   to step its level, or select it and use the arrows." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted step, **Then** the instruction becomes "When the
   crest passes through every crown, press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "A level can go below zero: the
   sunken wave lifts the outer rings." and it completes when level 2 is solved; then "Undo, Redo and Restart are free;
   only steps use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its catalog
   note ("Two emitters add their waves: set both so the crest meets each crown at once.") once; on a later visit no
   card appears.
5. **Given** the tutorial setting is off, **When** level 1 opens, **Then** no instruction appears and play is
   unchanged.

---

### User Story 2 - Choose a level (Priority: P1)

The player sees the 100 levels grouped in 5 bands, each level marked locked, open or solved, and opens any open level.

**Why this priority**: progression is the spine of a 100-level premium game.

**Independent Test**: apply a sequence of solves to the progress model and compare the open set with the rule.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **Then** only level 1 is open.
2. **Given** level k solved (k < 100), **Then** level k + 1 is open.
3. **Given** 10 levels of band b solved (b = 1 … 4), **Then** the first level of band b + 1 is open even if the last
   level of band b is not solved.
4. **Given** a locked level, **When** the player tries to open it, **Then** it does not open, and the reason is shown
   and announced: "Locked: solve level k first." (k the previous level) or, for a band opener, "Locked: solve level k
   or 10 levels of band b." Nothing changes.
5. **Given** a solved level, **When** it is opened again, **Then** it starts fresh and its solved mark stays whatever
   the new play does.

---

### User Story 3 - Understand what happened (Priority: P1)

After every check the player reads (and hears) exactly why the fountain rose or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each status kind a level state that produces it is checked against its exact sentence;
hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios** (slots and levels are numbered from 1 for the player and rings from 0 at the jet, as in the
R03-G07-06 readings; heights are spoken in height units ÷ 1,024 with two decimals):

1. **Given** a check that ends `blocked(crownUnmet(ring: 3))` where that crown needs 570 … 1,082 and the water stands
   at 0 there, **Then** the text is "The crown at ring 3 needs 0.56 to 1.06 but the water stands at 0.00: raise it."
   (", lower it." when the water stands above the window).
2. **Given** `blocked(lidContact(lid: 0, ring: 1))` where the lid over rings 1 to 2 has its ceiling at 619 and the
   water stands at 640 at ring 1, **Then** the text is "The lid over rings 1 to 2 is touched at ring 1: the water
   stands at 0.63, above its ceiling 0.60."
3. **Given** `solved`, **Then** "Every crown is reached and no lid is touched: the fountain rises."; **given**
   `failed(noMovesLeft)`, **then** "Out of moves — undo or restart to keep playing" (the shared text); **given**
   `failed(impossible)`, **then** "No setting of the emitters raises this fountain."
4. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the emitter to work on ("Work on slot 2."), then the first step ("Raise slot 2's level one step.", "Lower slot 2's
   level one step.", "Turn slot 2's mode dial forward." or "Turn slot 2's mode dial back."), then the exact target of
   that slot ("Set slot 2 to mode 4, level −1 (3 steps)." or "… (1 step)."); each is taken from the witness solved
   from the current setting: the slot, dial and direction of its first step, that slot's target term and the number
   of the witness's steps of that slot.
5. **Given** the current setting already raises the fountain, **Then** the hint is "The fountain would rise: press
   Check."
6. **Given** the fewest steps to an answer exceed the moves left, **Then** the hint is the shared "Not enough moves
   left to reach an answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell gold from dim gold or amber from frosted white can still see which crowns are reached, which
way the water must move at every unmet crown, and which lids are touched.

**Why this priority**: the crowns and lids are the whole goal and hazard of every level; shown by glow and tint alone,
the game is unreadable for a player with a colour vision deficiency, low contrast vision or in greyscale.

**Independent Test**: render the lit stills of three levels at a non-raising setting in greyscale and check that every
crown and every lid slab carries the clue of its state, that equal clues mean equal states, and that the accessibility
values name the direction of every unmet crown.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** every crown sleeve carries a state clue: reached (the water inside its window), too low
   (the water below the window: raise it) or too high (above it: lower it), three distinct shape-and-pattern clues.
2. **Given** clues on, **Then** every lid slab carries a state clue: clear or touched, two distinct clues, and no clue
   of a lid equals a clue of a crown.
3. **Given** clues on, **Then** the water sheet, the emitters (whose level sign is already told by sphere and disc
   beads), the pump tiles and the basin rim carry no clue.
4. **Given** VoiceOver, **Then** an unmet crown's value adds, after the R03-G07-06 reading, the direction and distance
   to its window ("raise by 0.25" or "lower by 0.12"), so the puzzle can be solved by ear; a lid's value already names
   where it is touched.
5. **Given** a previewed (pending) step, **Then** the clues show the drawn setting, the same one the crown glow and lid
   tint show, and change on the same frame.
6. **Given** the clue setting resolved off (following the system with Differentiate Without Color off), **Then** no
   clue is drawn and the frame equals the R03-G07-05 lit frame (and the R03-G07-06 highlight frame while a selection
   is shown).

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion, and a player
holding the phone upright sees the whole basin when a level opens.

**Why this priority**: required for safe premium play; the rising blaze is the game's signature and must not exclude
anyone, and a basin whose emitters start off screen hides half the puzzle.

**Independent Test**: run the rise celebration, the refusal cues, the pump cue and the ripple with Reduce Flashing and
Reduce Motion on, and check the luminance trace and the cue list; project the crowns, emitters and pump of the
curriculum at the first view of a portrait and a landscape phone viewport.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph.
2. **Given** Reduce Flashing on, **When** a step is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing; **when** refused with `flashPump`, **then** the pump readout does
   the same instead of the pump tiles flashing.
3. **Given** Reduce Motion on, **When** a step is refused with `shakeSlot` or `lockSlot`, **Then** the emitter does not
   shake or wobble; the refusal is still shown and announced.
4. **Given** Reduce Motion on, **Then** the water's ripple holds still at beat 0 (the drawing's existing
   `setReduceMotion`) and the camera cuts instead of gliding when the view resets or a level opens.
5. **Given** any of the 100 levels opened on a 390 × 844 portrait or an 844 × 390 landscape view, **Then** every
   crown's four mid-height points, the top of every emitter's plinth and the top of every pump tile (clarification 4)
   project at least 22 points inside every edge of the view, and the reset view returns to that first view.

---

### Edge Cases

- **Tutorial during a refused action**: a refused step, and a gesture the interaction stops before sending (a blocked
  dial, a predicted level limit or pump overrun), is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved gives "The fountain has risen."; failed gives the failure sentence.
- **Hint past the solver budget** (`undecided`): the shared "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "No setting of the emitters
  raises this fountain."
- **A hint on a fixed slot or a mode dial of an amplitude slot**: the witness steps only adjustable dials, so no hint
  names one.
- **A witness whose first slot needs one step**: the level-3 hint says "(1 step)".
- **A level-0 target**: the level-3 hint says "level 0"; a positive level is written "+2", a negative one "−1" (the
  shared signed numbers).
- **A crown below the water line** (a trough crown, window below 0): its direction words follow its window like any
  other crown ("lower by 0.20").
- **A crown hidden behind the fountain from the camera** (bf-041's inner crowns at the first view): it still carries
  its clue, its reading and its direction; the first-view check projects its centre, not its visibility.
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G07-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no clue path; the accessibility values still name every
  state, and while it draws with clues on the guide panel shows the shared notice, "Crown marks need the full
  renderer."
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every fountain rises".
- **Square, landscape and portrait views of the same level**: the first view fits the bounding sphere in the narrower
  direction; at a square or wider view it is exactly the R03-G07-04 authored camera.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0707-001**: The tutorial MUST be a `TutorialContract` with id `bessel-fountain-basics` and exactly 4 steps
  in order: `step` (`.move`), `check` (`.solveLevel("bf-001")`), `lower` (`.solveLevel("bf-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted steps (`moved`), solves
  (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and only while the
  tutorial setting is on.
- **FR-R03G0707-002**: The first opening of each authored level whose idea is not `oneCrown` or `lower` (levels 21,
  22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which cards
  were seen.
- **FR-R03G0707-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Bessel Fountain MUST configure the shared rule, not re-implement it.
- **FR-R03G0707-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0707-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with rings, heights and lid spans filled in (US3 scenarios 1 … 3). An unmet crown's sentence MUST end with the
  direction the water must move. The sentence MUST be shown and announced and never depend on colour.
- **FR-R03G0707-006**: Hints MUST come in three levels (slot; first step; exact target of that slot) computed by
  `BesselFountainSolver.solve(level, start: currentSetting)` through the shared `GuideHintRoute`. The witness's first
  step gives the slot, dial and direction; the witness target gives that slot's mode and level, and the count of the
  witness's steps of that slot its step count (clarification 3). Hints MUST NOT change the play state, the move count
  or the fingerprint; the shared hint ladder resets to level 1 after any accepted action, undo, redo or restart.
- **FR-R03G0707-007**: The special hints of US3 scenarios 5 and 6 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence, the shared ones from `GuideSentences`. The cost of the fastest
  answer is the witness's step count from the current setting, compared with the moves left (budget minus moves
  spent).
- **FR-R03G0707-008**: When the `clues` setting resolves to on, every crown sleeve MUST carry the clue of its state at
  the drawn setting (reached, too low, too high) and every lid slab the clue of its state (clear, touched), drawn with
  the shared `SurfaceClue` as a darkening of 0.45 × coverage with antialias 0.08 cell units through the shared
  `SurfaceClueUniforms`; two clued parts MUST carry the same clue exactly when they are both crowns or both lids in
  the same state. The water, emitters, pump tiles and rim carry no clue. Crowns: reached circle solid, too low
  triangle stripes, too high square stripes, cell 0.10 world units; lids: clear ring dots, touched plus crosshatch,
  cell 0.15 (clarifications 1 and 2).
- **FR-R03G0707-009**: The VoiceOver element value of a crown MUST add, after the R03-G07-06 reading, "raise by h"
  or "lower by h" for an unmet crown, h the distance from the water's height to the nearer edge of its window (height
  units ÷ 1,024, two decimals), computed from `BesselFountainBasin.judge`; the R03-G07-06 tap reading of a crown (the
  announcement its pinned transcripts hash), labels, dial values, lid and pump readings, actions and key table are
  kept unchanged.
- **FR-R03G0707-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve, `flashBudget` the outlined counter and `flashPump` the outlined pump readout; the reduced curve MUST
  need no clipping by `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use
  `GlowSetting.graph(reduceFlashing: true)`. The cue mapping is `shakeSlot` → `shake`, `lockSlot` → `lock`,
  `flashBudget` → `flashBudget`, `flashPump` → `flashBudget` presented on the HUD's pump readout (clarification 5),
  `none` → `none`. When the
  shell's Reduce Motion resolves to on, the shake, wobble, ripple and camera glides MUST be replaced as in US5.
- **FR-R03G0707-011**: The progress MUST be the shared `LevelProgress` with Bessel Fountain's ids, cards, tutorial
  length and reason code `r3-g07.progress`: schema 1, one canonical encoding whose SHA-256 is stable across the host
  and both simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix, Ripple
  Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires and Gradient Locksmith progress digests MUST
  stay unchanged. The settings of the input schema MUST be applied without changing the play state or the progress,
  and every model in this feature MUST be deterministic (no clock, random source or device state; the caller passes
  the system accessibility flags).
- **FR-R03G0707-012**: The first view of a level MUST fit the level's bounding sphere in the narrower direction of the
  view through the shared aspect-aware framing (US5 scenario 5); at an aspect of 1 or wider it MUST equal the
  R03-G07-04 authored camera exactly, so the R03-G07-05 look digest and lit stills and the R03-G07-06 interaction
  digests stay as pinned. Real GL stills of the clue frames of three levels, of the Reduce Flashing celebration end
  frame and of a portrait first view MUST be captured offscreen on both simulator runtimes and stored as PNG evidence
  with their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw state clues; `.system` follows Differentiate Without Color. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller, as is the view's aspect for the first view. The R03-G07-06 input settings
(touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder and route, tutorial helpers, sentences and comfort** (VisualCore, reused
  unchanged): as in the overrides.
- **Fountain progress rules**: the configuration of the shared progress — ids `bf-001` … `bf-100`, band size 20, the 8
  idea-card ids, tutorial length 4, reason code `r3-g07.progress`.
- **Fountain tutorial**: the `bessel-fountain-basics` contract, the idea cards and the texts keyed by step id.
- **Fountain feedback**: the status sentences, hint levels and hint sentences.
- **Fountain clue set**: the state clue of every crown and lid slab of a level at a setting.
- **First view**: the authored camera of a level for a given view aspect (the shared aspect-aware framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0707-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused steps, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0707-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0707-003**: For every one of the 6 status kinds after a check (crown too low, crown too high, lid touched,
  out of moves, impossible, solved) there is a level state that produces it, and its sentence equals the table entry
  (6 of 6).
- **SC-R03G0707-004**: On all 100 catalog levels from their start, making the step the level-2 hint names and asking
  again, repeatedly, solves the level within its budget; every level-3 hint gives the witness target of its slot, and
  every hint sentence names an adjustable dial of that level (100 of 100).
- **SC-R03G0707-005**: In greyscale stills of 3 levels (bf-022 at its start, every crown reached and a lid touched;
  bf-042 at its start, crowns too low and too high next to a fixed emitter; bf-081 at its start, the wide basin with
  two lids), the clue coverage of each clued part matches its `SurfaceClue` twin within 2/255, and two clued parts
  carry equal clues exactly when they are the same kind in the same state.
- **SC-R03G0707-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0707-007**: The canonical encoding of 6 Fountain fixture progresses has the same SHA-256 on the host and
  both simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix, Ripple, Prism,
  Archipelago, Spires and Locksmith progress digests are unchanged.
- **SC-R03G0707-008**: On all 100 levels at a 390 × 844 and an 844 × 390 view, every crown's four mid-height points,
  the top of every emitter's plinth and the top of every pump tile (clarification 4) project at least 22 points inside
  every edge of the first view (200 of 200 views); at a square view the first view equals the R03-G07-04 camera bit
  for bit, and the R03-G07-05 look digest, lit stills and the R03-G07-06 interaction digest and input stills are
  unchanged. GL stills of the clue frames (3 levels), the Reduce Flashing celebration end frame and a portrait first
  view are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc/clue3d.glsl` (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms per part draw and clue variant
  programs compiled with the others; no texture, buffer or mesh is added, so the R03-G07-05 budgets per tier hold.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Fountain file re-implements a shared piece; any new game-independent piece goes to VisualCore with its
  tests, `///` docs and API baseline, and its adopters keep every pin.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G07-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G07-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown (the shared "Nothing to acknowledge."); a
  hint request on a solved play ("The fountain has risen.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is the shared grid of 44-point cells grouped by band, each cell with number, state symbol (lock,
    open ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list
    scrolls to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 5 state clues (3 crown, 2 lid); at most the
  catalog's largest level (16 rings, 4 slots, 6 crowns, 4 lids, 12 witness steps).

## Counterexamples (real cases the feature must catch)

1. **A touched lid told by tint alone.** On bf-022 (the `lid` level) the start passes both crowns while the water
   touches the lid over rings 1 to 2: every crown shines, nothing rises, and the only sign is an amber tint on frosted
   glass that reads as the same light grey in greyscale. The touched-lid clue (US4 scenario 2), the status sentence
   (US3 scenario 2) and the lid's reading make it visible and audible.
2. **Locked behind one hard level.** With a strict chain, a player stuck on bf-062 (the trough level, a crown below
   the water line) could never reach band 5; the band rule opens bf-081 after 10 solved levels of band 4 (US2
   scenario 3).
3. **The wrong way up.** On bf-002 (the `lower` level) the start's level +1 leaves the crown at ring 5 too low; a
   player who raises the level to +2 sinks the outer rings further, because mode 2 dips below zero from ring 4 out. A
   dim crown does not say whether the water is too low or too high; the too-low clue, "raise it" in the sentence and
   "raise by …" in the crown's value say which way the water must go, and the tutorial's third instruction says that
   a level below zero lifts the outer rings.

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed slot or the mode dial of an amplitude slot.
- Two clued parts with equal clues that are of different kinds or in different states; a crown clue whose state
  differs from the drawn crown glow.
- A first view at an aspect of 1 or wider that differs from the R03-G07-04 authored camera.
- A second copy of the progress, list, hint ladder or route, tutorial helpers, sentences, comfort, framing or surface
  clue logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the surface clue, the clue uniform
writer, the flash limiter, the accessibility choice, the hint route or the framing instead of using the shared ones,
if it copies the shared progress, list, hint, sentence or comfort code, or if it adds a second solver or a second
action set.

## Exit gates

- Host tests: the Fountain progress configuration over solve sequences, the tutorial transcripts, the status
  sentences, hints on all 100 levels, the progress encoding and its refusals, the clue set, the crown direction
  values, the first view of all 100 levels at both phone aspects; the Helix, Ripple, Prism, Archipelago, Spires and
  Locksmith progress, tutorial and feedback tests unchanged (they delegate to any lifted piece).
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still, the Reduce Motion frames, the portrait first-view still, the progress digest; the R03-G07-05 lit
  stills and R03-G07-06 input stills unchanged.
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- `BesselFountain/Core/BesselFountainProgress.swift` (the configuration of the shared progress and list),
  `BesselFountainFeedback.swift`, `BesselFountainTutorial.swift`.
- `BesselFountain/Scene/BesselFountainClues.swift`: the clue set and the comfort mapping.
- `BesselFountain/CoreTests/BesselFountainProgressTests.swift`, `BesselFountainFeedbackTests.swift`,
  `BesselFountainTutorialTests.swift`; `BesselFountain/SceneTests/BesselFountainCluesTests.swift`.
- `BesselFountain/Experience/BesselFountainGuideViews.swift` (level list and guide panel).
- `BesselFountain/ExperienceTests/BesselFountainGuideTests.swift`: simulator view tests and stills.
- Edits: `BesselFountainShaders.swift` and `BesselFountainLitDrawing.swift` (clue variants, celebration),
  `FountainShading.swift` (the clue overload of the CPU twin), the R03-G07-06 crown values in
  `BesselFountainInputMap.swift`, `Package.swift` if needed, README files.
- Shared (proposal, decided in the plan): any body Bessel Fountain would otherwise copy from an earlier game's guide
  layer (for example the window-direction words of a value against a low … high band, or a state-to-clue table that
  several games fill with the same shape), with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags and the view's aspect are passed in by the caller.
- Level ids are `bf-001` … `bf-100` in catalog order, as in R03-G07-03; the authored levels are the first two of each
  band (bf-001, bf-002, bf-021, bf-022, bf-041, bf-042, bf-061, bf-062, bf-081, bf-082).
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- The witness steps only adjustable dials, by ±1, and its target is the raising setting of fewest steps (R03-G07-02);
  a solve from the current setting gives the remaining steps.
- The level-1 crown of bf-001 at its start stands at height 0 at ring 3 (level 0 of mode 1); the figures of US3
  scenario 1 are read from the curriculum and checked in the host tests, and any difference found there corrects this
  spec, not the test.
