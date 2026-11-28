# Mycelium Architect (R02-G22)

Experience `r02-g22.mycelium-architect` (free), a puzzle of living fungal networks: the player seeds filaments from a
root, places nutrients that pull growth toward them and blockers that turn it away from toxin, then advances the growth
pulses, so that the glowing veins join every terminal within a branch-weight limit without touching toxin or running out
of nutrient. Code lives in `Packages/ExperiencesRound02/MyceliumArchitect`; this page grows with each feature of
R02-G22. Every rule is decided exactly on integers on a square lattice; the catalog's 0.016667 s timestep belongs to the
presentation of later features.

## Rule kernel (feature 511, R02-G22-01)

- **Lattice.** A board of 4 … 32 by 4 … 32 cells named (column, row) from the top left; eight directions numbered
  clockwise from north; Chebyshev distance. Features: one root, 1 … 6 terminals, rocks, toxins and 0 … 8 fixed
  nutrients, never two on one cell.
- **Field.** f(c) = Σ s · max(0, R − distance) over unconsumed nutrients (strength s 1 … 8, reach R 1 … 16), at most
  1 792 per cell.
- **Growth.** Each pulse (1 … 128) moves the growing tips in ascending number one cell, to the admissible neighbour (on
  the board, not a rock or blocker, not grown, no corner cut between two obstacles; toxins admissible) of greatest score
  (f(t) − f(c)) − κ·turn − ο·obstacles around t (κ, ο 0 … 8; turn 0 … 4 in 45° steps); ties go to the smaller turn,
  then the lower direction number; a tip with nothing admissible or a negative best score goes dormant. Seeds start
  tips at the root in ascending direction; a tip stepping onto a nutrient consumes it and a new tip starts there a
  quarter turn clockwise. Orthogonal segments weigh 2, diagonal 3; the network is a tree of at most 2 048 nodes.
- **The judge.** Before each step `starved` when the step would take the branch weight above the nutrient budget
  (2 … 4094; nothing grown), after it `toxic` when it entered toxin; after growth `unreached` (the lowest-numbered
  terminal not in the network), then `overweight` (above the limit); otherwise won.
