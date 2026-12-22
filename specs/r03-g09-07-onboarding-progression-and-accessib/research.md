# Research: R03-G09-07 — Polar Waveglass onboarding, progression and accessibility

Every decision below was checked against the source on 2026-12-22 (HEAD c96b84736). Rejected alternatives are recorded
with each decision.

## D1 — Planning probes: the hint route and the first view

- **Decision:** no new framing code and no solver change. Two throwaway host probes (removed after the run, never
  committed) measured what SC-004 and SC-008 assert:
  - **Hint route:** on all 100 catalog levels from their start, solving from the current setting with
    `PolarWaveglassSolver.solve(level, start:)` and making the witness's first step until the solver answers `trivial`,
    then checking: 565 solves, every level solved by the check within its budget, the longest walk 12 steps, the
    largest witness `work` 5,476 nodes (default budget 4,000,000), the slowest solve 0.097 s and the whole run 2.2 s in
    a debug host build.
  - **First view:** the points of clarification 4 (every gate post centre at z 0.14, every shard band centre at
    z 0.09 + 0.0005 · index, every lens hub from `hubCentre`) of the start snapshot (tier 0), projected with
    `SphereFraming.authoredCamera(centre:radius:aspect:)` at 390 × 844 and 844 × 390: 200 of 200 views keep every point
    at least 22 points inside the edges; the closest point is 52.4 points from an edge (pw-058, 844 × 390); the run
    took 11.7 s.
- **Rationale:** the shared framing already fits the narrower direction, and the exact solver is cheap enough on these
  levels for one solve per hint. The tests of SC-004 and SC-008 are the proof; the probes only size them.
- **Alternatives:** a game-specific portrait camera (duplicate logic, rule 13); a precomputed hint table (stale after
  any step; the solve is cheap).

## D2 — The copy check and the lift

