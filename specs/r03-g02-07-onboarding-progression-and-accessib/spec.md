# Feature Specification: R03-G02-07 — Ripple Clockwork: Onboarding, progression and accessibility

**Feature Branch**: `r03-g02-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-07 (migration ledger, game feature of experience R03-G02) · FR-R03G0207-###,
SC-R03G0207-###, T-R03G0207-###

**Input**: the archived R03-G02-07 `/speckit-specify` prompt (round3.md line 2693) with the canonical overrides of the
invocation. Product intent: "Synchronize circular waves so particles hit target nodes at exact times." Feature
contract: "Build multi-step tutorial, level selection, reliable feedback, reduce flashing, color-independent clues."
Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases; solver basis: bounded
integer-frequency enumeration and adaptive swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing targets of `Packages/ExperiencesRound03`
  (experience R03-G02) and to the shared VisualCore packages. It adds no app target, bundle identifier, scheme or store
  listing. The app does not link the experience before its integration gate X-R03-G02, and the presenter that
  composes the pieces is not part of this feature. The experience is premium; entitlement comes from the shared
  purchase controller, and nothing here touches it.
- **Maximal reuse (owner ruling 2026-12-03).** The game-independent parts of R03-G01-07 move into VisualCore, and
  both Harmonic Helix and Ripple Clockwork use them:
  - the level progress (solved ids, unaided ids, seen idea cards, tutorial step, last opened id), its opening rule
    (chain plus band rule), its canonical encoding and its typed decode refusals, parameterised by the game's level
    ids, band size, card ids, tutorial length and reason code;
  - the level list (locked, open, solved, unaided mark, bands, accessibility label);
  - the three-level hint ladder (level shown, reset after any accepted action, "unaided" bookkeeping);
  - the guide settings (`tutorial`, `clues`), the system flags, the comfort resolution, the camera transition, the
    refusal-cue presentation and the celebration curves.

  Helix adopts the lifted pieces with its progress digests, sentences, transcripts and stills unchanged. The module
  each piece lives in is decided in the plan (pure logic in `Packages/VisualCore`).
- **Shared adapters, reused unchanged** (a shared piece is changed only after a failing test and an ADR):
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress` (VisualCoreSimulation);
  - `ClueShape`, `CluePattern` and `SurfaceClue` with its GLSL twin `vc_clueSurface` (VisualCoreParameters, R03-F08);
  - `FlashLimiterModel` (VisualCoreEffectsGraph) and the look's `glowGraph(tier:reduceFlashing:)` (R03-G02-05);
  - `AccessibilityChoice` (VisualCoreExperience), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`
    (R03-G02-06).
- **Persistence is R03-G02-08's.** This feature defines the progress value, its rules and its canonical encoding.
  Saving it to the device, version profiles and migration belong to R03-G02-08.
- **Device-only items:** VoiceOver, Dynamic Type at the largest sizes and the feel of the tutorial on D1–D3 (after
  ImplementationLock-100). **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G02-05 (pass 2026-12-03): the lit drawing, the colour roles (path cyan, gear gold, node green, capsule dark
    red, particle white), the glow per tier (halved with the flash-limit pass under Reduce Flashing), the ripple sheet
    and the frame-time governor, with lit stills per runtime.
  - R03-G02-06 (pass 2026-12-03): the pure interaction controller (gear picking, stepped drags and ring twists, orbit
    camera), the keyboard map and VoiceOver commands, typed refusal announcements, the UIKit input view and the
    selection highlight (gain plus a hue move towards the role); the shared stepped-control kit and input bridge.
- **Content reused unchanged (R03-G02-03):** the 100-level curriculum `rc-001` … `rc-100` in 5 bands of 20. Each band
  opens with 2 authored levels that carry a teaching idea and a note of at most 80 characters (ideas: `oneDial`,
  `nodeOrder`, `twoDials`, `volume`, `ratio`, `threeDials`, `twoRatios`, `practice`); every entry carries its
  certified minimal witness, its contrast and its budget.
- **Rules reused unchanged (R03-G02-01, R03-G02-02):** `RippleClockworkPlay.apply(_:)` with the actions `turn`, `set`,
  `shift`, `undo`, `redo`, `restart` and `commit` (turn, set and shift cost one move each); statuses `playing`,
  `solved`, `blocked(missedNode(order:tick:) | touchedVolume(contact))` and `failed(noMovesLeft | impossible)`;
  `RippleClockworkSolver.solve(_:start:budget:)` with the results `solved(witness)`, `trivial(witness)`,
  `unsolvable(work:)` and `undecided(work:)`.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation (resolve every open choice with deterministic behaviour
and existing project patterns, record the rejected alternatives). Public APIs checked in code on 2026-12-03:
`ClueShape` (8 shapes), `CluePattern` (solid, stripes, dots, crosshatch), `SurfaceClue` and `vc_clueSurface`;
`ClockLookTable.glowGraph(tier:reduceFlashing:)`; the R03-G01-07 Helix pieces `HelixProgress`, `HelixLevelList`,
`HelixGuideSettings`, `HelixSystemFlags`, `HelixComfort` and `HelixCelebration`; `RippleClockworkSolver.solve`.

- Q: Which information does Ripple Clockwork carry by colour alone, and how is it given without colour? → A: two
  things. (1) A target node (green) and a forbidden capsule (dark red) differ only by hue, the classic red–green
  confusion. (2) The order in which the wave point must visit the nodes is shown by nothing at all today. With clues
  on, each node carries a solid clue whose shape gains corners with its order (node 1 circle, 2 triangle, 3 square,
  4 hexagon), and every capsule carries the plus shape crosshatched, so "goal" and "forbidden" differ by pattern as
  well as luminance. A gear driven by dial d carries dial d's node-free shape striped (dial 1 diamond, 2 star, 3
  ring), so a dial's label can be matched to its gear. Clues are drawn by `vc_clueSurface` in the existing lit and
  unlit fragments as a darkening c · (1 − 0.45 · coverage), with the CPU twin `SurfaceClue`. Rejected: decal
  geometry (changes the pinned R03-G02-04 scene digest); numbers drawn as text in the scene (a second text path in
  GL); a hue change (still colour-dependent).
- Q: Which settings are the game's own? → A: the shared guide settings: `tutorial` (Bool) and `clues`
  (`AccessibilityChoice`, default `.system`: on when Differentiate Without Color is on or the shell's colour vision is
  not standard). Reduce Flashing and Reduce Motion are the app shell's settings, passed in by the caller. The
  R03-G02-06 selection highlight keeps its hue move, and its gain alone already marks the selection in greyscale
  (R03-G02-06 SC-007). Rejected: per-game copies of Reduce Flashing and Reduce Motion.
- Q: What does Reduce Flashing change? → A: the shared celebration curves of R03-G01-07: normal, one glow pulse 1.0 →
  1.6 in 0.15 s and back to 1.0 by 0.6 s; reduced, a ramp 1.0 → 1.25 over 1.0 s, held. `flashBudget` becomes a 1 s
  outlined move counter. The look's glow uses `glowGraph(tier:reduceFlashing: true)`. The reduced curve sampled at
  60 Hz through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9).
- Q: What does Reduce Motion change? → A: the refusal shake (`shakeDial`) and the lock wobble (`lockGear`) are not
  drawn; camera glides become cuts. The tick of the cycle preview is gameplay (it shows where the point is), so it
  still advances, drawn in steps of 16 ticks instead of every tick.
- Q: How is progress encoded? → A: by the shared progress value, byte for byte the R03-G01-07 encoding: canonical
  JSON with sorted keys and no spaces, `{"cards":[…],"last":"rc-…"|null,"schema":1,"solved":[…],
  "tutorialStep":n,"unaided":[…]}`, id lists sorted and unique, at most 16,384 bytes. The decode refuses, with the
  reason code `r3-g02.progress`: `damaged`, `schema(n)`, `unknownLevel(id)`, `duplicate(id)`,
  `unaidedNotSolved(id)`, `cardNotAuthored(id)`, `tutorialStep(n)` (outside 0 … 4) and `tooLarge`. Rejected: a
  Ripple-specific copy of the Helix code (owner ruling 2026-12-03).
- Q: What does a hint name for a ratio selector, which has no `set` action? → A: level 1 names the control (a dial or
  a selector) of the witness's first move; level 2 adds the direction ("forward", "back"; for a selector "faster",
  "slower"); level 3 gives the exact target: "Set dial d to step s." or "Shift selector k to ratio r (n shifts)."
  The cost of the fastest answer from the current state is one move per changed dial plus one per selector shift;
  when it exceeds the moves left the hint is the not-enough-moves sentence.

- Q: How does one shared progress serve two games with different reason codes, and do Helix's names survive? → A:
  the shared decode throws one shared error enum with Helix's eight cases unchanged (`damaged`, `schema`,
  `unknownLevel`, `duplicate`, `unaidedNotSolved`, `cardNotAuthored`, `tutorialStep`, `tooLarge`). The game's reason
  code is a field of the game's progress rules (`r3-g01.progress` for Helix, `r3-g02.progress` for Ripple), read by
  the caller that records a refusal. `HelixProgress`, `HelixProgressError`, `HelixOpenRefusal`, `HelixLevelList` and
  the comfort names stay as typealiases or thin wrappers, so Helix's views and tests compile unchanged. Rejected: a
  reason code inside each error case (every pattern match in Helix's tests would change); a generic error type
  parameter (no second error shape exists).
- Q: How large is a clue cell on each part? → A: fixed per part from scene geometry, never from the camera: a node
  0.5 × its radius, a capsule 0.5 × its radius, a gear ring 2 × its tube radius (`ringTubeRadius`, R03-G02-06), so
  every clued part shows at least two cells across its visible width. Antialias width 0.08 as in Helix. Rejected: a
  screen-space cell (changes with zoom, so the CPU twin needs the camera); one global cell (node radii range 607 … 6,140
  units across the catalog, so small nodes would show less than one cell).
- Q: What do "forward", "back", "faster" and "slower" mean in a hint? → A: a witness move of +1 on a dial is "forward"
  (the step number rises, wrapping), −1 "back"; on a selector +1 is "faster" (allowed ratios are strictly increasing,
  R03-G02-01), −1 "slower". The level-3 dial target is the witness step; the level-3 selector target is the allowed
  ratio at the witness index and the number of shifts |Δ index|.
- Q: When does a play stop being "unaided"? → A: a play runs from opening a level until it is left; the first time
  hint level 3 is shown the play is aided, and undo, redo and restart do not clear that. Opening the level again
  starts a new, unaided play. A solve records the level as unaided only when its play is unaided; an earlier unaided
  mark is never removed. Rejected: resetting on restart (a player could read the answer, restart and claim unaided).
- Q: Which caps hold on the D3 tier, the unlit fallback and persistence versions? → A: clues add four uniforms per
  program and no texture, buffer or mesh, so the R03-G02-05 vertex and memory budgets per tier are unchanged; the
  unlit fallback uses per-class lightness (edge cases). Progress schema 1 is the only version; a newer schema is
  refused as `schema(n)` and versioned migration is R03-G02-08's. The level catalog is read unchanged from the
  R03-G02-03 resource. Rejected: a clue texture atlas (a second asset path and texture memory on D3).

## Product meaning

A new player meets gold gear rings, a glowing wave point running a closed path and a few green nodes, and must learn
without a manual that each dial turns a gear, that the point is the sum of the gears and that it must sit in every
node, in order, at its tick. This feature teaches that by playing, lets the player choose where to play next among 100
levels, explains every outcome in plain words, and makes the game fully playable for players who cannot tell green
from red, who are sensitive to flashing or motion, or who use VoiceOver.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver; they never
decide an outcome.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Ripple Clockwork. Level 1 shows one short instruction at a time. Each instruction completes
when the player does what it asks, and the next one appears. When a band's authored level introduces a new idea (two
dials, a capsule, a ratio selector, three dials, two selectors, a practice level), a one-line card names the idea the
first time that level opens.

**Why this priority**: without it a new player cannot discover the turn-the-gear and check loop.

**Independent Test**: feed a scripted action list for levels 1 and 2 to the tutorial model and check the step shown
after each action and that the tutorial ends after level 2 is solved and the last step acknowledged.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** level 1 opens, **Then** the instruction "Drag around a gear to turn its dial;
   the wave point follows." is shown and no other instruction is.
2. **Given** that instruction, **When** the player makes any accepted turn or set, **Then** the instruction becomes
   "Bring the wave point into the node, then press Check."
3. **Given** level 1 solved, **When** level 2 opens, **Then** the instruction is "Visit the nodes in order: circle
   first, then triangle." and it completes when level 2 is solved; then "Undo, Redo and Restart are free; only turns
   and shifts use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** a finished tutorial, **When** level 21 opens for the first time, **Then** its idea card shows its note
   ("Two dials each turn a gear; the wave point is their sum.") once; on a later visit no card appears.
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

After every check the player reads (and hears) exactly why the clockwork passed or failed, and can ask for a hint that
is always correct.

**Why this priority**: "reliable feedback" is the contract; a wrong or vague message breaks trust in a logic puzzle.

**Independent Test**: for each block and failure kind, a level state that produces it is checked against its exact
sentence; hints from fixed states are checked against the solver's witness.

**Acceptance Scenarios**:

1. **Given** a check that ends `blocked(missedNode(order: 1, tick: 290))`, **Then** the text is "The wave point misses
   node 2 at tick 290." (nodes, dials, selectors and capsules are numbered from 1 for the player).
2. **Given** `blocked(touchedVolume(contact))` with volume 0 at tick 37, **Then** "The wave point touches capsule 1
   at tick 37."
3. **Given** `solved`, **Then** "The wave point holds in every node, in order: solved."
4. **Given** `failed(noMovesLeft)`, **Then** "Out of moves — undo or restart to keep playing" (the R03-G02-06 text);
   **given** `failed(impossible)`, **then** "This clockwork has no answer."
5. **Given** a playing state and the hint button pressed once, twice and three times, **Then** the hint names in turn
   the control to work on ("Work on dial 2."), then the control and direction ("Turn dial 2 forward." or "Shift
   selector 1 faster."), then the exact target ("Set dial 2 to step 5." or "Shift selector 1 to ratio 3 (2
   shifts)."); each is taken from a minimal witness solved from the current settings.
6. **Given** the current settings already solve the level, **Then** the hint is "The clockwork is ready: press
   Check."
7. **Given** the fastest answer needs more moves than are left, **Then** the hint is "Not enough moves left to reach an
   answer: undo or restart."

---

### User Story 4 - Play without colour (Priority: P1)

A player who cannot tell green from red can still tell a target node from a forbidden capsule, knows which node comes
first, and can match each dial to its gear.

**Why this priority**: nodes and capsules are the whole puzzle; red–green alone would lock out the most common colour
vision deficiency.

**Independent Test**: render the lit stills of three levels in greyscale and check that every node, capsule and
dial-driven gear carries its clue, and that the accessibility labels name the shapes and the node order.

**Acceptance Scenarios**:

1. **Given** a level with 2 or more nodes, **Then** each node carries a solid clue whose shape gains corners with its
   order (circle, triangle, square, hexagon), and the shapes of one level all differ.
2. **Given** a level with capsules, **Then** every capsule carries the crosshatched plus clue, a pattern no node uses.
3. **Given** a level with 2 or 3 dials, **Then** the gear driven by dial d carries a striped clue (dial 1 diamond,
   2 star, 3 ring), and VoiceOver reads the gear as "Gear 2, phase dial 1, diamonds" (value unchanged) and a node
   as "Node 2 of 3, triangle, tick 288".
4. **Given** the clue setting resolved off (following the system with Differentiate Without Color off and standard
   colour vision), **Then** no clue is drawn and the frame equals the R03-G02-05 lit frame.

---

### User Story 5 - Calm visuals (Priority: P2)

A player sensitive to flashing or motion can play every level with no flashing and no decorative motion.

**Why this priority**: required for safe premium play; the visual signature must not exclude anyone.

**Independent Test**: run the solve celebration, the refusal cues and the cycle preview with Reduce Flashing and Reduce
Motion on, and check the luminance trace and the cue list.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing on, **When** a level is solved, **Then** the celebration ramps the glow from 1.0 to 1.25
   over 1.0 s and holds it, a curve the shared flash limiter never has to clip, and the glow is halved (R03-G02-05).
2. **Given** Reduce Flashing on, **When** a move is refused with `flashBudget`, **Then** the move counter changes to a
   bold outlined style for 1 s instead of pulsing.
3. **Given** Reduce Motion on, **When** a move is refused with `shakeDial` or `lockGear`, **Then** the gear does not
   shake or wobble; the refusal is still shown and announced.
4. **Given** Reduce Motion on, **When** the view resets or a level opens, **Then** the camera cuts instead of gliding,
   and the cycle preview advances in steps of 16 ticks.

---

### Edge Cases

- **Tutorial during a refused action**: a refused turn, set or shift is not a move and completes no `.move` step.
- **Undo, redo, restart and commit in the tutorial**: they are not moves; they never complete or reverse a step.
- **Leaving level 1 mid-tutorial**: the step is kept; the tutorial resumes the next time level 1 or 2 opens. Other
  levels show no tutorial instruction.
- **Hint on a solved or failed play**: solved gives "The clockwork is solved."; failed gives the failure sentence.
- **Hint past the solver budget** (`undecided`): "No answer was found in time: try undo or restart."
- **Unsolvable** (`unsolvable`, only a level certified impossible, none in the campaign): "This clockwork has no
  answer."
- **A shift in the tutorial**: a shift is a move and completes the `.move` step like a turn or set (levels 1 and 2
  have no selector, so it cannot occur there; the rule is still defined).
- **Progress decoded with an unknown level id, a duplicate, an unaided level that is not solved, a card that is not
  an idea card or a tutorial step past the end**: the decode is refused with a typed error; the caller (R03-G02-08)
  falls back to a fresh progress.
- **Clue on the unlit fallback**: the unlit fallback has no surface-clue path; with clues on it draws nodes light,
  dial-driven gears middle and capsules dark (distinct lightness per class), and the labels still name the shapes.
- **A level with one node**: its node is the circle; the order clause is left out of the instruction and label
  ("Node 1 of 1, circle").
- **All 100 levels solved**: every level is open and solved; the level list header reads "Every clockwork in time".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0207-001**: The tutorial MUST be a `TutorialContract` with id `ripple-clockwork-basics` and exactly 4 steps
  in order: `turn` (`.move`), `check` (`.solveLevel("rc-001")`), `order` (`.solveLevel("rc-002")`) and `free`
  (`.acknowledge`), with the texts of US1. Its progress MUST be advanced only by accepted turns, sets and shifts
  (`moved`), solves (`solved(id)`) and the acknowledge control. The instruction MUST show only on levels 1 and 2 and
  only while the tutorial setting is on.
- **FR-R03G0207-002**: The first opening of each authored level whose idea is not `oneDial` or `nodeOrder` (levels
  21, 22, 41, 42, 61, 62, 81, 82) MUST show its catalog note once as an idea card; the progress MUST record which
  cards were seen.
- **FR-R03G0207-003**: Level opening MUST follow the shared rule: level 1 is open; level k + 1 is open when level k is
  solved; the first level of band b + 1 is open when at least 10 levels of band b are solved. Nothing else opens a
  level. The rule MUST be one shared VisualCore implementation used by Ripple Clockwork and Harmonic Helix.
- **FR-R03G0207-004**: The level list MUST present 5 bands of 20 levels with each level's number, state (locked, open,
  solved) and, for solved levels, an "unaided" mark when it was solved without the third hint level. Opening a locked
  level MUST be refused with the typed reason `locked(previous:)` or `lockedBand(previous:band:)` and the texts of
  US2.
- **FR-R03G0207-005**: Every status after a check MUST have exactly one sentence, from a fixed table keyed by status
  kind with numbers filled in (US3 scenarios 1 … 4). The sentence MUST be shown and announced, and never depend on
  colour.
- **FR-R03G0207-006**: Hints MUST come in three levels (control; control and direction; exact target) computed by
  `RippleClockworkSolver.solve(level, start: currentSettings)`. The first move of the witness gives the control and
  direction; the witness target gives the step or ratio. Hints MUST NOT change the play state, the move count or the
  fingerprint; the shared hint ladder resets to level 1 after any accepted action, undo, redo or restart.
- **FR-R03G0207-007**: The special hints of US3 scenarios 6 and 7 and the edge cases (`undecided`, `unsolvable`,
  solved, failed) MUST each have one fixed sentence.
- **FR-R03G0207-008**: Nodes, capsules and dial-driven gears MUST carry the fixed clues of clarification 1, drawn with
  `SurfaceClue` as a darkening of 0.45 × coverage, when the `clues` setting resolves to on; the clue pairs of one level
  MUST all differ.
- **FR-R03G0207-009**: Accessibility labels and values of gears, nodes and capsules MUST include the clue's shape name
  and, for nodes, the order and tick, as in US4 scenario 3; the R03-G02-06 gear labels keep their control names
  ("phase dial", "ratio selector") and gain the dial number and the shape name.
- **FR-R03G0207-010**: When the shell's Reduce Flashing resolves to on, the solve celebration MUST use the shared
  reduced curve and `flashBudget` the outlined counter; the reduced curve MUST need no clipping by
  `FlashLimiterModel(limitPerSecond: 0.3)`, and the glow MUST use `glowGraph(tier:reduceFlashing: true)`. When the
  shell's Reduce Motion resolves to on, the shake, wobble and camera glides MUST be replaced as in US5.
- **FR-R03G0207-011**: The progress MUST be the shared VisualCore progress value with Ripple's ids, cards and reason
  code: schema 1, one canonical encoding whose SHA-256 is stable across the host and both simulator runtimes, and a
  decode that refuses with the typed cases of clarification 5. Harmonic Helix MUST use the same value, and its
  pinned progress digests MUST stay unchanged.
- **FR-R03G0207-012**: The settings of the input schema MUST be applied without changing the play state or the
  progress, and every model in this feature MUST be deterministic (no clock, random source or device state; the
  caller passes the system accessibility flags).

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw clues; `.system` follows Differentiate Without Color. |

Reduce Flashing and Reduce Motion are not game settings: they come from the app shell and are passed in by the caller.
The R03-G02-06 input settings (step travel, touch radius, highlight gain) are unchanged.

### Key Entities

- **Shared level progress** (VisualCore): solved ids, unaided ids, seen idea cards, tutorial step, last opened id;
  schema 1; the opening rule; canonical encoding and typed decode refusals; configured per game.
- **Shared level list** (VisualCore): the entries in bands, each with id, number, band, state and unaided mark.
- **Shared hint ladder** (VisualCore): the level shown (0 … 3), its reset rule and the per-play "aided" flag set the
  first time level 3 is shown (clarification 10).
- **Shared comfort** (VisualCore): guide settings, system flags, the resolved comfort, the camera transition, the
  refusal-cue presentation and the celebration curves.
- **ClockTutorial**: the `ripple-clockwork-basics` contract, the idea cards and the texts keyed by step id.
- **ClockFeedback**: the status sentences, hint levels and hint sentences.
- **ClockClueSet**: the (shape, pattern, name) per node order, per dial and for capsules.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0207-001**: A scripted tutorial run of levels 1 and 2 shows the 4 instructions in order, each exactly once,
  and ends finished; refused actions, undo, redo, restart and commit advance nothing (host and both simulators).
- **SC-R03G0207-002**: For all 100 levels, the open set after every prefix of a solve sequence matches the rule; a
  fixture of 6 solve sequences gives pinned open sets, and the Helix fixtures give their R03-G01-07 open sets.
- **SC-R03G0207-003**: For every one of the 5 status kinds after a check (missed node, touched capsule, out of moves,
  impossible, solved) there is a level state that produces it, and its sentence equals the table entry (5 of 5).
- **SC-R03G0207-004**: On all 100 catalog levels from their start, following the level-3 hint repeatedly solves the
  level within its budget, and every hint sentence names a control and a target of that level (100 of 100).
- **SC-R03G0207-005**: In greyscale stills of 3 levels (rc-002 with 2 nodes, rc-022 with a capsule, rc-081 with 3
  dials, 3 nodes and 2 capsules), the clue coverage of each part matches its `SurfaceClue` twin within 2/255, and the
  clue pairs of each level differ.
- **SC-R03G0207-006**: With Reduce Flashing on, the reduced celebration curve sampled at 60 Hz through
  `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (within 1e-9 on every frame), and no refusal cue changes
  luminance.
