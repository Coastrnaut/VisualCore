# Feature Specification: R03-G16-07 — Color Vaults: Onboarding, progression and accessibility

**Feature Branch**: `r03-g16-07-onboarding-progression-and-accessib` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G16-07 (migration ledger, game feature of experience R03-G16) · FR-R03G1607-###,
SC-R03G1607-###, T-R03G1607-###

**Input**: the archived R03-G16-07 `/speckit-specify` prompt (`python3 scripts/planning_index.py prompt --feature
R03-G16-07 --stage specify --override`) with the canonical overrides of the invocation.
- Product intent: "Route light through nested chambers with subtractive filter gates."
- Feature contract: "Build multi-step tutorial, level selection, reliable feedback, reduce flashing,
  color-independent clues."
- Math basis: discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph code. In this game
  chamber k shows its parent's hue plus the shift of gate k; it is lit when its parent is lit and its hue lies off its
  gate's filter arc.
- Solver basis: constraint propagation and backtracking with a uniqueness proof (R03-G16-02).

**Source provenance**: the archived prompt; the R03-G16 design in `docs/archive/planning/rounds/round3.md` §16; the
R03-G16 entry of `docs/catalog/experience-catalog.json`; the committed Color Vaults targets of
`Packages/ExperiencesRound03/ColorVaults` (R03-G16-01 … 06); Polar Waveglass's onboarding (R03-G09-07) as the pattern
for form and reuse; Gradient Locksmith's (R03-G06-07) for hue clues on two parts that must match; the shared code of
VisualCore and VisualCoreRendering, read on 2026-12-26. Everything this document says will be added is a proposal.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing Color Vaults targets of
  `Packages/ExperiencesRound03` (experience R03-G16). It adds no app target, bundle identifier, scheme or store
  listing, and no presenter or registration: those arrive at R03-G16-10 and X-R03-G16. The experience is premium;
  entitlement comes from the shared purchase controller of the app, and nothing here reads or changes it.
- **Maximal reuse (owner ruling 2026-12-03).** These shared pieces are reused unchanged:
  - `LevelProgressRules`, `LevelProgress`, `LevelList`, `LevelListEntry`, `LevelState`, `LevelOpenRefusal`,
    `LevelProgressError` and `HintLadder` (VisualCoreSimulation);
  - `GuideHintRoute`, `GuidePlayEnd`, `GuideSolveOutcome` and `GuideSentences`, with `counted(_:_:plural:)`
    (VisualCoreSimulation);
  - `TutorialContract`, `TutorialContractStep`, `TutorialEvent` and `TutorialContractProgress`
    (VisualCoreSimulation), and `PuzzleTutorialText` (VisualCoreExperience);
  - `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideCameraTransition`, `GuideRefusalCue`,
    `GuideCuePresentation`, `GuideCelebration` and `GuideCelebrationClock` (VisualCoreExperience);
  - `HueGlyphClue`, `SurfaceClue`, `SurfaceClueMark`, `ClueShape` and `CluePattern` (VisualCoreParameters) with their
    GLSL twins `vc/hueclue.glsl` and `vc/clue3d.glsl` (VisualCoreRendering);
  - `HueStep.name` and `HueStep.glyph` (VisualCoreMath); `ObjectControl` with its `hint`, `SphereFraming` and
    `SphereFramer` (VisualCoreScenes);
  - `LevelListView` and `GuidePanelView` (VisualCoreUI), `HUDScale`, `SceneTextSize` and `SceneAnnouncements`;
  - `FlashLimiterModel` and `GlowSetting` (VisualCoreEffectsGraph).

  No new shared lift is proposed. A body goes to VisualCore only when the plan's copy check finds a second caller.
- **What the game must add.** Its progress rules, its tutorial contract and texts, its status and hint sentences, its
  room hints, its clue table with the clue variants of its own shaders and CPU twin, its cue mapping and a celebration
  factor in its lit drawing. None of these exists in Color Vaults today.
- **Persistence is R03-G16-08's.** This feature defines the progress configuration and its canonical encoding. Saving,
  save versions and migration belong to R03-G16-08.
- **Evidence.** Host tests and one pass on the iOS 27.2 simulator. The same classes run on iOS 26.5 at X-R03-G16. No
  device is used before ImplementationLock-100. System accessibility audits wait for device testing. Tests are short:
  no soak or endurance run.
