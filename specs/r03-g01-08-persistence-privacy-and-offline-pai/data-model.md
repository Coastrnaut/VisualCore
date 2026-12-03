# Data model: R03-G01-08

## HelixSave (schema 2, Scene)

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `hh-001` … `hh-100`; open under `progress` |
| `play` | `{lastTick, movesSpent, status, steps}` | D2 checks; status canonical text |
| `progress` | R03-G01-07 progress object | decodes with `HelixProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values |

Bytes ≤ 65,536; keys exactly these (extra keys refused). Refusals (`HelixSaveRefusal`, code `r03-g01.save.<name>`):
`damaged`, `tooLarge`, `unknownLevel(id)`, `lockedLevel(id)`, `invalidPlay`, `statusMismatch`, `badSolution(id)`
(only from strict decode; reconciliation drops instead), `badSettings`.

## HelixKeptSolution (Core)

`level: String`, `actions: [HarmonicHelixAction]` (ticks 1 … n, last is `commit`), `moves: Int`.

## HarmonicHelixExperienceCore (Scene)

State: catalog (shared), `levelID`, `play`, `history` (D5, not saved), `progress`, `kept`, `settings`,
`watching: (level, play, index)?`, `dropped: Int`. Mode transitions: play ⇄ watching (start/stop); a level open
replaces the play with a fresh one; a solve records progress and maybe the kept solution.
