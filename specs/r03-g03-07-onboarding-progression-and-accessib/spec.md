# Feature Specification: R03-G03-07 — Prism Symphony: Onboarding, progression and accessibility

**Feature Branch**: `r03-g03-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G03-07 (migration ledger, game feature of experience R03-G03) · FR-R03G0307-###,
SC-R03G0307-###, T-R03G0307-###

**Input**: the archived R03-G03-07 `/speckit-specify` prompt (round3.md line 3758) with the canonical overrides of the
invocation. Product intent: "Combine three color waveforms into a target spatial chord." Feature contract: "Build
multi-step tutorial, level selection, reliable feedback, reduce flashing, color-independent clues." Math basis: the
discrete hue index h in Z_12, the edge transfer h_next = (h + δ) mod 12 and the secondary glyph code; solver basis:
constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Prism Symphony targets of
  `Packages/ExperiencesRound03` (experience R03-G03) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G03, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts were lifted into VisualCore at R03-G02-07
  and are reused here unchanged:
  - `LevelProgressRules`, `LevelProgress<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `LevelList<Rules>`,
    `LevelState`, `LevelListEntry` and `HintLadder` (VisualCoreSimulation): the level progress (solved ids, unaided
    ids, seen idea cards, tutorial step, last opened id), its opening rule (chain plus band rule), its canonical
    encoding, its typed decode refusals, the level list and the three-level hint ladder;
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideCameraTransition`, `GuideRefusalCue`,
    `GuideCuePresentation` and `GuideCelebration` (VisualCoreExperience): the guide settings, the system flags, the
    comfort resolution, the camera transition, the refusal-cue presentation and the celebration curves.

  Any further piece a second game would copy is lifted the same way (decided in the plan).
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` (VisualCoreSimulation);
  - `ClueShape`, `CluePattern` and `SurfaceClue` with its GLSL twin `vc_clueSurface` (VisualCoreParameters, R03-F08);
  - `HueStep`, `HueGlyph` and `ChordKind` (VisualCoreMath, R03-G03-01): the hue of a step and its colour-free glyph
    (4 shapes × 1 … 3 marks, injective over the 12 hues);
  - `FlashLimiterModel` (VisualCoreEffectsGraph) and the shared `GlowSetting.graph(reduceFlashing:)` (R03-G03-05);
  - `AccessibilityChoice` (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`.
- **Persistence is R03-G03-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G03-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G03-05 (pass 2026-12-04): the lit look — voice tubes coloured along the shared 12-step hue wheel with a
    short-way cross-over inside each prism, emissive voice cores with a travelling wave and a rhythm, opaque iridescent
    glass prisms, chord rings that glow in the mean colour of their three hues only while they sound, dim links, the
    CPU shading twin and its GLSL mirror, the shared glow with its flash limiter under Reduce Flashing.
  - R03-G03-06 (pass 2026-12-04): the pure interaction controller on the shared `TwistControlGesture` (tap select,
    ring twist with preview and one-move commit, fixed-prism lock, ring readings, depth picking, bounded orbit), the
    22-binding keyboard map and VoiceOver elements, typed refusal announcements, the UIKit input view and the
    selection glow.
- **Content reused unchanged (R03-G03-03):** the 100-level curriculum `ps-001` … `ps-100` in 5 bands of 20. Each band
  opens with 2 authored levels that carry a teaching idea and a note of at most 80 characters (ideas: `oneChord`,
  `turnBack`, `twoChords`, `sharedPrism`, `neighbours`, `fixedRoot`, `newChords`, `practice`); every entry carries
  its certified witness, its contrast and its budget.
- **Rules reused unchanged (R03-G03-01, R03-G03-02):** `PrismSymphonyPlay.apply(_:)` with the actions `turn`, `set`,
  `undo`, `redo`, `restart` and `commit` (turn and set cost one move each); statuses `playing`, `solved`,
  `blocked(unsoundedChord(junction:) | conflict(NeighbourPair))` and `failed(noMovesLeft | impossible)`;
  `PrismSymphonySolver.solve(_:start:budget:)` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target setting and the single ±1
  turns that reach it, each prism the shorter way round its allowed list.

## Clarifications

### Session 2026-12-04

Answered autonomously under the owner's standing delegation (resolve every open choice with deterministic behaviour
and existing project patterns, record the rejected alternatives). Public APIs checked in code on 2026-12-04:
`LevelProgressRules` (id prefix, level count, per band, band opening, finished step, card ids, reason code, complete
header), `LevelProgress`, `LevelList`, `HintLadder` (level 0 … 3, aided once level 3 is reached, kept by `reset()`);
`GuideSettings`, `GuideSystemFlags`, `GuideComfort` (`cameraTransition`, `spinInterpolation`), `GuideCelebration`;
`ClueShape` (8 shapes), `CluePattern` (solid, stripes, dots, crosshatch), `SurfaceClue` and `vc/clue3d.glsl`;
`HueStep.glyph` and `HueStep.name`; Prism's lit drawing (voice uv.x = fractional hue step ÷ 12, `u_wave`, `u_beat`)
and the R03-G03-06 input map; Ripple Clockwork's per-part clue uniforms (R03-G02-07).

- Q: How does a voice tube carry a different clue on each segment when it is drawn as one part? → A: the clue is
  derived per fragment from the hue the fragment already carries: step = round(uv.x · 12) mod 12, shape from
  `HueStep(step).glyph.shape` (0 circle, 1 triangle, 2 square, 3 diamond), pattern from its marks (1 solid, 2 stripes,
  3 dots). Inside a prism's short-way cross-over the rounded step switches at the mid-point, hidden by the opaque
  glass. The cell is fixed by scene geometry, 2 × the voice tube radius, antialias 0.08 as in Ripple and Helix.
  Rejected: one clue uniform per voice part (Ripple's per-part path; a voice carries up to 9 hues); splitting the
  voice into segment parts (changes the pinned R03-G03-04 part keys and scene digests); decal geometry.
- Q: What exactly holds still under Reduce Motion? → A: the travelling wave and the rhythm: the drawing holds
  `u_beat` at 0 and the wave phase at 0, so a playing frame is time-invariant while the hues, ring states and glow
  levels are those of beat 0; the refusal shake and wobble are not drawn (`GuideCuePresentation`), and the camera
  cuts (`GuideComfort.cameraTransition`). Rejected: an amplitude of 0 (changes the look's brightness, so the
  R03-G03-05 stills and parity no longer describe the frame); a slower wave (still motion).
- Q: How does the level-3 hint count places and turns, and what is the cost of the fastest answer? → A: places are
  numbered from 1 in the prism's allowed list ("place i + 1 of n"); the turn count is the witness's turns of that
  prism, the shorter way round ("1 turn back", "2 turns forward"). Following the hints sets each changed prism once,
  so the cost is the number of prisms whose witness target differs from the current setting; when it exceeds the
  moves left the hint is the not-enough-moves sentence. Every catalog level's budget is at least its turn count
  (checked on all 100 entries), so the hints solve every level from its start. Rejected: the solver's fewest-sets
  count as the cost (the hinted target is the fewest-turns setting, which may change more prisms).
- Q: Which hues do the ring and prism values speak, and in what order? → A: the current settings only (the
  R03-G03-06 pending clause stays as it is): a ring adds "hues " and the three hues arriving at its junction in voice
  order A, B, C; a prism adds, for each voice passing through it in voice order and once per voice, "voice X to hue
  h" (the hue that voice carries after this prism), joined by commas, each hue by `HueStep.name`. Rejected: speaking
  hues for the pending preview too (doubles the value length; the pending clause already says whether the ring would
  sound).
- Q: What does the player see about clues while the unlit fallback draws? → A: while the drawing reports a fallback
  reason and clues resolve on, the guide panel shows the fixed line "Hue marks need the full renderer." beneath any
  instruction; the accessibility values still name every hue. It goes away when the lit drawing is back. Rejected:
  per-class lightness as Ripple does (12 hues cannot be told apart by lightness); once per session (needs session
  state outside the pure guide model).

## Product meaning

A new player meets three glowing voices running through glass prisms and a ring where they meet, and must learn
without a manual that turning a prism shifts the hue of every voice that passes through it, and that the ring sounds
when the three hues arriving there form its chord. This feature teaches that by playing, lets the player choose where
to play next among 100 levels, explains every outcome in plain words, and makes the game fully playable for players
who cannot tell the hues apart, who are sensitive to flashing or motion, or who use VoiceOver.

Hue is the whole state of this puzzle, so colour-independent play is not a decoration: every hue a voice carries must
be readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Prism Symphony. Level 1 shows one short instruction at a time. Each instruction completes
when the player does what it asks, and the next one appears. When a band's authored level introduces a new idea (two
chords, a shared prism, linked neighbours, a fixed root, new chord kinds, a practice level), a one-line card names the
idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the turn-the-prism and check loop.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Drag around a prism to turn it; the
   voices passing through change hue." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted turn or set, **Then** the instruction becomes
   "Make the three voices sound the ring's chord, then press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "A prism turns both ways: going back
   round its list can be shorter." and it completes when level 2 is solved; then "Undo, Redo and Restart are free;
   only turns and sets use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its note
   ("Two chords now: one sounds mid-path, the other at the ends.") once; on a later visit no card appears.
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

After every check the player reads (and hears) exactly why the chords sounded or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each block and failure kind, a level state that produces it is checked against its exact
sentence; hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios**:

1. **Given** a check that ends `blocked(unsoundedChord(junction: 1))` on a ring that wants a minor chord, **Then** the
   text is "Ring 2 does not sound its minor chord." and, for a ring with a fixed root, "Ring 2 does not sound its
   minor chord on hue 4 (triangle, two marks)." (rings, prisms and places are numbered from 1 for the player; voices
   are A, B and C).
2. **Given** `blocked(conflict(pair))` with voice A after its second prism and voice C at its source both on hue 4
   (the ps-041 pair), **Then** "Linked voices A (after prism 2) and C (at its source) both carry hue 4 (triangle,
   two marks)." A position k > 0 reads "after prism k" (the k-th prism on that voice's path), k = 0 "at its source".
3. **Given** `solved`, **Then** "Every ring sounds its chord: solved."
4. **Given** `failed(noMovesLeft)`, **Then** "Out of moves — undo or restart to keep playing" (the shared text);
   **given** `failed(impossible)`, **then** "These chords have no answer."
5. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the prism to work on ("Work on prism 2."), then the prism and direction ("Turn prism 2 forward." or "Turn prism 2
   back."), then the exact target ("Set prism 2 to place 3 of 4 (1 turn back)."); each is taken from the witness
   solved from the current settings.
6. **Given** the current settings already solve the level, **Then** the hint is "The chords are ready: press Check."
7. **Given** the fastest answer needs more moves than are left, **Then** the hint is "Not enough moves left to reach an
   answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell the hues apart can still read the hue every voice carries between prisms, see which linked
voices clash, and know the root a ring demands.

**Why this priority**: hue is the only state of the puzzle; without a second code the game is unplayable for a player
with a colour vision deficiency.

**Independent Test**: render the lit stills of three levels in greyscale and check that every voice segment carries
the clue of its hue and every fixed-root ring the clue of its root, and that the accessibility values name the hues.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** each voice tube between two prisms (and before the first and after the last) carries
   the clue of the hue it carries there: the hue glyph's shape (circle, triangle, square, diamond) with a pattern for
   its marks (one mark solid, two marks stripes, three marks dots); two segments carry the same clue exactly when
   they carry the same hue.
2. **Given** a ring with a fixed root, **Then** it carries the root glyph's shape crosshatched, a pattern no voice
   segment uses.
3. **Given** VoiceOver, **Then** a ring's value adds the three arriving hues ("silent, hues 0 (circle, one mark), 4
   (triangle, two marks), 7 (square, two marks)"), and a prism's value adds the hues it passes on ("voice A to hue 4
   (triangle, two marks)"), so the puzzle can be solved by ear.
4. **Given** the clue setting resolved off (following the system with Differentiate Without Color off and standard
   colour vision), **Then** no clue is drawn and the frame equals the R03-G03-05 lit frame.

---

### User Story 5 - Calm visuals (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion.

**Why this priority**: required for safe premium play; the glowing signature must not exclude anyone.

**Independent Test**: run the solve celebration, the refusal cues and the voice animation with Reduce Flashing and
Reduce Motion on, and check the luminance trace and the cue list.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph
   (R03-G03-05).
2. **Given** Reduce Flashing on, **When** a move is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a move is refused with `shakePrism` or `lockPrism`, **Then** the prism does
   not shake or wobble; the refusal is still shown and announced.
4. **Given** Reduce Motion on, **Then** the travelling wave and the rhythm of the voices hold still at beat 0 (the
   hues are unchanged, clarification 2), and the camera cuts instead of gliding when the view resets or a level
   opens.

---

### Edge Cases

- **Tutorial during a refused action**: a refused turn or set is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved gives "The chords are solved."; failed gives the failure sentence.
- **Hint past the solver budget** (`undecided`): "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "These chords have no
  answer."
- **A hint on a fixed prism**: the witness never moves a fixed prism, so no hint names one.
- **A two-place prism**: forward and back reach the same place; the hint says "forward" (the witness's +1 on an exact
  half) and the level-3 sentence gives "1 turn".
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G03-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no surface-clue path; the accessibility values still name
  every hue, and while it draws with clues on the guide panel shows "Hue marks need the full renderer." (clarification
  5).
- **A level whose voice carries one hue on every segment**: the segments share one clue, as their hue does.
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every chord in tune".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0307-001**: The tutorial MUST be a `TutorialContract` with id `prism-symphony-basics` and exactly 4 steps in
  order: `turn` (`.move`), `check` (`.solveLevel("ps-001")`), `back` (`.solveLevel("ps-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted turns and sets (`moved`),
  solves (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and only while
  the tutorial setting is on.
- **FR-R03G0307-002**: The first opening of each authored level whose idea is not `oneChord` or `turnBack` (levels 21,
  22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which cards
  were seen.
- **FR-R03G0307-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Prism Symphony MUST configure the shared rule, not re-implement it.
- **FR-R03G0307-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0307-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with numbers, voices, chord kinds and hue names filled in (US3 scenarios 1 … 4). The sentence MUST be shown and
  announced, and never depend on colour: every hue it names is given by `HueStep.name`.
- **FR-R03G0307-006**: Hints MUST come in three levels (prism; prism and direction; exact target) computed by
  `PrismSymphonySolver.solve(level, start: currentSettings)`. The first turn of the witness gives the prism and
  direction (+1 "forward", −1 "back"); the witness target gives the place (numbered from 1) and the number of turns
  of that prism, the shorter way round (clarification 3).
  Hints MUST NOT change the play state, the move count or the fingerprint; the shared hint ladder resets to level 1
  after any accepted action, undo, redo or restart.
- **FR-R03G0307-007**: The special hints of US3 scenarios 6 and 7 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence. The cost of the fastest answer is the number of prisms whose
  witness target differs from the current setting (one set each, clarification 3).
- **FR-R03G0307-008**: When the `clues` setting resolves to on, every voice segment MUST carry the clue of its hue's
  glyph (shape from the glyph shape, pattern solid, stripes or dots from its marks), derived per fragment from the
  carried hue step with a cell of 2 × the voice tube radius (clarification 1), and every fixed-root ring the root
  glyph's shape crosshatched, drawn with `SurfaceClue` as a darkening of 0.45 × coverage; two segments MUST carry the
  same clue exactly when they carry the same hue.
- **FR-R03G0307-009**: Accessibility values of rings and prisms MUST add the hues of US4 scenario 3 for the current
  settings, in voice order A, B, C, each by `HueStep.name` (clarification 4); the R03-G03-06 labels, actions, pending
  clause and key table are kept.
- **FR-R03G0307-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve and `flashBudget` the outlined counter; the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `GlowSetting.graph(reduceFlashing: true)`. When the
  shell's Reduce Motion resolves to on, the shake, wobble, voice wave, rhythm and camera glides MUST be replaced as in
  US5.
- **FR-R03G0307-011**: The progress MUST be the shared `LevelProgress` with Prism's ids, cards, tutorial length and
  reason code `r3-g03.progress`: schema 1, one canonical encoding whose SHA-256 is stable across the host and both
  simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix and Ripple Clockwork
  progress digests MUST stay unchanged.
- **FR-R03G0307-012**: The settings of the input schema MUST be applied without changing the play state or the
  progress, and every model in this feature MUST be deterministic (no clock, random source or device state; the
  caller passes the system accessibility flags). Real GL stills of the clue frames of three levels and of the Reduce
  Flashing celebration end frame MUST be captured offscreen on both simulator runtimes and stored as PNG evidence with
  their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw hue clues; `.system` follows Differentiate Without Color. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller. The R03-G03-06 input settings (step travel, touch radius, highlight gain)
are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder and comfort** (VisualCore, reused unchanged): as in the overrides.
- **Prism progress rules**: Prism's configuration of the shared progress — ids `ps-001` … `ps-100`, band size 20, the 8
  idea-card ids, tutorial length 4, reason code `r3-g03.progress`.
- **Prism tutorial**: the `prism-symphony-basics` contract, the idea cards and the texts keyed by step id.
- **Prism feedback**: the status sentences, hint levels and hint sentences.
- **Prism clue set**: the (shape, pattern) of each hue glyph and of each fixed root; the clue of every voice segment
  and fixed-root ring of a level.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0307-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused actions, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0307-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0307-003**: For every one of the 5 status kinds after a check (unsounded chord, linked conflict, out of
  moves, impossible, solved) there is a level state that produces it, and its sentence equals the table entry (5 of
  5).
- **SC-R03G0307-004**: On all 100 catalog levels from their start, following the level-3 hint repeatedly solves the
  level within its budget, and every hint sentence names an adjustable prism and a place of that level (100 of 100).
- **SC-R03G0307-005**: In greyscale stills of 3 levels (ps-022 with a shared prism, ps-041 with linked neighbours,
  ps-061 with a fixed root), the clue coverage of each clued part matches its `SurfaceClue` twin within 2/255, and two
  segments carry equal clues exactly when they carry equal hues.
- **SC-R03G0307-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0307-007**: The canonical encoding of 6 Prism fixture progresses has the same SHA-256 on the host and both
  simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix and Ripple progress digests
  are unchanged.
- **SC-R03G0307-008**: GL stills of the clue frames (3 levels) and the Reduce Flashing celebration end frame are stored
  per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc_clueSurface` GLSL (GLSL ES 3.00, no extension) and match the CPU
  twin within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms and per-vertex hue steps the
  lit voice mesh already carries; no texture, buffer or mesh is added, so the R03-G03-05 budgets per tier hold.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Prism file re-implements a shared piece; any new game-independent piece goes to VisualCore.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G03-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G03-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown ("Nothing to acknowledge."); a hint request
  on a solved play ("The chords are solved.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is a grid of 44-point cells grouped by band, each cell with number, state symbol (lock, open
    ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list scrolls
    to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 12 hue clues plus the crosshatched root
  clues; at most the catalog's largest level (4 rings and 9 prisms).

## Counterexamples (real cases the feature must catch)

1. **Hue-only conflict.** In ps-041 two linked voices clash on neighbouring hues of the wheel; to a player with a
   colour vision deficiency the clashing hue and its neighbour look alike, so the block "both carry hue h" cannot be
   seen. The glyph clue on each segment (US4 scenario 1) and the hue names in speech make it visible.
2. **Locked behind one hard level.** With a strict chain, a player stuck on ps-062 (a ten-turn practice level) could
   never reach band 5; the band rule opens ps-081 after 10 solved levels of band 4 (US2 scenario 3).
3. **A hint that goes the long way round.** A prism with 5 places at place 1 whose target is place 5 is one turn back,
   not four forward; a hint from the index difference would say "forward" and waste three moves. The hint takes the
   direction from the witness's shorter-way turns (FR-006, SC-004).

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed prism.
- Two voice segments with equal clues and different hues, or a voice segment with the crosshatch pattern.
- A second copy of the progress, list, hint ladder or comfort logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the clue shapes and patterns, the
hue glyph, the flash limiter or the accessibility choice instead of using the shared ones, if it copies the shared
progress, list, hint or comfort code, or if it adds a second solver or a second action set.

## Exit gates

- Host tests: Prism's progress configuration over solve sequences, the tutorial transcripts, the status sentences,
  hints on all 100 levels, the progress encoding and its refusals, the clue set; the Helix and Ripple progress tests
  unchanged.
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still and the Reduce Motion frames, the progress digest.
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- `PrismSymphony/Core/PrismSymphonyProgress.swift` (Prism's configuration of the shared progress and list),
  `PrismSymphonyFeedback.swift`, `PrismSymphonyTutorial.swift`.
- `PrismSymphony/Scene/PrismSymphonyClues.swift`: the clue set.
- `PrismSymphony/CoreTests/PrismSymphonyProgressTests.swift`, `PrismSymphonyFeedbackTests.swift`,
  `PrismSymphonyTutorialTests.swift`; `PrismSymphony/SceneTests/PrismSymphonyCluesTests.swift`.
- `PrismSymphony/Experience/PrismSymphonyGuideViews.swift` (level list and guide panel).
- `PrismSymphony/ExperienceTests/PrismSymphonyGuideTests.swift`: simulator view tests and stills.
- Edits: `PrismSymphonyShaders.swift` and `PrismSymphonyLitDrawing.swift` (clues, Reduce Motion), the R03-G03-06
  input map values, `Package.swift` if needed, README files; any lifted shared piece with its tests and API baseline.
- Lifted shared pieces (plan research D1 … D3): `VisualCoreParameters/HueGlyphClue.swift` (hue glyph → clue, CPU
  twin), `VisualCoreRendering/GLSL/vc/hueclue.glsl` (GPU twin) and the `note` line of the shared `GuidePanelView`
  (the fallback notice of clarification 5), each with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags are passed in by the caller.
- Level ids are `ps-001` … `ps-100` in catalog order, as in R03-G03-03.
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- Hue clues are drawn on the voice tubes, whose lit mesh already carries the hue step per vertex (R03-G03-05).
