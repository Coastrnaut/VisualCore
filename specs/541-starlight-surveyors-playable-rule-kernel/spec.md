# Feature Specification: R02-G25-01 — Starlight Surveyors: playable rule kernel

**Feature Branch**: `541-starlight-surveyors-playable-rule-kernel` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Draft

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
  or exact predicates with one stated rounding rule, so every device projects the same sky the same way and a trace
  replays bit for bit. The catalog's 0.008333 s timestep is the presentation clock of later features; the kernel's
  "checkpoint ticks" are the checkpoints the player locks, it counts actions and never reads a clock.
- **Shared features used:** R02-F03 (numbers) and R02-F23 (puzzle contract: the kernel's rules are a puzzle
  contract, so R02-G25-02 can certify levels). R02-F22 (spatial controls and analytic picking) is used by the gesture
  feature R02-G25-04, not by this kernel.
- **Model:** feature 531 (Crystal Quarry's rule kernel) and feature 521 (Erosion Painter's) for structure, stored form,
  records, refusals and the plan-then-commit shape.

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
star and lens, and the measured value against the allowed one; the player can undo the commit and turn again.

**Independent Test**: scripted sequences end failed with the named reason on the commit.

**Acceptance Scenarios**:

1. **Given** a lock whose required star projects one unit beyond the viewport's right edge, **When** the alignment is
   committed, **Then** the level fails `viewport` naming the checkpoint, the star, the edge and the overshoot.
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
- **A star exactly on the viewport edge or exactly on a lens rim:** counts as inside; failure needs one more unit out.
- **Zooming beyond the widest or narrowest lens setting:** refused without cost.
- **Locking more checkpoints than the level has, or locking while the budget is spent:** locking beyond the level's
  checkpoints is refused; locking spends no action, so a spent budget never prevents it.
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
  pose already satisfies every checkpoint.
- **FR-R02G2501-002**: The pose MUST consist of three gimbal angles in whole steps (inner x, middle y, outer z) and the
  lens zoom; the x and z angles MUST wrap around a full turn; the y angle MUST stay strictly inside ±90°.
- **FR-R02G2501-003**: The camera basis MUST be R = Rz·Ry·Rx built from the fixed integer sine and cosine table, and
  each star's camera coordinates MUST be computed from R and the star's direction in integer arithmetic with one stated
  rounding rule, so equal poses always give equal coordinates.
- **FR-R02G2501-004**: A star MUST be projected only when its depth is strictly greater than the near depth; a
  projected star's viewport position MUST be the pinhole projection (zoom × side coordinate ÷ depth on each axis);
  inside-viewport and inside-lens MUST be decided by exact cross-multiplied comparisons, with the boundary inside.
- **FR-R02G2501-005**: Locking MUST record the current pose as the next checkpoint; unlocking MUST remove the last
  locked checkpoint. Committing MUST judge the locked checkpoints in order and end the level: on a checkpoint, for each
  required pair in level order, failed `viewport` when the star is not projected or projects outside the viewport,
  failed `aperture` when it projects inside the viewport but outside its lens; then failed `glare` when a bright star
  projects inside a lens the checkpoint requires; after the locked checkpoints, failed `unfinished` when a checkpoint
  was not locked; otherwise won. Each failure MUST name the checkpoint, the star and lens, and the value against the
  allowed one.
- **FR-R02G2501-006**: An action MUST turn one gimbal one step either way, change the zoom one setting either way,
  lock, unlock or commit; turning and zooming MUST spend one action; locking, unlocking, committing and inspecting
  spend nothing; every action MUST be validated (gimbal, range, change, stage, budget, previous fingerprint) and
  refused without change when invalid.
- **FR-R02G2501-007**: Undo and redo MUST restore exact states and fingerprints; replaying a record trace MUST
  reproduce every state.
- **FR-R02G2501-008**: The level's life MUST follow a defined state machine (loading, tutorial, playing, paused, won,
  failed, result); actions while paused are refused, never partly applied.
- **FR-R02G2501-009**: Levels MUST have a versioned stored form (schema 1) with a fingerprint; damaged, edited and
  newer forms MUST be refused; a later schema MUST migrate schema 1 forward.
- **FR-R02G2501-010**: The rules MUST be expressible as a puzzle contract (R02-F23), through an adapter whose
  position is the pose and the locked checkpoints, whose moves are the legal actions from it and whose goal test is
  that the commit wins.
