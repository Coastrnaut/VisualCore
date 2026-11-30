# Data model: R02-G25-07

| Entity | Fields | Rules |
|---|---|---|
| `StarlightSurveyorsProgress.Result` | actionsSpent, stars, trace, verified | see below |
| `StarlightSurveyorsMode` | campaign, practice, daily(level), replay(level) | replay never records |
| `StarlightSurveyorsReconciliation` | reconcile(progress) → (progress, dropped); winningTrace(play) | frontier kept |
| Replay | level, trace, position | position = trace actions applied |
| Snapshot schema 3 | level, mode, progress, records, sound, tutorial | sorted keys; migration 1 → 2 → 3 |

- **Result**: `trace` is [StarlightSurveyorsAction], the winning effective actions in the order played: the turns,
  zooms and locks not undone and not taken back by an unlock (that unlock left out too), no failed commit, then
  `.commit`; `verified` is true for a win recorded under schema 3. JSON `{"actionsSpent", "level", "stars", "trace",
  "verified"}` with `trace` written only when not empty and `verified` only when true (each action in the kernel's
  form, `{"turn": {"_0": axis, "_1": step}}`, `{"zoom": {"_0": step}}`, `{"lock": {}}`, `{"commit": {}}`). A campaign
  or daily win replaces the stored result only when it spends fewer turns and zooms (ties keep the earlier trace);
  practice and replay record nothing; the trace is bounded (64 actions) and an honest one holds at most 31 (24 turns
  and zooms, 6 locks, the commit).
- **Mode**: `replay(level)` (JSON `{"level": n, "mode": "replay"}`, level 1 … 100) refuses every control except
  `replay.start`, `replay.step`, `replay.stop`, `tutorial.dismiss` and `settings.sound` with `r02-g25.replay`; it never
  changes progress; it plays the certified level with the campaign budget, tutorial done, presentation at its
  defaults; `awardsStars` and `opensLevels` are false.
- **Reconciliation**: a result with a trace or marked verified is kept only when its replay on a fresh play of the
  certified level accepts 1 … 64 actions ending in its only commit with a win, the trace equals `winningTrace` of the
  replayed play, it spends at most `actionsSpent` turns and zooms, and `stars` equals the stars rule for `actionsSpent`
  and the certified length (`certifiedLength(solution.moves)`); untraced, unverified results are kept unverified; the
  dropped count is never in the digest or `==`.
- **Replay**: the position is the play's turn, zoom, lock and commit records; `replay.step` applies
  `trace[position]` while the play is playing, else `r02-g25.replay-end`; shown as "Step p of n"; step i of level k
  reaches the witness's fingerprint i + 1 (i + 2 on the tutorial levels 1 … 3, counting from 1); a saved replay's
  action records must be a prefix of the verified trace with no unlock, undo or redo record, else the payload is
  `damaged`.
- **Snapshot schema 3**: 2 → 3 gives every result an empty trace and `verified: false` and sets `sound` false; 1 → 2
  is feature 545's step (levels 1 … the saved level open, campaign, no tutorial key so restore starts at its first
  step); schema 4 or newer is refused by the shared store; `sound` is always written, read as off when absent; the
  sound choice is snapshotted and in `==`, never digested; the digest (`"r02-g25.starlight-surveyors.v3"`) covers
  level, play fingerprint, progress and mode.
- **Presentation (unchanged, never saved)**: the crystal fraction and committedAt, the preview, the grabbed ring, the
  inspected target, the view orbit, the hint level, the light levels and the quality tier; a restored won play shows
  its constellations crystallized (`settled: true`), a replay restored to campaign starts with the crystal state clear.
