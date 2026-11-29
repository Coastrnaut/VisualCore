# Crystal Quarry (R02-G24)

Experience `r02-g24.crystal-quarry` (free), a puzzle of rock and buried gems: the player chooses cleavage planes, plans
splits of the rock's convex chunks along them and lifts loose pieces away, then commits the plan, so that every target
gem node lies open to the air while the rock left behind still stands on its bed. Code lives in
`Packages/ExperiencesRound02/CrystalQuarry`; this page grows with each feature of R02-G24. Every rule is decided exactly
on integers on one lattice cross-section of the rock; the catalog's 0.008333 s timestep and the 3-D look belong to the
presentation of later features.

## Rule kernel (feature 531, R02-G24-01)

- **Lattice and chunks.** 4 … 12 by 4 … 10 cells named (column, row) from the top left, the open face above row 0 and
  the bed below the last row; four neighbours (N, E, S, W). Each cell belongs to the nearest of 3 … 12 seeds by squared
  distance, ties to the lower seed index; every chunk is edge-connected; 0 … 3 seeds are bedrock (the quarry floor) and
  their chunks touch the bottom row. A piece is named by its first cell in (row, column) order.
- **Planes and splits.** 2 … 16 cleavage planes, all between cell centres: horizontal (row < k), vertical
  (column < k), rising (column + row < k) and falling (column − row < k). A split divides one piece into its cells on
  each side (both non-empty); its energy cost is the number of edge-adjacent cell pairs of the piece it separates.
- **Gems.** 2 … 16 gem nodes, 1 … 8 of them targets (all critical) plus other critical nodes, joined by 1 … 24 seams
  (within three cells), some critical. A split crosses a seam when both its nodes lie in the split piece on different
  sides. A cell is exposed when its north side is the open face or a neighbour lies in a lifted piece; the side walls
  and the bed are never open. A piece is supported when it holds a bottom-row cell or touches a supported piece.
- **The judge.** `commit` evaluates the plan: splits in plan order (`energy` when a split costs more than the energy
  left, energy 1 … 99; `gem` when it crosses a critical seam), lifts in ascending piece-name order (`gem` when a lifted
  piece holds a critical node), then `collapse` (a remaining piece unsupported), then `buried` (a target not exposed);
  otherwise won.
- **Actions.** `select(plane)` and `rotate` (the next direction present) choose the plane; `split(cell)` and
  `lift(cell)` each spend one action of a budget of 1 … 24 (refused `r02-g24.action`, or `r02-g24.budget` with none
  left); `unsplit` (the last split) and `unlift` never refund; commit spends nothing and ends the level. The commit
  report (pieces, energy spent and left, lifts, support graph, exposed nodes and seams, the first failure and the
  predicted outcome) and its words follow every action. Undo and redo are exact.
- **Life and stored form.** Stages loading, tutorial, playing, paused, won, failed, result; records with previous and
  next fingerprints replay a play exactly; the level's stored form is JSON schema 1 with sorted keys and a SHA-256
  fingerprint, re-checked on decode in a fixed order (`r02-g24.malformed`, `.newer-schema`, `.level`). The rules are an
  R02-F23 `PuzzleRules` (`CrystalQuarryPuzzle`) over plans, with moves `split(cell, plane)` and `lift(cell)`.

## Content pipeline (feature 532, R02-G24-02)

- **Manifest.** The 100 entries of the archived design (`CrystalQuarryManifest`): 20 levels per band, planned seeds,
  budgets 8 … 19, five control emphases and five required concepts, 20 each.
- **Generator.** Candidate c of an entry draws from the derived seed: the lattice, seeds and bedrock, the cleavage
  planes, a plan of the band's length (splits, then lifts, the emphasised kind first), then targets among the cells the
  plan exposes, other gems in kept pieces, seams within three cells and critical parts the plan respects; energy is the
  plan's cost plus the band's slack (at least 1). A candidate is kept only when the solver's minimal plan has exactly
  the band's length (2, 2, 3, 3, 4), its rock differs from the previous level's and its fingerprint is new.
