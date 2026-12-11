# Feature Specification: R03-G08-07 — Phase Prism: Onboarding, progression and accessibility

**Feature Branch**: `r03-g08-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G08-07 (migration ledger, game feature of experience R03-G08) · FR-R03G0807-###,
SC-R03G0807-###, T-R03G0807-###

**Input**: the archived R03-G08-07 `/speckit-specify` prompt (`python3 scripts/planning_index.py prompt --feature
R03-G08-07 --stage specify --override`) with the canonical overrides of the invocation. Product intent: "Route coherent
light packets through wave-splitting chambers." Feature contract: "Build multi-step tutorial, level selection, reliable
feedback, reduce flashing, color-independent clues." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios
and phases (in this game: a packet of integer harmonic h sees the phase (h · arm + dial) mod 4 in each chamber, and the
intensities are exact fractions n ÷ 4^layer); solver basis: bounded integer enumeration with an exact judgement.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Phase Prism targets of
  `Packages/ExperiencesRound03` (experience R03-G08) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G08, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts already in VisualCore are reused unchanged
  (modelled on R03-G07-07, the seventh round-three game that adopted them):
  - `LevelProgressRules`, `LevelProgress<Rules>` (with `ideaCard(levelID:notes:enabled:)` and
    `cardNotes(catalogNotes:)`), `LevelOpenRefusal`, `LevelProgressError`, `LevelList<Rules>`, `LevelState`,
    `LevelListEntry` and `HintLadder` (VisualCoreSimulation);
  - `GuideHintRoute` with `GuidePlayEnd` (VisualCoreSimulation);
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` with
    `restored(contract:events:step:)` and `instruction(in:levels:levelID:enabled:text:)` (VisualCoreSimulation);
  - `GuideSentences` (`outOfMoves`, `nothingToAcknowledge`, `notEnoughMoves`, `noAnswerInTime`,
    `marksNeedRenderer(_:)`, `clueNotice(_:cluesOn:fallbackActive:)`) (VisualCoreSimulation);
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort` (with `heldBeat(_:)`), `GuideCameraTransition`,
    `GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration` and `GuideCelebrationClock` (VisualCoreExperience),
    and the guide panel with its note line and the level list view (VisualCoreUI);
  - `ClueShape`, `CluePattern`, `SurfaceClue` with its GLSL twin `vc_clueSurface` (`vc/clue3d.glsl`), and
    `SurfaceClueMark` (lifted in R03-G07-07) (VisualCoreParameters), and the per-draw clue uniform writer
    `SurfaceClueUniforms` (VisualCoreRendering);
  - the aspect-aware first view of `SphereFraming` and the shared `SphereFramer`, already used by the R03-G08-06
    interaction.

  Any further body Phase Prism would otherwise copy from an earlier game is lifted the same way (decided in the plan;
  candidates are named under "Proposed files").
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  `FlashLimiterModel` (VisualCoreEffectsGraph) and `GlowSetting.graph(reduceFlashing:)`; `AccessibilityChoice`
  (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`.
