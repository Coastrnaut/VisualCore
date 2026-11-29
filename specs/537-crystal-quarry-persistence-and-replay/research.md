# Research: R02-G24-07

- **R1 Saving is shared.** Decision: rely on the app's `SavedStateStore` (VisualCoreExperience: atomic
  write-then-replace, quarantine of unreadable files, at most 3 kept, newer-schema refusal) and the engine's
  `MigrationChain` (VisualCorePersistence). Rationale: one audited path for every experience; this feature only defines
  the payload.
- **R2 Trace per result: the winning plan, not the net records.** Decision: store the splits and lifts still in the
  winning play's final plan, in the order they were accepted, each written with its piece's name cell (`split(name)`,
  `lift(name)`), a `select(plane)` before each split whose plane is not the one then selected (from the level's first
  plane), then `.commit` (`CrystalQuarryReconciliation.winningTrace(_:)`). Rationale: select, rotate, unsplit and
  unlift spend nothing, so 527's net records (the records less undo and redo) have no bound, while the plan is bounded
  by the budget. Computation: one pass over the play's records on a fresh play of the play's level, keeping a net list
  (each accepted action appends and clears the redo list, each undo moves the last net entry to it, each redo moves it
  back; events skipped), each split or lift entry tagged with the piece name and plane the replayed play gave it; then
  an `unsplit` entry removes the latest split entry before it and an `unlift` entry the lift entry of that name, and
  select and rotate entries are dropped. The function takes the play, not bare records: a record names the tapped cell
  and carries hashed fingerprints, so a piece's name and the plane a rotate selects are known only against the level
  (the spec's "on the winning play's records" read as `play.records` with `play.level`). Why it replays: splits form a
  stack, so each kept split met exactly the earlier kept splits; a kept lift's piece cannot have been divided by a
  later split (a lifted piece refuses splits) nor merged by an unsplit (`unsplit lifted`), so its name is unchanged
  without the taken-back splits; the replay therefore reaches the same plan, report and win and spends exactly the
  plan's splits and lifts. A play that used only the witness's actions yields the witness's actions
  (`CrystalQuarrySolver.actions(_:_:)` uses the same select rule and piece names). Alternative: 527's net record list
  (rejected by clarification Q2: unbounded).
- **R3 Reconciliation on restore.** Decision: replay each result with a trace or marked verified on a fresh play of its
  certified level (campaign budget, begun with its tutorial dismissed, `CrystalQuarryExperienceCore.freshPlay(of:)`);
  keep it only when the trace holds 1 … 64 actions, every action is accepted while playing, the last is the only
  `commit` and the play ends won, the trace equals `winningTrace` of the replayed play (so a rotate, an unsplit, an
  unlift, an unneeded select or a non-name cell never verifies), the actions it spends (the replayed play's
  `actionsSpent`) are at most `actionsSpent`, and `stars` is 535's stars rule for `actionsSpent` against the certified
  length (`generated(number:).solution.moves.count`); report the count dropped. Results without a trace not marked
  verified (schemas 1 and 2) are kept, unverified.
- **R4 Frontier as saved.** Decision: restore the frontier exactly as saved (the lesson of features 327 … 527).
  Rationale: raising it from kept results would open levels for an honest daily win, which never opens levels;
  lowering it on a drop would close levels an honest player opened.
- **R5 Replay as a mode.** Decision: `replay(level)` in `CrystalQuarryMode` with `replay.start/step/stop` in the core,
  so a replay is part of the deterministic state, saved and testable on the host. One step per trace action (a select
  is its own step, so each step's fingerprint is one witness fingerprint). The position is the count of select, split,
  lift and commit records of the play (a replay never undoes); `replay.step` refuses with `r02-g24.replay-end` once
  that count reaches the trace's length or the play has left `playing`.
- **R6 Trace bound.** Decision: a trace with more than 64 actions, an action the kernel refuses, an action after the
  commit, a failing commit or no final commit never verifies, nor a result marked verified with an empty trace. An
  honest trace holds at most 24 splits and lifts (the largest budget), at most as many selects as splits and the
  commit: 49 at most; the certified traces hold 3 … 7. The bound only stops an edited save from making the check
  replay a long list (at most 100 × 64 = 6,400 kernel actions per restore).
- **R7 Actions spent versus trace.** Decision: `actionsSpent` keeps counting every accepted split and lift record,
  undone ones included (R02-G24-05's rule), so reconciliation requires the trace's spent actions to be at most
  `actionsSpent`, not equal. Rationale: an honest play with undos or take-backs spends more than its plan. A first draft
  of the clarification also bounded `actionsSpent` by the level's budget; that clause was removed from the spec at plan
  time: under 535's count a player who splits and undoes repeatedly records more split records than the budget while the
  play's own `actionsSpent` (restored by undo) stays within it, so the clause would drop honest results; a raised
  `actionsSpent` can only lower the stars, which must then match the rule. Spec follow-up for the lead: drop that clause
  from clarification Q3 (or bound `actionsSpent` by nothing beyond the stars match).
- **R8 The rise in replay.** Decision: replay steps by action, never by time; the commit step settles the plan and the
  presenter's `noteShown(time:)` starts the rise as after any commit (0.5 s after the first frame, at once under Reduce
  Motion); orbit, inspection and preview stay available as presentation (they are core methods, not controls); the hint
  shows nothing in replay. Rationale: the lift fraction is presentation (feature 533) and never saved, so a restored
  replay after its commit shows the pieces risen.
- **R9 Sound choice in the state.** Decision: `settings.sound [0 … 1]` sets `soundOn`, stored under `"sound"`, in
  `==`, never in the digest; a reset and a migrated save turn it off; the presenter applies it when the experience
  opens and when it changes, replacing 536's presenter-held choice. Rationale: the only setting of the game must
  survive a restart; a presentation choice must not change the state's identity.
- **R10 Digest v3.** Decision: `"r02-g24.crystal-quarry.v3"` over the level number, the play fingerprint, the progress
  (with traces and `verified`) and the mode, as feature 527's v3; never the tutorial step, the sound choice, the
  dropped count, the lift fraction or committedAt, the preview, the inspected cell, the orbit, the hint level, the
  quality tier or a time. Rationale: progress now carries traces, so the domain string changes with its shape.
- **R11 Certified levels once per process.** Decision: reconciliation reads `generated(number:)`, the adapter's
  per-process cache. Consequence: the first restore in a process certifies each traced level once (the solver judges at
  most 50,000 plans per level; the whole-catalog fallback only if a certified candidate stopped certifying, which the
  catalog tests guard); later restores replay only. Alternative: rebuild the candidate without the solver (rejected:
  it would trust an uncertified level and diverge from feature 527).
- **R12 A saved replay.** Decision: a payload in mode `replay(k)` names level k, and when its result is verified its
  select, split, lift and commit records are exactly the first actions of the saved trace in order with no rotate,
  unsplit, unlift, undo or redo (event records skipped), otherwise `damaged`; after reconciliation, a replay whose
  result was dropped or is unverified returns to campaign at k (the frontier when k is not open). Rationale: a replay
  must never carry a plan the trace did not produce.
