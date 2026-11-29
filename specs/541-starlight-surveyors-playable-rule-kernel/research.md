# Research: R02-G25-01

- **R1 Actions, not seconds.** Decision: the kernel counts turns and zooms (one action each), free locks, unlocks and
  one commit; the catalog's 0.008333 s timestep is the presentation clock of later features, and a "checkpoint tick" is
  a locked checkpoint (spec Q3). Rationale: an exact rule; no clock and no floating point decides a projection, a
  verdict or an outcome. Alternatives: a timed sweep of the observatory with checkpoints at clock ticks (the tick at
  which a star crosses an edge would depend on rounding and step size).
- **R2 Angles and the camera frame.** Decision: 72 steps per turn (5° each); x and z are 0 … 71 and wrap, y is
  −17 … 17 (±85°); a step of +1 turns +5° counter-clockwise looking from the positive axis toward the origin; camera
  coordinates are c_x right, c_y up, c_z forward (the depth), equal to world +x, +y, +z at pose (0, 0, 0). Rationale:
  spec Q1; the middle gimbal of Rz·Ry·Rx stops one step short of ±90°, so the basis never reaches gimbal lock and every
  pose has one set of angles; a whole step makes every pose a lattice point the solver of R02-G25-02 can enumerate.
  Note for R02-G25-03: (right, up, forward) = (+x, +y, +z) is a left-handed viewing frame, so a renderer that looks down
  −z must mirror one axis; it draws each star at the kernel's (u, v) and never re-derives the projection. Alternatives:
  free real angles (rounding decides edges); 4° steps (90 steps, sin 4° irrational table, no gain).
- **R3 The literal sine table.** Decision: `StarlightSurveyorsSky.sineTable` holds the 19 values round(16384·sin(5°·i)),
  i = 0 … 18, computed once by the project and written as literals:
  `0, 1428, 2845, 4240, 5604, 6924, 8192, 9397, 10531, 11585, 12551, 13421, 14189, 14849, 15396, 15826, 16135, 16322,
  16384`. For a step a (taken mod 72 into 0 … 71): sin a = t[a] when a ≤ 18, t[36 − a] when a ≤ 36, −t[a − 36] when
  a ≤ 54, else −t[72 − a]; cos a = sin(a + 18). So sin 0 = 0, cos 0 = 16384, sin(−a) = −sin a and
  sin(90° + a) = cos a hold exactly. Measured while planning: the largest table error is 0.4912 (at 75°); no entry is a
  rounding tie; the largest |sin² + cos² − 16384²| over the 72 angles is 11,412 (at 355°), inside the spec's bound
  23,171 = ⌈16384·√2 + 0.5⌉. Rationale: spec Q1; platform `sin` may differ in its last bit between libraries, a literal
  table cannot. Alternatives: a CORDIC or Taylor routine in integers (more code to prove for the same 19 numbers).
- **R4 The basis, exact then rounded once.** Decision: Rx = [[S, 0, 0], [0, cx, −sx], [0, sx, cx]],
  Ry = [[cy, 0, sy], [0, S, 0], [−sy, 0, cy]], Rz = [[cz, −sz, 0], [sz, cz, 0], [0, 0, S]] with S = 16384; the product
  P = Rz·Ry·Rx is formed exactly in `Int` (scale S³, entries at most 3·2⁴² ≈ 1.3·10¹³; integer products associate, so
  the grouping does not matter) and R = round(P, S²). Measured while planning over every (x, y) and three z values:
  max |Rᵢⱼ| = 16384, and pose (0, 0, 0) gives exactly S·I. Rationale: spec Q1 and FR-R02G2501-003: one rounding, so no
  intermediate rounding can make two devices or two orders differ. Alternatives: rounding after each product (two
  roundings; the result depends on the grouping).
- **R5 Camera coordinates and the rounding rule.** Decision: c_j = round(Σᵢ Rᵢⱼ·wᵢ, S) (that is, c = Rᵀ·w), with
  round(n, D) = sign(n)·⌊(|n| + D/2)/D⌋ for an even D > 0 written once as an internal helper on non-negative integer
  division (`(abs + D / 2) / D`, negated for n < 0). |cⱼ| ≤ 3·1024 = 3072, so the depth d ≤ 3072. Rationale: spec Q1;
  half away from zero is symmetric, so mirrored poses give mirrored coordinates; Swift's `/` truncates toward zero and
  is only applied to non-negative numerators. Alternatives: `(n + D/2) / D` on signed n (rounds −0.5 toward zero, so
  mirror symmetry breaks).
- **R6 Exact projection, viewport and lens.** Decision: projected ⟺ d > near; position u = q·c_x/(4d), v = q·c_y/(4d)
  as reduced fractions (`StarlightSurveyorsFraction`, denominator > 0, gcd 1); inside the viewport ⟺ q·|c_x| ≤ 4d and
  q·|c_y| ≤ 4d; with N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)², inside the lens ⟺ N ≤ (d·r)²; the residual is
  N/(256·d)² and the aperture error max(0, N − (d·r)²)/(256·d)², both reduced fractions; boundaries count as inside.
  Bounds: 64·q·|c| ≤ 64·16·3072 = 3,145,728 and d·|L| ≤ 3072·256 = 786,432, so N ≤ 2·3,932,160² ≈ 3.1·10¹³ and
  (256·d)² ≤ 6.2·10¹¹, far below 2⁶³. Rationale: spec Q2; u − Lx/256 = (64·q·c_x − d·Lx)/(256·d), so the lens test is
  the circle test multiplied by (256·d)² > 0, with no division. Alternatives: comparing rounded positions (a star one
  unit inside could be judged outside).
