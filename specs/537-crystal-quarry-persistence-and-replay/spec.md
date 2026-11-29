# Feature Specification: R02-G24-07 — Crystal Quarry: persistence and replay

**Feature Branch**: `537-crystal-quarry-persistence-and-replay` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-07 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2407-###,
SC-R02G2407-###, T-R02G2407-###

**Input**: User description: the archived R02-G24-07 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Atomic saves, deterministic fixed seeds, migration and reconcilable scores" for Crystal Quarry (player mechanic:
"Choose fracture paths to reveal a target gem network in rock"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/537-crystal-quarry-persistence-and-replay`; FR-R02G2407-###,
  SC-R02G2407-###, T-R02G2407-###.
- **Packaging (ADR-0009):** experience R02-G24 (`r02-g24.crystal-quarry`, free; a registered candidate since
  R02-G24-03) in `Packages/ExperiencesRound02/CrystalQuarry`; saving to disk is the one app's shared saved-state
  store (one atomic state file per experience, unreadable files quarantined, newer schemas refused); this feature
  defines what Crystal Quarry puts in it. No app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock, the per-round device campaign and its
  prior-round device prerequisites, the "content count 86" milestone figure (the 100 certified levels of R02-G24-02
  stand) and the paths `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore`; entitlement comes from
  the shared purchase controller (tier free). **Device-only items:** a save surviving a real app termination on
  hardware is a D1–D3 observation after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** the saved-state store and migration chain of the experience contract (UA-F05), R02-F14
  (reversible history), R02-F23 (puzzle contract), R02-F24 progression, R02-F26 (accessibility and the shared feedback
  route), and R02-G24-01 … 06 (the kernel, content and witnesses, adapter, gestures and panel in code; the progress,
  modes, tutorial and snapshot schema 2 of R02-G24-05 and the presenter-held sound choice of R02-G24-06 as specified).
- **Model:** feature 527 (Erosion Painter's persistence and replay, as built at R02-G23-07), adapted to the plane
  select and rotate, split, unsplit, lift, unlift and commit actions of a quarry plan and the rise of the lifted pieces,
  keeping its lessons that the saved frontier is restored as saved and that undone actions never enter a trace.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
527's answers (Erosion Painter, as built at R02-G23-07) where the games agree. Facts checked in committed code and
content (read-only, 2026-11-29):

- **Shared store:** `SavedStateStore` (VisualCoreExperience) keeps one `state.json` per experience folder, writes a
  temporary file and then replaces the target, quarantines an unreadable file and reports a newer schema as
  `snapshot.newer-schema`; the engine applies the experience's `MigrationChain` before the core sees the payload.
- **Kernel (feature 531):** `CrystalQuarryPlay` (play and record schema 1) applies `select(plane)`, `rotate`,
  `split(cell)`, `unsplit`, `lift(cell)`, `unlift(cell)` and `commit`; only split and lift spend (1 each) and only they
  are refused `r02-g24.budget`; select, rotate, unsplit and unlift spend nothing and never refund; a select of the
  selected plane is `.action("selected")`; commit ends the level won or failed; undo works in playing and failed, redo
  in playing, a won play is final. The plan is its splits in plan order (a stack: unsplit drops the last) and its lifts
  as a sorted set of piece names (`CrystalQuarryPlan.init` de-duplicates and sorts); a piece is named by its first cell;
  an unsplit is refused (`.action("unsplit lifted")`) while a lifted piece holds a cell of the piece the last split
  divided, so a lift that stays in the plan keeps its piece and name. A record carries the schema, the level seed, its
  index, the kind (the seven actions, undo, redo and the five events), the action and the fingerprints before and
  after; `CrystalQuarryPlay.replay(level:records:)` reproduces every record or throws `.malformed(…)` or the kernel's
  refusal. `CrystalQuarryError` codes: level, action, budget, stage, stale, newer-schema, malformed, generation,
  witness. `CrystalQuarryLevel.budgets` is 1 … 24.
- **Content (feature 532):** `CrystalQuarrySolver` (work bound 50,000 plans judged) turns its moves
  (`CrystalQuarryMove.split(name, plane)`, `.lift(name)`, pieces by name) into play actions with
  `CrystalQuarrySolver.actions(_:_:)`: a `select(plane)` before each split whose plane is not the selected one (the
  level's first plane at first), the splits and lifts in move order (lifts may come before later splits: levels 41 …
  100 mostly), then `commit`. The 100 witnesses `docs/games/crystal-quarry/levels/NNN.witness.json` store those actions
  and the play fingerprints after `begin`, after `dismissTutorial` when the level has the tutorial flag, and after each
  action; so level 1 (tutorial) has 3 actions (`split (2, 0)`, `lift (2, 0)`, `commit`) and 5 fingerprints, and every
  level has actions + 1 + (1 on the tutorial levels 1 … 3) fingerprints (checked on all 100 with Python). The longest
  witness has 7 actions (level 82); 59 selects in all; budgets 8 … 19.
- **Adapter (feature 533, today):** `CrystalQuarryExperienceCore` writes snapshot schema 1 `{"level", "records"}`
  (sorted keys), `MigrationChain(currentVersion: 1)` with no steps, digest `"r02-g24.crystal-quarry.v1"` (level number
  and play fingerprint), refuses a restore as `CrystalQuarryRestoreRefusal` (`damaged`, `levelNumber(n)`,
  `kernel(error)`), restores by replaying the records on a fresh play of the certified level
  (`generated(number:)`, once per process, then `freshPlay(of:)`, begun with its tutorial dismissed); the lift fraction
  (`liftSeconds` 0.5), committedAt, preview, inspected cell, view orbit and quality tier are presentation, never in the
  digest, payload or `==`; the core reads no clock. Feature 535's spec makes it schema 2 `{"level", "mode", "progress",
  "records", "tutorial"}` with a 1 → 2 step and digest `"r02-g24.crystal-quarry.v2"` (level, play fingerprint,
  progress, mode); its stars are 3 when actions spent ≤ the certified length (the witness's splits and lifts), 2 when ≤
  that + 2, else 1, actions spent counting every accepted split and lift record, undone ones included. Feature 536's
  spec keeps the Sound button in the presenter, off by default, "nothing saved before R02-G24-07".
- **Model (feature 527, commits fe4ac1064 … e2859e8bd):** `ErosionPainterReconciliation` (`maxTraceLength` 64,
  `netTrace(_:)`, `verifies(level:result:)`, `reconcile(_:)`), schema 3 `{"level", "mode", "progress", "records",
  "sound", "tutorial"}` with steps 1 → 2 → 3 (`migratedToSchemaThree`: empty trace, `verified` false, sound false),
  digest `"r02-g23.erosion-painter.v3"`, `reconciliationDropped`, `soundOn`, `replay.start [1…100]`, `replay.step`,
  `replay.stop`, `settings.sound [0…1]`, `replayControls`, `replayPosition`, `replayLength`, the codes
  `r02-g23.no-replay`, `r02-g23.replay-end`, `r02-g23.replay`, tests `ErosionPainterReconciliationTests`,
  `ErosionPainterPersistenceTests` (seed 2_527), `ErosionPainterReplayCatalogTests`, `ErosionPainterReplayTests`;
  stored schema examples come with the -09 gate.
- **Seeds:** 2_537 is taken (`CrystalQuarryCatalogTests.noveltySeed`) and 2_535 is feature 535's; 5_370 appears nowhere
  in `Packages` (grep, 2026-11-29).

- Q: What is the snapshot schema 3, how do schemas 1 and 2 migrate, and what is digested? → A: schema 3 is the JSON
  object `{"level", "mode", "progress", "records", "sound", "tutorial"}` with sorted keys: schema 2's fields, the mode
  gaining `{"level": n, "mode": "replay"}`, each result `{"actionsSpent", "level", "stars", "trace", "verified"}`
  (`trace` written only when not empty and `verified` only when true, so an untraced, unverified result keeps its schema
  2 form; the decoder reads both) and the sound choice `"sound"` (always written). `migrations` has the steps 1 → 2
  (feature 535's) and 2 → 3 (every result an empty trace and `verified` false, `"sound"` false); a schema 1 save
  therefore restores with levels 1 … its level open, campaign mode, the tutorial at its first step and sound off. Digest
  domain `"r02-g24.crystal-quarry.v3"`: the level number, the play fingerprint (not the record history, so undo restores
  the digest), the progress with its traces and verified flags, and the mode (their sorted JSON); never the tutorial
  step, the sound choice, the dropped count, the lift fraction or committedAt, the preview, the inspected cell, the
  orbit, the hint level, the quality tier or a time. The sound choice is part of the payload and `==` but not the
  digest, set by `settings.sound [0 … 1]` (1 on, 0 off; whole, `r02-g24.not-whole` otherwise; allowed in every mode,
  replay included), applied by the presenter when the experience opens or the value changes (replacing R02-G24-06's
  presenter-held choice); a reset turns it off. Impact: FR-R02G2407-001, 002, 007; SC-R02G2407-001, 002.
- Q: What trace does a result store, how long may it be, and when is it written or replaced? → A: the winning plan in
  the order played, not the effective records: because select, rotate, unsplit and unlift spend nothing, a play's
  records less undo and redo (527's form) have no bound (a player can switch planes or split and unsplit without end),
  while the plan is bounded by the budget. The trace (`CrystalQuarryReconciliation.winningTrace(_:)`, taking the winning
  play, whose records are read against its level since a split record names the tapped cell, not the piece; on the
  winning play's records) keeps, in the order they were accepted, the splits and lifts still in the final plan — an
  action undone and not redone, a split later taken back by `unsplit` and a lift later taken back by `unlift` are left
  out with their take-backs, and select and rotate records are dropped — each written with its piece's name cell
  (`split(name)`, `lift(name)`), with a `select(plane)` inserted before each split whose plane is not the one then
  selected (from the level's first plane), then the one `commit`. It replays on a fresh play to the same plan, report
  and win (splits form a stack, so each kept split meets the same earlier splits; a kept lift's piece cannot be merged
  by an unsplit), spends exactly the plan's splits and lifts (≤ the actions spent) and, for a play that used only the
  witness's actions, equals the witness's actions, so SC-R02G2407-004 compares fingerprints action by action. Bound: at
  most 64 actions verify (as 527 and the restore-work edge case); an honest trace holds at most 24 splits and lifts (the
  largest budget), at most 24 selects and the commit, 49 in all, and the certified traces at most 7. A campaign or daily
  win records the trace with its result (`verified` true); it replaces a stored result only when it spends fewer actions
  (a tie keeps the older result and trace); practice and replay record nothing; when the shared store saves is
  unchanged. Impact: FR-R02G2407-001, 003; SC-R02G2407-001, 003, 004.
- Q: How are scores reconciled on restore? → A: every result with a non-empty trace or marked verified is checked by
  `CrystalQuarryReconciliation.verifies(level:result:)`: the certified level (`generated(number:)`, once per process,
  its solver bounded at 50,000 plans judged) gets a fresh play with the campaign budget (begun, tutorial dismissed, as
  `freshPlay(of:)`); the trace holds 1 … 64 actions, every action is accepted while the play is playing, the last is
  the only `commit` and the play ends won; the trace equals `winningTrace` of the replayed records (so a rotate, an
  unsplit, an unlift, a select the split does not need or a cell that is not a piece's name never verifies); the
  actions the trace spends are at most `actionsSpent`, and `stars` equals
  the stars rule for `actionsSpent` against the witness's certified length. Anything else is dropped (an edited star,
  actions spent below what the trace spends, a changed step, an illegal, failing, commit-less or overlong trace, a
  verified result with an empty trace, a level that cannot be generated); results without a trace that are not marked
  verified (schema 1 or 2) are kept, unverified (they open levels, cannot be replayed). The frontier is restored as
  saved (dropping never closes a level). `CrystalQuarryReconciliation.reconcile(_:)` returns the kept progress and the
  dropped count, which the adapter exposes as `reconciliationDropped` (not digested, not in `==`, kept for diagnostics)
  and the presenter announces once as `state`: "n saved results could not be checked and were removed." or "1 saved
  result could not be checked and was removed."; the restore refusal's reason is kept and logged. Restore work: at most
  100 replays of at most 64 actions each, no other search. Impact: FR-R02G2407-003, 008, 009; SC-R02G2407-003.
- Q: How does replay work, step by step, and what does a save during a replay restore? → A: one step per trace action
  (a select is its own step, so each step's fingerprint is one witness fingerprint: step i of level k equals the
  witness's fingerprint i + 1, or i + 2 on the tutorial levels 1 … 3). `replay.start [1 … 100]` (whole, otherwise
  `r02-g24.not-whole`) opens mode `replay(level)` with a fresh play of that level (campaign budget, tutorial done,
  presentation at its defaults) when it has a verified result with a trace (`r02-g24.no-replay` otherwise; during a
  replay it restarts it); `replay.step` applies the next trace action (`r02-g24.replay-end` after the last or once the
  play is won; `r02-g24.no-replay` outside replay); `replay.stop` returns to campaign at that level (the frontier when
  it is not open; `r02-g24.no-replay` outside replay). `replayPosition` is the play's select, split, lift and commit
  records (replay never undoes) and `replayLength` the trace's count, shown as "Step p of n". The commit step settles
  the plan and the lifted pieces rise from the parting slate as after any commit (0.5 s after the first frame, at once
  under Reduce Motion); orbit, inspection and preview stay available as presentation, the hint shows nothing. During
  replay every control but `replay.start`, `replay.step`, `replay.stop`, `tutorial.dismiss` and `settings.sound` is
  refused `r02-g24.replay` and nothing is recorded; replay never changes progress and a replayed win claims no stars.
  Texts: "There is no saved solution to replay for this level.", "The replay is over.", "Stop the replay first."; a
  step is announced and felt like the action it applies. A save in replay restores the replay only when its select,
  split, lift and commit records are exactly the first actions of that level's verified trace, in order, with no
  rotate, unsplit, unlift, undo or redo, and its mode names its level; otherwise it is refused `damaged` and the opening
  state is used. A restored replay whose result was dropped or is unverified returns to campaign at that level (the
  frontier when it is not open). Impact: FR-R02G2407-004, 006, 008; SC-R02G2407-004, 006.
- Q: How are saves kept safe, what is refused, which existing tests change and how is it tested? → A: the shared store
  saves atomically (temporary file, then replace; unreadable files quarantined) and refuses schema 4 or newer
  (`snapshot.newer-schema`); the core refuses as `CrystalQuarryRestoreRefusal`: `damaged` (not the schema's JSON, a
  frontier or won level outside 1 … 100, stars outside 1 … 3, actions below 1, an unknown mode or tutorial step, a daily
  or replay mode naming another level, a replay save not on its trace), `levelNumber(n)`, `kernel(error)` (a record
  trace the kernel refuses); a refused restore uses the opening state and its reason is logged. Seeds: the opening
  level (seed mod 100 + 1), the certified catalog, the date given to `mode.daily` and the recorded actions; no clock or
  random source. Existing tests change only where this feature changes them, in place and named in the tasks: the
  schema version 3 and the newer-schema literals and digest domain v3 (`CrystalQuarryExperienceCoreTests`,
  `CrystalQuarryProgressionCoreTests`, `CrystalQuarryViewOrbitTests`, `CrystalQuarryExperienceIdentityTests`), the
  declared controls (four new: `replay.start`, `replay.step`, `replay.stop`, `settings.sound`; the scenario manifest,
  `CrystalQuarryGestureControllerTests`, `CrystalQuarryGestureWiringTests`, `CrystalQuarryAccessibilityTests`) and
  R02-G24-06's presenter-held sound choice. New host tests (deterministic SplitMix64 streams from seed 5_370 + group,
  explicit types, plain loops, each under 10 s asserted locally only): `CrystalQuarryReconciliationTests`
  (`winningTrace` with undo, redo, unsplit, unlift, select and rotate; every edit kind dropped),
  `CrystalQuarryPersistenceTests` (500 reachable states round-trip with equal digests, sound on and off; 100 schema 1
  and 100 schema 2 payloads migrate; 200 saves with honest and edited results, frontier unchanged; damaged and newer
  payloads), `CrystalQuarryReplayCatalogTests` (the 100 witness plays' traces equal the witness actions and replay with
  its fingerprints) and on the iOS 27 simulator `CrystalQuarryReplayTests` (SC-R02G2407-006). Reference regression 7 of
  7 in two chunks. {device}: a save survives a real app termination on D1, D2 and D3 after ImplementationLock-100.
  Impact: FR-R02G2407-001, 005, 006, 009; SC-R02G2407-002, 005, 006, 007.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Progress is never lost or corrupted (Priority: P1) 🎯

A player who closes the app mid-level or after winning finds the same level, selected plane, splits, lifted pieces,
actions left, mode, stars and open levels when they return; a damaged or interrupted save never loses earlier progress
silently.

**Why this priority**: lost progress is the fastest way to lose a player.

**Independent Test**: any reachable state survives a save and restore exactly (equal digest); a damaged payload is
refused with a named reason and the earlier state stays.

**Acceptance Scenarios**:

1. **Given** a state with progress, a mode and a changed plan, **When** it is saved and restored, **Then** the
   restored state has the same digest, progress, mode, tutorial step and sound choice, and a committed play shows its
   lifted pieces risen.
2. **Given** a save from schema 1 or schema 2, **When** it is restored, **Then** it migrates without losing progress
   and the sound choice is off.
3. **Given** a payload that is not valid JSON of its schema, **When** it is restored, **Then** it is refused as damaged
   and the opening state is used.

### User Story 2 - Scores that can be checked (Priority: P1)

Every recorded result (least actions spent and stars) carries the winning actions that earned it; on restore each
result is replayed on its certified level and kept only if the replay wins within the recorded actions spent and the
stars match, so an edited save cannot claim scores it did not earn.

**Why this priority**: the source requires reconcilable scores.

**Independent Test**: honest saves restore every result; edited results (stars, actions spent, trace) are dropped and
counted.

**Acceptance Scenarios**:

1. **Given** a campaign win of a level with one undone split, **When** the state is saved and restored, **Then** the
   result is kept, verified, with a trace that leaves the undone split out.
2. **Given** a saved result whose stars were raised, **When** it is restored, **Then** it is dropped, the dropped count
   is 1, the other results are kept and the frontier is unchanged.

### User Story 3 - Watch a winning replay (Priority: P2)

A player can watch the best solution they found for any solved level replayed action by action — each plane choice,
split and lift, then the commit and the rise of the lifted pieces from the parting slate — and orbit the view or
inspect a cell at any step, without changing their progress.

**Why this priority**: replay makes the saved scores visible and shows how each cut exposed the gem constellation.

**Independent Test**: replay of a stored trace reproduces the same fingerprints action by action and ends won; play
actions other than stepping, stopping and the sound setting are refused during replay.

**Acceptance Scenarios**:

1. **Given** a verified result for level k, **When** the player starts its replay and steps to the end, **Then** each
   step's play fingerprint equals the recorded one, the replay ends won and the progress is unchanged.
2. **Given** a replay in progress, **When** the player asks for a split, **Then** it is refused with `r02-g24.replay`
   and announced as "Stop the replay first."
3. **Given** a level without a verified result, **When** the player starts a replay, **Then** it is refused with
   `r02-g24.no-replay`.

### Edge Cases

- **Interrupted write:** the shared store writes atomically, so either the earlier or the new state is read.
- **Damaged, edited or newer saves:** a damaged payload or a newer schema is refused with a named reason and the opening
  state is used; an edited result is dropped and counted while the rest is kept.
- **Old saves without traces (schema 1 or 2):** results are kept but marked unverified; they still open levels but
  cannot be replayed.
- **Undone and taken-back actions:** a stored trace holds only effective actions of the winning play in order, then the
  commit, so replay never needs an undo; the actions spent still count undone splits and lifts and those taken back by
  unsplit or unlift (nothing refunds an action), so they are at least the actions the trace spends.
- **A save taken during a replay:** it restores the replay only when its records are exactly the first actions of that
  level's verified trace; otherwise the payload is refused as damaged and the opening state is used.
- **A replay whose result was dropped on restore:** it returns to campaign at that level, or the frontier when that
  level is not open.
- **Practice wins:** practice records nothing, so reconciliation always replays with the campaign budget; daily wins
  follow campaign rules and are reconciled the same way.
- **Presentation values** (the lift fraction and its rise, the preview, the inspected cell, the view orbit, the hint
  level, the quality tier): not saved, so a restored state shows the defaults, a committed play settled with its
  lifted pieces risen.
- **Restore work:** at most 100 results, each a replay of at most 64 actions on a certified level generated once per
  process (the first use of a level in a process certifies it, its solver bounded at 50,000 plans judged; later
  restores in the process reuse it); no other search runs during a restore.
- **Deterministic seeds:** the opening level, the daily level and every certified level come from fixed seeds and dates,
  so the same save replays identically on every device.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2407-001**: The experience state (level, records, progress with traces, mode, tutorial step, sound choice)
  MUST be a versioned snapshot (schema 3) that the shared store saves atomically, restoring to an identical digest.
- **FR-R02G2407-002**: Migration MUST bring schema 1 and schema 2 saves to schema 3 without losing progress; results
  without a trace are kept as unverified.
- **FR-R02G2407-003**: Each campaign or daily win MUST store the winning actions of the best result; on restore every
  result with a trace or marked verified MUST be replayed on its certified level and dropped unless it wins spending at
  most its recorded actions and its stars match the stars rule for those actions; the frontier is restored as saved and
  the number of dropped results MUST be reported.
- **FR-R02G2407-004**: A replay mode MUST play a stored trace action by action from a fresh level without changing
  progress, showing the plan and, after the commit, the rise of the lifted pieces after each step, keeping the view
  orbit and cell inspection available, and refusing other play actions with a named reason.
- **FR-R02G2407-005**: All randomness MUST derive from fixed seeds or the given calendar date; no clock or random source
  is read by the state.
- **FR-R02G2407-006**: Invalid requests MUST be refused with stable reason codes (`r02-g24.no-replay`,
  `r02-g24.replay-end`, `r02-g24.replay` and the existing codes, `r02-g24.not-whole` among them for the new controls'
  values); existing tests pass apart from the named assertions this feature changes; new public names are documented;
  the reference regression passes.
- **FR-R02G2407-007**: The player's settings MUST persist: the sound choice (the game's only setting of its own) is part
  of the snapshot (not the digest), changed by a settings control and applied when the experience opens; migrated saves
  default it to off.
- **FR-R02G2407-008**: The replay controls (Replay for a level with a verified result, Step, Stop) and the replay
  position MUST appear in the control panel with accessibility labels, values and identifiers; replay refusals and the
  dropped-result count MUST be shown and announced in words through the shared feedback route.
- **FR-R02G2407-009**: The number of dropped results and the reason of a refused restore MUST be kept for diagnostics,
  and refused replay actions MUST be logged by reason code as the presenter logs other refusals.

### Key Entities

- **Result**: level, least actions spent (undone and taken-back splits and lifts included), stars, the winning
  effective actions (trace: plane selections, splits and lifts, then the commit), verified or not.
- **Snapshot schema 3**: level, mode (campaign, practice, daily or replay with its level), progress (results with
  traces, the frontier), records, sound choice, tutorial step.
- **Replay**: the level, the trace and the position in it (the trace actions applied).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2407-001**: 500 seeded reachable states round-trip through the snapshot with equal digests; the sound choice
  (on and off) survives the round trip and changes no digest.
- **SC-R02G2407-002**: Schema 1 and 2 payloads for 100 seeded states migrate and restore with progress kept and the
  sound choice off.
- **SC-R02G2407-003**: For 200 seeded saves, every honest result survives restore and every edited result (stars,
  actions spent below what the trace spends, a trace step, an illegal, failing, commit-less or overlong trace) is
  dropped and counted; the frontier never changes.
- **SC-R02G2407-004**: Every stored trace of the 100 certified levels (won through the adapter with the certified
  actions and the commit) replays to a win with the fingerprints of its witness file; replay never changes progress.
- **SC-R02G2407-005**: Existing tests pass apart from the named assertions this feature changes; each new test finishes
  under 10 s on the host (asserted locally only, never on CI); the reference regression passes 7 of 7.
- **SC-R02G2407-006**: Through the experience port on the iOS 27 simulator, a replay reproduces the fingerprints action
  by action and ends won, other actions are refused during replay, the dropped count is announced exactly once, and a
  restored sound choice is applied when the experience opens.
- **SC-R02G2407-007** {device}: after ImplementationLock-100, a save survives a real app termination on D1, D2 and D3.

## Assumptions

- The shared saved-state store (atomic write, quarantine of unreadable files, newer-schema refusal) is reused unchanged.
- R02-G24-05 (snapshot schema 2 with progress, mode and tutorial step; digest domain `r02-g24.crystal-quarry.v2`) and
  R02-G24-06 (the presenter-held sound choice, "saved from R02-G24-07") are implemented before this feature's
  implementation; today's adapter writes schema 1 `{level, records}` and digests `r02-g24.crystal-quarry.v1`.
- Replay controls join the accessible panel of R02-G24-06, with labels and values; announcements of each replay step
  use the shared feedback route.
- Error handling: refusals carry stable reason codes and are shown and announced in words (R02-G24-06); a refused
  restore uses the opening state and is logged. Observability: the number of dropped results and the restore refusal
  reason are kept for diagnostics.
- The stored schema examples of earlier schemas for the app registry come with R02-G24-09.
- All texts original; no network, no accounts.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Atomic saves | FR-R02G2407-001 (shared store) |
| Deterministic fixed seeds | FR-R02G2407-005 |
| Schema migration | FR-R02G2407-002 |
| Reconcilable scores | FR-R02G2407-003 |
| Replay | FR-R02G2407-004 |
| Settings | FR-R02G2407-007 |
| Error handling, no Stage One breakage | FR-R02G2407-006 |
| Accessibility | FR-R02G2407-008 |
| Observability | FR-R02G2407-009 |
| User journeys, acceptance tests | User Stories 1 … 3 |
| Deterministic tests | SC-R02G2407-001 … 004 |
| Copyright and originality | Assumptions (all texts original); Negative Requirements (no new art, model or shader) |
| Nonfunctional (bounded restore work, timing, regression) | FR-R02G2407-006; SC-R02G2407-005 |

## Negative Requirements / Excluded scope

- No cloud sync, accounts, leaderboards or network; no purchases or ads; no new art, model or shader; no device run
  before ImplementationLock-100; no availability before X-R02-G24.