- **SC-R03G0207-007**: The canonical encoding of 6 Ripple fixture progresses has the same SHA-256 on the host and both
  simulators; each of the 5 malformed fixtures is refused with its typed error; the Helix progress digests pinned in
  R03-G01-07 are unchanged.
- **SC-R03G0207-008**: GL stills of the clue frames (3 levels) and the Reduce Flashing celebration end frame are stored
  per runtime with their SHA-256 and differ between the runtimes by at most 2/255 per channel.

## Non-functional guardrails

- **Determinism.** No model reads a clock, random source or device state. The same inputs give the same outputs on the
  host and both simulator runtimes (SC-001, SC-002, SC-007).
- **Portability.** The clues use the existing `SurfaceClue` GLSL (GLSL ES 3.00, no extension) and match the CPU twin
  within 2/255 on both runtimes.
- **Memory.** The progress stays under 4 KB encoded for 100 levels (cap 16,384 bytes); the level list holds 100 small
  entries; a hint runs one solve within the solver's default budget.
- **Performance.** A hint costs one bounded solve; the level list is O(100). Device timing is measured only after
  ImplementationLock-100; no simulator timing is claimed.
- **Reuse.** No Ripple file re-implements a lifted shared piece; Helix keeps only typealiases or thin wrappers over
  them.
