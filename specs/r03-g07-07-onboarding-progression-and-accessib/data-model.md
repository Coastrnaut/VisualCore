# Data model: R03-G07-07 — Bessel Fountain onboarding, progression and accessibility

## Shared (reused unchanged)

- `LevelProgressRules`, `LevelProgress<Rules>` (`fresh`, `recordSolve`, `markCardSeen`, `ideaCard`, `cardNotes`,
  canonical encoding, typed decode), `LevelList<Rules>`, `LevelState`, `LevelListEntry`, `LevelOpenRefusal`,
  `HintLadder`, `GuideHintRoute`, `GuidePlayEnd`, `GuideSolveOutcome`, `TutorialContract`, `TutorialContractProgress`,
  `GuideSentences` (VisualCoreSimulation).
- `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration`,
  `GuideCameraTransition` (VisualCoreExperience); `GuidePanelView`, `LevelListView` (VisualCoreUI).
- `ClueShape`, `CluePattern`, `SurfaceClue` (VisualCoreParameters); `SurfaceClueUniforms` (VisualCoreRendering).

## Shared (new, VisualCoreParameters)

- **`SurfaceClueMark`** (L1): `shape: ClueShape`, `pattern: CluePattern`, `name: String`; `init(shape:pattern:name:)`;
  `Sendable`, `Equatable`. Unchecked value; the name is whatever the game speaks.
- **`CluePattern.spokenName`**: "solid", "stripes", "dots", "crosshatch".

## Bessel Fountain Core

- **`FountainLevelRules`**: ids `bf-001` … `bf-100`; `perBand` 20; `bandOpening` 10; `finishedStep` 4; `cardIDs`
  bf-021, bf-022, bf-041, bf-042, bf-061, bf-062, bf-081, bf-082; `reasonCode` "r3-g07.progress"; `completeHeader`
  "Every fountain rises".
- **`FountainProgress`**, **`FountainLevelList`**: typealiases of the shared types.
- **`FountainTutorial`**: `contract` (`bessel-fountain-basics`: `step`, `check`, `lower`, `free`), `text(stepID:)`,
  `event(for:)`, `restore(step:)`, `instruction(progress:levelID:enabled:)`, `ideaCard(levelID:progress:enabled:)`,
  `cardLevels`.
- **`FountainCrownSide`**: `reached`, `below(by: Int)`, `above(by: Int)` (units, > 0); `side(of crown:, level:,
  setting:)` from the judgement; `sides(level:setting:)` for every crown in level order. Invariant: `reached` exactly
  when `judge(...).crowns[c].passed`.
- **`FountainHint`**: `slot(Int)`, `step(slot:dial:direction:)`, `target(slot:mode:level:steps:)`, `ready`,
  `notEnoughMoves`, `solved`, `failed(FountainFailure)`, `undecided`, `unsolvable`, `none`.
- **`FountainGuideFeedback`**: `sentence(for:level:setting:)`, `hintSentence(_:level:)`,
  `hint(level:play:ladderLevel:)`, `outOfMovesSentence`, `nothingToAcknowledge`.

## Bessel Fountain Scene

- **`FountainClueState`**: `crownReached`, `crownBelow`, `crownAbove`, `lidClear`, `lidTouched`.
- **`FountainClueSet`**: `crownCell` 0.10, `slabCell` 0.15, `antialias` 0.08, `darkening` 0.45; `mark(_ state:)` →
  `SurfaceClueMark` (circle solid "circle, solid"; triangle stripes; square stripes; ring dots; plus crosshatch);
  `crownStates(level:setting:)`, `slabStates(level:setting:)` (from `FountainStateUniforms.lids`).
- **`FountainClueUniforms`**: `crownSide: [Float]` of exactly 17 entries (0 reached, 1 below, 2 above, 0 beyond the
  crowns); uniform name `u_crownSide`.
- **`FountainComfortMapping`**: `refusalCue(_:)`, `target(_:)` (`.slot`, `.moveCounter`, `.pumpReadout`, `.none`),
  `cue(_:comfort:)`, `beat(_:comfort:)`, `notice(cluesOn:fallbackActive:)` with `fallbackNotice` "Crown marks need the
  full renderer.".

## Progress fixture (schema 1)

```json
{
  "schema": 1,
  "sequences": [{"name": "…", "solves": ["bf-001", "…"], "open": ["bf-001", "…"]}],
  "valid": [{"name": "…", "progress": {…}, "sha256": "<64 hex>"}],
  "malformed": [{"name": "…", "progress": {…}, "error": "unknownLevel|duplicate|unaidedUnsolved|notACard|step"}]
}
```

6 sequences, 6 valid progresses, 5 malformed. Every value deterministic; no clock fields.
