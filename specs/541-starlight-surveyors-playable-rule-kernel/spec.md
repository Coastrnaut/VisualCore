# Feature Specification: R02-G25-01 — Starlight Surveyors: playable rule kernel

**Feature Branch**: `541-starlight-surveyors-playable-rule-kernel` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G25-01 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2501-###,
SC-R02G2501-###, T-R02G2501-###

**Input**: User description: the archived R02-G25-01 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Implement deterministic state transition and exact win/failure evaluation" for Starlight Surveyors, with the
canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/541-starlight-surveyors-playable-rule-kernel`; FR-R02G2501-###,
  SC-R02G2501-###, T-R02G2501-###.
- **Packaging (ADR-0009):** Starlight Surveyors is experience R02-G25 (`r02-g25.starlight-surveyors`, free) inside the
  single VisualCore app. The source's `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore`
  become the experience module `Packages/ExperiencesRound02/StarlightSurveyors`; this feature adds its pure Core with
  tests. Catalog registration, adapter and renderer come in later features of R02-G25 and its gate X-R02-G25. No app
  target, bundle identifier, XcodeGen scheme or per-game store listing is created.
- **Superseded parts of the source prompt:** the price and "no IAP" (free under the shared purchase controller); the
  Round 2 lock and per-round device campaign (ImplementationLock-100). The content count 82 (the catalog's "82
  solver-certified stages") is a milestone inside the levels of R02-G25-02: the canonical catalog is the archived
  100-level manifest (`python3 scripts/planning_index.py levels --experience R02-G25`: 20 levels in each of bands
  1 … 5, moves budgets 8 … 19, control emphases `inspect parallax`, `commit alignment`, `rotate observatory`,
  `align aperture` and `move sightline`, 20 levels each). **Device-only items:** none (pure logic). **Owner-only
  items:** none.
- **Exactness:** the source's law (camera basis R = Rz·Ry·Rx; each star projected into a normalized pinhole viewport
  with stable near-plane constraints) is evaluated in integer and fixed-point arithmetic: gimbal angles are whole
  steps, sines and cosines come from a fixed integer table carried in the source (never from platform trigonometry),
  the basis, the camera coordinates, the near-plane test, the viewport test and the aperture test are whole numbers
  or exact predicates, rounded half away from zero by round(n, D) = sign(n)·⌊(|n| + D/2)/D⌋, once for R (D = 16384²) and
  once for c (D = 16384), so every device projects the same sky the same way and a trace replays bit for bit. The
  catalog's 0.008333 s timestep is the presentation clock of later features; the kernel's "checkpoint ticks" are the
  checkpoints the player locks, it counts actions and never reads a clock.
- **Shared features used:** R02-F03 (numbers) and R02-F23 (puzzle contract: the kernel's rules are a puzzle
  contract, so R02-G25-02 can certify levels). R02-F22 (spatial controls and analytic picking) is used by the gesture
  feature R02-G25-04, not by this kernel.
- **Model:** feature 531 (Crystal Quarry's rule kernel) and feature 521 (Erosion Painter's) for structure, stored form,
  records, refusals and the plan-then-commit shape.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following the
shape of feature 531's answers (exact rule, measure, actions and limits, failure order and report, stored form and
puzzle contract) and the archived design of R02-G25 (round2.md 6.25.2: camera basis R = Rz·Ry·Rx, normalized pinhole
viewport with stable near-plane constraints; truth metric "reprojection residual and aperture intersection errors").
Facts checked read-only in committed code: the R02-F23 contract is `PuzzleRules` in
`Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleRules.swift` (associated `State` and `Move`, `rulesID` a
lowercase slug of at most 64 characters, `moves(in:)` always in the same order, `apply(_:to:)` nil when illegal,
`isSolved(_:)`; `FairnessBudget.maxBranching` at most 1,024; `PuzzleValidator.certify`); the fingerprint helper is
`StableHash.sha256Hex` in `VisualCoreMath`; seeded traces use `SeededRandom` (`VisualCoreSimulation`) as in
`CrystalQuarryCore`'s tests; `CrystalQuarryPlay` validates stage, previous fingerprint, action, then budget, undoes
by snapshot (actions spent included) and lets undo leave `failed`; `CrystalQuarryPuzzle` (rulesID
`r02-g24-crystal-quarry`) leaves unsplit, unlift and commit out of its moves. The archived 100-level manifest
(`python3 scripts/planning_index.py levels --experience R02-G25`, source round2.md 6.25.5) holds 20 levels per band
1 … 5 with moves budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17 and 16 … 19, and pairs each control emphasis with one
required and one kept-out constraint (20 levels each): `inspect parallax` (pinhole projection residual / bright rays
obscure aperture), `commit alignment` (three-axis rotation bounds / gimbal lock from Euler controls), `rotate
observatory` (aperture intersection / negative depth projection), `align aperture` (near-plane positive depth /
unreachable target ray), `move sightline` (target ray uniqueness / viewpoint affects win).

- Q: What exactly are the angles, the sine table, the basis and its rounding? → A: 72 steps per turn (5° each); x and z
  are 0 … 71 and wrap, y is −17 … 17 (±85°); a step of +1 turns +5° counter-clockwise looking from the positive axis
  toward the origin (right-handed). The source carries a literal table of the 19 sines of 0°, 5°, … 90° scaled by S =
  16384 and rounded to the nearest whole number; every other sine and cosine of the 72 angles follows by exact symmetry
  (sin(90° + a) = cos a, sin(−a) = −sin a), so sin 0 = 0, cos 0 = 16384 and the pose (0, 0, 0) gives exactly S·I. Rx,
  Ry, Rz are the standard right-handed rotation matrices on the table; R = Rz·Ry·Rx is computed exactly in 64-bit
  integers (scale S³) and rounded once to scale S by round(n, S²) = sign(n)·⌊(|n| + S²/2) / S²⌋ (half away from zero).
  Camera coordinates are c = Rᵀ·w for a star direction w (components −1024 … 1024, not all zero), rounded once to whole
  units by the same rule with divisor S; c_x is right, c_y up, c_z forward (the depth), which at pose (0, 0, 0) are
  world +x, +y, +z (the viewing frame right, up, forward is left-handed; presentation draws at (u, v) as given), so
  boundary fixtures can place c = w exactly. Platform trigonometry appears only in a test that checks every table entry
  within 0.5 of S·sin, and |sin² + cos² − S²| ≤ 23,171 (⌈S·√2 + 0.5⌉, the bound implied by half-unit entries) for all 72
  angles. Impact: FR-R02G2501-002, 003; SC-R02G2501-003.
- Q: How are projection, viewport, lens and near plane decided exactly, and what is "one unit"? → A: zoom settings
  are quarters q ∈ {4, 5, 6, 8, 10, 12, 16} (factor q/4, 1× … 4×); a level lists 1 … 7 of them ascending and its
  starting one. With depth d = c_z, a star is projected only when d > near (near 1 … 256); its position is
  u = q·c_x / (4d), v = q·c_y / (4d), kept as exact fractions. Inside the viewport ⟺ q·|c_x| ≤ 4d and q·|c_y| ≤ 4d.
  A lens has centre (Lx, Ly)/256 (−256 … 256) and radius r/256 (4 … 128) and must lie wholly in the viewport
  (|Lx| + r ≤ 256 and |Ly| + r ≤ 256, else the level is refused), so inside a lens implies inside the viewport. With
  N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)², inside the lens ⟺ N ≤ (d·r)²; the reprojection residual is
  N / (256·d)² and the aperture intersection error max(0, N − (d·r)²) / (256·d)², both exact (all terms fit in 64
  bits). Every boundary counts as inside; "one unit" means one unit of the integer compared: d = near (not projected) vs
  near + 1, q·|c| = 4d vs 4d + 1, N = (d·r)² vs (d·r)² + 1. Impact: FR-R02G2501-004, 014; SC-R02G2501-003, 004.
- Q: What is a checkpoint tick, in which order is the commit judged and what does each failure name? → A: a checkpoint
  tick is a locked checkpoint: the k-th lock holds the full pose (x, y, z, zoom) for checkpoint k, and commit judges
  the locked checkpoints in lock order, stopping at the first failure. On each: its pairs in level order — a star not
  projected fails `viewport` naming the star's depth against the near depth; a projected star outside the viewport
  fails `viewport` naming the edge (x first: right when c_x > 0 else left; then y: top or bottom) and the overshoot
  (q·|c| − 4d) / (4d) against 0; a star inside the viewport but outside its lens fails `aperture` naming the residual
  against r²/256² and the error; then glare: bright stars in ascending number against the checkpoint's lenses in pair
  order, the first bright star projected inside one fails `glare` naming the star, the lens and its residual against
  the radius squared. After the locked checkpoints, fewer locks than checkpoints fails `unfinished` naming checkpoint
  k + 1 and "k of n locked"; otherwise won. Plain stars (neither designated nor bright) are never judged. The report
  after every action holds, for each locked checkpoint and for the current pose against the next checkpoint to lock,
  every required star's depth, projected flag, position, residual and error, the glaring stars, the first failure and
  the predicted commit outcome, in words ("checkpoint 2: star 3 projects 1/4 beyond the right edge", "star 5 depth 12,
  not beyond near depth 16", "gimbal y at −15°", "zoom 2.5×", "star 1 upper-right quarter (5/16, 1/8)", "actions left
  4 of 11"); stars, lenses and checkpoints are numbered from 1 in words. Impact: FR-R02G2501-005, 013, 014;
  SC-R02G2501-004.
- Q: Which actions, refusals and budget rules exist? → A: action budget 1 … 24. `turn(axis, ±1)` turns a turnable
  gimbal one step (x and z wrap; y refused beyond ±17); `zoom(±1)` moves to the neighbouring listed setting (refused
  past either end); `lock` records the current pose as the next checkpoint (refused when all are locked; the same pose
  may be locked for consecutive checkpoints); `unlock` removes the last lock (refused with none); `commit` ends the
  level. Validation order as in feature 531: stage (not playing → `r02-g25.stage`), previous fingerprint
  (`r02-g25.stale`), action rules (`r02-g25.action`: axis not turnable, range, zoom end, lock or unlock count), then
  budget: only turn and zoom spend one action and only they are refused `r02-g25.budget` with none left; lock, unlock
  and commit spend nothing and commit is checked by stage and fingerprint only. Inspecting a star or lens is a query,
  never a recorded action. Undo and redo restore snapshots including actions spent (an undone turn returns its
  action; turning back the other way is a new, spending action); a new action clears redo; undo from failed returns
  to playing with the pose and locks before the commit, a redo commits again to the same failure; a won level is
  final; only resume is accepted while paused. Records (begin, dismissTutorial, pause, resume, showResult as own
  kinds) carry schema, level seed, position, kind, action and the fingerprints before and after; the play fingerprint
  is the SHA-256 hex of `{"actions":…,"failure":"…","level":"…","locks":[[x,y,z,q],…],"pose":[x,y,z,q],"schema":1,
  "stage":"…"}` (sorted keys, no whitespace). Impact: FR-R02G2501-006, 007, 008, 011; SC-R02G2501-001, 002.
- Q: What is the level's stored form, which levels are refused, and how is the puzzle contract shaped? → A: JSON schema
  1 with sorted keys: `budget`, `checkpoints` (1 … 6 lists of 1 … 4 [star, lens] pairs, 0-based), `difficulty` 1 … 5,
  `id`, `lenses` ([Lx, Ly, r], 1 … 8, distinct), `near`, `schema`, `seed`, `start` ([x, y, z]), `stars` ([x, y, z,
  kind], kind 0 plain, 1 designated, 2 bright; 2 … 24 stars, 1 … 8 designated, 0 … 4 bright), `turnable` (1 … 3 distinct
  axes ascending, 0 x, 1 y, 2 z), `tutorial`, `zoom` (starting setting) and `zooms`, stars and lenses in level order
  (their numbers); fingerprint = `StableHash.sha256Hex` of that JSON without whitespace, fingerprint excluded. Besides
  FR-R02G2501-001's rules a level is refused `r02-g25.level` when two stars lie on the same ray (cross product zero,
  positive dot), a lens leaves the viewport, a pair names a non-designated star, a designated star is required by no
  pair, or locking every checkpoint at the start pose and committing wins. Decode order as in feature 531: broken JSON →
  `malformed`, schema > 1 → `newer-schema`, schema < 1 or a missing field → `malformed`, a refused value → `level`,
  fingerprint mismatch → `malformed`. Puzzle contract (rulesID `r02-g25-starlight-surveyors`): the position is the pose,
  the locked poses and the actions spent; the moves, in this order, are turn x −, x +, y −, y +, z −, z + (turnable, in
  range and with actions left), zoom −, zoom + (a listed neighbour, with actions left), then lock; unlock and commit are
  not moves; solved means every checkpoint is locked and the commit wins. At most 9 moves, well within
  `FairnessBudget.maxBranching`. Impact: FR-R02G2501-001, 009, 010; SC-R02G2501-005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn the observatory until the starlight threads the lenses (Priority: P1) 🎯

A player sees a dark sky of point stars around a brass observatory with three nested gimbal rings, a square viewport
with a few round lens apertures marked on it, and a short list of numbered checkpoints, each naming which star's light
must pass through which lens. The player turns the gimbals step by step, changes the lens zoom, and when the stars sit
where the first checkpoint wants them, locks the orientation as that checkpoint; then turns on to the next. When the
alignment is committed, each locked checkpoint is judged in order, and the level is won when at every checkpoint every
required star projects inside the viewport, in front of the near plane, and inside its required lens, with no bright
star glaring through a lens in use.

**Why this priority**: this is the whole game.

**Independent Test**: from a constructed level, a known sequence of poses and locks wins on commit; after every action
the predicted camera coordinates, projections, residuals and outcome equal an independent computation.

**Acceptance Scenarios**:

1. **Given** a level and its known pose sequence, **When** the poses are set and locked and the alignment committed,
   **Then** the level is won.
2. **Given** any action sequence, **When** it is applied twice, **Then** every state and the outcome are the same.
3. **Given** a star or a lens, **When** the player inspects it, **Then** its depth in front of the observatory,
   whether it is projected, its viewport position, the lens it must reach at which checkpoints and its residual
   against that lens are reported in words, and nothing changes.

### User Story 2 - A star slips out of the viewport or misses its lens (Priority: P1)

Committing fails the level when, on a checkpoint, a required star lies on or behind the near plane or projects outside
the viewport, when it projects inside the viewport but outside its required lens, when a bright star glares through a
lens that checkpoint uses, or when a checkpoint was never locked. Each failure names its reason, the checkpoint, the
star (except `unfinished`), the lens (`aperture` and `glare` only) and the measured value against the allowed one; the
player can undo the commit and turn again.

**Independent Test**: scripted sequences end failed with the named reason on the commit.

**Acceptance Scenarios**:

1. **Given** a lock whose required star has q·c_x = 4d + 1 (one unit beyond the viewport's right edge), **When** the
   alignment is committed, **Then** the level fails `viewport` naming the checkpoint, the star, the edge and the
   overshoot 1/(4d).
2. **Given** a lock whose required star lies exactly on the near plane, **When** it is committed, **Then** the level
   fails `viewport` naming the star's depth against the near depth (a star on the near plane is never projected).
3. **Given** a failed commit, **When** the player undoes, **Then** play resumes with the pose and locks before the
   commit.

### User Story 3 - Undo, redo and replay (Priority: P1)

The player undoes and redoes every action exactly; a recorded trace replays to the same states everywhere.

**Independent Test**: 500 seeded traces replay identically; undo restores exact fingerprints.

### User Story 4 - The life of a level and its stored form (Priority: P2)

A level loads, may show a tutorial, plays, pauses and ends; levels have a versioned stored form that refuses damage.

**Independent Test**: the state machine refuses actions in the wrong stage; levels round-trip and damaged forms are
refused.

### Edge Cases

- **Turning the middle (y) gimbal to ±90°:** refused without cost; its range stops one step short, so the R = Rz·Ry·Rx
  basis never reaches gimbal lock and every pose has one set of angles.
- **Turning the outer (z) or inner (x) gimbal past a full turn:** wraps to the same angle; the pose and the fingerprint
  are those of the wrapped angle.
- **A star exactly on the near plane, or behind it (negative depth):** never projected; on a checkpoint that requires
  it the commit fails `viewport`; it never wraps around to the front.
- **A star exactly on the viewport edge or exactly on a lens rim:** counts as inside (q·|c| = 4d, N = (d·r)²); failure
  needs one more unit of the compared integer (4d + 1, (d·r)² + 1).
- **Zooming beyond the widest or narrowest lens setting:** refused without cost.
- **Locking more checkpoints than the level has, or locking while the budget is spent:** locking beyond the level's
  checkpoints is refused `r02-g25.action`; the same pose may be locked for consecutive checkpoints; locking spends no
  action, so a spent budget never prevents it.
- **Committing with checkpoints still unlocked:** allowed; the locked checkpoints are judged first, then the commit
  fails `unfinished` naming the first checkpoint not locked.
- **A bright star inside a lens the checkpoint does not use:** harmless; only lenses that checkpoint requires are
  guarded.
- **Two required stars that must use the same lens at the same checkpoint:** never accepted in a level (each lens
  carries at most one required star per checkpoint).
- **The action budget spent:** further turns and zooms are refused `r02-g25.budget`; locking, unlocking and
  committing are still allowed (spending the budget is not by itself a failure).
- **A level already won at its starting pose with every checkpoint locked there, or with no gimbal the player may
  turn:** never accepted.
- **Actions after the end:** every action is refused once the level is won or failed, except undo from failed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2501-001**: A level MUST define the stars (each a whole-number direction from the observatory, marked
  designated or bright), the lens apertures (round, each a centre and a radius in normalized viewport units), the
  viewport (the normalized square), the near depth, the lens zoom settings available and the starting zoom, the
  starting gimbal angles and which gimbals the player may turn, the ordered checkpoints (each a list of
  required star–lens pairs), the action budget and whether it shows a tutorial. A level is refused when a value is out
  of range, a star direction is the zero vector or repeated, a lens or a pair names something that does not exist, a
  lens carries two required stars on one checkpoint, a bright star is required, nothing can be turned, or the starting
  pose already satisfies every checkpoint. A level is also refused when two stars lie on the same ray (cross product
  zero, positive dot), a lens leaves the viewport (|Lx| + r > 256 or |Ly| + r > 256), two lenses are equal, a pair
  names a non-designated star, or a designated star is required by no pair.
- **FR-R02G2501-002**: The pose MUST consist of three gimbal angles in whole steps (inner x, middle y, outer z) and the
  lens zoom; 72 steps of 5° per turn, +1 = +5° counter-clockwise viewed from the positive axis; the x and z angles
  MUST wrap around a full turn (0 … 71); the y angle MUST stay strictly inside ±90° (−17 … 17); the zoom is one of the
  level's listed quarter settings.
- **FR-R02G2501-003**: The camera basis MUST be R = Rz·Ry·Rx built from a literal table of the 19 sines of 0° … 90° at
  scale 16384 extended to the 72 angles by exact symmetry; R MUST be computed exactly in 64-bit integers and rounded
  once to scale 16384 half away from zero, and each star's camera coordinates MUST be c = Rᵀ·w rounded once the same
  way (c_x right, c_y up, c_z depth), so equal poses always give equal coordinates.
- **FR-R02G2501-004**: A star MUST be projected only when its depth d is strictly greater than the near depth; a
  projected star's viewport position MUST be the pinhole projection u = q·c_x/(4d), v = q·c_y/(4d) for zoom setting
  q (quarters); inside-viewport (q·|c| ≤ 4d on both axes) and inside-lens (N ≤ (d·r)², with
  N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)²) MUST be decided by exact integer comparisons, with the boundary inside.
- **FR-R02G2501-005**: Locking MUST record the current pose as the next checkpoint; unlocking MUST remove the last
  locked checkpoint. Committing MUST judge the locked checkpoints in order, stop at the first failure and end the
  level: on a checkpoint, for each required pair in level order, failed `viewport` when the star is not projected or
  projects outside the viewport (the x edge before the y edge: right or left by the sign of c_x, then top or bottom;
  overshoot (q·|c| − 4d)/(4d)), failed `aperture` when it projects inside the viewport but outside its lens; then
  failed `glare` when a bright star (in ascending number, against the checkpoint's lenses in pair order) projects
  inside a lens the checkpoint requires; after the locked checkpoints, failed `unfinished` when a checkpoint was not
  locked; otherwise won. Plain stars are never judged. Each failure MUST name the checkpoint, the star (except
  `unfinished`), the lens (`aperture` and `glare` only) and the measured value against the allowed one (`unfinished`: k
  of n locked).
- **FR-R02G2501-006**: An action MUST turn one gimbal one step either way, change the zoom one setting either way,
  lock, unlock or commit; turning and zooming MUST spend one action; locking, unlocking and committing spend nothing;
  inspecting is a query, not an action; every action MUST be validated in the order stage, previous fingerprint,
  action (gimbal not turnable, range, zoom end, lock or unlock count), budget (turn and zoom only), and refused
  without change when invalid; commit is checked by stage and previous fingerprint only.
- **FR-R02G2501-007**: Undo and redo MUST restore exact states and fingerprints; replaying a record trace MUST
  reproduce every state.
- **FR-R02G2501-008**: The level's life MUST follow a defined state machine (loading, tutorial, playing, paused, won,
  failed, result); actions while paused are refused, never partly applied.
- **FR-R02G2501-009**: Levels MUST have a versioned stored form (schema 1) with a fingerprint (StableHash SHA-256 hex
  of the canonical JSON, sorted keys, no whitespace, fingerprint excluded); damaged, edited and newer forms MUST be
  refused; a later schema MUST migrate schema 1 forward.
- **FR-R02G2501-010**: The rules MUST be expressible as a puzzle contract (R02-F23) with rulesID
  `r02-g25-starlight-surveyors`, through an adapter whose position is the pose, the locked poses and the actions
  spent, whose moves are, in order, turn x−, x+, y−, y+, z−, z+, zoom−, zoom+ and lock (legal ones only; unlock and
  commit are not moves) and whose goal test is that every checkpoint is locked and the commit wins.
- **FR-R02G2501-011**: Invalid requests MUST be refused with stable reason codes `r02-g25.*`; existing modules
  unchanged.
- **FR-R02G2501-012**: The source's invariants this kernel owns (time, input budget, goal, repeatability, undo, failure
  honesty, stability, save, renderer purity) MUST each have a named direct test and a seeded neighbouring-input check.
- **FR-R02G2501-013**: Every star, lens, gimbal, checkpoint and measure MUST be identifiable without colour vision:
  the kernel names them in words (stars and lenses by number, gimbals by axis, angles in degrees, zoom as a factor,
  positions by viewport quarter and offset, depths, residuals, actions left).
- **FR-R02G2501-014**: The truth metric MUST be computed exactly and reported after every action, as the kernel's
  observability: for each locked checkpoint and for the current pose against the next checkpoint to lock, every
  required star's depth, projected flag and viewport position, its reprojection residual (squared distance from its
  lens centre, N/(256·d)²) and its aperture intersection error (max(0, N − (d·r)²)/(256·d)², zero when inside), the
  bright stars inside lenses in use, the first failure and the predicted outcome.

### Key Entities

- **Level**: stars (direction, designated or bright), lenses (centre, radius), near depth, zoom settings, starting pose,
  turnable gimbals, ordered checkpoints of star–lens pairs, action budget, tutorial flag, fingerprint.
- **Pose**: gimbal angles x, y, z in steps; zoom setting.
- **Projection**: per star at a pose: camera coordinates, depth, projected flag, viewport position (exact rational).
- **Alignment report**: per checkpoint and per required pair: viewport and lens verdicts, residual, intersection error;
  glare; first failure; predicted outcome.
- **Action**: turn gimbal, zoom, lock, unlock, commit, undo, redo (inspect is a query, not an action).
- **Play**: stage, pose, locked checkpoints, actions spent, records, undo and redo stacks, failure.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2501-001**: For 500 seeded constructed levels the known pose sequence wins and every refused action is
  refused with its named reason.
- **SC-R02G2501-002**: For 500 seeded action traces, replay reproduces every fingerprint and the outcome; undo of every
  action restores the exact earlier state.
- **SC-R02G2501-003**: Over 500 seeded runs, every basis, camera coordinate, near-plane verdict, projection, residual,
  intersection error and outcome equals an independent computation, and every fixed table entry lies within 0.5 of
  16384·sin, with |sin² + cos² − 16384²| ≤ 23,171 for all 72 angles.
- **SC-R02G2501-004**: Failure happens on the commit with the reason named, including one unit of the compared
  integer either side of the viewport edge (q·|c| = 4d vs 4d + 1), of a lens rim (N = (d·r)² vs (d·r)² + 1), of the
  near depth (d = near vs near + 1) and a bright star one unit either side of a lens in use.
- **SC-R02G2501-005**: Levels round-trip exactly; damaged, edited and newer forms are refused.
- **SC-R02G2501-006**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.

## Assumptions

- **Controls:** "drag gimbals" is turning one gimbal one step per action, "pinch zoom lens" is the zoom, "tap lock
  orientation" is locking the current pose as the next checkpoint; drag arbitration and the steppers are R02-G25-04.
  The manifest's `rotate observatory` (turn), `move sightline` (zoom: it moves every star's sightline across the
  viewport), `align aperture` (lock), `commit alignment` (commit) and `inspect parallax` (inspect) map to the actions.
- **Rule decisions** (informed choices; the plan may refine their exact constants, not their meaning):
  - Angles: 72 steps per turn (5° each); x and z wrap 0 … 71; y −17 … 17 (±85°), so the middle gimbal of Rz·Ry·Rx
    never reaches ±90° ("gimbal lock from Euler controls" stays outside the admissible zone). A level lists 1 … 3
    turnable gimbals.
  - Table: a literal table of the 19 sines of 0° … 90° scaled by 16384 and rounded to the nearest whole number,
    extended to the 72 angles by exact symmetry; R is the exact integer product of the three scaled matrices, then
    rounded once to the 16384 scale (half away from zero); camera coordinates c = Rᵀ·w for a star direction w
    (components −1024 … 1024, not all zero), rounded once to whole units the same way. Depth is the camera's forward
    coordinate.
  - Projection: zoom settings are quarters (4, 5, 6, 8, 10, 12, 16 → 1× … 4×); a level lists 1 … 7 settings
    ascending plus its starting one; the near depth is 1 … 256 whole units; a star is projected when depth > near
    depth. The viewport is |x| ≤ 1, |y| ≤ 1; lens centres are whole multiples of 1/256 (−256 … 256) and radii 4 … 128
    of those units, and lenses lie wholly in the viewport (|Lx| + r ≤ 256, |Ly| + r ≤ 256); every test is a
    whole-number comparison (no division), and the residual and error are exact fractions N/(256d)², stated in words.
  - Content limits: 2 … 24 stars (1 … 8 designated, 0 … 4 bright), 1 … 8 lenses, 1 … 6 checkpoints of 1 … 4 pairs
    each, action budget 1 … 24 (the manifest uses 8 … 19).
  - Records (begin, dismissTutorial, pause, resume, showResult as own kinds), refusals `r02-g25.level`, `.action`,
    `.budget`, `.stage`, `.stale`, `.malformed`, `.newer-schema`, and the stored form (JSON schema 1, sorted keys,
    fingerprint = `StableHash.sha256Hex` of the canonical JSON (sorted keys, no whitespace, fingerprint excluded), stars
    and lenses in level order) follow features 521 and 531.
- **Failure and budget:** the prompt names one failure, "a required ray passes outside a viewport on a checkpoint
  tick": that is `viewport` (a star behind or on the near plane is outside the viewport). `aperture`, `glare` and
  `unfinished` are the honest failures of the won rule's halves ("intersect their required lenses", "bright rays
  obscure aperture" kept out, "in correct sequence"). Spending the action budget is not a failure, consistent with the
  prompt and with features 521 and 531: turns and zooms are refused, committing stays allowed.
- **Checkpoint ticks:** the "checkpoint tick" is a locked checkpoint, judged in lock order on commit; "correct
  sequence" is the checkpoint order. The 0.008333 s tick drives presentation only (R02-G25-03/04).
- "Reprojection residual and aperture intersection errors" is the exact truth metric of FR-R02G2501-014; the solver
  (finite camera-angle quantization search and analytic projective ray intersection) and its witnesses come in
  R02-G25-02 over the same pose space (72 × 35 × 72 angles × 7 zooms).
- Lenses are judged where they appear on the viewport (lens rings fixed to the observatory); their 3D rings, the star
  volumes, ray tubes and constellation glow of the signature shader are presentation (R02-G25-03) and never change the
  judged state; the camera the player views the scene from is not the observatory's pose and never affects the win.
- Starlight Surveyors aligns point stars through apertures by turning the viewer's own perspective camera; it is not
  shadow casting from a turned machine (Moonlit Mechanism, R02-G14), recorded star motion (Chrono Constellator,
  R02-G06) or orbit placement for eclipses (Celestial Eclipse Lab, R02-G17); its moves and its solution
  representation (a sequence of locked poses) are its own.
- The game design is the project's own archived design; the code and the sine table are original (computed by the
  project); no third-party data or star catalogue is used.

## Traceability

| Source deliverable | Requirement |
|---|---|
| User journeys (turn, zoom, lock, commit; fail and undo; replay; level life) | User Stories 1 … 4 |
| Acceptance tests | Acceptance scenarios; SC-R02G2501-001 … 006 |
| Deterministic state transition (turn, zoom, lock, commit, budget) | FR-R02G2501-002, 006, 007, 008 |
| Camera basis R = Rz·Ry·Rx | FR-R02G2501-002, 003 |
| Normalized pinhole viewport with stable near-plane constraints | FR-R02G2501-004 |
| Exact win/failure evaluation (lenses in sequence; ray outside viewport on a checkpoint) | FR-R02G2501-005 |
| Truth metric: reprojection residual and aperture intersection errors | FR-R02G2501-014; SC-R02G2501-003 |
| Puzzle contract for certification | FR-R02G2501-010 |
| Schema migration | FR-R02G2501-009; SC-R02G2501-005 |
| Error handling | FR-R02G2501-011; edge cases |
| Deterministic tests | FR-R02G2501-007, 012; SC-R02G2501-002, 003, 004 |
| Invariants INV-01 … 05, INV-07 … 10 (INV-06, INV-12: R02-G25-02; INV-11 superseded by free tier) | FR-R02G2501-012 |
| Observability | FR-R02G2501-014 |
| Accessibility (colour independence) | FR-R02G2501-013 |
| Copyright and originality | Assumptions (own design, original code and table, no third-party data) |
| Excluded scope | Negative Requirements / Excluded scope |
| Nonfunctional requirements (exactness, test time, no regression) | FR-R02G2501-003, 004, 011; SC-R02G2501-003, 006 |

## Negative Requirements / Excluded scope

- No rendering, iPhone or iPad layout, gestures, generator, solver certification, adapter to the app's experience host,
  catalog registration or persistence in this feature; no platform floating point or trigonometry in the rules; no
  device run before ImplementationLock-100; no app target, bundle identifier, scheme or store listing; no advertising,
  tracking or purchase code (the free tier comes from the shared purchase controller).
