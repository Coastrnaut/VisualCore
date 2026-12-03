# Data model: R03-G02-07

## Shared (VisualCoreSimulation)

- **LevelProgressRules** (protocol, static): `idPrefix` ("rc-"), `levelCount` (100), `perBand` (20), `bandOpening`
  (10), `finishedStep` (4), `cardIDs` (8 sorted ids), `reasonCode` ("r3-g02.progress"), `completeHeader`.
- **LevelProgress<Rules>**: `solved`, `unaided` ⊆ `solved`, `cards` ⊆ `Rules.cardIDs` (all sorted, unique),
  `tutorialStep` 0 … `finishedStep`, `last` (id or nil). Static `schema` = 1, `maxBytes` = 16,384, `fresh`,
  `id(of:)`, `number(of:)`, `band(of:)`, `decode(_:)`. Methods `isOpen(_:)`, `open(_:)`, `recordSolve(_:unaided:)`,
  `markCardSeen(_:)`, `setTutorialStep(_:)`, `encoded()`, `digest`. Only grows: solved, unaided, cards.
- **LevelOpenRefusal**: `locked(previous:)`, `lockedBand(previous:band:)`, `unknownLevel(id)`; `text`.
- **LevelProgressError**: `damaged`, `schema(n)`, `unknownLevel(id)`, `duplicate(id)`, `unaidedNotSolved(id)`,
  `cardNotAuthored(id)`, `tutorialStep(n)`, `tooLarge`. Decode order: size, JSON, schema, keys, types, solved,
  unaided, cards, step, last.
- **LevelState**: `locked`, `open`, `solved`. **LevelListEntry**: id, number, band, state, unaided;
  `accessibilityLabel`. **LevelList<Rules>**: `entries`, `bands`, `allSolved`, `completeHeader`.
- **HintLadder**: `level` 0 … 3, `aided`; `advanced()`, `reset()`.

## Shared (VisualCoreExperience)

- **GuideSettings**: `tutorial` (true), `clues` (`.system`); Codable.
- **GuideSystemFlags**: differentiateWithoutColor, reduceMotion, reduceFlashing, colorVisionStandard.
- **GuideComfort**: tutorial, clues, reduceFlashing, reduceMotion; `cameraTransition`, `spinInterpolation`.
- **GuideRefusalCue** → **GuideCuePresentation** under a comfort; **GuideCelebration**: constants and
  `glowFactor(t:reduced:)`.

## Ripple

- **ClockLevelRules**: the rules above; typealiases `ClockProgress`, `ClockLevelList`.
- **ClockTutorial**: contract, texts by step id, `cardLevels`, `restore(step:)`, `instruction(…)`, `ideaCard(…)`.
- **ClockHint** and **ClockFeedback**: D6, D7.
- **ClockClue** (shape, pattern, name), **ClockClueSet**: `node(order:)`, `capsule`, `gear(dial:)`, cells,
  fallback luminance; **ClockComfortMapping**: `cue(_:comfort:)`, `previewStepTicks(comfort:)`.

State transitions: progress changes only by `open`, `recordSolve`, `markCardSeen`, `setTutorialStep`; a ladder by
`advanced`, `reset`, new play.