- **Decision:** the round-three copy detector (eight normalised lines, comments and braces ignored) over the eight
  earlier games' `Progress`, `Tutorial`, `Feedback`, `Clues` and `GuideViews` files finds no repeated body above the
  shared calls, and one repeated phrase: the step count of a level-3 hint, written inline as
  `"(\(n) \(n == 1 ? "<noun>" : "<noun>s"))"` in seven games:
  - `BesselFountainFeedback.swift` ("step"), `GradientLocksmithFeedback.swift` ("turn"),
    `HarmonicArchipelagoFeedback.swift` ("tune", followed by " forward" or " back"),
    `ColorAlchemySpiresFeedback.swift` ("move"), `PhasePrismFeedback.swift` (`stepCount`, "step"),
    `RippleClockworkFeedback.swift` ("shift"), `PrismSymphonyFeedback.swift` ("turn", followed by a direction).
  Polar Waveglass's "(k steps)" would be the eighth copy. Lift N1: `GuideSentences.counted(_ count: Int, _ noun:
  String, plural: String? = nil) -> String` returning "\(count) \(noun)" for 1 and "\(count) \(plural ?? noun + "s")"
  otherwise. The seven adopters delegate; their sentences are the same strings, so their pinned tests hold.
- **Not lifted:**
  - the comfort mappings (one-line calls into `GuideCelebration.cue`, `heldBeat` and `GuideSentences.clueNotice`; the
    per-game part is the cue table, whose case names differ in every game);
  - the route-to-hint switch of each `hint(level:play:ladderLevel:)` (each maps into its own hint enum; the shared
    part is already `GuideHintRoute`);
  - the progress rules (constants), the tutorial (texts and ids), the status tables (each names its own judgement);
  - the degree words of a twist: no earlier game has one (they move once into Polar Core, D11).
- **Alternatives:** an eighth copy (rule 13); a generic plural engine (no game needs more than one regular noun).

## D3 — Polar progress rules

- **Decision:** `PolarLevelRules: LevelProgressRules` with `idPrefix` "pw-", 100 levels, `perBand` 20, `bandOpening`
  10, `finishedStep` 4, `cardIDs` pw-021, pw-022, pw-041, pw-042, pw-061, pw-062, pw-081, pw-082, `reasonCode`
  "r3-g09.progress", `completeHeader` "Every iris blooms" (FR-003, FR-011).
- **Rationale:** the same shape as `PrismLevelRules`; the shared type owns every rule.
- **Alternatives:** a game-owned progress type (duplicate).

## D4 — Clue assignment

- **Decision:** clarification 1. Beads circle solid / stripes / crosshatch (held, misplaced, stray; cell 0.16); gates
  diamond solid / stripes (holds, not; cell 0.07); shards hexagon dots / crosshatch (clear, crossed; cell 0.06);
  antialias 0.08; darkening 0.45. Names through `SurfaceClueMark(shape:pattern:)` ("circle, solid", …, "hexagon,
  crosshatch"). The states come from the snapshot's records (bead state as `WaveglassStateUniforms.beads` gives it,
  `PolarGateRecord.holds`, `PolarShardRecord.crossed`), the same values the state uniforms write.
- **Rationale:** seven distinct (shape, pattern) pairs; cells from the meshes' real sizes.
- **Alternatives:** recorded in the spec's clarification.

## D5 — Status sentences

- **Decision:** a fixed table keyed by the play after a check:
  - out of moves (outcome not ended, `moves` = budget): `GuideSentences.outOfMoves`;
  - `failedCommit(gateMissed(g))`: "No crest reaches gate g + 1 at spoke s: move a crest onto it." (s the gate's spoke);
  - `failedCommit(crestOutsideWindow(g, r))`: "The crest at gate g + 1 has radius r, outside lo to hi.";
  - `failedCommit(strayCrest(s, r))`: "A stray crest at spoke s, radius r: every crest needs a gate.";
  - `failedCommit(shardCrossed(k, low, high))`: "The rim crosses shard k + 1 from low to high: it must pass clear.";
  - `solved` or `failedCommit(.solved)`: "Every gate holds a crest and every shard is clear: the iris blooms.";
  - `impossible` or `failedCommit(.impossible)`: "No setting solves this iris.";
  - `open` with moves left: no sentence (nil).
  A gate index outside the level drops the spoke or window clause (as Prism's trap sentence does).
- **Rationale:** each sentence names exactly what the judgement names; numbers are exact integers.
- **Alternatives:** reusing the R03-G09-06 commit announcement: it is the short spoken cue at the moment of the check
  and stays; the status line is the fuller sentence that stays on screen.

## D6 — Hints

- **Decision:** clarification 3 on `GuideHintRoute`. Level 1 "Work on lens i + 1's twist." (or "petals",
  "amplitude"); level 2 "Turn lens i + 1's <dial> forward one step." / "… back one step."; level 3 "Set lens i + 1's
  twist to <15 · t>° (k steps).", "Set lens i + 1's petals to p (k steps).", "Set lens i + 1's amplitude to a (k
  steps)." with k through N1. Special: `trivial` → "The iris would bloom: press Check."; cost > moves left →
  `GuideSentences.notEnoughMoves`; `undecided` → `GuideSentences.noAnswerInTime`; `unsolvable` and impossible → "No
  setting solves this iris."; solved → "The iris blooms.".
- **Rationale:** the witness is exact and fewest-step; following level 2 repeatedly solves within budget (D1).
- **Alternatives:** a heuristic hint (not exact).

## D7 — Tutorial

- **Decision:** `TutorialContract` `polar-waveglass-basics`: `turn` (`.move`), `check` (`.solveLevel("pw-001")`),
  `back` (`.solveLevel("pw-002")`), `free` (`.acknowledge`); texts of US1 with keys `polar-waveglass.tutorial.<id>`.
  Events: an accepted `.step` → `.moved`; a solve → `.solved(id)`; the acknowledge control → `.acknowledged`; undo,
  redo, restart, commit → none. Restore by replay (`TutorialContractProgress.restored`). Card notes from
  `PolarCurriculum.load()` entries' `note` through `PolarProgress.cardNotes(catalogNotes:)`.
- **Rationale:** the R03-G08-07 pattern.
- **Alternatives:** a five-step tutorial for the petal dial (it is taught by the pw-021 idea card).

## D8 — Reduce Motion and Reduce Flashing

- **Decision:** clarification 5 and FR-010. `PolarComfortMapping.refusalCue(_ cue: ActionRejected.Cue)`: `shakeDial` →
  `shake`, `lockDial` → `lock`, `flashBudget` → `flashBudget`, `none` → `none`; the presentation is
  `GuideCelebration.cue(_:comfort:)`; the beat is `comfort.heldBeat(beat)` (into `setBeat`); the camera transition is
  `comfort.cameraTransition`. The glow already takes `reduceFlashing` (`setReduceFlashing`,
  `glowGraph(…, reduceFlashing:)` → `EffectScene.glowGraph`).
- **Rationale:** all shared; the game supplies only the table.
- **Alternatives:** a game-owned flash limiter (duplicate).

## D9 — Clue variant programs

- **Decision:** six variants after the R03-G09-06 highlight variants: `shardsClueProgram` 11, `gatesClueProgram` 12,
  `rimClueProgram` 13, `shardsClueHighlightProgram` 14, `gatesClueHighlightProgram` 15, `rimClueHighlightProgram` 16,
  each the base source with `#define PW_CLUE` (and `PW_HIGHLIGHT` for 14 … 16) after its `PW_PROGRAM`. Only text inside
  `#ifdef PW_CLUE` is new, so classes 0 … 10 preprocess to the same bytes. The one `PolarWaveglassLookParityTests`
  assertion that `programOrder` holds exactly 0 … 10 becomes 0 … 16 (the R03-G08-07 amendment I1 lesson, carried up
  front); every other assertion of that suite is unchanged.