- **FR-R02G2501-011**: Invalid requests MUST be refused with stable reason codes `r02-g25.*`; existing modules
  unchanged.
- **FR-R02G2501-012**: The source's invariants this kernel owns (time, input budget, goal, repeatability, undo, failure
  honesty, stability, save, renderer purity) MUST each have a named direct test and a seeded neighbouring-input check.
- **FR-R02G2501-013**: Every star, lens, gimbal, checkpoint and measure MUST be identifiable without colour vision:
  the kernel names them in words (stars and lenses by number, gimbals by axis, angles in degrees, zoom as a factor,
  positions by viewport quarter and offset, depths, residuals, actions left).
- **FR-R02G2501-014**: The truth metric MUST be computed exactly and reported after every action, as the kernel's
  observability: for the current pose and each locked checkpoint, every required star's depth, projected flag and
  viewport position, its reprojection residual (squared distance from its lens centre) and its aperture intersection
  error (how far the residual exceeds the lens radius squared, zero when inside), the bright stars inside lenses in
  use, the first failure and the predicted outcome.

### Key Entities

- **Level**: stars (direction, designated or bright), lenses (centre, radius), near depth, zoom settings, starting pose,
  turnable gimbals, ordered checkpoints of star–lens pairs, action budget, tutorial flag, fingerprint.
- **Pose**: gimbal angles x, y, z in steps; zoom setting.
- **Projection**: per star at a pose: camera coordinates, depth, projected flag, viewport position (exact rational).
- **Alignment report**: per checkpoint and per required pair: viewport and lens verdicts, residual, intersection error;
  glare; first failure; predicted outcome.
- **Action**: turn gimbal, zoom, lock, unlock, commit, undo, redo.
- **Play**: stage, pose, locked checkpoints, actions spent, records, undo and redo stacks, failure.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2501-001**: For 500 seeded constructed levels the known pose sequence wins and every refused action is
  refused with its named reason.
- **SC-R02G2501-002**: For 500 seeded action traces, replay reproduces every fingerprint and the outcome; undo of every
  action restores the exact earlier state.
- **SC-R02G2501-003**: Over 500 seeded runs, every basis, camera coordinate, near-plane verdict, projection, residual,
  intersection error and outcome equals an independent computation, and the fixed sine and cosine table lies within
  one table unit of the true values with sin² + cos² within a stated bound of the table scale squared.
- **SC-R02G2501-004**: Failure happens on the commit with the reason named, including a star one unit either side of
  the viewport edge, one unit either side of a lens rim, depth one unit either side of the near depth and a bright star
  one unit either side of a lens in use.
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
  - Table: sines and cosines of the 72 angles scaled by 16384 and rounded to the nearest whole number, carried as a
    constant table; R is the exact integer product of the three scaled matrices, then rounded once to the 16384
    scale (half away from zero); camera coordinates c = Rᵀ·w for a star direction w (components −1024 … 1024, not all
    zero), rounded once to whole units the same way. Depth is the camera's forward coordinate.
  - Projection: zoom settings are quarters (4, 5, 6, 8, 10, 12, 16 → 1× … 4×); the near depth is 1 … 256 whole
    units; a star is projected when depth > near depth. The viewport is |x| ≤ 1, |y| ≤ 1; lens centres are whole
    multiples of 1/256 (−256 … 256) and radii 4 … 128 of those units; every test is a whole-number comparison
    (no division), and the residual is reported as an exact fraction plus a rounded figure in words.
  - Content limits: 2 … 24 stars (1 … 8 designated, 0 … 4 bright), 1 … 8 lenses, 1 … 6 checkpoints of 1 … 4 pairs
    each, action budget 1 … 24 (the manifest uses 8 … 19).
  - Records (begin, dismissTutorial, pause, resume as own kinds), refusals `r02-g25.level`, `.action`, `.budget`,
    `.stage`, `.stale`, `.malformed`, `.newer-schema`, and the stored form (JSON schema 1, sorted keys, fingerprint =
    SHA-256 of a canonical text, stars and lenses in level order) follow features 521 and 531.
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

- No rendering, gestures, generator, solver certification, adapter to the app's experience host, catalog registration
  or persistence in this feature; no platform floating point or trigonometry in the rules; no device run before
  ImplementationLock-100; no app target, bundle identifier, scheme or store listing; no advertising, tracking or
  purchase code (the free tier comes from the shared purchase controller).
