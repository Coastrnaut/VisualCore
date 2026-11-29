# Erosion Painter (R02-G23)

Experience `r02-g23.erosion-painter` (free), a puzzle of rain and stone: the player raises and lowers ground, cuts
spillways and places rain clouds over a small desert table-land, then runs the erosion, so that the water carves a
target canyon without wearing away the protected ridges or flooding the basin. Code lives in
`Packages/ExperiencesRound02/ErosionPainter`; this page grows with each feature of R02-G23. Every rule is decided
exactly on integers on a square grid; the catalog's 0.016667 s timestep belongs to the presentation of later features.

## Rule kernel (feature 521, R02-G23-01)

- **Grid.** 4 … 16 by 4 … 16 cells named (column, row) from the top left; four neighbours numbered clockwise from
  north (N, E, S, W); whole-number heights between a bedrock floor (0 … 59) and a ceiling (up to 60); 1 … 3 outlets on
  the edge, protected ridge cells with guarded heights, flood basin cells and a target canyon (each canyon cell's target
  drain direction and target height).
- **Routing.** Each epoch (1 … 32) every cloud (0 … 8 fixed, up to 6 placed) rains a (1 … 8); each non-outlet cell
  drains to the neighbour of greatest strict drop (ties to the lower direction); a cell with no strictly lower
  neighbour is a pit, where water pools; outlets drain off the land. Cells are visited in descending height (ties in
  ascending (row, column)), so every donor comes before its receiver and the flow accumulates exactly.
- **Erosion.** Capacity q · flow; a cell erodes min(k · flow, capacity left, its drop to the receiver) and passes the
  load on; a pit keeps all it receives; outlets export ground. All changes of an epoch apply together at its end. As
  flow only grows downstream, a load never exceeds a non-pit cell's capacity, so ground is deposited only at pits.
- **Ledger.** Ground on the grid + the reserve + ground exported is conserved exactly: a raise takes one unit from the
  reserve (0 … 64), a lower or a spillway (−2) returns it.
- **The judge.** After routing `flood` (a basin pit receives water; nothing of that epoch applied), after the epoch
  `ridge` (a ridge below its guard); after the last epoch `drainage` (more than t_d canyon cells draining elsewhere than
  their target on the final heights, t_d 0 … 2), then `depth` (a canyon height off its target by more than t_h,
  0 … 4); otherwise won.
- **Actions.** `raise(cell)`, `lower(cell)`, `spillway(cell)` (editable cells, within floor, ceiling and reserve),
  `rain(cell)` and `clearRain(cell)` each spend one action of a budget of 1 … 24 (refused `r02-g23.action`, or
  `r02-g23.budget` with none left); the run spends nothing and ends the level. The erosion report (every epoch's
  heights, drains, flow, erosion, deposition and export, the final heights and drains, the ledger, the basin water, the
  first failure and the predicted outcome) and its words follow every action. Undo and redo are exact.
- **Life and stored form.** Stages loading, tutorial, playing, paused, won, failed, result; records with previous and
  next fingerprints replay a play exactly; the level's stored form is JSON schema 1 with sorted keys and a SHA-256
  fingerprint, re-checked on decode in a fixed order (`r02-g23.malformed`, `.newer-schema`, `.level`). The rules are an
  R02-F23 `PuzzleRules` (`ErosionPainterPuzzle`) over arrangements; play and puzzle share one rule for legal moves.

## Content pipeline (feature 522, R02-G23-02)

- **Rain sites.** A level may declare 2 … 12 rain sites; clouds are then placed only there (refused "not a rain site"),
  which bounds the move space the solver must search. A level without rain sites keeps feature 521's stored form and
  fingerprint.
- **Manifest and generator.** The 100 archived entries (bands 1 … 5, budgets 8 … 19) each draw seeded candidates: a
  table-land falling toward one bottom-edge outlet with seeded bumps, editable cells, rain sites, one fixed rain cell,
  the band's rain, rate, capacity and epochs, and a winning plan of the band's length (1, 2, 3, 3, 4 actions). The plan
  is run; the canyon is taken from the cells it leaves draining toward a neighbour (always including the most changed
  cell), the ridges from cells whose height never fell (guard = their lowest height) and the basin from cells never a
  wet pit. Candidates are skipped when the level is refused (including a start that already wins), the grid repeats the
  previous level's, a shorter plan wins or the plan does not replay; at most 4 096 candidates.
