# Research: R02-G24-03

- **R1 One fit rule per level, one lift rule for all.** Decision: s = min(1.9 / W, 1.5 / H); cell (c, r) has its
  front-face centre at ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s); the block runs y −0.2 … 0.2; a lifted piece
  is raised 0.05 as a ghost while playing and 0.45 · f above its place after a commit. Rationale: every lattice fills
  the same rectangle (at most x −0.95 … 0.95, z 0.1 … 1.6), nothing a player does changes the scale, the highest lifted
  piece stays at or below 2.05, and the CPU reference uses the same functions.
- **R2 Presentation sources outside the kernel scans.** Decision: the adapter, snapshot, geometry, shaders and scenarios
  live in `Core/Presentation/`; feature 531's invariant scan and feature 532's `Core/Content` scan keep their file
  lists: feature 531's lists one directory without recursion and keeps only `.swift` names (`contentsOfDirectory` of
  `Core/`, checked 2026-11-29), and feature 532 puts its sources in `Core/Content/` for the same reason (its plan,
  checked again when its generator test exists), so a subfolder stays outside them. Rationale: shaders legitimately
  contain `sin(`/`cos(` and time, and the snapshot uses Doubles; the kernel's no-clock, no-float rules must keep
  applying to the kernel only (features 513 and 523's lesson).
- **R3 Drawn values are judged values.** Decision: the snapshot draws the play's report — while playing the predicted
  commit report of the plan (ghost fractures at 60 % brightness, ghost lifts raised 0.05 with dashed outlines), after
  the commit the same report with the pieces parted; pieces, piece names, step costs, crossed seams, energy spent and
  left, lifted and supported pieces, exposed nodes and seams and the first failure are the report's integers; a target
  is filled when in `exposedNodes`, a seam bright when in `exposedSeams`, a pip filled when its piece is in
  `supported`. Nothing is re-judged. Rationale: renderer purity (INV-08, INV-10) and the archived "CPU-GPU visual
  discrepancy" row.
- **R4 Painter's order for everything.** Decision: backdrop, quarry floor, then the remaining pieces cell by cell (rows
  H − 1 up to 0; within a row from the outer columns toward the column under the eye), each cell with its front face,
  its top face (cell above off the lattice, in another piece after a commit, or lifted), its side faces toward another
  piece, its bevels, chunk-edge lines and fracture lines; then the seams, the gems and the plane lines; then the lifted
  pieces with their own gems and seams by lowest row from H − 1 up; then sparkle and dust; then the gauges and the
  actions bars, then the additive glow; depth testing off and no culling (the window surface has no depth buffer).
  Rationale: features 503, 513 and 523; the front faces are coplanar, and with the eye at (0, −3.2, 1.6) above the slab
  each row's top faces and bevels lie over the row below, while a raised piece lies in front of and above the slab.
- **R5 Bevelled pieces.** Decision: each piece is the extruded union of its lattice cells; at `level-0` and `level-1`
  every front and top edge on a piece boundary (another piece, a lifted piece or off the lattice) carries a bevel of
  width 0.06·s in 3 or 1 segments; the front face inside the bevel is flat at y = −0.2 at every tier; at `level-2`
  square edges. After a commit every piece is inset 0.02·s along its fracture edges, opening a groove whose floor
  carries the seam glow. Normals come from the bevel segments; side faces face outward. Rationale: "deterministic
  Voronoi chunk meshes" read as convex chunks drawn from the kernel's own lattice, with the judged cells exact at every
  front-face centre.
