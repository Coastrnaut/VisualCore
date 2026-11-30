# Feature Specification: R02-G25-07 — Starlight Surveyors: persistence and replay

**Feature Branch**: `547-starlight-surveyors-persistence-and-replay` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G25-07 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2507-###,
SC-R02G2507-###, T-R02G2507-###

**Input**: User description: the archived R02-G25-07 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Atomic saves, deterministic fixed seeds, migration and reconcilable scores" for Starlight Surveyors (player mechanic:
"Rotate a 3D observatory until starlight aligns through viewports"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/547-starlight-surveyors-persistence-and-replay`; FR-R02G2507-###,
  SC-R02G2507-###, T-R02G2507-###.
- **Packaging (ADR-0009):** experience R02-G25 (`r02-g25.starlight-surveyors`, free; a registered candidate since
  R02-G25-03) in `Packages/ExperiencesRound02/StarlightSurveyors`; saving to disk is the one app's shared saved-state
  store (one atomic state file per experience, unreadable files quarantined, newer schemas refused); this feature
  defines what Starlight Surveyors puts in it. No app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price ("$1.99–$4.99"), "no IAP", the Round 2 lock, the per-round device
  campaign and its prior-round device prerequisites, the "content count 82" milestone figure (the 100 certified levels
  of R02-G25-02 stand) and the paths `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore`;
  entitlement comes from the shared purchase controller (tier free); no advertising or tracking of any kind.
  **Device-only items:** a save surviving a real app termination on hardware is a D1–D3 observation after
  ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** the saved-state store and migration chain of the experience contract (UA-F05), R02-F14
  (reversible history), R02-F23 (puzzle contract), R02-F24 progression, R02-F26 (accessibility and the shared feedback
  route), and R02-G25-01 … 06 (the kernel, content and witnesses, adapter, gestures and panel, and the progress, modes,
  tutorial and snapshot schema 2 of R02-G25-05 and the presenter-held sound choice of R02-G25-06, all in code).
- **Model:** feature 537 (Crystal Quarry's persistence and replay, as built at R02-G24-07), adapted to the gimbal turn,
  zoom step, checkpoint lock, unlock and commit actions of an observatory and the crystallization of the constellations
  into the instrument after a won commit, keeping its lessons that the saved frontier is restored as saved, that undone
  and taken-back actions never enter a trace and that reconciliation does not bound the actions spent by the budget
  (the actions spent count undone turns and zooms).

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
537's answers (Crystal Quarry, as built at R02-G24-07) where the games agree. Facts checked in committed code and
content (read-only, 2026-11-29):

- **Shared store:** `SavedStateStore` (VisualCoreExperience) keeps one `state.json` per experience folder, writes a
  temporary file and then replaces the target, quarantines an unreadable file and reports a newer schema as
  `snapshot.newer-schema`; the engine applies the experience's `MigrationChain` before the core sees the payload.
- **Kernel (feature 541):** `StarlightSurveyorsPlay` (play and record schema 1) applies `turn(axis, step)`,
  `zoom(step)`, `lock`, `unlock` and `commit`; only turn and zoom spend (1 each) and only they are refused
  `r02-g25.budget`; lock, unlock and commit spend nothing and never refund. A lock records the current pose as the next
  checkpoint's pose (refused `.action("lock")` with every checkpoint locked), an unlock removes the last lock (refused
  `.action("unlock")` with none), so the locks are a stack of poses and the pose depends on the turns and zooms alone;
  a turn or zoom is judged by the pose only (axis turnable, y within ±17, zoom inside the level's list). Commit ends the
  level won (every checkpoint locked and judged) or failed (an unlocked checkpoint fails `unfinished`); undo works in
  playing and failed and restores the play's own actions spent, redo in playing; a redo of an undone commit commits
  again to the same failure and a won play is final, so no redo can win. The play fingerprint is the SHA-256 of
  `{"actions", "failure", "level", "locks", "pose", "schema", "stage"}` (no record history). A record carries the
  schema, the level seed, its index, the kind (the five actions, undo, redo and the five events), the action and the
  fingerprints before and after; `StarlightSurveyorsPlay.replay(level:records:)` reproduces every record or throws
  `.malformed(…)` or the kernel's refusal. `StarlightSurveyorsError` codes: level, action, budget, stage, stale,
  newer-schema, malformed, generation, witness. `StarlightSurveyorsLevel.budgets` is 1 … 24, checkpoints 1 … 6.
- **Content (feature 542):** `StarlightSurveyorsSolver` (work bound 486,031 states settled) certifies each level; the
  100 witnesses `docs/games/starlight-surveyors/levels/NNN.witness.json` store the actions (turns, zooms and one lock
  per checkpoint, then `commit`) and the play fingerprints after `begin`, after `dismissTutorial` on the tutorial
  levels 1 … 3 and after each action; every level has actions + 1 (+ 1 on levels 1 … 3) fingerprints. The witnesses
  hold 5 … 12 actions (12 on levels 82, 87, 92 and 97), 840 in all: 390 turns, 110 zooms, 240 locks, 100 commits;
  budgets 8 … 19, checkpoints 1 … 4 (checked on all 100 with Python).
- **Adapter (features 543 … 546, today):** `StarlightSurveyorsExperienceCore` writes snapshot schema 2 `{"level",
  "mode", "progress", "records", "tutorial"}` (sorted keys), `MigrationChain(currentVersion: 2)` with the step 1 → 2
  (`migratedToSchemaTwo`), digest `"r02-g25.starlight-surveyors.v2"` (level number, play fingerprint, progress, mode),
  refuses a restore as `StarlightSurveyorsRestoreRefusal` (`damaged`, `levelNumber(n)`, `kernel(error)`), restores by
  replaying the records on a fresh play of the certified level (`generated(number:)`, once per process, then
  `freshPlay(of:)`, begun with its tutorial dismissed; the practice copy in practice). Stars (feature 545): 3 when the
  turns and zooms spent are ≤ the certified length (`certifiedLength(solution.moves)`, the solution's turns and zooms,
  3 … 7 by band), 2 when ≤ that + 2, else 1; `StarlightSurveyorsProgress.actionsSpent(play)` counts every accepted
  turn and zoom record, undone ones included (a redo record counts 0), and can exceed the play's own actions spent. The
  crystal fraction (`crystalSeconds` 0.5), committedAt, preview, grabbed ring, inspected target, view orbit and quality
  tier are presentation, never in the digest, payload or `==`; the core reads no clock. Rule codes `r02-g25.not-whole`,
  `r02-g25.step`, `r02-g25.locked`, `r02-g25.date`; thirteen controls. Feature 546 holds the sound choice in the
  presenter (`soundOn`, off by default, `setSound(on:)` from the Sound button, "saving it is R02-G25-07").
- **Model (feature 537, commits 629ef2e5a … 73790be67):** `CrystalQuarryReconciliation` (`maxTraceLength` 64,
  `winningTrace(_:)`, `verifies(level:result:)`, `reconcile(_:)`), schema 3 with steps 1 → 2 → 3, digest v3,
  `reconciliationDropped`, `replay.start [1…100]`, `replay.step`, `replay.stop`, `settings.sound [0…1]`,
  `replayControls`, `replayPosition`, `replayLength` ("Step p of n"), the codes `r02-g24.no-replay`,
  `r02-g24.replay-end`, `r02-g24.replay`, tests `CrystalQuarryReconciliationTests`, `CrystalQuarryPersistenceTests`,
  `CrystalQuarryReplayCatalogTests`, `CrystalQuarryReplayTests` (seed 5_370); stored schema examples come with the -09
  gate.
- **Seeds:** 2_547 is taken (`StarlightSurveyorsCatalogTests.noveltySeed`), 2_541 … 2_546, 2_548 (a
  `neighbourSeed`) and 2_556 are used by other Starlight Surveyors tests; the literal 5_470 appears nowhere in
  `Packages` (grep, 2026-11-29).

- Q: What is the snapshot schema 3, how do schemas 1 and 2 migrate, and what is digested? → A: schema 3 is the JSON
  object `{"level", "mode", "progress", "records", "sound", "tutorial"}` with sorted keys: schema 2's fields, the mode
  gaining `{"level": n, "mode": "replay"}`, each result `{"actionsSpent", "level", "stars", "trace", "verified"}`
  (`trace` written only when not empty and `verified` only when true, so an untraced, unverified result keeps its schema
  2 form; the decoder reads both) and the sound choice `"sound"` (always written). `migrations` has the steps 1 → 2
  (feature 545's) and 2 → 3 (every result an empty trace and `verified` false, `"sound"` false); a schema 1 save
  therefore restores with levels 1 … its level open, campaign mode, the tutorial at its first step and sound off.
  Digest domain `"r02-g25.starlight-surveyors.v3"`: the level number, the play fingerprint (not the record history, so
  undo restores the digest), the progress with its traces and verified flags, and the mode (their sorted JSON); never
  the tutorial step, the sound choice, the dropped count, the crystal fraction or committedAt, the preview, the grabbed
  ring, the inspected target, the orbit, the hint level, the light levels, the quality tier or a time. The sound choice
  is part of the payload and `==` but not the digest, set by `settings.sound [0 … 1]` (1 on, 0 off; whole,
  `r02-g25.not-whole` otherwise; allowed in every mode, replay included), applied by the presenter when the experience
  opens or the value changes (the Sound button sends it, replacing R02-G25-06's presenter-held choice); a reset turns
  it off. Impact: FR-R02G2507-001, 002, 007; SC-R02G2507-001, 002.
- Q: What trace does a result store, how long may it be, and when is it written or replaced? → A: the winning play's
  effective actions, not its records less undo and redo: because lock and unlock spend nothing, those records have no
  bound (a player can lock and unlock without end). The trace (`StarlightSurveyorsReconciliation.winningTrace(_:)`, on
  the winning play's records) keeps, in the order they were accepted, the turns, zooms and locks of the actions not
  undone (an undo removes the latest one, a redo restores it), drops every lock later taken back by an unlock together
  with that unlock (the unlock removes the latest kept lock, as the kernel's stack does) and every failed commit that
  was undone, then ends with the one `commit`. Since the pose depends on the turns and zooms only and the locks form a
  stack, it replays on a fresh play to the same pose, locks, turns and zooms spent and win, ending at the winning play's
  final fingerprint; it spends exactly the play's own actions spent (≤ the result's `actionsSpent`) and, for a play that
  used only the witness's actions, equals the witness's actions, so SC-R02G2507-004 compares fingerprints action by
  action. Bound: at most 64 actions verify (as 537 and the restore-work edge case); an honest trace holds at most 24
  turns and zooms (the play's actions spent never exceed the budget, at most 24 — practice records nothing), exactly one
  lock per checkpoint (a win needs every checkpoint locked; at most 6) and the commit, 31 in all, and the certified
  traces 5 … 12. A campaign or daily win records the trace with its result (`verified` true); it replaces a stored
  result only when it spends fewer turns and zooms (the stars follow from that count, so a tie keeps the older result
  and trace); practice and replay record nothing; when the shared store saves is unchanged. Impact: FR-R02G2507-001,
  003; SC-R02G2507-001, 003, 004.
- Q: How are scores reconciled on restore? → A: every result with a non-empty trace or marked verified is checked by
  `StarlightSurveyorsReconciliation.verifies(level:result:)`: the certified level (`generated(number:)`, once per
  process, its solver bounded at 486,031 states settled) gets a fresh play with the campaign budget (begun, tutorial
  dismissed, as `freshPlay(of:)`); the trace holds 1 … 64 actions, every action is accepted while the play is playing,
  the last is the only `commit` and the play ends won; the trace equals `winningTrace` of the replayed play (so an
  unlock or an early commit never verifies); the turns and zooms the trace spends are at most `actionsSpent`, and
  `stars` equals the stars rule for `actionsSpent` against the certified length. Anything else is dropped (an edited
  star, actions spent below what the trace spends, a changed step, an illegal, failing, commit-less or overlong trace, a
  verified result with an empty trace, a level that cannot be generated); results without a trace that are not marked
  verified (schema 1 or 2) are kept, unverified (they open levels, cannot be replayed). The frontier is restored as
  saved (dropping never closes a level). `StarlightSurveyorsReconciliation.reconcile(_:)` returns the kept progress and
  the dropped count, which the adapter exposes as `reconciliationDropped` (not digested, not in `==`, kept for
  diagnostics) and the presenter announces once as `state`: "n saved results could not be checked and were removed."
  or "1 saved result could not be checked and was removed."; the restore refusal's reason is kept and logged. Restore
  work: at most 100 replays of at most 64 actions each, no other search. Impact: FR-R02G2507-003, 008, 009;
  SC-R02G2507-003.
- Q: How does replay work, step by step, and what does a save during a replay restore? → A: one step per trace action
  (a lock is its own step, so each step's fingerprint is one witness fingerprint: step i of level k equals the
  witness's fingerprint i + 1, or i + 2 on the tutorial levels 1 … 3). `replay.start [1 … 100]` (whole, otherwise
  `r02-g25.not-whole`) opens mode `replay(level)` with a fresh play of that level (campaign budget, tutorial done,
  presentation at its defaults) when it has a verified result with a trace (`r02-g25.no-replay` otherwise; during a
  replay it restarts it); `replay.step` applies the next trace action (`r02-g25.replay-end` after the last or once the
  play is won; `r02-g25.no-replay` outside replay); `replay.stop` returns to campaign at that level (the frontier when
  it is not open; `r02-g25.no-replay` outside replay). `replayPosition` is the play's turn, zoom, lock and commit
  records (replay never undoes) and `replayLength` the trace's count, shown as "Step p of n". The commit step judges
  the locked poses and the constellations crystallize into the instrument as after any won commit (0.5 s after the first
  frame, at once under Reduce Motion or Reduce Flashing, as feature 546's `crystalAtOnce`); orbit, inspection and
  preview stay available as presentation, the hint shows nothing. During replay every control but `replay.start`,
  `replay.step`, `replay.stop`, `tutorial.dismiss` and `settings.sound` is refused `r02-g25.replay` and nothing is
  recorded; replay never changes progress and a replayed win claims no stars. Texts: "There is no saved solution to
  replay for this level.", "The replay is over.", "Stop the replay first."; a step is announced, lit and felt like the
  action it applies. A save in replay restores the replay only when its turn, zoom, lock and commit records are exactly
  the first actions of that level's verified trace, in order, with no unlock, undo or redo, and its mode names its
  level; otherwise it is refused `damaged` and the opening state is used. A restored replay whose result was dropped or
  is unverified returns to campaign at that level (the frontier when it is not open). Impact: FR-R02G2507-004, 006, 008;
  SC-R02G2507-004, 006.
- Q: How are saves kept safe, what is refused, which existing tests change and how is it tested? → A: the shared store
  saves atomically (temporary file, then replace; unreadable files quarantined) and refuses schema 4 or newer
  (`snapshot.newer-schema`); the core refuses as `StarlightSurveyorsRestoreRefusal`: `damaged` (not the schema's JSON, a
  frontier or won level outside 1 … 100, a won level listed twice, stars outside 1 … 3, a count below 1, an unknown mode
  or tutorial step, a daily or replay mode naming another level, a replay save not on its trace), `levelNumber(n)`,
  `kernel(error)` (a record trace the kernel refuses); a refused restore uses the opening state and its reason is
  logged. Seeds: the opening level (seed mod 100 + 1), the certified catalog, the date given to `mode.daily` and the
  recorded actions; no clock or random source. Existing tests change only where this feature changes them, in place and
  named in the tasks: the schema version 3, the newer-schema literal (4) and digest domain v3
  (`StarlightSurveyorsExperienceCoreTests`, `StarlightSurveyorsProgressionCoreTests`,
  `StarlightSurveyorsExperienceIdentityTests`), the declared controls (thirteen → seventeen: `replay.start`,
  `replay.step`, `replay.stop`, `settings.sound`; the scenario manifest among them;
  `StarlightSurveyorsFeedbackPlanTests` only gains cases) and R02-G25-06's presenter-held sound choice
  (`StarlightSurveyorsAccessibilityTests`' Sound button action and the panel's identifier list). New host tests
  (deterministic SplitMix64 streams from seed 5_470 + group, explicit types, plain loops, each under 10 s asserted
  locally only): `StarlightSurveyorsReconciliationTests` (`winningTrace` with undo, redo, lock, unlock and an undone
  failed commit; every edit kind dropped), `StarlightSurveyorsPersistenceTests` (500 reachable states round-trip with
  equal digests, sound on and off; 100 schema 1 and 100 schema 2 payloads migrate; 200 saves with honest and edited
  results, frontier unchanged; damaged and newer payloads), `StarlightSurveyorsReplayCatalogTests` (the 100 witness
  plays' traces equal the witness actions and replay with its fingerprints) and on the iOS 27 simulator
  `StarlightSurveyorsReplayTests` (SC-R02G2507-006). Reference regression 7 of 7 in two chunks. {device}: a save
  survives a real app termination on D1, D2 and D3 after ImplementationLock-100. Impact: FR-R02G2507-001, 005, 006, 009;
  SC-R02G2507-002, 005, 006, 007.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Progress is never lost or corrupted (Priority: P1) 🎯

A player who closes the app mid-level or after winning finds the same level, gimbal angles and zoom, locked
checkpoints, actions left, mode, stars, open levels and sound choice when they return; a damaged or interrupted save
never loses earlier progress silently.

**Why this priority**: lost progress is the fastest way to lose a player.

**Independent Test**: any reachable state survives a save and restore exactly (equal digest); a damaged payload is
refused with a named reason and the earlier state stays.

**Acceptance Scenarios**:

1. **Given** a state with progress, a mode, a turned pose and a locked checkpoint, **When** it is saved and restored,
   **Then** the restored state has the same digest, progress, mode, tutorial step and sound choice, and a won play shows
   its constellations crystallized.
2. **Given** a save from schema 1 or schema 2, **When** it is restored, **Then** it migrates without losing progress,
   its results are kept unverified and the sound choice is off.
3. **Given** a payload that is not valid JSON of its schema, **When** it is restored, **Then** it is refused as damaged
   and the opening state is used.

### User Story 2 - Scores that can be checked (Priority: P1)

Every recorded result (least turns and zooms spent and stars) carries the winning actions that earned it; on restore
each result is replayed on its certified level and kept only if the replay wins within the recorded actions spent and
the stars match, so an edited save cannot claim scores it did not earn.

**Why this priority**: the source requires reconcilable scores.

**Independent Test**: honest saves restore every result; edited results (stars, actions spent, trace) are dropped and
counted.

**Acceptance Scenarios**:

1. **Given** a campaign win of a level with one undone turn and one lock taken back by an unlock, **When** the state is
   saved and restored, **Then** the result is kept, verified, with a trace that leaves the undone turn, the taken-back
   lock and its unlock out, and its actions spent count the undone turn.
2. **Given** a saved result whose stars were raised, **When** it is restored, **Then** it is dropped, the dropped count
   is 1 and announced once, the other results are kept and the frontier is unchanged.

### User Story 3 - Watch a winning replay (Priority: P2)

A player can watch the best solution they found for any solved level replayed action by action — each gimbal turn,
zoom step and checkpoint lock, then the commit and the constellations crystallizing into the radiant instrument — and
orbit the view or inspect a star or lens at any step, without changing their progress.

**Why this priority**: replay makes the saved scores visible and shows how each pose brought the starlight through its
lenses.

**Independent Test**: replay of a stored trace reproduces the same fingerprints action by action and ends won; play
actions other than starting, stepping, stopping, dismissing the tutorial and the sound setting are refused during
replay.

**Acceptance Scenarios**:

1. **Given** a verified result for level k, **When** the player starts its replay and steps to the end, **Then** each
   step's play fingerprint equals the recorded one, the panel shows "Step p of n", the replay ends won and the progress
   is unchanged.
2. **Given** a replay in progress, **When** the player asks for a gimbal turn, **Then** it is refused with
   `r02-g25.replay` and announced as "Stop the replay first."
3. **Given** a level without a verified result, **When** the player starts a replay, **Then** it is refused with
   `r02-g25.no-replay`.

### Edge Cases

- **Interrupted write:** the shared store writes atomically, so either the earlier or the new state is read.
- **Damaged, edited or newer saves:** a damaged payload or a schema 4 or newer save is refused with a named reason and
  the opening state is used; an edited result is dropped and counted while the rest is kept.
- **Old saves without traces (schema 1 or 2):** results are kept but marked unverified; they still open levels but
  cannot be replayed.
- **Undone and taken-back actions:** a stored trace holds only effective actions of the winning play in order, then the
  commit, so replay never needs an undo; a lock later taken back by an unlock leaves the trace with that unlock, and a
  failed commit that was undone never enters it. The actions spent still count every accepted turn and zoom, undone
  ones included (nothing refunds an action; locks and unlocks spend nothing), so they are at least the turns and zooms
  the trace spends and may exceed the budget.
- **A redo after a failed commit:** it commits again to the same failure (a won play is final and cannot be undone),
  so a redo never wins and only a won commit records a result and trace.
- **A save taken during a replay:** it restores the replay only when its records are exactly the first actions of that
  level's verified trace; otherwise the payload is refused as damaged and the opening state is used.
- **A replay whose result was dropped on restore:** it returns to campaign at that level, or the frontier when that
  level is not open.
- **Practice wins:** practice records nothing, so reconciliation always replays with the campaign budget; daily wins
  follow campaign rules and are reconciled the same way.
- **Presentation values** (the crystal fraction and its crystallization, the preview, the grabbed ring, the inspected
  target, the view orbit, the hint level, the eased light levels, the quality tier): not saved, so a restored state
  shows the defaults, a won play with its constellations standing crystallized.
- **Restore work:** at most 100 results, each a replay of at most 64 actions on a certified level generated once per
  process (the first use of a level in a process certifies it from its certified candidate, its solver bounded at
  486,031 states settled; later restores in the process reuse it); no other search runs during a restore.
- **Deterministic seeds:** the opening level, the daily level and every certified level come from fixed seeds and dates,
  so the same save replays identically on every device.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2507-001**: The experience state (level, records, progress with traces, mode, tutorial step, sound choice)
  MUST be a versioned snapshot (schema 3, `{"level", "mode", "progress", "records", "sound", "tutorial"}` with sorted
  keys) that the shared store saves atomically, restoring to an identical digest (domain
  `r02-g25.starlight-surveyors.v3`: level, play fingerprint, progress with traces, mode).
- **FR-R02G2507-002**: Migration MUST bring schema 1 and schema 2 saves to schema 3 (steps 1 → 2 and 2 → 3) without
  losing progress; results without a trace are kept as unverified and the sound choice is off.
- **FR-R02G2507-003**: Each campaign or daily win MUST store the winning effective actions of the best result (turns,
  zooms and locks not undone or taken back, then the commit; at most 31 for an honest play); on restore every result
  with a trace or marked verified MUST be replayed on its certified level and dropped unless its trace holds 1 … 64
  actions, contains no unlock, wins spending at most its recorded turns and zooms and its stars match the stars rule for
  those actions; the frontier is restored as saved and the number of dropped results MUST be reported.
- **FR-R02G2507-004**: A replay mode MUST play a stored trace one action per step from a fresh level without changing
  progress, showing the pose, the locked checkpoints and, after the commit, the crystallization of the constellations
  after each step, keeping the view orbit, the preview and the inspection of stars and lenses available, and refusing
  other play actions with a named reason.
- **FR-R02G2507-005**: All randomness MUST derive from fixed seeds or the given calendar date; no clock or random source
  is read by the state.
- **FR-R02G2507-006**: Invalid requests MUST be refused with stable reason codes (`r02-g25.no-replay`,
  `r02-g25.replay-end`, `r02-g25.replay` and the existing codes, `r02-g25.not-whole` among them for the new controls'
  values); existing tests pass apart from the named assertions this feature changes; new public names are documented;
  the reference regression passes.
- **FR-R02G2507-007**: The player's settings MUST persist: the sound choice (the game's only setting of its own) is part
  of the snapshot (not the digest), changed by the `settings.sound` control (allowed in every mode) and applied when the
  experience opens; migrated saves and a reset default it to off.
- **FR-R02G2507-008**: The replay controls (Replay for a level with a verified result, Step, Stop) and the replay
  position ("Step p of n") MUST appear in the control panel with accessibility labels, values and identifiers, laid out
  as the rest of the panel on iPhone and iPad (button rows that become columns at accessibility text sizes, wrapping
  text, the 520-point readable width); replay refusals and the dropped-result count MUST be shown and announced in words
  through the shared feedback route.
- **FR-R02G2507-009**: The number of dropped results and the reason of a refused restore MUST be kept for diagnostics,
  and refused replay actions MUST be logged by reason code as the presenter logs other refusals.

### Key Entities

- **Result**: level, least turns and zooms spent (undone ones included), stars, the winning effective actions (trace:
  gimbal turns, zoom steps and checkpoint locks, then the commit; no unlock, at most 64 to verify), verified or not.
- **Snapshot schema 3**: level, mode (campaign, practice, daily or replay with its level), progress (results with
  traces and verified flags, the frontier), records, sound choice, tutorial step.
- **Replay**: the level, the trace and the position in it (the turn, zoom, lock and commit records applied, one per
  step).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2507-001**: 500 seeded reachable states round-trip through the snapshot with equal digests; the sound choice
  (on and off) survives the round trip and changes no digest.
- **SC-R02G2507-002**: Schema 1 and 2 payloads for 100 seeded states each migrate and restore with progress kept,
  results unverified and the sound choice off; a schema 4 payload is refused.
- **SC-R02G2507-003**: For 200 seeded saves, every honest result survives restore and every edited result (stars,
  actions spent below what the trace spends, a trace step, an illegal, failing, commit-less, unlock-holding or overlong
  trace, a verified result without a trace) is dropped and counted; the frontier never changes.
- **SC-R02G2507-004**: Every stored trace of the 100 certified levels (won through the adapter with the certified
  actions and the commit) equals the witness's actions and replays to a win with the fingerprints of its witness file,
  one step per action; replay never changes progress.
- **SC-R02G2507-005**: Existing tests pass apart from the named assertions this feature changes; each new test finishes
  under 10 s on the host (asserted locally only, never on CI); the reference regression passes 7 of 7.
- **SC-R02G2507-006**: Through the experience port on the iOS 27 simulator, a replay reproduces the fingerprints action
  by action and ends won, other actions are refused during replay, the dropped count is announced exactly once, and a
  restored sound choice is applied when the experience opens.
- **SC-R02G2507-007** {device}: after ImplementationLock-100, a save survives a real app termination on D1, D2 and D3.

## Assumptions

- The shared saved-state store (atomic write, quarantine of unreadable files, newer-schema refusal) is reused unchanged.
- Today's adapter (R02-G25-05, in code) writes snapshot schema 2 `{level, mode, progress, records, tutorial}` with a
  1 → 2 migration step and digests `r02-g25.starlight-surveyors.v2` (level, play fingerprint, progress, mode); a
  restore replays the records on a fresh play of the certified level and refuses `damaged`, `levelNumber(n)` or
  `kernel(error)`. R02-G25-06 is in code: the presenter holds the sound choice (`soundOn`, off by default, set by the
  Sound button; "saving it is R02-G25-07"), which this feature moves into the snapshot.
- The trace is the winning play's records less undone and redone actions, less every lock taken back by an unlock (with
  that unlock), less undone failed commits, then the one commit: its turns and zooms are the play's own actions spent at
  the win (at most the budget, 24 at most), its locks one per checkpoint (6 at most), so an honest trace holds at most
  31 actions; the 64-action bound of feature 537 is kept. For a play that used only a witness's actions the trace equals
  the witness's actions (5 … 12 in the catalog), so every replay step is one witness fingerprint (clarifications Q2,
  Q4).
- A stored result is replaced only when a later win spends fewer turns and zooms (the stars follow from that count, so
  a tie keeps the older result and its trace); practice and replay record nothing.
- Replay controls join the accessible panel of R02-G25-06, with labels and values; announcements of each replay step
  use the shared feedback route.
- Error handling: refusals carry stable reason codes and are shown and announced in words (R02-G25-06); a refused
  restore uses the opening state and is logged. Observability: the number of dropped results and the restore refusal
  reason are kept for diagnostics.
- New tests draw their seeded streams from 5_470 (2_547 is taken by the catalog tests' novelty seed).
- The stored schema examples of earlier schemas for the app registry come with R02-G25-09.
- All texts original; no network, no accounts.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Atomic saves | FR-R02G2507-001 (shared store) |
| Deterministic fixed seeds | FR-R02G2507-005 |
| Schema migration | FR-R02G2507-002 |
| Reconcilable scores | FR-R02G2507-003 |
| Replay | FR-R02G2507-004 |
| Settings | FR-R02G2507-007 |
| Error handling, no Stage One breakage | FR-R02G2507-006 |
| Accessibility | FR-R02G2507-008 |
| Observability | FR-R02G2507-009 |
| User journeys, acceptance tests | User Stories 1 … 3 |
| Deterministic tests | SC-R02G2507-001 … 004 |
| Copyright and originality | Assumptions (all texts original); Negative Requirements (no new art, model or shader) |
| Nonfunctional (bounded restore work, timing, regression) | FR-R02G2507-006; SC-R02G2507-005 |

## Negative Requirements / Excluded scope

- No cloud sync, accounts, leaderboards or network; no purchases or ads; no new art, model or shader; no device run
  before ImplementationLock-100; no availability before X-R02-G25.