- **Solver.** Breadth-first over arrangements by action count, each depth expanded in ascending loss (16 × drainage
  misses beyond the tolerance + 4 × depth misses beyond the tolerance + 1 024 for flood or ridge), reachability checks,
  a counted work bound of 20 000; the first win is minimal and the per-depth counts below it are the proof. A lean
  judge on flat arrays, equal to the kernel's report by test, makes the search about three times faster; every plan is
  replayed through the play.
- **Witnesses and catalog.** `docs/games/erosion-painter/levels/NNN.witness.json` (schema 1): the level, the plan and
  `run`, per-action state digests and play fingerprints, the terminal erosion report (the material ledger and the outlet
  drainage graph, canyon depths, ridge heights, basin water), the counterexample with its nearest miss, the difficulty
  and the candidates skipped; edited, newer or unbalanced witnesses are refused. The catalog digest is pinned and the
  witness length keeps the standard progression rule (band means 1, 2, 3, 3, 4).

## Hero renderer (feature 523, R02-G23-03)

- **Scene.** The terrain lies on a square board of side 1.9 centred at (0, 0.05), fitted by one rule per level (cell
  side s = 1.9 / max(W, H)); a height h stands at z(h) above the plane, capped at 64 units. A fixed authored perspective
  (eye (0, −2.3, 3.0), target (0, −0.2, 0.35)) keeps the box z 0 … 1.6 inside the view with a 6 % margin for aspects
  0.4 … 2.5. Painter's order with depth testing off: the dusk sky (gradient with a sunset band at 0.62 of its height and
  hashed weather wisps), the bedrock and skirt, then cell by cell the walls, the mesa tops (violet shadow into vermilion
  by t, a wet gloss by F / F_max) and their overlays (sediment stipple, basin hatching, the dashed canyon outline with
  its chevron and ghost profile, ridge crests and guard lines), the turquoise water streaks and fall strips with moving
  dashes, pools in wet pits, rain from the clouds, the outlet notches, the clouds with their anchors, then the material
  ledger gauge, the pips and the actions bars, and the additive glow.
- **Purity.** The presenter draws only `ErosionPainterSceneSnapshot`, made by the adapter from the play; the shown
  epoch is presentation state, never in the digest; tiers, time and failures never change the kernel.
- **Tiers.** `level-0` (tops of 4 × 4 sub-quads with bevelled rims, dash factor 3, 6 rain streaks per cloud, 64 weather
  particles, 2 glow shells), `level-1` (2 × 2, bevelled, 1, 4, 32, 1) and `level-2` (one quad per top with vertical
  walls, one dash, 2 streaks, no particles, no glow). On the 16 × 16 extreme the board meshes measure 23,235, 14,609
  and 8,420 vertices against budgets of 48,000, 24,000 and 12,000; every element centre is the same at every tier and
  the presenter logs tier changes.
- **Materials.** GLSL ES 3.00 board and glow programs (7 uniform slots each, no samplers, two constant-bounded loops, a
  fixed hash, the 26 palette colours generated from the Swift palette); the material code (29 codes), a value and a
  broken mark travel in `a_uv.x`; strata bands every 2 height units are cut from world z; flats are cut out by signed
  distance. Reduce Motion stops every moving element through `u_motion`; the glow gain is capped by `u_glowLimit`. A
  failed program falls back to the unlit renderer with the level-2 geometry in flat palette colours, keeping the
  reason.
- **Candidate.** `ErosionPainterExperienceCore` adapts the kernel (ten controls with declared ranges, refusals
  `r02-g23.not-whole` and `r02-g23.epoch`, digest domain `r02-g23.erosion-painter.v1`, snapshot schema 1
  `{level, records}`), registered in the one app as a candidate (not available) with 100 levels and the pinned catalog
  digest; simulator tests check frames of levels 1, 21, 41, 61 and 81 at every tier against the CPU reference.

## Gameplay spatial interaction (feature 524, R02-G23-04)

- **Picking.** `ErosionPainterPicker` projects the drawn snapshot through the drawn camera
  (`ErosionPainterSceneGeometry.camera(aspect:orbit:)`, the view orbit included) and tries the parts drawn last first:
  the actions bars and the pip row (empty space), the ledger gauge's plate (the finger cast onto z = 0), a placed or
  fixed cloud within its main dome's projected radius grown by 12 points, a cell by the projected square of its top at
  the shown height (cells in the reverse of their drawing order, so a tall mesa in front hides the cell behind it), else
  empty space.