- **R7 Lenses wholly inside the viewport.** Decision: a level is refused unless |Lx| + r ≤ 256 and |Ly| + r ≤ 256 for
  every lens, so inside a lens implies inside the viewport, and an aperture failure is only possible for a star already
  inside the viewport. Rationale: spec Q2; the judge's order viewport → aperture is then a strict refinement.
- **R8 Commit order.** Decision: locked checkpoints in lock order (checkpoint k is judged at the k-th locked pose);
  on each, its pairs in level order: not projected → `viewport` (depth against the near depth); outside the viewport →
  `viewport` naming the x edge when q·|c_x| > 4d (right when c_x > 0, else left), otherwise the y edge (top when
  c_y > 0, else bottom), with the overshoot (q·|c| − 4d)/(4d) against 0; outside the lens → `aperture` (residual
  against r²/256², error); then glare: bright stars in ascending number against the checkpoint's lenses in pair order,
  the first bright star projected inside one fails `glare` (star, lens, residual against r²/256²); after the locked
  checkpoints, fewer locks than checkpoints fails `unfinished` (checkpoint k + 1, "k of n locked"); otherwise won.
  Plain stars are never judged. Rationale: spec Q3; the earliest failure is named with its checkpoint, star, lens and
  value.
- **R9 The report shows every locked checkpoint and the next one.** Decision: after every action the report holds one
  checkpoint report per locked checkpoint (at its locked pose) and, while a checkpoint is unlocked, a preview of the
  current pose against the next checkpoint to lock; each checkpoint report lists its pairs (depth, projected,
  inside viewport, edge and overshoot, position, N, (d·r)², residual, error, inside lens) and its glaring bright stars;
  the report's failure and predicted outcome are exactly those the commit would give now (the preview never decides
  them). Rationale: spec Q3 and FR-R02G2501-014; the player sees what the commit would say and how close the current
  pose is to the next checkpoint.
- **R10 Actions and budget.** Decision: `turn(axis, step)` and `zoom(step)` (step −1 or +1) spend one action; `lock`,
  `unlock` and `commit` spend nothing; refusals in the order `.stage`, `.stale`, `.action` (payloads "axis" for a
  gimbal not turnable, "range" for y beyond ±17, "zoom" at either end of the list, "lock" with every checkpoint locked,
  "unlock" with none locked), then `.budget` (turn and zoom only, with no action left); commit checks stage and
  fingerprint only; undo and redo restore snapshots including the actions spent; undo from failed returns to playing
  with the pose and locks before the commit; a won level is final; only resume while paused. Rationale: spec Q4, the
  order `CrystalQuarryPlay.apply` uses (stage, fingerprint, the action's change, then budget).
- **R11 Records and fingerprints.** Decision: the level fingerprint is `StableHash.sha256Hex` of the sorted-key JSON
  of every stored field except the fingerprint (schema included), exactly as `CrystalQuarryLevel`; the play
  fingerprint is the SHA-256 hex of
  `{"actions":<spent>,"failure":"<f>","level":"<level fingerprint>","locks":[[x,y,z,q],…],"pose":[x,y,z,q],"schema":1,
  "stage":"<stage>"}` with the failure text `none`, `depth <k> <star> <depth> <near>`, `edge <k> <star> <edge>
  <overshoot numerator> <overshoot denominator>`, `aperture <k> <star> <lens> <N> <(d·r)²>`, `glare <k> <star> <lens>
  <N> <(d·r)²>` or `unfinished <k> <n>` (0-based numbers, edge as `right`, `left`, `top`, `bottom`); every record
  carries the schema, level seed, index, kind, action and the fingerprints before and after. Decode re-runs the
  initializer's checks and passes `.level` through; a fingerprint mismatch or broken JSON is `.malformed`.
  Rationale: spec Q4 and Q5; the failure text makes two different failures at the same stage fingerprint differently,
  as Crystal Quarry's does.
- **R12 Level refusals beyond the ranges.** Decision: refused `r02-g25.level` (payload naming the rule) when a star is
  the zero vector, two stars lie on one ray (cross product zero and dot product positive; this includes repeats), two
  lenses are equal, a lens leaves the viewport, a pair names a star or lens that does not exist, a pair names a
  non-designated star (so a bright star is never required), a lens carries two pairs on one checkpoint, a designated
  star is required by no pair, the zoom list is not ascending and distinct inside {4, 5, 6, 8, 10, 12, 16}, the
  starting zoom is not listed, the turnable axes repeat, or locking every checkpoint at the start pose and committing
  wins. The initializer sorts `turnable` ascending (refusing duplicates); stars, lenses and checkpoints keep their
  level order. Rationale: spec Q5 and FR-R02G2501-001; two stars on one ray always project to one point, which makes
  "which star" ambiguous in words and in the renderer.
- **R13 The stored form uses arrays for small tuples.** Decision: sorted-key JSON with the keys `budget`,
  `checkpoints` ([[[star, lens], …], …], 0-based), `difficulty`, `fingerprint`, `id`, `lenses` ([[Lx, Ly, r], …]),
  `near`, `schema` (1), `seed`, `start` ([x, y, z]), `stars` ([[x, y, z, kind], …], kind 0 plain, 1 designated,
  2 bright), `turnable` ([0 x, 1 y, 2 z] ascending), `tutorial`, `zoom` and `zooms`; a tuple array of the wrong length
  is `.malformed("shape")`. Decode order: broken JSON → `malformed`; schema > 1 → `newer-schema`; schema below 1 or a
  missing field → `malformed`; a value the initializer refuses → `level`; a fingerprint mismatch → `malformed`.
  Rationale: spec Q5; the decode order of `CrystalQuarryLevel.decode`.
- **R14 Where the tests run.** Decision: CI half b of `round02-host-tests` gains `|StarlightSurveyors` after
  `CrystalQuarry` (half b is where every new round-two game has joined since R02-G21; half a is unchanged); locally
  chunk 1 (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`, 163.2 s at R02-G24-10) becomes
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`. The filter word
  `StarlightSurveyors` matches no other game's type or test names (no existing file contains it; Starlit Cartouche's
  names are `StarlitCartouche…`). Rationale: the Crystal Quarry precedent (it joined chunk 1 at R02-G24-01 although
  chunk 2 was lighter, 117.2 s against 88.5 s at R02-G23-10); the kernel's tests add about 6 s (Crystal Quarry's 57
  kernel tests took about 6 s), leaving chunk 1 far below the 540 s limit. Alternatives: chunk 2
  (`MoonlitMechanism|AcousticConstellator|HarmonicBridges|BinaryGardens`, 85.6 s at R02-G24-10, the lightest), the
  choice Binary Gardens made; reasonable if chunk 1 grows past its peers once the full game lands.
