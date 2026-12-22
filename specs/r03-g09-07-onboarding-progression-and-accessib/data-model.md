# Data model: R03-G09-07 — Polar Waveglass onboarding, progression and accessibility

## Shared (reused unchanged)

- `LevelProgressRules`, `LevelProgress<Rules>` (`fresh`, `recordSolve`, `markCardSeen`, `ideaCard`, `cardNotes`,
  canonical encoding, typed decode), `LevelList<Rules>`, `LevelState`, `LevelListEntry`, `LevelOpenRefusal`,
  `HintLadder`, `GuideHintRoute`, `GuidePlayEnd`, `GuideSolveOutcome`, `TutorialContract`, `TutorialContractProgress`,
  `TutorialEvent` (`moved`, `solved(String)`, `acknowledged`), `GuideSentences` (VisualCoreSimulation).
- `PuzzleTutorialText`, `GuideSettings`, `GuideSystemFlags`, `GuideComfort`, `GuideRefusalCue`,
  `GuideCuePresentation`, `GuideCelebration`, `GuideCameraTransition` (VisualCoreExperience); `GuidePanelView`,
  `LevelListView` (VisualCoreUI).
- `ClueShape` with `spokenName`, `CluePattern` with `spokenName`, `SurfaceClue`, `SurfaceClueMark(shape:pattern:)`
  (VisualCoreParameters); `SurfaceClueUniforms` (VisualCoreRendering).

## Shared (new, VisualCoreSimulation, N1)

- **`GuideSentences.counted(_ count: Int, _ noun: String, plural: String? = nil) -> String`**: "1 step" for count 1,
  "\(count) \(plural ?? noun + "s")" otherwise (0 and negative counts take the plural; the adopters pass counts ≥ 1).

## Polar Waveglass Core

- **`PolarLevelRules`**: ids `pw-001` … `pw-100`; `perBand` 20; `bandOpening` 10; `finishedStep` 4; `cardIDs` pw-021,
  pw-022, pw-041, pw-042, pw-061, pw-062, pw-081, pw-082; `reasonCode` "r3-g09.progress"; `completeHeader` "Every iris
  blooms".
- **`PolarProgress`**, **`PolarLevelList`**: typealiases of the shared types.
- **`PolarTutorial`**: `contract` (`polar-waveglass-basics`: `turn`, `check`, `back`, `free`), `text(stepID:)`,
  `event(for:)`, `restore(step:)`, `instruction(progress:levelID:enabled:)`, `ideaCard(levelID:progress:enabled:)`,
  `cardLevels`; conforms to `PuzzleTutorialText`.
- **`PolarHint`**: `variable(PolarVariable)`, `step(PolarVariable, direction: Int)`,
  `target(PolarVariable, value: Int, steps: Int)`, `ready`, `notEnoughMoves`, `solved`, `impossible`, `undecided`,
  `unsolvable`, `none`. Invariant: a hint's variable is an adjustable dial of the level (the witness only steps those).
- **`PolarGuideFeedback`**: `sentence(for play: PolarWaveglassPlay) -> String?`, `hint(level:play:ladderLevel:)`,
  `hintSentence(_:)`, `degrees(_:)`, `outOfMovesSentence`, `nothingToAcknowledge`, `isOutOfMoves(_ play:)`.

## Polar Waveglass Scene

- **`PolarClueKind`**: `beadHeld`, `beadMisplaced`, `beadStray`, `gateHolds`, `gateOpen`, `shardClear`,
  `shardCrossed`.
- **`PolarClueSet`**: `beadCell` 0.16, `gateCell` 0.07, `shardCell` 0.06, `antialias` 0.08, `darkening` 0.45;
  `mark(_ kind:)` → `SurfaceClueMark`; `cell(_ kind:)`; `beadKinds(snapshot:level:)` (from
  `WaveglassStateUniforms(snapshot:level:).beads`, one per crest, at most 12), `gateKinds(snapshot:)`,
  `shardKinds(snapshot:)` from the records.
- **`PolarComfortMapping`**: `refusalCue(_:)`, `cue(_:comfort:)`, `beat(_:comfort:)`,
  `notice(cluesOn:fallbackActive:)`, `notice(comfort:fallbackActive:)`, `fallbackNotice` =
  `GuideSentences.marksNeedRenderer("Iris")` ("Iris marks need the full renderer.").
- **Gate hint** (`PolarWaveglassInputMap.gateHint(_:snapshot:) -> String?`): nil when the gate holds or the index is
  outside the records; otherwise one of the three sentences of clarification 2.

## Progress fixture (schema 1)

```json
{
  "schema": 1,
  "sequences": [{"name": "…", "solves": ["pw-001", "…"], "open": ["pw-001", "…"]}],
  "progresses": [{"name": "…", "progress": {…}, "sha256": "<64 hex>"}],
  "malformed": [{"name": "…", "progress": {…}, "error": "schema|unknownLevel|duplicate|unaidedNotSolved|tutorialStep"}]
}
```

6 sequences, 6 valid progresses (`progresses`), 5 malformed. Every value deterministic; no clock fields.

## State transitions

- Hint ladder: 0 → 1 → 2 → 3 (each hint request), reset to 0 by an accepted step, undo, redo or restart; the aided flag
  is set when level 3 is shown and kept until the level changes.
- Tutorial: step 0 (`turn`) → 1 on `.moved` → 2 on `.solved("pw-001")` → 3 on `.solved("pw-002")` → 4 (finished) on
  `.acknowledged`; any other event leaves it.
- Level states: locked → open (by the shared rule) → solved (unaided or aided); never back.