- **Device-only items:** VoiceOver, Switch Control, the largest Dynamic Type sizes and the feel of the tutorial on
  D1 → D2 → D3. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G16-05 (pass 2026-12-26): the lit look, the part codes, the CPU twin `VaultShading`, the state uniforms, five
    palettes, the glow with Reduce Flashing, `setBeat` and `setReduceMotion`.
  - R03-G16-06 (built; its ledger gate is still open on the day of this draft and must be recorded first): sweep, tap,
    keys, the VoiceOver elements, the readings, the refusal texts, the highlight, the settable camera. Its document
    corrections I19 … I30 are taken as the state of the game. The interaction digest and the input stills are pinned.
- **Rules and content reused unchanged:** `ColorVaultsPlay` with the actions `turn(gate:direction:tick:)`, `undo`,
  `redo`, `restart` and `commit`; the outcomes `open`, `failedCommit`, `solved` and `impossible`; the judgement
  `unmatched(astray:leaks:clashes:)`; the refusal cues `shakeGate`, `lockGate`, `flashBudget` and `none`;
  `ColorVaultsSolver.solve`; the 100 levels `cv-001` … `cv-100` in 5 bands of 20.

## Clarifications

### Session 2026-12-26 (clarify)

Decided by the lead under the owner's standing delegation, each as the draft recommended; the text follows them.

- Q1: What happens with the clash rule, which never decides a campaign level? → A: the levels and the cv-061 card stay,
  a clash is named in the status clause, the clashing-only sentence is proved on a test level, and the finding is
  recorded here. Rejected: reworking band 4 and 5 levels (it reopens R03-G16-03 and every pin after it); replacing the
  card (the rule is true and visible).
- Q2: Which parts carry marks? → A: the lit floors and all beacons, so equal marks mean "matches", as in Gradient
  Locksmith. Rejected: floors only (patterns against balls are two codes); also the gates' tiles (too small).
- Q3: How large is a mark, within 44 uniform vectors? → A: a cell is half the room's radius, measured from the room's
  centre and taken from the room data the program already reads; the other values are constants in the source, so the
  vault program gains no uniform. The plan settles how the beacon program learns its room's radius and probes the
  legibility of depth-2 and depth-3 rooms. Plan rulings of 2026-12-26: the cells are shifted by half a cell, so the
  room's centre is the middle of a mark (R2); floors sample −z, so a floor's glyph points like its beacon's (R3); a
  depth-3 mark is 3.7 pixels on its short axis at an upright phone's first view (model) and is read after zooming in
  from above, or in words (R1). Rejected: one fixed cell for all rooms; a budget of 48 vectors.
- Q4: What does cv-002 teach? → A: what is visible: a gate turns both ways and never stops (4 turns up against 8 down);
  its note about a shift number is not shown. Rejected: a ninth card with the note; another level for the wrap.
- Q5: How do refusals look? → A: the shared presentation, a 0.25 s wobble and the shared pulse, without the wobble under
  Reduce Motion, as in Polar Waveglass; R03-G16-06's text (a lock mark and a 0.5 s pulse) is corrected by a note.
  Rejected: a lock mark built in this game (the cube pointer already shows the pin, and the text is announced).

## Product meaning

A new player meets a faceted vault: rooms inside rooms, each entered through a ring of twelve hue tiles with a pointer,
and beacons floating over some rooms. Without a manual the player must learn that turning a gate changes the hue of its
room, that every room nested behind it changes too, that a tall tile swallows its hue and leaves the room dark, that a
star beacon wants darkness, that a cube pointer never turns, and that neighbouring lit rooms may not match.

This feature teaches that by playing, lets the player choose where to play next among 100 levels, explains every
outcome in plain words, and makes the game fully playable without relying on colour, flashing, motion or sight.

The game is about colour, so colour must never be the only cue. What already works without colour, found in the source:
- a beacon is shaped as its hue's glyph with one to three marks, and a dark target is a star;
- the pointer's place on its ring gives the room's hue, and filter tiles are three times as tall as open tiles;
- a lit inner room has a light tube, and a clash has a bar;
- every spoken reading names hue number, shape and marks.

What does not yet work without colour or brightness:
- a room's floor shows its hue by colour alone, so a small room must be read from a pointer a few points wide;
- a beacon that is satisfied differs from one that is not by brightness alone;
- a star whose room leaks light differs from a satisfied star by a red tint alone.

Nothing here changes the rules or the levels. Teaching, hints and progress read the rules and the solver.

## Lessons (real catalog levels)

Each lesson names one rule. "Completing moves" lists the accepted turns of the level's stored witness from its start,
then the check (`commit`). The last turn listed is the move that makes the level solved; the check completes it. `g1 +1
×3` means three accepted actions `turn(gate: "g1", direction: +1, tick:)`.

