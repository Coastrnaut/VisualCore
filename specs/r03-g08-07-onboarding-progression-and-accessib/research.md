# Research: R03-G08-07 — Phase Prism onboarding, progression and accessibility

Every decision below was checked against the source on 2026-12-11 (HEAD 60a65c725). Rejected alternatives are recorded
with each decision.

## D1 — The first view

- **Decision:** no new framing code. The R03-G08-06 interaction frames through `SphereFramer` on
  `SphereFraming.authoredCamera(centre:radius:aspect:)` of the start snapshot's bounding sphere (`boundsCentre`,
  `boundsRadius`). A host test projects the points of clarification 4 (the centre of every chamber body, source
  emitter, target ring and trap cage, at the positions the R03-G08-04 compiler places them) for all 100 levels at
  390 × 844 and 844 × 390 and asserts a 22-point margin; a square view must equal the R03-G08-04 authored camera bit
  for bit.
- **Rationale:** the shared framing already fits the narrower direction; the margin test is the proof.
- **Alternatives:** a game-specific portrait camera (duplicate logic, rule 13); a wider field of view in portrait
  (distorts the crystal).

## D2 — The copy check and the lift

- **Decision:** the round-three copy detector (eight normalised lines, comments and braces ignored) over the seven
  earlier games' `Progress`, `Tutorial`, `Feedback`, `Clues` and `GuideViews` files finds no repeated body above the
  shared calls, and one repeated table: the spoken word of a `ClueShape`, a `switch` in `FountainClueSet.mark(_:)`
  (`shapeName = "circle"`, `"triangle"`, `"square"`, `"ring"`, `"plus"`) and the array
  `ArchipelagoClueSet.bridgeShapeNames` (`"circle"`, `"triangle"`, `"square"`, `"diamond"`, `"star"`), each joined as
  `shapeName + ", " + pattern word`. Phase Prism's seven clues would be the third copy. Lift N1: `ClueShape.spokenName`
  (one fixed English word per case) and `SurfaceClueMark.init(shape:pattern:)` whose name is
  `shape.spokenName + ", " + pattern.spokenName`. Bessel Fountain's `mark(_:)` and Harmonic Archipelago's bridge marks
  delegate; their names are the same strings, so their pins hold.
- **Not lifted:**
  - Harmonic Helix's and Ripple Clockwork's plural names ("circles", "diamonds"): different words, kept as given;
  - `HueRing.shapeNames` (VisualCoreMath, internal, the hue-glyph words of four shapes): a different module below
    VisualCoreParameters; left as it is;
  - the comfort mappings (one-line calls into `GuideCelebration.cue`, `heldBeat` and `GuideSentences.clueNotice`; the
    per-game part is the cue table);
  - the progress rules (constants), the tutorial (texts and ids), the hint words past `GuideHintRoute`;
  - the pointer words of a quarter-turn dial: no earlier game has one.
- **Alternatives:** a third copy (rule 13); a `CodedState`-based table (it carries a colour the surface clues do not
  use).

## D3 — Prism progress rules

- **Decision:** `PrismLevelRules: LevelProgressRules` with `idPrefix` "pp-", 100 levels, `perBand` 20,
  `bandOpening` 10, `finishedStep` 4, `cardIDs` pp-021, pp-022, pp-041, pp-042, pp-061, pp-062, pp-081, pp-082,
  `reasonCode` "r3-g08.progress", `completeHeader` "Every crystal shines" (FR-003, FR-011).
- **Rationale:** the same shape as `FountainLevelRules`; the shared type owns every rule.
- **Alternatives:** a game-owned progress type (duplicate).

## D4 — Clue assignment

- **Decision:** clarification 1. Packet p: circle solid, triangle stripes, square dots (cell 0.10); ring full diamond
  solid, not full diamond stripes (0.06); cage dark plus dots, lit plus crosshatch (0.05); antialias 0.08; darkening
  0.45. Names through N1 ("circle, solid", …, "plus, crosshatch"). The ring and cage states come from the snapshot's
  records (`PrismRingRecord.full`, `PrismCageRecord.lit`), the same values `PrismStateUniforms` writes.
- **Rationale:** seven distinct (shape, pattern) pairs; cells from the meshes' real sizes.
- **Alternatives:** recorded in the spec's clarification.

## D5 — Status sentences

- **Decision:** a fixed table keyed by the play's state after a check:
  - out of moves (outcome not ended, moves spent = budget): `GuideSentences.outOfMoves`;
  - `failedCommit(beadDim(p, k, l, n, d))`: "Packet p + 1's bead at layer k, lane l gets n of d: it needs full light.";
  - `failedCommit(trapLit(t, p, n, d))`: "Packet p + 1 lights the trap at layer k, lane l with n of d: it must stay
    dark." (k, l the trap's facet);
  - `solved`: "Every ring is full and every cage dark: the crystal shines.";
  - `impossible`: "No setting solves this crystal.";
  - `open` with moves left: no sentence (nil).
  d is the judgement's denominator 4^k written out.
