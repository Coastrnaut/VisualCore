# Starlight Surveyors (R02-G25)

Experience `r02-g25.starlight-surveyors` (free), a puzzle of stars and lenses: the player turns a three-gimbal
observatory and changes its zoom, locks a pose for each checkpoint, then commits, so that every required starlight ray
passes through its lens on every checkpoint, in order. Code lives in `Packages/ExperiencesRound02/StarlightSurveyors`;
this page grows with each feature of R02-G25. Every rule is decided exactly on integers; the catalog's 0.008333 s
timestep belongs to the presentation of later features, and the kernel's "checkpoint ticks" are the checkpoints the
player locks.

## Rule kernel (feature 541, R02-G25-01)

- **Pose.** Gimbals x (inner), y (middle) and z (outer) in steps of 5°: x and z 0 … 71 wrapping, y −17 … 17 (never
  wrapping, so the middle gimbal never reaches lock); the zoom is one of the level's listed quarter settings
  (4, 5, 6, 8, 10, 12, 16). A level makes 1 … 3 gimbals turnable.
- **Exact basis.** A literal table of the 19 sines of 0° … 90° at scale 16384, extended to the 72 angles by symmetry;
  R = Rz·Ry·Rx computed exactly at scale 16384³ and rounded once, half away from zero, to scale 16384; camera
  coordinates c = Rᵀ·w rounded once to whole units. Platform trigonometry appears only in a test of the table.
- **Projection.** A star is projected only when its depth d is greater than the level's near depth (1 … 256); it lies
  inside the viewport when q·|c_x| ≤ 4d and q·|c_y| ≤ 4d, and inside a lens when N ≤ (d·r)² with
  N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)². Every boundary counts as inside. Residuals and errors are exact
  reduced fractions.
- **The judge.** `commit` judges the locked checkpoints in lock order and stops at the first failure: for each required
  star–lens pair in level order `depth` (not projected), then the x edge before the y edge (`edge`, with the
  overshoot), then `aperture`; then `glare` (a bright star inside a lens the checkpoint uses); then `unfinished` when a
  checkpoint was never locked; otherwise won. Plain stars are never judged.
- **Actions.** `turn(axis, step)` and `zoom(step)` each spend one action of a budget of 1 … 24 (refused
  `r02-g25.action` or `r02-g25.budget`); `lock` and `unlock` spend nothing; commit spends nothing and ends the level.
  Validation order: stage, previous fingerprint, action, budget. Records carry previous and next fingerprints; undo,
  redo and replay are exact.
- **Stored form.** `StarlightSurveyorsLevel` is immutable and fingerprinted (SHA-256 of the canonical JSON, schema 1,
  sorted keys); decoding refuses broken JSON, newer schemas, malformed shapes and fingerprint mismatches by name.
- **Puzzle contract.** `StarlightSurveyorsPuzzle` (R02-F23, rulesID `r02-g25-starlight-surveyors`): the position is the
  pose, the locked poses and the actions spent; the moves, in order, are the six turns, the two zooms and lock (legal
  only, at most 9); solved means every checkpoint is locked and the commit wins.

## Level generator and solver witness (feature 542, R02-G25-02)

- **Manifest.** 100 levels from the archived plan, 20 per band, with budgets 8 … 11 up to 16 … 19 by band and five
  control emphases (inspect parallax, commit alignment, rotate observatory, align aperture, move sightline) repeating
  every five levels.
- **Generator.** Seeded per candidate: turnable gimbals, zoom list, start pose, then a plan of p turns and zooms that
  never turns back (the emphasis fixes its first action), one lens and one designated star per pair placed at its
  checkpoint pose, bright decoys that glare one move off a checkpoint pose but at no locked pose, then plain stars. Band
  profiles fix p = 3 … 7, 1 … 3 checkpoints, 2 … 3 gimbals, 2 … 5 zoom settings, lens radius 16 … 8 and near 16 … 64. A
  candidate is skipped when the kernel refuses it, the plan does not win, the minimal plan is shorter than p or the sky
  repeats; after 1,024 candidates the refusal is `r02-g25.generation`. All 100 levels are accepted within 3 candidates.
- **Solver.** Breadth-first over (pose, checkpoints locked) by turns and zooms in the contract's order, locks free and
  taken only where the next checkpoint passes, depth at most p; work is the states settled (counted, never timed,
  bounded by 486,031; the largest catalog level settles 3,234). Below the plan it records the states per depth and the
  nearest miss (most checkpoints locked, then fewest failing pairs and glare, then the least exact sum of their
  aperture errors).
- **Independent check.** The shared puzzle validator confirms the minimal length on two levels of bands 1 and 2; an
  enumeration of every shorter sequence of turns and zooms finds no win on two levels of each of bands 3 … 5.