- **Solver.** Breadth-first over plans (splits ordered, lifts a set) by action count, judged by the kernel's commit,
  ordered by a loss (16 per buried target, 1 024 on energy, gem or collapse), with its work counted against 50 000; the
  per-depth counts are the minimality proof. The highest work in the catalog is 1 840.
- **Witnesses and catalog.** `docs/games/crystal-quarry/levels/NNN.witness.json` holds each level, its actions with a
  state digest and play fingerprint after each, the terminal report (exposed seams, targets, pieces, support graph,
  energy, chunk grid and adjacency), the counterexample with its nearest miss, the difficulty and the skipped
  candidates; decoding re-verifies everything. The catalog digest
  `eae8c1a8ae29f99abd7fb1a23096ad4a792bd0038e43ee87d8ec8bb1607501ef` is pinned in a test.

## Hero renderer (feature 533, R02-G24-03)

- **Scene.** The lattice is a vertical slab in the plane y = 0, extruded to y −0.2 … 0.2 with its front face toward the
  camera; one fit rule per level (s = min(1.9 / W, 1.5 / H)) puts cell (c, r)'s front-face centre at
  ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s). A fixed authored perspective (eye (0, −3.2, 1.6), target
  (0, 0, 0.75)) keeps the box x −1.05 … 1.05, y −0.36 … 0.32, z −0.38 … 2.1 inside the view with a 5 % margin for
  aspects 0.4 … 2.5. Painter's order with depth testing off: the backdrop gradient, the quarry floor and the parting
  grooves, the remaining pieces cell by cell (slate or hatched bedrock faces, bevels, chunk edges, zigzag fracture
  lines), the seam ribbons, the gems (star targets, ringed critical gems, round plain gems), the dashed plane lines
  (the selected one solid), the lifted pieces with their outlines, sparkle and dust, the energy gauge, pips and actions
  bars, and the additive glow.
- **Lift.** Before a commit the planned lifts are drawn raised 0.05 as a ghost with dashed outlines; after a commit the
  pieces part and the lifted ones rise 0.45 · f, f a smoothstep over 0.5 s (1 at once under Reduce Motion and after
  restoring a committed play, 0 after undo, `level.next` or reset). The lift fraction is presentation state, never in
  the digest or the payload; a won commit is final (the kernel refuses an undo after a win).
- **Tiers.** `level-0` (3 bevel segments, 48 sparkle, 64 dust, 2 glow shells), `level-1` (1, 24, 32, 1) and `level-2`
  (square edges, no particles, no glow), within 40,000, 20,000 and 10,000 board vertices and 3,000 glow vertices on the
  12 × 10 extreme; every element centre is the same at every tier.
- **Materials.** GLSL ES 3.00 board and glow programs (7 uniform slots each, no samplers, two constant-bounded loops, a
  fixed hash, the constant key light (−0.4, −0.6, 0.7)); the 27 palette colours are generated from the Swift palette;
  the material code (30 codes), a value and a broken mark travel in `a_uv.x`; fracture zigzags are cut in the shader
  from straight quads. Reduce Motion stops moving elements through `u_motion`; the blaze of a win is limited through
  `u_won = wonLight(won:limit:)` and the glow gain by `u_glowLimit` (Reduce Flashing). A failed program falls back to
  the unlit renderer with the level-2 geometry in flat palette colours, keeping the reason.
- **Candidate.** `CrystalQuarryExperienceCore` adapts the kernel (ten controls with declared ranges, refusals
  `r02-g24.not-whole` and `r02-g24.plane`, digest domain `r02-g24.crystal-quarry.v1`, snapshot schema 1
  `{level, records}`); its certified-candidate table is copied from the witnesses' skipped counts. It is registered in
  the one app as a candidate (not available) with 100 levels and the pinned catalog digest; simulator tests check
  frames of levels 1, 21, 41, 61 and 81 at every tier, at opening and after the certified plan's commit, against the
  CPU reference.

## Gameplay spatial interaction (feature 534, R02-G24-04)