- **Persistence is R03-G08-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G08-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G08-05 (pass): the lit look — frosted glass chamber bodies with a thin film per dial, frosted white pointers,
    source emitters and light beads in the packet colour (cyan, magenta, amber for packets 1, 2, 3) with the facet glow
    times a travelling shimmer, gold target rings that shine when full (emissive, uncapped) and stay dim (linear
    luminance capped at 0.25) when not, trap cages of steel tinted towards warning red when lit, and the solved glow;
    the part codes of `PrismPartCodes` (light p: facet code f + 1 at scale 64; rings: ring code r + 1 at scale 32;
    cages: trap code t + 1 at scale 16; chamber i: body 0, arm marks 1, hub or lock 2, pointer 3 at scale 8; source p:
    emitter 0, harmonic marks 1, collar 2 at scale 8), the CPU twin `PrismShading` and its GLSL mirror, `setBeat`,
    `setReduceMotion` holding the beat at 0, `setReduceFlashing`, the lit stills.
  - R03-G08-06 (pass 2026-12-11): the pure interaction controller on the shared twist-control flow (turn a chamber's
    phase dial or a source's harmonic dial one step per gesture with a live preview of the re-lit crystal; fixed
    chambers and one-harmonic packets shown as locked without an action), depth picking of chambers, sources, rings,
    cages and light beads (the front packet first), a bounded orbit with an aspect-kept reset, the code-range highlight
    with highlight variants of the lit programs, the keyboard map, the VoiceOver elements (an adjustable element per
    dial, a static element per ring and cage; readings "Chamber i + 1, layer k, lanes a and a + 1, adjustable, arm m,
    pointer right, 2 of 4", "Packet p + 1 cyan, lane l, harmonic h, k of n", "Bead for packet p + 1 at layer k, lane l:
    needs full, has n of 4^k, dim", "Trap at layer k, lane l: dark"), the commit announcements ("Not solved yet —
    packet p + 1's bead at layer k, lane l has n of 4^k", "… lights the trap at layer k, lane l", "No setting solves
    this crystal"), the UIKit input view and pinned interaction digests (`84f45f7d…`).
- **Content reused unchanged (R03-G08-03):** the 100-level curriculum `pp-001` … `pp-100` in 5 bands of 20
  (first-light, traps, harmonics, two-packets, wide-crystals). Each band opens with 2 authored levels carrying a
  teaching idea and a note (ideas `beads`, `turnBack`, `trap`, `fixedChamber`, `harmonicDial`, `arm`, `twoPackets`,
  `sharedChamber`, `wideCrystal`, `practice`); every entry carries its certified witness, contrast and budget. Levels
  have 2 … 6 lanes, 2 … 8 layers, 1 … 9 chambers, 1 … 3 packets and 0 … 6 traps; the longest witness is 10 turns; no
  campaign level is certified impossible.
- **Rules reused unchanged (R03-G08-01, R03-G08-02):** `PhasePrismPlay` with the actions `phase(chamber:direction:
  tick:)` and `harmonic(packet:direction:tick:)` (one move each), `undo`, `redo`, `restart` and `commit`; outcomes
  `open`, `failedCommit(PrismJudgement)`, `solved` and `impossible`; judgements `solved`, `beadDim(packet:layer:lane:
  numerator:denominator:)`, `trapLit(trap:packet:numerator:denominator:)` and `impossible`; refusals
  (`PrismRejectReason`) with their cues `shakeDial`, `lockDial`, `flashBudget` and `none`;
  `PhasePrismSolver.solve(_:start:budget:)` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target setting and the ±1 turns
  (`PrismMove`: variable `chamber(i)` or `harmonic(packet:)`, direction) that reach it from the start it was given.

## Clarifications

### Session 2026-12-11

Five questions, answered autonomously under the owner's standing delegation (resolve every open choice with
deterministic behaviour and existing project patterns, record the rejected alternatives). Public APIs checked in code on
2026-12-11: `PrismWitness` (`target: PrismSetting`, `moves: [PrismMove]` with `variable: PrismVariable` (`chamber(_:)`
or `harmonic(packet:)`) and `direction`, `moveCount`), `PhasePrismSolver.solve(_:start:budget:)`,
`PhasePrismCrystal.judge(_:_:)` and `stepped(_:_:variable:direction:)`, `PrismJudgement`, `PrismCue` (`shakeDial`,
`lockDial`, `flashBudget`, `none`), `PrismPartCodes`, the scene records (`PrismRingRecord`: packet, layer, lane,
numerator, full; `PrismCageRecord`: trap, layer, lane, lit, packet), the `PhasePrismSceneCompiler` constants (emitter
radius 0.10, light bead radius 0.05 + 0.11 · t, ring band 0.17 … 0.20 with half height 0.03, cage bar radius 0.025), the
R03-G08-06 pointer words (`up`, `right`, `down`, `left` for dials 0 … 3), `SurfaceClue`, `SurfaceClueMark`, `ClueShape`
(circle, square, triangle, diamond, hexagon, plus), `CluePattern` (solid, stripes, dots, crosshatch), `GuideRefusalCue`
(`shake`, `lock`, `flashBudget`, `none`) with `GuideCuePresentation` and
`SphereFraming.authoredCamera(centre:radius:aspect:)`.