- **Originality and licensing.** Texts, clue assignments and code are written for this game; no third-party assets,
  fonts or images.
- **Paid content, privacy, no ads.** Entitlement is untouched. Progress stays on the device (R03-G02-08 stores it).
  No analytics, ad SDKs, tracking identifiers, accounts or network. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** Progress changes only through solves, unaided marks, seen cards, tutorial events and level openings; a
  progress is replayed from that event list. Plays are still replayed from their R03-G02-01 action lists.
- **Invalid actions.** Each is refused with a typed reason and a fixed sentence, and nothing changes: opening a locked
  level (US2 scenario 4); acknowledging when no acknowledge step is shown ("Nothing to acknowledge."); a hint request
  on a solved play ("The clockwork is solved.").
- **UI.**
  - The tutorial instruction and idea card appear in a wrapping text panel above the HUD, scaled with Dynamic Type.
  - The level list is a grid of 44-point cells grouped by band, each cell with number, state symbol (lock, open
    ring, filled ring) and an accessibility label ("Level 23, band 2, solved, unaided"). On display the list scrolls
    to the last opened level (or level 1).
  - The feedback sentence replaces the previous one and is announced; the hint button reads "Hint" and its value the
    level shown.
- **Limits.** 100 levels; 4 tutorial steps; 8 idea cards; 3 hint levels; at most 4 nodes, 4 capsules, 3 dials and 2
  selectors per level (the catalog's largest).

## Counterexamples (real cases the feature must catch)

1. **Red–green ambiguity.** In rc-022 the capsule sits on the path near the only node; without clues a player with
   deuteranopia sees two similar blobs and cannot tell the goal from the hazard (US4 scenario 2).
2. **Locked behind one hard level.** With a strict chain, a player stuck on rc-042 (13 moves) could never reach band 4;
   the band rule opens rc-061 after 10 solved levels of band 3 (US2 scenario 3).
3. **Hint that names an impossible action.** A selector has no `set`; a level-3 hint "set selector 1 to ratio 3"
   would name an action the rules refuse. The hint gives the shift count instead (clarification 6, SC-004 on rc-081
   and rc-082, the two-selector levels).

## Impossible states

- A level open that the rule does not open.
- An unaided mark on an unsolved level.
- A tutorial step beyond 4, or an instruction shown on a level other than 1 or 2.
- A hint that changes the fingerprint or the move count.
- Two parts of one level with the same clue pair, or a node clue with the capsule pattern.
- A second copy of the progress, level list, hint ladder or comfort logic in a game module.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the clue shapes and patterns, the
flash limiter or the accessibility choice instead of using the shared ones, if it copies the Helix progress, list,
hint or comfort code instead of lifting it into VisualCore, or if it adds a second solver or a second action set.

## Exit gates

- Host tests: the shared progress, list, hint ladder and comfort (VisualCore), tutorial transcripts, the opening rule
  over solve sequences, status sentences, hints on all 100 levels, the progress encoding and its refusals, the clue
  set; the Helix core tests unchanged.
- Simulator tests on iOS 27.2 and 26.5: the level-list and guide views (labels, refusals), the clue stills and the
  Reduce Flashing still, the progress digest; the Helix regression (`harmonic_helix_regression.py`).
- ci-local, the reference regression (two chunks), docs, API baselines and script tests; converge until nothing is
  appended.

## Proposed files (not yet built)

- VisualCore (shared, module per the plan): the level progress and opening rule, the level list, the hint ladder and
  the comfort pieces, each with `///` docs and host tests, and the API baseline update.
- `RippleClockwork/Core/RippleClockworkProgress.swift` (Ripple's configuration of the shared progress and list),
  `RippleClockworkFeedback.swift`, `RippleClockworkTutorial.swift`.
- `RippleClockwork/Scene/RippleClockworkClues.swift`: the clue set.
- `RippleClockwork/CoreTests/RippleClockworkProgressTests.swift`, `RippleClockworkFeedbackTests.swift`,
  `RippleClockworkTutorialTests.swift`; `RippleClockwork/SceneTests/RippleClockworkCluesTests.swift`.
- `RippleClockwork/Experience/RippleClockworkLevelListView.swift` and `RippleClockworkGuideView.swift`.
- `RippleClockwork/ExperienceTests/RippleClockworkGuideTests.swift`: simulator view tests and stills.
- Edits: `RippleClockworkShaders.swift` and `RippleClockworkLitDrawing.swift` (clues), the R03-G02-06 input map labels,
  the Harmonic Helix progress, list, feedback and clue files (adoption), `Package.swift` if needed, README files.

## Assumptions

- The presenter (frame loop, HUD composition, storage calls and app registration) arrives at the integration gate.
- The system accessibility flags are passed in by the caller.
- Level ids are `rc-001` … `rc-100` in catalog order, as in R03-G02-03.
- "Unaided" means the third hint level was never shown during the play that solved the level (clarification 10).
- The Helix adoption keeps every public Helix name (as a typealias or wrapper) so the Helix views and tests compile
  unchanged.