- **Picking.** A touch is picked analytically through the drawn camera, orbit included, in the reverse of the painter's
  order: each lifted piece (its own gems first, then its cells at their drawn height), then the gems of the remaining
  pieces (projected radius grown by 12 points), then the cells' projected front-face squares; the gauge plate, pips and
  actions bars are empty space, and so is unusable input. A finger point is read on the slab by casting it onto the
  front face (y = −0.2) and converting to fractional cell-centre coordinates, so directions and planes never depend on
  the orbit.
- **Cleavage stroke.** A press on any slab target becomes a stroke after 16 points. Its angle in lattice coordinates
  picks horizontal, rising, vertical or falling (45° sectors; within 5° of a boundary it is ambiguous and sends
  nothing); the plane is the level's plane of that direction nearest to the segment's midpoint (k − 0.5 rule, ties to
  the lower k). The split cell is the cell under the touch-down point. While held, a ghost fracture (dashed zigzags)
  shows the split the kernel would make, with its cost, energy left, crossed seams and verdict; release sends
  `plane.select` (only when another plane is selected) and `cell.split`, both or neither, and undo takes them back one
  record at a time.
- **Taps, presses and inspection.** A tap on a plain cell of a loose piece lifts it, on a lifted piece puts it back; a
  tap on a gem, on bedrock or on any cell outside playing inspects it in the kernel's words (a ring marks it); a press
  previews the lift or put-back as a dashed outline and sends it on release over the same piece. Every preview applies
  the actions to a copy of the play with the kernel's own `apply`.
- **Orbit and panel.** Two fingers orbit around (0, 0, 0.75) within yaw ±60° and pitch −20° … +35°, the camera refitted
  so the slab, lifted pieces and gauges keep a 5 % margin at aspects 0.4 … 2.5; a double tap on empty space or "Reset
  view" returns to the authored view. The panel keeps every action (cursor, Plane −/+, Rotate, Split, Unsplit, Lift,
  Unlift, Commit, Undo, Redo, Next level, Inspect at cursor, Inspect: none, Reset view), and all 100 certified levels
  are won through it. Preview, inspection and orbit are presentation state, never in the digest; the snapshot schema
  stays 1. Refusals are logged with their reason code and the level number.

## Teaching and progression (feature 535, R02-G24-05)

- **Tutorial.** Levels 1 … 3 open with a three-step tutorial in plain panel text — cleave, lift, recover — advanced by
  the first accepted split or lift, a second accepted split or lift in the opening, or the level's end; selecting,
  rotating, taking back, undo and redo never move it, and "Dismiss tutorial" ends it.
- **Hints.** "Hint" reveals three levels: the kind of step, then the direction and quarter of the slab, then the exact
  plane and piece in the level's words. While the plan follows the certified witness the hint is its next move (a plane
  selection first when the split needs one); otherwise a breadth-first search of at most two actions over the puzzle's
  moves, judged by the kernel and bounded at 2,000 plans, finds the first win or says so. The search runs off the main
  actor and a stale search never owns the hint.
- **Failure explanation.** A failed commit is explained in the kernel's own words (energy, a cleaved or carried
  critical gem, an unsupported piece, a buried target) followed by "Undo the last action or retry the level."
- **Progress.** Level 1 is open; a campaign win opens the next level. Stars count accepted split and lift records,
  undone ones included: 3 at the certified length (2, 2, 3, 3 or 4 by band), 2 within two more, else 1; the best result
  is kept. A daily level is (days from 2026-01-01 × 3) mod 100 + 1 and plays even while locked; practice raises the
  budget to 24 on a copy of the level and awards nothing. `level.next` goes to the next open level and no longer wraps
  from 100. Locked levels and impossible dates are refused as `r02-g24.locked` and `r02-g24.date`.
- **Versioning.** The snapshot is schema 2 `{level, mode, progress, records, tutorial}` with digest domain
  `r02-g24.crystal-quarry.v2` over level, play fingerprint, progress and mode; a schema-1 snapshot migrates to levels 1
  … its level open, campaign mode and the level's first tutorial step. The panel has 15 controls.

## Polish and accessibility (feature 536, R02-G24-06)

