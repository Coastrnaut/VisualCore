# Research: R02-G25-03

- **R1 One frame adapter, one plate rule, one lens rule.** Decision: scene axes x right, y away from the camera, z up;
  the transform adapter maps a kernel vector (x, y, z) (right, up, forward; left-handed) to the scene's (x, z, y) and
  is used only for the sky anchors (O + 1.4·ŵ, O = (0, 0, 1.0)) and the ring orientations; a star on the plate is drawn
  at (0.5·u, −0.004, 1.0 + 0.5·v) from the kernel's fractions; a lens (Lx, Ly, r) is a ring of line width 0.008 centred
  at (0.5·Lx/256, 1.0 + 0.5·Ly/256) with radius 0.5·r/256. Rationale: the kernel's verdict is
  (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)² ≤ (d·r)² (`StarlightSurveyorsSky.measure`, checked 2026-11-29); with
  u = q·c_x/(4d) it reads (256·u − Lx)² + (256·v − Ly)² ≤ r², which is the drawn rule scaled by 512, so a star centre
  lies within a ring's centre line exactly when the kernel says so (up to float rounding); the ring's solid or dashed
  state still comes from the kernel's `insideLens`, never from the drawing. Viewport |u|, |v| ≤ 1 fills the plate
  x −0.5 … 0.5, z 0.5 … 1.5; `abs(Lx) + r ≤ 256` (`StarlightSurveyorsLevel.swift`:213) keeps every ring on the plate.
- **R2 Presentation sources outside the kernel scans.** Decision: the adapter, snapshot, geometry, shaders and scenarios
  live in `Core/Presentation/`. Feature 541's invariant test lists `Core/` without recursion and scans only `.swift`
  names for clock and random tokens (`StarlightSurveyorsInvariantTests.swift`:577–592, checked 2026-11-29); feature
  542's generator test lists `Core/Content/` for clock and floating-point tokens (`StarlightSurveyorsGeneratorTests`
  :596–608); a subfolder stays outside both. Rationale: shaders legitimately contain `sin(`, time and floats, and the
  snapshot uses Doubles; the kernel's no-clock, no-float rules keep applying to the kernel only (features 513, 523 and
  533's lesson).
- **R3 Drawn values are judged values.** Decision: the snapshot draws the play's report: while playing the `preview`
  (the next checkpoint's pairs at the current pose: camera, projected, inside-viewport, edge, overshoot, u, v,
  residual, error, inside-lens, glare) plus ghost markers for every locked checkpoint's pairs from `report.checkpoints`
  (their own locked poses); after a commit every locked checkpoint's pairs from the same report. Plain and bright stars
  are placed from the kernel's public `StarlightSurveyorsSky.camera(_:basis:)` at `basis(pose)` and the kernel's own law
  in integers, `StarlightSurveyorsFraction(q·c.x, 4·c.z)`, drawn only when c.z > near and q·|c_x| ≤ 4·c.z and
  q·|c_y| ≤ 4·c.z (`pairReport` is not public; the presentation lives in the same module but keeps to the public
  names); a host test pins this helper equal to the kernel's pair report (u, v, projected, inside-viewport) for every
  pair star on 200 seeded snapshots, so no second projection exists. Edge markers use clamp(u, −1, 1) and clamp(v, −1,
  1) of the kernel's values at the kernel's edge; a required star not projected goes to the behind tray. Nothing is
  re-judged. Rationale: renderer purity (FR-R02G2503-003, 006) and the archived "viewpoint affects win" row.
