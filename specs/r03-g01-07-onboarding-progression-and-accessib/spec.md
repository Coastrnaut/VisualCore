# Feature Specification: R03-G01-07 — Harmonic Helix: Onboarding, progression and accessibility

**Feature Branch**: `r03-g01-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-07 (migration ledger, game feature of experience R03-G01) · FR-R03G0107-###,
SC-R03G0107-###, T-R03G0107-###

**Input**: the archived R03-G01-07 `/speckit-specify` prompt (round3.md line 1628) with the canonical overrides of the
invocation. Product intent: "Adjust phase offsets so three spirals touch fixed target rings." Feature contract:
"Build multi-step tutorial, level selection, reliable feedback, reduce flashing, color-independent clues." Math basis:
u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases; solver basis: bounded
integer-frequency enumeration and swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing targets of `Packages/ExperiencesRound03`
  (experience R03-G01 only). It adds no app target, bundle identifier, scheme or store listing. The app does not link
  the experience before its integration gate X-R03-G01, and the presenter that composes the pieces is not part of
  this feature. The experience is premium; entitlement comes from the shared purchase controller, and nothing here
  touches it.
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` (VisualCoreSimulation)
    for the tutorial steps;
  - `ClueShape`, `CluePattern`, `ClueReference` and `SurfaceClue` (VisualCoreParameters, R03-F08) for the
    colour-independent clues on 3D surfaces;
  - `FlashLimiterModel` (VisualCoreEffectsGraph) and the look's `glowGraph(reduceFlashing:)` (R03-G01-05) for Reduce
    Flashing;
  - `AccessibilityChoice` (VisualCoreExperience) for the follow-system / on / off settings;
  - `HUDScale` and the scene accessibility of R03-F08 for text size and VoiceOver.
- **Persistence is R03-G01-08's.** This feature defines the progress value, its rules and its canonical encoding.
  Saving it to the device, version profiles and migration belong to R03-G01-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G01-05 (pass 2026-12-03): the lit drawing, the glow per tier (none at tier 3, halved under Reduce Flashing),
    the look table and the frame-time governor, with five lit stills per runtime.
  - R03-G01-06 (pass 2026-12-03): the pure interaction controller (depth picking, one turn per drag, orbit camera),
    the keyboard map and VoiceOver commands with equal action lists, typed refusal announcements, the UIKit input view
    and the selection highlight; the shared gesture arbiter reports every move (ADR-0012).
- **Content reused unchanged (R03-G01-03):** the 100-level curriculum in 5 bands of 20. Each band opens with 2
  authored levels that carry a teaching idea and a note of at most 80 characters; every entry carries its certified
  minimal witness (unit turns, target steps), its contrast (a wrong turn and the block it causes) and its budget.
- **Rules reused unchanged (R03-G01-01, R03-G01-02):** `HarmonicHelixPlay.apply(_:)` with the actions `turn`, `set`,
  `undo`, `redo`, `restart` and `commit`; statuses `playing`, `solved`, `blocked(ringMissed | outOfOrder | volume |
  heldOnly)` and `failed(noMovesLeft | impossible)`; `HarmonicHelixSolver.solve(_:start:budget:)` with the results
  `solved(witness)`, `trivial`, `unsolvable` and `undecided`.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation (archived clarify prompt: resolve every open choice with
deterministic behaviour and existing project patterns, record the rejected alternatives). Public APIs checked in code
on 2026-12-03: `ClueShape` (8 shapes), `CluePattern` (solid, stripes, dots, crosshatch), `SurfaceClue.coverage` and
its GLSL twin `vc_clueSurface` in `vc/clue3d.glsl`; `FlashLimiterModel(limitPerSecond: 0.3)`, which `EffectScene`
appends as the last pass when `reduceFlashing` is set; `ShellPreferences.reduceMotion`, `.reduceFlashing`
(`AccessibilityChoice`) and `.colorVision`; `HarmonicHelixSolver.solve(_:start:budget:)`.