- **Witnesses and catalog.** `docs/games/starlight-surveyors/levels/NNN.witness.json` (schema 1, sorted keys) holds the
  actions, per-action digests and fingerprints, the terminal report, the counterexample with its nearest miss, the
  difficulty and the candidates skipped; files are rewritten only with `STARLIGHT_SURVEYORS_WRITE_WITNESSES=1`; decoding
  refuses newer schemas, damaged files and witnesses that no longer replay. The catalog digest is pinned in a test.

## Hero renderer (feature 543, R02-G25-03)

- **Scene.** Scene axes x right, y away from the camera, z up; an explicit adapter maps a kernel vector (right, up,
  forward) to the scene's (x, z, y) and is used only for the sky anchors and the ring orientations, never to place a
  star. The instrument centre is O = (0, 0, 1.0); the viewport plate is the kernel's square viewport (x −0.5 … 0.5,
  z 0.5 … 1.5), a projected star (u, v) drawn at (0.5·u, −0.004, 1.0 + 0.5·v) and a lens (Lx, Ly, r) as a ring centred
  at (0.5·Lx/256, 1.0 + 0.5·Ly/256) with radius 0.5·r/256, solid or dashed by the kernel's verdict, never by the drawn
  geometry. Three gold gimbal rings (radius 1.06, 0.96, 0.86, tubes of 0.025, 72 gear teeth, a tick every 30°) stand
  at the kernel's angles through its sine table converted for drawing only (no easing); a held gimbal is drawn at 60 %
  brightness with square pivots. A round bezel, swept ray tubes, constellation lines between the kernel's projected
  points, the gauge plate with the zoom dial, checkpoint pips, the behind tray and the actions bars complete the
  instrument mesh; stars, sky anchors, ghosts, markers, sparkle and stardust are camera-facing sprites.
- **Tiers.** `level-0` (rings 96 × 12, tubes 24 × 8, 48 sparkle, 64 dust, 2 glow shells), `level-1` (48 × 6, 12 × 6,
  24, 32, 1) and `level-2` (24 × 4, 6 × 3, flat sprites, no particles, no glow), within 24,000, 12,000 and 6,000
  instrument vertices, 1,200 sprite vertices and 3,000 glow vertices on the extreme level, in 3, 3 and 2 draw calls;
  every element centre, size and colour is the same at every tier.
