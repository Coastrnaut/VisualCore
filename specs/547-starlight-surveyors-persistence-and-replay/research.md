# Research: R02-G25-07

- **R1 Saving is shared.** Decision: rely on the app's `SavedStateStore` (VisualCoreExperience: atomic
  write-then-replace, quarantine of unreadable files, newer-schema refusal) and the engine's `MigrationChain`
  (VisualCorePersistence). Rationale: one audited path for every experience; this feature only defines the payload.
  Alternatives considered: a game-local file writer (rejected: a second save path, ADR-0009 and the spec's packaging
  override).
- **R2 Trace per result: the effective actions, not the net records.** Decision: store the turns, zooms and locks of
  the winning play's effective actions, in the order they were accepted, then `.commit`
  (`StarlightSurveyorsReconciliation.winningTrace(_:)`). Computation: one pass over `play.records` keeping a net list
  that mirrors the kernel's undo stack (each accepted turn, zoom, lock, unlock or commit record appends its action and
  clears the redo list, each undo moves the last net entry to the redo list, each redo moves it back; event records
  skipped); then, in order, an unlock entry removes the latest kept lock before it (the kernel's lock stack) and every
  commit entry is dropped; the kept turns, zooms and locks are followed by one `.commit`. The function takes the play
  (as 537's does, so the adapter passes the won play) but reads only its records: unlike Crystal Quarry, a Starlight
  Surveyors action names an axis and a step, never a cell or a piece, so no shadow replay is needed to name it.
  Rationale: lock and unlock spend nothing, so 527's net records (the records less undo and redo) have no bound, while
  the effective actions are bounded by the budget and the checkpoints. Why it replays: the undo stack holds one moment
  per accepted action or commit, so the net list is exactly the play's live history; the pose depends on the turns and
  zooms only (`changed(_:pose:locks:by:)`), which keep their order, so every kept action meets the same pose; a lock
  appends the pose then current and an unlock drops the last lock, so removing a lock with the unlock that took it back
  leaves every later lock list equal to the play's (and never longer, so no kept lock meets `.action("lock")`); a turn
  or zoom is judged by the pose alone, and the kept turns and zooms before any point number the play's own
  `actionsSpent` there, so none meets `.budget`; a failed commit in a won play's history was undone (from `failed` only
  undo is accepted), so it is not in the net list or was dropped with it. The replay therefore reaches the same pose,
  locks, `actionsSpent` and win, ending at the winning play's final fingerprint (which holds no record history), and
  spends exactly the play's own `actionsSpent`. A play that used only the witness's actions yields the witness's
  actions (`StarlightSurveyorsSolver.actions(_:)`: the moves, then `commit`). Alternatives considered: 527's net record
  list (rejected by clarification Q2: unbounded); keeping unlocks in the trace (rejected: a lock-unlock loop has no
  bound and replay would need to show take-backs).
- **R3 Reconciliation on restore.** Decision: replay each result with a trace or marked verified on a fresh play of
  its certified level (campaign budget, begun with its tutorial dismissed, `StarlightSurveyorsExperienceCore.
  freshPlay(of:)` of `generated(number:).level`); keep it only when the trace holds 1 … 64 actions, its last action is
  `.commit`, every action is accepted while playing and the play ends won, the trace equals `winningTrace` of the
  replayed play (so an unlock, an undone-and-redone take-back or an early commit never verifies), the turns and zooms
  it spends (the replayed play's `actionsSpent`) are at most `actionsSpent`, and `stars` is
  `StarlightSurveyorsProgress.stars(actionsSpent:certified:)` for `actionsSpent` against
  `certifiedLength(generated(number:).solution.moves)`; report the count dropped. Results without a trace not marked
  verified (schemas 1 and 2) are kept, unverified. Alternatives considered: rebuilding scores from the records of the
  current play only (rejected: results of other levels carry no records).
- **R4 Frontier as saved.** Decision: restore the frontier exactly as saved (the lesson of features 327 … 537).
  Rationale: raising it from kept results would open levels for an honest daily win, which never opens levels;
  lowering it on a drop would close levels an honest player opened. Alternatives considered: recomputing the frontier
  from the kept campaign results (rejected for both reasons).
- **R5 Replay as a mode.** Decision: `replay(level)` in `StarlightSurveyorsMode` with `replay.start/step/stop` in the
  core, so a replay is part of the deterministic state, saved and testable on the host. One step per trace action (a
  lock is its own step, so each step's fingerprint is one witness fingerprint). The position is the count of turn,
  zoom, lock and commit records of the play (`actionRecordCount(_:)`; a replay never undoes or unlocks);
  `replay.step` refuses with `r02-g25.replay-end` once that count reaches the trace's length or the play has left
  `playing`. Alternatives considered: a replay held only by the presenter (rejected: not saved, not host-testable).
- **R6 Trace bound.** Decision: a trace with more than 64 actions, an action the kernel refuses, an action after the
  commit, a failing commit or no final commit never verifies, nor a result marked verified with an empty trace. An
  honest trace holds at most 24 turns and zooms (the largest budget; practice records nothing), one lock per
  checkpoint (at most 6) and the commit: 31 at most; the certified traces hold 5 … 12. The bound only stops an edited
  save from making the check replay a long list (at most 100 × 64 = 6,400 kernel actions per restore). Alternatives
  considered: 31 as the bound (rejected: 537's 64 is kept by clarification Q2 and costs nothing honest).
- **R7 Actions spent versus trace.** Decision: `actionsSpent` keeps counting every accepted turn and zoom record,
  undone ones included (R02-G25-05's rule; a redo record counts 0), so reconciliation requires the trace's spent turns
  and zooms to be at most `actionsSpent`, not equal, and does not bound `actionsSpent` by the budget. Rationale: an
  honest play with undos spends more than its trace; a raised `actionsSpent` can only lower the stars, which must then
  match the rule. Alternatives considered: equality (rejected: drops honest results with undos); a budget bound
  (rejected, as at 537: repeated turn-and-undo records exceed the budget while the play's own count stays within it).
- **R8 The crystallization in replay.** Decision: replay steps by action, never by time; the commit step judges the
  locked poses and the presenter's `noteShown(time:)` starts the crystallization as after any won commit (0.5 s,
  `crystalSeconds`, after the first frame, at once under Reduce Motion or Reduce Flashing, the presenter's
  `crystalAtOnce`); orbit, inspection and preview stay available as presentation (core methods, not controls);
  `hint(level:)` returns nil in replay. Rationale: the crystal fraction is presentation (feature 543) and never saved,
  so a restored replay after its commit shows the constellations crystallized (`settled: true`). Alternatives
  considered: timed auto-play (rejected: a clock in the state).
- **R9 Sound choice in the state.** Decision: `settings.sound [0 … 1]` sets `soundOn`, stored under `"sound"`, in `==`,
  never in the digest; a reset and a migrated save turn it off; allowed in every mode. The presenter's
  `saveSound(on:port:)` sends it (the Sound button calls it), and the presenter applies `core.soundOn` to the loop and
  the mirror when the first core arrives (open or restore) and whenever it changes (`absorbSaved(_:previous:)`);
  `setSound(on:)` stays as the presentation path the accessibility tests drive (as at 537). Rationale: the only
  setting of the game must survive a restart; a presentation choice must not change the state's identity.
  Alternatives considered: a separate settings file (rejected: a second save path).
- **R10 Digest v3.** Decision: `"r02-g25.starlight-surveyors.v3"` over the level number, the play fingerprint, the
  progress (with traces and `verified`) and the mode, as feature 537's v3; never the tutorial step, the sound choice,
  the dropped count, the crystal fraction or committedAt, the preview, the grabbed ring, the inspected target, the
  orbit, the hint level, the light levels, the quality tier or a time. Rationale: progress now carries traces, so the
  domain string changes with its shape. Alternatives considered: keeping v2 (rejected: two shapes under one domain).
- **R11 Certified levels once per process.** Decision: reconciliation reads `generated(number:)`, the adapter's
  per-process cache. Consequence: the first restore in a process certifies each traced level once from its certified
  candidate (`certifiedCandidates`, each search at most 486,031 states settled; the whole-catalog fallback only if a
  candidate stopped certifying, which the catalog tests guard); later restores replay only. Alternatives considered:
  rebuilding the level without the solver (rejected: it would trust an uncertified level and diverge from 537).
- **R12 A saved replay.** Decision: a payload in mode `replay(k)` names level k, and when its result is verified its
  turn, zoom, lock and commit records are exactly the first actions of the saved trace in order with no unlock, undo or
  redo record (event records skipped; `checkReplayPrefix(_:trace:)`), otherwise `damaged`; after reconciliation, a
  replay whose result was dropped or is unverified returns to campaign at k (the frontier when k is not open), the
  crystal state cleared. Rationale: a replay must never carry a pose or lock the trace did not produce. Alternatives
  considered: restoring any replay and stopping it (rejected: hides an edited save).
- **R13 Encoding of results and modes.** Decision: `Result` gains `trace: [StarlightSurveyorsAction]` and
  `verified: Bool` with `init(actionsSpent:stars:)` (empty, unverified; existing callers unchanged) and
  `init(actionsSpent:stars:trace:verified:)`; the private `Entry` gains optional `trace` and `verified`, written only
  when not empty and when true, decoded with absent meaning empty and false, so an untraced, unverified result keeps
  its schema-2 bytes; a trace action uses the kernel's synthesized Codable (the witness files' form) and an unknown
  action makes the payload `damaged` (a decoding error); the decoder's existing checks stay (frontier and levels 1 …
  100, no level twice, stars 1 … 3, a count of at least 1). `StarlightSurveyorsMode` gains `replay(level:)`, encoded
  `{"level": n, "mode": "replay"}`, valid for 1 … 100, `awardsStars` false, `opensLevels` false, `budget(base:)` the
  campaign `base`. The existing `record(level:actionsSpent:certified:mode:)` stays (unverified) beside
  `record(level:actionsSpent:certified:mode:trace:)` (verified). Rationale: schema 2 decodes unchanged and the decoder
  stays the one place that refuses damaged progress. Alternatives considered: always writing both keys (rejected:
  changes every untraced result's bytes); a progress-level `isValid` as at 537 (not needed: the decoder refuses).
- **R14 Words and feedback.** Decision: `StarlightSurveyorsFeedbackPlan.refusalText(code:)` gains "There is no saved
  solution to replay for this level." (`no-replay`), "The replay is over." (`replay-end`) and "Stop the replay first."
  (`replay`); `modeName(.replay)` and the mirror's `modeName(.replay)` are "replay"; replay start and stop are level or
  mode changes ("Level n, band b, replay." / "… campaign."), a replay step adds a player record and is planned, lit
  and felt like that action, a replayed win claims no stars (`awardsStars` is false); the presenter announces the
  dropped count once as `state` with `droppedText(_:)` ("n saved results could not be checked and were removed.", "1
  saved result could not be checked and was removed.") and logs refused replay actions in `refusalLog` by code.
  Rationale: the feature-546 plan already classifies by records and mode, so only words are added. Alternatives
  considered: a separate replay plan (rejected: duplicates the classification).
- **R15 Tests.** Decision: new host tests draw deterministic SplitMix64 streams (a generator in each file, as at 537)
  from seed 5_470 + group, with explicit types and plain loops (CI type-check), each under 10 s asserted locally only:
  `StarlightSurveyorsReconciliationTests`, `StarlightSurveyorsPersistenceTests`, `StarlightSurveyorsReplayCatalogTests`
  (10 groups of 10 levels, reading the 100 witness files; an isolated copy without them fails, never skips); on the
  iOS 27 simulator `StarlightSurveyorsReplayTests`. Rationale: 2_547 is the catalog tests' novelty seed and 5_470
  appears nowhere in `Packages`. Alternatives considered: the shared `SeededRandom` of VisualCoreSimulation (rejected:
  the seeded states would depend on another package).
