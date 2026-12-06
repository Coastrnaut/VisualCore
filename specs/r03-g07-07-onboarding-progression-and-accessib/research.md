# Research: R03-G07-07 — Bessel Fountain onboarding, progression and accessibility

Every decision below was checked against the source on 2026-12-06. Rejected alternatives are recorded with each
decision.

## D1 — The first view

- **Decision:** no new framing code. The R03-G07-06 interaction frames through `SphereFramer` on
  `SphereFraming.authoredCamera(centre:radius:aspect:)` of the start snapshot's bounding sphere. A host test projects
  the points of clarification 4 (every crown's sleeve at mid-height in the four directions θ = 0, π/2, π, 3π/2, or
  the axis point on ring 0; the top centre of every emitter's plinth; the top centre of every pump tile) for all 100
  levels at 390 × 844 and 844 × 390 and asserts a 22-point margin; a square view must equal the R03-G07-04 authored
  camera bit for bit.
- **Rationale:** the shared framing already fits the narrower direction; the margin test is the proof.
- **Alternatives:** a game-specific portrait camera (duplicate logic, rule 13); a wider field of view in portrait
  (distorts the basin).

## D2 — The copy check and the lift

- **Decision:** the round-three copy detector (eight normalised lines, comments and braces ignored) over the six
  earlier games' `Progress`, `Tutorial`, `Feedback`, `Clues` and `GuideViews` files, against the Fountain drafts,
  finds one repeated body: the clue value type (`shape: ClueShape`, `pattern: CluePattern`, `name: String`,
  `init(shape:pattern:name:)`, `Sendable, Equatable`) in `HelixClue` (R03-G01-07), `ClockClue` (R03-G02-07) and
  `ArchipelagoClue` (R03-G04-07). Bessel Fountain's crown and lid clues would be the fourth copy. Lift L1
  `SurfaceClueMark` into VisualCoreParameters with `CluePattern.spokenName` (the words of Archipelago's internal
  `ArchipelagoClueSet.patternName`); the three games declare `public typealias HelixClue = SurfaceClueMark` (and
  the other two), so every call site, initialiser and test compiles unchanged and their clue pins hold.
- **Not lifted:**
  - the comfort mappings (each is already three one-line calls into `GuideCelebration.cue`, `heldBeat` and
    `GuideSentences.clueNotice`; the per-game part is the cue table);
  - the progress rules (constants only), the tutorial (texts and ids; the logic is `TutorialContractProgress`), the
    hint mapping past `GuideHintRoute` (game words);
  - the crown window direction (`FountainCrownSide`): no earlier round-three game judges a value against a low … high
    window; it is lifted when a second game needs it.
- **Alternatives:** leaving the fourth copy (rule 13); changing the three games' type names (breaks their tests and
  the R03-G01/G02/G04 documents).

## D3 — Fountain progress rules

- **Decision:** `FountainLevelRules: LevelProgressRules` with ids `bf-001` … `bf-100`, band size 20, band opening 10,
  the 8 card ids (bf-021, bf-022, bf-041, bf-042, bf-061, bf-062, bf-081, bf-082), finished step 4, reason code
  `r3-g07.progress`, complete header "Every fountain rises". `FountainProgress = LevelProgress<FountainLevelRules>`,
  `FountainLevelList = LevelList<FountainLevelRules>`.
- **Rationale:** identical shape to the six earlier games; the shared encoding gives the digest.
- **Alternatives:** a Fountain-specific progress (duplicate).

## D4 — Clue assignment

- **Decision:** clarifications 1 and 2. Crowns: reached circle solid, below triangle stripes, above square stripes,
  cell 0.10 world units. Lid slabs: clear ring dots, touched plus crosshatch, cell 0.15. Antialias 0.08, darkening
  0.45. The side is judged at the drawn setting (the R03-G07-06 preview hands the pending setting to the drawing), so
  the clue changes on the same frame as the glow. The water, emitters, pump tiles and rim carry none.
- **Rationale:** five (shape, pattern) pairs that are pairwise distinct in both fields where it matters (crown states
  by shape and pattern; lid states by shape and pattern; no lid clue equals a crown clue).
- **Alternatives:** recorded in the spec's clarification 1.

## D5 — Status sentences