- **Gestures.** `ErosionPainterGestureController` turns touches into actions with feature 514's constants (tap under 10
  points and 0.5 s, drag from 16 points, double tap within 0.35 s and 22 points). A press on a cell previews the current
  tool's change (raise, lower, spillway or rain) or, on a placed cloud, the clear (`ErosionPainterPreview`: the kernel's
  own erosion report for the changed arrangement, or its refusal, drawn as dashed ghost streaks) and sends exactly one
  `cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain` or `cell.clear` on release over the same cell; a refused
  change is still sent once so its refusal is shown. A drag from a placed cloud previews the move (`cell.clear` of the
  source, then `cell.rain` of the cell under the finger) and sends both only when the kernel accepts both; released off
  the board it sends the clear alone; a fixed cloud does not move. A tap on a cell the tool cannot change inspects it (a
  marker ring and the kernel's words), a second tap clears it. The gauge shows the epoch under the finger by tap or
  scrub (`erosion.show`, presentation only, any stage). Two fingers orbit the view (90° per view width, 60° per view
  height) within yaw ±60° and pitch −20° … +35°, re-fitted with the 5 % margin; a double tap on empty space returns to
  the authored view. Kernel actions are produced only while playing; otherwise the gesture says why. The tool,
  preview, inspection and orbit never enter the digest; an opening, `level.next`, a reset or a restore returns them to
  their defaults.
- **Panel parity.** The panel keeps every control (cursor, Raise, Lower, Spillway, Rain, Clear rain, epochs, Run, Undo,
  Redo, Next level) and gains four tool buttons (never a segmented picker), "Apply at cursor", "Inspect: none" with the
  inspected cell's words, the preview's verdict in words and "Reset view". A host test wins all 100 certified levels
  through the panel's actions within their budgets; simulator wiring tests drive scripted pointer events through the
  presenter.

## Teaching and progression (feature 525, R02-G23-05)

- **Hints.** `ErosionPainterHints` gives the certified witness's remaining actions while the current arrangement equals
  the arrangement after a prefix of the witness (edits summed per cell, clouds as a sorted set) and the actions left
  cover the rest, so exact hints from every opening replay the witness (1 … 4 actions) and win all 100 levels with the
  certified count; otherwise it searches at most two legal arrangement moves from the current arrangement in the
  puzzle's fixed order, one before two, at most 2,000 arrangements judged with the lean judge (a catalog level's
  two-action space is at most 756). The hint escalates from the kind of change ("Raise the ground", "Lower the
  ground", "Cut a spillway", "Place a rain cloud", "Clear a rain cloud") to where (the cell's quarter of the board) to
  the exact action ("Cut a spillway at (2, 1)"); a winning arrangement says to run the erosion; no plan says so and
  suggests undo or retry. The prefix rule replaces feature 515's set test because raises and lowers on one cell sum
  into one edit.
- **Failure text.** `ErosionPainterFailureExplanation` uses the level's own failure words (a flooded basin, a ridge worn
  below its guard, drainage off the target, a canyon off its depth, with cell, epoch, heights, flows and tolerances,
  numbers grouped), capitalised, followed by "Undo the last action or retry the level."
- **Tutorial.** Levels 1 … 3 show three instructions (shape the land; carve the canyon without flooding the basin or
  wearing a ridge, then run; what fails a run), each advancing when done (an accepted arrangement action, then a second
  one or the level's end, then the level's end); dismissible; undo, redo and showing an epoch never move it back.
- **Progress.** Stars by actions spent (undone ones included) against the certified plan's actions (3 at most, 2
  within two more, else 1), level 1 open and a campaign win opening the next (no wrap after 100; a fresh opening of
  level N opens 1 … N), five bands of 20; the daily level is (days since 2026-01-01 × 7) mod 100 + 1 and is playable
  while still locked without opening it; practice raises the budget to 24 without stars or unlocks. The snapshot is
  schema 2 (digest domain `r02-g23.erosion-painter.v2`) with a migration from schema 1; locked means not yet won,
  never paid for.
