# Data model: R02-G24-05

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryHintPlan` | moves (split with plane, lift) | the first gives the hint; the witness's remaining moves while the plan equals the plan after a prefix of the witness's moves (splits in order, lifts as a set), else a shortest winning completion within min(actions left, 2); empty when the current plan already wins; nil when none fits the actions left or 2,000 plans would be exceeded |
| `CrystalQuarryHint` | level 1 … 3, kind (select, split, lift, commit, stuck, retry), action, text | won, loading, tutorial, paused: none; failed: retry text; a split on an unselected plane gives `select(plane)` first; never changes the state; resets to level 1 after any change of the play |
| `CrystalQuarryFailureExplanation` | failure, text | the level's failure words (energy, cleaved, carried, collapse, buried), first letter capitalised, followed by ". Undo the last action or retry the level." |
| `CrystalQuarryTutorialStep` | cleave, lift, recover, done | levels 1 … 3; cleave → lift after an accepted split or lift; lift → recover after a second one or the level's end; any → done at the level's end; dismiss → done; select, rotate, unsplit, unlift, undo, redo never move it back |
| `CrystalQuarryProgress` | best planning actions spent and stars per level, frontier 1 … 100 | level 1 open (a fresh opening of level N opens 1 … N); a campaign win opens the next; a better result replaces a worse, never the reverse; stars 1 … 3, actions ≥ 1; bands of 20 ("Band b of 5") |
| `CrystalQuarryMode` | campaign, practice, daily(level) | daily = (days since 2026-01-01 × 3) mod 100 + 1, years 1 … 9999, impossible dates refused `r02-g24.date`; practice budget 24, no stars, opens nothing |
| Snapshot schema 2 | level, mode, progress, records, tutorial (sorted keys) | migration from schema 1; damaged or out-of-range payloads throw the restore refusal; digest v2 over level, play fingerprint, progress, mode |
