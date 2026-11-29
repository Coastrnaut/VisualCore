# Feature Specification: R02-G24-03 — Crystal Quarry: procedural materials and hero renderer

**Feature Branch**: `533-crystal-quarry-procedural-materials-and-hero-renderer` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-03 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2403-###,
SC-R02G2403-###, T-R02G2403-###

**Input**: User description: the archived R02-G24-03 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Render signature geometry and materials entirely in shaders and generated meshes" for Crystal Quarry (code-only hero:
"black slate parting to show incandescent crystalline constellations"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/533-crystal-quarry-procedural-materials-and-hero-renderer`; FR-R02G2403-###,
  SC-R02G2403-###, T-R02G2403-###.
- **Packaging (ADR-0009):** the source's `Apps/CrystalQuarry` becomes the experience target `CrystalQuarryExperience`
  (with its tests) in `Packages/ExperiencesRound02/CrystalQuarry/Experience` beside the existing `CrystalQuarryCore`;
  the experience `r02-g24.crystal-quarry` (free) is registered in the catalog as a candidate (not available) and linked
  into the one app, as Erosion Painter was at R02-G23-03; it becomes available only at its gate X-R02-G24.
- **Superseded parts of the source prompt:** price and "no IAP" (free under the shared purchase controller); the Round 2
  lock and per-round device campaign (ImplementationLock-100); "content count 86" (the catalog's "86 solver-certified
  stages") is a milestone figure — the catalog is the 100 certified levels of R02-G24-02. **Device-only items:**
  frame-time and thermal budgets on D1/D2/D3, recorded as `{device}` tasks for after ImplementationLock-100.
  **Owner-only items:** none.
- **Shared features used:** R02-F05 (generated meshes), R02-F07 (emissive and glow passes), R02-F10 (quality tiers and
  non-colour clues), R02-F11 and R02-F12 (constructive and convex geometry) and the shared custom-shader mesh renderer
  added at R02-G01-03, through the existing VisualCore packages; the kernel of R02-G24-01 (lattice of cells, Voronoi
  chunks with bedrock, cleavage planes, splits with cut costs, pieces, gem nodes with targets and critical parts, seams,
  exposure, support, the energy and the commit report) and the 100 certified levels of R02-G24-02 (with their pinned
  catalog digest); this gate starts after R02-G24-02 is recorded.
- **Model:** feature 523 (Erosion Painter's hero renderer and experience), itself modelled on features 513 and 503.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
523's answers where the games agree. Facts checked in code (read-only, 2026-11-29): Erosion Painter's experience as
recorded at R02-G23-03 is the pattern in this package — a Core adapter (`…ExperienceCore`) with a table of certified
candidate indices (`certifiedCandidates`), an immutable scene snapshot, three tiers (`level-0` … `level-2`, richest
first) with a `qualityProfile`, a CPU projection reference and palette, GLSL sources in `Core/Presentation` with
material codes in the uv stream (code + 0.25 · value + 0.5 when broken; the shared `ShaderMeshRenderer` binds only
position, normal and uv, with 32-bit indices), an iOS-only experience target (experience, presenter, scene, controls),
a presenter that declares frame `probes(_:)` (two backdrop corners, class `dark`: Rec. 709 luma below 40 of 255; its
lower corners since feature 524) and quality levels equal to the Core's `qualityTiers`, a fallback through the shared
unlit mesh renderer with `fallbackReason` and `tierLog`, a scenario manifest (`controls`, `experience`, `kind`, `round`,
`scenarios`, `schema`; the nine standard scenarios, `full-playthrough`, `hero`, `acceptance-001` … `080`, three
fixtures) and a registration with content facts in `Catalog/registrations.json`; the window surface has no depth
buffer, so everything is drawn in painter's order with depth testing off and no face culling. The Crystal Quarry
kernel (`Packages/ExperiencesRound02/CrystalQuarry/Core`, five files, no subfolders) provides the level
(`CrystalQuarryLevel`: W 4 … 12 × H 4 … 10 lattice, cells (column, row) from (0, 0) at the top left, row 0 under the
open face, rows increasing downward; 3 … 12 seeds, 0 … 3 bedrock seeds whose chunks hold a row H − 1 cell; 2 … 16
planes of four directions — horizontal r < k, vertical c < k, rising c + r < k, falling c − r < k — running between
cell centres; 2 … 16 nodes `plain`, `critical` or `target` (1 … 8 targets) at non-bedrock cells; 1 … 24 seams of
Chebyshev reach 1 … 3, each `critical` or not; energy 1 … 99; budget 1 … 24; tutorial flag), the exact report
(`CrystalQuarryReport`: chunks and pieces [row][column], piece names, steps with cost, energy before and crossed
seams, energy spent and left (negative only on an `energy` failure), lifted and supported pieces, the support graph,
exposed nodes (nodes in lifted pieces excluded) and exposed seams, the first failure `energy`, `cleaved`, `carried`,
`collapse` or `buried`, codes `energy`, `gem`, `collapse`, `buried`), the play (`CrystalQuarryPlay`: actions
`select(plane)`, `rotate`, `split(cell)`, `unsplit`, `lift(cell)`, `unlift(cell)`, `commit`; only split and lift spend
an action; commit spends nothing and ends the level `won` or `failed`; undo also from `failed`; the selection is in the
fingerprint, not the plan; `replay(level:records:)`), the puzzle contract (`CrystalQuarryPuzzle`, moves `split(cell,
plane)` and `lift(cell)`) and words for every cell, node, seam, step, failure and progress; refusals carry `r02-g24.*`
codes (`level`, `action`, `budget`, `stage`, `stale`, `newer-schema`, `malformed`). `CrystalQuarryCore` depends only
on VisualCoreSimulation and VisualCoreMath. A certified level's start plan is never won (the level refuses one with
every target exposed at load; with no lifts every chunk is supported), so committing it fails `buried`. R02-G24-02 adds
the 100-level catalog with witnesses and pins its digest
(`eae8c1a8ae29f99abd7fb1a23096ad4a792bd0038e43ee87d8ec8bb1607501ef`, measured 2026-11-29), copied into the registration
at implementation; a candidate is certified through its generator's internal `attempt` with no previous level, as
the witnesses verify. No `CrystalQuarryExperience` exists yet. `ExperienceRegistry.candidates` is empty;
`AppModelTests` uses `r02-g24.crystal-quarry` as its synthetic unregistered candidate; the next round-two game is
`r02-g25.starlight-surveyors`; the archived matrix has 80 acceptance rows R2-G24-QA-001 … 080 in eight areas of ten
(rows 1 … 10 name levels 080, 087, … 043, i.e. (7 · (r − 1) + 79) mod 100 + 1; commands cycle `commit path`, `select
fracture seam`, `rotate cleavage`, `split chunk`, `expose gem`, paired with the illegal conditions `gem clipped away`,
`inconsistent chunk identity`, `non-manifold shard`, `small chunk explosion`, `occluded seam`); the catalog's design
gives the palette "slate obsidian, emerald and molten rose", the geometry "deterministic Voronoi chunk meshes with
internal seam shader", the timestep 0.008333 s and the hero "black slate parting to show incandescent crystalline
constellations".

- Q: What exactly does the scene show, and how does it map the lattice to space? → A: the lattice is a vertical cross-
  section in the plane y = 0 (x right, z up, rows downward), extruded in depth into a block y −0.2 … 0.2 (front face at
  y = −0.2, toward the camera). One fit rule per level: with s = min(1.9 / W, 1.5 / H), cell (c, r) has its front-face
  centre at ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s), so the slab spans at most x −0.95 … 0.95, z 0.1 … 1.6
  and nothing a player does changes the scale. Drawn in painter's order with depth testing off and no face culling: the
  backdrop (a quad perpendicular to the view axis, computed per fragment with no texture: a still vertical gradient from
  quarry low #141821 at the bottom to quarry high #05070B at the top, the same at every tier); the quarry floor (a plate
  x −1.05 … 1.05, y −0.32 … 0.32, top at z = 0.1, sides down to z = 0, floor #1B1D22 with floor edge #2A2D33); then the
  remaining (not lifted) pieces cell by cell, rows from H − 1 up to 0 and within a row from the outer columns toward the
  column under the eye, each cell with its front face, its top face where the cell above is off the lattice, in another
  piece after a commit or in a lifted piece, its side faces where the neighbour is in another piece, its chunk-edge
  lines (0.012·s, chunk edge #0A0B0E on every boundary between chunks) and its fracture lines (every boundary between
  pieces of one chunk: a zigzag of amplitude 0.06·s and period 0.25·s from a fixed pattern, fracture #FFB347); then the
  seams (straight ribbons 0.05·s wide between node centres on the front face, 0.004 in front of it); then the gems
  (Q2's shapes, radius ≤ 0.32·s, at node centres 0.006 in front); then the plane lines (each plane of the level as a
  dashed line 0.02·s wide on the front face clipped to the slab rectangle: horizontal at z = 0.1 + (H − k)·s, vertical
  at x = (k − W/2)·s, rising along c + r = k − 0.5 and falling along c − r = k − 0.5 in cell-centre coordinates; the
  selected one solid and 0.035·s wide); then the lifted pieces with their own gems and seams, ordered by their lowest
  row from H − 1 up; then the gauges and the actions bars; the glow is additive and drawn last. Before a commit the
  predicted report of the plan is drawn as a ghost: its fracture lines at 60 % brightness and its lifted pieces raised
  0.05 with a dashed lift outline (#D7E3F4); after a commit the pieces part: every piece is inset 0.02·s along its
  fracture edges (the groove shows seam glow), fracture lines at full brightness, and the lifted pieces rise to 0.45 · f
  above their place, f the lift fraction (Q3). Bedrock chunks are drawn in bedrock #3A3630 with diagonal hatching every
  0.12·s. The gauges lie on a plate in the plane y = −0.34 facing the camera, x −0.95 … 0.95, z −0.36 … 0.0 (gauge plate
  #1A1E26): the energy bar at z = −0.08 (0.07 tall) with segments of length proportional to energy spent and energy left
  (max(left, 0)) over the level's energy (energy spent #4A3A2E, energy left #FFB347) and ticks (tick #E0E6EE) every 10
  units and at the segment boundary; a row of pips at z = −0.2, one per target (filled when exposed), a gap, one per
  remaining non-bedrock piece (filled when supported), diameter min(0.05, 1.9 / (2 · count)); the actions bars at
  z = −0.3 (each 1.9 / budget wide with a gap of a fifth, 0.035 tall), lit for the actions left (actions lit #E8C26A,
  actions unlit #2A2E38). The camera is a fixed authored perspective (eye (0, −3.2, 1.6) looking at (0, 0, 0.75))
  fitted to the box x −1.05 … 1.05, y −0.36 … 0.32, z −0.38 … 2.1 (the slab top 1.6, a lifted piece up to 2.05, sparkle
  and dust up to 2.1) with a 5 % margin for aspect 0.4 … 2.5. Nothing drawn is consulted by the rules. Impact:
  FR-R02G2403-001, 002, 003, 006; SC-R02G2403-003.
- Q: Which materials and palette are used, how are the non-colour twins drawn, and how close must colours be? → A:
  Materials are computed in the fragment shaders, never sampled: slate — slate #2B2F36 mixed toward slate deep #16181D
  by a fixed per-chunk value hash (0 … 0.3) and fine strata lines every 0.08·s, with an obsidian sheen (obsidian sheen
  #6E7A8C, a Blinn highlight from a key light at direction (−0.4, −0.6, 0.7)) on faces turned toward it; bevels catch
  the sheen; internal seam shader — each seam's ribbon glows seam #8FF5D2 (critical seams carry a molten-rose core line
  #FF4F7B 0.015·s wide), dimmed to 35 % while buried (both ends not exposed) and brightened to 100 % when exposed
  (the report's `exposedSeams`), strongest within 0.15·s of a fracture line (the "seams emerge through fractures"
  reading); gems — target emerald #2BD98B with emerald deep #0F7A4E facets, critical molten rose #FF4F7B, plain gem
  #9FB4C8; after a won commit the exposed gems and seams blaze toward glow #FFF1E0 (the incandescent constellation);
  the quarry floor and bedrock as Q1. The twins: a target is a six-pointed star of radius 0.32·s (filled when exposed,
  hollow when buried); a critical gem a disc of 0.2·s inside a ring 0.24 … 0.3·s; a plain gem a small disc of 0.14·s;
  seams solid when exposed and dotted when buried; a plane a thin dashed line (the selected one solid and wider); a
  fracture a jagged line; a lifted piece raised with a dashed outline (solid after the commit); bedrock hatched; the
  energy by segment length with ticks; targets and supported pieces by filled or hollow pips; actions by a row of
  bars; failures by the broken shape of Q3, so no information is carried by hue only. Palette: quarry low #141821,
  quarry high #05070B, floor #1B1D22, floor edge #2A2D33, slate #2B2F36, slate deep #16181D, obsidian sheen #6E7A8C,
  bedrock #3A3630, chunk edge #0A0B0E, fracture #FFB347, seam #8FF5D2, emerald #2BD98B, emerald deep #0F7A4E, molten
  rose #FF4F7B, plain gem #9FB4C8, plane line #7F8FA6, selected plane #E8F1FF, lift outline #D7E3F4, gauge plate
  #1A1E26, energy spent #4A3A2E, energy left #FFB347, tick #E0E6EE, pip #2BD98B, actions lit #E8C26A, actions unlit
  #2A2E38, broken #C34CFF (a violet magenta: the earlier games' #FF4FD8 lies too close to molten rose), glow #FFF1E0.
  The CPU palette (`CrystalQuarryPalette`) and the shader constants are the same values (a source test compares them).
  Colour bounds for the frame checks are in luminance and channel differences on 0 … 1 values, as feature 523: at least
  0.15 … 0.3 brighter, at least 0.05 different, at least 0.08 of one channel above another, and a backdrop patch within
  0.06 of its gradient colour (Q5). Impact: FR-R02G2403-002, 006, 010; SC-R02G2403-001.
- Q: What do the three quality tiers change, what limits hold, what happens on a shader failure, and how does a commit
  animate? → A: `level-0` (richest): bevels of 0.06·s with 3 segments on every piece's front and top edges, 48 sparkle
  points (hashed twinkling stars on exposed gems and seams, more after a win), 64 dust particles (hashed motes drifting
  in the fracture grooves and below lifted pieces, never in the outer tenth of the frame), 2 glow shells around gems,
  exposed seams and committed fractures; `level-1`: 1 bevel segment, 24 sparkle points, 32 dust, 1 shell; `level-2`
  (the design's "Tier 0, D3-safe"): square edges, no sparkle, no dust, no glow. The backdrop, the floor, every piece's
  front face inside its bevel, the node centres, seam paths, plane lines, fracture lines, lift heights, pips, gauges,
  actions bars and colours are the same at every tier. Levels are ordered richest first; the Core's `qualityTiers`
  equals the presenter's levels; `qualityProfile` gives element share = (sparkle + dust) over the best tier's (1, 0.5,
  0), iteration share = (bevel segments + 1) / 4 (1, 0.5, 0.25) and effect passes = glow shells (2, 1, 0); the
  presenter logs each tier change with its reason. Limits, checked on the extreme level (12 × 10, 12 seeds, 16 planes,
  16 nodes, 24 seams, a plan of 24 steps): board-mesh vertices at most 40 000 (`level-0`), 20 000 (`level-1`) and
  10 000 (`level-2`), glow-mesh vertices at most 3 000, draw calls 2, 2 and 1 (board, glow); every vertex, normal and
  uniform finite and inside the fitted box. The presenter draws from an immutable `CrystalQuarrySceneSnapshot` (the
  level's lattice, seeds, bedrock, nodes with kinds, seams, planes; the play's stage, plan, selected plane, actions
  left and budget; from the kernel's report the chunks, pieces, piece names, steps with costs and crossed seams, energy
  spent and left, lifted and supported pieces, support graph, exposed nodes and seams and the first failure; the level
  number, the fit scale s, the lift fraction f and presentation time) made by the adapter; it never holds the kernel.
  All drawn values are the report's integers; nothing is re-judged. The lift fraction is presentation state of the
  adapter (never in the digest): 0 while playing, and after a commit smoothstep of (time − committedAt) / 0.5 s
  clamped to 0 … 1, committedAt the presentation time of the first snapshot after the commit; it is 1 under Reduce
  Motion and after a restore of a committed play, and 0 again after undo, `level.next`, reset and restore of a playing
  trace. If a program fails to compile or link, the scene draws the `level-2` geometry unlit with the shared unlit mesh
  renderer, keeps `fallbackReason` and keeps running; tier changes go to its `tierLog`; a zero-size view draws nothing;
  a memory warning releases the meshes, rebuilt on the next frame. Reduce Motion stops the sparkle, the dust and the
  rise (`u_motion` 0); Reduce Flashing caps the glow gain and the gems' blaze (`u_glowLimit`); no flash is drawn at any
  tier. A failure (only in stage `failed`, never for the predicted failure while playing) marks the failing element in
  the broken colour: energy — the failing step's fracture line and the split piece's outline; gem (`cleaved`) — the
  crossed critical seam and the step's fracture line; gem (`carried`) — the lifted piece's outline and the critical
  gem's ring; collapse — the unsupported piece's outline with a cross; buried — the buried target's star outline; the
  failure text names it, as the kernel's `failureDescription` does. Impact: FR-R02G2403-003, 004, 007, 010;
  SC-R02G2403-001, 002, 003.
- Q: What does the adapter accept, how does it open levels and what does it store? → A: the adapter
  (`CrystalQuarryExperienceCore`, experience id `r02-g24.crystal-quarry`) prepares certified level (seed mod 100) + 1
  from its table of certified candidate indices (each R02-G24-02 witness's `skipped`; the whole catalog only if that
  candidate no longer certifies), begun with its tutorial dismissed so the play is `playing`; seed 0 opens level 1, as
  for the other round-two games. Controls: `plane.select [index]` (the level's planes in ascending order),
  `plane.rotate`, `cell.split [column, row]`, `plan.unsplit`, `cell.lift [column, row]`, `cell.unlift [column, row]`,
  `quarry.commit`, `play.undo`, `play.redo` and `level.next` (the next certified level with a fresh play, 100 wraps to 1
  until progression at R02-G24-05), lower-case ids only, whole numbers only (`r02-g24.not-whole` otherwise). The
  declared ranges are column 0 … 11 and row 0 … 9 (`CrystalQuarryLevel.widths` and `heights` upper bounds − 1) and index
  0 … 15 (`planeCounts` upper bound − 1), so the engine refuses only values outside them (`action.out-of-range`); an
  index at or above the level's plane count is refused `r02-g24.plane` without touching the kernel; the kernel refuses
  selecting the selected plane, rotate with one direction, a split off the lattice, on a bedrock or lifted piece,
  repeated or with an empty side, unsplit with nothing to take back or under a lifted piece, a lift off the lattice, of
  a bedrock or lifted piece, an unlift of a piece not lifted and nothing to undo or redo with `r02-g24.action`, a split
  or lift with no action left with `r02-g24.budget` and anything outside `playing` (undo also in `failed`) with
  `r02-g24.stage`; every action is applied with the play's fingerprint, so `r02-g24.stale` cannot arise; a refused
  action changes nothing. Digest (domain `r02-g24.crystal-quarry.v1`): the level number and the play's fingerprint
  (never the record history, the lift fraction, the tier or a time). Snapshot schema 1: `{level, records}` with sorted
  keys; restore replays the records on a fresh play of that level (`CrystalQuarryPlay.replay`) and throws
  `CrystalQuarryRestoreRefusal` for a damaged payload, a level outside 1 … 100 or a trace the kernel refuses. Outcome
  `won` or `failed` while the play is in that stage, else nil. The scenario manifest
  `Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json` (kind `game`, round 2, schema 1, the ten controls)
  has the nine standard scenarios, `full-playthrough` (levels 1, 2 and 3 won with `level.next` between), `hero` (the
  certified plan of level 1 and `quarry.commit`: won, every target exposed, drawn at f = 1), `acceptance-001` …
  `acceptance-080` (row r opens level (7 · (r − 1) + 79) mod 100 + 1 with seed level − 1, so the 80 rows visit 80
  distinct levels; eight families of ten after the matrix's areas; the legal command and its illegal condition cycle as
  the matrix pairs them: commit path — the certified plan and `quarry.commit`, then gem clipped away — a `cell.lift` of
  the first node's cell after the level ended (`r02-g24.stage`); select fracture seam — `plane.select [1]`, then
  inconsistent chunk identity — `cell.split [12, 0]` (`action.out-of-range`); rotate cleavage — `plane.rotate` when the
  level's set has two directions, else `plane.select [1]`, then non-manifold shard — `plan.unsplit` with no split
  (`r02-g24.action`); split chunk — the certified plan's first split (its `plane.select` and `cell.split`), or on the 16
  levels whose certified plan only lifts the first legal split in the rules' move order (with its `plane.select` when
  needed), then small chunk explosion — the same `cell.split` repeated (`r02-g24.action`); expose gem — the certified
  plan up to its first lift, then occluded seam — the same `cell.lift` repeated (`r02-g24.action`)) and the fixtures
  `fixture-level-1-solved`, `fixture-commit-fails` (the start plan's commit fails `buried`) and `fixture-undo-redo`;
  every certified action comes from the generated level's minimal plan. The minimal control panel (labelled buttons, no
  segmented picker): a cell cursor with column −/+ and row −/+, Plane −/+, Rotate, Split, Unsplit, Lift, Unlift, Commit,
  Undo, Redo, Next level, and a text line with the kernel's cell, progress and failure words. Vertex streams as feature
  523: `a_uv.x` = material code + 0.25 · value (a fraction 0 … 1 for valued materials: a seam's exposure, a chunk's
  hash, an energy segment's fill) + 0.5 when broken; flats cut out by signed distance; a solid carries its unit normal.
  Programs are GLSL ES 3.00 with at most 16 vec4 uniforms, no texture samplers and only bounded loops; sparkle, dust and
  zigzags come from a fixed hash, never a random source. Impact: FR-R02G2403-003, 005, 008, 010; SC-R02G2403-002, 004.
- Q: How are rendered frames checked, and how is the candidate registered and packaged? → A: the Core's CPU reference
  projects through the same camera the front-face centre of the largest chunk, every gem centre and every critical
  gem's ring point (at 0.27·s to its right), the midpoint of the selected plane line inside the slab, the midpoint of
  the first fracture line, the front-face centre of every lifted piece at its drawn height, the gauge plate's left
  margin (x = −0.925) and the first actions bar, and gives the palette. Simulator tests render offscreen at 1,152 × 768
  at levels 1, 21, 41, 61 and 81 at each tier, twice per level — at opening (the start plan, playing) and after the
  certified plan's commit (won, f = 1) — and check, at points at least 6 pixels from every element drawn after them
  (the position tolerance): that the largest chunk's centre has luminance below 0.25 and differs from the backdrop at
  that point by at least 0.05 (slate); that every critical ring point has red above green and above blue by at least
  0.08 (molten rose); that every plain gem centre is brighter than slate by at least 0.15; that the selected plane's
  midpoint is brighter than the slate beside it by at least 0.3; that the first actions bar (lit at opening) has red
  above blue by at least 0.08; that the gauge plate's left margin differs from the backdrop by at least 0.05; after the
  commit, that every exposed target's centre has green above red and above blue by at least 0.08 (emerald), that the
  first fracture's midpoint has red above blue by at least 0.08 and that every lifted piece's centre differs from the
  backdrop by at least 0.05; and that the median of a 9 × 9 pixel backdrop patch in an upper corner matches the
  gradient colour at its height within 0.06; in the unlit fallback each sampled element matches its flat palette colour
  within 0.1. The presenter's `probes(_:)` are the two upper backdrop corners (0.02, 0.02) and (0.98, 0.02), class
  `dark` (both quarry colours have luma below 40 of 255; nothing is drawn above z = 2.1). `Catalog/registrations.json`
  gains `r02-g24.crystal-quarry` (tier free; capabilities of at most 40 characters: "Split rock to expose a gem
  network", "Exact whole-number cuts and support", "100 solver-certified levels", "Every action can be undone",
  "Three quality levels, same rules"; quality tiers `level-0` … `level-2`; the palette #05070B, #2B2F36, #2BD98B,
  #FF4F7B, #141821; the scenario manifest above; no permissions; a summary of at most 300 characters; content facts:
  100 levels and the catalog digest pinned by R02-G24-02, copied into the registration at implementation), and the
  bundled catalog is rebuilt from it with `available: false`. The package gains `CrystalQuarryExperience` (iOS only,
  `Packages/ExperiencesRound02/CrystalQuarry/Experience`: experience, presenter, slab scene, controls) and
  `CrystalQuarryExperienceTests` (`…/CrystalQuarry/ExperienceTests`) with the dependencies of Erosion Painter's; the
  adapter, snapshot, tier, palette, geometry, shaders and scenarios live in `CrystalQuarry/Core/Presentation/` inside
  `CrystalQuarryCore`, which gains VisualCoreScenes, VisualCoreExperience, VisualCoreDiagnostics and
  VisualCorePersistence (and its tests the first three), so the kernel's source scans and files stay unchanged and the
  Core still runs with `swift test` on the host. `project.yml` links `CrystalQuarryCore` and `CrystalQuarryExperience`;
  `ExperienceRegistry.candidates` gains `crystalQuarry` (examples none at schema 1, `openingSeed` 0, the scenario
  manifest in debug and automation builds), outside `all` until X-R02-G24; `AppModelTests` switches its synthetic
  unregistered candidate to `r02-g25.starlight-surveyors`. New names avoid the dependency audit's denylist. Impact:
  FR-R02G2403-006, 008, 009; SC-R02G2403-001, 004, 005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Watch black slate part to reveal glowing crystal constellations (Priority: P1) 🎯

A player opens Crystal Quarry and sees a slab of black slate from slightly above, its cross-section extruded into a
block of convex chunks with fine edges, resting on a darker quarry floor. Through the stone, faint glowing seams join
gem nodes into a constellation: target gems in emerald, critical gems ringed in molten rose, plain gems dimmer. The
cleavage planes show as thin guide lines across the slab, the selected one brighter; planned splits show as glowing
fracture lines through their pieces, and pieces marked for lifting hover slightly with an outline. When the plan is
committed, the slate parts along the planned fractures, the lifted pieces rise away and the exposed gems blaze into an
incandescent constellation, while an energy gauge, the targets exposed, the supported pieces and the actions left are
shown beside the slab.

**Why this priority**: the hero scene is the game's identity and the first thing a player sees.

**Independent Test**: on the simulator the experience opens a certified level and renders a frame whose chunks,
fractures, gems, seams, planes, lifted pieces, gauges and actions bars are where a CPU reference of the same snapshot
says they are, in the stated colours.

**Acceptance Scenarios**:

1. **Given** a certified level, **When** the experience opens it, **Then** a frame is rendered whose chunk, plane,
   fracture, gem, seam, gauge and actions-bar pixels match the CPU reference within stated bounds.
2. **Given** an action from the rule kernel, **When** the next frame is drawn, **Then** the selected plane, the planned
   splits and lifts, the predicted pieces, exposure and support, and the gauges show the new report, and the win or
   failure shown matches the kernel exactly.
3. **Given** a committed plan, **When** the frame is drawn, **Then** the pieces are drawn exactly as the kernel's report
   divides them, the lifted pieces are drawn away from the slab, and the exposed gems glow, while the digest is
   unchanged by drawing.

### User Story 2 - The picture never decides the game (Priority: P1)

Whatever the quality tier, frame rate, presentation time, camera or rendering failure, the drawn image never changes
the kernel's state or verdict; the renderer reads only the kernel's immutable snapshot, and the drawn pieces, costs,
exposure, support and energy are the kernel's exact values.

**Why this priority**: the rules are exact integers on a lattice; a picture that decided anything would break them.

**Independent Test**: changing tier, presentation time and frame count never changes the kernel's digest; a failed
shader leaves the logical state intact and shows a fallback.

### User Story 3 - Three quality tiers (Priority: P2)

On older hardware the scene uses fewer chunk bevels, fewer sparkle points, no dust and no glow but keeps the same
objective, pieces, gems, colours and indicators; the selected tier and its reason are logged.

**Why this priority**: the app runs on three device classes.

**Independent Test**: tiers 0, 1 and 2 draw the chunks, planes, fractures, gems, seams, gauges and actions bars at the
same places; only the bevels, sparkle, dust and glow change.

### User Story 4 - A registered candidate (Priority: P2)

The experience is part of the one app's catalog as a candidate: tests and debug builds can open it, players do not see
it as available, and the experience package, registry, catalog and content checks pass.

**Why this priority**: later features build on the candidate; players must not see it before X-R02-G24.

**Independent Test**: the package, registry and catalog checks pass; the app's unit tests open the candidate.

### Edge Cases

- **A shader that fails to compile or link:** the scene shows the documented fallback (the minimal tier, unlit), keeps
  the program name and reason, and the logical state is unchanged.
- **Zero-size or very small views, rotation and resize:** a zero-size view draws nothing and reports no error; for every
  aspect ratio from 0.4 to 2.5 the camera fits the slab, the lifted pieces at their highest, the gauges and the actions
  bars with a margin of at least 5 % on each side.
- **Extreme levels:** lattices of 4 × 4 and 12 × 10, 3 and 12 seeds, 2 and 16 planes of every direction, 2 and 16 gem
  nodes, 1 and 24 seams, energy 1 and 99, budgets 1 and 24, plans of 0 and 24 steps: every vertex and uniform stays
  finite and inside the fitted box.
- **Colour-blind players:** targets, critical gems, plain gems, planes, fractures and lifted pieces differ by shape (a
  star-cut target gem, a ringed critical gem, a small round plain gem, a thin dashed plane line, a jagged fracture line,
  a raised outlined piece) as well as colour; an exposed target is filled and a buried one hollow; seams carry exposure
  by a solid or dotted line; gauges carry the energy by segment length with labelled ticks, targets exposed and pieces
  supported by filled or hollow pips, actions by a row of bars; every cell, piece, plane, gem, seam, measure and failure
  can be named in words by the kernel, so no information is carried by hue only.
- **A failure (energy, gem, collapse, buried):** the failing element is marked in the broken colour (the split that ran
  past the energy, the critical seam cut or the critical gem carried away, the unsupported piece, the buried target);
  the failure shown names it, as the kernel's reason does.
- **A won level:** every target shows filled, the exposed seams glow and, at the richer tiers, the constellation
  sparkles; the frame checks use the same positions.
- **Memory warning:** caches are released and rebuilt on the next frame.
- **Reduce Motion:** nothing moves by itself (lifted pieces are drawn at their raised place without a rising animation;
  sparkle and dust are still); Reduce Flashing caps the glow and the gems' brightening to the shared limit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2403-001**: The experience MUST render the slate slab (the lattice cross-section extruded into a block of
  generated convex chunk meshes with bevelled edges), the quarry floor, the cleavage planes, the planned fractures, the
  lifted pieces, the gem nodes, the seams, the gauges and the actions bars entirely from generated geometry and shader
  code, with no image assets.
- **FR-R02G2403-002**: Materials MUST show black slate with obsidian sheen, emerald target gems, molten-rose critical
  gems, glowing mineral seams that emerge through the fractures, a bright selected plane and an incandescent exposed
  constellation, computed in shaders; every element also has its shape or pattern.
- **FR-R02G2403-003**: The renderer MUST read only an immutable snapshot of the kernel state; no rendering result, tier,
  time, camera or failure may change the kernel's state, digest or verdict; drawn pieces, costs, exposure, support and
  energy MUST be the kernel's values.
- **FR-R02G2403-004**: The experience MUST offer three quality tiers that change only bevels, sparkle, dust and glow,
  never the pieces, gems, colours, objective or indicators; the selected tier and the reason MUST be logged.
- **FR-R02G2403-005**: The experience MUST adapt the kernel to the shared experience contract (preparation from a seed,
  actions for select, rotate, split, unsplit, lift, unlift and commit, undo, redo and next level, digest, snapshot and
  restore), opening certified levels of R02-G24-02.
- **FR-R02G2403-006**: A CPU reference of the scene's projection and palette MUST exist so rendered frames can be
  checked on the simulator within stated bounds.
- **FR-R02G2403-007**: Shader failures, resizes, memory warnings, Reduce Motion and Reduce Flashing MUST be handled as
  the edge cases state.
- **FR-R02G2403-008**: The experience MUST be registered in the catalog as a candidate and linked into the one app; the
  experience package, registry, catalog, content and dependency checks MUST pass; it MUST NOT be shown as available.
- **FR-R02G2403-009**: Existing tests MUST pass unchanged except where a test names the next unregistered candidate or
  lists the registered entries, and the kernel's source scans (feature 531's invariant tests read the files directly in
  `Core/`, feature 532's generator test the files in `Core/Content/`) stay unchanged because the presentation sources
  live in a separate `Core/Presentation/` folder outside both; every new public name is documented; the reference
  regression passes; the Cores keep running on the host.
- **FR-R02G2403-010**: No information MUST be carried by hue alone (the non-colour twins of the edge cases), and the
  presenter MUST expose its tier log, fallback reason and frame probes for diagnostics, with no telemetry leaving the
  device.

### Key Entities

- **Scene snapshot**: the level's lattice, seeds and chunks, bedrock, planes, gem nodes with kinds, seams; the play's
  selected plane and plan (splits and lifts); from the kernel's report the pieces, costs, energy spent and left, lifted
  and supported pieces, the support graph, exposed nodes and seams, the first failure and the outcome; fit scale, stage,
  actions left, budget, level number and presentation time.
- **Slab geometry**: the chunk meshes and edges, the floor, the plane lines, fracture lines, lifted pieces, gems, seams,
  gauges and actions bars.
- **Quality tier**: 0, 1 or 2, with its bevels, sparkle, dust and glow.
- **Candidate registration**: catalog entry, quality tier names, palette, capabilities, content facts, scenario manifest
  and app link.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2403-001**: On the simulator, frames of 5 certified levels (1, 21, 41, 61, 81) at each tier match the CPU
  reference: chunk, plane, fracture, gem, seam, gauge and actions-bar positions within the stated tolerance and palette
  colours within the stated distance.
- **SC-R02G2403-002**: Across 200 seeded snapshots, tier changes, time steps and forced shader failures never change the
  kernel digest or verdict.
- **SC-R02G2403-003**: All generated vertex positions, normals and uniforms are finite and within stated bounds for
  every extreme setting.
- **SC-R02G2403-004**: The candidate passes the experience package, registry, catalog and content checks and opens in
  the app's unit tests; it is not listed as available.
- **SC-R02G2403-005**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds; the Cores still run with `swift test` on the host.
- **SC-R02G2403-006** {device}: after ImplementationLock-100, the frame time at each tier on D1/D2/D3 is measured and
  recorded (no device run before then).

## Assumptions

- Gestures (drag guided cleavage stroke, tap inspect mineral glow, rotate core) are R02-G24-04; hints and progression
  R02-G24-05; accessibility and polish R02-G24-06; persistence R02-G24-07. This feature gives the experience a minimal
  control panel (a cell cursor with column and row −/+, select plane −/+, rotate, split, unsplit, lift, unlift, commit,
  undo, redo, next level, each labelled) so it can be exercised on the simulator.
- The visual design is the project's own archived design; all geometry and shading are original code. "Black slate
  parting to show incandescent crystalline constellations" is read as the slab's chunks separating along the kernel's
  fractures and the lifted pieces rising away so the exposed gems and seams blaze; "deterministic Voronoi chunk meshes
  with internal seam shader" as each piece drawn as the extruded union of its lattice cells with bevelled edges and the
  seams shaded inside the stone, brighter where exposed; "glowing mineral seams emerge through geometric stone
  fractures" as the seam glow strongest along fracture lines and exposed faces. No physical accuracy is claimed; the
  shading is a mobile approximation, and the judged rock stays the kernel's lattice.
- The committed state is drawn from the kernel's report (lifted pieces displaced by a fixed lift height); before a
  commit, the predicted report of the plan is drawn faintly (ghost fractures and ghost lifts), as feature 523 drew the
  predicted run.
- Like Erosion Painter, the candidate's scenario manifest has the standard scenarios, `full-playthrough`, `hero`,
  fixtures and the 80 acceptance scenarios of the archived matrix (R2-G24-QA-001 … 080), and its registration carries
  the content facts (100 levels and the pinned catalog digest of R02-G24-02).
- `AppModelTests`' synthetic unregistered candidate moves to the next round-two game, `r02-g25.starlight-surveyors`.
- New type names avoid the dependency audit's denylist (no ProjectM, MilkDrop or preset-library names).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Required geometry (deterministic Voronoi chunk meshes with internal seam shader) | FR-R02G2403-001, 002 |
| Signature shader (glowing mineral seams through stone fractures) and palette (slate obsidian, emerald, molten rose) | FR-R02G2403-002 |
| Frame architecture (snapshot → adapter → scene → GL) | FR-R02G2403-003, 005 |
| Quality tiers 0/1/2, tier log | FR-R02G2403-004, 010 |
| Renderer purity, stability (INV-08, INV-10) | FR-R02G2403-003; SC-R02G2403-002, 003 |
| Real render captures | FR-R02G2403-006 |
| Accessibility (non-colour clues, Reduce Motion, Reduce Flashing), observability | FR-R02G2403-007, 010 |
| "Register it in the catalog" (override) | FR-R02G2403-008 |
| No Stage One breakage | FR-R02G2403-009 |

## Negative Requirements / Excluded scope

- No second renderer, no image assets, no texture samplers, no network, no telemetry, no store listing, no
  advertising, no gestures beyond the minimal control panel, no physical fracture simulation in the renderer, no device
  run before ImplementationLock-100, no availability before X-R02-G24.
