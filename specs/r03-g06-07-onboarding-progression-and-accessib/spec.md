# Feature Specification: R03-G06-07 — Gradient Locksmith: Onboarding, progression and accessibility

**Feature Branch**: `r03-g06-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G06-07 (migration ledger, game feature of experience R03-G06) · FR-R03G0607-###,
SC-R03G0607-###, T-R03G0607-###

**Input**: the archived R03-G06-07 `/speckit-specify` prompt (`python3 scripts/planning_index.py prompt --feature
R03-G06-07 --stage specify --override`) with the canonical overrides of the invocation. Product intent: "Rotate color
wheels around a 3D lock until matching hues align." Feature contract: "Build multi-step tutorial, level selection,
reliable feedback, reduce flashing, color-independent clues." Math basis: discrete hue index h in Z_12, edge transfer
h_next = (h + δ) mod 12, secondary glyph code; solver basis: constraint propagation and backtracking with a uniqueness
proof.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Gradient Locksmith targets of
  `Packages/ExperiencesRound03` (experience R03-G06) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G06, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts already in VisualCore are reused unchanged
  (modelled on R03-G05-07, the fifth round-three game that adopted them):
  - `LevelProgressRules`, `LevelProgress<Rules>` (with `ideaCard(levelID:notes:enabled:)`), `LevelOpenRefusal`,
    `LevelProgressError`, `LevelList<Rules>`, `LevelState`, `LevelListEntry` and `HintLadder` (VisualCoreSimulation);
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` with
    `restored(contract:events:step:)` and `instruction(in:levels:levelID:enabled:text:)` (VisualCoreSimulation);
  - `GuideSentences` (`outOfMoves`, `nothingToAcknowledge`, `notEnoughMoves`, `noAnswerInTime`,
    `marksNeedRenderer(_:)`) (VisualCoreSimulation);
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort` (with `heldBeat(_:)` and `clueNotice(_:fallbackActive:)`),
    `GuideCameraTransition`, `GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration` and
    `GuideCelebrationClock` (VisualCoreExperience), and the guide panel with its note line and the level list view
    (VisualCoreUI);
  - `HueStep` with its `glyph` and `name`, `HueGlyph` (VisualCoreMath), `HueGlyphClue` with its GLSL twin
    `vc/hueclue.glsl` (R03-G03-07) and the per-fragment clue uniform writer `HueClueUniforms` (VisualCoreRendering,
    R03-G05-07);
  - the aspect-aware first view of `SphereFraming` and the shared `SphereFramer` (R03-G04-07, R03-G06-06), already
    used by the R03-G06-06 interaction.

  Any further body Gradient Locksmith would otherwise copy from an earlier game is lifted the same way (decided in the
  plan; candidates are named under "Proposed files").
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  `FlashLimiterModel` (VisualCoreEffectsGraph) and `GlowSetting.graph(reduceFlashing:)`; `AccessibilityChoice`
  (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`.
- **Persistence is R03-G06-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G06-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G06-05 (pass 2026-12-05): the lit look — glass sector blocks tinted by their spoke hue with a rim and thin-film
    sheen, silver handles of free wheels, gold teeth of geared wheels, pegs that glow in the hue the outer wheel shows
    when the pin holds and stay dim in the demanded hue when it does not, amber belts with a travelling pulse, a hub
    that warms when the lock opens; the CPU shading twin `LockShading` and its GLSL mirror, `setReduceMotion` holding
    the beat at 0, `setReduceFlashing`, five lit stills.
  - R03-G06-06 (pass 2026-12-06): the pure interaction controller on the shared `TwistControlSession` (drag a free
    wheel one sector either way, blocked drags on fixed and geared wheels with the driver shown, depth picking, bounded
    orbit with an aspect-framed reset), the shared `SelectionHighlight`, the 14-row keyboard map and the VoiceOver
    elements (one adjustable element per wheel, one static element per pin, hues spoken by `HueStep.name`), typed
    refusal announcements, the UIKit input view and the highlight variant programs; pinned transcript digests.
- **Content reused unchanged (R03-G06-03):** the 100-level curriculum `gl-001` … `gl-100` in 5 bands of 20. Each band
  opens with 2 authored levels carrying a teaching idea and a note (ideas `onePin`, `turnBack`, `twoWheels`,
  `outerSeam`, `gearWith`, `gearAgainst`, `fixedRing`, `chain`, `bigLock`, `practice`); every entry carries its
  certified witness, target, contrast and budget. Locks have 2 … 6 wheels of 3 … 12 sectors and 1 … 10 pins; the
  longest witness is 12 turns.