- **Materials.** GLSL ES 3.00 instrument, sprite and glow programs with materials, values and broken marks in the uv
  stream and a palette generated from the Swift palette (#03050C, #10162B, #E9E4F7, #D4A443, #0B1022 and their twins).
  Reduce Motion stops twinkle, sparkle, stardust and the ray pulse (`u_motion`) and shows a won commit's crystal at
  once; Reduce Flashing caps the glow and the constellations' blaze (`u_glowLimit`); no flash is drawn at any tier. A
  failed program falls back to the unlit renderer with the `level-2` geometry in flat palette colours, keeping the
  reason.
- **Crystal.** After a won commit the constellations crystallise over 0.5 s (f a smoothstep, 1 at once under Reduce
  Motion and after restoring a won play, 0 after undo, `level.next` or reset); f is presentation state, never in the
  digest. A failure marks the failing element in the broken colour (depth: tray marker; edge: edge marker; aperture:
  star, gap line and ring; glare: the bright star's cross and the lens; unfinished: the first unlocked pip).
- **Candidate.** `StarlightSurveyorsExperienceCore` adapts the kernel (controls with declared ranges, refusals
  `r02-g25.not-whole` and `r02-g25.step`, digest domain `r02-g25.starlight-surveyors.v1`, snapshot schema 1). It is
  registered in the one app as a candidate (not available) with 100 levels and the pinned catalog digest; simulator
  tests check frames of the five committed levels at every tier, at opening and after the certified commit, against
  the CPU reference.

## Gameplay spatial interaction (feature 544, R02-G25-04)

- **Picking.** A touch is picked analytically through the drawn camera, orbit included, in the reverse of the painter's
  order: the sprites (tray and edge markers, designated, bright and plain stars, drawn sky anchors) within their
  projected half size plus 12 points, then the checkpoint pips (nearest centre, ties to the lower index), then the zoom
  dial's segments (by angle on the gauge plane), then the lens rings; the plate with its rim, the bezel and the rest of
  the gauge plate are empty space and hide the rings behind them; last the gimbal rings (360 centre-circle samples,
  tube and teeth plus 12 points, nearest centre line, ties to the inner ring). Unusable input is empty space.
- **Ring drag.** A press on a ring becomes a drag after 16 points; the sweep is measured around the projected
  instrument centre, outside a 24-point dead zone, each 15° one 5° step (counter-clockwise +1, truncated toward zero).
  While held, the steps are previewed one at a time on a copy of the play with the kernel's own `apply`, stopping at
  the first refusal (a held gimbal, the ±17 step range of y, no action left), with a dashed ghost ring and hollow
  previewed stars; release sends one `gimbal.turn` per accepted step, and undo takes them back one record at a time.
- **Zoom, pips and inspection.** A pinch (decided once, when the finger distance leaves 0.8 … 1.25 of its start before
  16 points of mean travel) steps the zoom once per factor 1.25; a tap on a dial segment steps to it. With L
  checkpoints locked, a tap on pip L + 1 locks and on pip L unlocks; presses preview. Other taps inspect a star, lens,
  gimbal or checkpoint in the kernel's words; outside playing each stage gives its own reason.
- **Orbit and panel.** Two fingers orbit within yaw ±60° and pitch −20° … +35°, the authored field of view kept and the
  eye moved back so the instrument keeps its margin at aspects 0.4 … 2.5; a double tap on empty space or "Reset view"
  returns to the authored view. The panel keeps every action (turns, zoom, Lock, Unlock, Commit, Undo, Redo, Next
  level, the Inspect buttons, Inspect: none, Reset view), and all 100 certified levels are won through it. Preview,
  grab, inspection and orbit are presentation state, never in the digest; the snapshot schema stays 1. Refusals are
  logged with their reason code and the level number (at most 64).

## Progression and player teaching (feature 545, R02-G25-05)

- **Tutorial.** Levels 1 … 3 teach in four steps, `aim`, `lock`, `commit` and `done`, advanced only by accepted turns,
  zooms and locks (unlock, undo and redo never move it; it never moves back); "Dismiss tutorial" ends it at once.
- **Hints.** On the certified plan's way the hint is the next witness move; when a locked checkpoint already fails it
  is the stuck text; otherwise a breadth-first search over (pose, locks) within min(actions left, 8) turns and zooms,
  bounded at 15,000 settled states (the catalog's worst case is 13,685), finds a winning plan. "Hint" raises the level
  of detail 1 → 2 → 3 (kind, which, exact step); any play change resets it. The presenter runs the search off the main
  actor with a generation counter, so a stale search never owns the hint.
- **Failures.** A failed commit is explained with the kernel's own failure description, then "Undo the last action or
  retry the level."
- **Goals and modes.** Stars count every turn and zoom record (undone ones included): 3 at most the certified length,
  2 at most that + 2, else 1. Campaign opens the next level on a win (no wrap after 100); Daily plays level
  (days from 2026-01-01 × 9) mod 100 + 1 of the local date without opening anything; Practice raises the budget to 24
  and records nothing. The panel adds the band, the goal, the best stars, the mode buttons and a level picker over the
  open levels.
- **Versioning.** Snapshot schema 2 (`{level, mode, progress, records, tutorial}`) with a migration from schema 1; the
  digest domain becomes `r02-g25.starlight-surveyors.v2`; new refusals `r02-g25.locked` and `r02-g25.date`; 13 declared
  controls.

## Polish and accessibility (feature 546, R02-G25-06)

- **Feedback.** Every change is planned by `StarlightSurveyorsFeedbackPlan` (first match wins): a level or mode change
  is announced with its band and mode (plus the tutorial step while shown); a new end with the win or the failure
  explanation (haptic success or warning); accepted turns, zooms, locks, unlocks, undo and redo as state announcements
  with the progress tail (stars inside their lenses, checkpoints locked, whether committing would win, actions left);
  refusals in one sentence each (haptic error); a revealed hint. An outcome is held 0.5 s against later state or
  rejection announcements; every plan is kept in a feedback log.
- **VoiceOver.** One adjustable element per turnable gimbal and one for the zoom (each step one action), a value on
  every control, an "Observatory" summary element and a Sound button; rows wrap into a column at accessibility sizes.
- **Motion and flashing.** `StarlightSurveyorsLights` fades the glow (0.7 playing, 1 won, 0.35 failed) and each glow
  shell over 0.15 s, or 0.45 s under Reduce Flashing; the instrument stands still (`u_motion` 0) under Reduce Motion
  or Reduce Flashing, and a won commit's crystallization appears at once there.
- **Sound.** Off by default. An audition (220 Hz raised by the next checkpoint's share of stars inside, a fifth when it
  would pass, else a 3 Hz beat) follows each accepted change that leaves the play playing; an ambient loop is built
  from the checkpoints locked, the stars inside, the actions left and the stage. All audio is synthesised in code.

## Persistence and replay (feature 547, R02-G25-07)

- **Saves.** Snapshot schema 3 (`{level, mode, progress, records, sound, tutorial}`) with migrations 1 → 2 → 3 and
  digest domain `r02-g25.starlight-surveyors.v3`; saves go through the shared atomic store (an unreadable file is
  quarantined, a newer schema refused). The Sound choice is saved (`settings.sound`) but not digested.
- **Traces and reconciliation.** A win stores its winning trace: the turns, zooms and locks not undone, less each lock
  later taken back by an unlock and any undone failed commit, then the commit (at most 64 actions verify; an honest
  trace holds at most 31). On restore every traced result is replayed on a fresh certified play; a result whose trace
  does not win, spends more than it claims or earns other stars is dropped, counted once and announced.
- **Replay.** "Replay best solution" steps through a level's trace one action at a time ("Step p of n"); every other
  control is refused with `r02-g25.replay`, a step past the end with `r02-g25.replay-end`, and a level without a
  verified result with `r02-g25.no-replay`. All 100 witness traces replay step for step to the witness fingerprints.

## Visual golden and solver regression (feature 548, R02-G25-08)

- **Solver regression.** For all 100 levels (10 groups of 10) the generated level equals its witness part by part and
  by fingerprint, the witness replays to a win on exactly its final commit, and the solver at the band's plan length
  returns the stored actions, counts by depth, nearest miss and work (at most 486,031; the largest is 3,234). Sixteen
  alteration kinds on copies of levels 1, 41 and 81 (seed 2_549) are each caught and named.
- **Golden frames.** `StarlightSurveyorsGolden` (debug and automation builds only, forbidden in Release) describes 17
  frames: the five sample levels at each tier one lock before their win, the won hero frame and the failed frame. Each
  description holds reference positions to 1/8 pixel, element counts, play values, the 26 palette colours and the 32
  material codes, as sorted-key JSON with a SHA-256 digest; `golden-frames.json` pins them
  (`STARLIGHT_SURVEYORS_WRITE_GOLDEN=1` rewrites it). The simulator draws the frames and checks the pixels at the
  reference points; a memory test runs 12 open-draw-warn-close cycles within 16 MB when run alone.
- **Command and CI.** `scripts/starlight_surveyors_regression.py` (`--dry-run`, `--skip-simulator`) runs the host and
  simulator parts; CI runs the host part as "Starlight Surveyors regression (host)".

## In-app integration (feature 549, R02-G25-09)

- **Identifiers.** Every panel element has an identifier `experience.r02-g25.starlight-surveyors.<name>`. The 57 names
  are pinned in `StarlightSurveyorsControls.identifierNames`: 44 written once as literals (the level description's
  `target` among them), `failure` twice on the failure line and the explanation, never shown together, and 12 gimbal
  names from four templates over x, y and z.
- **Interface tests.** `STSPlayUITests` opens the candidate in the one app and wins level 1 through the panel alone:
  the tutorial dismissed, Turn X + to 240°, Turn Z - to 275°, Zoom - to 2×, then Lock and Commit, with actions left
  9 → 8 → 7 → 6. It then checks:
  - "Won" and "Best: 3 of 3 stars";
  - level 2 open;
  - the progress kept over a relaunch.

  `STSReplayUITests` replays the solved level step by step to "Step 5 of 5" and stops back to the campaign. Both run in
  the serial release-check chunk `h4`.
- **Stored examples.** Both are registered with the app, which restores them into schema 3:
  - `schemaOneExample()`: level 1 after one turn of gimbal x down (47 → 46 steps, 1 of 9 actions spent);
  - `schemaTwoExample()`: level 1 solved with 4 actions and 2 stars, no trace (kept unverified), frontier 2.

  App unit tests also open the candidate through the registry and engine, win level 1 by its certified plan, compare
  the `STS` pins with the Core and confirm it is not available without the testing argument.
- **Builds.** The app compiles in debug and release for the simulator with the game linked. The release symbol check
  confirms the test-only golden source and scenarios are absent. The solver regression passes for 100 of 100 levels.

## Device preparation (feature 550, R02-G25-10)

Nothing here touches a device. `docs/apps/starlight-surveyors/device-rows.json` defines:
- the device scenario set: the 11 standard and game scenarios and `fixture-level-1-solved`;
- rows STS-D1 … STS-D9 for D1, D2 and D3 (the ledger's DEV1/2/3-R02-G25 rows):
  - launch and first frame;
  - frame pacing and frame time per tier;
  - memory and thermal state with the round-two stress session;
  - touch feel and touch-to-frame latency (the gestures of feature 544);
  - sound heard and haptics felt (STS-D5 quotes the spoken win announcement);
  - a non-gating VoiceOver walk-through;
  - progress across a real termination;
  - the panel journeys in the app (STS-D8);
  - the teaching panel on iPhone and iPad (STS-D9: layout, legibility and the hint search's frame cost).

Every row is "pending device campaign". The rows cover the open {device} tasks of features 543 … 549 and UA-F13's
measurements. `scripts/check_device_rows.py --experience r02-g25.starlight-surveyors` (release step
`device-rows-r02-g25`) keeps the definition true. The written plan is `docs/apps/starlight-surveyors/device-campaign.md`.
D3 stays on iPadOS 26.5.
