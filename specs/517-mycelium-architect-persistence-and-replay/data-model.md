# Data model: R02-G22-07

| Entity | Fields | Rules |
|---|---|---|
| `MyceliumArchitectProgress.Result` | actionsSpent, stars, trace, verified | see below |
| `MyceliumArchitectMode` | campaign, practice, daily(level), replay(level) | replay never records |
| `MyceliumArchitectReconciliation` | reconcile(progress) → (progress, dropped); netTrace(records) | frontier unchanged |
| Replay | level, trace, position | position = trace actions applied |
| Snapshot schema 3 | level, mode, progress, records, sound, tutorial | sorted keys; migration 1 → 2 → 3 |

- **Result**: `trace` is [MyceliumArchitectAction], the effective nutrient, blocker, clear, seed and unseed actions of the winning
  play, then `.run`; `verified` is true for a win recorded under schema 3. A campaign or daily win replaces the stored
  result only when it spends fewer actions (ties keep the earlier trace); practice and replay record nothing; the trace
  is bounded (64 actions) and an honest one holds at most 25.
- **Mode**: `replay(level)` refuses every control except `replay.start`, `replay.step`, `replay.stop`,
  `tutorial.dismiss`, `growth.show` and `settings.sound` with `r02-g22.replay`; it never changes progress; it plays the
  certified level with the campaign budget, tutorial done, the pulses run shown at its start.
- **Reconciliation**: a result with a trace or marked verified is kept only when its replay on a fresh play of the
  certified level wins with exactly one final run, spending at most `actionsSpent` actions, and `stars` equals the
  stars rule for `actionsSpent` and the certified plan's size; untraced, unverified results are kept unverified; the
  dropped count is never in the digest or `==`.
- **Replay**: the position is the play's arrangement and run records; `replay.step` applies
  `trace[position]` while the play is playing, else `r02-g22.replay-end`; a saved replay's action records must be a
  prefix of the verified trace, else the payload is `damaged`.
- **Snapshot schema 3**: 2 → 3 gives every result an empty trace and `verified: false` and sets `sound` false; 1 → 2
  is feature 515's step; schema 4 or newer is refused by the shared store; the sound choice is snapshotted and in `==`,
  never digested; the digest (`"r02-g22.mycelium-architect.v3"`) covers level, play fingerprint, progress and mode.
