# Data model: R03-G08-07 — Phase Prism onboarding, progression and accessibility

## Shared (reused unchanged)

- `LevelProgressRules`, `LevelProgress<Rules>` (`fresh`, `recordSolve`, `markCardSeen`, `ideaCard`, `cardNotes`,
  canonical encoding, typed decode), `LevelList<Rules>`, `LevelState`, `LevelListEntry`, `LevelOpenRefusal`,
  `HintLadder`, `GuideHintRoute`, `GuidePlayEnd`, `TutorialContract`, `TutorialContractProgress`, `TutorialEvent`
  (`moved`, `solved(String)`, `acknowledged`), `GuideSentences` (VisualCoreSimulation).
- `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration`,
  `GuideCameraTransition` (VisualCoreExperience); `GuidePanelView`, `LevelListView` (VisualCoreUI).
- `ClueShape`, `CluePattern` with `spokenName`, `SurfaceClue`, `SurfaceClueMark` (VisualCoreParameters);
  `SurfaceClueUniforms` (VisualCoreRendering).

## Shared (new, VisualCoreParameters, N1)

- **`ClueShape.spokenName`**: "circle", "square", "triangle", "diamond", "hexagon", "plus", "ring", "star"; distinct.
- **`SurfaceClueMark.init(shape:pattern:)`**: the mark with name `shape.spokenName + ", " + pattern.spokenName`.

## Phase Prism Core

- **`PrismLevelRules`**: ids `pp-001` … `pp-100`; `perBand` 20; `bandOpening` 10; `finishedStep` 4; `cardIDs` pp-021,
  pp-022, pp-041, pp-042, pp-061, pp-062, pp-081, pp-082; `reasonCode` "r3-g08.progress"; `completeHeader` "Every
  crystal shines".
- **`PrismProgress`**, **`PrismLevelList`**: typealiases of the shared types.
- **`PrismTutorial`**: `contract` (`phase-prism-basics`: `turn`, `check`, `back`, `free`), `text(stepID:)`,
  `event(for:)`, `restore(step:)`, `instruction(progress:levelID:enabled:)`, `ideaCard(levelID:progress:enabled:)`,
  `cardLevels`.
- **`PrismRingShortfall`**: `shortfall(ring:level:setting:) -> Int?` = 4^k − n (0 when full; nil for a ring index
  outside the level). Invariant: 0 exactly when the judgement's ring is full.
- **`PrismHint`**: `variable(PrismVariable)`, `turn(PrismVariable, direction: Int)`,
  `chamberTarget(chamber:dial:steps:)`, `harmonicTarget(packet:harmonic:steps:)`, `ready`, `notEnoughMoves`, `solved`,
  `impossible`, `undecided`, `unsolvable`, `none`.
- **`PrismGuideFeedback`**: `sentence(for play: PhasePrismPlay, level:) -> String?`, `hint(level:play:ladderLevel:)`,
  `hintSentence(_:)`, `outOfMovesSentence`, `nothingToAcknowledge`, `isOutOfMoves(_ play:)`.

## Phase Prism Scene

- **`PrismClueKind`**: `packet(Int)` (0 … 2), `ringFull`, `ringDim`, `cageDark`, `cageLit`.
- **`PrismClueSet`**: `packetCell` 0.10, `ringCell` 0.06, `cageCell` 0.05, `antialias` 0.08, `darkening` 0.45;
  `mark(_ kind:)` → `SurfaceClueMark` (through N1); `cell(_ kind:)`; `ringKinds(snapshot:)`, `cageKinds(snapshot:)`
  from the records; `packetMark(_ packet:)`.
- **`PrismComfortMapping`**: `refusalCue(_:)`, `cue(_:comfort:)`, `beat(_:comfort:)`, `notice(cluesOn:fallbackActive:)`,
  `notice(comfort:fallbackActive:)`, `fallbackNotice` = `GuideSentences.marksNeedRenderer("Crystal")` ("Crystal marks
  need the full renderer.").

## Progress fixture (schema 1)

```json
{
  "schema": 1,
  "sequences": [{"name": "…", "solves": ["pp-001", "…"], "open": ["pp-001", "…"]}],
  "progresses": [{"name": "…", "progress": {…}, "sha256": "<64 hex>"}],
  "malformed": [{"name": "…", "progress": {…}, "error": "schema|unknownLevel|duplicate|unaidedNotSolved|tutorialStep"}]
}
```

6 sequences, 6 valid progresses (`progresses`), 5 malformed. Every value deterministic; no clock fields.