- Q: Which clue does each part carry, and how large is a clue cell? → A: light beads and source emitters carry their
  packet's clue: packet 1 circle solid, packet 2 triangle stripes, packet 3 square dots, cell 0.10 world units (one
  glyph spans the smallest bead's diameter, 2 × 0.05, and half an emitter's); a target ring carries diamond solid while
  full and diamond stripes while not full, cell 0.06 (the band's height, 2 × 0.03); a trap cage carries plus dots while
  dark and plus crosshatch while lit, cell 0.05 (a bar's diameter, 2 × 0.025); all use antialias 0.08 cell units and
  darken the linear colour by 0.45 × coverage, as Bessel Fountain does. The 7 (shape, pattern) pairs are distinct.
  Rejected: one clue per packet on rings too (a ring's packet is already in its reading, and a ring needs its state);
  hue-glyph clues (they still lean on hue); a clue on the chambers (their dial is already shown by the pointer's
  direction).
- Q: What does a ring's shortfall say, and when is a play out of moves? → A: the shortfall of a ring that is not full is
  m = 4^k − n, n its record's numerator at the drawn setting and k its layer, spoken "short by m of 4^k" with 4^k
  written out; a full ring adds nothing. A play is out of moves when its outcome has not ended and its moves spent
  equal the budget; the shared out-of-moves sentence then replaces any judgement sentence, since no turn is possible.
  Rejected: a shortfall as a fraction of full ("half") (inexact for 3 of 16); keeping the judgement sentence when out of
  moves (it suggests a turn the budget refuses).
- Q: How do the hint sentences word a chamber turn, a harmonic turn and the target? → A: a chamber turn +1 is "Turn
  chamber i + 1 forward one step." (a quarter turn clockwise, dial + 1 mod 4), −1 "… back one step."; a harmonic turn
  +1 is "Turn packet p + 1's harmonic dial forward one step." (the next entry of its allowed list, wrapping, as
  `PhasePrismCrystal.stepped` does), −1 "… back one step."; the level-3 target is "Set chamber i + 1's pointer to
  <word> (k steps)." with the R03-G08-06 pointer word of the witness target's dial, or "Set packet p + 1 to harmonic h
  (k steps)." with the target harmonic value; k is the number of the witness's turns of that variable ("(1 step)" for
  one). Level 1 is "Work on chamber i + 1." or "Work on packet p + 1's harmonic.". Rejected: "Raise/Lower" for
  harmonics (the dial wraps, so "raise" can lower the value); naming the dial number instead of the pointer word (the
  scene shows the pointer, not a number).
- Q: Which points must the first view keep 22 points inside the edges? → A: from the start snapshot, the centre of every
  chamber body, every source emitter, every target ring and every trap cage, at the positions the R03-G08-04 compiler
  places them, projected with the shared aspect-aware authored camera of the snapshot's bounding sphere at the view's
  aspect (`SphereFraming.authoredCamera(centre:radius:aspect:)`, the camera the R03-G08-06 interaction resets to).
  Rejected: every vertex (the frame may touch the margin without hiding a control); the light beads (they move with
  the setting and lie on the lanes the other points already bound).
- Q: How are the `shakeDial` and `lockDial` cues presented, with and without Reduce Motion? → A: `shakeDial` maps to the
  shared `shake` (0.25 s) and `lockDial` to the shared `lock` (a 0.25 s wobble), and the R03-G08-06 lock mark over the
  dial stays for 0.5 s; with Reduce Motion the shared presentation drops the shake and the wobble and the lock mark is
  shown without fading; `flashBudget` pulses the counter, or takes the outlined counter for 1 s with Reduce Flashing.
  Rejected: a lock-mark flash in the shader (a luminance step Reduce Flashing would have to remove again); mapping
  `lockDial` to `none` (the lock would lose its motion cue for players who keep motion on).

## Product meaning

A new player meets a glowing crystal: lanes of light running down through layers of frosted chambers, gold rings
waiting under some facets and steel cages over others. Without a manual, the player must learn that turning a chamber's
dial changes how it splits the light between its two lanes, that a dial turns both ways and one step back can be
shorter than three forward, that a caged facet must stay dark, that a locked chamber never turns, that a packet's
harmonic changes the phase every armed chamber shows it, that a longer arm multiplies the harmonic, that two packets
share the crystal and sometimes the same chamber, and that a wide crystal is read packet by packet. This feature
teaches that by playing, lets the player choose where to play next among 100 levels, explains every outcome in plain
words, and makes the game fully playable for players who cannot rely on colour or brightness, who are sensitive to
flashing or motion, who use VoiceOver, or who hold the phone upright.

Today three things are told by colour or brightness alone: which packet a light bead or source belongs to (cyan,
magenta, amber), whether a target ring is full (bright gold against dim gold) and whether a trap is lit (a red tint on
steel). All three must become readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Phase Prism. Level 1 shows one short instruction at a time. Each instruction completes when
the player does what it asks, and the next one appears. When a band's authored level introduces a new idea (a trap, a
fixed chamber, the harmonic dial, an arm, two packets, a shared chamber, a wide crystal, a practice level), a one-line
card names the idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the turn-and-check loop, nor that a dial turns both
ways.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Sweep around a chamber to turn its
   dial, or select it and use the arrows." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted turn, **Then** the instruction becomes "When
   every gold ring is full and every cage dark, press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "Dials turn both ways: one step back
   can beat three forward." and it completes when level 2 is solved; then "Undo, Redo and Restart are free; only turns
   use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its catalog
   note ("A trap must stay dark: send the light around it and bring it back.") once; on a later visit no card appears.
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

After every check the player reads (and hears) exactly why the crystal shone or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each status kind a level state that produces it is checked against its exact sentence;
hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios** (chambers, packets and layers are numbered from 1 for the player and lanes from 0, as in the
R03-G08-06 readings; intensities are exact fractions "n of 4^k" with 4^k written out):

1. **Given** a check that ends `failedCommit(beadDim(packet: 0, layer: 2, lane: 0, numerator: 8, denominator: 16))`,
   **Then** the text is "Packet 1's bead at layer 2, lane 0 gets 8 of 16: it needs full light."
2. **Given** `failedCommit(trapLit(trap: 0, packet: 1, numerator: 4, denominator: 16))` on a trap at layer 2, lane 3,
   **Then** the text is "Packet 2 lights the trap at layer 2, lane 3 with 4 of 16: it must stay dark."
3. **Given** `solved`, **Then** "Every ring is full and every cage dark: the crystal shines."; **given** every move of
   the budget spent on an open play, **then** "Out of moves — undo or restart to keep playing" (the shared text);
   **given** `impossible`, **then** "No setting solves this crystal."
4. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the dial to work on ("Work on chamber 3." or "Work on packet 2's harmonic."), then the first turn ("Turn chamber 3
   forward one step.", "Turn chamber 3 back one step.", "Turn packet 2's harmonic dial forward one step." or "Turn
   packet 2's harmonic dial back one step."), then the exact target of that dial ("Set chamber 3's pointer to right (2
   steps)." or "Set packet 2 to harmonic 4 (1 step)."); each is taken from the witness solved from the current setting:
   the variable and direction of its first turn, that variable's target value and the number of the witness's turns of
   that variable.
5. **Given** the current setting already solves, **Then** the hint is "The crystal would shine: press Check."
6. **Given** the fewest turns to an answer exceed the moves left, **Then** the hint is the shared "Not enough moves
   left to reach an answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell cyan from magenta from amber, bright gold from dim gold or red-tinted steel from plain steel
can still see which packet every light bead and source belongs to, which rings are full and which cages are lit.

**Why this priority**: in two- and three-packet levels the packets are told apart by colour alone, and the rings and
cages are the whole goal and hazard of every level; shown by hue and glow alone, the game is unreadable for a player
with a colour vision deficiency, low contrast vision or in greyscale.

**Independent Test**: render the lit stills of three levels at a non-solving setting in greyscale and check that every
light bead and source carries its packet's clue, every ring and cage the clue of its state, that equal clues mean equal
kinds and states, and that the accessibility values name the state of every ring and cage.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** every light bead and every source emitter carries its packet's clue: three distinct
   shape-and-pattern clues for packets 1, 2 and 3.
2. **Given** clues on, **Then** every target ring carries a state clue, full or not full, two distinct clues; and every
   trap cage a state clue, dark or lit, two distinct clues; no clue of one kind equals a clue of another kind.
3. **Given** clues on, **Then** the frame, the chamber bodies, pointers, arm marks, hubs and locks, the harmonic marks,
   collars and the backdrop carry no clue.
4. **Given** VoiceOver, **Then** a ring that is not full carries, after its R03-G08-06 value, the hint naming its
   shortfall to full light ("Short by 8 of 16."), so the puzzle can be followed by ear; a cage's value already names
   the packet that lights it.
5. **Given** a previewed (pending) turn, **Then** the clues show the drawn setting, the same one the ring glow and the
   cage tint show, and change on the same frame.
6. **Given** the clue setting resolved off (following the system with Differentiate Without Color off), **Then** no
   clue is drawn and the frame equals the R03-G08-05 lit frame (and the R03-G08-06 highlight frame while a selection
   is shown).

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion, and a player
holding the phone upright sees the whole crystal when a level opens.

**Why this priority**: required for safe premium play; the solved glow is the game's signature and must not exclude
anyone, and a crystal whose chambers start off screen hides half the puzzle.

**Independent Test**: run the solve celebration, the refusal cues and the shimmer with Reduce Flashing and Reduce
Motion on, and check the luminance trace and the cue list; project the chambers, sources and rings of the curriculum at
the first view of a portrait and a landscape phone viewport.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph.
2. **Given** Reduce Flashing on, **When** a turn is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a turn is refused with `shakeDial` or `lockDial`, **Then** the dial does not
   shake and the lock mark shows without fading; the refusal is still shown and announced.
4. **Given** Reduce Motion on, **Then** the shimmer holds still at beat 0 (the drawing's existing `setReduceMotion`)
   and the camera cuts instead of gliding when the view resets or a level opens.
5. **Given** any of the 100 levels opened on a 390 × 844 portrait or an 844 × 390 landscape view, **Then** the centre of
   every chamber body, source emitter, target ring and trap cage (clarification 4) projects at least 22 points inside
   every edge of the view, and the reset view returns to that first view.

---

### Edge Cases

- **Tutorial during a refused action**: a refused turn, and a gesture the interaction stops before sending (a locked
  dial, a spent budget), is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or impossible play**: solved gives "The crystal shines."; impossible gives "No setting solves this
  crystal."
- **Hint past the solver budget** (`undecided`): the shared "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "No setting solves this
  crystal."
- **A hint on a fixed chamber or the harmonic of a one-harmonic packet**: the witness turns only adjustable dials, so
  no hint names one.
- **A witness whose first variable needs one turn**: the level-3 hint says "(1 step)".
- **A harmonic dial that wraps**: a harmonic turn moves to the next or previous entry of the packet's allowed list,
  wrapping as `PhasePrismCrystal.stepped` does; the hint names the target harmonic value, not its list index.
- **A failed check after which the player turns a dial**: the outcome returns to `open`, and the status sentence is
  cleared until the next check.
- **A light bead hidden behind another packet's bead** (the front packet is picked first): it still carries its
  packet's clue and its reading; the first-view check projects centres, not visibility.
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G08-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no clue path; the accessibility values still name every
  packet and state, and while it draws with clues on the guide panel shows the shared notice, "Crystal marks need the
  full renderer."
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every crystal shines".
- **Square, landscape and portrait views of the same level**: the first view fits the bounding sphere in the narrower
  direction; at a square or wider view it is exactly the R03-G08-04 authored camera.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0807-001**: The tutorial MUST be a `TutorialContract` with id `phase-prism-basics` and exactly 4 steps in
  order: `turn` (`.move`), `check` (`.solveLevel("pp-001")`), `back` (`.solveLevel("pp-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted turns (`moved`), solves
  (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and only while the
  tutorial setting is on.
- **FR-R03G0807-002**: The first opening of each authored level whose idea is not `beads` or `turnBack` (levels 21, 22,
  41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which cards were
  seen.
- **FR-R03G0807-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Phase Prism MUST configure the shared rule, not re-implement it.
- **FR-R03G0807-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0807-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind (bead dim, trap lit, solved, impossible) with packets, layers, lanes and exact intensities filled in (US3
  scenarios 1 … 3), and an open play with every move spent MUST have the shared out-of-moves sentence in place of any
  judgement sentence (clarification 2). The sentence MUST be shown and announced and never depend on colour. It is the
  status line that stays on screen; the R03-G08-06 commit announcements stay unchanged.
- **FR-R03G0807-006**: Hints MUST come in three levels (dial; first turn; exact target of that dial) computed by
  `PhasePrismSolver.solve(level, start: currentSetting)` through the shared `GuideHintRoute`. The witness's first turn
  gives the variable and direction; the witness target gives that variable's value (a chamber's pointer word, a packet's
  harmonic), and the count of the witness's turns of that variable its step count (clarification 3). Hints MUST NOT
  change the play state, the move count or the fingerprint; the shared hint ladder resets to level 1 after any accepted
  action, undo, redo or restart.
- **FR-R03G0807-007**: The special hints of US3 scenarios 5 and 6 and the edge cases (`undecided`, `unsolvable`,
  solved, impossible) MUST each have one fixed sentence, the shared ones from `GuideSentences`. The cost of the fastest
  answer is the witness's turn count from the current setting, compared with the moves left (budget minus moves
  spent).
- **FR-R03G0807-008**: When the `clues` setting resolves to on, every light bead and source emitter MUST carry its
  packet's clue, every target ring the clue of its state at the drawn setting (full, not full) and every trap cage the
  clue of its state (dark, lit), drawn with the shared `SurfaceClue` as a darkening of 0.45 × coverage with antialias
  0.08 cell units through the shared `SurfaceClueUniforms`; two clued parts MUST carry the same clue exactly when they
  are of the same kind (packet marks of one packet, rings, cages) in the same state. Packet 1 circle solid, packet 2
  triangle stripes, packet 3 square dots (cell 0.10 world units); ring full diamond solid, not full diamond stripes
  (cell 0.06); cage dark plus dots, lit plus crosshatch (cell 0.05) (clarification 1). The frame, chamber parts,
  harmonic marks, collars and backdrop carry no clue.
- **FR-R03G0807-009**: The VoiceOver element of a ring that is not full MUST carry the hint "Short by m of 4^k." (its
  value stays the R03-G08-06 reading, which the R03-G08-06 interaction suite requires to contain the element value;
  analyze amendment A1); a full ring has no hint, m = 4^k − n from `PhasePrismCrystal`'s exact intensity of its packet
  at its facet; the R03-G08-06 tap reading of a ring (the announcement its pinned transcripts hash), labels, dial
  values, cage, source and light readings, actions and key table MUST stay unchanged.
- **FR-R03G0807-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve and `flashBudget` the outlined counter; the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `GlowSetting.graph(reduceFlashing: true)`. The cue
  mapping is `shakeDial` → `shake`, `lockDial` → `lock` with the R03-G08-06 lock mark kept, `flashBudget` →
  `flashBudget`, `none` → `none` (clarification 5). When the
  shell's Reduce Motion resolves to on, the shake, the lock fade, the shimmer and camera glides MUST be replaced as in
  US5.
- **FR-R03G0807-011**: The progress MUST be the shared `LevelProgress` with Phase Prism's ids, cards, tutorial length
  and reason code `r3-g08.progress`: schema 1, one canonical encoding whose SHA-256 is stable across the host and both
  simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix, Ripple Clockwork,
  Prism Symphony, Harmonic Archipelago, Color Alchemy Spires, Gradient Locksmith and Bessel Fountain progress digests
  MUST stay unchanged. The settings of the input schema MUST be applied without changing the play state or the
  progress, and every model in this feature MUST be deterministic (no clock, random source or device state; the caller
  passes the system accessibility flags).
- **FR-R03G0807-012**: The first view of a level MUST fit the level's bounding sphere in the narrower direction of the
  view through the shared aspect-aware framing (US5 scenario 5); at an aspect of 1 or wider it MUST equal the
  R03-G08-04 authored camera exactly, so the R03-G08-05 look digest and lit stills and the R03-G08-06 interaction
  digests stay as pinned. Real GL stills of the clue frames of three levels, of the Reduce Flashing celebration end
  frame and of a portrait first view MUST be captured offscreen on both simulator runtimes and stored as PNG evidence
  with their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw packet and state clues; `.system` follows the system setting. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller, as is the view's aspect for the first view. The R03-G08-06 input settings
(touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder and route, tutorial helpers, sentences and comfort** (VisualCore, reused
  unchanged): as in the overrides.
- **Prism progress rules**: the configuration of the shared progress — ids `pp-001` … `pp-100`, band size 20, the 8
  idea-card ids, tutorial length 4, reason code `r3-g08.progress`.
- **Prism tutorial**: the `phase-prism-basics` contract, the idea cards and the texts keyed by step id.
- **Prism feedback**: the status sentences, hint levels and hint sentences.
- **Prism clue set**: the packet clue of every light bead and source and the state clue of every ring and cage of a
  level at a setting.
- **First view**: the authored camera of a level for a given view aspect (the shared aspect-aware framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0807-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused turns, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0807-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0807-003**: For every one of the 5 status kinds (bead dim, trap lit, out of moves, impossible, solved) there
  is a level state that produces it, and its sentence equals the table entry (5 of 5).
- **SC-R03G0807-004**: On all 100 catalog levels from their start, making the turn the level-2 hint names and asking
  again, repeatedly, solves the level within its budget; every level-3 hint gives the witness target of its variable,
  and every hint sentence names an adjustable dial of that level (100 of 100).
- **SC-R03G0807-005**: In greyscale stills of 3 levels (pp-021 at a setting that lights its trap; pp-061 at its start,
  two packets; pp-082 at its start, three packets and dim rings), the clue coverage of each clued part matches its
  `SurfaceClue` twin within 2/255, and two clued parts carry equal clues exactly when they are the same kind in the
  same state.
- **SC-R03G0807-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0807-007**: The canonical encoding of 6 Prism fixture progresses has the same SHA-256 on the host and both
  simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix, Ripple, Prism Symphony,
  Archipelago, Spires, Locksmith and Fountain progress digests are unchanged.
- **SC-R03G0807-008**: On all 100 levels at a 390 × 844 and an 844 × 390 view, every chamber body, source emitter,
  target ring and trap cage centre (clarification 4) projects at least 22 points inside every edge of the first view
  (200 of 200 views); at a square view the first view equals the R03-G08-04 camera bit for bit, and the R03-G08-05 look
  digest, lit stills and the R03-G08-06 interaction digest and input stills are unchanged. GL stills of the clue frames
  (3 levels), the Reduce Flashing celebration end frame and a portrait first view are stored per runtime with their
  SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc/clue3d.glsl` (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms per part draw and clue variant
  programs compiled with the others; no texture, buffer or mesh is added, so the R03-G08-05 budgets per tier hold.
- **Performance.** A hint costs one bounded solve (at most 1,000,000 settings per level); the level list is O(100).
  Device timing is measured only after ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Prism file re-implements a shared piece; any new game-independent piece goes to VisualCore with its
  tests, `///` docs and API baseline, and its adopters keep every pin.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G08-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G08-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown (the shared "Nothing to acknowledge."); a
  hint request on a solved play ("The crystal shines.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is the shared grid of 44-point cells grouped by band, each cell with number, state symbol (lock,
    open ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list
    scrolls to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 7 clues (3 packet, 2 ring, 2 cage); at most
  the catalog's largest level (6 lanes, 8 layers, 9 chambers, 3 packets, 6 traps, 10 witness turns).

## Counterexamples (real cases the feature must catch)

1. **Two packets told by hue alone.** On pp-061 (the `twoPackets` level) a cyan and a magenta packet run through the
   same crystal; in greyscale their light beads and sources read as the same grey, so a player cannot tell which path
   a dim ring is waiting for. The packet clues (US4 scenario 1) and the readings, which name the packet, make it
   visible and audible.
2. **Locked behind one hard level.** With a strict chain, a player stuck on pp-062 (the `sharedChamber` level, one
   chamber that must suit both packets) could never reach band 5; the band rule opens pp-081 after 10 solved levels of
   band 4 (US2 scenario 3).
3. **Half lit looks lit.** On pp-001 one turn forward from the target leaves the bead at 8 of 16: the ring glows dimly,
   which on a bright screen or in greyscale is hard to tell from full. The not-full ring clue, the status sentence
   ("gets 8 of 16: it needs full light") and the ring's VoiceOver hint ("Short by 8 of 16.") say it is not done.

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed chamber or the harmonic of a one-harmonic
  packet.
- Two clued parts with equal clues that are of different kinds or in different states; a ring or cage clue whose state
  differs from the drawn ring glow or cage tint; a packet clue on a part of another packet.
- A first view at an aspect of 1 or wider that differs from the R03-G08-04 authored camera.
- A second copy of the progress, list, hint ladder or route, tutorial helpers, sentences, comfort, framing or surface
  clue logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the surface clue or its marks, the
clue uniform writer, the flash limiter, the accessibility choice, the hint route or the framing instead of using the
shared ones, if it copies the shared progress, list, hint, sentence or comfort code, or if it adds a second solver or a
second action set.

## Exit gates

- Host tests: the Prism progress configuration over solve sequences, the tutorial transcripts, the status sentences,
  hints on all 100 levels, the progress encoding and its refusals, the clue set, the ring shortfall values, the first
  view of all 100 levels at both phone aspects; the Helix, Ripple, Prism Symphony, Archipelago, Spires, Locksmith and
  Fountain progress, tutorial and feedback tests unchanged (they delegate to any lifted piece).
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still, the Reduce Motion frames, the portrait first-view still, the progress digest; the R03-G08-05 lit
  stills and R03-G08-06 input stills unchanged.
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- `PhasePrism/Core/PhasePrismProgress.swift` (the configuration of the shared progress and list),
  `PhasePrismFeedback.swift`, `PhasePrismTutorial.swift`.
- `PhasePrism/Scene/PhasePrismClues.swift`: the clue set and the comfort mapping.
- `PhasePrism/CoreTests/PhasePrismProgressTests.swift`, `PhasePrismFeedbackTests.swift`,
  `PhasePrismTutorialTests.swift`; `PhasePrism/SceneTests/PhasePrismCluesTests.swift`.
- `PhasePrism/Experience/PhasePrismGuideViews.swift` (level list and guide panel).
- `PhasePrism/ExperienceTests/PhasePrismGuideTests.swift`: simulator view tests and stills.
- Edits: `PhasePrismShaders.swift` and `PhasePrismLitDrawing.swift` (clue variants, celebration), `PrismShading.swift`
  (the clue overload of the CPU twin), the R03-G08-06 ring values in `PhasePrismInputMap.swift`, `Package.swift` if
  needed, README files.
- Shared (proposal, decided in the plan): any body Phase Prism would otherwise copy from an earlier game's guide layer
  (for example a per-owner clue table that colours several parts by one owner, or the pointer words of a quarter-turn
  dial), with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags and the view's aspect are passed in by the caller.
- Level ids are `pp-001` … `pp-100` in catalog order, as in R03-G08-03; the authored levels are the first two of each
  band (pp-001, pp-002, pp-021, pp-022, pp-041, pp-042, pp-061, pp-062, pp-081, pp-082).
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- The witness turns only adjustable dials, by ±1, and its target is the solving setting of fewest turns (R03-G08-02);
  a solve from the current setting gives the remaining turns.
- The figures of US3 scenarios 1 and 2 are read from the curriculum's contrasts (pp-001's contrast is
  `beadDim:0,2,0,8/16`) and checked in the host tests; the trap-lit example is a fixture setting, and any difference
  found there corrects this spec, not the test.
