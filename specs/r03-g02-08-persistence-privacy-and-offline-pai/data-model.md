# Data model: R03-G02-08

## RippleClockworkSave (schema 2, Scene)

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `rc-001` … `rc-100`; open under `progress` |
| `play` | `{aided, lastTick, movesSpent, ratioIndices, status, steps}` | research D4; status canonical text |
| `progress` | R03-G02-07 progress object | decodes with `ClockProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

Bytes ≤ 65,536; keys exactly these (extra keys refused). Refusals `PuzzleSaveRefusal<ClockCodes>` (code
`r03-g02.save.<case>`): `damaged`, `tooLarge`, `unknownLevel(id)`, `lockedLevel(id)`, `invalidPlay`, `statusMismatch`,
`badSolution(id)` (strict decode only; reconciliation drops instead), `badSettings`.

## Shared values (VisualCore)

- `KeptSolution<Action>`: `level: String`, `actions: [Action]` (ticks 1 … n, last is a commit), `moves: Int`.
- `ActionTrace<Action>`: effective entries (oldest first) and undone entries; not saved.
- `SolutionWatch<Action>`: `solution`, `index` 0 … count; `text` "Step index of count".
- `PuzzleSaveRefusal<Game>`: the eight cases; `code` = `Game.codePrefix + ".save." + case name`.
- `PuzzleRuleCode<Game>`: `locked`, `noSolution` ("no-solution"), `watchEnd` ("watch-end"), `watching`, `notWhole`
  ("not-whole"), `play(reason)` = `prefix + "." + reason`.

## RippleClockworkExperienceCore (Scene)

State: catalog (shared, cached), `levelID`, `play`, `trace` (`ActionTrace`, not saved), `ladder` (`HintLadder`, level
not saved), `aided: Bool` (the core's own flag: saved as `play.aided`, or-ed with `ladder.aided` after each
`hint.next`, cleared only by `level.open`), `progress`, `kept`, `settings`, `watching: (SolutionWatch, play)?`,
`dropped: Int`. Transitions: play ⇄ watching (start/stop); `level.open` replaces the play, the trace and the ladder
(new, unaided play); an accepted play action records the trace and may reset the ladder level; a solving commit
records the progress (`unaided: !aided`) and may keep the trace's solution.