- Q: How are the colour-independent clues drawn, and which clue does each spiral get? → A: in the existing lit and
  unlit fragments, by `vc_clueSurface` on the world-space position and normal of the spiral's tube and of its rings,
  with three per-part uniforms (shape, pattern, on/off). Covered pixels are darkened: c · (1 − 0.45 · coverage), so
  the clue is a luminance contrast visible in greyscale. Spiral 1: circle, solid; spiral 2: triangle, stripes;
  spiral 3: diamond, dots. The cell size is one world unit of the level grid scaled to the tube radius (fixed per
  level). The CPU twin is `SurfaceClue.coverage` with the same darkening. Rejected: decal geometry (changes the
  pinned R03-G01-04 scene digest); textures or atlases (not code art, and a second asset path); a hue shift (still
  colour-dependent).
- Q: How is ring order shown without colour? → A: by height. Rings are threaded from the bottom of the braid up, so
  order is already spatial; the accessibility label of each ring states its order ("ring 2 of spiral 1, circles"),
  and the level 2 instruction says "from the bottom up". No notches are drawn. Rejected: notches in the ring mesh
  (changes the scene digest); notches in the shader (needs a per-ring angle frame for a cue the height already
  gives).
- Q: Which settings are the game's own, and which come from the app? → A: the game owns `tutorial` (Bool) and
  `clues` (`AccessibilityChoice`). Reduce Flashing and Reduce Motion are the app shell's settings
  (`ShellPreferences.reduceFlashing` and `.reduceMotion`, each resolved against the system), passed in by the caller;
  the game adds no copy. `clues` set to `.system` resolves on when Differentiate Without Color is on or the shell's
  colour vision is not standard. Rejected: per-game copies of Reduce Flashing and Reduce Motion (two switches could
  disagree, and the shell already offers them).
- Q: What exactly does Reduce Flashing change, and how is it measured? → A: the solve celebration is a glow-factor
  curve. Normal: one pulse from 1.0 to 1.6 in 0.15 s and back to 1.0 by 0.6 s. Reduced: a ramp from 1.0 to 1.25
  over 1.0 s, held while the level stays open. `flashBudget` becomes a 1 s outlined move counter instead of a pulse.
  On top, `EffectScene` applies the shared flash limiter (mean-luminance change at most 0.3 per second). Measurement:
  the reduced celebration curve sampled at 60 Hz through `FlashLimiterModel(limitPerSecond: 0.3)` needs no limiting
  (displayed equals measured within 1e-9 on every frame), and the stored still is the end frame. Rejected: muting
  the celebration (no reliable solve feedback); relying only on the limiter (the curve itself must be calm, so the
  limiter never clips feedback).
- Q: How is progress encoded and what does a decode refuse? → A: canonical JSON with sorted keys and no spaces:
  `{"cards":[…],"last":"hh-…"|null,"schema":1,"solved":[…],"tutorialStep":n,"unaided":[…]}`, id lists sorted and
  unique. The decode refuses, as `HelixProgressError`: `damaged` (not this shape), `schema(n)` (newer than 1),
  `unknownLevel(id)`, `duplicate(id)`, `unaidedNotSolved(id)`, `cardNotAuthored(id)` (a card id that is not one of
  the 8 idea-card levels) and `tutorialStep(n)` (outside 0 … 4). The solved and unaided sets only grow. Storing the
  value is R03-G01-08's; on a refusal the caller starts from a fresh progress. Rejected: a bit string (opaque to
  review and migration); storing whole plays here (persistence of play is R03-G01-08's).

## Product meaning

A new player meets three glowing spirals and a few rings and must learn, without a manual, that each spiral is turned
by a dial and must thread its own rings. This feature teaches that by playing, lets the player choose where to play
next among 100 levels, explains every outcome in plain words, and makes the game fully playable for players who cannot
tell the spiral colours apart, who are sensitive to flashing, or who use VoiceOver.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Harmonic Helix. Level 1 shows one short instruction at a time. Each instruction completes
when the player does what it asks, and the next one appears. When the band's authored levels introduce a new idea (two
dials, a forbidden sphere, a second spiral, spin), a one-line card names the idea the first time that level opens.

**Why this priority**: without it a new player cannot discover the drag-to-turn and check loop.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Drag the glowing spiral along the
   braid to turn its dial." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted turn or set, **Then** the instruction becomes
   "Thread the ring, then press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "A spiral threads its rings in order,
   from the bottom up." and it completes when level 2 is solved; then "Undo, Redo and Restart are free; only turns
   use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its note
   ("Two dials shape one spiral: one bends it across, one front to back.") once; on a later visit no card appears.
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