- **R15 Search space for R02-G25-02.** Decision: the puzzle position is the pose, the locked poses and the actions
  spent; moves in a fixed order: turn x −1, x +1, y −1, y +1, z −1, z +1 (turnable axes, y inside ±17, actions left),
  zoom −1, zoom +1 (a neighbouring listed setting, actions left), then lock (a checkpoint left to lock); unlock and
  commit are not moves (a lock sequence they reach is reachable with fewer moves without them). At most 9 moves, so
  R02-G25-02's fairness budget passes a `maxBranching` of at least 9 (the `FairnessBudget` default is 64, the maximum
  1,024). Note for R02-G25-02: the whole pose space is 72 · 35 · 72 · 7 = 1,270,080, above `FairnessBudget.maxNodes`
  (1,000,000), but a search stays within the budget's L1 ball around the start (at most 19 turns and zooms in the
  manifest), which the solver of R02-G25-02 must bound.
- **R16 Budget from the start at 1 … 24.** Decision: the action budget range is 1 … 24 (the R02-G25 manifest needs
  8 … 19), as features 521 and 531.
- **R17 Words.** Decision: numbers from 1 (stars, lenses, checkpoints); gimbals by axis ("gimbal y at −15°"); angles
  in degrees (5 · step, x and z 0° … 355°); zoom as a factor q/4 ("zoom 2.5×", "zoom 1.25×"); positions by viewport
  quarter and exact offset ("star 1 upper-right quarter (5/16, 1/8)", "on the vertical centre line" when u = 0);
  depths ("star 5 depth 12, not beyond near depth 16"); overshoot ("star 3 projects 1/4 beyond the right edge");
  residual and error as reduced fractions of the viewport half-width squared; "actions left 4 of 11". Rationale:
  FR-R02G2501-013, colour independence; every value is exact.
- **R18 Reference implementation and seeds.** Decision: the tests carry an independent reimplementation written from
  the spec's clarifications only: its own copy of the 19 literal entries (compared with the kernel's table), the nine
  closed-form entries of Rz·Ry·Rx (for example R₀₀ = cz·cy·S, R₀₁ = cz·sy·sx − sz·cx·S … at scale S³), its own rounding
  helper, viewport and lens tests through cross-multiplied rational comparisons, compared on 500 seeded runs (every
  basis entry, camera coordinate, projected flag, position, N, residual, error, verdict and outcome). Fixtures use
  `SeededRandom(seed: 2_541)`, neighbouring-input checks seed 2_546. Constructed winning levels: for each checkpoint a
  pose within the budget's reach of the start, star directions w = round(R·c*, S) for chosen camera points c* with depth
  well beyond near, the actual c recomputed by the reference, and a lens placed around the reference projection inside
  the viewport; bright stars kept only where they glare through no lens in use at any locked pose; a candidate whose
  start pose already wins is skipped (bounded retries, the seed named). Rationale: as feature 531 (2_531, 2_536).