- **Rules reused unchanged (R03-G06-01, R03-G06-02):** `GradientLocksmithPlay.apply(_:)` with the actions
  `turn(wheel:direction:)` (one move, whatever geared wheels it drags), `undo`, `redo`, `restart` and `commit`;
  statuses `playing`, `solved`, `blocked(pinUnmet(seam:spoke:) | conflict(seam:spoke:))` and `failed(noMovesLeft |
  impossible)`; refusals (`LockRejectReason`) with their cues `shakeWheel`, `lockWheel`, `showDriver(wheel:)`,
  `flashBudget` and `none`; `GradientLocksmithSolver.solve(_:start:budget:)` with the results `solved(witness)`,
  `trivial(witness)`, `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target offsets and
  the ±1 turns that reach them from the start it was given.

## Clarifications

### Session 2026-12-06

Five questions, answered autonomously under the owner's standing delegation (resolve every open choice with
deterministic behaviour and existing project patterns, record the rejected alternatives).

- Q: Where do hue clues go, and which hue does each carry? → A: every glass sector block carries the clue of the hue
  it shows (its spoke hue), and every peg the clue of the hue its pin demands, (inner + δ) mod 12 — the hue a held
  peg already glows in and an unheld peg is dimmed in. A pin holds exactly when its peg and the outer wheel's block at
  its spoke carry the same clue; a seam place is in conflict exactly when the two blocks that meet there carry the same
  clue. Handles, teeth, belts and the hub carry none. Rejected: a clue on the inner block only (the demanded hue is not
  a block's hue, so the outcome could not be read); a clue per wheel (a wheel shows a different hue at every spoke).
- Q: Which wheel, turn and count does a hint name? → A: the witness turns free wheels in wheel order, each the
  shorter way round (`RingTurns.plan`, +1 on a tie of S ÷ 2), so level 1 names the first free wheel the witness
  changes, level 2 its first turn ("forward" for +1, "back" for −1) and level 3 its target sector and its turn count
  (the ring distance from its current offset). Checked in code on 2026-12-06: `LockWitness.turns: [LockMove]`
  (`wheel`, `direction`), `target: LockOffsets`, `turnCount`; `GradientLocksmithSolver.solve(_:start:budget:)`.
  Rejected: the wheel with the most turns (not the turn to make first); naming a geared wheel's target (it is moved
  only through its driver).
- Q: How large is a hue clue on a block and on a peg, and where does its hue come from? → A: blocks use a cell of
  0.16 world units (a block's radial width of 0.50 spans about three cells), pegs a cell of 0.14 (the peg head's
  diameter, 2 × 0.07); both use antialias 0.08 cell units and darken the linear colour by 0.45 × coverage, as Prism
  Symphony and Color Alchemy Spires do. The hue is the one the fragment already shades: a block's spoke hue from its
  part code, a peg's demanded hue from its pin uniform (the glow hue when held equals it). Rejected: one cell for both
  (a peg head would show only a fragment of a glyph); a clue from the outer hue on an unheld peg (it would match its
  block whatever the pin needs).
- Q: Which points must the first view keep 22 points inside the edges? → A: the centre of every glass block's top
  face and the top of every peg head, from the start snapshot, projected with the shared aspect-aware authored camera
  of the snapshot's bounding sphere at the view's aspect (`SphereFraming.authoredCamera(centre:radius:aspect:)`, the
  camera the R03-G06-06 interaction resets to through `SphereFramer`). Rejected: every part vertex (block rims may
  touch the margin without hiding a control); handles and teeth (they sit inside their wheel's ring).
- Q: How does a wheel's value word a clash? → A: one clause per neighbour in wheel order, "same hue as wheel k at spoke
  q" or "… at spokes q1, q2" with spokes ascending, numbers from 1, only for unpinned seam places that the judgement
  lists as conflicts; no clause when there is none. Rejected: naming the clashing hue (the clash, not the hue, is the
  fault; the hue is read from the pin values and the clues).

## Product meaning

A new player meets a lock of concentric glass wheels, each painted in sectors of twelve hues, with lit pins standing on
the seams between wheels. Without a manual, the player must learn that a wheel turns one sector at a time either way,
that a pin opens when the outer wheel shows the hue a fixed number of colour steps past the inner wheel's hue, that two
wheels must never show the same hue on either side of an unpinned seam, that some wheels follow a driver (with it or
against it) and some never turn, and that the shorter way round is often backward. This feature teaches that by
playing, lets the player choose where to play next among 100 levels, explains every outcome in plain words, and makes
the game fully playable for players who cannot tell the hues apart, who are sensitive to flashing or motion, who use
VoiceOver, or who hold the phone upright.

Hue is the whole content of this game: twelve hues 30° apart on the colour wheel, where neighbours such as hue 4 and
hue 5 look alike to many players and are indistinguishable in greyscale. Whether a pin holds is shown today by hue and
by the peg's glow alone, so it must become readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Gradient Locksmith. Level 1 shows one short instruction at a time. Each instruction
completes when the player does what it asks, and the next one appears. When a band's authored level introduces a new
idea (two wheels, outer seams, gears with and against, fixed rings, chains, the big lock, a practice level), a one-line
card names the idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the turn-and-check loop.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Drag a wheel around the lock to turn
   it one sector, or select it and use the arrows." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted turn, **Then** the instruction becomes "Turn
   until every pin sees its colour step, then press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "A wheel turns both ways: the shorter
   way round may be backward." and it completes when level 2 is solved; then "Undo, Redo and Restart are free; only
   turns use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its catalog
   note ("Two wheels turn; set the inner by its pins, then let no colour touch its twin.") once; on a later visit no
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

After every check the player reads (and hears) exactly why the lock opened or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each status kind a level state that produces it is checked against its exact sentence;
hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios** (wheels, pins, spokes, sectors and levels are numbered from 1 for the player, as in the
R03-G06-06 readings; hues are named by `HueStep.name`, for example "hue 7 (square, two marks)"):

1. **Given** a check that ends `blocked(pinUnmet(seam: 0, spoke: 0))` where pin 1 needs hue 7 and the outer wheel
   shows hue 1 there, **Then** the text is "Pin 1 needs hue 7 (square, two marks) but wheel 2 shows hue 1 (circle,
   two marks) at spoke 1."
2. **Given** `blocked(conflict(seam: 1, spoke: 2))` where wheels 2 and 3 both show hue 4 at spoke 3, **Then** the text
   is "Wheel 2 and wheel 3 both show hue 4 (triangle, two marks) at spoke 3."
3. **Given** `solved`, **Then** "Every pin holds: the lock opens."; **given** `failed(noMovesLeft)`, **then** "Out of
   moves — undo or restart to keep playing" (the shared text); **given** `failed(impossible)`, **then** "No setting of
   the wheels opens this lock."
4. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the wheel to work on ("Work on wheel 2."), then the first turn ("Turn wheel 2 forward one sector." or "Turn wheel 2
   back one sector."), then the exact target of that wheel ("Set wheel 2 to sector 3 of 5 (2 turns)." or "… (1
   turn)."); each is taken from the witness solved from the current offsets (clarification 2): the wheel and
   direction of its first turn, that wheel's target offset and the number of the witness's turns of that wheel.
5. **Given** the current offsets already open the lock, **Then** the hint is "Every pin would hold: press Check."
6. **Given** the fastest answer needs more turns than are left, **Then** the hint is the shared "Not enough moves left
   to reach an answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell the hues apart can still see which hue every sector shows, which hue every pin needs, and
which wheels clash at a seam.

**Why this priority**: the shown hue is the outcome of every turn; without a second code the game is unreadable for a
player with a colour vision deficiency or low contrast vision.

**Independent Test**: render the lit stills of three levels in greyscale and check that every glass block and every
peg carries the glyph clue of its hue, that equal clues mean equal hues, and that the accessibility values name every
clash.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** every glass sector block carries the shared hue glyph clue of the hue it shows (4
   shapes × solid, stripes or dots: 12 distinct clues) and every peg the clue of the hue its pin demands
   (clarification 1); a pin holds exactly when its peg and the outer block at its spoke carry the same clue.
2. **Given** clues on, **Then** handles (free), teeth (geared), belts (with or against, by their parallel or crossed
   bars) and the hub carry no clue, so a wheel's kind is told by its silhouette.
3. **Given** VoiceOver, **Then** a wheel's value adds, after the R03-G06-06 groups, the seam places where it shows the
   same hue as a neighbouring wheel ("same hue as wheel 3 at spoke 2, 5"), so the puzzle can be solved by ear; a pin's
   value already names inner, needed and shown hues.
4. **Given** the clue setting resolved off (following the system with Differentiate Without Color off), **Then** no
   clue is drawn and the frame equals the R03-G06-05 lit frame (and the R03-G06-06 highlight frame while a selection
   is shown).

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion, and a player
holding the phone upright sees the whole lock when a level opens.

**Why this priority**: required for safe premium play; the glowing signature must not exclude anyone, and a lock whose
outer wheel starts off screen hides part of the puzzle.

**Independent Test**: run the open celebration, the refusal cues and the belt pulse with Reduce Flashing and Reduce
Motion on, and check the luminance trace and the cue list; project every block and peg of the curriculum at the first
view of a portrait and a landscape phone viewport.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph.
2. **Given** Reduce Flashing on, **When** a turn is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a turn is refused with `shakeWheel` or `lockWheel`, **Then** the wheel does not
   shake or wobble; the refusal is still shown and announced. `showDriver(wheel:)` keeps the R03-G06-06 steady driver
   highlight, which neither flashes nor moves.
4. **Given** Reduce Motion on, **Then** the belt pulse holds still at beat 0 (the drawing's existing
   `setReduceMotion`) and the camera cuts instead of gliding when the view resets or a level opens.
5. **Given** any of the 100 levels opened on a 390 × 844 portrait or an 844 × 390 landscape view, **Then** the centre
   of every glass block's top face and of every peg head projects at least 22 points inside every edge of the view
   (clarification 4), and the reset view returns to that first view.

---

### Edge Cases

- **Tutorial during a refused action**: a refused turn is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved gives "The lock is open."; failed gives the failure sentence.
- **Hint past the solver budget** (`undecided`): the shared "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "No setting of the wheels
  opens this lock."
- **A hint on a fixed or geared wheel**: the witness turns only free wheels, so no hint names one; a geared wheel
  reaches its target through its driver.
- **A witness whose first wheel needs one turn**: the level-3 hint says "(1 turn)".
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G06-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no clue path; the accessibility values still name every hue,
  and while it draws with clues on the guide panel shows the shared "Hue marks need the full renderer."
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every lock is open".
- **Square, landscape and portrait views of the same level**: the first view fits the bounding sphere in the narrower
  direction; at a square view it is exactly the R03-G06-05 authored camera.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0607-001**: The tutorial MUST be a `TutorialContract` with id `gradient-locksmith-basics` and exactly 4
  steps in order: `turn` (`.move`), `check` (`.solveLevel("gl-001")`), `back` (`.solveLevel("gl-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted turns (`moved`), solves
  (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and only while the
  tutorial setting is on.
- **FR-R03G0607-002**: The first opening of each authored level whose idea is not `onePin` or `turnBack` (levels 21,
  22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which cards
  were seen.
- **FR-R03G0607-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Gradient Locksmith MUST configure the shared rule, not re-implement it.
- **FR-R03G0607-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0607-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with numbers and hue names filled in (US3 scenarios 1 … 3). The sentence MUST be shown and announced and never
  depend on colour.
- **FR-R03G0607-006**: Hints MUST come in three levels (wheel; first turn; exact target of that wheel) computed by
  `GradientLocksmithSolver.solve(level, start: currentOffsets)`. The first turn of the witness gives the wheel and the
  direction; the witness target gives that wheel's sector, and the count of the witness's turns of that wheel its turn
  count. Hints MUST NOT change the play state, the move count or the fingerprint; the shared hint ladder resets to
  level 1 after any accepted action, undo, redo or restart.
- **FR-R03G0607-007**: The special hints of US3 scenarios 5 and 6 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence, the shared ones from `GuideSentences`. The cost of the fastest
  answer is the witness's turn count from the current offsets, compared with the moves left (budget minus moves
  spent).
- **FR-R03G0607-008**: When the `clues` setting resolves to on, every glass sector block MUST carry `HueGlyphClue` of
  the hue it shows and every peg the clue of the hue its pin demands (US4 scenario 1, clarification 1), drawn as a
  darkening of 0.45 × coverage with antialias 0.08 cell units through the shared `HueClueUniforms`; two clued parts
  MUST carry the same clue exactly when they carry the same hue. Handles, teeth, belts and the hub carry no clue. The
  clue cell is 0.16 world units on blocks and 0.14 on pegs (clarification 3).
- **FR-R03G0607-009**: Accessibility values of wheels MUST add, after the R03-G06-06 groups, the unpinned seam places
  where the wheel shows the same hue as its inner or outer neighbour ("same hue as wheel k at spoke q, …", neighbours
  in wheel order, spokes ascending; clarification 5), computed from `GradientLocksmithLock.judge`; the R03-G06-06
  labels, pin values, actions and key table are kept.
- **FR-R03G0607-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve and `flashBudget` the outlined counter; the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `GlowSetting.graph(reduceFlashing: true)`. The cue
  mapping is `shakeWheel` → `shake`, `lockWheel` → `lock`, `flashBudget` → `flashBudget`, `showDriver` and `none` →
  `none` (the driver highlight is the R03-G06-06 steady one). When the shell's Reduce Motion resolves to on, the
  shake, wobble, belt pulse and camera glides MUST be replaced as in US5.
- **FR-R03G0607-011**: The progress MUST be the shared `LevelProgress` with Gradient Locksmith's ids, cards, tutorial
  length and reason code `r3-g06.progress`: schema 1, one canonical encoding whose SHA-256 is stable across the host
  and both simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix, Ripple
  Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires progress digests MUST stay unchanged. The
  settings of the input schema MUST be applied without changing the play state or the progress, and every model in
  this feature MUST be deterministic (no clock, random source or device state; the caller passes the system
  accessibility flags).
- **FR-R03G0607-012**: The first view of a level MUST fit the level's bounding sphere in the narrower direction of the
  view through the shared aspect-aware framing (US5 scenario 5); at an aspect of 1 or wider it MUST equal the
  R03-G06-05 authored camera exactly, so the R03-G06-05 look digest and lit stills and the R03-G06-06 interaction
  digests stay as pinned. Real GL stills of the clue frames of three levels, of the Reduce Flashing celebration end
  frame and of a portrait first view MUST be captured offscreen on both simulator runtimes and stored as PNG evidence
  with their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw hue clues; `.system` follows Differentiate Without Color. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller, as is the view's aspect for the first view. The R03-G06-06 input settings
(touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder, tutorial helpers, sentences and comfort** (VisualCore, reused
  unchanged): as in the overrides.
- **Lock progress rules**: the configuration of the shared progress — ids `gl-001` … `gl-100`, band size 20, the 8
  idea-card ids, tutorial length 4, reason code `r3-g06.progress`.
- **Lock tutorial**: the `gradient-locksmith-basics` contract, the idea cards and the texts keyed by step id.
- **Lock feedback**: the status sentences, hint levels and hint sentences.
- **Lock clue set**: the hue glyph clue of every glass block and peg of a level at a setting of offsets.
- **First view**: the authored camera of a level for a given view aspect (the shared aspect-aware framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0607-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused turns, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0607-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0607-003**: For every one of the 5 status kinds after a check (pin unmet, conflict, out of moves,
  impossible, solved) there is a level state that produces it, and its sentence equals the table entry (5 of 5).
- **SC-R03G0607-004**: On all 100 catalog levels from their start, making the turn the level-2 hint names and asking
  again, repeatedly, solves the level within its budget; every level-3 hint gives the witness target of its wheel, and
  every hint sentence names a free wheel of that level (100 of 100).
- **SC-R03G0607-005**: In greyscale stills of 3 levels (gl-021 with two free wheels, gl-061 with a fixed ring and a
  geared wheel, gl-081 the big lock), the clue coverage of each clued part matches its `HueGlyphClue` twin within
  2/255, and two clued parts carry equal clues exactly when they carry the same hue.
- **SC-R03G0607-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0607-007**: The canonical encoding of 6 Locksmith fixture progresses has the same SHA-256 on the host and
  both simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix, Ripple, Prism,
  Archipelago and Spires progress digests are unchanged.
- **SC-R03G0607-008**: On all 100 levels at a 390 × 844 and an 844 × 390 view, the centre of every glass block's top
  face and the top of every peg head (clarification 4) projects at least 22 points inside every edge of the first view
  (200 of 200 views); at a square view the first view equals the R03-G06-05 camera bit for bit, and the R03-G06-05 look
  digest, lit stills and the R03-G06-06 interaction digests and input stills are unchanged. GL stills of the clue frames
  (3 levels), the Reduce Flashing celebration end frame and a portrait first view are stored per runtime with their
  SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc/hueclue.glsl` (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms and clue variant programs
  compiled with the others; no texture, buffer or mesh is added, so the R03-G06-05 budgets per tier hold.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Locksmith file re-implements a shared piece; any new game-independent piece goes to VisualCore with
  its tests, `///` docs and API baseline, and its adopters keep every pin.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G06-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G06-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown (the shared "Nothing to acknowledge."); a
  hint request on a solved play ("The lock is open.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is the shared grid of 44-point cells grouped by band, each cell with number, state symbol (lock,
    open ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list
    scrolls to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 12 hue clues; at most the catalog's largest
  level (6 wheels, 12 sectors, 10 pins, 12 witness turns).

## Counterexamples (real cases the feature must catch)

1. **A hue told by colour alone.** On gl-001 the pin needs hue 7 while the free wheel starts showing hue 1 at spoke 1;
   one turn brings hue 7, and its neighbours hue 6 and hue 8 read as "close enough" to many players and as the same
   grey in greyscale. The glyph on the peg and on the outer block (US4 scenario 1) and the spoken hue names make the
   difference visible.
2. **Locked behind one hard level.** With a strict chain, a player stuck on gl-062 (the chain level, one handle
   driving two geared wheels) could never reach band 5; the band rule opens gl-081 after 10 solved levels of band 4
   (US2 scenario 3).
3. **A clash nobody can find.** A lock stays closed with every pin held because two wheels show the same hue at an
   unpinned seam place; "blocked" alone does not say where. The sentence names both wheels, the hue and the spoke (US3
   scenario 2), the equal clues on the two blocks show it without colour, and the wheel value speaks it (US4
   scenario 3).

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed or geared wheel.
- Two clued parts with equal clues that carry different hues; a clued part with the crosshatch pattern.
- A first view at an aspect of 1 or wider that differs from the R03-G06-05 authored camera.
- A second copy of the progress, list, hint ladder, tutorial helpers, sentences, comfort, framing or hue glyph logic in
  a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the hue glyph or its clue, the clue
uniform writer, the flash limiter, the accessibility choice or the framing instead of using the shared ones, if it
copies the shared progress, list, hint, sentence or comfort code, or if it adds a second solver or a second action set.

## Exit gates

- Host tests: the Locksmith progress configuration over solve sequences, the tutorial transcripts, the status
  sentences, hints on all 100 levels, the progress encoding and its refusals, the clue set, the wheel clash values,
  the first view of all 100 levels at both phone aspects; the Helix, Ripple, Prism, Archipelago and Spires progress,
  tutorial and feedback tests unchanged (they delegate to any lifted piece).
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still, the Reduce Motion frames, the portrait first-view still, the progress digest; the R03-G06-05 lit
  stills and R03-G06-06 input stills unchanged.
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- `GradientLocksmith/Core/GradientLocksmithProgress.swift` (the configuration of the shared progress and list),
  `GradientLocksmithFeedback.swift`, `GradientLocksmithTutorial.swift`.
- `GradientLocksmith/Scene/GradientLocksmithClues.swift`: the clue set and the comfort mapping.
- `GradientLocksmith/CoreTests/GradientLocksmithProgressTests.swift`, `GradientLocksmithFeedbackTests.swift`,
  `GradientLocksmithTutorialTests.swift`; `GradientLocksmith/SceneTests/GradientLocksmithCluesTests.swift`.
- `GradientLocksmith/Experience/GradientLocksmithGuideViews.swift` (level list and guide panel).
- `GradientLocksmith/ExperienceTests/GradientLocksmithGuideTests.swift`: simulator view tests and stills.
- Edits: `GradientLocksmithShaders.swift` and `GradientLocksmithLitDrawing.swift` (clue variants, celebration),
  `LockShading.swift` (the clue overload of the CPU twin), the R03-G06-06 wheel values in
  `GradientLocksmithInputMap.swift`, `Package.swift` if needed, README files.
- Shared (proposal, decided in the plan): any body Gradient Locksmith would otherwise copy from an earlier game's
  guide layer (for example the three-level hint text of a ring-turn witness, close to Harmonic Helix's "Work on …",
  "Turn … up/down", "Set … to step …" table, or a progress-rules template the six games fill with the same shape),
  with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags and the view's aspect are passed in by the caller.
- Level ids are `gl-001` … `gl-100` in catalog order, as in R03-G06-03.
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- The witness turns only free wheels, by ±1, and its target is the level's unique opening setting (R03-G06-02); a
  solve from the current offsets gives the remaining turns.
- The shared hue glyph gives 12 distinct (shape, pattern) clues, none crosshatched (R03-G03-07 `HueGlyphClue`).