| Level | Shown by | The one rule | Completing moves | Moves / budget |
|---|---|---|---|---|
| cv-001 | steps `turn`, `check` | Turning a gate changes its room's hue; match the marked hue. | g1 +1 ×3 (hue 3 → 6), check | 3 / 7 |
| cv-002 | step `ring` | A gate turns both ways and never stops. | g1 +1 ×4 (shift 11 → 0 → 3, hue 7 → 11), check | 4 / 8 |
| cv-021 | idea card | A gate recolours every room nested behind it. | g1 −1 ×5 (rooms 1 and 3 both reach their hues), check | 5 / 9 |
| cv-022 | idea card | A pinned gate cannot be turned. | g1 −1 ×5 (gate 2 stays pinned at hue 8), check | 5 / 9 |
| cv-041 | idea card | The inner room adds both shifts. | g1 −1 ×5, then g3 −1 ×4, check | 9 / 12 |
| cv-042 | idea card | A filter can darken a room; a star must stay dark. | g1 +1 ×2, then g3 +1 ×6 (hue 0 is absorbed), check | 8 / 11 |
| cv-061 | idea card | Neighbouring lit rooms may never share a hue. | g1 +1 ×6, then g4 +1 ×5, check | 11 / 14 |
| cv-062 | idea card | Light that reaches a star is in the wrong place. | g1 +1 ×2, then g2 +1 ×6, check | 8 / 11 |
| cv-081 | idea card | Three free gates, one vault. | g1 +1 ×6, g6 +1 ×1, then g7 +1 ×5, check | 12 / 14 |
| cv-082 | idea card | Every marked room must be right at once. | g1 +1 ×4, g7 +1 ×6, then g8 −1 ×4, check | 14 / 16 |

