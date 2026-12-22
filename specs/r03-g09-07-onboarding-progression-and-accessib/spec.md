# Feature Specification: R03-G09-07 — Polar Waveglass: Onboarding, progression and accessibility

**Feature Branch**: `r03-g09-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-07 (migration ledger, game feature of experience R03-G09) · FR-R03G0907-###,
SC-R03G0907-###, T-R03G0907-###

**Input**: the archived R03-G09-07 `/speckit-specify` prompt (`python3 scripts/planning_index.py prompt --feature
R03-G09-07 --stage specify --override`) with the canonical overrides of the invocation. Product intent: "Tune radial and
angular wave modes to turn a disk into an iris pattern." Feature contract: "Build multi-step tutorial, level selection,
reliable feedback, reduce flashing, color-independent clues." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized
ratios and phases (in this game: each lens adds a petal wave of an integer petal count, an integer amplitude and a twist
in whole 15° steps to a base radius, sampled exactly on 24 spokes); solver basis: bounded integer enumeration with an
exact judgement.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Polar Waveglass targets of
  `Packages/ExperiencesRound03` (experience R03-G09) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G09, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts already in VisualCore are reused unchanged
  (modelled on R03-G08-07, the eighth round-three game that adopted them):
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
    `SurfaceClueMark` (VisualCoreParameters), the per-draw clue uniform writer `SurfaceClueUniforms`
    (VisualCoreRendering), and the spoken clue words lifted in R03-G08-07;
  - the aspect-aware first view of `SphereFraming` and the shared `SphereFramer`, already used by the R03-G09-06
    interaction.

  Any further body Polar Waveglass would otherwise copy from an earlier game is lifted the same way (decided in the
  plan; candidates are named under "Proposed files").
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  `FlashLimiterModel` (VisualCoreEffectsGraph) and `GlowSetting.graph(reduceFlashing:)`; `AccessibilityChoice`
  (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`.
- **Persistence is R03-G09-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G09-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G09-05 (pass 2026-12-11): the lit look — the petal rim glows in its palette's colour with brightness from its
    exact radius and a travelling shimmer; crest beads seated in a holding gate glow gold, misplaced beads stay dim
    amber, stray beads and crossed shards turn red below the glow, holding gates glow cyan, clear shards stay frosted;
    the disk is thin-film glass; five palette backdrops (moonglass, nacre, tidepool, aurora, ember); a glow pass scaled
    by the level's bloom with Reduce Flashing; four quality tiers; the part codes of `WaveglassPartCodes`, the CPU twin
    `WaveglassShading` and its GLSL mirror, `setBeat`, `setReduceMotion` holding the beat at 0, the lit stills.
  - R03-G09-06 (pass 2026-12-11): the pure interaction controller on the shared twist-control flow (sweep a lens's
    twist, petal or amplitude dial one step per gesture with a live preview; fixed dials answered without an action),
    depth picking of dials, crests, gates and shards split by part codes, a bounded orbit with an aspect-kept reset,
    the code-range highlight with four highlight variants, 16 keys, one VoiceOver element per dial, crest, gate and
    shard (readings "Lens 1 twist 3, 45°, adjustable", "Crest at spoke 6, 90°: radius 84, held by gate 1 (80 to 88)"
    or "… misplaced, gate 1 wants 80 to 88" or "… stray, no gate here", "Gate 1 at spoke 6, 90°, window 80 to 88,
    holds, crest radius 84" or "… no crest here, radius r" or "… crest radius r is outside", "Shard 1, spokes 3 to 4,
    band 90 to 100, clear" or "… crossed, the rim sweeps 70 to 95"), the commit announcements ("Not solved yet — no
    crest at gate 1", "… the crest at gate 1 has radius r, outside lo to hi", "… a stray crest at spoke s, radius r",
    "… the rim crosses shard 1 from low to high", "No setting solves this iris"), the UIKit input view and the pinned
    interaction digest (`7205d0a3…`).