- **Actions.** `nutrient(cell)`, `blocker(cell)` (on empty cells, within the level's limits of 0 … 6), `clear(cell)`,
  `seed(direction)` and `unseed(direction)` (up to 1 … 4 seeds; starting seeds locked) each spend one action of a budget
  of 1 … 24 (refused `r02-g22.action`, or `r02-g22.budget` with none left); the run spends nothing and ends the level.
  The growth report (field, every step with its score, the network in growth order with pulses and parents, the node
  count, the total weight, each terminal's reach pulse and path weight, the first failure and the predicted outcome)
  and its words follow every action. Undo and redo are exact.
- **Life and stored form.** Stages loading, tutorial, playing, paused, won, failed, result; records with previous and
  next fingerprints replay a play exactly; the level's stored form is JSON schema 1 with sorted keys and a SHA-256
  fingerprint, re-checked on decode in a fixed order (`r02-g22.malformed`, `.newer-schema`, `.level`). The rules are an
  R02-F23 `PuzzleRules` (`MyceliumArchitectPuzzle`) over arrangements; play and puzzle share one rule for legal moves.

## Content pipeline (feature 512, R02-G22-02)

- **Sites.** A level may declare 2 … 12 placement sites; nutrients and blockers are then placed only there (refused
  "not a site"), which bounds the move space the solver must search. A level without sites keeps feature 511's stored
  form and fingerprint. Every catalog level declares sites.
- **Manifest and generator.** The 100 planned entries (20 per band, budgets 8 … 19) are a table with provenance.
  Candidate c of entry n draws from its planned seed: the board, root, rocks and toxins, fixed nutrients, field and
  penalties, sites, a winning plan of the band's length p (1, 2, 3, 3, 4; the emphasised kind first) and the starting
  seeds; the winning arrangement is grown, the latest-grown cells (never sites or fixed nutrients) become the terminals,
  and budget and limit follow from the grown weight plus the band's slack. Candidates are skipped when the growth is
  toxic, starved or too small, the level rules refuse them, the board repeats the previous level's, the minimal plan is
  not p, or the plan does not win through the play; at most 1 024 candidates (measured: at most 349).
- **Solver.** Breadth-first over arrangements by action count with a loss order (16 × the distance from each unreached
  terminal to the network, the excess weight, 1 024 for a toxic or starved run) and reachability checks; the first win
  is minimal and the arrangements at each smaller depth, all judged and none winning, are the proof. Work is counted
  and bounded at 20 000.
- **Witnesses and catalog.** `docs/games/mycelium-architect/levels/NNN.witness.json` holds the level, the actions,
  per-action state digests, the play fingerprints, the terminal growth report, the counterexample with the nearest miss,
  the difficulty and the skipped candidates; they are rewritten only with `MYCELIUM_ARCHITECT_WRITE_WITNESSES=1` and
  compared byte for byte otherwise. The catalog digest over the 100 fingerprints is pinned; witness lengths keep the
  standard progression rule (band means 1, 2, 3, 3, 4). The whole catalog generates in about 9 s on a debug host build.

## Hero renderer (feature 513, R02-G22-03)

- **Scene.** The board lies in the plane z = 0, fitted by one rule per level (cell side s = 1.9 / max(W, H), the board a
  square of side 1.9 centred at (0, 0.05)), seen from a fixed authored perspective (eye (0, −1.9, 2.8), target
  (0, −0.3, 0), fitted with a 5 % margin for aspects 0.4 … 2.5). Drawn in painter's order with depth testing off: the
  cave backdrop with hashed spores, the floor and grid, sites, violet toxin pools, rocks with copper veins, blockers,
  copper nutrient orbs, the emerald vein tubes of every segment grown up to the shown pulse (tapering from 0.16·s at the
  root to 0.06·s by path weight, pulsing outward with time), blooms where nutrients were consumed, hyphae fuzz and spores
  (beneath the caps, so decoration never hides them), seed sprouts, the root cap and the terminal caps (open and lit when
  reached), then the weight gauge with its limit tick, the terminal pips and the actions bars, and the additive glow.
- **Purity.** The presenter draws only `MyceliumArchitectSceneSnapshot`, made by the adapter from the play; the shown
  pulse (`growth.show`) is presentation state, never in the digest; tiers, time and failures never change the kernel.
- **Tiers.** `level-0` (tubes of 8 sides, caps of 16 segments, 6 fuzz strands, 24 spores, 2 glow shells), `level-1`
  (6, 12, 3, 12, 1) and `level-2` (4, 8, none); everything else is identical; the presenter logs tier changes.
- **Materials.** GLSL ES 3.00 board and glow programs (7 uniform slots each, no samplers, bounded loops, a fixed hash);
  the material code, a value and a broken mark travel in `a_uv.x`; flats are cut out by signed distance. A failed
  program falls back to the unlit renderer with the level-2 geometry in flat palette colours, keeping the reason.
- **Candidate.** `MyceliumArchitectExperienceCore` adapts the kernel (cell nutrient, blocker and clear, root seed and
  unseed, growth run and show, undo, redo, next level; digest domain `r02-g22.mycelium-architect.v1`; snapshot schema 1),
  registered in the one app as a candidate (not available) with 100 levels and the pinned catalog digest; simulator
  tests check frames of levels 1, 21, 41, 61 and 81 at every tier against the CPU reference.

## Gameplay spatial interaction (feature 514, R02-G22-04)

- **Picking.** `MyceliumArchitectPicker` projects the drawn snapshot through the drawn camera
  (`MyceliumArchitectSceneGeometry.camera(aspect:orbit:)`, the view orbit included) and tries the parts drawn last first:
  the actions bars and the terminal pip row (empty space), the weight gauge's plate (the finger cast onto z = 0), a
  sprout within 12 points of its projected segment but outside the root's projected cap (later directions first), the
  root within its projected cap radius grown by 12 points, a cell by the cast point, else empty space. Inside the cap
  the root outranks the sprouts: they end only 0.04·s beyond it, and a seed drag must be able to start on a seeded
  level.
- **Gestures.** `MyceliumArchitectGestureController` turns touches into actions with feature 504's constants (tap under
  10 points and 0.5 s, drag from 16 points, double tap within 0.35 s and 22 points). A press on an empty site or a
  placed item previews the current tool's placement or the clear (`MyceliumArchitectPreview`: the kernel's own growth
  report for the changed arrangement, or its refusal, drawn as dashed ghost veins) and sends exactly one
  `cell.nutrient`, `cell.blocker` or `cell.clear` on release under 16 points; a refused change is still sent once so
  its refusal is shown. A drag from the root previews and sends `root.seed` in the direction nearest the cast travel
  (at least 0.5·s); a drag from a sprout released on the root sends `root.unseed`. A tap on another cell inspects it
  (a marker ring and the kernel's words), a second tap clears it; taps on the root or a sprout explain the drag. The
  gauge shows the pulse under the finger by tap or scrub (`growth.show`, presentation only, any stage). Two fingers
  orbit the view (90° per view width, 60° per view height) within yaw ±60° and pitch −20° … +35°, re-fitted with the
  5 % margin; a double tap on empty space returns to the authored view. Kernel actions are produced only while playing;
  otherwise the gesture says why. The tool, preview, inspection and orbit never enter the digest; an opening,
  `level.next`, a reset or a restore returns them to their defaults.
- **Panel parity.** The panel keeps every control (cursor, direction, Nutrient, Blocker, Clear, Seed, Unseed, Run,
  Undo, Redo, pulses) and gains two tool buttons (Nutrient tool and Blocker tool, never a segmented picker), "Place at
  cursor", "Inspect cursor", "Inspect: none" with the inspected cell's words, the preview's verdict in words and "Reset
  view"; every kernel action goes through the presenter, which shows refusals in words and keeps their bare codes in
  `refusalLog` (at most 64). A host test wins all 100 certified levels through the panel's actions within their
  budgets; simulator wiring tests drive scripted pointer events through the presenter.

## Teaching and progression (feature 515, R02-G22-05)

- **Hints.** `MyceliumArchitectHints` gives the certified witness's remaining actions while the arrangement lies on the
  way from the start to the certified arrangement (for placed nutrients, placed blockers and seeds alike, everything in
  both is present and nothing outside either) and the actions left cover them, so exact hints from every opening
  replay the witness (1 … 4 actions) and win all 100 levels with the certified count; otherwise it searches at most two
  legal arrangement moves from the current arrangement in the puzzle's fixed order, one before two, at most 2,000
  arrangements judged (a catalog level's two-action space is at most 1,190). The hint escalates from the kind of change
  ("Place a nutrient", "Place a blocker", "Clear a placed nutrient or blocker", "Seed a filament from the root", "Remove
  a seeded filament") to where (a cell's quarter of the board, a direction's side) to the exact action ("Place a
  nutrient at (c, r)", "Seed a filament to the north-east"); a winning arrangement says to run the growth; no plan says
  so and suggests undo or retry. The presenter runs the search off the main actor with a generation counter so a stale
  search never owns the hint.
- **Failure text.** `MyceliumArchitectFailureExplanation` uses the level's own failure words (a tip grown into toxin, a
  tip out of nutrient, a terminal not reached, a network over its weight limit, with tip or terminal, cell, pulse and
  numbers grouped), capitalised, followed by "Undo the last action or retry the level."
- **Tutorial.** Levels 1 … 3 show three instructions (place a nutrient or seed from the root; reach every terminal
  within the limits, then run; what fails a run), each advancing when done (an accepted arrangement action, then a
  second one or the level's end, then the level's end); dismissible; undo, redo and showing a pulse never move it back.
- **Progress.** Stars by actions spent (undone ones included) against the certified plan's actions (3 at most, 2
  within two more, else 1), level 1 open and a campaign win opening the next (no wrap after 100; a fresh opening of
  level N opens 1 … N), five bands of 20; the daily level is (days since 2026-01-01 × 11) mod 100 + 1 and is playable
  while still locked without opening it; practice raises the budget to 24 without stars or unlocks. The snapshot is
  schema 2 (digest domain `r02-g22.mycelium-architect.v2`) with a migration from schema 1; locked means not yet won,
  never paid for.
- **Panel.** The panel shows the tutorial step with "Dismiss tutorial", "Show a hint" with the hint at its level (1 … 3,
  reset by any play change), the failure explanation, the band ("Band b of 5"), the goal ("Win in at most k actions
  for 3 stars", "1 action" in the singular), the best stars, the modes (Campaign, Daily from the presenter's local date,
  Practice) and a stepper over the open levels with "Play level"; refusals read in words ("That change was refused:
  that level is not open yet.") and their codes are logged. The one-line status keeps its short failure words
  ("Failed: …"), which the feature-513 render tests assert, while the panel and the description show the full
  explanation.

## Polish and accessibility (feature 516, R02-G22-06)

- **Feedback.** `MyceliumArchitectFeedbackPlan.after(old:new:)` turns each change of the adapter core into one
  announcement and one haptic through the shared route: a placement ("Nutrient placed at (c, r)."), a clear, a seed
  ("Filament seeded to the north-east."), an unseed, undo and redo, each followed by the terminals reached, whether
  running now would win or fail and the actions left (`state`, selection); a won run (`outcome`, success, with the
  actions spent and stars outside practice), a failed run (the failure explanation, `outcome`, warning), a level or
  mode change (`level`) and refusals as sentences (`rejection`, error); the run plans only its outcome; showing a
  pulse, moving the cursor, previews, tools, inspection and the view plan nothing. The presenter keeps a feedback log
  beside the tier log and the refusal log; the panel shows the same refusal sentence.
- **Comfort.** `MyceliumArchitectLights` eases the glow (0.7 playing, 1 won, 0.35 failed), the won look and each glow
  shell (the root, each terminal reached at the shown pulse, each bloom shown), keyed by element, over 0.15 s (0.45 s
  under Reduce Flashing, a started fade finishing before it turns back) by the frame clock's elapsed time; the glow
  mesh takes each shell's eased level as its factor (nil levels give the feature-513 mesh bit for bit) and is rebuilt
  when a level crosses a 1/32 step. Under Reduce Motion or Reduce Flashing the vein pulses, toxin ripples, fuzz and
  spores hold their time-zero places, so the board is still between actions; the Reduce Flashing glow cap stays.
  Host tests sample a scripted win and adversarial flicker every 1/60 s: at most 3 half-range crossings per second and
  every half-range fade at least 0.4 s. The presenter settles the lights at once on the first frame and whenever a
  frame's time is equal to or earlier than the last frame's (an off-screen still drawn after live frames, or two stills
  at one time), so a still never shows a half-finished fade; live frames, whose clock always advances, fade as above.
- **Sound.** Off by default. The cursor cell's audition is 220 Hz × 2^(2·min(column, 7) / 12) with a fifth when a
  change can be made there, else a 3 Hz beat, 0.6 s; the ambient loop (`MyceliumArchitectSoundRecipe`) is built from
  the actions left (root step), the quarters of the terminals reached, the network's weight against its limit and the
  stage (an octave and swells when won, halved when failed), at most 6 partials with whole cycles, rebuilt only when
  it changes; it plays exactly while the choice is on, the controls are on screen and the scene is active.
- **Panel.** Every control has a label and a value in words; the cursor's column and row ("column c of W, <the cell in
  words>", counted from 1), the direction ("direction north-east, 2 of 8") and the shown pulse ("pulse p of P") are
  adjustable and presentation only; a summary element ("Network") reads the actions left, the progress in words, the
  cursor cell, the shown pulse and the level; a Sound toggle (off by default); rows become columns at accessibility
  text sizes; at most 520 points wide on iPad. The unlit fallback draws the won look in colours (veins and luminous
  caps brightened as the board shader does at `u_won` 1), blended by the eased won level. A preview's refusal keeps
  feature 514's lower-case words ("Preview refused: …"); a sent refusal shows the announced sentence.

## Persistence and replay (feature 517, R02-G22-07)

- **Saves.** The one app's shared saved-state store writes the snapshot atomically; schema 3 is `{"level", "mode",
  "progress", "records", "sound", "tutorial"}` (digest domain `r02-g22.mycelium-architect.v3` over the level, the play
  fingerprint, the progress with its traces and the mode) and migrates from schema 1 and 2 (2 → 3: every result an
  empty trace, unverified, sound off). The shown pulse, the cursor, the tool, previews, the inspected cell, the hint
  level, the view and the eased lights are presentation and are not saved.
- **Reconcilable scores.** A campaign or daily win stores the winning trace: the effective nutrient, blocker, clear,
  seed and unseed actions in order (an undone action left out unless redone), then the run. On restore
  `MyceliumArchitectReconciliation` replays every trace (at most 64 actions) on a fresh play of its certified level and
  keeps the result only when it wins, spends at most the recorded actions and its stars match the stars rule; the
  frontier is restored as saved. Dropped results are counted (`reconciliationDropped`, never digested) and announced
  once ("n saved results could not be checked and were removed.").
- **Replay.** `replay.start [level]` opens mode `replay(level)` for a level with a verified trace (else
  `r02-g22.no-replay`) with the pulses run shown; `replay.step` applies the next action (finally the run;
  `r02-g22.replay-end` after it) and shows the pulses run again; `replay.stop` returns to the campaign; showing a pulse,
  dismissing the tutorial and the sound setting stay allowed, other play actions are refused (`r02-g22.replay`, "Stop
  the replay first."), nothing is recorded and no stars are claimed. A save taken mid-replay restores only when its
  records are the start of that trace. The panel offers "Replay best solution", Step and Stop with the position
  ("Replay: step k of n").
- **Settings.** The sound choice is saved through `settings.sound [0 … 1]` (the panel's Sound toggle), snapshotted but
  never digested, and applied by the presenter when the experience opens or the choice changes; a reset and a migrated
  save turn it off.

## Regression net (feature 518, R02-G22-08)

- **Solver regression.** For all 100 levels the generated level equals its witness part by part, the witness replays
  to a win on exactly its final run (not before) with its fingerprints, digests and report, and the solver returns
  exactly the witness's actions with its count below the plan's depth, nearest miss and work, within its work bound of
  20,000 (counted, never timed); sixteen kinds of alteration on levels 1, 41 and 81 (a terminal, toxin, rock, fixed
  nutrient, site or root cell, the growth strength or reach, the curvature or obstacle penalty, the pulses, the nutrient
  budget, the weight limit, the action budget, the seed limit or a starting seed, a plan or witness action, a
  per-action fingerprint or digest, the counterexample's count) are each detected and named ("level N: <part>
  differs"). Ten tests of ten levels.
- **Golden frames.** `MyceliumArchitectGolden` (debug and automation builds only; forbidden in Release) describes 17
  frames (levels 1, 21, 41, 61 and 81 at three tiers after their certified actions but not the run with the full growth
  shown, the hero frame and the failed frame of level 1 after an immediate run) by projected positions in eighths of a
  pixel (the root, the terminals, the first site, the weight gauge's left end, the first actions bar and the first
  terminal pip of the gauge row), element counts, the shown pulse, pulses run, weight, limit and actions left, the whole
  palette and the material table, pinned with SHA-256 digests in `golden-frames.json` and rewritten only with
  `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1`. The simulator renders the same frames and checks them with the feature-513
  tolerances.
- **Memory.** Twelve open–draw–warn–close cycles stay within 16 MB of the first (asserted when the memory class runs
  alone with `TEST_RUNNER_MYCELIUM_ARCHITECT_MEMORY_ISOLATED=1`), and the board scene holds no GPU objects after each
  close and memory warning.
- **CI and local command.** CI's round-two half b runs "Mycelium Architect regression (host)";
  `python3 scripts/mycelium_architect_regression.py` runs the host and simulator parts with one summary line each
  (`--dry-run`, `--skip-simulator`).

## In-app integration (feature 519, R02-G22-09)

- **Identifiers.** Every panel element has an identifier `experience.r02-g22.mycelium-architect.<name>`; the 56 names
  are pinned in `MyceliumArchitectControls.identifierNames` and each is used once (the failure explanation now has its
  own `explanation`, apart from the failure line's `failure`; the level line carries none).
- **Interface tests.** `MYCPlayUITests` opens the candidate in the one app, wins level 1 through the panel alone
  (Direction + to east, Seed, then Run) with "Every terminal was reached and opened." and "Best: 3 of 3 stars", sees
  level 2 open and keeps the progress over a relaunch; `MYCReplayUITests` replays the solved level to its end and stops
  back to the campaign. They run in the serial release-check chunk `e4`; the namespace is `MYC` because `MA` belongs to
  Microscopic Aurora.
- **Stored examples.** `schemaOneExample()` (level 1 after a nutrient on the site at column 6, row 1) and
  `schemaTwoExample()` (level 1 solved with 2 actions and 2 stars) are registered with the app, which restores both into
  schema 3; app unit tests also open the candidate through the registry and engine, win level 1 and confirm it is not
  available without the testing argument.
- **Builds.** The app compiles in debug and release for the simulator with the game linked; the release symbol check
  confirms the test-only golden source and scenarios are absent; the solver regression passes for 100 of 100 levels.

## Device preparation (feature 520, R02-G22-10)

Nothing here touches a device. `docs/apps/mycelium-architect/device-rows.json` defines the device scenario set (the 11
standard and game scenarios and `fixture-level-1-solved`) and rows MYC-D1 … MYC-D8 for D1, D2 and D3 (the ledger's
DEV1/2/3-R02-G22 rows): launch and first frame, frame pacing and frame time per tier, memory and thermal state with the
round-two stress session, touch feel and touch-to-frame latency (the gestures of feature 514), sound heard and haptics
felt, a non-gating VoiceOver walk-through, progress across a real termination and the panel journeys in the app (MYC-D8
reads the panel's win text). Every row is "pending device campaign" and covers the open {device} tasks of features
513, 514 and 516 … 519 and UA-F13's measurements; `scripts/check_device_rows.py --experience r02-g22.mycelium-architect`
(release step `device-rows-r02-g22`) keeps it true. The written plan is `docs/apps/mycelium-architect/device-campaign.md`;
D3 stays on iPadOS 26.5.
