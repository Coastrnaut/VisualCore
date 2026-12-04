# Data model: R03-G03-07

## Shared, reused unchanged (R03-G02-07)

`LevelProgressRules`, `LevelProgress<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `LevelState`,
`LevelListEntry`, `LevelList<Rules>`, `HintLadder`, `GuideSettings`, `GuideSystemFlags`, `GuideComfort`,
`GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration`, `LevelListView`, `GuidePanelView` (gains `note`).

## Shared, new

- **HueGlyphClue** (VisualCoreParameters): `shape: ClueShape`, `pattern: CluePattern`.
  - Glyph shape 0 … 3 maps to circle, triangle, square and diamond.
  - Marks 1 … 3 map to solid, stripes and dots.
  - `root` keeps the shape and makes it crosshatch.
  - It is a bijection from the 12 steps onto 12 pairs.

## Prism Symphony

- **PrismLevelRules**: prefix "ps-", 100 levels, 20 per band, band opening 10, finished step 4, the 8 card ids
  `ps-021`, `ps-022`, `ps-041`, `ps-042`, `ps-061`, `ps-062`, `ps-081`, `ps-082`, reason code "r3-g03.progress",
  header "Every chord in tune". Typealiases: `PrismProgress`, `PrismLevelList`.
- **PrismTutorial**: contract `prism-symphony-basics` with steps `turn` (`.move`), `check` (`.solveLevel("ps-001")`),
  `back` (`.solveLevel("ps-002")`) and `free` (`.acknowledge`); texts by step id; the idea cards come from the catalog
  notes.
- **PrismHint**: prism, direction, target (prism, place 1 … n, count n, turns, forward), ready, notEnoughMoves,
  noAnswer, notFound, solvedAlready, failed, none.
- **PrismGuideFeedback**: the status sentence table, and hints from the witness solved from the current settings.
  - Cost of a hint = the number of prisms whose target differs from the current setting.
  - Place = the target's index + 1 in the prism's allowed list.
  - Turns = the witness's turns of that prism.
- **PrismClueSet**: voice clue by step, ring root clue, cell 0.12, darkening 0.45, antialias 0.08; `segments` gives the
  hue steps a voice carries from source to end.
- **PrismComfortMapping**: cue map, beat filter, fallback notice.

## State transitions

- A progress changes only through `open`, `recordSolve`, `markCardSeen` and `setTutorialStep`.
- A ladder changes only through `advanced`, `reset` and a new play.
- Clue settings and comfort never change the play state or the progress.
