# Data model: R02-G23-05

| Entity | Fields | Rules |
|---|---|---|
| `ErosionPainterHintPlan` | actions (raise, lower, spillway, rain, clearRain) | the first is the hint; the witness's remaining actions while the arrangement equals a prefix of the witness (edits summed per cell), else a shortest winning completion within min(actions left, 2); empty when the current arrangement already wins; nil when none fits the actions left or 2,000 arrangements would be exceeded |
| `ErosionPainterHint` | level 1 … 3, kind (raise, lower, spillway, rain, clearRain, run, stuck, retry), action, text | won, loading, tutorial, paused: none; failed: retry text; never changes the state; resets to level 1 after any change of the play |
| `ErosionPainterFailureExplanation` | failure, text | the level's failure words (flood, ridge, drainage, depth), first letter capitalised, followed by ". Undo the last action or retry the level." |
| `ErosionPainterTutorialStep` | shape, erode, recover, done | levels 1 … 3; shape → erode after an accepted arrangement action; erode → recover after a second one or the level's end; any → done at the level's end; dismiss → done; undo, redo, erosion.show never move it back |
| `ErosionPainterProgress` | best actions spent and stars per level, frontier 1 … 100 | level 1 open (a fresh opening of level N opens 1 … N); a campaign win opens the next; a better result replaces a worse, never the reverse; stars 1 … 3, actions ≥ 1 |
| `ErosionPainterMode` | campaign, practice, daily(level) | daily = (days since 2026-01-01 × 7) mod 100 + 1, years 1 … 9999, impossible dates refused `r02-g23.date`; practice budget 24, no stars, opens nothing |
| Snapshot schema 2 | level, mode, progress, records, tutorial (sorted keys) | migration from schema 1; damaged or out-of-range payloads throw the restore refusal; digest v2 over level, play fingerprint, progress, mode |
