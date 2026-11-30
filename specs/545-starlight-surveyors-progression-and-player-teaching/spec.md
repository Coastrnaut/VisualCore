# Feature Specification: R02-G25-05 — Starlight Surveyors: progression and player teaching

**Feature Branch**: `545-starlight-surveyors-progression-and-player-teaching` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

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


## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
535's answers (Crystal Quarry, as built in `CrystalQuarryHints` and `CrystalQuarryProgress`) where the games agree.
Facts checked in code and content (read-only, 2026-11-29):

- **Kernel (feature 541):** a play holds the pose (gimbals x, y, z in 5° steps, x and z wrapping modulo 72, y inside
  ±17, and the zoom in quarters from the level's list), the locked poses in lock order, the actions spent and
  append-only records of every accepted action and event (kinds turn, zoom, lock, unlock, commit, undo, redo and the
  events); `turn(axis, step)` and `zoom(step)` spend 1 action each and are the only actions refused `r02-g25.budget`;
  `lock` (refused with every checkpoint locked), `unlock` (refused with none locked) and `commit` spend nothing; undo
  restores the actions spent, so the turn and zoom records can outnumber the actions spent; the commit ends the level,
  won when the report wins, else failed with the judge's first failure: on each locked checkpoint in lock order, its
  pairs in level order (`depth`, then `edge`, then `aperture`), then `glare`; after them `unfinished` (codes viewport,
  viewport, aperture, glare, unfinished); undo works in playing and failed (it takes the commit back), redo in playing
  (a redo after that undo commits again to the same failure), a won play is final; the level gives words for stars,
  lenses, pairs, failures, poses and progress (`starDescription`, `lensDescription`, `pairDescription`,
  `failureDescription` — "checkpoint 2: star 3 outside lens 2, residual 5/16 of 1/64 allowed" —,
  `StarlightSurveyorsPose.words` — "x 30°, y −15°, z 0°, zoom 2.5×" —, `progressDescription`), gimbals as "gimbal x",
  angles by `StarlightSurveyorsPose.degrees` with a true minus sign ("−15°") and zooms by `zoomWords` ("2×", "2.5×");
  star kinds plain 0, designated 1, bright 2; the budget range is 1 … 24 (`StarlightSurveyorsLevel.budgets`).
- **Puzzle and content (features 541, 542):** `StarlightSurveyorsPuzzle.moves(in:)` lists at most 9 legal moves in a
  fixed order (turn x −1, x +1, y −1, y +1, z −1, z +1, zoom −1, zoom +1, lock), never unlock or the commit; the solver
  (`StarlightSurveyorsSolver`, breadth-first over (pose, checkpoints locked), a lock taken only when the next checkpoint
  passes (`StarlightSurveyorsSolver.passes`), work = states settled, bound 486,031) gives each level a minimal plan.
  The 100 stored witnesses (`docs/games/starlight-surveyors/levels/NNN.witness.json`, read 2026-11-29): certified
  lengths exactly 3, 4, 5, 6 and 7 turns and zooms by band; budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17 and 16 … 19 by
  band, at least 5 above the certified length (5 … 12); turnable gimbals 2, 2, 3, 3, 3, zoom settings 2, 3, 3, 4, 5
  and checkpoints 1 … 2, 2 … 3, 2 … 3, 3 … 4, 3 … 4 by band; every level has a bright star; levels 1 … 3 carry the
  tutorial flag (level 1: turn x +1, turn z −1, zoom −1, lock; level 2: turn y +1, turn z −1, lock, zoom −1, lock;
  level 3: turn y −1 three times, lock); 26 certified plans use no zoom (level 3 among them); the plans of levels 25
  and 37 begin with a lock; the largest solver work is 3,234 (level 92).
- **Failure reach** (a read-only Python model of the sky law that reproduces every stored witness report's camera
  coordinates and verdicts exactly, breadth-first from every opening up to 24 turns and zooms): the fewest turns and
  zooms to a commit failing at checkpoint 1 are 0 … 4 for `aperture`, 0 … 7 for `edge` (within every campaign budget)
  and 9 … 21 for `depth` (within the campaign budget on 48 levels, within 24 on all 100); `glare` — a bright star
  inside a lens while every pair of the checkpoint passes — is reachable within 24 only on level 36 (2 turns and zooms,
  checkpoint 1) and level 41 (6, checkpoint 2, after checkpoint 1 is locked passing), both within the campaign budget;
  `unfinished` needs none.
- **Adapter and presentation (features 543, 544):** `StarlightSurveyorsExperienceCore` prepares level (seed mod 100) +
  1, begun with its kernel tutorial dismissed, declares `gimbal.turn`, `zoom.step`, `checkpoint.lock`,
  `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo` and `level.next` (100 wraps to 1;
  `StarlightSurveyorsScenarios.nextLevel(after:)` likewise), refuses non-whole values `r02-g25.not-whole` and steps of
  0 `r02-g25.step` (the kernel's codes `r02-g25.action`, `r02-g25.budget`, `r02-g25.stage` otherwise), digests
  `"r02-g25.starlight-surveyors.v1"` (level number and play fingerprint) and snapshots `{level, records}` as schema 1
  (restore refusals `.damaged`, `.levelNumber`, `.kernel`); the presenter keeps the crystal fraction, the preview, the
  grabbed ring, the inspected target and the orbit as presentation state, shows one fixed sentence
  (`StarlightSurveyorsPresenter.tutorial`) on tutorial levels, labels its buttons "Turn X -" … "Zoom +", "Lock",
  "Unlock", "Commit", and logs refusals with their bare reason code (at most 64 entries); the gesture controller turns
  a dragged ring, a pinch or a dial tap and a pip tap into turns, zooms and locks; the core reads no clock.
- **Daily multipliers in use** (grep of `dailyMultiplier` and of every `dailyLevel` formula outside tests in
  `Packages`, 24 round-two games, 2026-11-29): 3, 7, 11, 13, 17, 19, 23, 29, 31, 37 (twice: Starlit Cartouche and
  Aurora Loom's inline formula), 41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89 and 97: every prime below 100 coprime
  with 100 is taken; 9 is unused and coprime with 100. Seed 2_545 appears nowhere in `Packages`.

- Q: What does a hint suggest, how is it computed and what does each level reveal? → A: from the current state. A won
  play (or `result` after a win) and a play in loading, tutorial or paused have no hint; a failed play's hint (also in
  `result` after a failure) is "Undo the last action or retry the level." While playing: (a) when the report wins
  (every checkpoint locked, no failure), the hint is "Every checkpoint is locked and every required star lies inside
  its lens: commit the alignment"; (b) otherwise, when the pose and the locked poses equal those after the first k of
  the certified witness's m moves (k = 0 … m − 1; turns, zooms and locks applied with `StarlightSurveyorsPuzzle.apply`;
  the positions along a minimal plan are distinct, so k is unique) and the actions left cover the turns and zooms
  among moves k + 1 … m, the suggested step is witness move k + 1, so exact hints from a level's start replay the
  witness's action list with no search; (c) otherwise, when a checkpoint already locked does not pass at its locked
  pose (`StarlightSurveyorsSolver.passes`) no completion can win and the stuck text results at once; else a bounded
  breadth-first search from the current pose and lock count on the solver's rules (a lock only when the next
  checkpoint passes, joining the same layer; turns and zooms in the contract's order; never unlock or a refused step)
  looks for a state with every checkpoint locked within min(actions left, 8) turns and zooms; work = states settled,
  bounded at 15,000 (above 2,737 × 5 = 13,685: within 8 turns and zooms at most 833 + 2 · 575 + 2 · 377 = 2,737 poses
  with three turnable gimbals and the zoom in the middle of a 5-setting list, times at most 5 lock counts with at most
  4 checkpoints; so the bound is never reached on a catalog level); the first move of the first winning state found
  gives the step; when none is found or the bound would be exceeded, the hint is "No way to win was found in the
  actions left: undo or unlock, or retry the level." Depth 8 lets one wrong step be turned back with a 7-move plan
  still ahead. Level 1 names the kind ("Turn a gimbal", "Change the zoom", "Lock the checkpoint"); level 2 adds which
  ("Turn gimbal y down", "Zoom out" or "Zoom in", "Lock checkpoint 2"); level 3 the exact step with the level's words
  ("Turn gimbal y down to −15°", "Zoom out to 2×", "Lock checkpoint 2 at x 30°, y −15°, z 0°, zoom 2.5×", the pose in
  `StarlightSurveyorsPose.words`). Hints never change the state, are unlimited, do not affect stars and return to
  level 1 after any change of the play (any accepted action — an unlock included —, undo, redo or opening). Impact:
  FR-R02G2505-002, 009; SC-R02G2505-002.
- Q: What does the tutorial show, and when does it advance? → A: on the levels with a tutorial flag (1 … 3), in every
  mode, three instructions in order, each derived from the play's state: (1) `aim` — "Aim the observatory: turn a
  gimbal (Turn X, Y or Z, or drag a ring) or change the zoom (Zoom or pinch); the preview shows where each required
  star lands against its lens" — it advances on the first accepted turn, zoom or lock; (2) `lock` — "When every
  required star of the checkpoint sits inside its lens, press Lock to keep that pose; Unlock takes the last lock back —
  a hint shows what to do next" — it advances once a lock has been accepted in this opening (undone ones included) or
  the level ends; (3) `commit` — "With every checkpoint locked, press Commit. A star behind the near depth or off the
  viewport, a star outside its lens, a bright star glaring through a lens or an unlocked checkpoint fails it: undo and
  try another pose" — until the level ends. After an accepted action the step advances as far as these rules allow (a
  first lock goes from `aim` straight to `commit`); any step goes to `done` when the level ends (a won or failed
  commit, or a redo that commits again). `tutorial.dismiss` ends it for that opening (always accepted: at `done` or on a
  level without a tutorial it changes nothing; the play and the presentation state are kept); unlock, undo and redo
  never move it (a redo only by ending the level), never back. The step text replaces
  `StarlightSurveyorsPresenter.tutorial`. Scripted witness plays of levels 1 … 3 go aim → lock → commit → done. Impact:
  FR-R02G2505-001; SC-R02G2505-001.
