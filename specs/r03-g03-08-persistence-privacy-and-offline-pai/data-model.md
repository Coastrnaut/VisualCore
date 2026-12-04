# Data model: R03-G03-08

## PrismSymphonySave (schema 2, Scene)

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `ps-001` … `ps-100`; open under `progress` |
| `play` | `{aided, indices, lastTick, movesSpent, status}` | research D3; status in its canonical text |
| `progress` | the R03-G03-07 progress object | decodes with `PrismProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 65,536 bytes.
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<PrismCodes>`, each with the code `r03-g03.save.<case>`:
  - `damaged`;
  - `tooLarge`;
  - `unknownLevel(id)`;
  - `lockedLevel(id)`;
  - `invalidPlay`;
  - `statusMismatch`;
  - `badSolution(id)` (strict decode only; reconciliation drops the solution instead);
  - `badSettings`.

## Play status text (canonical, parsed exactly)

`playing` · `solved` · `blocked chord <j>` · `blocked conflict <voice> <k> <voice> <k>` · `failed noMovesLeft` ·
`failed impossible`.

- Integers are decimal with no sign and no leading zero.
- The voices are integers 0 … 2, as `PrismBlock.text` writes them today.
- Any other string is `invalidPlay`.

## Kept solution (shared `KeptSolution<PrismSymphonyAction>`)

- `level: String`.
- `actions: [PrismSymphonyAction]`: ticks 1 … n; the last action is a commit; at most 64 actions, and at most 15
  when honest in this catalog.
- `moves: Int`: the winning state's moves spent.

## PrismSymphonyExperienceCore (Scene)

State:

- `catalog`: shared, cached per process.
- `levelID`, `play`.
- `trace`: an `ActionTrace`; not saved.
- `ladder`: a `HintLadder`; its level is not saved.
- `aided: Bool`: saved as `play.aided`; or-ed with `ladder.aided` after each `hint.next`; cleared only by
  `level.open`.
- `progress`, `kept`, `settings`.
- `watching: (SolutionWatch, play)?`.
- `dropped: Int`.

Transitions:

- Play ⇄ watching, by start and stop.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play.
- An accepted play action records the trace and may reset the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.
