# Feature Specification: R03-G04-07 — Harmonic Archipelago: Onboarding, progression and accessibility

**Feature Branch**: `r03-g04-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-07 (migration ledger, game feature of experience R03-G04) · FR-R03G0407-###,
SC-R03G0407-###, T-R03G0407-###

**Input**: the archived R03-G04-07 `/speckit-specify` prompt (round3.md line 4823) with the canonical overrides of the
invocation. Product intent: "Tune waves across floating islands to build temporary bridges." Feature contract: "Build
multi-step tutorial, level selection, reliable feedback, reduce flashing, color-independent clues." Math basis:
u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases, sampled along 3D paths; solver basis:
bounded integer-frequency enumeration and adaptive swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Harmonic Archipelago targets of
  `Packages/ExperiencesRound03` (experience R03-G04) and, where a piece is game-independent, to the shared VisualCore
  packages. It adds no app target, bundle identifier, scheme or store listing. The app does not link the experience
  before its integration gate X-R03-G04, and the presenter that composes the pieces is not part of this feature. The
  experience is premium; entitlement comes from the shared purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts already lifted into VisualCore are reused
  unchanged:
  - `LevelProgressRules`, `LevelProgress<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `LevelList<Rules>`,
    `LevelState`, `LevelListEntry` and `HintLadder` (VisualCoreSimulation): the level progress, its opening rule
    (chain plus band rule), its canonical encoding, its typed decode refusals, the level list and the three-level
    hint ladder;
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideCameraTransition`, `GuideRefusalCue`,
    `GuideCuePresentation`, `GuideCelebration` and `GuideCelebrationClock` (VisualCoreExperience), and the guide panel
    with its note line (VisualCoreUI, R03-G03-07).

  Any further piece a second game would copy is lifted the same way (decided in the plan).
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` (VisualCoreSimulation);
  - `ClueShape`, `CluePattern` and `SurfaceClue` with its GLSL twin `vc_clueSurface` (VisualCoreParameters, R03-F08);
  - `FlashLimiterModel` (VisualCoreEffectsGraph) and the shared `GlowSetting.graph(reduceFlashing:)`;
  - `AccessibilityChoice` (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`.
- **One shared change proposed: an aspect-aware first view** (carried from R03-G04-06, plan §Implementation
  decisions). The shared authored framing (`SphereFraming.authoredCamera`, 2.2 radii, vertical field of view π/3)
  fits the level's bounding sphere vertically only; at a 390 × 844 portrait view the horizontal half-angle is about
  15°, so side islands lie outside the first view (ha-041 island 1 at NDC x −1.8 … −1.1). This feature specifies the
  first view of a level and proposes the framing change in VisualCoreScenes, with its failing test as the ADR
  trigger.
- **Persistence is R03-G04-08's.** This feature defines the progress configuration, its rules and its canonical
  encoding. Saving it to the device, version profiles and migration belong to R03-G04-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G04-05 (pass 2026-12-04): the lit look — dark lit rock under gold crowns, held membranes whose emissive core
    follows each ring's interference lift with a travelling shimmer, unsafe membranes drawn as desaturated ghosts,
    pale stones and storms with a cold rim, the CPU shading twin and its GLSL mirror (parity 0/255), the flash limiter
    under Reduce Flashing, `setReduceMotion` holding the beat (and so the membrane tick) at 0, five lit stills.
  - R03-G04-06 (pass 2026-12-04): the pure interaction controller on the shared `TwistControlGesture` (crown twist for
    the phase, rock drag for the mode, bridge reading, depth picking, bounded orbit), the shared `SteppedCommit`, the
    23-binding keyboard map and VoiceOver elements, typed refusal announcements, the UIKit input view and the
    selection lift; 40 transcripts with a pinned digest.
- **Content reused unchanged (R03-G04-03):** the 100-level curriculum `ha-001` … `ha-100` in 5 bands of 20. Each band
  opens with 2 authored levels carrying a teaching idea and a note (ideas: `oneBridge`, `tuneBack`, `sharedIsland`,
  `storm`, `clearance`, `practice`, `overtone`, `practice`, `drift`, `practice`); every entry carries its certified
  witness, contrast and budget. Levels have 2 … 6 islands, at most 5 bridges and at most 4 storm volumes.
- **Rules reused unchanged (R03-G04-01, R03-G04-02):** `HarmonicArchipelagoPlay.apply(_:)` with the actions
  `tuneMode`, `tunePhase`, `setMode`, `setPhase` (one move each), `undo`, `redo`, `restart` and `commit`; statuses
  `playing`, `solved`, `blocked(missedStone(bridge:stone:) | touchedVolume(bridge:volume:) | crossing(first:second:))`
  and `failed(noMovesLeft | impossible)`; the judgement holds a bridge for 7 membrane ticks and names the failing
  tick; `HarmonicArchipelagoSolver.solve(_:start:budget:)` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:certificate:)` and `undecided(work:)`; the witness gives the target setting and the ±1 tunes
  (island, phase or mode, by) that reach it, each control the shorter way round its ring.

## Clarifications

### Session 2026-12-04

Answered autonomously under the owner's standing delegation (resolve every open choice with deterministic behaviour
and existing project patterns, record the rejected alternatives). Public APIs checked in code on 2026-12-04:
`SphereFraming` (yaw 0.6, pitch 0.35, `distanceFactor` 2.2, `fovY` π/3, `authoredCamera(centre:radius:)`,
`orbitLimits(centre:radius:)` with distance 1.2 r … 4 r, `camera(orbit:radius:)` with far = distance + 2 r);
`ClueShape` (circle 0, square 1, triangle 2, diamond 3, hexagon 4, plus 5, ring 6, star 7), `CluePattern` (solid,
stripes, dots, crosshatch), `SurfaceClue.cell(position:normal:cell:)` and `coverage(…)`; `HueGlyphClue` (hue-specific,
not reused here); Ripple Clockwork's per-part clue uniforms (`setClues(level:on:)`, four uniforms per part draw); the
Archipelago scene constants (`stripWidth` 0.30, `crownLift` 0.08) and lit drawing (`setReduceMotion`, per-part
`setSelect`, the drawn setting through `update(settings:)`); the R03-G04-06 `bridgeReading`.