After every check the player reads (and hears) exactly why the braid passed or failed, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each block and failure kind, a level state that produces it is checked against its exact
sentence; hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios**:

1. **Given** a check that ends `blocked(ringMissed(spiral 1, order 0))`, **Then** the text is "Spiral 2 misses its
   first ring." (spirals and rings are numbered from 1 for the player).
2. **Given** `blocked(outOfOrder(spiral 0))`, **Then** "Spiral 1 threads its rings out of order: bottom ring first."
3. **Given** `blocked(volume(contact))`, **Then** "Spiral s touches sphere v." with the contact's spiral and volume.
4. **Given** `blocked(heldOnly(t))` on a spinning level, **Then** "The braid held for t of 6 ticks: it must hold for
   6."
5. **Given** `failed(noMovesLeft)`, **Then** "Out of moves — undo or restart to keep playing" (the R03-G01-06 text).
6. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the spiral to work on, then the dial and direction, then the exact step to set; each is taken from a minimal
   witness solved from the current steps.
7. **Given** the current steps already solve the level, **Then** the hint is "The braid is ready: press Check."
8. **Given** the dials that must change outnumber the moves left, **Then** the hint is "Not enough moves left to
   reach an answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell cyan, magenta and gold apart can still tell which ring belongs to which spiral and which ring
comes first.

**Why this priority**: three coloured spirals and their rings are the whole puzzle; colour alone would lock out
colour-blind players.

**Independent Test**: render the lit stills of three levels in greyscale and check that each spiral and its rings
carry a distinct shape and pattern, and that the accessibility labels name them and the ring order.

**Acceptance Scenarios**:

1. **Given** a level with 3 spirals, **Then** each spiral and every ring of that spiral carry the same surface clue
   (spiral 1 circles solid, spiral 2 triangles striped, spiral 3 diamonds dotted), and the three clues differ.
2. **Given** a spiral with 2 or more rings, **Then** the rings are threaded from the bottom up, so their order is
   given by height, and each ring's accessibility label states its order; nothing depends on colour.
3. **Given** VoiceOver, **Then** a spiral is read as "spiral 2, triangles, dial 1 step 5 of 16" and a ring as "ring 1
   of spiral 2, triangles".
4. **Given** the clue setting resolved off (when it follows the system: Differentiate Without Color off and standard
   colour vision), **Then** no clue
   is drawn and the frame equals the R03-G01-05 lit frame.

---

### User Story 5 - Calm visuals (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion.

**Why this priority**: required for safe premium play; the visual signature must not exclude anyone.

**Independent Test**: run the solve celebration, the refusal cues and a spinning level with Reduce Flashing and Reduce
Motion on, and check the luminance trace and the cue list.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter (mean-luminance change at most 0.3 per second) never
   has to clip, and the glow is halved (R03-G01-05).
2. **Given** Reduce Flashing on, **When** a move is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a move is refused with `shakeDial`, **Then** the spiral does not shake; the
   refusal is still shown and announced.
4. **Given** Reduce Motion on, **When** the view resets or a level opens, **Then** the camera cuts to the new view
   instead of gliding; the rule spin of a spinning level still advances per tick (it is gameplay) and each tick is
   drawn as a step.

---

### Edge Cases

- **Tutorial during a refused action**: a refused turn is not a move and does not complete a `.move` step.
- **Undo, redo and restart in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved shows no hint; failed shows the failure hint (scenario 3.5).
- **Hint past the solver budget** (`undecided`): "No answer was found in time: try undo or restart." The catalog's
  largest certified work is far below the budget, so this is not expected on catalog levels; it is still defined.
- **Unsolvable** (`unsolvable`, only for a level certified impossible, none in the campaign): "This braid has no
  answer."
- **Progress decoded with an unknown level id, a solved set larger than 100 or a tutorial step past the end**: the
  decode is refused with a typed error; the caller (R03-G01-08) falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback draws flat colours through the shared mesh renderer and has no
  surface-clue path. With clues on, it draws each spiral and that spiral's rings at a distinct lightness (spiral 1
  dark, 2 middle, 3 light; research D3), so ownership stays visible in greyscale; labels still name the shapes.
