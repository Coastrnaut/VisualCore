# Data model: R03-G05-08

## ColorAlchemySpiresSave (schema 2, Scene) = `PuzzleSave<ColorAlchemySpiresGame>`

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `cas-001` … `cas-100`; open under `progress` |
| `play` | `{aided, lastTick, movesSpent, stacks, status}` | research D3, D4; status in its canonical text |
| `progress` | the R03-G05-07 progress object | decodes with `SpireProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 65,536 bytes.
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<SpireCodes>`, each with the code `r03-g05.save.<case>`: `damaged`; `tooLarge`;
  `unknownLevel(id)`; `lockedLevel(id)`; `invalidPlay`; `statusMismatch`; `badSolution(id)` (strict decode only;
  reconciliation drops the solution instead); `badSettings`.

## Play object

| Key | Type | Rule |
|---|---|---|
| `aided` | Bool | the play's aided flag (shared) |
| `lastTick` | Int | ≥ 0 |
| `movesSpent` | Int | 0 … the level's budget |
| `stacks` | [[Int]] | per cell, row-major, bottom to top, never sorted (rules below) |
| `status` | String | a canonical status text, valid for the stacks and moves (clarification 2) |

Stack rules: a rock `[]`; a fixed spire its level stack; a plinth 0 … heights tray kinds; no kind used more than
its count. The tray left is not stored: the restore derives it with `ColorAlchemySpiresField.trayLeft(level, stacks:)`.

## Play status text (canonical, parsed exactly)

`playing` · `solved` · `blocked hue <beam>` · `blocked conflict <first> <second> <height>` · `failed noMovesLeft` ·
`failed impossible`.

- Integers are decimal with no sign and no leading zero (`CurriculumText.canonicalInteger`).
- Any other string is `invalidPlay`; a value that is not a string is `damaged`; a parsed status the commit rule does
  not give there is `statusMismatch`.

## Kept solution (shared `KeptSolution<ColorAlchemySpiresAction>`)

- `level: String`.
- `actions: [ColorAlchemySpiresAction]`: ticks 1 … n; the last action is a commit; at most 64 actions, and at most 14
  when honest in this catalog (budget ≤ 13 plus the commit).
- `moves: Int`: the winning state's moves spent.

## ColorAlchemySpiresExperienceCore (Scene, `PuzzleExperienceCore`)

State: `session: PuzzleSession<ColorAlchemySpiresGame>` (catalog, level id, play, progress, kept, settings, aided,
trace, ladder, watching, dropped) and `qualityTier: Int` (presentation only, 0 … 3).

Transitions (all `PuzzleSession`'s):

- Play ⇄ watching, by `watch.start` and `watch.stop`.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play (the open level included).
- An accepted play action records the trace and, unless it is a commit, resets the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.

## Shared additions

- VisualCoreExperience: `PuzzleExperienceCore` (protocol with default implementations, research D1 L1);
  `PuzzleSaveRefusal.check(_:)` (L3).
- VisualCoreSimulation: `KeptSolutions.verifies(_:levelID:fresh:apply:solvedMoves:)`,
  `KeptSolutions.reconcile(_:levels:verifies:)` (L2); `PlayRestoreCheck` (L3).
