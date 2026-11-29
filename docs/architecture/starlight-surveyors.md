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