- Q: Which clue does each part carry, and how large is a clue cell? → A: bridge b (0-based) takes the shape
  [circle, triangle, square, diamond, star][b] (the most distinct silhouettes; the catalog has at most 5 bridges); its
  membrane uses pattern solid while it holds and stripes while unsafe, its stone group pattern dots; every storm
  volume uses shape plus with pattern crosshatch. Cells come from scene geometry: a membrane cell is the strip width
  (0.30 world units), a stone group's cell 0.5 × the smallest stone radius of its bridge, a storm's cell 0.5 × the
  smallest capsule radius of the level; antialias 0.08 cell units, as in Ripple and Prism. Rejected: hexagon for
  bridge 5 (reads as a circle at small cells); a clue per stone (stones of a bridge are one merged part since
  R03-G04-04); numbering glyphs (digits are text, not shapes, and fail at small cells).
- Q: How does the first view fit a portrait view, and what happens to the orbit limits? → A: for a view aspect
  a = width ÷ height ≥ 1 the first view is exactly `SphereFraming.authoredCamera(centre:radius:)` (the same code path,
  so bit for bit). For a < 1 the distance grows to keep the vertical margin in the horizontal direction:
  d = 2.2 r × sin(π/6) ÷ sin(atan(tan(π/6) × a)) (about 4.27 r at 390 × 844), with yaw, pitch and field of view
  unchanged; the orbit's maximum distance becomes max(4 r, d × 4 ÷ 2.2) and its authored distance d, so reset returns
  to the first view and the zoom-out range keeps its ratio. A crown centre must lie at least the touch radius (22
  points) inside every edge of the first view (US5 scenario 5, SC-008). Rejected: a wider field of view in portrait
  (distorts the islands and changes the look); fitting the bounding box instead of the sphere (the first view would
  jump when the yaw changes); per-game framing (duplicate logic, rule 13).