- **Feedback.** Each accepted change, outcome and refusal is planned by `CrystalQuarryFeedbackPlan` from the old and
  new core: splits, take-backs, lifts, put-backs, undo and redo are announced as state with a selection haptic and the
  progress words (targets exposed, energy left, whether committing would win, actions left); a win or a failure is an
  outcome with a success or warning haptic; every refusal code reads a full sentence, which also replaces the panel's
  refusal line. Selecting or rotating a plane, previews, cursor moves and inspections are never announced, and an
  outcome is held for 0.5 s so a later state or refusal never replaces it. The presenter keeps a feedback log.
- **VoiceOver.** The cursor column and row and the selected plane are adjustable elements with values in words; every
  button has a label and a value; a summary element reads the quarry's state. Panel text uses system styles, button
  rows wrap into a column at accessibility sizes, and the panel keeps a 520-point readable width on iPad.
- **Comfort settings.** `CrystalQuarryLights` fades the glow (0.7 playing, 1 won, 0.35 failed), the won blaze and each
  glow shell over 0.15 s, or 0.45 s under Reduce Flashing; the glow mesh is rebuilt on its own at 1/32 steps. Under
  Reduce Motion or Reduce Flashing the lift shows at once and nothing moves between actions.
- **Sound.** Off by default and held by the presenter (saved from R02-G24-07). An audition tone by cursor column plays
  a fifth when the cursor's piece can be split or lifted and a 3 Hz beat when it cannot; an ambient loop is built from
  targets exposed, energy left, actions left and the stage, with at most 6 partials. No recorded audio is used.

## Persistence and replay (feature 537, R02-G24-07)

- **Traces.** Each result keeps its least actions spent, its stars and the winning trace: the splits and lifts still in
  the final plan, in the order they were accepted, each written with its piece's name cell, a `select(plane)` before
  each split whose plane is not the one then selected, then the one commit, plus `verified`. A campaign or daily win
  replaces a stored result only when it spends fewer actions; practice and replay record nothing.
- **Reconciliation.** On restore every traced or verified result is replayed on a fresh play of its certified level
  (`CrystalQuarryReconciliation`): it is kept only if every action is accepted, the play wins on the last action, the
  trace equals the replayed play's winning trace, the replay spends no more than the stored actions and the stars match
  the rule; otherwise it is dropped, counted and announced once. A trace longer than 64 actions never verifies. The
  frontier is restored as saved, so dropping a result never closes a level.
- **Schema 3.** The snapshot adds the trace and `verified` to each result, the mode `replay(level)` and the sound choice
  (`"sound"`, in `==` but never in the digest; digest domain `r02-g24.crystal-quarry.v3`); 1 → 2 → 3 migrations keep
  results unverified and the sound off; schema 4 or newer is refused by the shared store. The panel has 19 controls.
- **Replay.** `replay.start [level]`, `replay.step` and `replay.stop` step through a verified trace action by action;
  every other action is refused (`r02-g24.replay`), stepping past the end is refused (`r02-g24.replay-end`), a level
  without a verified trace cannot be replayed (`r02-g24.no-replay`), and a replayed win claims no stars. A save taken
  mid-replay restores only when its records are an exact prefix of that trace.
- **Sound setting.** `settings.sound [0 … 1]` stores the sound choice in the state; the presenter applies it on open and
  when it changes.

## Regression net (feature 538, R02-G24-08)

- **Solver regression.** For all 100 levels the generated level equals its witness part by part, the witness replays
  to a win on exactly its final commit (not before) with its fingerprints, plan digests and report, and the solver
  returns exactly the witness's actions with its counts below the plan's depth, nearest miss and work, within its work
  bound of 50,000 (counted, never timed). Sixteen kinds of alteration on levels 1, 41 and 81 are each detected and
  named ("level N: <part> differs"): eleven level parts (the lattice size, a chunk seed's cell, the bedrock set, a
  cleavage plane, a node's cell or kind, a seam's endpoint or critical flag, the energy, the action budget, the
  tutorial flag), plus a plan action, a witness action, fingerprint or plan digest, and the counterexample's count. On
  levels 1 and 41, whose seams join every pair of nodes, the seam-endpoint alteration removes a seam, since any moved
  endpoint would repeat a seam the level rules refuse. Ten tests of ten levels each.