- **All 100 levels solved**: every level is open and solved; the level list shows "Every braid threaded" in the
  header.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0107-001**: The tutorial MUST be a `TutorialContract` with id `harmonic-helix-basics` and exactly 4 steps
  in order: `turn` (`.move`), `check` (`.solveLevel("hh-001")`), `order` (`.solveLevel("hh-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be a `TutorialContractProgress` advanced only by accepted
  turns and sets (`moved`), solves (`solved(id)`) and the acknowledge control. The instruction MUST show only on
  levels 1 and 2 and only while the tutorial setting is on.
- **FR-R03G0107-002**: The first opening of each authored level whose idea is not `oneDial` or `ringOrder` (levels
  21, 22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which
  cards were seen.
- **FR-R03G0107-003**: Level opening MUST follow the rule: level 1 is open; level k + 1 is open when level k is
  solved; the first level of band b + 1 is open when at least 10 levels of band b are solved. Nothing else opens a
  level.
- **FR-R03G0107-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0107-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with numbers filled in (US3 scenarios 1 … 5; `solved` → "Every spiral threads its rings: solved.";
  `failed(impossible)` → "This braid has no answer."). The sentence MUST be shown and announced, and never depend on
  colour.
- **FR-R03G0107-006**: Hints MUST come in three levels (spiral, dial and direction, exact step) computed by
  `HarmonicHelixSolver.solve(level, start: currentSteps)` from the current state. The first turn of the witness gives
  the spiral and direction; the witness target gives the step. Hints MUST NOT change the play state, the move count or
  the fingerprint; they reset to level 1 after any accepted action, undo, redo or restart.
- **FR-R03G0107-007**: The special hints of US3 scenarios 7 and 8 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence.
- **FR-R03G0107-008**: Each spiral index s (0 … 2) MUST have a fixed clue: a distinct (`ClueShape`, `CluePattern`)
  pair (clarification 1), drawn with `SurfaceClue` on that spiral's tube and on every ring of that spiral as a
  darkening of 0.45 × coverage. Ring order is given by height (clarification 2). The clue MUST be drawn when the
  `clues` setting resolves to on (default `.system`: Differentiate Without Color on or non-standard colour vision).
- **FR-R03G0107-009**: Accessibility labels and values of spirals, dials and rings MUST include the clue's shape name
  and the ring order, as in US4 scenario 3; the R03-G01-06 dial labels gain the shape name.
- **FR-R03G0107-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the reduced
  curve and `flashBudget` the outlined counter (clarification 4); the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `glowGraph(reduceFlashing: true)`. When the
  shell's Reduce Motion resolves to on, the shake and camera glides MUST be replaced as in US5; rule spin stays.
- **FR-R03G0107-011**: The progress MUST be a value with schema 1 holding: the solved level ids, the unaided ids, the
  seen idea cards, the tutorial step and the last opened level id. It MUST have one canonical encoding (clarification
  5) whose SHA-256 is stable across the host and both simulator runtimes, and a decode that refuses with the typed
  `HelixProgressError` cases of clarification 5.
- **FR-R03G0107-012**: The settings of the input schema MUST be applied without changing the play state or the
  progress, and every model in this feature MUST be deterministic (no clock, random source or device state; the
  caller passes the system accessibility flags).

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw clues; `.system` follows Differentiate Without Color. |
Reduce Flashing and Reduce Motion are not game settings: they come from the app shell (`ShellPreferences`) and are
passed in by the caller (clarification 3). The R03-G01-06 input settings (drag step, highlight factor, double-tap
window) are unchanged.

### Key Entities

- **HelixProgress**: solved ids, unaided ids, seen idea cards, tutorial step, last opened id; schema 1; canonical
  encoding and typed decode refusals.
- **HelixLevelList**: the 100 entries in 5 bands, each with id, number, band, state and unaided mark; derived from the
  catalog and a progress.
- **HelixTutorial**: the `harmonic-helix-basics` contract and the texts keyed by step id.
- **HelixFeedback**: the status sentences, hint levels and hint sentences.
- **HelixClueSet**: the (shape, pattern, name) per spiral index.
- **HelixComfort**: the resolved settings (tutorial and clues from the game schema; reduce flashing and reduce motion
  from the shell) and the celebration curves.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0107-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused actions, undo, redo and restart advance nothing (checked on the host and both simulators).
- **SC-R03G0107-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets.
- **SC-R03G0107-003**: For every one of the 7 status kinds there is a level state that produces it, and its sentence
  equals the table entry (7 of 7).
- **SC-R03G0107-004**: On all 100 catalog levels from their start, following the level-3 hint repeatedly solves the
  level within its budget, and every hint sentence names a spiral, dial and step of that level (100 of 100).
- **SC-R03G0107-005**: In greyscale stills of 3 levels (one each with 1, 2 and 3 spirals), the clue coverage of each
  spiral matches its `SurfaceClue` twin within 2/255, and the three clue pairs differ.
- **SC-R03G0107-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (displayed equals measured within 1e-9 on every frame),
  and no refusal cue changes luminance.
- **SC-R03G0107-007**: The canonical progress encoding of 6 fixture progresses has the same SHA-256 on the host and
  both simulators; each of the 5 malformed fixtures is refused with its typed error.
- **SC-R03G0107-008**: GL stills of the clue frames (3 levels) and the Reduce Flashing celebration end frame are stored
  per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `SurfaceClue` GLSL (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded; the level list holds 100 small entries; a hint runs one solve
  within the solver's default budget.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G01-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables,
  localized later with the app's strings.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G01-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown ("Nothing to acknowledge."); a hint request
  on a solved play ("The braid is solved.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is a grid of 44-point cells grouped by band, each cell with number, state symbol (lock, open
    ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list scrolls
    to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; 3 spiral clues; at most 4 rings per spiral (the
  catalog's largest).

## Counterexamples (real cases the feature must catch)

1. **Hint that wastes moves.** A hint naming a dial's next unit step would cost one move per step; the level-3 hint
   names the exact step so a single `set` reaches it (SC-004).
2. **Locked behind one hard level.** With a strict chain, a player stuck on level 37 could never reach band 3; the
   band rule opens level 41 after 10 solved levels of band 2 (US2 scenario 3).
3. **Colour-only ring ownership.** In hh-061, rings of spirals 1 and 2 sit close together and share the ring colour;
   without the clue a colour-blind player cannot tell whose ring is whose (US4).

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count.
- Two spirals of one level with the same clue pair.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the clue shapes and patterns, the
flash limiter or the accessibility choice instead of using the shared ones, or if it adds a second solver or a second
action set. It only composes them for Harmonic Helix.

## Exit gates

- Host tests: tutorial transcripts, the opening rule over solve sequences, status sentences, hints on all 100 levels,
  the progress encoding and its refusals, the clue set and the comfort resolution.
- Simulator tests on iOS 27.2 and 26.5: the level-list and feedback views (labels, refusals), the clue stills and the
  Reduce Flashing still, and the progress digest.
- ci-local, the reference regression (two chunks), docs and script tests; converge until nothing is appended.

## Proposed files (not yet built)

- `HarmonicHelix/Core/HarmonicHelixProgress.swift`: progress, opening rule, level list and canonical encoding.
- `HarmonicHelix/Core/HarmonicHelixFeedback.swift`: status sentences and hints.
- `HarmonicHelix/Core/HarmonicHelixTutorial.swift`: the tutorial contract, idea cards and texts.
- `HarmonicHelix/Scene/HarmonicHelixClues.swift`: the clue set and comfort settings.
- `HarmonicHelix/CoreTests/HarmonicHelixProgressTests.swift`, `HarmonicHelixFeedbackTests.swift`,
  `HarmonicHelixTutorialTests.swift`; `HarmonicHelix/SceneTests/HarmonicHelixCluesTests.swift`.
- `HarmonicHelix/Experience/HarmonicHelixLevelListView.swift` and `HarmonicHelixGuideView.swift`: the level list,
  tutorial panel, idea card, feedback and hint button.
- `HarmonicHelix/ExperienceTests/HarmonicHelixGuideTests.swift`: simulator view tests and stills.
- Edits: `HarmonicHelixShaders.swift` and `HarmonicHelixLitDrawing.swift` (clues), the R03-G01-06 input map labels
  (shape names), `Package.swift` (dependencies) if needed.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
  This feature supplies the pieces it composes.
- The system accessibility flags (Differentiate Without Color, Reduce Motion, the app's Reduce Flashing) are passed in
  by the caller.
- Level ids are `hh-001` … `hh-100` in catalog order, as in R03-G01-03.
- "Unaided" means the third hint level was never shown during the play that solved the level.
