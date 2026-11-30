# Data model: R02-G25-05

- **`StarlightSurveyorsHintPlan`** — fields: moves (turn with axis and step, zoom with step, lock). Rules: the first
  gives the hint; the witness's remaining moves while pose and locks equal those after a prefix of the witness's moves
  and the actions left cover their turns and zooms; else the first winning path of the (pose, locked) search within
  min(actions left, 8) turns and zooms; empty when the report already wins; nil when a locked checkpoint fails, none is
  found or 15,000 states would be settled.
- **`StarlightSurveyorsHint`** — fields: level 1 … 3, kind (turn, zoom, lock, commit, stuck, retry), action, text.
  Rules: won, loading, tutorial, paused, `result` after a win: none; failed: retry text; never changes the state; back
  to level 1 after any change of the play.
- **`StarlightSurveyorsFailureExplanation`** — fields: failure, text. Rules: the level's `failureDescription` (depth,
  edge, aperture, glare, unfinished), first letter capitalised, then ". Undo the last action or retry the level.".
- **`StarlightSurveyorsTutorialStep`** — fields: aim, lock, commit, done. Rules: levels 1 … 3; aim → lock after an
  accepted turn, zoom or lock; lock → commit once a lock is in this opening's records; any → done at the level's end;
  dismiss → done (always accepted, a no-op at done); unlock, undo and redo never move it (a redo only by ending the
  level); it never moves back.
- **`StarlightSurveyorsProgress`** — fields: best turns and zooms spent and stars per level, frontier 1 … 100. Rules:
  level 1 open (a fresh opening of level N opens 1 … N); a campaign win opens the next; a better result replaces a
  worse, never the reverse; stars 1 … 3, count ≥ 1; bands of 20 ("Band b of 5").
- **`StarlightSurveyorsMode`** — fields: campaign, practice, daily(level). Rules: daily = (days since 2026-01-01 × 9)
  mod 100 + 1, years 1 … 9999, impossible dates refused `r02-g25.date`; practice budget 24, no stars, opens nothing;
  daily records but opens nothing.
- **Snapshot schema 2** — fields: level, mode, progress, records, tutorial (sorted keys). Rules: migration from schema
  1; damaged or out-of-range payloads throw `.damaged`, the level `.levelNumber`, a refused trace `.kernel`; digest v2
  over level, play fingerprint, progress, mode.
- **Presentation (not digested, not snapshotted)** — fields: hint level and texts, search generation, crystal fraction,
  preview, grabbed ring, inspected target, orbit, quality tier, picked level. Rules: reset at an opening,
  `level.select`, a mode change, `level.next`, reset and restore.