- Q: Which setting's verdict do the membrane clues show while a pending count is previewed? → A: the drawn setting,
  the same one the membrane colours show: the R03-G04-06 preview hands the pending setting to the drawing, so the
  verdict pattern (solid or stripes) changes with the colour on the same frame and never disagrees with it. The
  status sentence and the accessibility verdicts keep describing the current (committed) setting. Rejected: clues of
  the committed setting during a preview (colour and pattern would disagree).
- Q: How exactly does an island's accessibility value add its bridge verdicts? → A: after the R03-G04-06 value (and
  its pending clause) the value adds "; bridges: " and, for each bridge touching the island in bridge order, its
  number and the state words of the R03-G04-06 `bridgeReading` ("holds", or "unsafe, misses stone 1", "unsafe, touches
  storm 2", "unsafe, crosses bridge 3"), joined by "; ". An island on no bridge adds nothing (the catalog has none).
  Rejected: repeating the whole bridge reading with its island pair (doubles the length; the bridge elements already
  read it).

## Product meaning

A new player meets floating islands joined by glowing wave membranes and must learn, without a manual, that turning
an island's crown shifts its phase, dragging its rock changes its mode, and a bridge holds only when its membrane
passes its stepping stones in order, keeps clear of storms and of the other bridges, for every tick. This feature
teaches that by playing, lets the player choose where to play next among 100 levels, explains every outcome in plain
words, and makes the game fully playable for players who cannot tell the membrane colours apart, who are sensitive to
flashing or motion, who use VoiceOver, or who hold the phone upright.

Whether a bridge holds is shown today by colour and brightness alone (a gold emissive membrane against a desaturated
ghost). That verdict is the whole outcome of a move, so it must be readable without colour, by sight and by speech.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Harmonic Archipelago. Level 1 shows one short instruction at a time. Each instruction
completes when the player does what it asks, and the next one appears. When a band's authored level introduces a new
idea (a shared island, storms, clearance, overtones, drift, a practice level), a one-line card names the idea the
first time that level opens.

**Why this priority**: without it a new player cannot discover the tune-the-island and check loop.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Twist an island's crown to shift its
   wave, or drag its rock to change the wave's shape." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted tune or set, **Then** the instruction becomes
   "Make the bridge pass both stepping stones in order, then press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "Tunes wrap round: one step back can
   be shorter than three forward." and it completes when level 2 is solved; then "Undo, Redo and Restart are free;
   only tunes and sets use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its catalog
   note ("The middle island drives both bridges; tuning it moves the two at once.") once; on a later visit no card
   appears.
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

After every check the player reads (and hears) exactly why the bridges held or not, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each block and failure kind, a level state that produces it is checked against its exact
sentence; hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios** (islands, bridges, stones, storms, places and steps are numbered from 1 for the player):

1. **Given** a check that ends `blocked(missedStone(bridge: 1, stone: 0))` on a level without drift, **Then** the text
   is "Bridge 2 misses stone 1." and, on a level with drift whose judgement fails at tick 3 (0-based), "Bridge 2 misses
   stone 1 at tick 4 of 7."
2. **Given** `blocked(touchedVolume(bridge: 0, volume: 1))`, **Then** "Bridge 1 touches storm 2." (plus the tick
   clause of scenario 1 on a drifting level).
3. **Given** `blocked(crossing(first: 0, second: 2))`, **Then** "Bridges 1 and 3 come too close where they cross."
   (plus the tick clause on a drifting level).
4. **Given** `solved`, **Then** "Every bridge holds: solved."; **given** `failed(noMovesLeft)`, **then** "Out of moves
   — undo or restart to keep playing" (the shared text); **given** `failed(impossible)`, **then** "No setting holds
   every bridge."
5. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the island to work on ("Work on island 2."), then the control and direction ("Tune island 2's crown forward." or
   "Tune island 2's rock back."), then the exact target ("Set island 2's crown to step 3 of 4 (1 tune back)." or "Set
   island 2's rock to mode 3, place 2 of 3 (1 tune forward)."); each is taken from the witness solved from the current
   settings.
6. **Given** the current settings already solve the level, **Then** the hint is "Every bridge would hold: press
   Check."
7. **Given** the fastest answer needs more moves than are left, **Then** the hint is "Not enough moves left to reach an
   answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell the membrane colours apart can still see which bridge holds and which does not, which
stepping stones belong to which bridge, and where the storms are.

**Why this priority**: the held-or-unsafe verdict is the outcome of every move; without a second code the game is
unreadable for a player with a colour vision deficiency or low contrast vision.

**Independent Test**: render the lit stills of three levels in greyscale and check that every membrane carries the
clue of its bridge and verdict, every stone group the clue of its bridge, every storm its own clue, and that the
accessibility values name the verdicts.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** each membrane carries its bridge's shape (bridge 1 circle, 2 triangle, 3 square, 4
   diamond, 5 star) with the pattern solid while the bridge holds and stripes while it is unsafe, for the drawn
   setting (clarification 3); the clue changes with the verdict and with nothing else.
2. **Given** clues on, **Then** the stepping stones of bridge b carry bridge b's shape with the pattern dots, so a
   player can tell which stones a membrane must pass; storm volumes carry the plus shape crosshatched, a pattern no
   membrane or stone uses.
3. **Given** VoiceOver, **Then** an island's value adds the verdict of each bridge it carries ("; bridges: 1 holds;
   2 unsafe, misses stone 1", clarification 4), using the bridge reading of R03-G04-06, so the puzzle can be solved by
   ear.
4. **Given** the clue setting resolved off (following the system with Differentiate Without Color off), **Then** no
   clue is drawn and the frame equals the R03-G04-05 lit frame.

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion, and a player
holding the phone upright sees every island when a level opens.

**Why this priority**: required for safe premium play; the glowing signature must not exclude anyone, and a level
whose islands start off screen hides part of the puzzle.

**Independent Test**: run the solve celebration, the refusal cues and the membrane animation with Reduce Flashing and
Reduce Motion on, and check the luminance trace and the cue list; project every island of the curriculum at the first
view of a portrait and a landscape phone viewport.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow uses the reduced graph.
2. **Given** Reduce Flashing on, **When** a move is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a move is refused with `shakeIsland` or `lockIsland`, **Then** the island does
   not shake or wobble; the refusal is still shown and announced.
4. **Given** Reduce Motion on, **Then** the shimmer and the membrane tick hold still at beat 0 (the drawing's existing
   `setReduceMotion`), a drifting level's failing tick is named in words (US3 scenario 1), and the camera cuts instead
   of gliding when the view resets or a level opens.
5. **Given** any of the 100 levels opened on a 390 × 844 portrait or an 844 × 390 landscape view, **Then** every
   island's crown centre projects at least 22 points inside every edge of the view (clarification 2), and the reset
   view returns to that first view.

---

### Edge Cases

- **Tutorial during a refused action**: a refused tune or set is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved gives "The bridges are solved."; failed gives the failure sentence.
- **Hint past the solver budget** (`undecided`): "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "No setting holds every
  bridge."
- **A hint on a fixed control**: the witness never tunes a fixed control, so no hint names one.
- **A two-place mode list**: forward and back reach the same place; the hint says "forward" (the witness's +1) and the
  level-3 sentence gives "1 tune".
- **An island whose one control is adjustable**: the hint names that control ("crown" or "rock") only.
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G04-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no surface-clue path; the accessibility values still name
  every verdict, and while it draws with clues on the guide panel shows "Bridge marks need the full renderer."
- **A stone group shared by no bridge** cannot occur (stones belong to one bridge by construction); a level with more
  than five bridges cannot occur (the catalog's maximum is 5; the validator refuses more).
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every bridge holds".
- **Square, landscape and portrait views of the same level**: the first view fits the sphere in the narrower
  direction; at a square view (the R03-G04-05 still edge) it is exactly the R03-G04-05 authored camera.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0407-001**: The tutorial MUST be a `TutorialContract` with id `harmonic-archipelago-basics` and exactly 4
  steps in order: `tune` (`.move`), `check` (`.solveLevel("ha-001")`), `back` (`.solveLevel("ha-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted tunes and sets (`moved`),
  solves (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and only while
  the tutorial setting is on.
- **FR-R03G0407-002**: The first opening of each authored level whose idea is not `oneBridge` or `tuneBack` (levels
  21, 22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which
  cards were seen.
- **FR-R03G0407-003**: Level opening MUST follow the shared rule of `LevelProgress`: level 1 is open; level k + 1 is
  open when level k is solved; the first level of band b + 1 is open when at least 10 levels of band b are solved.
  Nothing else opens a level. Harmonic Archipelago MUST configure the shared rule, not re-implement it.
- **FR-R03G0407-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0407-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with numbers filled in (US3 scenarios 1 … 4); on a level whose drift is above 0 a block sentence MUST add the
  failing tick ("at tick t + 1 of 7"). The sentence MUST be shown and announced and never depend on colour.
- **FR-R03G0407-006**: Hints MUST come in three levels (island; control and direction; exact target) computed by
  `HarmonicArchipelagoSolver.solve(level, start: currentSettings)`. The first tune of the witness gives the island,
  the control (crown for the phase, rock for the mode) and the direction (+1 "forward", −1 "back"); the witness target
  gives the step or mode place (numbered from 1) and the number of tunes of that control, the shorter way round.
  Hints MUST NOT change the play state, the move count or the fingerprint; the shared hint ladder resets to level 1
  after any accepted action, undo, redo or restart.
- **FR-R03G0407-007**: The special hints of US3 scenarios 6 and 7 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence. The cost of the fastest answer is the number of controls whose
  witness target differs from the current setting (one set each).
- **FR-R03G0407-008**: When the `clues` setting resolves to on, every membrane MUST carry its bridge's shape with the
  pattern solid (holds) or stripes (unsafe), every stone group its bridge's shape with dots, and every storm volume the
  plus shape crosshatched (US4 scenarios 1 and 2, cells and shapes of clarification 1), drawn with `SurfaceClue` as a
  darkening of 0.45 × coverage; two membranes MUST carry the same clue only when they are the same bridge in the same
  verdict.
- **FR-R03G0407-009**: Accessibility values of islands MUST add the verdict of each bridge the island carries, in
  bridge order, through the R03-G04-06 bridge reading (US4 scenario 3); the R03-G04-06 labels, actions, pending
  clause, bridge elements and key table are kept.
- **FR-R03G0407-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve and `flashBudget` the outlined counter; the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `GlowSetting.graph(reduceFlashing: true)`. When the
  shell's Reduce Motion resolves to on, the shake, wobble, shimmer, membrane tick and camera glides MUST be replaced as
  in US5.
- **FR-R03G0407-011**: The progress MUST be the shared `LevelProgress` with Harmonic Archipelago's ids, cards,
  tutorial length and reason code `r3-g04.progress`: schema 1, one canonical encoding whose SHA-256 is stable across
  the host and both simulator runtimes, and a decode that refuses with the shared typed cases. The Harmonic Helix,
  Ripple Clockwork and Prism Symphony progress digests MUST stay unchanged. The settings of the input schema MUST be
  applied without changing the play state or the progress, and every model in this feature MUST be deterministic (no
  clock, random source or device state; the caller passes the system accessibility flags).
- **FR-R03G0407-012**: The first view of a level MUST fit the level's bounding sphere in the narrower direction of
  the view (US5 scenario 5) through one shared, aspect-aware framing; at an aspect of 1 or wider it MUST equal the
  current authored camera exactly, so the R03-G04-05 look digest and lit stills and the R03-G04-06 interaction digest
  stay as pinned, and the orbit limits MUST still contain the first view. Real GL stills of the clue frames of three
  levels, of the Reduce Flashing celebration end frame and of a portrait first view MUST be captured offscreen on both
  simulator runtimes and stored as PNG evidence with their SHA-256; these are renderer output, not mockups.

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw bridge clues; `.system` follows Differentiate Without Color. |

Both fields are the shared `GuideSettings`. Reduce Flashing and Reduce Motion are not game settings: they come from the
app shell and are passed in by the caller, as is the view's aspect for the first view. The R03-G04-06 input settings
(step travel, touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress, list, hint ladder and comfort** (VisualCore, reused unchanged): as in the overrides.
- **Archipelago progress rules**: the configuration of the shared progress — ids `ha-001` … `ha-100`, band size 20,
  the 8 idea-card ids, tutorial length 4, reason code `r3-g04.progress`.
- **Archipelago tutorial**: the `harmonic-archipelago-basics` contract, the idea cards and the texts keyed by step id.
- **Archipelago feedback**: the status sentences, hint levels and hint sentences.
- **Archipelago clue set**: the (shape, pattern) of every membrane by bridge and verdict, of every stone group and of
  the storm volumes of a level.
- **First view**: the authored camera of a level for a given view aspect (proposal: a shared aspect-aware framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0407-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused actions, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0407-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0407-003**: For every one of the 6 status kinds after a check (missed stone, touched storm, crossing, out of
  moves, impossible, solved) there is a level state that produces it, and its sentence equals the table entry (6 of
  6), with the tick clause on a drifting level.
- **SC-R03G0407-004**: On all 100 catalog levels from their start, following the level-3 hint repeatedly solves the
  level within its budget, and every hint sentence names an adjustable control and a place of that level (100 of
  100).
- **SC-R03G0407-005**: In greyscale stills of 3 levels (ha-021 with a shared island, ha-041 with crossing bridges,
  ha-081 with drift), the clue coverage of each clued part matches its `SurfaceClue` twin within 2/255, and two
  membranes carry equal clues exactly when they are the same bridge in the same verdict.
- **SC-R03G0407-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance; with Reduce Motion on, two frames 0.5 s apart of a playing level are identical.
- **SC-R03G0407-007**: The canonical encoding of 6 Archipelago fixture progresses has the same SHA-256 on the host and
  both simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix, Ripple and Prism
  progress digests are unchanged.
- **SC-R03G0407-008**: On all 100 levels at a 390 × 844 and an 844 × 390 view, every island's crown centre projects
  at least 22 points inside every edge of the first view (200 of 200 views); at a square view the
  first view equals the R03-G04-05 camera bit for bit, and the R03-G04-05 look digest, lit stills and the R03-G04-06
  interaction digest are unchanged. GL stills of the clue frames (3 levels), the Reduce Flashing celebration end frame
  and a portrait first view are stored per runtime with their SHA-256 and differ between the runtimes by at most 2/255
  per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `vc_clueSurface` GLSL (GLSL ES 3.00, no extension) and match the CPU
  twin within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget. Clues add uniforms per part draw; no texture,
  buffer or mesh is added, so the R03-G04-05 budgets per tier hold.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Archipelago file re-implements a shared piece; any new game-independent piece goes to VisualCore with
  its tests, `///` docs and API baseline, and its adopters keep every pin.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G04-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G04-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown ("Nothing to acknowledge."); a hint request
  on a solved play ("The bridges are solved.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is a grid of 44-point cells grouped by band, each cell with number, state symbol (lock, open
    ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list scrolls
    to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 5 bridge shapes × 2 verdict patterns, dots
  for stones, crosshatch for storms; at most the catalog's largest level (6 islands, 5 bridges, 4 storms).

## Counterexamples (real cases the feature must catch)

1. **A verdict told by colour alone.** In ha-041 two bridges cross; when one is unsafe its membrane turns into a
   desaturated ghost next to a held gold membrane. In greyscale at a low quality tier the two read as similar grey
   ribbons, so "which bridge failed" cannot be seen. The bridge shape and the solid-or-stripes verdict pattern (US4
   scenario 1) and the spoken verdicts make it visible.
2. **Locked behind one hard level.** With a strict chain, a player stuck on ha-062 (a 12-tune practice level) could
   never reach band 5; the band rule opens ha-081 after 10 solved levels of band 4 (US2 scenario 3).
3. **Islands off the first view.** At a 390 × 844 portrait view the current authored camera puts ha-041's first island
   outside the view (NDC x −1.8 … −1.1, measured in R03-G04-06); the player would start a level without seeing a
   control it must tune. The aspect-aware first view (FR-012, SC-008) brings every island inside.

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count, or names a fixed control.
- Two membranes with equal clues that are different bridges or in different verdicts; a membrane or stone with the
  crosshatch pattern.
- A first view at an aspect of 1 or wider that differs from the R03-G04-05 authored camera.
- A second copy of the progress, list, hint ladder, comfort or framing logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the clue shapes and patterns, the
flash limiter, the accessibility choice or the framing instead of using the shared ones, if it copies the shared
progress, list, hint or comfort code, or if it adds a second solver or a second action set.

## Exit gates

- Host tests: the Archipelago progress configuration over solve sequences, the tutorial transcripts, the status
  sentences, hints on all 100 levels, the progress encoding and its refusals, the clue set, the first view of all 100
  levels at both phone aspects; the Helix, Ripple and Prism progress tests and every framing adopter's pins
  unchanged.
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills, the Reduce
  Flashing still, the Reduce Motion frames, the portrait first-view still, the progress digest.
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- `HarmonicArchipelago/Core/HarmonicArchipelagoProgress.swift` (the configuration of the shared progress and list),
  `HarmonicArchipelagoFeedback.swift`, `HarmonicArchipelagoTutorial.swift`.
- `HarmonicArchipelago/Scene/HarmonicArchipelagoClues.swift`: the clue set.
- `HarmonicArchipelago/CoreTests/HarmonicArchipelagoProgressTests.swift`, `HarmonicArchipelagoFeedbackTests.swift`,
  `HarmonicArchipelagoTutorialTests.swift`; `HarmonicArchipelago/SceneTests/HarmonicArchipelagoCluesTests.swift`.
- `HarmonicArchipelago/Experience/HarmonicArchipelagoGuideViews.swift` (level list and guide panel).
- `HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoGuideTests.swift`: simulator view tests and stills.
- Edits: `HarmonicArchipelagoShaders.swift` and `HarmonicArchipelagoLitDrawing.swift` (clues), the R03-G04-06 input
  map values and the interaction's first view, `Package.swift` if needed, README files.
- Shared (proposal, decided in the plan): an aspect-aware authored framing in `VisualCoreScenes/SphereFraming.swift`
  with its tests and API baseline; any other lifted piece (for example an index-to-clue mapping a second game would
  copy) with its tests and API baseline.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags and the view's aspect are passed in by the caller.
- Level ids are `ha-001` … `ha-100` in catalog order, as in R03-G04-03.
- "Unaided" means the third hint level was never shown during the play that solved the level (the shared hint
  ladder's rule).
- The membrane verdict (held or unsafe) of the current setting is the one the R03-G04-05 drawing already shades.
- The shared clue shapes include at least 5 distinct shapes (8 per the R03-F08 `ClueShape`).
