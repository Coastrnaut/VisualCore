# Feature Specification: R02-G25-05 — Starlight Surveyors: progression and player teaching

**Feature Branch**: `545-starlight-surveyors-progression-and-player-teaching` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Draft

**Ledger gate**: R02-G25-05 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2505-###,
SC-R02G2505-###, T-R02G2505-###

**Input**: User description: the archived R02-G25-05 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Provide tutorial hints, pacing, goals and meaningful premium content" for Starlight Surveyors (player mechanic:
"Rotate a 3D observatory until starlight aligns through viewports"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/545-starlight-surveyors-progression-and-player-teaching`; FR-R02G2505-###,
  SC-R02G2505-###, T-R02G2505-###.
- **Packaging (ADR-0009):** teaching and progression live in the experience `r02-g25.starlight-surveyors` (a
  registered candidate since R02-G25-03) inside the one app. No app target, bundle identifier, XcodeGen scheme or store
  listing; entitlement comes from the shared purchase controller.
- **Superseded parts of the source prompt:** price, "no IAP" and "meaningful premium content": Starlight Surveyors is
  free (catalog tier `free`), so every level is playable without payment; the Round 2 lock and the per-round device
  campaign; "content count 82" is a milestone figure (the 100 certified levels of R02-G25-02 stand); the paths
  `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore` (the experience lives in
  `Packages/ExperiencesRound02/StarlightSurveyors`). **Device-only items:** none beyond the device campaign after
  ImplementationLock-100 (any device check is a `{device}` task). **Owner-only items:** none.
- **Shared features used:** R02-F23 (puzzle contract: hints, failure explanation), R02-F24 (progression, difficulty
  bands), R02-F26 (accessible text), and the kernel, content, adapter, renderer and gestures of R02-G25-01 … 04.
- **Model:** feature 535 (Crystal Quarry's progression and teaching, as implemented in `CrystalQuarryHints`,
  `CrystalQuarryProgress` and the schema-2 `CrystalQuarryExperienceCore`): hints from the current state with the
  certified plan first and a bounded search second, a state-derived tutorial, failure text in the kernel's words,
  progress and stars against the certified action count, daily and practice modes and the snapshot migration 1 → 2.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1) 🎯

On the first levels a new player sees one short instruction at a time — aim the observatory by turning a gimbal or
changing the zoom and watch where each required star lands against its lens, lock the pose for the checkpoint when
every required star sits inside its lens, then commit — each advancing when done, and can dismiss them.

**Why this priority**: aiming a three-gimbal observatory, holding a pose per checkpoint and having every checkpoint
judged only at the commit is unfamiliar; without teaching the first levels are guesswork.

**Independent Test**: scripted players following each instruction on the tutorial levels win.

**Acceptance Scenarios**:

1. **Given** level 1 has just opened, **When** the player follows each instruction in turn, **Then** each instruction
   advances only after its action is accepted and the level ends won.
2. **Given** an instruction is shown, **When** the player dismisses the tutorial, **Then** no further instruction is
   shown in that opening and play continues unchanged.
3. **Given** the tutorial is at `lock`, **When** the player undoes the last action, **Then** the instruction stays at
   `lock`.
4. **Given** the tutorial is at `commit`, **When** the player unlocks the last checkpoint, **Then** the instruction
   stays at `commit`.

### User Story 2 - A hint when stuck (Priority: P1)

A stuck player asks for a hint and gets progressively more specific help — which kind of step (turn a gimbal, change
the zoom or lock the checkpoint), then which gimbal and direction, zoom direction or checkpoint, then the exact step
with the angle or zoom it reaches — so that the level can still be won within the actions left.

**Why this priority**: predicting how a turn of one gimbal moves every projected star at once (the basis
R = Rz·Ry·Rx) against several lenses, the near depth, the viewport edges and bright-star glare is hard to do in the
head; a hint keeps the player moving.

**Independent Test**: on every certified level, following exact hints from the start wins within the budget.

**Acceptance Scenarios**:

1. **Given** any certified level at its start, **When** the player follows exact hints only and then commits,
   **Then** the level is won with the certified number of turns and zooms.
2. **Given** a state from which no win was found in the actions left, **When** a hint is asked, **Then** it says so and
   suggests undo, unlock or retry.
3. **Given** every checkpoint is locked and the alignment wins, **When** a hint is asked, **Then** it says to commit.
4. **Given** a hint at level 2, **When** the player makes any change, **Then** the next hint request starts at level 1.

### User Story 3 - Understand a failure (Priority: P1)

After a commit that left a required star behind the near depth or off the viewport, a required star outside its lens,
a bright star glaring through a lens or a checkpoint unlocked, the player is told exactly what went wrong — which
checkpoint, star, lens or edge, the depth against the near depth, the overshoot or the residual against the allowed
one — and offered undo or a retry.

**Why this priority**: the commit judges every locked pose at once; without words the player cannot see which
checkpoint to change.

**Independent Test**: every failure explanation names the true checkpoint, star, lens, edge and measured values.

**Acceptance Scenarios**:

1. **Given** a commit that fails `aperture`, **When** the result is shown, **Then** the text names the checkpoint, the
   star, the lens, the residual and the allowed residual, and offers undo or retry.
2. **Given** a commit that fails `glare`, **When** the result is shown, **Then** the text names the checkpoint, the
   bright star and the lens it glares through.
3. **Given** a commit with a checkpoint not locked, **When** the result is shown, **Then** the text names the first
   checkpoint not locked and how many of the checkpoints are locked.

### User Story 4 - Progress, daily and practice (Priority: P2)

Levels open in order; each records its best result and stars against the certified action count; a daily level comes
from the date; practice relaxes the budget without affecting progress.

**Why this priority**: pacing across 100 levels in five bands and a reason to return.

**Independent Test**: scripted progress through 100 levels obeys the unlock, star, daily and practice rules.

**Acceptance Scenarios**:

1. **Given** only level 1 open, **When** level 3 is selected, **Then** it is refused `r02-g25.locked` and nothing
   changes.
2. **Given** a campaign win of level k in the certified count, **Then** level k records 3 stars and level k + 1 opens.
3. **Given** `mode.daily [2027, 2, 29]`, **Then** it is refused `r02-g25.date`.
4. **Given** a practice win, **Then** no stars are recorded and no level opens.
5. **Given** a schema-1 snapshot of level 7, **When** it is restored, **Then** levels 1 … 7 are open, nothing is won,
   the mode is campaign and the play replays exactly.

### Edge Cases

- **A hint after the level is won or failed:** a won level has no hint; a failed one suggests undo or retry.
- **A hint when the alignment already wins:** every checkpoint locked and the judge finding no failure; it says to
  commit.
- **A hint off the certified plan's way:** a pose and lock list that is not the one after a prefix of the certified
  moves falls to the bounded search; the actions spent are not compared, only the actions left against the certified
  turns and zooms still to do.
- **A hint with a failing lock:** a checkpoint already locked at a pose where it does not pass can never pass again
  without an unlock; the search never suggests an unlock, so the stuck text says to undo or unlock, or retry.
- **A hint with every checkpoint locked but the alignment failing:** no move is left (the lock is gone and turns do not
  change locked poses); the stuck text results.
- **A hint with no action left:** the search depth is 0, so only a lock that passes, the commit or the stuck text can
  result.
- **A hint search that would run long:** bounded by counted work (a stated number of states settled); it never stalls
  a frame.
- **A refused step (a fixed gimbal, gimbal y beyond ±85°, no wider or narrower zoom, every checkpoint locked, no action
  left):** never suggested (only the puzzle contract's legal moves are tried).
- **Levels whose certified plan uses no zoom** (26 catalog levels): hints suggest turns and locks only; the tutorial,
  where shown, still advances on a turn.
- **A first action that is a lock** (the start pose passing the first checkpoint): the tutorial moves from `aim`
  straight to `commit`.
- **A locked level, no next open level or an impossible date:** refused with a named reason (`r02-g25.locked`,
  `r02-g25.date`) and nothing changes.
- **Practice and daily results:** never open levels; practice never awards stars.
- **A daily level still locked in the campaign:** playable as the daily level without opening it.
- **Tutorial in practice or daily mode:** shown on the tutorial levels in every mode, with the same steps.
- **An older saved state without progress:** restored with levels 1 … its level open and campaign mode.
- **Level 100 won in the campaign:** no further level opens and `level.next` from level 100 is refused
  `r02-g25.locked` (the adapter's wrap from 100 to 1 ends); every open level stays selectable with `level.select`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2505-001**: Levels with a tutorial MUST show one instruction at a time, derived from the current state, that
  advances when the player performs it (an accepted turn, zoom or lock; unlock, undo and redo never advance it, a redo
  only by ending the level), never moves back and can be dismissed; instructions never block or perform actions.
- **FR-R02G2505-002**: A hint MUST be available in three progressive levels, computed from the current state — the
  certified plan's next step while the play is on its way, otherwise a bounded search — so that following the exact
  hints from the start of every certified level, then committing, wins within its budget; a suggested step is the next
  play action (a turn of one gimbal by one step, a zoom to the neighbouring setting or a lock); from a state where no
  win is found it says so and suggests undo, unlock or retry. A hint never changes the state, is unlimited, does not
  affect stars and returns to its first level after any change of the play.
- **FR-R02G2505-003**: A failure MUST be explained in accessible text in the kernel's words (`failureDescription`)
  naming its cause (depth: the checkpoint, the star, its depth and the near depth; edge: the checkpoint, the star, the
  edge and the overshoot; aperture: the checkpoint, the star, the lens, the residual and the allowed residual; glare:
  the checkpoint, the bright star, the lens, the residual and the limit; unfinished: the first checkpoint not locked
  and the count locked), with undo and retry offered.
- **FR-R02G2505-004**: Progress MUST follow defined rules: the first level open, a campaign win opens the next, the five
  difficulty bands of 20 shown, a goal (the certified plan length: 3, 4, 5, 6 or 7 turns and zooms by band) and a
  result (1 … 3 stars by turns and zooms spent) per level, the best result kept.
- **FR-R02G2505-005**: A daily level MUST be a deterministic function of the local calendar date with a stated
  multiplier; a practice mode MUST raise the budget to a stated value without affecting progress.
- **FR-R02G2505-006**: All 100 levels MUST be playable without payment, advertising, accounts or network.
- **FR-R02G2505-007**: Progress, the mode and the tutorial step MUST be part of the experience snapshot, schema 2, with
  a migration from schema 1; progress and the mode are digested (domain v2), the tutorial step and every presentation
  value (crystal fraction, preview, grabbed ring, inspected target, orbit, hint level, quality tier) are not; refusals
  carry named reason codes (`r02-g25.locked`, `r02-g25.date`, `r02-g25.not-whole`, `r02-g25.step`, the kernel's
  codes); new public names are documented; the reference regression passes.
- **FR-R02G2505-008**: The tutorial instruction, the hint and the failure explanation MUST appear as wrapping text in
  the control panel on iPhone and iPad, never over the instrument, with a labelled hint button, mode buttons and a list
  of open levels with their bands and stars as buttons, each with an accessibility label, value and identifier;
  nothing relies on colour or glow alone.
- **FR-R02G2505-009**: Hints, tutorial steps, stars, the daily level and the migration MUST be deterministic, integer
  only and free of any clock or random source; the hint search's work MUST be counted and bounded, never timed.
- **FR-R02G2505-010**: Refused progression actions MUST be logged by reason code as the presenter already logs
  refusals, and the panel MUST say why in words.

### Key Entities

- **Tutorial step**: `aim`, `lock`, `commit`, `done`; the instruction for the current state and its order.
- **Hint**: level 1 … 3, the suggested step (a turn of a gimbal up or down, a zoom out or in, a lock of the next
  checkpoint), or the commit, the stuck text or the undo-or-retry advice.
- **Failure explanation**: the cause (depth, edge, aperture, glare, unfinished; codes viewport, aperture, glare,
  unfinished) with the checkpoint, star, lens, edge and measured values, as text.
- **Progress**: won levels with best turns and zooms spent and stars, the open frontier; the mode (campaign, practice,
  daily).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2505-001**: On the tutorial levels, scripted players following each instruction win, and every instruction
  matches the state it was shown in.
- **SC-R02G2505-002**: For all 100 certified levels, following exact hints from the start and then committing wins
  with the certified number of turns and zooms; for 200 seeded reachable states every exact hint is an action the
  rules accept (or the stuck text only where an independent brute force finds no win in the search depth), and every
  hint computation stays within its stated work bound.
- **SC-R02G2505-003**: Every failure explanation in 500 seeded failures, covering all five failure shapes (depth, edge,
  aperture, glare, unfinished), names the true checkpoint, star, lens, edge and measured values.
- **SC-R02G2505-004**: Scripted progress through 100 levels obeys the unlock, star, daily and practice rules; the daily
  level for every date 2026-01-01 … 2036-12-31 lies in 1 … 100 and is stable, and every 100 consecutive days visit each
  level exactly once.
- **SC-R02G2505-005**: A schema-1 snapshot of every level 1 … 100 restores under schema 2 by the migration rules; a
  schema-2 round trip reproduces the digest; every malformed payload is refused.
- **SC-R02G2505-006**: Existing tests pass, apart from the named assertions this feature changes; the reference
  regression passes 7 of 7; each new test finishes under 10 s on the host (asserted locally only, never on CI).

## Assumptions

Facts checked in code and content (read-only, 2026-11-29):

- **Kernel (feature 541):** a play holds the pose (gimbals x, y, z in 5° steps, x and z wrapping modulo 72, y inside
  ±17, and the zoom in quarters from the level's list), the locked poses in lock order and the actions spent;
  `turn(axis, step)` and `zoom(step)` spend 1 action each and are the only actions refused `r02-g25.budget`; `lock`
  (refused with every checkpoint locked), `unlock` (refused with none locked) and `commit` spend nothing; the commit
  ends the level, won when the report wins, else failed with the judge's first failure `depth`, `edge` (code
  `viewport`), `aperture`, `glare` or `unfinished`; undo works in playing and failed (it takes the commit back), redo
  in playing, a won play is final; the level gives words for stars, lenses, pairs, failures and progress
  (`starDescription`, `lensDescription`, `pairDescription`, `failureDescription` — "checkpoint 2: star 3 outside lens
  2, residual 5/16 of 1/64 allowed" —, `progressDescription`), gimbals as "gimbal x", angles by
  `StarlightSurveyorsPose.degrees` with a true minus sign ("−15°") and zooms by `zoomWords` ("2.5×"); the budget range
  is 1 … 24 (`StarlightSurveyorsLevel.budgets`).
- **Puzzle and content (features 541, 542):** `StarlightSurveyorsPuzzle.moves(in:)` lists at most 9 legal moves in a
  fixed order (turn x −1, x +1, y −1, y +1, z −1, z +1, zoom −1, zoom +1, lock), never unlock or the commit; the solver
  (`StarlightSurveyorsSolver`, breadth-first over (pose, checkpoints locked), a lock taken only when the next checkpoint
  passes, work bound 486,031) gives each level a minimal plan. The 100 stored witnesses
  (`docs/games/starlight-surveyors/levels/NNN.witness.json`, read 2026-11-29): certified lengths exactly 3, 4, 5, 6 and
  7 turns and zooms by band; budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17 and 16 … 19 by band, at least 5 above the
  certified length; 1 … 4 checkpoints, 2 or 3 turnable gimbals and 2 … 5 zoom settings per level; every level has a
  bright star; levels 1 … 3 carry the tutorial flag (level 1: turn x +1, turn z −1, zoom −1, lock; level 2: turn y +1,
  turn z −1, lock, zoom −1, lock; level 3: turn y −1 three times, lock); 26 certified plans use no zoom; the largest
  solver work is 3,234 (level 92).
- **Adapter and presentation (features 543, 544):** `StarlightSurveyorsExperienceCore` prepares level (seed mod 100) +
  1, begun with its kernel tutorial dismissed, declares `gimbal.turn`, `zoom.step`, `checkpoint.lock`,
  `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo` and `level.next` (100 wraps to 1;
  `StarlightSurveyorsScenarios.nextLevel(after:)` likewise), refuses non-whole values `r02-g25.not-whole` and steps of
  0 `r02-g25.step`, digests `"r02-g25.starlight-surveyors.v1"` (level number and play fingerprint) and snapshots
  `{level, records}` as schema 1 (restore refusals `.damaged`, `.levelNumber`, `.kernel`); the presenter shows one
  fixed sentence (`StarlightSurveyorsPresenter.tutorial`) on tutorial levels and logs refusals with their bare reason
  code; the core reads no clock.
- **Daily multipliers in use** (grep of `dailyMultiplier` in `Packages`, 2026-11-29): 3, 7, 11, 13, 17, 19, 23, 29,
  31, 37, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89 and 97 (with 41 and 43 elsewhere): every prime below 100 coprime with
  100 is taken. Seed 2_545 appears nowhere in `Packages`.

Choices made in this draft (to confirm or change in `/speckit-clarify`):

- **Hints.** A won play (or `result` after a win) and a play in loading, tutorial or paused have no hint; a failed
  play's hint is "Undo the last action or retry the level." While playing: (a) when the report wins (every checkpoint
  locked, no failure) the hint is "Every checkpoint is locked and every required star lies inside its lens: commit the
  alignment"; (b) otherwise, when the pose and the locked poses equal those after the first k of the certified
  witness's m moves (k = 0 … m − 1; turns, zooms and locks applied with `StarlightSurveyorsPuzzle.apply`; the positions
  along a minimal plan are distinct, so k is unique) and the actions left cover the turns and zooms among moves
  k + 1 … m, the suggested step is witness move k + 1, so exact hints from a level's start replay the witness with no
  search; (c) otherwise a bounded breadth-first search from the current pose and lock count on the solver's rules (a
  lock only when the next checkpoint passes, turns and zooms in the contract's order, never unlock) looks for a state
  with every checkpoint locked within min(actions left, 8) turns and zooms; when a checkpoint already locked does not
  pass at its locked pose (`StarlightSurveyorsSolver.passes`) no completion can win; work = states settled, bounded at
  15,000 (above 2,737 × 5 = 13,685: at most 2,737 poses within 8 turns and zooms with three turnable gimbals and the
  zoom inside a 5-setting list, times at most 5 lock counts with at most 4 checkpoints); the first move of the first
  winning state found gives the step; when none is found or the bound would be exceeded the hint is "No way to win was
  found in the actions left: undo or unlock, or retry the level." Level 1 names the kind ("Turn a gimbal", "Change the
  zoom", "Lock the checkpoint"); level 2 adds which ("Turn gimbal y down", "Zoom out" or "Zoom in", "Lock checkpoint
  2"); level 3 the exact step with the level's words ("Turn gimbal y down to −15°", "Zoom out to 2×", "Lock checkpoint
  2 at x 30°, y −15°, z 0°, zoom 2.5×"). Depth 8 lets one wrong step be turned back with a 7-move plan still ahead.
- **Tutorial.** On the levels with a tutorial flag (1 … 3), in every mode, three instructions: (1) `aim` — "Aim the
  observatory: turn a gimbal (Turn X, Y or Z, or drag a ring) or change the zoom (Zoom or pinch); the preview shows
  where each required star lands against its lens" — it advances on the first accepted turn, zoom or lock; (2) `lock`
  — "When every required star of the checkpoint sits inside its lens, press Lock to keep that pose; Unlock takes the
  last lock back — a hint shows what to do next" — it advances once a lock has been accepted in this opening (undone
  ones included) or the level ends; (3) `commit` — "With every checkpoint locked, press Commit. A star behind the near
  depth or off the viewport, a star outside its lens, a bright star glaring through a lens or an unlocked checkpoint
  fails it: undo and try another pose" — until the level ends. After an accepted action the step advances as far as
  these rules allow (a first lock goes from `aim` to `commit`); any step goes to `done` when the level ends;
  `tutorial.dismiss` ends it for that opening. The step text replaces `StarlightSurveyorsPresenter.tutorial`. Scripted
  witness plays of levels 1 … 3 go aim → lock → commit → done.
- **Failures.** The level's `failureDescription`, its first letter capitalised, then ". " and "Undo the last action or
  retry the level." (depth — "Checkpoint 1: star 5 depth 12, not beyond near depth 16. …"; edge, aperture and glare as
  the kernel words them; unfinished — "Checkpoint 3 not locked: 2 of 3 locked. …").
- **Goals and stars.** Turns and zooms spent for stars count every accepted turn and zoom record of the play, undone
  ones included (lock, unlock, commit, undo and redo records never count): 3 stars when at most the certified length,
  2 when at most that + 2, else 1 (2 stars always fit, as every budget is at least 5 above the length). Per level the
  best (least) count of a won campaign or daily play and its stars; a better result replaces a worse one, never the
  reverse; bands shown as "Band b of 5" with the goal ("Win in at most k turns and zooms for 3 stars") and the best
  result ("Best: s of 3 stars" or "Best: not won yet").
- **Daily and practice.** The daily level is (days from 2026-01-01 to the given calendar date × 9) mod 100 + 1,
  negative day counts wrapped into 0 … 99, on the proleptic Gregorian calendar in integer arithmetic (9 is coprime
  with 100 and differs mod 100 from every multiplier in use); known values: 2026-01-01 → 1, 2026-01-02 → 10,
  2026-11-29 → 89, 2027-01-01 → 86, 2025-12-31 → 92, 2028-02-29 → 2, 2036-12-31 → 54. The date reaches the core as
  `mode.daily [year, month, day]` (years 1 … 9999; an impossible date refused `r02-g25.date`); daily play follows
  campaign rules but opens no level. `mode.practice` replays the current level fresh with the budget raised to 24
  (`StarlightSurveyorsLevel.budgets.upperBound`) on a copy of the level and never awards stars or opens levels.
  `mode.campaign` returns the current level fresh in campaign mode (the frontier level when the current one is not
  open). Choosing a level or a mode starts a fresh play (records dropped, presentation state at its defaults, the
  tutorial at its first step on levels 1 … 3).
- **Locks, schema and errors.** Level 1 is open; a campaign win (an accepted `alignment.commit` or redo reaching `won`)
  opens the next level (up to 100); locked means not yet unlocked, never paid for. `level.select [1 … 100]` opens an
  open level fresh in campaign mode and refuses others `r02-g25.locked`; `level.next` moves to the next open level and
  is refused `r02-g25.locked` when there is none; a fresh opening of level N has levels 1 … N open and nothing won.
  Digest domain `"r02-g25.starlight-surveyors.v2"` (level number, play fingerprint, progress, mode); snapshot schema 2
  `{"level", "mode", "progress", "records", "tutorial"}` (sorted keys; the mode `{"mode": "campaign" | "practice"}` or
  `{"level": n, "mode": "daily"}`) with a migration from schema 1: no won levels, levels 1 … the restored level open,
  campaign mode, the tutorial at its first step (`aim` on levels 1 … 3, else `done`), the records replayed exactly; a
  damaged payload, a level or frontier outside 1 … 100, a result with stars outside 1 … 3 or a count below 1, an
  unknown mode or tutorial step or a daily mode naming another level throws `.damaged`, a level outside 1 … 100
  `.levelNumber`, a trace the kernel refuses `.kernel`; a newer envelope is refused by the engine. New controls:
  `level.select [n]`, `mode.campaign`, `mode.practice`, `mode.daily [year, month, day]`, `tutorial.dismiss` (8 → 13
  declared controls); the hint level is presentation (held by the presenter, its search off the main actor with a
  generation counter so a stale search never owns the hint).
- **Tests.** Host, deterministic, `SeededRandom`, explicit types and plain loops, each under 10 s asserted locally
  only: exact hints on all 100 levels; 200 seeded reachable states (seed 2_545 + group, 8 × 25: 0 … 4 random legal
  actions, unlocks included, from a random certified opening, sometimes one undone) against an independent brute
  force; 500 seeded failures (seed 2_545 + 100 + quarter, 4 × 125) covering depth, edge, aperture, glare and
  unfinished — depth and edge failures aimed with long turns, in practice mode where the campaign budget is too small;
  the tutorial on levels 1 … 3 and 500 seeded step walks never moving back; the star edges; a 100-level progress
  script; every date 2026-01-01 … 2036-12-31 against an independent day count; a schema-1 snapshot of every level
  from the stored witnesses, schema-2 round trips and every malformed payload. The existing tests that may change are
  only those naming the digest domain, the snapshot schema, the declared controls (and the scenario manifest's control
  list), `level.next`'s wrap and the single tutorial sentence.

Other assumptions:

- Saving progress to disk is R02-G25-07; announcements, haptics and sound are R02-G25-06.
- The kernel's tutorial stage stays dismissed by the adapter; the tutorial steps become the experience's own state.
- The certified plan of each level (the R02-G25-02 witness's actions without the commit: its turns, zooms and locks)
  is available to the adapter and the presenter.
- Observability: refused progression actions are logged by reason code.
- Accessibility: every new text is plain, ordered and available to VoiceOver as panel text; system accessibility audits
  wait for device testing.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Tutorial hints | FR-R02G2505-001, 002 |
| Pacing (bands, unlocks) | FR-R02G2505-004 |
| Goals and results | FR-R02G2505-004 |
| Meaningful content (all 100 levels, free) | FR-R02G2505-004, 006 |
| Failure explanation | FR-R02G2505-003 |
| Daily and practice modes | FR-R02G2505-005 |
| Schema migration, error handling | FR-R02G2505-007 |
| Deterministic tests | FR-R02G2505-009; SC-R02G2505-001 … 005 |
| Observability | FR-R02G2505-010 |
| Accessibility | FR-R02G2505-008 |
| Copyright and originality | Negative requirements |
| Nonfunctional (bounded work, timing, regression) | FR-R02G2505-009; SC-R02G2505-002, 006 |

## Negative Requirements / Excluded scope

- All text and rules are original; no new art, model or shader (the existing code-drawn constellations, lenses, rays,
  gimbal rings and planetary instrument are unchanged); no advertising, account, network or payment path; no device
  run before ImplementationLock-100; no availability before X-R02-G25; persistence to disk, sound and announcements
  are later features of R02-G25.