- **Content reused unchanged (R03-G09-03):** the 100-level curriculum `pw-001` … `pw-100` in 5 bands of 20
  (first-twist, petals-and-shards, two-lenses, twin-twists, four-lenses). Each band opens with 2 authored levels
  carrying a teaching idea and a note (ideas `twistDial`, `amplitudeDial`, `petalDial`, `shard`, `twoModes`,
  `fixedLens`, `twinTwists`, `threeModes`, `fourModes`, `practice`); every entry carries its certified witness,
  contrast and budget. Levels have 1 … 4 lenses, 1 … 6 gates and 0 … 8 shards; the longest witness is 12 steps and the
  largest budget 14; no campaign level is certified impossible.
- **Rules reused unchanged (R03-G09-01, R03-G09-02):** `PolarWaveglassPlay` with the actions `step(control:direction:
  tick:)` (control `lens<i>.twist`, `lens<i>.petals` or `lens<i>.amplitude`; one move each), `undo`, `redo`, `restart`
  and `commit`; outcomes `open`, `failedCommit(PolarJudgement)`, `solved` and `impossible`; judgements `solved`,
  `gateMissed(gate:)`, `crestOutsideWindow(gate:radius:)`, `strayCrest(spoke:radius:)`, `shardCrossed(shard:low:high:)`
  and `impossible`; refusals (`ActionRejected.Reason`: `levelEnded`, `staleTick`, `unknownControl`, `badDirection`,
  `fixedDial`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`) with their cues `shakeDial`, `lockDial`,
  `flashBudget` and `none`; `PolarWaveglassSolver.solve` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target setting and the ±1 steps that
  reach it from the start it was given (a twist on the ring of 24, a petal or amplitude dial cyclic over its allowed
  list).

## Clarifications

### Session 2026-12-11

Five questions, answered autonomously under the owner's standing delegation (resolve every open choice with
deterministic behaviour and existing project patterns, record the rejected alternatives). Public APIs checked in code on
2026-12-11: `PolarWitness` (`target: PolarSetting`, `moves: [PolarWaveglassPuzzle.Move]`, `changedVariables`,
`solutionCount`, `work`), `PolarWaveglassSolver`, `PolarJudgement` (`solved`, `gateMissed(gate:)`,
`crestOutsideWindow(gate:radius:)`, `strayCrest(spoke:radius:)`, `shardCrossed(shard:low:high:)`, `impossible`),
`ActionRejected.Cue` (`shakeDial`, `lockDial`, `flashBudget`, `none`), `PolarVariable` (`lens`, `dial`:
`petals`, `amplitude`, `twist`), the scene records (`PolarGateRecord`: spoke, lo, hi, radius, crest, holds;
`PolarShardRecord`: sector, lo, hi, crossed, low, high), the bead states of `WaveglassStateUniforms` (held 0,
misplaced 1, stray 2), the `PolarWaveglassSceneCompiler` constants (64 radius units per world unit, bead radius 0.08,
gate post radius 0.035 with its axis at z 0.14 from the window's lower to upper radius, shard band half width at least
0.03 and depth 0.04 at z 0.09, lens hub sphere radius 0.10 or a lock cube of 0.18), the R03-G09-06 degree words
(15 · twist "°") and readings, `SurfaceClue`, `SurfaceClueMark`, `ClueShape` (circle, square, triangle, diamond,
hexagon, plus), `CluePattern` (solid, stripes, dots, crosshatch), `GuideRefusalCue` (`shake`, `lock`, `flashBudget`,
`none`) with `GuideCuePresentation` and `SphereFraming.authoredCamera(centre:radius:aspect:)`.

- Q: Which clue does each part carry, and how large is a clue cell? → A: the shape names the kind and the pattern the
  state. Crest beads are circles: held solid, misplaced stripes, stray crosshatch, cell 0.16 world units (one glyph
  spans a bead's diameter, 2 × 0.08); gate posts are diamonds: holds solid, not holding stripes, cell 0.07 (a post's
  diameter, 2 × 0.035); shard bands are hexagons: clear dots, crossed crosshatch, cell 0.06 (the smallest band width,
  2 × 0.03); all use antialias 0.08 cell units and darken the linear colour by 0.45 × coverage, as Phase Prism does.
  The 7 (shape, pattern) pairs are distinct. Rejected: one shape per state across kinds (a stray bead and a crossed
  shard would share a clue); a clue on the rim tube (its brightness is its radius, not a state); a clue on the lens
  parts (their dials are shown by pointer and marks).
- Q: What does a gate's hint say, and when is a play out of moves? → A: a gate whose crest lies outside its window
  says "Raise the crest by d." with d = lo − r when r < lo, or "Lower the crest by d." with d = r − hi when r > hi (r
  the record's radius); a gate with no crest on its spoke says "Needs a crest on this spoke."; a holding gate adds
  nothing. A play is out of moves when its outcome has not ended and its moves spent equal the budget; the shared
  out-of-moves sentence then replaces any judgement sentence. Rejected: a hint on beads (a bead's value already names
  its gate and window); keeping the judgement sentence when out of moves (it suggests a step the budget refuses).
- Q: How do the hint sentences word a twist, petal and amplitude step and target? → A: level 1 is "Work on lens i + 1's
  twist." (or "petals", "amplitude"); level 2 is "Turn lens i + 1's twist forward one step." for +1 (twist + 1 mod 24,
  one 15° step; petals and amplitude the next entry of the allowed list, wrapping) and
  "… back one step." for −1; level 3 is "Set lens i + 1's twist to <15 · t>° (k steps).", "Set lens i + 1's petals to
  <p> (k steps)." or "Set lens i + 1's amplitude to <a> (k steps).", the target value of the witness and k the number
  of the witness's steps of that variable ("(1 step)" for one). Rejected: "Raise/Lower" for petals and amplitude (the
  dial wraps); naming the twist as a step number (the R03-G09-06 readings speak degrees).
- Q: Which points must the first view keep 22 points inside the edges? → A: from the start snapshot, the centre of
  every gate post (on its spoke at the window's middle radius, z 0.14), every shard band (its sector's middle angle at
  the band's middle radius, z 0.09 + 0.0005 · index) and every lens hub, at the positions the R03-G09-04 compiler places
  them, projected with the shared aspect-aware authored camera of the snapshot's bounding sphere at the view's aspect
  (`SphereFraming.authoredCamera(centre:radius:aspect:)`, the camera the R03-G09-06 interaction resets to). Rejected:
  every vertex (the frame may touch the margin without hiding a control); the crest beads (they move with the setting
  and lie inside the rim the gate posts already bound).
- Q: How are the `shakeDial` and `lockDial` cues presented, with and without Reduce Motion? → A: `shakeDial` maps to
  the shared `shake` (0.25 s) and `lockDial` to the shared `lock` (a 0.25 s wobble of the lens); with Reduce Motion the
  shared presentation drops the shake and the wobble, and the refusal is still shown and announced (the R03-G09-06
  refusal texts); `flashBudget` pulses the counter, or takes the outlined counter for 1 s with Reduce Flashing.
  Rejected: a new lock mark (R03-G09-06 shows a fixed dial by its lock cube already); mapping `lockDial` to `none` (the
  lock would lose its motion cue for players who keep motion on).

## Product meaning

A new player meets a glass disk with a glowing rim: a closed petal curve around a hub, gate posts standing on some
spokes with a window between their bars, frosted shards lying in bands across a few sectors. Without a manual, the
player must learn that a lens's twist dial turns the whole wave by 15° a step, that the amplitude dial lifts or lowers
the crests, that the petal dial sets how many crests bloom, that a dial turns both ways and one step back can be
shorter than many forward, that every gate wants a crest inside its window and every crest a gate, that the rim must
pass clear of every shard, that a fixed lens never turns, and that two, three or four lenses add their waves into one
rim. This feature teaches that by playing, lets the player choose where to play next among 100 levels, explains every
outcome in plain words, and makes the game fully playable for players who cannot rely on colour or brightness, who are
sensitive to flashing or motion, who use VoiceOver, or who hold the phone upright.

Today three things are told by colour or brightness alone: the state of a crest bead (gold held, dim amber misplaced,
red stray), whether a gate holds (a cyan glow) and whether a shard is crossed (a red tint on frost). All three must
become readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Polar Waveglass. Level 1 shows one short instruction at a time. Each instruction completes
when the player does what it asks, and the next one appears. When a band's authored level introduces a new idea (the
petal dial, a shard, two lenses, a fixed lens, twin twists, three lenses, four lenses, a practice level), a one-line
card names the idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the turn-and-check loop, nor that a dial turns both
ways.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Sweep around a lens to turn its dial,
   or select it and use the arrows." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted step, **Then** the instruction becomes "When
   every gate holds a crest and every shard is clear, press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "Dials turn both ways: one step back
   can beat many forward." and it completes when level 2 is solved; then "Undo, Redo and Restart are free; only dial
   steps use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its catalog
   note ("The petal dial sets how many crests bloom: one for every gate.") once; on a later visit no card appears.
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

After every check the player reads (and hears) exactly why the iris bloomed or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each status kind a level state that produces it is checked against its exact sentence;
hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios** (lenses, gates and shards are numbered from 1 for the player and spokes from 0, as in the
R03-G09-06 readings; radii are the exact integer radii of the rules):

1. **Given** a check that ends `failedCommit(gateMissed(gate: 0))` on a gate at spoke s, **Then** the text is "No crest
   reaches gate 1 at spoke s: move a crest onto it."
2. **Given** `failedCommit(crestOutsideWindow(gate: 0, radius: 144))` on a gate with window lo to hi, **Then** the text
   is "The crest at gate 1 has radius 144, outside lo to hi."; **given** `strayCrest(spoke: s, radius: r)`, **then**
   "A stray crest at spoke s, radius r: every crest needs a gate."; **given** `shardCrossed(shard: 0, low: 16, high:
   22)`, **then** "The rim crosses shard 1 from 16 to 22: it must pass clear."
3. **Given** `solved`, **Then** "Every gate holds a crest and every shard is clear: the iris blooms."; **given** every
   move of the budget spent on an open play, **then** "Out of moves — undo or restart to keep playing" (the shared
   text); **given** `impossible`, **then** "No setting solves this iris."
4. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the dial to work on ("Work on lens 1's twist."), then the first step ("Turn lens 1's twist forward one step." or
   "… back one step."), then the exact target of that dial ("Set lens 1's twist to 0° (2 steps).", "Set lens 1's
   petals to 3 (1 step)." or "Set lens 1's amplitude to 3 (1 step)."); each is taken from the witness solved from the
   current setting: the variable and direction of its first step, that variable's target value and the number of the
   witness's steps of that variable.
5. **Given** the current setting already solves, **Then** the hint is "The iris would bloom: press Check."
6. **Given** the fewest steps to an answer exceed the moves left, **Then** the hint is the shared "Not enough moves
   left to reach an answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell gold from amber from red, a cyan glow from none, or red-tinted frost from plain frost can still
see the state of every crest bead, gate and shard.

**Why this priority**: the beads, gates and shards are the whole goal and hazard of every level; shown by hue and glow
alone, the game is unreadable for a player with a colour vision deficiency, low contrast vision or in greyscale.

**Independent Test**: render the lit stills of three levels at a non-solving setting in greyscale and check that every
crest bead, gate and shard carries the clue of its state, that equal clues mean equal kinds and states, and that the
accessibility values name the state of every bead, gate and shard.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** every crest bead carries the clue of its state: held, misplaced or stray, three
   distinct clues.
2. **Given** clues on, **Then** every gate carries a state clue, holds or not, two distinct clues; and every shard a
   state clue, clear or crossed, two distinct clues; no clue of one kind equals a clue of another kind.
3. **Given** clues on, **Then** the frame, the disk, the rim tube, the lens parts (centre, pointer, petal and amplitude
   marks, locks) and the backdrop carry no clue.
4. **Given** VoiceOver, **Then** a gate whose crest lies outside its window carries, after its R03-G09-06 value, the
   hint naming the shortfall ("Raise the crest by d." or "Lower the crest by d."), so the puzzle can be followed by
   ear; a gate with no crest carries "Needs a crest on this spoke."; a holding gate has no hint.
5. **Given** a previewed (pending) step, **Then** the clues show the drawn setting, the same one the bead, gate and
   shard colours show, and change on the same frame.
6. **Given** the clue setting resolved off (following the system with Differentiate Without Color off), **Then** no
   clue is drawn and the frame equals the R03-G09-05 lit frame (and the R03-G09-06 highlight frame while a selection
   is shown).

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion, and a player
holding the phone upright sees the whole iris when a level opens.

**Why this priority**: required for safe premium play; the bloom glow is the game's signature and must not exclude
anyone, and an iris whose gates start off screen hides half the puzzle.

**Independent Test**: run the solve celebration, the refusal cues and the shimmer with Reduce Flashing and Reduce
Motion on, and check the luminance trace and the cue list; project the gates, shards, lens centres and rim spokes of
the curriculum at the first view of a portrait and a landscape phone viewport.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph.
2. **Given** Reduce Flashing on, **When** a step is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a step is refused with `shakeDial` or `lockDial`, **Then** the lens does not
   shake or wobble; the refusal is still shown and announced (clarification 5).
4. **Given** Reduce Motion on, **Then** the shimmer holds still at beat 0 (the drawing's existing `setReduceMotion`)
   and the camera cuts instead of gliding when the view resets or a level opens.
5. **Given** any of the 100 levels opened on a 390 × 844 portrait or an 844 × 390 landscape view, **Then** the points
   of clarification 4 (every gate post, shard band and lens hub centre) project at least 22 points
   inside every edge of the view, and the reset view returns to that first view.

---

### Edge Cases

- **Tutorial during a refused action**: a refused step, and a gesture the interaction stops before sending (a fixed
  dial, a spent budget), is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or impossible play**: solved gives "The iris blooms."; impossible gives "No setting solves this
  iris."
- **Hint past the solver budget** (`undecided`): the shared "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "No setting solves this
  iris."
- **A hint on a fixed dial**: the witness steps only adjustable dials, so no hint names one.
- **A witness whose first variable needs one step**: the level-3 hint says "(1 step)".
- **A dial that wraps**: a twist steps on the ring of 24 and a petal or amplitude dial to the next or previous entry of
  its allowed list, wrapping as the rules do; the hint names the target value (degrees, petals, amplitude), not its
  list index.
- **A failed check after which the player turns a dial**: the outcome returns to `open`, and the status sentence is
  cleared until the next check.
- **Two crests on one gate's spoke cannot happen** (one rim radius per spoke); a crest bead hidden behind a gate post
  still carries its clue and its reading; the first-view check projects points, not visibility.
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G09-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no clue path; the accessibility values still name every state,
  and while it draws with clues on the guide panel shows the shared notice "Iris marks need the full renderer."
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every iris blooms".
- **Square, landscape and portrait views of the same level**: the first view fits the bounding sphere in the narrower
  direction; at a square or wider view it is exactly the R03-G09-04 authored camera.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0907-001**: The tutorial MUST be a `TutorialContract` with id `polar-waveglass-basics` and exactly 4 steps
  in order: `turn` (`.move`), `check` (`.solveLevel("pw-001")`), `back` (`.solveLevel("pw-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted steps (`moved`), solves
  (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and only while the
  tutorial setting is on.
- **FR-R03G0907-002**: The first opening of each authored level whose idea is not `twistDial` or `amplitudeDial`
  (levels 21, 22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record
  which cards were seen.
- **FR-R03G0907-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Polar Waveglass MUST configure the shared rule, not re-implement it.
- **FR-R03G0907-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0907-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind (gate missed, crest outside its window, stray crest, shard crossed, solved, impossible) with gates, spokes,
  windows, shards and exact radii filled in (US3 scenarios 1 … 3), and an open play with every move spent MUST have the
  shared out-of-moves sentence in place of any judgement sentence (clarification 2). The sentence MUST be shown and
  announced and never depend on colour. It is the status line that stays on screen; the R03-G09-06 commit announcements
  stay unchanged.
- **FR-R03G0907-006**: Hints MUST come in three levels (dial; first step; exact target of that dial) computed by
  `PolarWaveglassSolver.solve` from the current setting through the shared `GuideHintRoute`. The witness's first step
  gives the variable and direction; the witness target gives that variable's value (a twist in degrees, a petal count,
  an amplitude), and the count of the witness's steps of that variable its step count (clarification 3). Hints MUST NOT
  change the play state, the move count or the fingerprint; the shared hint ladder resets to level 1 after any accepted
  action, undo, redo or restart.
- **FR-R03G0907-007**: The special hints of US3 scenarios 5 and 6 and the edge cases (`undecided`, `unsolvable`,
  solved, impossible) MUST each have one fixed sentence, the shared ones from `GuideSentences`. The cost of the fastest
  answer is the witness's step count from the current setting, compared with the moves left (budget minus moves
  spent).
- **FR-R03G0907-008**: When the `clues` setting resolves to on, every crest bead MUST carry the clue of its drawn
  state (held, misplaced, stray), every gate the clue of its state (holds, not holding) and every shard the clue of its
  state (clear, crossed), all at the drawn setting, drawn with the shared `SurfaceClue` through the shared
  `SurfaceClueUniforms`; two clued parts MUST carry the same clue exactly when they are of the same kind (beads, gates,
  shards) in the same state, so the 7 (shape, pattern) pairs are distinct. The frame, disk, rim tube, lens parts and
  backdrop carry no clue. The clue table, cell sizes, antialias and darkening are fixed in the clarifications. When
  the setting resolves to off, every frame MUST be byte-identical to the R03-G09-05 and R03-G09-06 frames of the same
  inputs.
- **FR-R03G0907-009**: The VoiceOver element of a gate that does not hold MUST carry a hint (US4 scenario 4,
  clarification 2: "Raise the crest by d.", "Lower the crest by d." or "Needs a crest on this spoke."); its value stays
  the R03-G09-06 reading, and the R03-G09-06 tap readings (the announcements its pinned transcripts hash), labels, dial,
  crest and shard values, actions and key table MUST stay unchanged.
- **FR-R03G0907-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve and `flashBudget` the outlined counter; the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `GlowSetting.graph(reduceFlashing: true)`. The cue
  mapping is `shakeDial` → `shake`, `lockDial` → `lock`, `flashBudget` → `flashBudget`, `none` → `none`
  (clarification 5). When the shell's Reduce Motion resolves to on, the shake, the lock wobble, the shimmer and camera
  glides MUST be replaced as in US5.
- **FR-R03G0907-011**: The progress MUST be the shared `LevelProgress` with Polar Waveglass's ids, cards, tutorial
  length and reason code `r3-g09.progress`: schema 1, one canonical encoding whose SHA-256 is stable across the host and
  both simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix, Ripple Clockwork,
  Prism Symphony, Harmonic Archipelago, Color Alchemy Spires, Gradient Locksmith, Bessel Fountain and Phase Prism
  progress digests MUST stay unchanged. The settings of the input schema MUST be applied without changing the play
  state or the progress, and every model in this feature MUST be deterministic (no clock, random source or device
  state; the caller passes the system accessibility flags).
- **FR-R03G0907-012**: The first view of a level MUST fit the level's bounding sphere in the narrower direction of the
  view through the shared aspect-aware framing (US5 scenario 5); at an aspect of 1 or wider it MUST equal the
  R03-G09-04 authored camera exactly, so the R03-G09-05 look digest and lit stills and the R03-G09-06 interaction
  digest stay as pinned. Real GL stills of the clue frames of three levels, of the Reduce Flashing celebration end
  frame and of a portrait first view MUST be captured offscreen on both simulator runtimes and stored as PNG evidence
  with their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw state clues; `.system` follows the system setting. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller, as is the view's aspect for the first view. The R03-G09-06 input settings
(step travel, touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder and route, tutorial helpers, sentences and comfort** (VisualCore, reused
  unchanged): as in the overrides.
- **Polar progress rules**: the configuration of the shared progress — ids `pw-001` … `pw-100`, band size 20, the 8
  idea-card ids, tutorial length 4, reason code `r3-g09.progress`.
- **Polar tutorial**: the `polar-waveglass-basics` contract, the idea cards and the texts keyed by step id.
- **Polar feedback**: the status sentences, hint levels and hint sentences.
- **Polar clue set**: the state clue of every crest bead, gate and shard of a level at a setting.
- **First view**: the authored camera of a level for a given view aspect (the shared aspect-aware framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0907-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused steps, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0907-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0907-003**: For every one of the 7 status kinds (gate missed, crest outside, stray crest, shard crossed, out
  of moves, impossible, solved) there is a level state that produces it, and its sentence equals the table entry
  (7 of 7).
- **SC-R03G0907-004**: On all 100 catalog levels from their start, making the step the level-2 hint names and asking
  again, repeatedly, solves the level within its budget; every level-3 hint gives the witness target of its variable,
  and every hint sentence names an adjustable dial of that level (100 of 100).
- **SC-R03G0907-005**: In greyscale stills of 3 levels (pw-002 at its contrast setting, a misplaced crest; pw-022 at
  its contrast setting, a crossed shard; pw-082 at its start, four lenses and several gates), the clue coverage of each
  clued part matches its `SurfaceClue` twin within 2/255, and two clued parts carry equal clues exactly when they are
  the same kind in the same state.
- **SC-R03G0907-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0907-007**: The canonical encoding of 6 Polar fixture progresses has the same SHA-256 on the host and both
  simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix, Ripple, Prism Symphony,
  Archipelago, Spires, Locksmith, Fountain and Phase Prism progress digests are unchanged.
- **SC-R03G0907-008**: On all 100 levels at a 390 × 844 and an 844 × 390 view, every first-view point (clarification
  4) projects at
  least 22 points inside every edge of the first view (200 of 200 views); at a square view the first view equals the
  R03-G09-04 camera bit for bit, and the R03-G09-05 look digest, lit stills and the R03-G09-06 interaction digest and
  input stills are unchanged. GL stills of the clue frames (3 levels), the Reduce Flashing celebration end frame and a
  portrait first view are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per
  channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc/clue3d.glsl` (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms per part draw and clue variant
  programs compiled with the others; no texture, buffer or mesh is added, so the R03-G09-05 budgets per tier hold.
- **Performance.** A hint costs one bounded solve (at most the solver's default budget of 4,000,000 nodes; the plan's
  probe found the largest witness search of the campaign at 5,476 nodes); the level list is O(100). Device timing is
  measured only after ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Polar file re-implements a shared piece; any new game-independent piece goes to VisualCore with its
  tests, `///` docs and API baseline, and its adopters keep every pin.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G09-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G09-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown (the shared "Nothing to acknowledge."); a
  hint request on a solved play ("The iris blooms.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is the shared grid of 44-point cells grouped by band, each cell with number, state symbol (lock,
    open ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list
    scrolls to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 7 clues (3 bead, 2 gate, 2 shard); at most
  the catalog's largest level (4 lenses, 6 gates, 8 shards, 12 witness steps, budget 14).

## Counterexamples (real cases the feature must catch)

1. **Bead state by hue alone.** On pw-002 (the `amplitudeDial` level) one amplitude step past the target leaves the
   crest at radius 144, outside gate 1's window: its bead turns dim amber, which in greyscale or on a bright screen is
   hard to tell from a held gold bead. The misplaced-bead clue, the status sentence ("has radius 144, outside …") and
   the gate's VoiceOver hint ("Lower the crest by d.") say it is not done.
2. **Locked behind one hard level.** With a strict chain, a player stuck on pw-062 (the `threeModes` level) could never
   reach band 5; the band rule opens pw-081 after 10 solved levels of band 4 (US2 scenario 3).
3. **Crossed shard told by a tint.** On pw-022 (the `shard` level) one amplitude step past the target sweeps the rim
   through shard 1 from 16 to 22: the shard takes a red tint on frost, invisible without colour. The crossed-shard
   clue, the status sentence ("The rim crosses shard 1 from 16 to 22: it must pass clear.") and the shard's reading
   ("crossed, the rim sweeps 16 to 22") make it visible and audible.

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed dial.
- Two clued parts with equal clues that are of different kinds or in different states; a bead, gate or shard clue
  whose state differs from the drawn colour state.
- A first view at an aspect of 1 or wider that differs from the R03-G09-04 authored camera.
- A second copy of the progress, list, hint ladder or route, tutorial helpers, sentences, comfort, framing or surface
  clue logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the surface clue or its marks, the
clue uniform writer, the flash limiter, the accessibility choice, the hint route or the framing instead of using the
shared ones, if it copies the shared progress, list, hint, sentence or comfort code, or if it adds a second solver or a
second action set.

## Exit gates

- Host tests: the Polar progress configuration over solve sequences, the tutorial transcripts, the status sentences,
  hints on all 100 levels, the progress encoding and its refusals, the clue set, the gate hints, the first view of all
  100 levels at both phone aspects; the Helix, Ripple, Prism Symphony, Archipelago, Spires, Locksmith, Fountain and
  Phase Prism progress, tutorial and feedback tests unchanged (they delegate to any lifted piece).
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still, the Reduce Motion frames, the portrait first-view still, the progress digest; the R03-G09-05 lit
  stills and R03-G09-06 input stills unchanged.
- ci-local, the reference regression (two chunks, if VisualCore changes), docs, API baselines and script tests;
  converge until nothing is appended.

## Proposed files (not yet built)

- `PolarWaveglass/Core/PolarWaveglassProgress.swift` (the configuration of the shared progress and list),
  `PolarWaveglassFeedback.swift`, `PolarWaveglassTutorial.swift`.
- `PolarWaveglass/Scene/PolarWaveglassClues.swift`: the clue set and the comfort mapping.
- `PolarWaveglass/CoreTests/PolarWaveglassProgressTests.swift`, `PolarWaveglassFeedbackTests.swift`,
  `PolarWaveglassTutorialTests.swift`; `PolarWaveglass/SceneTests/PolarWaveglassCluesTests.swift`.
- `PolarWaveglass/Experience/PolarWaveglassGuideViews.swift` (level list and guide panel).
- `PolarWaveglass/ExperienceTests/PolarWaveglassGuideTests.swift`: simulator view tests and stills.
- Edits: `PolarWaveglassShaders.swift` and `PolarWaveglassLitDrawing.swift` (clue variants, celebration),
  `WaveglassShading.swift` (the clue overload of the CPU twin), the gate hints in `PolarWaveglassInputMap.swift`,
  `Package.swift` if needed, README files.
- Shared (proposal, decided in the plan): any body Polar Waveglass would otherwise copy from Phase Prism's guide layer
  (for example the hint-step sentence frame or the status-table shape), with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags and the view's aspect are passed in by the caller.
- Level ids are `pw-001` … `pw-100` in catalog order, as in R03-G09-03; the authored levels are the first two of each
  band (pw-001, pw-002, pw-021, pw-022, pw-041, pw-042, pw-061, pw-062, pw-081, pw-082).
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- The witness steps only adjustable dials, by ±1, and its target is the solving setting of fewest steps (R03-G09-02);
  a solve from the current setting gives the remaining steps.
- The figures of US3 scenarios 1, 2 and counterexamples 1, 3 are read from the curriculum's contrasts (pw-001
  `gateMissed:0`, pw-002 `crestOutsideWindow:0,144`, pw-022 `shardCrossed:0,16,22`) and checked in the host tests; any
  difference found there corrects this spec, not the test.
