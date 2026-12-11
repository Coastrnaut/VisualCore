# Data model: R03-G08-08

## PhasePrismSave (schema 2, Scene) = `PuzzleSave<PhasePrismGame>`

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `pp-001` … `pp-100`; open under `progress` |
| `play` | `{aided, harmonics, lastTick, moves, outcome, phases}` | research D3, D4; outcome in its canonical text |
| `progress` | the R03-G08-07 progress object | decodes with `PrismProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 65,536 bytes (the shared default; `PhasePrismGame` declares no `maxSaveBytes`, research D8).
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<PrismCodes>`, each with the code `r03-g08.save.<case>`: `damaged`; `tooLarge`;
  `unknownLevel(id)`; `lockedLevel(id)`; `invalidPlay`; `statusMismatch` (the outcome mismatch of the spec);
  `badSolution(id)` (strict decode only; reconciliation drops the solution instead); `badSettings`.

## Play object

| Key | Type | Rule |
|---|---|---|
| `aided` | Bool | the play's aided flag (shared) |
| `harmonics` | [Int] | one per packet, packet order, each in its packet's `allowed` list |
| `lastTick` | Int | ≥ `moves`; ≥ `moves` + 1 when the outcome is not `open` |
| `moves` | Int | 0 … budget, ≥ the fewest dial turns from the start (`dialSteps`), parity rule of research D3 |
| `outcome` | String | a canonical outcome text, valid for the setting (spec clarifications) |
| `phases` | [Int] | one per chamber, chamber order, each 0 … 3; a fixed chamber at its start phase |

## Outcome text (canonical, parsed exactly)

`open` · `solved` · `impossible` · `failedCommit beadDim:<packet>,<layer>,<lane>,<n>/<d>` ·
`failedCommit trapLit:<trap>,<packet>,<n>/<d>` (the `PrismJudgement.canonicalText` forms of R03-G08-01).

- The parser is the exact inverse of `PrismOutcome.canonicalText` (every integer decimal, no sign, no leading
  zero; `CurriculumText.canonicalInteger`).
- Any other string is `invalidPlay`; a value that is not a string is `damaged`; a parsed outcome the commit rule does
  not give at that setting is `statusMismatch`.

## Kept solution (shared `KeptSolution<PhasePrismAction>`)

- `level: String`.
- `actions: [PhasePrismAction]`: ticks 1 … n; the last action is a commit; at most 64 actions, and at most 13 when
  honest in this catalog (budget ≤ 12 plus the commit).
- `moves: Int`: the winning state's moves.

## PhasePrismExperienceCore (Scene, `PuzzleExperienceCore`)

State: `session: PuzzleSession<PhasePrismGame>` (catalog, level id, play, progress, kept, settings, aided, trace,
ladder, watching, dropped) and `qualityTier: Int` (presentation only, 0 … 3).

Transitions (all `PuzzleSession`'s):

- Play ⇄ watching, by `watch.start` and `watch.stop`.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play (the open level included).
- An accepted play action records the trace and, unless it is a commit, resets the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.

## Shared change (L1)

- VisualCoreExperience: `PuzzleMoveResult.init(_:_:reason:solved:)` maps an action and the play's `Result` to the
  move result (research D1). Six earlier games adopt it in `perform(_:on:)`; Phase Prism uses it from the start.