- **Golden frames.** `CrystalQuarryGolden` exists only in debug and automation builds and is forbidden in Release. It
  describes 17 frames:
  - levels 1, 21, 41, 61 and 81 at three tiers, after their certified plans but not the commit;
  - the hero frame (level 1 committed and won);
  - the failed frame (level 1 after an immediate commit, failing `buried`).

  Each description holds projected positions in eighths of a pixel (the largest chunk, every gem, every critical ring,
  the selected plane, the first fracture, every lifted piece, the gauge margin and the first actions bar), element
  counts (gauge ticks from `gaugeTicks(_:)`), the stage, energy and actions values, the whole palette and the material
  table. The descriptions are pinned with SHA-256 digests in `golden-frames.json`, rewritten only with
  `CRYSTAL_QUARRY_WRITE_GOLDEN=1`. The simulator draws the same frames and checks them with the feature-533
  tolerances.
- **Memory.** Twelve open–draw–warn–close cycles stay within 16 MB of the first; the bound is asserted only when the
  memory class runs alone with `TEST_RUNNER_CRYSTAL_QUARRY_MEMORY_ISOLATED=1`. The board scene holds no GPU objects
  after each close and each memory warning.
- **CI and local command.** CI's round-two half b runs "Crystal Quarry regression (host)".
  `python3 scripts/crystal_quarry_regression.py` runs the host and simulator parts and prints one summary line for
  each (`--dry-run`, `--skip-simulator`).

## In-app integration (feature 539, R02-G24-09)

- **Identifiers.** Every panel element has an identifier `experience.r02-g24.crystal-quarry.<name>`. The 51 names are
  pinned in `CrystalQuarryControls.identifierNames` and each is used once, except `failure`, which sits on the failure
  line and on the explanation, never shown together.
- **Interface tests.** `CQPlayUITests` opens the candidate in the one app and wins level 1 through the panel alone:
  the tutorial dismissed, Column + to column 3 (the first plane already selected), then Split, Lift and Commit. It then
  checks:
  - "Won" and "Best: 3 of 3 stars";
  - level 2 open;
  - the progress kept over a relaunch.

  `CQReplayUITests` replays the solved level step by step to its won end and stops back to the campaign. Both run in
  the serial release-check chunk `g4`.
- **Stored examples.** Both are registered with the app, which restores them into schema 3:
  - `schemaOneExample()`: level 1 after one rotate, the selection on rising plane 3;
  - `schemaTwoExample()`: level 1 solved with 3 actions and 2 stars, no trace (kept unverified).

  App unit tests also open the candidate through the registry and engine, win level 1 by its certified plan, and
  confirm it is not available without the testing argument.
- **Builds.** The app compiles in debug and release for the simulator with the game linked. The release symbol check
  confirms the test-only golden source and scenarios are absent. The solver regression passes for 100 of 100 levels.

## Device preparation (feature 540, R02-G24-10)

Nothing here touches a device. `docs/apps/crystal-quarry/device-rows.json` defines:
- the device scenario set: the 11 standard and game scenarios and `fixture-level-1-solved`;
- rows CQ-D1 … CQ-D8 for D1, D2 and D3 (the ledger's DEV1/2/3-R02-G24 rows):
  - launch and first frame;
  - frame pacing and frame time per tier;
  - memory and thermal state with the round-two stress session;
  - touch feel and touch-to-frame latency (the gestures of feature 534);
  - sound heard and haptics felt (CQ-D5 quotes the spoken win announcement);
  - a non-gating VoiceOver walk-through;
  - progress across a real termination;
  - the panel journeys in the app (CQ-D8).

Every row is "pending device campaign". The rows cover the open {device} tasks of features 533, 534 and 536 … 539 and
UA-F13's measurements. `scripts/check_device_rows.py --experience r02-g24.crystal-quarry` (release step
`device-rows-r02-g24`) keeps the definition true. The written plan is `docs/apps/crystal-quarry/device-campaign.md`.
D3 stays on iPadOS 26.5.