- **Decision:** a fixed table keyed by status kind:
  - crown unmet: "The crown at ring k needs <low> to <high> but the water stands at <h>: raise it." (or ": lower
    it."), from the crown over ring k (the first crown of the level whose ring is k) and the judgement's height there;
  - lid contact: "The lid over rings a to b is touched at ring k: the water stands at <h>, above its ceiling <c>.",
    from `level.lids[lid]`;
  - solved "Every crown is reached and no lid is touched: the fountain rises."; out of moves the shared
    `GuideSentences.outOfMoves`; impossible "No setting of the emitters raises this fountain.".
  Heights through the R03-G07-06 `SceneAnnouncements.decimal` of units ÷ 1,024. A ring or lid outside the level gives
  a neutral fallback sentence instead of trapping.
- **Rationale:** the R03-G07-06 reading words; one sentence per status kind (6 with the crown's two sides).

## D6 — Hints

- **Decision:** clarification 3. `FountainGuideFeedback.hint(level:play:ladderLevel:)` routes through
  `GuideHintRoute` with cost `stepCount` and the moves left; `.witness` maps to `slot(s)`, `step(slot:dial:direction:)`
  or `target(slot:mode:level:steps:)` from the witness's first step and target. The sentences: "Work on slot 2.",
  "Raise slot 2's level one step." / "Lower …" / "Turn slot 2's mode dial forward." / "… back.", "Set slot 2 to mode 4,
  level −1 (3 steps).". Special cases: ready "The fountain would rise: press Check.", solved "The fountain has
  risen.", the shared not-enough-moves and no-answer sentences, unsolvable the impossible sentence.
- **Rationale:** the witness steps only adjustable dials, so no hint names a fixed slot or a locked mode dial.

## D7 — Tutorial

- **Decision:** `FountainTutorial.contract` (`step` `.move`, `check` `.solveLevel("bf-001")`, `lower`
  `.solveLevel("bf-002")`, `free` `.acknowledge`), texts of US1, restore by replaying the canonical events, cards from
  `FountainProgress.cardNotes(catalogNotes:)` over `FountainCurriculum.load()` (entry i is level bf-(i + 1)); an
  unreadable catalog gives no cards. `event(for:)`: `.step` → `.moved`, the others nil.

## D8 — Reduce Motion and Reduce Flashing

- **Decision:** FR-010 and clarification 5: `shakeSlot` → `shake`, `lockSlot` → `lock`, `flashBudget` →
  `flashBudget`, `flashPump` → `flashBudget` with the target `.pumpReadout` (the HUD's "Pump n of P"), `none` →
  `none`; presented by `GuideCelebration.cue`. Under Reduce Motion the beat is held at 0 (`comfort.heldBeat`), and the
  camera cuts (`GuideCameraTransition`). The celebration uses `GuideCelebration` (reduced under Reduce Flashing) into
  `setCelebration(factor:)`.

## D9 — Clue variant programs

- **Decision:** four more program classes in `BesselFountainShaders`: `crownsClueProgram` 10, `lidsClueProgram` 11,
  `crownsClueHighlightProgram` 12, `lidsClueHighlightProgram` 13 — the crowns and lids sources with
  `#define FOUNTAIN_CLUE` (and `FOUNTAIN_HIGHLIGHT` for 12 and 13). Only inside `#ifdef FOUNTAIN_CLUE`: the include of
  `vc/clue3d.glsl`, `u_clueOn`, `u_clueCell`, `u_crownSide[17]` (crowns) and the clue factor. Classes 0 … 9 keep their
  preprocessed source byte for byte (a test compares them).
- **Rationale:** the R03-G07-06 highlight-variant pattern; clues-off frames unchanged by construction.
- **Alternatives:** a clue branch in the base programs (changes their source and risks the pinned stills).

## D10 — Fixtures and stills

- **Decision:** `CoreTests/Fixtures/progress-fixtures.json` in the Locksmith form (6 sequences with pinned open sets,
  6 valid progresses with pinned SHA-256, 5 malformed ones with their typed errors). Stills per runtime under
  `docs/apps/bessel-fountain/stills-guide/<runtime>/`: clue frames of bf-022, bf-042 and bf-081 at their starts, the
  reduced celebration end frame of bf-001 at its target, the portrait first view of bf-082; `SHA256SUMS`.

## D11 — Crown direction values

- **Decision:** clarification 2, from `BesselFountainBasin.judge(level, setting:)` at the shown setting:
  the crown's VoiceOver element value, `crownAccessibilityValue`, is the R03-G07-06 `crownValue` followed by ",
  raise by <d>" or ", lower by <d>" after "not reached" (d = low − height or height − high, units ÷ 1,024, two
  decimals); a reached crown gains nothing. `crownValue` itself (the tap reading, which R03-G07-06's reading and
  tap tests require to end in ", reached" or ", not reached") is unchanged. The element check of R03-G07-06
  asserts only that the element value contains `crownValue`, so it holds. The pinned interaction digest hashes
  names, fingerprints and replay digests and is unaffected either way (FR-012, SC-008).
- **Alternatives:** appending the clause to `crownValue` (breaks the R03-G07-06 reading tests' suffix check); a
  separate VoiceOver hint (spoken only after a pause, easy to miss).