- **R6 Fractures, seams and planes as flats.** Decision: a fracture is a straight quad 0.15·s wide along each unit edge
  between pieces of one chunk; the zigzag (amplitude 0.06·s, period 0.25·s, a fixed triangle wave whose phase is zero
  at each edge's ends and midpoint) is cut in the fragment shader from the edge-length coordinate in `a_uv.y`; a seam is
  a ribbon 0.05·s wide 0.004 in front of the face between node centres, dotted (value 0) when buried and solid (value 1)
  when exposed, with a 0.015·s molten-rose core for critical seams; plane lines are 0.02·s wide (0.035·s selected)
  dashed by `a_uv.y`, the selected one solid. Rationale: the zigzag cut in the shader keeps level-2 under 10,000
  vertices with all 218 interior edges fractured; the CPU reference's fracture midpoint lies on the line at every tier.
- **R7 Materials in uv, flats by signed distance.** Decision: as feature 523: `a_uv.x` = material code + 0.25 · value
  + 0.5 when broken; `a_uv.y` carries a local coordinate (backdrop height, edge length, dash and strata coordinate);
  flats (stars, discs, rings, outlines, pips, bars, ticks, crosses) cut out by signed distance. The slate value is the
  chunk's fixed hash 0 … 0.3 (mix toward slate deep), a seam's value its exposure, an energy segment's its fill; strata
  every 0.08·s and bedrock hatching every 0.12·s are computed per fragment from the face's plane coordinate. Rationale:
  the shared renderer binds only position, normal and uv; a face cannot carry three values in one float.
- **R8 Decoration only.** Decision: dashes, sparkle, dust, glow pulses, the rise and the won blaze are decoration;
  Reduce Motion stops the moving ones (`u_motion` 0) and sets the lift fraction to 1; Reduce Flashing caps the glow and
  the blaze (`u_glowLimit`); no flash at any tier. The blaze mixes a gem's fill toward glow #FFF1E0 by at most 0.5 and
  the glow shells lie outside the gem radius (0.32 … 0.5·s), so a gem centre keeps its hue for the frame checks.
  Rationale: renderer purity, accessibility, and the emerald and molten-rose checks after a win.
- **R9 Shape is the non-colour twin.** Decision: every element kind has its own shape (spec clarification Q2): a
  six-pointed star target (filled exposed, hollow buried), a disc in a ring for a critical gem, a small disc for a
  plain gem, solid or dotted seams, a dashed plane (solid selected), a jagged fracture, a raised outlined piece (dashed
  outline before the commit, solid after), hatched bedrock, segment lengths with ticks, filled or hollow pips, a row of
  bars. Rationale: FR-R02G2403-010.
- **R10 Camera.** Decision: eye (0, −3.2, 1.6) looking at (0, 0, 0.75), fitted to x −1.05 … 1.05, y −0.36 … 0.32,
  z −0.38 … 2.1 with a 5 % margin for aspect 0.4 … 2.5. Rationale: the slab, the lifted pieces at their highest, the
  sparkle and dust, the gauges and the actions bars fit every phone and tablet aspect.
- **R11 The lift fraction.** Decision: presentation state of the adapter, never in the digest: 0 while playing; after a
  commit smoothstep of (time − committedAt) / 0.5 s clamped to 0 … 1, where committedAt is set by the presenter's
  `noteShown(time:)` after it draws the first snapshot after the commit (so that snapshot has f = 0); 1 under Reduce
  Motion, after a restore of a committed play and in `snapshotForRendering` of a committed play (the settled frame the
  frame checks draw); 0 again after undo, `level.next`, reset and a restore of a playing trace. Rationale: the snapshot
  call stays non-mutating as feature 523's; time advances only the rise, never the kernel.
- **R12 Reuse of R02-G23-03 patterns.** Decision: adapter structure, certified-candidate table (each R02-G24-02
  witness's `skipped`, copied at implementation; a candidate certified directly through feature 532's internal
  `CrystalQuarryGenerator.attempt(_:index:previous:profile:)` with `previous: nil` (the witnesses verify that way), as
  `ErosionPainterExperienceCore.certify` does, the whole `CrystalQuarryCatalog.levels()` only if it no longer
  certifies), snapshot, presenter, fallback, tier log, frame probes, scenario manifest and registration follow
  `ErosionPainter…` as recorded at R02-G23-03 one for one, without the later gates' additions (picker, gestures, hints,
  progress, sound, golden frames). Rationale: proven at X-R02-G23.
- **R13 Quality profile.** Decision: one `QualityLevel` per tier, best first; element share = (sparkle + dust) / 112
  (1, 0.5, 0), iteration share = (bevel segments + 1) / 4 (1, 0.5, 0.25), effect passes = glow shells (2, 1, 0); the
  Core's tier names equal the presenter's levels (X gate rule, declared now).
- **R14 Bounds of this feature.** Decision: on the extreme level (12 × 10, 12 seeds, 3 bedrock seeds, 16 planes of
  every direction, 16 nodes, 24 seams, a plan of 24 steps, energy 1 and 99, budgets 1 and 24) the board mesh has at most
  40,000, 20,000 and 10,000 vertices by tier, the glow at most 3,000, draw calls 2, 2 and 1, and every vertex, normal
  and uniform is finite and inside the fitted box, at f = 0 and f = 1. Rationale: spec clarification Q3; these limits
  make SC-R02G2403-003 checkable on the host.
- **R15 Broken colour.** Decision: #C34CFF (violet magenta), not feature 523's #FF4FD8, which lies too close to molten
  rose #FF4F7B; the failing element is drawn with the broken offset only in stage `failed`, never for the predicted
  failure while playing. Rationale: the failure must stand out from the rose gems and the amber fractures in hue, and
  its shape (outline, cross, star outline, fracture line, ring) carries it as well.
- **R16 Acceptance scenarios.** Decision: row r opens level (7 · (r − 1) + 79) mod 100 + 1 with seed level − 1, so the
  80 rows visit 80 distinct levels; the command cycles commit path, select fracture seam, rotate cleavage, split chunk,
  expose gem paired with gem clipped away (`r02-g24.stage`), inconsistent chunk identity (`action.out-of-range`,
  `cell.split [12, 0]`), non-manifold shard (`r02-g24.action`, `plan.unsplit` with no split), small chunk explosion
  (`r02-g24.action`, the split repeated) and occluded seam (`r02-g24.action`, the lift repeated); rotate cleavage uses
  `plane.rotate` when the level's set has more than one direction, else `plane.select [1]`. Rationale: spec
  clarification Q4; every refusal is reachable on every catalog level (column 12 lies outside 0 … 11, a fresh play has
  no split, every level has at least two planes); the scenario tests assert that every row has a split command and a
  lift command, so the repeated split and lift exist: the certified plan's first split, or, on the 16 catalog levels
  whose certified plan only lifts (16, 21, 22, 26, 27, 36, 37, 56, 61, 66, 76, 81, 86, 87, 91, 96; split-chunk rows 9,
  29, 44, 49, 59, 64, 69, 74 and 79), the first legal split in the rules' move order with its `plane.select` when needed
  (found at implementation, 2026-11-29).