- **Rationale:** the R03-G08-07 pattern; the base and highlight programs stay pinned. Lenses carry no clue, so no lens
  variant is needed.
- **Alternatives:** a clue branch in every program behind a uniform (changes every pinned source).

## D10 — Fixtures and stills

- **Decision:** `PolarWaveglass/CoreTests/Fixtures/progress-fixtures.json` (schema 1: 6 sequences, 6 valid progresses
  with SHA-256, 5 malformed). Stills per runtime in `docs/apps/polar-waveglass/stills-guide/<runtime>/`: clue frames
  of pw-002 at its contrast setting, pw-022 at its contrast setting and pw-082 at its start; the reduced celebration
  end frame of pw-001; the portrait (390 × 844) first view of pw-082.
- **Rationale:** short and deterministic.
- **Alternatives:** all 100 levels' stills (long; the host first-view test covers all 100).

## D11 — Gate hints and degree words

- **Decision:** clarification 2. `PolarWaveglassInputMap.gateHint(_:snapshot:) -> String?`: for a record that holds,
  nil; with no crest on its spoke, "Needs a crest on this spoke."; with a crest at radius r < lo, "Raise the crest by
  lo − r."; with r > hi, "Lower the crest by r − hi.". The gate elements carry it as their `ObjectControl.hint`
  (`hint:` of the shared initialiser); their value, `gateValue`, `gateReading`, labels and actions are unchanged. The
  degree words move into Core as `PolarGuideFeedback.degrees(_:)` (15 · steps followed by "°", with the same constants
  `degreesPerSpoke` = 360 ÷ 24 and the degree sign) and `PolarWaveglassInputMap.degrees(_:)` forwards to it.
- **Rationale:** the Prism ring-hint pattern (R03-G08-07 analyze A1); one owner of the degree words for hints and
  readings.
- **Alternatives:** appending the hint to the value (breaks the R03-G09-06 transcripts and input tests); a second copy
  of the degree words in Core (rule 13).