- **Panel.** The panel shows the tutorial step with "Dismiss tutorial", "Show a hint" with the hint at its level (1 … 3,
  reset by any play change; the search runs off the main actor with a generation counter so a stale search never owns
  the hint), the failure explanation, the band ("Band b of 5"), the goal ("Win in at most k actions for 3 stars", "1
  action" in the singular), the best stars, the modes (Campaign, Daily from the presenter's local date, Practice) and
  buttons over the open levels with "Play level"; refusals read in words and their codes are logged.

## Polish and accessibility (feature 526, R02-G23-06)

- **Feedback.** `ErosionPainterFeedbackPlan` turns the old and new adapter core into one announcement (kind and text)
  and one haptic through the shared route: each accepted raise, lower, spillway, rain, clear, undo or redo is a `state`
  announcement ("Raised (c, r). t of n canyon cells on target, running now would win, a actions left.") with a
  selection haptic; a win ("The water carves the target canyon. Level won spending a actions, k of 3 stars.") and a
  failure (feature 525's explanation) are `outcome`s with success and warning haptics; level and mode changes are
  `level` announcements; refusals are one capitalised sentence (`rejection`, error haptic), shown in the panel too. The
  presenter keeps a feedback log beside the tier and refusal logs.
- **Comfort.** `ErosionPainterLights` eases the glow (0.7 playing, 1 won, 0.35 failed), the won look and each glow
  shell (outlets, the first four wet pools, the canyon outlines once won) over 0.15 s, 0.45 s under Reduce Flashing; the
  water dashes, pool ripples, rain and weather hold still under Reduce Motion or Reduce Flashing. Under Reduce Flashing
  no eased element crosses half its range more than 3 times a second and every one-way fade takes at least 0.4 s.
- **Sound.** Off by default: the cursor cell's audition (220 Hz × 2^(2·min(column, 7)/12), a clean fifth where a change
  can be made, a 3 Hz beat where not) and an ambient loop from the canyon cells on target, the ridges held, the actions
  left and the stage, synthesized in code and played only while wanted, on screen and active.
- **Panel.** Every control has a label and a value in words; the cursor column and row and the shown epoch are
  adjustable; a summary element reads the actions left, the progress, the cursor cell, the shown epoch and the level;
  Dynamic Type up to the largest accessibility size, rows wrapping into a column, at most 520 points wide on iPad.

## Persistence and replay (feature 527, R02-G23-07)

- **Traces.** Each result keeps its least actions spent, its stars and the winning trace: the effective raise, lower,
  spillway, rain and clearRain actions of the play that earned it (undone actions left out), then the run, plus
  `verified`. A campaign or daily win replaces a stored result only when it spends fewer actions; practice and replay
  record nothing.
- **Reconciliation.** On restore every traced or verified result is replayed on a fresh play of its certified level
  (`ErosionPainterReconciliation`): it is kept only if the play wins, the trace spends no more than the stored actions
  and the stars match the rule; otherwise it is dropped, counted and announced once. A trace longer than 64 actions, a
  refused action, an action after the run or a failing run never verifies. The frontier is restored as saved.
- **Schema 3.** The snapshot adds the trace and `verified` to each result, the mode `replay(level)` and the sound choice
  (`"sound"`, in `==` but never in the digest; digest domain `r02-g23.erosion-painter.v3`); 1 → 2 → 3 migrations keep
  results unverified and the sound off; schema 4 or newer is refused by the shared store.
- **Replay.** `replay.start [level]`, `replay.step` and `replay.stop` step through a verified trace action by action;
  the shown epoch can be scrubbed at any step; every other action is refused (`r02-g23.replay`), and a replayed win
  claims no stars. A save taken mid-replay restores only when its records are an exact prefix of that trace.
- **Sound setting.** `settings.sound [0 … 1]` stores the sound choice in the state; the presenter applies it on open and
  when it changes.

## Regression net (feature 528, R02-G23-08)

- **Solver regression.** For all 100 levels the generated level equals its witness part by part, the witness replays
  to a win on exactly its final run (not before) with its fingerprints, digests and report, and the solver returns
  exactly the witness's actions with its count below the plan's depth, nearest miss and work, within its work bound of
  20,000 (counted, never timed). Eighteen kinds of alteration on levels 1, 41 and 81 are each detected and named
  ("level N: <part> differs"): fifteen level parts (a starting height, an editable cell, a canyon cell's target height or
  drain, a ridge's guard, a basin cell, an outlet, a rain site, a fixed cloud, the erosion rate, the capacity, the
  epochs, the rain amount, the reserve, a tolerance, the action budget or cloud limit), plus a plan action, a witness
  action, fingerprint or digest, and the counterexample's count. Ten tests of ten levels each.
- **Golden frames.** `ErosionPainterGolden` exists only in debug and automation builds and is forbidden in Release. It
  describes 17 frames:
  - levels 1, 21, 41, 61 and 81 at three tiers, after their certified edits but not the run, with the epochs run shown;
  - the hero frame;
  - the failed frame (level 1 after an immediate run).

  Each description holds projected positions in eighths of a pixel (the grid centre, the highest top, the outlet
  notches, the ridges, the first basin cell, the clouds, the largest streak's midpoint, the ledger margin and the first
  actions bar). It also holds element counts, the shown epoch, the epochs run, the ledger's ground, reserve and export,
  the actions left, the whole palette and the material table.

  The descriptions are pinned with SHA-256 digests in `golden-frames.json`. The file is rewritten only with
  `EROSION_PAINTER_WRITE_GOLDEN=1`. The simulator renders the same frames and checks them with the feature-523
  tolerances.
- **Memory.** Twelve open–draw–warn–close cycles stay within 16 MB of the first. The bound is asserted only when the
  memory class runs alone with `TEST_RUNNER_EROSION_PAINTER_MEMORY_ISOLATED=1`. The board scene holds no GPU objects
  after each close and each memory warning.
- **CI and local command.** CI's round-two half b runs "Erosion Painter regression (host)".
  `python3 scripts/erosion_painter_regression.py` runs the host and simulator parts and prints one summary line for
  each (`--dry-run`, `--skip-simulator`).

## In-app integration (feature 529, R02-G23-09)

- **Identifiers.** Every panel element has an identifier `experience.r02-g23.erosion-painter.<name>`. The 55 names
  are pinned in `ErosionPainterControls.identifierNames` and each is used once, with two exceptions:
  - the four tool buttons give theirs through `toolButton(…, name:)`;
  - `failure` sits on the failure line and on the explanation, which are never shown together.
- **Interface tests.** `EROPlayUITests` opens the candidate in the one app and wins level 1 through the panel alone:
  Column + and Row + to column 3, row 2, then Spillway, then Run. It then checks:
  - "Won" and "Best: 3 of 3 stars";
  - level 2 open;
  - the progress kept over a relaunch.

  `EROReplayUITests` replays the solved level to its end and stops back to the campaign. Both run in the serial
  release-check chunk `f4`.
- **Stored examples.** Both are registered with the app, which restores them into schema 3:
  - `schemaOneExample()`: level 1 after a raise of the editable cell at column 4, row 1;
  - `schemaTwoExample()`: level 1 solved with 2 actions and 2 stars, no trace.

  App unit tests also open the candidate through the registry and engine, win level 1, and confirm it is not available
  without the testing argument.
- **Builds.** The app compiles in debug and release for the simulator with the game linked. The release symbol check
  confirms the test-only golden source and scenarios are absent. The solver regression passes for 100 of 100 levels.

## Device preparation (feature 530, R02-G23-10)

Nothing here touches a device. `docs/apps/erosion-painter/device-rows.json` defines:
- the device scenario set: the 11 standard and game scenarios and `fixture-level-1-solved`;
- rows ERO-D1 … ERO-D8 for D1, D2 and D3 (the ledger's DEV1/2/3-R02-G23 rows):
  - launch and first frame;
  - frame pacing and frame time per tier;
  - memory and thermal state with the round-two stress session;
  - touch feel and touch-to-frame latency (the gestures of feature 524);
  - sound heard and haptics felt (ERO-D5 quotes the spoken win announcement);
  - a non-gating VoiceOver walk-through;
  - progress across a real termination;
  - the panel journeys in the app (ERO-D8).

Every row is "pending device campaign". The rows cover the open {device} tasks of features 523, 524 and 526 … 529 and
UA-F13's measurements. `scripts/check_device_rows.py --experience r02-g23.erosion-painter` (release step
`device-rows-r02-g23`) keeps the definition true. The written plan is `docs/apps/erosion-painter/device-campaign.md`.
D3 stays on iPadOS 26.5.
