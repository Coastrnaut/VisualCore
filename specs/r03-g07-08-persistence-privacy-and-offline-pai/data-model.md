# Data model: R03-G07-08

## BesselFountainSave (schema 2, Scene) = `PuzzleSave<BesselFountainGame>`

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `bf-001` … `bf-100`; open under `progress` |
| `play` | `{aided, lastTick, movesSpent, setting, status}` | research D3, D4; status in its canonical text |
| `progress` | the R03-G07-07 progress object | decodes with `FountainProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 131,072 bytes (`BesselFountainGame.maxSaveBytes`, research D1 L1, D8).
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<FountainCodes>`, each with the code `r03-g07.save.<case>`: `damaged`; `tooLarge`;
  `unknownLevel(id)`; `lockedLevel(id)`; `invalidPlay`; `statusMismatch`; `badSolution(id)` (strict decode only;
  reconciliation drops the solution instead); `badSettings`.

## Play object

| Key | Type | Rule |
|---|---|---|
| `aided` | Bool | the play's aided flag (shared) |
| `lastTick` | Int | ≥ 0 |
| `movesSpent` | Int | 0 … the level's budget |
| `setting` | [[Int, Int]] | one `[mode, level]` pair per slot, slot order (rules below) |
| `status` | String | a canonical status text, valid for the setting and moves (spec clarifications) |

Setting rules (research D3): a fixed slot equals its start term; an amplitude slot keeps its start mode; a full slot's
mode is in its `modes`; every level is in −L … L; Σ |level| over every slot ≤ P.

## Play status text (canonical, parsed exactly)

`playing` · `solved` · `blocked crownUnmet <ring>` · `blocked lidContact <lid> <ring>` · `failed noMovesLeft` ·
`failed impossible`.

- Integers are decimal with no sign and no leading zero (`CurriculumText.canonicalInteger`).
- Any other string is `invalidPlay`; a value that is not a string is `damaged`; a parsed status the commit rule does
  not give there is `statusMismatch`.

## Kept solution (shared `KeptSolution<BesselFountainAction>`)

- `level: String`.
- `actions: [BesselFountainAction]`: ticks 1 … n, canonical controls; the last action is a commit; at most 64
  actions, and at most 15 when honest in this catalog (budget ≤ 14 plus the commit).
- `moves: Int`: the winning state's moves spent.

## BesselFountainExperienceCore (Scene, `PuzzleExperienceCore`)

State: `session: PuzzleSession<BesselFountainGame>` (catalog, level id, play, progress, kept, settings, aided, trace,
ladder, watching, dropped) and `qualityTier: Int` (presentation only, 0 … 3).

Transitions (all `PuzzleSession`'s):

- Play ⇄ watching, by `watch.start` and `watch.stop`.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play (the open level included).
- An accepted play action records the trace and, unless it is a commit, resets the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.

## Shared change (L1)

- VisualCoreExperience: `PuzzleGame.maxSaveBytes` (requirement, default 65,536 in a protocol extension);
  `PuzzleSave.maxBytes` returns `Game.maxSaveBytes`.
