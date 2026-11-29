# Data model: R02-G24-07

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryProgress.Result` | actionsSpent, stars, trace, verified | see below |
| `CrystalQuarryMode` | campaign, practice, daily(level), replay(level) | replay never records |
| `CrystalQuarryReconciliation` | reconcile(progress) → (progress, dropped); winningTrace(play) | frontier unchanged |
| Replay | level, trace, position | position = trace actions applied |
| Snapshot schema 3 | level, mode, progress, records, sound, tutorial | sorted keys; migration 1 → 2 → 3 |

- **Result**: `trace` is [CrystalQuarryAction], the winning plan in the order played: the splits and lifts still in
  the final plan, each named by its piece's name cell, a `select(plane)` before each split whose plane is not the one
  then selected, then `.commit`; `verified` is true for a win recorded under schema 3. JSON `{"actionsSpent", "level",
  "stars", "trace", "verified"}` with `trace` written only when not empty and `verified` only when true. A campaign or
  daily win replaces the stored result only when it spends fewer actions (ties keep the earlier trace); practice and
  replay record nothing; the trace is bounded (64 actions) and an honest one holds at most 49.
- **Mode**: `replay(level)` (JSON `{"level": n, "mode": "replay"}`) refuses every control except `replay.start`,
  `replay.step`, `replay.stop`, `tutorial.dismiss` and `settings.sound` with `r02-g24.replay`; it never changes
  progress; it plays the certified level with the campaign budget, tutorial done, presentation at its defaults.
- **Reconciliation**: a result with a trace or marked verified is kept only when its replay on a fresh play of the
  certified level accepts 1 … 64 actions ending in its only commit with a win, the trace equals `winningTrace` of the
  replayed play, it spends at most `actionsSpent` actions, and `stars` equals the stars rule for `actionsSpent` and the
  certified length; untraced, unverified results are kept unverified; the dropped count is never in the digest or `==`.
- **Replay**: the position is the play's select, split, lift and commit records; `replay.step` applies
  `trace[position]` while the play is playing, else `r02-g24.replay-end`; shown as "Step p of n"; a saved replay's
  action records must be a prefix of the verified trace, else the payload is `damaged`.
- **Snapshot schema 3**: 2 → 3 gives every result an empty trace and `verified: false` and sets `sound` false; 1 → 2
  is feature 535's step; schema 4 or newer is refused by the shared store; the sound choice is snapshotted and in `==`,
  never digested; the digest (`"r02-g24.crystal-quarry.v3"`) covers level, play fingerprint, progress and mode.