- **R4 Painter's order with three draw calls.** Decision: the window surface has no depth buffer, so depth testing is
  off and no face is culled. Draw call 1, the instrument mesh, in Q1's order for its parts: backdrop (a quad
  perpendicular to the view axis, the vertical ink gradient per fragment), gimbal rings outer, middle, inner (always
  behind the plate), bezel, plate and rim, lens rings in level order, constellation lines, ray tubes, gap lines and
  failure marks, gauge plate, zoom dial, pips, actions bars. Draw call 2, the sprite mesh, in Q1's order for its parts:
  stardust, sky anchors, ghost markers, plain stars, bright stars (halo and glare cross), designated stars, edge
  markers, tray markers, sparkle. Draw call 3, the glow, additive, last (absent at `level-2`). Two consequences, both
  harmless and tested: plain and bright stars and ghost markers lie over the ray tubes instead of under them (the
  designated stars lie over the tubes in both orders); a sky anchor or stardust mote that lies behind the plate
  (scene y > 0) and whose projected disc overlaps the projected bezel disc is omitted, so the plate still hides what
  lies behind it (the ray tube still starts at the omitted anchor's place). Frame checks use the order actually drawn.
  Rationale: clarification Q3 fixes the draw calls at 3, 3 and 2 with a separate sprite mesh, which cannot interleave
  with the instrument mesh; this is reported against Q1's single interleaved order.
- **R5 Gimbal rings from the kernel's table.** Decision: each ring is a tube of radius 0.025 around a circle of radius
  1.06 (outer, gimbal z), 0.96 (middle, y) or 0.86 (inner, x) in the kernel's x–y plane about O, turned by Rz(z),
  Rz(z)·Ry(y) and Rz(z)·Ry(y)·Rx(x) built from `StarlightSurveyorsSky.sine(_:)` and `cosine(_:)` divided by
  `StarlightSurveyorsSky.scale` (16 384) for drawing only, then mapped by the frame adapter; 72 gear teeth on the outer
  ring's outer edge, an angle tick every 30° (6 steps) on each ring's inner edge with the zero tick longer, round pivots
  at the ends of each ring's axis, square pivots and 60 % brightness (material value 0.6) for a gimbal not in
  `level.turnable`. Rationale: the drawn pose is the kernel's at every tier (no easing); no star position comes from
  the rings.
- **R6 Sprites as camera-facing quads.** Decision: each sprite is a quad of 4 vertices built on the CPU from the fixed
  camera's right and up vectors (the camera never moves, so quads are rebuilt only with the content); the shape is cut
  in the fragment shader by signed distance: designated star a four-ray star of radius 0.035 with brightness
  (1 − (d/R)²)² at `level-0`/`level-1`, bright star a disc of 0.03 inside a dashed halo ring 0.05 … 0.058, plain star a
  round point of 0.016, ghost marker a hollow diamond of 0.02 with 1 … 6 dots, edge marker a chevron of 0.03 pointing
  outward, tray marker a hollow circle, glare a cross in bright halo; `level-2` keeps the shapes, flat (`u_detail` 0).
  Rationale: Q1 and Q2 sizes; sprites stay the same size and place at every tier.
- **R7 Materials in uv, flats by signed distance.** Decision: as features 523 and 533: `a_uv.x` = material code +
  0.25 · value + 0.5 when broken; `a_uv.y` carries a local coordinate (backdrop height, angle along a ring or lens for
  dashes and teeth, tube length for the pulse, sprite radius); a solid carries its unit normal. Lens dashes: 16 dashes
  centred every 22.5° (the compass points lie on dash centres); halo dashes likewise. Rationale: the shared renderer
  binds only position, normal and uv.
- **R8 Decoration only.** Decision: twinkle (±15 % from a fixed hash, `level-0`/`level-1`), sparkle, stardust and the
  ray pulse (running toward the plate) are decoration; Reduce Motion stops them (`u_motion` 0) and sets f to 1; Reduce
  Flashing caps the glow and the constellations' blaze (`u_glowLimit`); no flash at any tier. Glow shells lie outside
  each sprite's centre radius and the blaze mixes a line toward glow #FFF4DC, so a star or lens compass point keeps
  its hue for the frame checks. Rationale: renderer purity and accessibility.
- **R9 Shape is the non-colour twin.** Decision: every element kind has its own shape (spec edge cases and Q2): four-ray
  star, disc in a dashed halo, round point, solid or dashed lens ring, glare cross, solid tubes for the next
  checkpoint, filled or hollow pips, a segmented zoom dial, tick marks on each ring, a row of bars, square pivots and
  dimming for a fixed gimbal, chevron edge markers, hollow tray markers, dot-numbered ghost diamonds; the text line
  carries the kernel's words. Rationale: FR-R02G2503-010.
- **R10 Camera.** Decision: eye (0, −5.6, 0.9) looking at (0, 0, 0.7), up +z, fitted to the box x −1.45 … 1.45,
  y −1.45 … 1.45, z −1.05 … 2.45 with a 5 % margin for aspect 0.4 … 2.5 (vertical field of view from the box's
  projected extent at each aspect). Rationale: sky anchors at 1.4 from O, rings to 1.085, sparkle to 1.45 and the gauges
  to z = −1.0 fit every phone and tablet aspect; the backdrop probes at (0.02, 0.02) and (0.98, 0.02) lie in the margin.
- **R11 The crystal fraction.** Decision: presentation state of the adapter, never in the digest: 0 while playing and
  after a failed commit; after a won commit smoothstep of (time − committedAt) / 0.5 s clamped to 0 … 1, where
  committedAt is set by the presenter's `noteShown(time:)` after it draws the first snapshot after the commit (so that
  snapshot has f = 0); 1 under Reduce Motion, after a restore of a won play and in `snapshotForRendering` of a won play
  (the settled frame the frame checks draw); 0 again after undo, `level.next`, reset and a restore of a playing trace.
  Rationale: the snapshot call stays non-mutating as feature 533's; time advances only the blaze, never the kernel.
- **R12 Reuse of R02-G24-03 patterns.** Decision: adapter structure, certified-candidate table, snapshot, presenter,
  fallback, tier log, frame probes, scenario manifest and registration follow `CrystalQuarry…` as recorded at
  R02-G24-03 (commits 7a6e6485a … a3d952b72) one for one, without the later gates' additions (picker, gestures, hints,
  progress, sound, golden frames). The table holds each R02-G25-02 witness's `skipped` (measured 2026-11-29 from
  `docs/games/starlight-surveyors/levels/NNN.witness.json`: 12 non-zero; 1 at levels 3, 4, 11, 16, 18, 20, 25, 27,
  32 and 37, 2 at levels 6 and 36), copied at implementation; a level is certified directly through feature 542's
  internal `StarlightSurveyorsGenerator.attempt(_:index:previous:profile:)` with `previous: nil` (the candidate's seed
  derives from the planned seed and the index only; `previous` feeds only the same-sky skip), the way
  `StarlightSurveyorsWitness.candidate(_:skipped:)` re-derives it; the whole `StarlightSurveyorsCatalog.levels()` only
  if that candidate no longer certifies. Rationale: proven at X-R02-G24.