The step `turn` is completed earlier, by the first accepted turn on cv-001 (the witness's is `turn(gate: "g1",
direction: +1, tick:)`). The last tutorial step, `free`, is completed by the acknowledge control, not by a move.

**What was checked (2026-12-26).** A stand-alone Python model of hue, light, walls, judgement and turns, written from
the committed rules, was run over the stored curriculum:
- all 100 witnesses use only turnable gates, end at the stored target and are judged solved there and at no earlier
  turn; each stored contrast, taken from the target, gives its stored judgement (100 of 100);
- each level has exactly one solving setting (all 40,800 settings enumerated), and the witness is the shortest way to
  it, gate by gate in chamber order;
- when a gate's turns in a witness are done, its room shows its final hue (100 of 100), so a hint may name that hue.

This check is not the Swift code. The host tests repeat it against the core, and a difference corrects this document.

**Two facts the check found, which shape the lessons (Clarifications Q1).** In none of the 40,800 settings do all
targets hold while two neighbours clash. So the clash rule of cv-061 is real and shown, but never decides a campaign
level.
And only on cv-042 is a leaking star ever the sole thing wrong.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1)

A first-time player opens Color Vaults. Level 1 shows one short instruction at a time. Each completes when the player
does what it asks. When a later level introduces a new idea, a one-line card names it the first time that level opens.

**Why this priority**: without it a new player cannot discover that the ring turns, nor what the beacon asks for.

**Independent Test**: feed a scripted action list for cv-001 and cv-002 to the tutorial and check the instruction after
each action.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **When** cv-001 opens, **Then** only this instruction is shown: "Sweep round a gate to
   turn it one hue, or select it and use the arrows."
2. **Given** that instruction, **When** any turn is accepted, **Then** it becomes "When the chamber shows the hue marked
   above it, press Check."
3. **Given** cv-001 solved, **When** cv-002 opens, **Then** the instruction is "A gate turns both ways and never stops:
   take the shorter way round." It completes when cv-002 is solved. Then "Undo, Redo and Restart are free; only turns
   use moves." is shown until acknowledged, and the tutorial is finished.
4. **Given** any tutorial state, **When** cv-021 opens for the first time, **Then** its card shows its catalog note ("A
   gate recolours every chamber nested behind it.") once; a later visit shows no card.
5. **Given** the tutorial setting off, **When** cv-001 opens, **Then** no instruction appears and play is unchanged.

---

### User Story 2 - Choose a level (Priority: P1)

The player sees the 100 levels in 5 bands, each locked, open or solved, opens any open level and comes back to where
they were.

**Why this priority**: progression is the spine of a 100-level premium game.

**Independent Test**: apply solve sequences to the progress and compare the open set with the rule.

**Acceptance Scenarios**:

1. **Given** a fresh progress, **Then** only level 1 is open.
2. **Given** level k solved (k < 100), **Then** level k + 1 is open.
3. **Given** 10 levels of band b solved (b = 1 … 4), **Then** the first level of band b + 1 is open even if the last
   level of band b is not solved.
4. **Given** a locked level, **When** the player tries to open it, **Then** nothing changes and the reason is shown and
   announced: "Locked: solve level k first." or, for a band opener, "Locked: solve level k or 10 levels of band b."
5. **Given** a solved level, **When** it is opened again, **Then** it starts fresh and keeps its solved mark.
6. **Given** a stored progress whose last opened level is cv-037, **When** the list opens, **Then** it is scrolled to
   level 37; a tutorial left on its second step resumes on that step at cv-001 or cv-002.

---

### User Story 3 - Understand what happened (Priority: P1)

After every check the player reads and hears exactly why the vault did or did not open, and can ask for a hint that is
always correct.

**Why this priority**: "reliable feedback" is the contract; a vague message breaks trust in a logic puzzle.

**Independent Test**: one state per status kind is checked against its exact sentence; hints are checked against the
solver's witness.

**Acceptance Scenarios** (rooms and gates carry their chamber number, as in the R03-G16-06 readings):

1. **Given** cv-001 one turn past its answer, **When** checked, **Then** "Chamber 1 shows hue 7 (square, two marks),
   wants hue 6 (square, one mark)."
2. **Given** cv-042 with gate 1 one turn past its answer, **When** checked, **Then** "Chamber 1 is dark, wants hue 9
   (diamond, one mark)."
3. **Given** cv-042 after g1 +1 ×2, **When** checked, **Then** "Chamber 3 is lit, wants dark."
4. **Given** cv-061 with gate 1 one turn past its answer, **When** checked, **Then** "Chamber 1 shows hue 6 (square,
   one mark), wants hue 5 (triangle, three marks). Chambers 1 and 2 also clash."
5. **Given** a solved check, **Then** "Every marked chamber is right: the vault opens."; **given** a play that has not
   ended with every move spent, **then** the shared "Out of moves — undo or restart to keep playing" in place of any
   other sentence; **given** `impossible`, **then** "No setting lights this vault."
6. **Given** cv-001 at its start and the hint button pressed once, twice and three times, **Then** in turn "Work on
   gate 1.", "Turn gate 1 up one hue (clockwise)." and "Turn gate 1 until chamber 1 shows hue 6 (square, one mark): 3
   turns." A turn of −1 reads "down one hue (counter-clockwise)".
7. **Given** a setting that already solves, **Then** the hint is "The vault would open: press Check."; **given** an
   answer further away than the moves left, **then** the shared "Not enough moves left to reach an answer: undo or
   restart."

---

### User Story 4 - Play without colour or without sight (Priority: P1)

A player who cannot tell hues apart, plays in greyscale, or uses VoiceOver or Switch Control can read every room and
every target and reach every gate.

**Why this priority**: hue is the whole puzzle; shown by colour alone, the game excludes these players.

**Independent Test**: draw every marked class on a parity grid and compare it with its CPU twin; look at lit stills in
greyscale; walk the accessibility elements of the fixture levels and check labels, values, hints and order.

**Acceptance Scenarios**:

1. **Given** clues on, **Then** the floor of every lit room carries the shared mark of the hue it shows, and every hue
   beacon the mark of the hue it wants, so a hue target holds exactly when its room carries the same mark as its
   beacon. The 12 marks are distinct.
2. **Given** clues on, **Then** a dark room's floor carries no mark, and a star beacon carries one mark when its room is
   dark and another when it leaks.
3. **Given** a pending turn, **Then** marks and colours show the same previewed setting on the same frame.
4. **Given** clues off, **Then** every frame equals the R03-G16-05 and R03-G16-06 frame of the same inputs.
5. **Given** VoiceOver, **Then** the scene's elements come in the R03-G16-06 order: gates 1 … n − 1, then the outer
   vault and rooms 1 … n − 1. The view itself offers the action "Reset view" when the camera has moved. A gate reads
   "Gate 1" and its value; a room reads "Chamber 1" and its value.
6. **Given** VoiceOver on a room whose target does not hold, **Then** a hint follows its value: "Raise the hue by d." or
   "Lower the hue by d." (`HueStep.difference(to:)`: the shorter way round, raise on a tie), "Needs light." when the
   hue is right but the room is dark, or "Needs darkness." for a leaking star. A room that holds or has no target has
   no hint.
7. **Given** Switch Control, **Then** every turnable gate can be raised and lowered, and Undo, Redo, Restart and Check
   can be chosen, from its element, without a sweep.

---

### User Story 5 - Calm visuals and a full first view (Priority: P2)

A player sensitive to flashing or motion can play every level calmly, and a player holding the phone upright sees the
whole vault when a level opens.

**Why this priority**: required for safe premium play; a vault whose gates start off screen hides half the puzzle.

**Independent Test**: run the celebration and the refusal cues with both settings on and check the luminance trace and
the cue list; project the first-view points of all levels on two phone views.

**Acceptance Scenarios**:

1. **Given** Reduce Flashing, **When** a level is solved, **Then** the glow ramps from 1.0 to 1.25 over 1.0 s and
   holds, which the shared flash limiter never has to clip, and the reduced glow graph is used.
2. **Given** Reduce Flashing, **When** a turn is refused for the budget, **Then** the move counter is outlined for 1 s
   and does not pulse.
3. **Given** Reduce Motion, **When** a turn is refused, **Then** no gate shakes or wobbles; the refusal is still shown
   and announced.
4. **Given** Reduce Motion, **Then** the light tubes' travelling pulse stands still at beat 0 and the camera cuts
   instead of gliding.
5. **Given** any level opened on a 390 × 844 or an 844 × 390 view, **Then** every room's floor centre, every gate's
   pointer at the start and every beacon's centre lies at least 22 points inside the view, and "Reset view" returns to
   that view.

---

### Edge Cases

- **Refused or cancelled turn in the tutorial**: a refused turn, a drag on a pinned gate and a sweep brought back to 0
  are not moves and complete no step.
- **Undo, redo, restart, check in the tutorial**: not moves; they never complete or reverse a step. A check that solves
  is reported as the solve.
- **cv-002 solved the long way**: eight turns down also solve it within its budget of 8. The step completes; the text
  has said that a shorter way exists. The eighth turn spends the last move, so before the check the out-of-moves
  sentence is shown; the check is free and still solves, and a hint says "The vault would open: press Check."
- **cv-001 the long way**: nine turns down exceed its budget of 7; the out-of-moves sentence is shown.
- **A gate whose tie is six turns either way**: the solver's plan turns up; the hint follows it.
- **A hint on a pinned gate**: cannot happen; the witness turns only turnable gates.
- **Hint on an ended play**: solved gives "The vault is open."; impossible gives "No setting lights this vault."
- **Hint past the solver's budget**: the shared "No answer was found in time: try undo or restart."
- **A failed check, then a turn**: the outcome returns to open and the sentence is cleared until the next check,
  unless that turn spends the last move: then the out-of-moves sentence is shown.
- **The solved glow before the check**: R03-G16-05 draws the pools at their solved strength as soon as the shown setting
  solves, previews included. The celebration starts only at an accepted check. A preview swept back and forth across
  the answer can brighten and dim the pools, so the Reduce Flashing trace includes that case.
- **A deep room**: at the first view on a phone the ring of a depth-3 gate is only 8 points in radius (R03-G16-06). The
  22-point pick radius, pinch zoom, Tab and VoiceOver reach it, and its element frame is at least 44 points.
- **The unlit fallback draws the frame**: it has no marks. The readings still name every state, and with clues on the
  guide panel shows "Hue marks need the full renderer."
- **GPU objects released or context lost while marks are on**: the next frame redraws the same marks from the CPU
  state.
- **Damaged progress** (another schema, unknown or repeated level, an unaided level not solved, a card that is not a
  card level, a tutorial step out of range): refused with a typed error; the caller falls back to a fresh progress.
- **Unreadable curriculum**: no cards are shown rather than wrong ones; the tutorial still runs.
- **All levels solved**: the list header reads "Every vault is open".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1607-001**: The tutorial MUST be a `TutorialContract` with id `color-vaults-basics` and exactly 4 steps in
  order: `turn` (any accepted turn), `check` (solve cv-001), `ring` (solve cv-002) and `free` (acknowledge), with the
  texts of User Story 1. Only accepted turns, solves and the acknowledge control advance it. Instructions show only on
  cv-001 and cv-002 and only while the tutorial setting is on.
- **FR-R03G1607-002**: While the tutorial setting is on, the first opening of cv-021, cv-022, cv-041, cv-042, cv-061,
  cv-062, cv-081 and cv-082 MUST show the level's catalog note once as an idea card, and the progress MUST record the
  cards seen. While it is off no card is shown and none is recorded.
- **FR-R03G1607-003**: Level opening MUST follow the shared rule configured for this game: level 1 is open; level k + 1
  opens when level k is solved; the first level of band b + 1 opens when 10 levels of band b are solved. Nothing else
  opens a level, and the rule knows nothing of purchases.
- **FR-R03G1607-004**: The level list MUST show 5 bands of 20 levels with number, state (locked, open, solved, each with
  its own symbol) and an "unaided" mark on levels solved without the third hint level. It MUST open at the last opened
  level. A locked level MUST be refused with the shared typed reason and the texts of User Story 2.
- **FR-R03G1607-005**: Every status MUST have exactly one sentence from a fixed table of 7 kinds: astray and lit, astray
  and dark, leaking, clashing only, solved, impossible, out of moves.
  - The first entry of the first non-empty list of the judgement (astray, leaks, clashes) names the kind, as in the
    R03-G16-06 announcements, which stay unchanged.
  - The clashing-only sentence is "Chambers a and b are both lit <hue name>: neighbours may not match." When a wall
    clashes and another kind leads, the clause "Chambers a and b also clash." follows, for the first clashing wall.
    Chamber 0 is called "the outer vault" in both sentences, as the elements call it (plan ruling R4).
  - Out of moves (a play that has not ended, with its budget spent, checked or not) takes precedence. Hues are always
    `HueStep.name`.
- **FR-R03G1607-006**: Hints MUST come in three levels (the gate; its first turn; the hue its room must show and the
  number of turns), taken from `ColorVaultsSolver.solve` at the current setting through the shared `GuideHintRoute`.
  A hint MUST NOT change the setting, the moves or the fingerprint. The hint level returns to its start after any
  accepted turn, undo, redo or restart.
- **FR-R03G1607-007**: Each special hint case (already solving, not enough moves, no answer in time, solved,
  impossible) MUST have one fixed sentence, the shared one where `GuideSentences` has it. The cost of an answer is the
  witness's turn count, compared with budget minus moves spent.
- **FR-R03G1607-008**: When clues resolve to on, marks MUST be drawn at the shown setting:
  - the floor of every lit room: `HueGlyphClue` of the hue shown; the floor of a dark room: none;
  - every hue beacon: `HueGlyphClue` of the hue wanted, whether it holds or not;
  - every star beacon: one star mark (star solid) while its room is dark and another (star crosshatch) while it leaks;
  - the fill of a hue mark stands for the marks in the hue's name: solid one, stripes two, dots three;
  - gate tiles, pointers, light tubes, clash bars and the backdrop: none, since shape, height, place or presence
    already carries them.

  When clues resolve to off, every frame MUST be byte-identical to the R03-G16-05 and R03-G16-06 frames. The parts that
  carry marks and their size are settled by Clarifications Q2 and Q3.
- **FR-R03G1607-009**: Accessibility MUST keep the R03-G16-06 elements, their order, labels, values, actions, key table
  and announcements unchanged and add only the room hints of User Story 4. Every scene element, level cell and panel
  button MUST be at least 44 by 44 points. Panel and list text MUST scale with Dynamic Type and wrap, never truncate a
  sentence. Every control MUST be reachable without a drag.
- **FR-R03G1607-010**: Comfort MUST come from the shared `GuideComfort`.
  - An accepted solving check starts the shared celebration: a glow factor on the solved pools, the held beacons and
    the held stars, and on nothing else. It pulses to 1.6 and is back at 1 after 0.6 s, or follows the reduced ramp.
    The drawing clamps the factor to 1 … 2 and reads one that is not finite as 1; factor 1 changes no pixel.
  - Cues map `shakeGate` → `shake`, `lockGate` → `lock`, `flashBudget` → `flashBudget`, `none` → `none` (Clarifications
    Q5).
  - Reduce Flashing uses the reduced celebration, the outlined counter and the reduced glow graph.
  - Reduce Motion drops the shake and the wobble, holds the beat at 0 and cuts the camera.
- **FR-R03G1607-011**: The progress MUST be the shared `LevelProgress` with this game's ids (`cv-`, 100 levels, 20 per
  band, opening at 10), 8 cards, 4 tutorial steps and reason code `r3-g16.progress`: schema 1 and one canonical
  encoding. The progress digests of the nine round-three games that already use it MUST stay unchanged. No model may
  read a clock, random source or device state; the caller passes the system flags and the view size. No setting changes
  the play or the progress.
- **FR-R03G1607-012**: The first view MUST be the one the R03-G16-06 interaction already frames, and MUST satisfy User
  Story 5 scenario 5 on all 100 levels. At a square or wider view it MUST equal the R03-G16-04 camera, so all earlier
  pins stay. Real renderer stills MUST be captured offscreen on iOS 27.2 and stored as PNG with SHA-256: the marks on
  three levels, a close view of cv-081 from above, the reduced celebration's end frame and a portrait first view. They
  are not mockups. The five square stills are 1,024 × 1,024 px, the portrait 390 × 844 px (tasks P8).

### Input schema

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the instructions and idea cards. |
| `clues` | `AccessibilityChoice` | `.system` | Draw the marks; `.system` follows the system's settings. |

Both are the shared `GuideSettings`. With `.system`, marks are on when Differentiate Without Color is on or
colour vision is not standard. Reduce Flashing and Reduce Motion come from the app shell. The R03-G16-06 input settings
are unchanged.

### Key Entities

- **Vault progress rules**: the constants of FR-011 and the header "Every vault is open".
- **Vault tutorial**: the contract, its four texts and the cards of the eight card levels.
- **Vault feedback**: the status sentences, the hint levels and their sentences, and the room hints.
- **Vault clue set**: the mark of every lit floor and every beacon at a setting, with cell and darkening.
- **First view**: the authored camera of a level for a view's aspect (shared framing).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1607-001**: The scripted run of cv-001 and cv-002 shows the 4 instructions in order, each once, and ends
  finished. Refused turns, undo, redo, restart and failed checks advance nothing. All 10 lessons of the table are
  replayed through the core: every listed turn is accepted, and the check solves only after the last one (10 of 10).
- **SC-R03G1607-002**: For all 100 levels the open set after every prefix of 6 fixed solve sequences equals the rule.
- **SC-R03G1607-003**: Each of the 7 status kinds is produced by a level state and gives its table sentence (7 of 7).
  Five come from campaign levels. Clashing only and impossible need test levels, since no campaign level has either.
- **SC-R03G1607-004**: From the start of all 100 levels, following the second-level hint again and again solves the
  level within its budget. Every third-level hint names the hue that room shows at the answer (100 of 100).
- **SC-R03G1607-005**: On parity grids, without glow, each marked class matches its CPU twin within 2/255. Greyscale
  stills of cv-001 one turn past its answer, cv-042 after g1 +1 ×2, and cv-081 at its start show the marks. In the close
  still the luminance ratio of floor to mark, taken at the same fully covered pixel with the marks off and on after the
  glow, is at least 1.2 on every lit depth-1 floor (model: 1.54 steady, 1.23 at the
  pulse's peak). On all 100 levels at start and target, a hue target holds exactly when its lit room and its beacon
  carry equal marks.
- **SC-R03G1607-006**: The reduced celebration at 60 Hz through `FlashLimiterModel(limitPerSecond: 0.3)` is never
  clipped (within 1e-9). A preview that crosses the answer may be limited: its displayed mean moves at most 0.3 per
  second (plan ruling R7). With Reduce Motion, two frames 0.5 s apart are identical.
- **SC-R03G1607-007**: Six fixture progresses encode to the same SHA-256 on the host and the iOS 27.2 simulator; each of
  6 malformed ones is refused with its typed error; the nine earlier progress digests are unchanged.
- **SC-R03G1607-008**: All 200 first views (100 levels, 2 phone views) keep every first-view point 22 points inside. On
  the five fixture levels (cv-001, cv-021, cv-041, cv-061, cv-081) every visible element is at least 44 by 44 points
  and in the stated order. Every level cell and panel button is at least 44 by 44 points, and at the largest text size
  no panel sentence is cut off. The R03-G16-05 stills and the R03-G16-06 digest and stills are unchanged. The six new
  stills are stored for iOS 27.2; the iOS 26.5 set, at most 2/255 apart per channel, is made at X-R03-G16.

## Non-functional guardrails

- **Determinism.** The same inputs give the same outputs on the host and the simulator.
- **Portability.** The marks use the existing shared GLSL ES 3.00 includes, with no extension.
- **Shader budget.** R03-G16-05 allows 44 uniform vectors per program, and the highlighted vault program already uses
  all 44 (R03-G16-06, I26). A clue variant may not simply add uniforms (Clarifications Q3).
- **Memory.** The progress stays under 4 KB encoded (cap 16,384 bytes). No mesh, buffer or texture is added; only clue
  variants of existing programs.
- **Performance.** A hint costs one bounded solve. The largest stored search of the campaign is 37 nodes, and no legal
  level needs more than 22,621. Device timing is measured only after ImplementationLock-100.
- **Originality, privacy, money.** Texts and marks are made for this app. No third-party asset, network, analytics,
  advertising, account or purchase code. Texts are English strings in fixed tables.

## Replay, invalid actions, UI and limits

- **Replay.** A progress is replayed from its solves, unaided marks, cards, tutorial events and openings. A play is
  still replayed from its R03-G16-01 action list.
- **Invalid actions.** Each has a typed reason and a fixed sentence, and changes nothing: opening a locked or unknown
  level; acknowledging with nothing to acknowledge (the shared "Nothing to acknowledge."); a hint on an ended play.
  Refused turns keep the R03-G16-06 texts.
- **UI.**
  - The instruction, card or status sentence appears in the shared guide panel and is announced; a new one replaces the
    old. The hint button reads "Hint" and its value is the hint level.
  - Reading order on a page: guide panel, scene elements, then the shared controls. The presenter of R03-G16-10 composes
    the page and keeps this order.
  - A level cell reads, for example, "Level 23, band 2, solved, unaided".
- **Limits.** 100 levels; 4 tutorial steps; 8 cards; 3 hint levels; 12 hue marks and 2 star marks. The campaign's
  largest level has 12 rooms, 3 turnable gates, 6 targets, 16 witness turns and a budget of at most 18.

## Counterexamples (real cases the feature must catch)

1. **Two hues that look alike.** On cv-001 one turn past the answer the room shows hue 7 and the beacon wants hue 6:
   neighbours on the wheel, and both squares. Only the marks differ (two against one). The floor's mark, the sentence
   and the spoken hint "Lower the hue by 1." say what colour does not.
2. **A leak told by a tint.** On cv-042 after g1 +1 ×2 the marked room 1 is right and only room 3 is wrong: it is lit
   and its star wants darkness. The star's red tint is invisible in greyscale. The leaking mark, "Chamber 3 is lit,
   wants dark." and "Needs darkness." make it plain.
3. **A clash that is never named.** On cv-061, the level that teaches the clash, one turn past gate 1's answer makes
   rooms 1 and 2 share hue 6. The judgement also lists rooms 1 and 4 as astray, so a sentence that names only the first
   failure would never mention a clash on any campaign level. The added clause names it.

## Impossible states

- A level open that the rule does not open, or an unaided mark on an unsolved level.
- An instruction on a level other than cv-001 or cv-002, or a tutorial step beyond 4.
- A hint that changes the play or names a pinned gate.
- A lit floor and its beacon with equal marks while the target does not hold, or different marks while it holds.
- A mark on a dark room's floor, or a mark that disagrees with the colour of the same frame.
- A second copy of the progress, list, hint route, sentences, comfort, framing or hue mark logic in the game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the tutorial contract, the level progress or list, the hint
route, the hue mark, the flash limiter, the comfort layer or the framing, if it copies a body that another game already
holds, or if it adds a second solver or a second action set.

## Exit gates

- Host tests: the lesson replay, the tutorial, the progress and its refusals, the sentences, the hints on 100 levels,
  the marks against the state, the room hints, the comfort mapping and 200 first views. The earlier Color Vaults suites
  and the nine earlier progress suites pass unchanged.
- One pass on iOS 27.2: the level list and guide panel, the marks against their twin, clues-off equality, the Reduce
  Motion frames, the uniform counts, the progress digest and the stills. iOS 26.5 at X-R03-G16.
- The reference regression in two chunks only if VisualCore changes; API baseline, docs and script tests; converge until
  nothing is appended.

## Proposed files (not yet built)

- `ColorVaults/Core/`: `ColorVaultsProgress.swift`, `ColorVaultsTutorial.swift`, `ColorVaultsTutorial+Text.swift`,
  `ColorVaultsFeedback.swift`.
- `ColorVaults/Scene/ColorVaultsClues.swift`: the clue set and the comfort mapping.
- `ColorVaults/Experience/ColorVaultsGuideViews.swift`: the shared list and panel under this game's names.
- Tests: `CoreTests/ColorVaultsProgressTests.swift`, `ColorVaultsTutorialTests.swift`, `ColorVaultsFeedbackTests.swift`;
  `SceneTests/ColorVaultsCluesTests.swift`, `ColorVaultsFirstViewTests.swift`;
  `ExperienceTests/ColorVaultsGuideTests.swift`; stills under `docs/apps/color-vaults/stills-guide/ios27/`.
- Edits: `VaultShading.swift` (mark coverage), `ColorVaultsShaders.swift` and `ColorVaultsLitDrawing.swift` (clue
  variants, celebration factor), `ColorVaultsInputMap.swift` (room hints), `Package.swift` if needed, README files.

## Assumptions

- The presenter (frame loop, page, storage calls, registration) arrives at R03-G16-10 and the integration gate. There
  the panel also shows the selected part's reading as text, so that a sighted player who cannot pinch or orbit can read
  a depth-3 room; this gate supplies that text as the element's label and value.
- R03-G16-06 is recorded before anything of this gate is installed. Drafts may be written earlier (tasks P1).
- "Unaided" means the third hint level was not shown in the play that solved the level (the shared ladder's rule).
- The storyboard's solver demonstration at quarter speed (round3.md §16) is replaced by the three hint levels, as in the
  earlier round-three games.
- The first-view margin and the legibility of the marks were not measured for this draft; the plan probes both.