- Q: How is a failure explained, and what do the stuck and retry texts say? → A: from the play's failure in the level's
  own words (`failureDescription`), its first letter capitalised, then ". " and "Undo the last action or retry the
  level.": depth — "Checkpoint 1: star 5 depth 12, not beyond near depth 16. …" (the depth written with a true minus
  sign when negative); edge — "Checkpoint 2: star 3 projects 1/8 beyond the right edge. …"; aperture — "Checkpoint 2:
  star 3 outside lens 2, residual 5/16 of 1/64 allowed. …"; glare — "Checkpoint 1: bright star 4 glares through lens
  1, residual 1/512 within 1/256. …"; unfinished — "Checkpoint 3 not locked: 2 of 3 locked. …" (checkpoints, stars and
  lenses numbered from 1, fractions in their reduced words). The stuck text "No way to win was found in the actions
  left: undo or unlock, or retry the level." is shown at every hint level, and with no action left the search depth is
  0 so only a lock that passes, the commit hint or the stuck text can result; the retry text "Undo the last action or
  retry the level." is a failed play's hint. Each text appears as wrapping panel text. Impact: FR-R02G2505-003, 008,
  010; SC-R02G2505-003.
- Q: What are the goals, star rules, daily level and practice budget? → A: turns and zooms spent for stars count every
  accepted turn and zoom record of the play, undone ones included (an undo does not refund effort; lock, unlock,
  commit, undo and redo records never count): 3 stars when at most the certified witness's length (3, 4, 5, 6 or 7 by
  band), 2 when at most that + 2, else 1 (2 stars always fit, as every budget is at least 5 above the length). Per
  level the best (least) count of a won campaign or daily play and its stars; a better result replaces a worse one,
  never the reverse. The five bands of 20 are shown as "Band b of 5" with the goal ("Win in at most k turns and zooms
  for 3 stars", k the certified length) and the best result ("Best: s of 3 stars" or "Best: not won yet"). The daily
  level is (days from 2026-01-01 to the given calendar date × 9) mod 100 + 1, negative day counts wrapped into
  0 … 99, on the proleptic Gregorian calendar in integer arithmetic (9 is coprime with 100, so 100 consecutive days
  visit every level once, and differs from every other multiplier in use); known values: 2026-01-01 → 1,
  2026-01-02 → 10, 2026-11-29 → 89, 2027-01-01 → 86, 2025-12-31 → 92, 2028-02-29 → 2, 2036-12-31 → 54. The date
  reaches the core as `mode.daily [year, month, day]` (years 1 … 9999; an impossible date such as 2027-02-29 is
  refused `r02-g25.date`; a non-whole value `r02-g25.not-whole`); daily play follows campaign rules (a daily win
  records that level's best result and stars) but opens no level, and a daily level still locked in the campaign is
  playable without being opened. `mode.practice` replays the current level fresh with the budget raised to the
  kernel's maximum 24 (`StarlightSurveyorsLevel.budgets.upperBound`) on a copy of the level; practice never awards
  stars or opens levels. `mode.campaign` returns the current level fresh in campaign mode (the frontier level when the
  current one is not open). Choosing a level or a mode starts a fresh play (records dropped, the presentation state at
  its defaults, the tutorial at its first step on levels 1 … 3). Impact: FR-R02G2505-004, 005, 006, 009;
  SC-R02G2505-004.
- Q: How are levels locked, how is progress versioned and refused, and how is it tested? → A: level 1 is open; a
  campaign win (the play reaching `won` on an accepted `alignment.commit` or redo) opens the next level (up to 100);
  locked means not yet unlocked, never paid for. `level.select [1 … 100]` opens an open level fresh in campaign mode
  and refuses others `r02-g25.locked`; `level.next` moves to the next open level in campaign mode and is refused
  `r02-g25.locked` when there is none (100 no longer wraps to 1, so `level.next` from level 100 is always refused;
  `StarlightSurveyorsScenarios.nextLevel(after:)` follows); a fresh opening of level N (prepare, reset) has levels
  1 … N open and nothing won. Progress and the mode are part of the experience state and its digest (domain
  `"r02-g25.starlight-surveyors.v2"`: level number, play fingerprint, progress, mode); the tutorial step is
  snapshotted but not digested; the hint level is presentation (held by the presenter, its search off the main actor
  with a generation counter so a stale search never owns the hint), as are the crystal fraction, the preview, the
  grabbed ring, the inspected target, the orbit and the quality tier. The snapshot payload becomes schema 2
  (`{"level", "mode", "progress", "records", "tutorial"}`, sorted keys, the mode `{"mode": "campaign" | "practice"}`
  or `{"level": n, "mode": "daily"}`) with a migration from schema 1: no won levels, levels 1 … the restored level
  open, campaign mode, the tutorial at its first step (`aim` on levels 1 … 3, else `done`), the records replayed
  exactly; a damaged payload, a won level or the frontier outside 1 … 100, a won level listed twice, a result with stars
  outside 1 … 3 or a count below 1, an unknown mode or tutorial step or a daily mode naming another level throws
  `.damaged`, the payload's own level outside 1 … 100 `.levelNumber`, a trace the kernel refuses `.kernel`; a newer
  envelope is refused by the engine. New
  reason codes `r02-g25.locked` (level not yet open, or no next open level) and `r02-g25.date` (impossible date), logged
  as the presenter logs refusals and said in words in the panel; `r02-g25.not-whole` covers the new controls' values.
  New controls: `level.select [n]`, `mode.campaign`, `mode.practice`, `mode.daily [year, month, day]`,
  `tutorial.dismiss` (8 → 13 declared controls). Tests (host, deterministic, `SeededRandom`, explicit types and plain
  loops, each under 10 s asserted locally only): hints — per band of 20 every opening's hint plan is the witness,
  exact hints re-asked after every action then the commit win with the certified length; 200 seeded reachable states
  (seed 2_545 + group, 8 × 25: 0 … 4 random legal actions, unlocks included, from a random certified opening,
  sometimes one undone) get a hint the kernel accepts (stuck only when an independent brute force over min(actions
  left, 8) turns and zooms finds no win) with work ≤ 15,000; failures — 500 seeded failures (seed 2_545 + 100 +
  quarter, 4 × 125, every fifth aimed at one of the five causes in turn) cover depth, edge, aperture, glare and
  unfinished in every quarter with their true checkpoint, star, lens, edge and measured values and the texts written
  here: aperture, edge and unfinished on any level within its campaign budget; depth aimed by turns along the
  shortest route to a required star behind the near depth (9 … 21 turns), in campaign mode where the budget allows and
  in practice mode (budget 24) otherwise; glare only on levels 36 and 41, the two levels where it is reachable, each
  checked against the model's counts (2 and 6 turns and zooms); progress — the tutorial on levels 1 … 3, 500 seeded
  (seed 2_545) step walks never moving back, the star edges, a 100-level progress script, every date 2026-01-01 …
  2036-12-31 against an independent day count; migration — a schema-1 snapshot of every level 1 … 100 (from the
  stored witnesses), schema-2 round trips reproducing the digest and every malformed payload refused. The existing
  tests that may change are only those naming the digest domain, the snapshot schema, the declared controls (8 → 13,
  and the scenario manifest's control list), `level.next`'s wrap or its use on an unwon level, and the single
  tutorial sentence. Impact:
  FR-R02G2505-004, 006, 007, 010; SC-R02G2505-003, 004, 005, 006.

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
   advances only after its action is accepted (`aim` → `lock` → `commit` → `done`) and the level ends won.
2. **Given** an instruction is shown, **When** the player dismisses the tutorial, **Then** no further instruction is
   shown in that opening and play continues unchanged.
3. **Given** the tutorial is at `lock`, **When** the player undoes the last action, **Then** the instruction stays at
   `lock`.
4. **Given** the tutorial is at `commit`, **When** the player unlocks the last checkpoint, **Then** the instruction
   stays at `commit`.
5. **Given** the tutorial is at `aim`, **When** the first accepted action is a lock, **Then** the instruction moves
   straight to `commit`.

### User Story 2 - A hint when stuck (Priority: P1)

A stuck player asks for a hint and gets progressively more specific help — which kind of step (turn a gimbal, change
the zoom or lock the checkpoint), then which gimbal and direction, zoom direction or checkpoint, then the exact step
with the angle, zoom or pose it reaches — so that the level can still be won within the actions left.

**Why this priority**: predicting how a turn of one gimbal moves every projected star at once (the basis
R = Rz·Ry·Rx) against several lenses, the near depth, the viewport edges and bright-star glare is hard to do in the
head; a hint keeps the player moving.

**Independent Test**: on every certified level, following exact hints from the start wins within the budget.

**Acceptance Scenarios**:

1. **Given** any certified level at its start, **When** the player follows exact hints only and then commits,
   **Then** the level is won with the certified number of turns and zooms.
2. **Given** a state from which no win was found within min(actions left, 8) turns and zooms, **When** a hint is asked,
   **Then** it says "No way to win was found in the actions left: undo or unlock, or retry the level."
3. **Given** every checkpoint is locked and the alignment wins, **When** a hint is asked, **Then** it says to commit.
4. **Given** a hint at level 2, **When** the player makes any change, **Then** the next hint request starts at level 1.
5. **Given** a checkpoint locked at a pose where it does not pass, **When** a hint is asked, **Then** the stuck text is
   shown without a search.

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
2. **Given** a commit that fails `glare` (reachable on levels 36 and 41), **When** the result is shown, **Then** the
   text names the checkpoint, the bright star, the lens it glares through, the residual and the limit.
3. **Given** a commit with a checkpoint not locked, **When** the result is shown, **Then** the text names the first
   checkpoint not locked and how many of the checkpoints are locked.
4. **Given** a commit that fails `depth`, **When** the result is shown, **Then** the text names the checkpoint, the
   star, its depth and the near depth.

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
6. **Given** `mode.daily [2026, 11, 29]`, **Then** level 89 is played under campaign rules and no level opens.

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
- **A hint search that would run long:** bounded by counted work (at most 15,000 states settled, above the 13,685
  reachable within 8 turns and zooms on any catalog level); it never stalls a frame and runs off the main actor.
- **A refused step (a fixed gimbal, gimbal y beyond ±85°, no wider or narrower zoom, every checkpoint locked, no action
  left):** never suggested (only the puzzle contract's legal moves are tried).
- **Levels whose certified plan uses no zoom** (26 catalog levels, level 3 among them): hints suggest turns and locks
  only; the tutorial, where shown, still advances on a turn.
- **A first action that is a lock** (the start pose passing the first checkpoint, as in the plans of levels 25 and
  37): the tutorial moves from `aim` straight to `commit`.
- **Rare failure shapes:** a required star behind the near depth needs 9 … 21 turns from an opening (beyond the
  campaign budget on 52 levels, within practice's 24 on all 100); a bright star glaring through a lens while every
  pair passes is reachable only on levels 36 and 41; wherever they arise the explanation follows the same rules.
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

- **FR-R02G2505-001**: Levels with a tutorial (1 … 3) MUST show one instruction at a time (`aim`, `lock`, `commit`,
  then `done`), derived from the current state, that advances when the player performs it (an accepted turn, zoom or
  lock; unlock, undo and redo never advance it, a redo only by ending the level), never moves back and can be
  dismissed; instructions never block or perform actions.
- **FR-R02G2505-002**: A hint MUST be available in three progressive levels, computed from the current state — the
  certified plan's next step while the play is on its way, otherwise a bounded breadth-first search within
  min(actions left, 8) turns and zooms on the solver's rules, its work bounded at 15,000 states settled — so that
  following the exact hints from the start of every certified level, then committing, wins within its budget; a
  suggested step is the next play action (a turn of one gimbal by one step, a zoom to the neighbouring setting or a
  lock); from a state where no win is found (or a locked checkpoint does not pass) it says so and suggests undo,
  unlock or retry. A hint never changes the state, is unlimited, does not affect stars and returns to its first level
  after any change of the play.
- **FR-R02G2505-003**: A failure MUST be explained in accessible text in the kernel's words (`failureDescription`,
  first letter capitalised, then "Undo the last action or retry the level.") naming its cause (depth: the checkpoint,
  the star, its depth and the near depth; edge: the checkpoint, the star, the edge and the overshoot; aperture: the
  checkpoint, the star, the lens, the residual and the allowed residual; glare: the checkpoint, the bright star, the
  lens, the residual and the limit; unfinished: the first checkpoint not locked and the count locked), with undo and
  retry offered.
- **FR-R02G2505-004**: Progress MUST follow defined rules: the first level open, a campaign win opens the next, the five
  difficulty bands of 20 shown, a goal (the certified plan length: 3, 4, 5, 6 or 7 turns and zooms by band) and a
  result per level (turns and zooms spent counted over every accepted turn and zoom record, undone ones included:
  3 stars at most the goal, 2 at most the goal + 2, else 1), the best result of a campaign or daily win kept.
- **FR-R02G2505-005**: A daily level MUST be a deterministic function of the local calendar date, (days from
  2026-01-01 × 9) mod 100 + 1 on the proleptic Gregorian calendar; a practice mode MUST raise the budget to 24 without
  affecting progress.
- **FR-R02G2505-006**: All 100 levels MUST be playable without payment, advertising, accounts or network.
- **FR-R02G2505-007**: Progress, the mode and the tutorial step MUST be part of the experience snapshot, schema 2
  (`{"level", "mode", "progress", "records", "tutorial"}`), with a migration from schema 1; progress and the mode are
  digested (domain `"r02-g25.starlight-surveyors.v2"`), the tutorial step and every presentation value (crystal
  fraction, preview, grabbed ring, inspected target, orbit, hint level, quality tier) are not; refusals carry named
  reason codes (`r02-g25.locked`, `r02-g25.date`, `r02-g25.not-whole`, `r02-g25.step`, the kernel's codes); the five
  new controls (`level.select`, `mode.campaign`, `mode.practice`, `mode.daily`, `tutorial.dismiss`) bring the declared
  controls from 8 to 13; new public names are documented; the reference regression passes.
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
  checkpoint), or the commit, the stuck text or the undo-or-retry advice; the work spent (states settled, ≤ 15,000).
- **Failure explanation**: the cause (depth, edge, aperture, glare, unfinished; codes viewport, aperture, glare,
  unfinished) with the checkpoint, star, lens, edge and measured values, as text.
- **Progress**: won levels with best turns and zooms spent and stars, the open frontier; the mode (campaign, practice,
  daily with its level).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2505-001**: On the tutorial levels, scripted players following each instruction win, the witness plays go
  aim → lock → commit → done, and every instruction matches the state it was shown in.
- **SC-R02G2505-002**: For all 100 certified levels, following exact hints from the start and then committing wins
  with the certified number of turns and zooms; for 200 seeded reachable states every exact hint is an action the
  rules accept (or the stuck text only where an independent brute force finds no win within min(actions left, 8) turns
  and zooms), and every hint computation settles at most 15,000 states.
- **SC-R02G2505-003**: Every failure explanation in 500 seeded failures, covering all five failure shapes (depth, edge,
  aperture, glare, unfinished) in every quarter, names the true checkpoint, star, lens, edge and measured values;
  glare failures come from levels 36 and 41, depth failures from campaign or practice mode as the budget allows.
- **SC-R02G2505-004**: Scripted progress through 100 levels obeys the unlock, star, daily and practice rules; the daily
  level for every date 2026-01-01 … 2036-12-31 lies in 1 … 100, matches an independent day count and the known values,
  and every 100 consecutive days visit each level exactly once.
- **SC-R02G2505-005**: A schema-1 snapshot of every level 1 … 100 restores under schema 2 by the migration rules; a
  schema-2 round trip reproduces the digest; every malformed payload is refused.
- **SC-R02G2505-006**: Existing tests pass, apart from the named assertions this feature changes (digest domain,
  snapshot schema, declared controls 8 → 13 and the scenario manifest's control list, `level.next`'s wrap or its use on
  an unwon level, the single tutorial sentence); the reference regression passes 7 of 7; each new test finishes under
  10 s on the host (asserted locally only, never on CI).

## Assumptions

- Saving progress to disk is R02-G25-07; announcements, haptics and sound are R02-G25-06; the app's registered schema
  examples for the new schema 2 come with the later registration feature, as Crystal Quarry's did at R02-G24-09.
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
  gimbal rings and planetary instrument are unchanged); no advertising, account, network or payment path; no device run
  before ImplementationLock-100 (the interface evidence now is one simulator pass on the iOS 27.x phone; the panel
  layout on iPad, the texts' legibility, VoiceOver and the hint search's frame cost are `{device}` checks after it on
  D1, then D2 and D3, D3 staying on iPadOS 26.5); no availability before X-R02-G25; persistence to disk, sound and
  announcements are later features of R02-G25.
