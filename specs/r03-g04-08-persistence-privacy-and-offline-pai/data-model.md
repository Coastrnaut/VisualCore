# Data model: R03-G04-08

## HarmonicArchipelagoSave (schema 2, Scene)

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `ha-001` … `ha-100`; open under `progress` |
| `play` | `{aided, lastTick, modes, movesSpent, status, steps}` | research D3; status in its canonical text |
| `progress` | the R03-G04-07 progress object | decodes with `ArchipelagoProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 65,536 bytes.
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<ArchipelagoCodes>`, each with the code `r03-g04.save.<case>`: `damaged`; `tooLarge`;
  `unknownLevel(id)`; `lockedLevel(id)`; `invalidPlay`; `statusMismatch`; `badSolution(id)` (strict decode only;
  reconciliation drops the solution instead); `badSettings`.

## Play status text (canonical, parsed exactly)

`playing` · `solved` · `blocked missedStone <bridge> <stone>` · `blocked touchedVolume <bridge> <volume>` ·
`blocked crossing <first> <second>` · `failed noMovesLeft` · `failed impossible`.

- Integers are decimal with no sign and no leading zero.
- Any other string is `invalidPlay`; a value that is not a string is `damaged`.

## Kept solution (shared `KeptSolution<HarmonicArchipelagoAction>`)

- `level: String`.
- `actions: [HarmonicArchipelagoAction]`: ticks 1 … n; the last action is a commit; at most 64 actions, and at most
  15 when honest in this catalog.
- `moves: Int`: the winning state's moves spent.

## HarmonicArchipelagoExperienceCore (Scene)

State:

- `catalog`: shared, cached per process (`ArchipelagoCatalogCache`).
- `levelID`, `play`.
- `trace`: an `ArchipelagoTrace`; not saved.
- `ladder`: a `HintLadder`; its level is not saved.
- `aided: Bool`: saved as `play.aided`; or-ed with `ladder.aided` after each `hint.next`; cleared only by
  `level.open`.
- `progress`, `kept`, `settings`.
- `watchState: ArchipelagoWatching?` (the shared `PuzzleWatching`).
- `dropped: Int`; `qualityTier: Int` (presentation only).

Transitions:

- Play ⇄ watching, by start and stop.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play.
- An accepted play action records the trace and, unless it is a commit, resets the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.

## Shared additions (VisualCoreExperience)

- `PuzzleSaveParts.progressObject(_:)`, `progressValue(_:codes:)`, `keptIsValid(_:progress:known:)`.
- `PuzzleCoreParts`: `wholeLimit`, `whole(_:)`, `refuse(_:)`, `solvedCode`, `failedCode`,
  `tailControls(levelNumbers:hints:)`, `applyGuideSetting(control:value:to:)`.