- **R13 Quality profile.** Decision: one `QualityLevel` per tier, best first; element share = (sparkle + dust) / 112
  (1, 0.5, 0), iteration share = ring segments / 96 (1, 0.5, 0.25), effect passes = glow shells (2, 1, 0); the Core's
  tier names equal the presenter's levels (X gate rule, declared now).
- **R14 Bounds of this feature.** Decision: on the extreme level (24 stars with 8 designated and 4 bright, 8 lenses,
  6 checkpoints of 4 pairs, three turnable gimbals, y at ±17, 7 zooms, budget 24, every checkpoint locked and committed)
  the estimate at `level-0` is rings 3 × 97 × 13 ≈ 3,800, teeth about 600, ticks, pivots and bezel about 850, tubes
  24 × 25 × 9 = 5,400, lens rings about 1,000, lines, gauges and bars about 400: about 12,000 against 24,000; `level-1`
  (rings 48 × 6, tubes 12 × 6) about 6,000 against 12,000; `level-2` (rings 24 × 4, tubes 6 × 3) about 3,900 against
  6,000; sprites at most about 200 quads (24 stars, 24 pair stars after a commit, 8 anchors, 24 ghosts, 8 markers, 48
  sparkle, 64 dust) = 800 against 1,200; glow about 2,200 against 3,000. Every vertex, normal and uniform is finite and
  inside the fitted box at f = 0 and f = 1, also with star components at ±1024, near 1 and 256, radii 4 and 128 and
  centres at the viewport's limits. Rationale: spec clarification Q3; these limits make SC-R02G2503-003 checkable on
  the host.
- **R15 Broken colour and failure marks.** Decision: #C34CFF, drawn with the broken offset only in stage `failed`,
  never for the preview's predicted failure while playing: depth — the star's tray marker; edge — its edge marker;
  aperture — the star, a gap line to the nearest point of its lens ring, and that ring; glare — the bright star's
  cross and the lens; unfinished — the first unlocked checkpoint's pip outline; the text line shows the kernel's
  `failureDescription`. Rationale: Q3; the violet stands apart from gold, pearl and the blue lens rings.
- **R16 Acceptance scenarios.** Decision: row r opens level (7 · (r − 1) + 82) mod 100 + 1 with seed level − 1, so the
  80 rows visit 80 distinct levels; witness actions map to controls one for one (`turn(axis, step)` → `gimbal.turn
  [axis, step]`, `zoom(step)` → `zoom.step [step]`, `lock` → `checkpoint.lock`, `commit` → `alignment.commit`); the
  pairs are those of Q4. The kernel checks an action's legality before the budget (`StarlightSurveyorsPlay.apply`
  :378–382), so the budget row's last turn must be legal: alternating s and −s on the first turnable gimbal keeps y
  inside ±17; the align-aperture row uses `zoom.step [1]` below the largest listed zoom, `[−1]` at it, or
  `checkpoint.lock` on a one-zoom level; `gimbal.turn [1, 18]` is refused by the engine before the kernel.
  Rationale: every refusal is reachable on every catalog level (every level has at least one turnable gimbal, a budget
  of at least 1 and a fresh play with no lock).
- **R17 Registration text.** Decision: summary (288 characters): "Turn a three-gimbal observatory in 5° steps and change
  its zoom, lock a pose for each checkpoint, then commit, so that every required star lands inside its lens on every
  checkpoint, without a star falling behind the near depth or off the viewport, or a bright star glaring through a
  lens."; capabilities as Q5 (27 … 34 characters). Rationale: build_catalog refuses summaries over 300 characters, and
  `CatalogSearchTests.searchTableOnTheCommittedCatalog` searches whole words of the committed catalog: the text avoids
  "geometry", "orbital", "shader", "aurora", "fractal", "geode", the pair "light"/"maze" and the pair
  "crystal"/"solids", so no expected result list changes; `catalog-search` runs after the change.
- **R18 Frame-check candidates.** Decision: sample points follow Q5 (first qualifying candidate, 6 pixels from every
  element drawn after it, in the order of R4); the plate (four corners inset 0.04), the bezel (four compass points at
  radius 0.77), the gauge plate's margin (x = −0.97, z = −0.75) and the backdrop patch must qualify. The behind tray
  starts at x = −0.45 (step 0.08), clear of the margin point and the zoom dial (x −0.93 … −0.57). Risk recorded: on a
  committed level the ray tubes cross the bezel and lens rings may reach the plate corners; the five levels are
  measured at implementation, and a level where no candidate qualifies is a spec question, not a silent change.
