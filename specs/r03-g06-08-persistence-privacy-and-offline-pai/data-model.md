# Data model: R03-G06-08

## GradientLocksmithSave (schema 2, Scene) = `PuzzleSave<GradientLocksmithGame>`

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `gl-001` … `gl-100`; open under `progress` |
| `play` | `{aided, lastTick, movesSpent, offsets, status}` | research D3, D4; status in its canonical text |
| `progress` | the R03-G06-07 progress object | decodes with `LockProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 65,536 bytes.
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<LockCodes>`, each with the code `r03-g06.save.<case>`: `damaged`; `tooLarge`;
  `unknownLevel(id)`; `lockedLevel(id)`; `invalidPlay`; `statusMismatch`; `badSolution(id)` (strict decode only;
  reconciliation drops the solution instead); `badSettings`.

## Play object

| Key | Type | Rule |
|---|---|---|
| `aided` | Bool | the play's aided flag (shared) |
| `lastTick` | Int | ≥ 0 |
| `movesSpent` | Int | 0 … the level's budget |
| `offsets` | [Int] | one per wheel, wheel order, each 0 … S − 1 (rules below) |
| `status` | String | a canonical status text, valid for the offsets and moves (spec clarifications) |

Offset rules (research D3): a fixed wheel at its start; a geared wheel g at (start_g + sign(g) · (offset_r −
start_r)) mod S for its chain root r; a free wheel anywhere in 0 … S − 1.

## Play status text (canonical, parsed exactly)

`playing` · `solved` · `blocked pinUnmet <seam> <spoke>` · `blocked conflict <seam> <spoke>` · `failed noMovesLeft` ·
`failed impossible`.

- Integers are decimal with no sign and no leading zero (`CurriculumText.canonicalInteger`).
- Any other string is `invalidPlay`; a value that is not a string is `damaged`; a parsed status the commit rule does
  not give there is `statusMismatch`.

## Kept solution (shared `KeptSolution<GradientLocksmithAction>`)

- `level: String`.
- `actions: [GradientLocksmithAction]`: ticks 1 … n, canonical controls; the last action is a commit; at most 64
  actions, and at most 15 when honest in this catalog (budget ≤ 14 plus the commit).
- `moves: Int`: the winning state's moves spent.

## GradientLocksmithExperienceCore (Scene, `PuzzleExperienceCore`)

State: `session: PuzzleSession<GradientLocksmithGame>` (catalog, level id, play, progress, kept, settings, aided,
trace, ladder, watching, dropped) and `qualityTier: Int` (presentation only, 0 … 3).

Transitions (all `PuzzleSession`'s):

- Play ⇄ watching, by `watch.start` and `watch.stop`.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play (the open level included).
- An accepted play action records the trace and, unless it is a commit, resets the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.

## Shared addition

- VisualCoreSimulation: `BundledCatalogCache<Catalog, Failure>` (research D1 L1): `init(load:)`, `catalog()`,
  `static level(_:in:level:id:)`.