- **Rationale:** each sentence names exactly the facet the judgement names; numbers are exact.
- **Alternatives:** reusing the R03-G08-06 commit announcement ("Not solved yet — …"): it is the short spoken cue at the
  moment of the check and stays; the status line is the fuller sentence that stays on screen.

## D6 — Hints

- **Decision:** clarification 3. `PhasePrismSolver.solve(level, start: setting)` through `GuideHintRoute.route`; level 1
  the variable of `witness.moves[0]`; level 2 that move's direction; level 3 the target value of that variable and the
  count of the witness's moves of it. Words: "Work on chamber i + 1." / "Work on packet p + 1's harmonic."; "Turn
  chamber i + 1 forward one step." / "… back one step."; "Turn packet p + 1's harmonic dial forward one step." /
  "… back one step."; "Set chamber i + 1's pointer to <word> (k steps)." / "Set packet p + 1 to harmonic h (k
  steps)."; "(1 step)" for one. Special: `trivial` → "The crystal would shine: press Check."; cost > moves left →
  `GuideSentences.notEnoughMoves`; `undecided` → `GuideSentences.noAnswerInTime`; `unsolvable` → "No setting solves
  this crystal."; solved → "The crystal shines."; impossible → "No setting solves this crystal.".
- **Rationale:** the witness is exact and fewest-turn; following level 2 repeatedly solves within budget (SC-004).
- **Alternatives:** a heuristic hint (not exact).

## D7 — Tutorial

- **Decision:** `TutorialContract` `phase-prism-basics`: `turn` (`.move`), `check` (`.solveLevel("pp-001")`), `back`
  (`.solveLevel("pp-002")`), `free` (`.acknowledge`); texts of US1. Events: an accepted `phase` or `harmonic` action →
  `.moved`; a solve → `.solved(id)`; the acknowledge control → `.acknowledged`; undo, redo, restart, commit → none.
  Restore by replay (`TutorialContractProgress.restored`).
- **Rationale:** the R03-G07-07 pattern; pp-001 needs one forward turn, pp-002 a back turn.
- **Alternatives:** a five-step tutorial with the harmonic dial (it appears only in band 3; the idea card teaches it).

## D8 — Reduce Motion and Reduce Flashing

- **Decision:** clarification 5 and FR-010. `PrismComfortMapping.refusalCue`: `shakeDial` → `shake`, `lockDial` →
  `lock`, `flashBudget` → `flashBudget`, `none` → `none`; the presentation is `GuideCelebration.cue(_:comfort:)`; the
  beat is `comfort.heldBeat(beat)`; the camera transition is `comfort.cameraTransition`. The celebration uses the
  shared curve (reduced under Reduce Flashing); the glow uses `GlowSetting.graph(reduceFlashing:)` through the existing
  `PrismLookTable.glowGraph(tier:reduceFlashing:)`.
- **Rationale:** all shared; the game supplies only the table.
- **Alternatives:** a game-owned flash limiter (duplicate).

## D9 — Clue variant programs

- **Decision:** seven variants after the R03-G08-06 highlight variants: `cagesClueProgram` 11, `sourcesClueProgram` 12,
  `ringsClueProgram` 13, `lightsClueProgram` 14, `cagesClueHighlightProgram` 15, `sourcesClueHighlightProgram` 16,
  `ringsClueHighlightProgram` 17, each the base source with `#define PRISM_CLUE` (and `PRISM_HIGHLIGHT` for 15 … 17)
  after its `PP_PROGRAM`. Only text inside `#ifdef PRISM_CLUE` is new, so classes 0 … 10 preprocess to the same bytes.
- **Rationale:** the R03-G07-07 pattern; the base and highlight programs stay pinned.
- **Alternatives:** a clue branch in every program behind a uniform (changes every pinned source).

## D10 — Fixtures and stills

- **Decision:** `PhasePrism/CoreTests/Fixtures/progress-fixtures.json` (schema 1: 6 sequences, 6 valid progresses with
  SHA-256, 5 malformed). Stills per runtime in `docs/apps/phase-prism/stills-guide/<runtime>/`: clue frames of pp-021
  (at a setting that lights its trap, found by the test from the witness's neighbours), pp-061 at its start and pp-082
  at its start; the reduced celebration end frame of pp-001; the portrait (390 × 844) first view of pp-082.
- **Rationale:** short and deterministic.
- **Alternatives:** all 100 levels' stills (long; the host first-view test covers all 100).

## D11 — Ring shortfall values

- **Decision:** clarification 2. `PhasePrismInputMap.ringShortfall(_:level:setting:)` → "short by m of 4^k" or "" when
  full; `ringHint(_:level:setting:)` → "Short by m of 4^k." or nil. The ring elements carry it as their
  `ObjectControl.hint` (an internal readouts overload, as `ringValue` has); their value, the tap reading
  (`ringReading`) and `ringValue` are unchanged (analyze amendment A1).
- **Rationale:** the R03-G07-07 crown-direction pattern.
- **Alternatives:** changing the tap reading (breaks the R03-G08-06 reading tests and transcripts).
