# Feature Specification: R03-G05-07 — Color Alchemy Spires: Onboarding, progression and accessibility

**Feature Branch**: `r03-g05-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G05-07 (migration ledger, game feature of experience R03-G05) · FR-R03G0507-###,
SC-R03G0507-###, T-R03G0507-###

**Input**: the archived R03-G05-07 `/speckit-specify` prompt (round3.md line 5888) with the canonical overrides of the
invocation. Product intent: "Stack color-transforming towers to turn incoming beams into a target spectrum." Feature
contract: "Build multi-step tutorial, level selection, reliable feedback, reduce flashing, color-independent clues."
Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, secondary glyph code; solver basis:
constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Color Alchemy Spires targets of
  `Packages/ExperiencesRound03` (experience R03-G05) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G05, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts already in VisualCore are reused unchanged:
  - `LevelProgressRules`, `LevelProgress<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `LevelList<Rules>`,
    `LevelState`, `LevelListEntry` and `HintLadder` (VisualCoreSimulation);
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideCameraTransition`, `GuideRefusalCue`,
    `GuideCuePresentation`, `GuideCelebration` and `GuideCelebrationClock` (VisualCoreExperience), and the guide panel
    with its note line (VisualCoreUI);
  - `HueGlyph` (VisualCoreMath), `HueGlyphClue` with its GLSL twin `vc/hueclue.glsl` (R03-G03-07), `SurfaceClue`
    and the lifted per-part clue uniform writer `SurfaceClueUniforms` (R03-G04-07);
  - the aspect-aware first view of `SphereFraming` (R03-G04-07), already used by the R03-G05-06 interaction.

  Any further piece a second game would copy is lifted the same way (decided in the plan).
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` (VisualCoreSimulation);
  `FlashLimiterModel` (VisualCoreEffectsGraph) and `GlowSetting.graph(reduceFlashing:)`; `AccessibilityChoice`
  (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`.
- **Persistence is R03-G05-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G05-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G05-05 (pass 2026-12-05): the lit look — pale lit stone bases, glass discs tinted by kind with a rim and
    thin-film sheen, gold fixed-spire tips, dark rock, beam tubes whose held segments glow in their hue with a pulsing
    core while unheld beams dim, emitter and receiver spheres in the source and target hues; the CPU shading twin and
    its GLSL mirror, `setReduceMotion` holding the beat at 0, `setReduceFlashing`, five lit stills.
  - R03-G05-06 (pass 2026-12-05): the pure interaction controller on the shared `CarryGesture` (carry a disc from the
    tray to a plinth or a top disc back to the tray, tap to arm a kind and place, depth picking, bounded orbit with an
    aspect-framed reset), the shared `SelectionHighlight`, `SceneInputRanges` and `SceneInputHost`, the 22-binding
    keyboard map and VoiceOver elements (cells, tray kinds, beams), typed refusal announcements, the UIKit input view
    and the highlight variant programs; 40 transcripts with a pinned digest.
- **Content reused unchanged (R03-G05-03):** the 100-level curriculum `cas-001` … `cas-100` in 5 bands of 20. Each
  band opens with 2 authored levels carrying a teaching idea and a note (ideas `oneBeam`, `liftFirst`, `crossing`,
  `rock`, `fixedSpire`, `scarceTray`, `stacking`, `deepStack`, `wideBoard`, `practice`); every entry carries its
  certified witness, contrast and budget. Boards are at most 4 × 4 cells with 1 or 2 heights, 1 … 10 beams and
  2 … 3 tray kinds; the longest witness is 11 moves.
- **Rules reused unchanged (R03-G05-01, R03-G05-02):** `ColorAlchemySpiresPlay.apply(_:)` with the actions
  `place(cell:kind:)` and `lift(cell:)` (one move each), `undo`, `redo`, `restart` and `commit`; statuses `playing`,
  `solved`, `blocked(wrongHue(beam:) | conflict(pair, height))` and `failed(noMovesLeft | impossible)`; refusals
  (`SpireRejectReason`) with their cues `shakeSpire`, `lockSpire`, `flashTray`, `flashBudget` and `none`;
  `ColorAlchemySpiresSolver.solve(_:start:budget:)` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target stacks and the place and lift
  moves that reach them from the start it was given.

## Clarifications

### Session 2026-12-05

Answered autonomously under the owner's standing delegation (resolve every open choice with deterministic behaviour and
existing project patterns, record the rejected alternatives). Public APIs checked in code on 2026-12-05: `HueGlyphClue`
(`init(step:)`, `init(glyph:)`, `root(_:)`, `step(wheelStep:)`, `coverage(position:normal:cell:wheelStep:…)`; 4 shapes ×
solid, stripes, dots, never crosshatch); Prism Symphony's per-fragment segment clue (cell 2 × tube radius, antialias
0.08, darkening 0.45 × coverage); the Spires beam program (one draw per beam holding tube, emitter and receiver; segment
hue `u_hues[segment]` from uv.y, emitter `u_hues[0]`, receiver `u_target`); the scene constants (`beamRadius` 0.045,
`emitterRadius` 0.10, `sides(kind:)` = kind + 3); `GuideRefusalCue` (shake, lock, flashBudget, none) and
`GuideCelebration.cue(_:comfort:)`; `ColorAlchemySpiresSolver.movesBetween` (all lifts, plinth by plinth, then all
places, bottom up); `ColorAlchemySpiresInputMap.cellValue` (stack; free count; clashes).

- Q: How large is a hue clue and where does its hue come from on a beam? → A: one cell for the whole beam draw, 2 ×
  `beamRadius` = 0.09 world units (one cell spans the tube's diameter; a sphere of radius 0.10 spans about 2.2 cells),
  antialias 0.08 cell units, darkening of the linear colour by 0.45 × coverage, as in Prism Symphony. The hue is the
  one the fragment already shades: the segment hue on the tube, the source on the emitter, the target on the
  receiver, so clue and colour never disagree. Rejected: one clue per beam (the hue changes along the beam); clues on
  the glass discs (their tint is the kind's turn, not a beam hue, and would read as a hue; the side count already
  codes the kind); a cell per part type (one draw holds all three).
- Q: How is the tray's `flashTray` refusal shown, given the shared cue set has no tray cue? → A: `flashTray` maps to
  the shared `flashBudget` cue, presented on the tray slot instead of the move counter: a pulse normally, the shared
  outlined presentation for 1 s under Reduce Flashing; `shakeSpire` maps to `shake`, `lockSpire` to `lock`, `none` to
  `none`. Rejected: a new shared case (every adopter's exhaustive switch would change); no cue (the refusal would be
  announced only).
- Q: Which plinth and which counts does a hint name? → A: the plinth of the witness's first move (a lift when any
  plinth must lose discs, since the witness lifts first, else a place); level 2 names that move; level 3 gives that
  plinth's target stack bottom to top ("kind 2, then kind 1", or "empty") and the number of the witness's moves on
  that plinth (its lifts plus its places), "1 move" or "n moves". Rejected: the plinth with the most moves (not the
  move to make first; a place before a lift can be refused `trayEmpty`).
- Q: Which beams does a cell's value list, and in what words? → A: every beam whose line contains the cell (row beams
  of the cell's row, column beams of its column), in beam order, whatever its height and whatever the cell holds; it
  enters with the hue of its trace before the cell (the source for the first cell) and leaves with the trace's hue
  after it, numbered from 1. The clause "beams: b enters hue x, leaves hue y" (further beams joined by "; ") follows
  the R03-G05-06 groups. A rock or a stack too low for the beam reads "leaves" with the same hue. Rejected: only the
  beams the cell turns (hides that a beam passes unchanged, which is itself a clue).
- Q: Which points must the first view keep 22 points inside the edges? → A: the centre of every cell's base top and
  of every tray pad, projected with the shared aspect-aware authored camera of the start stacks' bounding sphere at
  the view's aspect (the camera the R03-G05-06 interaction resets to). Rejected: every part vertex (the spheres and
  disc rims may touch the margin without hiding a control); the stacked disc tops (they change with play while the
  first view does not).

## Product meaning

A new player meets a board of glass spires with coloured beams of light crossing it and must learn, without a manual,
that a disc placed on a plinth turns the hue of every beam that passes it at that disc's level, that a beam must
arrive at the hue its receiver shows, that a wrong disc has to be lifted before the right one goes on, and that two
neighbouring spires may never hold the same disc at the same level. This feature teaches that by playing, lets the
player choose where to play next among 100 levels, explains every outcome in plain words, and makes the game fully
playable for players who cannot tell the hues apart, who are sensitive to flashing or motion, who use VoiceOver, or
who hold the phone upright.

Hue is the whole content of this game: twelve hues 30° apart on the colour wheel, where neighbours such as hue 4 and
hue 5 look alike to many players and are indistinguishable in greyscale. Whether a beam arrives is shown today by hue
and brightness alone, so it must become readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Color Alchemy Spires. Level 1 shows one short instruction at a time. Each instruction
completes when the player does what it asks, and the next one appears. When a band's authored level introduces a new
idea (crossing beams, rocks, fixed spires, a scarce tray, stacking, deep stacks, the wide board, a practice level), a
one-line card names the idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the place-a-disc and check loop.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Drag a disc from the tray onto a
   plinth, or tap a tray disc and then the plinth." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted place or lift, **Then** the instruction becomes
   "Make every beam arrive at the hue its receiver shows, then press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "A wrong disc must come off first:
   drag it back to the tray." and it completes when level 2 is solved; then "Undo, Redo and Restart are free; only
   places and lifts use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its catalog
   note ("A row beam and a column beam can read the same spire; satisfy both at once.") once; on a later visit no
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

After every check the player reads (and hears) exactly why the beams arrived or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each status kind a level state that produces it is checked against its exact sentence;
hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios** (beams, hues, kinds, rows, columns and levels are numbered from 1 for the player; a cell is
named by the R03-G05-06 cell label, for example "plinth row 2 column 3"):

1. **Given** a check that ends `blocked(wrongHue(beam: 1))` where beam 2 arrives at raw hue 3 and needs raw hue 6,
   **Then** the text is "Beam 2 arrives at hue 4 but needs hue 7."
2. **Given** `blocked(conflict(pair: (1, 2), height: 0))` where both cells hold kind index 1 at height 0, **Then** the
   text is "Plinth row 1 column 2 and plinth row 1 column 3 both hold kind 2 at level 1." (a fixed spire is named
   "fixed spire row r column c").
3. **Given** `solved`, **Then** "Every beam arrives: solved."; **given** `failed(noMovesLeft)`, **then** "Out of moves
   — undo or restart to keep playing" (the shared text); **given** `failed(impossible)`, **then** "No stacking brings
   every beam to its hue."
4. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the plinth to work on ("Work on plinth row 2 column 3."), then the first move ("Lift the top disc of plinth row 2
   column 3." or "Place a kind 2 disc on plinth row 2 column 3."), then the exact target of that plinth ("Make plinth
   row 2 column 3 hold kind 2, then kind 1 (2 moves)." or "Make plinth row 2 column 3 empty (1 move)."); each is
   taken from the witness solved from the current stacks (clarification 3).
5. **Given** the current stacks already solve the level, **Then** the hint is "Every beam would arrive: press Check."
6. **Given** the fastest answer needs more moves than are left, **Then** the hint is "Not enough moves left to reach an
   answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell the hues apart can still see which hue every beam carries along its way, which hue each
receiver needs, and which disc kind sits on each spire.

**Why this priority**: the arrival hue is the outcome of every move; without a second code the game is unreadable for
a player with a colour vision deficiency or low contrast vision.

**Independent Test**: render the lit stills of three levels in greyscale and check that every beam segment, emitter
and receiver carries the glyph clue of its hue, that equal clues mean equal hues, and that the accessibility values
name the hues each spire passes on.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** every beam segment carries the shared hue glyph clue of the hue it carries there (4
   shapes × solid, stripes or dots: 12 distinct clues), the emitter the clue of the source hue and the receiver the clue
   of the target hue (clarification 1); a beam arrives exactly when its last segment and its receiver carry the same
   clue.
2. **Given** clues on, **Then** glass discs keep their kind's side count (kind k has k + 2 sides, numbered from 1), so
   the kind is told by silhouette; stone bases, rocks and gold tips carry no clue.
3. **Given** VoiceOver, **Then** a cell's value adds, for each beam whose line crosses the cell in beam order, the hue
   it enters and leaves with ("; beams: 1 enters hue 3, leaves hue 7; 4 enters hue 7, leaves hue 7", clarification
   4), so the puzzle can be solved by ear.
4. **Given** the clue setting resolved off (following the system with Differentiate Without Color off), **Then** no
   clue is drawn and the frame equals the R03-G05-05 lit frame (and the R03-G05-06 highlight frame while a selection
   is shown).

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion, and a player
holding the phone upright sees the whole board and tray when a level opens.

**Why this priority**: required for safe premium play; the glowing signature must not exclude anyone, and a board
whose spires start off screen hides part of the puzzle.

**Independent Test**: run the solve celebration, the refusal cues and the beam pulse with Reduce Flashing and Reduce
Motion on, and check the luminance trace and the cue list; project every cell and tray slot of the curriculum at the
first view of a portrait and a landscape phone viewport.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph.
2. **Given** Reduce Flashing on, **When** a move is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing; **when** refused with `flashTray`, **then** the tray slot is
   outlined for 1 s instead of pulsing (clarification 2).
3. **Given** Reduce Motion on, **When** a move is refused with `shakeSpire` or `lockSpire`, **Then** the spire does
   not shake or wobble; the refusal is still shown and announced.
4. **Given** Reduce Motion on, **Then** the beam pulse holds still at beat 0 (the drawing's existing
   `setReduceMotion`) and the camera cuts instead of gliding when the view resets or a level opens.
5. **Given** any of the 100 levels opened on a 390 × 844 portrait or an 844 × 390 landscape view, **Then** the centre
   of every cell's base top and of every tray pad projects at least 22 points inside every edge of the view
   (clarification 5), and the reset view returns to that first view.

---

### Edge Cases

- **Tutorial during a refused action**: a refused place or lift is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved gives "The beams are solved."; failed gives the failure sentence.
- **Hint past the solver budget** (`undecided`): "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "No stacking brings every
  beam to its hue."
- **A hint on a fixed spire or a rock**: the witness never moves them, so no hint names one.
- **A witness whose first move is a lift and whose target for that plinth is empty**: the level-3 hint says "Make
  plinth row r column c empty (n moves)."
- **A beam with an empty line or no plinth on it**: its last segment is its source hue; the clue still matches the
  receiver exactly when the beam arrives.
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G05-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no clue path; the accessibility values still name every hue,
  and while it draws with clues on the guide panel shows "Hue marks need the full renderer."
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every beam arrives".
- **Square, landscape and portrait views of the same level**: the first view fits the bounding sphere in the narrower
  direction; at a square view it is exactly the R03-G05-05 authored camera.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0507-001**: The tutorial MUST be a `TutorialContract` with id `color-alchemy-spires-basics` and exactly 4
  steps in order: `place` (`.move`), `check` (`.solveLevel("cas-001")`), `lift` (`.solveLevel("cas-002")`) and
  `free` (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted places and lifts
  (`moved`), solves (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and
  only while the tutorial setting is on.
- **FR-R03G0507-002**: The first opening of each authored level whose idea is not `oneBeam` or `liftFirst` (levels
  21, 22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which
  cards were seen.
- **FR-R03G0507-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Color Alchemy Spires MUST configure the shared rule, not re-implement it.
- **FR-R03G0507-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0507-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with numbers filled in (US3 scenarios 1 … 3). The sentence MUST be shown and announced and never depend on
  colour.
- **FR-R03G0507-006**: Hints MUST come in three levels (plinth; first move; exact target of that plinth) computed
  (clarification 3) by `ColorAlchemySpiresSolver.solve(level, start: currentStacks)`. The first move of the witness
  gives the plinth and the move (place of a kind or lift of the top disc); the witness target gives that plinth's stack,
  bottom to top, and the number of the witness's moves on that plinth. Hints MUST NOT change the play state, the move
  count or the fingerprint; the shared hint ladder resets to level 1 after any accepted action, undo, redo or restart.
- **FR-R03G0507-007**: The special hints of US3 scenarios 5 and 6 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence. The cost of the fastest answer is the witness's move count from
  the current stacks, compared with the moves left (budget minus moves spent).
- **FR-R03G0507-008**: When the `clues` setting resolves to on, every beam segment MUST carry `HueGlyphClue` of the hue
  it carries there, every emitter the clue of its source hue and every receiver the clue of its target hue (US4 scenario
  1; cell 0.09 world units, clarification 1), drawn as a darkening of 0.45 × coverage; two beam parts MUST carry the
  same clue exactly when they carry the same hue. Discs keep their side-count silhouettes and carry no clue.
- **FR-R03G0507-009**: Accessibility values of cells MUST add, for each beam whose line crosses the cell, in beam order,
  the hue it enters and the hue it leaves with (US4 scenario 3, clarification 4), computed from the field's own trace;
  the R03-G05-06 labels, actions, armed clause, beam elements and key table are kept.
- **FR-R03G0507-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve, `flashBudget` the outlined counter and `flashTray` an outlined tray slot; the reduced curve MUST need
  no clipping by `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `GlowSetting.graph(reduceFlashing:
  true)`; the cue mapping is that of clarification 2. When the shell's Reduce Motion resolves to on, the shake, wobble,
  beam pulse and camera glides MUST be replaced as in US5.
- **FR-R03G0507-011**: The progress MUST be the shared `LevelProgress` with Color Alchemy Spires' ids, cards, tutorial
  length and reason code `r3-g05.progress`: schema 1, one canonical encoding whose SHA-256 is stable across the host
  and both simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix, Ripple
  Clockwork, Prism Symphony and Harmonic Archipelago progress digests MUST stay unchanged. The settings of the input
  schema MUST be applied without changing the play state or the progress, and every model in this feature MUST be
  deterministic (no clock, random source or device state; the caller passes the system accessibility flags).
- **FR-R03G0507-012**: The first view of a level MUST fit the level's bounding sphere in the narrower direction of the
  view through the shared aspect-aware framing (US5 scenario 5); at an aspect of 1 or wider it MUST equal the
  R03-G05-05 authored camera exactly, so the R03-G05-05 look digest and lit stills and the R03-G05-06 interaction
  digest stay as pinned. Real GL stills of the clue frames of three levels, of the Reduce Flashing celebration end
  frame and of a portrait first view MUST be captured offscreen on both simulator runtimes and stored as PNG evidence
  with their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw hue clues; `.system` follows Differentiate Without Color. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller, as is the view's aspect for the first view. The R03-G05-06 input settings
(touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder and comfort** (VisualCore, reused unchanged): as in the overrides.
- **Spires progress rules**: the configuration of the shared progress — ids `cas-001` … `cas-100`, band size 20, the
  8 idea-card ids, tutorial length 4, reason code `r3-g05.progress`.
- **Spires tutorial**: the `color-alchemy-spires-basics` contract, the idea cards and the texts keyed by step id.
- **Spires feedback**: the status sentences, hint levels and hint sentences.
- **Spires clue set**: the hue glyph clue of every beam segment, emitter and receiver of a level at a stacking.
- **First view**: the authored camera of a level for a given view aspect (the shared aspect-aware framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0507-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused actions, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0507-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0507-003**: For every one of the 5 status kinds after a check (wrong hue, conflict, out of moves,
  impossible, solved) there is a level state that produces it, and its sentence equals the table entry (5 of 5).
- **SC-R03G0507-004**: On all 100 catalog levels from their start, making the move the level-2 hint names and asking
  again, repeatedly, solves the level within its budget; every level-3 hint gives the witness target of its plinth,
  and every hint sentence names a plinth of that level (100 of 100).
- **SC-R03G0507-005**: In greyscale stills of 3 levels (cas-021 with crossing beams, cas-061 with two heights, cas-081
  on the wide board), the clue coverage of each clued part matches its `HueGlyphClue` twin within 2/255, and two beam
  parts carry equal clues exactly when they carry the same hue.
- **SC-R03G0507-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0507-007**: The canonical encoding of 6 Spires fixture progresses has the same SHA-256 on the host and both
  simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix, Ripple, Prism and
  Archipelago progress digests are unchanged.
- **SC-R03G0507-008**: On all 100 levels at a 390 × 844 and an 844 × 390 view, every cell base top and tray pad centre
  projects at least 22 points inside every edge of the first view (200 of 200 views); at a square view the first view
  equals the R03-G05-05 camera bit for bit, and the R03-G05-05 look digest, lit stills and the R03-G05-06 interaction
  digest and input stills are unchanged. GL stills of the clue frames (3 levels), the Reduce Flashing celebration end
  frame and a portrait first view are stored per runtime with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc/hueclue.glsl` (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms per beam draw and two beam
  program variants compiled with the others; no texture, buffer or mesh is added, so the R03-G05-05 budgets per tier
  hold.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Spires file re-implements a shared piece; any new game-independent piece goes to VisualCore with its
  tests, `///` docs and API baseline, and its adopters keep every pin.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G05-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G05-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown ("Nothing to acknowledge."); a hint request
  on a solved play ("The beams are solved.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is a grid of 44-point cells grouped by band, each cell with number, state symbol (lock, open
    ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list scrolls
    to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 12 hue clues; at most the catalog's largest
  level (4 × 4 cells, 2 heights, 10 beams, 3 tray kinds).

## Counterexamples (real cases the feature must catch)

1. **A hue told by colour alone.** On cas-001 beam 1 must arrive at hue 10 and beam 2 at hue 8; neighbouring hues on
   the 12-step wheel are 30° apart, so an arrival one step off reads as "close enough" to many players and as the same
   grey in greyscale. The hue glyph on the last segment and on the receiver (US4 scenario 1) and the spoken hues make
   the difference visible.
2. **Locked behind one hard level.** With a strict chain, a player stuck on cas-062 (a 7-move deep-stack level) could
   never reach band 5; the band rule opens cas-081 after 10 solved levels of band 4 (US2 scenario 3).
3. **A conflict nobody can find.** A board fails with two neighbouring spires holding the same kind at the same level;
   "blocked" alone does not say where. The sentence names both cells, the kind and the level (US3 scenario 2), and the
   discs' side counts show the matching kind without colour.

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed spire or a rock.
- Two beam parts with equal clues that carry different hues; a beam part with the crosshatch pattern.
- A first view at an aspect of 1 or wider that differs from the R03-G05-05 authored camera.
- A second copy of the progress, list, hint ladder, comfort, framing or hue glyph logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the hue glyph or its clue, the
surface clue, the flash limiter, the accessibility choice or the framing instead of using the shared ones, if it
copies the shared progress, list, hint or comfort code, or if it adds a second solver or a second action set.

## Exit gates

- Host tests: the Spires progress configuration over solve sequences, the tutorial transcripts, the status sentences,
  hints on all 100 levels, the progress encoding and its refusals, the clue set, the cell beam values, the first view
  of all 100 levels at both phone aspects; the Helix, Ripple, Prism and Archipelago progress tests unchanged.
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still, the Reduce Motion frames, the portrait first-view still, the progress digest; the R03-G05-05 lit
  stills and R03-G05-06 input stills unchanged.
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- `ColorAlchemySpires/Core/ColorAlchemySpiresProgress.swift` (the configuration of the shared progress and list),
  `ColorAlchemySpiresFeedback.swift`, `ColorAlchemySpiresTutorial.swift`.
- `ColorAlchemySpires/Scene/ColorAlchemySpiresClues.swift`: the clue set and the comfort mapping.
- `ColorAlchemySpires/CoreTests/ColorAlchemySpiresProgressTests.swift`, `ColorAlchemySpiresFeedbackTests.swift`,
  `ColorAlchemySpiresTutorialTests.swift`; `ColorAlchemySpires/SceneTests/ColorAlchemySpiresCluesTests.swift`.
- `ColorAlchemySpires/Experience/ColorAlchemySpiresGuideViews.swift` (level list and guide panel).
- `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresGuideTests.swift`: simulator view tests and stills.
- Edits: `ColorAlchemySpiresShaders.swift` and `ColorAlchemySpiresLitDrawing.swift` (clues, celebration), the
  R03-G05-06 input map values, `Package.swift` if needed, README files.
- Shared (proposal, decided in the plan): any piece a second game would copy (for example the per-segment hue glyph
  clue of a hue-carrying tube, now used by Prism Symphony and Color Alchemy Spires) with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags and the view's aspect are passed in by the caller.
- Level ids are `cas-001` … `cas-100` in catalog order, as in R03-G05-03.
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- The beam segment hues of a stacking are the field's own trace (`ColorAlchemySpiresField.trace`), the same hues the
  R03-G05-05 drawing shades.
- The shared hue glyph gives 12 distinct (shape, pattern) clues, none crosshatched (R03-G03-07 `HueGlyphClue`).
