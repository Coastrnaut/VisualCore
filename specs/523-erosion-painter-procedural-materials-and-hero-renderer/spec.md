# Feature Specification: R02-G23-03 — Erosion Painter: procedural materials and hero renderer

**Feature Branch**: `523-erosion-painter-procedural-materials-and-hero-renderer` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Clarified

**Ledger gate**: R02-G23-03 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2303-###,
SC-R02G2303-###, T-R02G2303-###

**Input**: User description: the archived R02-G23-03 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Render signature geometry and materials entirely in shaders and generated meshes" for Erosion Painter (code-only
hero: "mesas dissolving into shining rivulets under spectacular algorithmic weather"), with the canonical overrides of
ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/523-erosion-painter-procedural-materials-and-hero-renderer`; FR-R02G2303-###,
  SC-R02G2303-###, T-R02G2303-###.
- **Packaging (ADR-0009):** the source's `Apps/ErosionPainter` becomes the experience target
  `ErosionPainterExperience` (with its tests) in `Packages/ExperiencesRound02/ErosionPainter/Experience` beside the
  existing `ErosionPainterCore`; the experience `r02-g23.erosion-painter` (free) is registered in the catalog as a
  candidate (not available) and linked into the one app, as Mycelium Architect was at R02-G22-03; it becomes available
  only at its gate X-R02-G23.
- **Superseded parts of the source prompt:** price and "no IAP" (free under the shared purchase controller); the Round 2
  lock and per-round device campaign (ImplementationLock-100); "content count 76" (the catalog's "76 solver-certified
  stages") is a milestone figure — the catalog is the 100 certified levels of R02-G23-02. **Device-only items:**
  frame-time and thermal budgets on D1/D2/D3, recorded as `{device}` tasks for after ImplementationLock-100.
  **Owner-only items:** none.
- **Shared features used:** R02-F05 (generated meshes), R02-F07 (emissive and glow passes), R02-F10 (quality tiers and
  non-colour clues) and the shared custom-shader mesh renderer added at R02-G01-03, through the existing VisualCore
  packages; the kernel of R02-G23-01 (grid of heights, outlets, protected ridges with guards, flood basin, target
  canyon with drains and target heights, editable cells, clouds, epochs, the erosion report and the material ledger)
  and the rain sites and 100 certified levels of R02-G23-02 (pinned catalog digest
  4237a40d4bf37d5afd9d7508ffc636bd6cc40b8bf237fa70fee0a4cb5b0aae83); this gate starts after R02-G23-02 is recorded.
- **Model:** feature 513 (Mycelium Architect's hero renderer and experience), itself modelled on feature 503.

## Clarifications

### Session 2026-11-28

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
513's answers where the games agree. Facts checked in code (read-only, 2026-11-28): Mycelium Architect's experience as
recorded at R02-G22-03 is the pattern in this package — a Core adapter (`…ExperienceCore`) with a table of certified
candidate indices (`certifiedCandidates`, each witness's `skipped`), an immutable scene snapshot, a tier type of three
levels (`level-0` … `level-2`, richest first) whose `qualityProfile` maps element share, iteration share and effect
passes, a CPU projection reference and palette (`…Palette`, `rgb(…)` constants), GLSL sources in `Core/Presentation`
with material codes in the uv stream (code + 0.25 · value + 0.5 when broken; the shared `ShaderMeshRenderer` binds only
position, normal and uv, with 32-bit indices), an iOS-only experience target (`…Experience.swift`, presenter, scene,
controls), a presenter that declares frame `probes(_:)` (two backdrop corners, class `dark`: Rec. 709 luma below 40 of
255) and quality levels equal to the Core's `qualityTiers`, a fallback through the shared unlit mesh renderer with
`fallbackReason` and `tierLog`, a scenario manifest (`controls`, `experience`, `kind`, `round`, `scenarios`, `schema`;
the nine standard scenarios, `full-playthrough`, `hero`, `acceptance-001` … `080` and three fixtures) and a
registration with content facts in `Catalog/registrations.json`; the window surface has no depth buffer, so everything
is drawn in painter's order with depth testing off and no face culling. The Erosion Painter kernel
(`Packages/ExperiencesRound02/ErosionPainter/Core`) provides the level (a 4 … 16 grid of heights in floor 0 … 59 …
ceiling ≤ 60, 1 … 3 outlets, ridges with guards, basin, 1 … 32 canyon cells with target drains and heights and
tolerances 0 … 2 and 0 … 4, editable cells, reserve 0 … 64, at most 6 placed clouds and 0 … 8 fixed rain cells, rain
1 … 8, rate 1 … 4, capacity ≤ 8, epochs 1 … 32, budget 1 … 24, optional 2 … 12 rain sites), the arrangement (summed
edits, sorted clouds), the exact report (start heights; per epoch the heights at its start, drains `toward(d)`,
`outlet(i)` or `pit`, flow, eroded, deposited, exported; final heights and drains; the ledger ground + reserve +
exported; basin water; the first failure `flood`, `ridge`, `drainage` or `depth`; a flood or ridge run stops at the
failing epoch, which is the last, a flood epoch with nothing applied), the play (actions `raise`, `lower`, `spillway`,
`rain`, `clearRain`, `run`; undo, redo, `replay(level:records:)`) and words for every cell, drain, failure, ledger and
progress; refusals carry `r02-g23.*` codes (`level`, `action`, `budget`, `stage`, `stale`, `newer-schema`,
`malformed`, `generation`, `witness`). R02-G23-02 adds the 100-level catalog (bands of side 6 … 10, floor 0, ceiling 40,
one outlet on the bottom edge, one fixed rain cell, every level with rain sites) with witnesses
(`docs/games/erosion-painter/levels/NNN.witness.json`, level 1 `skipped` 133) and the pinned digest
4237a40d4bf37d5afd9d7508ffc636bd6cc40b8bf237fa70fee0a4cb5b0aae83. Deposits are not capped by the ceiling (it bounds
raises only). No `ErosionPainterExperience` exists yet; `ErosionPainterCore` depends only on VisualCoreSimulation and
VisualCoreMath. Feature 521's invariant scan lists `Core/` without recursion and feature 522's generator scan lists
`Core/Content/`, so `Core/Presentation/` is outside both. `ExperienceRegistry.candidates` is empty (Mycelium Architect
moved to `all` at X-R02-G22); `AppModelTests` uses `r02-g23.erosion-painter` as its synthetic unregistered candidate;
the next round-two game is `r02-g24.crystal-quarry`; the archived matrix has 80 acceptance rows R2-G23-QA-001 … 080
(rows 1 … 10 name levels 077, 084, … 040, i.e. (7 · (r − 1) + 76) mod 100 + 1); the catalog's design gives the palette
"sunset vermilion, turquoise rain and violet shadow", the geometry "adaptive tessellated heightfield and flowing shader
streaks" and the signature shader "procedural heightfields channel glowing water and sediment; deterministic
heightfields, erosion approximation, instanced scenery and raster-free sky".

- Q: What exactly does the scene show, and how does it map the grid to space? → A: the grid lies over the plane z = 0
  (x right, y up the grid, z up). One fit rule per level, as feature 513: with s = 1.9 / max(W, H), cell (c, r) has its
  centre at ((c + 0.5 − W/2)·s, 0.05 + (H/2 − r − 0.5)·s); a cell of height h has its top at z(h) = 0.02 + 0.02 ·
  min(h − floor, 64) (one unit of height is 0.02 at every level; a catalog level spans about 0.24 … 0.82; a deposit
  pile above floor + 64, which no catalog level reaches, draws at the cap while its words give the exact height), so
  nothing a player does changes the scale. Drawn in painter's order with depth testing off and no face culling: the
  sky (a backdrop quad perpendicular to the view axis, as feature 513's, computed per fragment with no texture: a still
  vertical gradient from sky low #1C1030 at the bottom to sky high #070A1C at the top with a soft sunset band, sunset
  #FF5A36 at most 35 %, centred at 0.62 of its height, the same at every tier); the bedrock plate x −0.98 … 0.98,
  y −0.93 … 1.03 at z = 0 (bedrock #1A1424); then the terrain cell by cell, back to front (rows from 0, the far edge,
  to H − 1; within a row from the outer columns toward the column under the eye), each cell with what lies on it: its
  top (flat at z(h) over its inner part at every tier) and its walls or rims, the board's outer skirt down to z = 0,
  the sediment stipple and the basin hatching (in the shader), the canyon outline and chevron, the ridge crest and
  guard line, its half of every water streak, its pool and the rain streaks falling onto it; then the outlet notches;
  then the clouds and the weather particles; then the gauges and the actions bars; the glow is additive and drawn last.
  The heights drawn are the shown epoch's (Q3). Water streaks: for every cell whose shown drain is `toward(d)` or
  `outlet(i)` with flow F > 0, a ribbon draped 0.006 above the surface from the cell's top centre to the neighbour's
  (or to the outlet notch), split at the shared edge so each half is drawn with its own cell (at `level-2` a fall strip
  down the wall goes with the lower cell), width (0.06 + 0.18 · F / F_max)·s with F_max the shown epoch's largest flow
  (at least 1), brightness 0.45 + 0.55 · F / F_max, dashes running along it (count by tier, Q3); a pit with F > 0
  holds a pool disc of radius 0.3·s (pool #1A9FB0). Sediment: a cell whose deposited ground summed over epochs 1 …
  shown is d > 0 is tinted toward sediment #D9A066 by min(d / 4, 1) with a stipple of dots. Ridges: a crest (a
  triangular prism 0.7·s long, 0.1·s high, ridge #F2C9A0) on the cell top and a guard line (a thin flat frame of half
  0.46·s at z(guard)). Basin: diagonal hatching at 45° every 0.12·s cut into the cell top (basin #5B3A8C), a hollow.
  Canyon: a dashed outline inset 0.08·s on the cell top (canyon #F5E6D3), filled solid when the cell is on target at the
  shown epoch (Q3) and hollow otherwise, a chevron of 0.18·s toward its target drain, and the ghost profile: the same
  dashed frame at z(target) at half opacity. Outlets: a V notch 0.6·s wide on the board edge the outlet cell touches
  (south first, then east, west, north), outlet #FFC857. Clouds: over every fixed and placed rain cell a puffed volume
  of three overlapping flattened domes (radii 0.3·s, 0.24·s, 0.24·s) at the fixed altitude z = 1.42, cloud #E8E4F0
  shaded toward cloud shade #9A93B8 underneath, at 60 % opacity; a fixed cloud carries an anchor bar beneath it, a
  placed one does not; falling rain streaks (rain #7FE9F0) from the cloud base to the cell top, drawn with that cell.
  The gauges below the grid: the ledger bar plate x −0.95 … 0.95 at y = −1.12 (gauge plate #1E1A33) with three
  segments of length proportional to the shown ground, reserve and exported over the ledger total (ground #E2532D,
  reserve #D9A066, exported #2EE6D6) and ticks (tick #E0E6EE) at the segment boundaries; a row of pips at y = −1.24,
  one per canyon cell (filled when on target), a gap, one per ridge (filled when held), a gap and a drop (filled when
  the basin is dry); the actions bars at y = −1.34 (each 1.9 / budget wide with a gap of a fifth, 0.035 tall), lit for
  the actions left (actions lit #F2A23A, actions unlit #2A2440). The camera is a fixed authored perspective (eye
  (0, −2.3, 3.0) looking at (0, −0.2, 0.35)) fitted to the box x −1.05 … 1.05, y −1.45 … 1.05, z 0 … 1.6 (the
  highest drawable top 1.3, the clouds and the weather layer up to 1.6) with a 5 % margin for aspect 0.4 … 2.5; at
  that eye no terrain top can hide a cloud. Nothing drawn is consulted by the rules. Impact: FR-R02G2303-001, 002,
  003, 006; SC-R02G2303-003.
- Q: Which materials and palette are used, how are the non-colour twins drawn, and how close must colours be? → A:
  Materials are computed in the fragment shaders, never sampled: strata — a top's colour mixes violet shadow #3A2350
  into vermilion #E2532D by t = (h − floor) / (ceiling − floor) clamped to 0 … 1; walls, rims and the skirt carry
  horizontal bands every 2 height units alternating vermilion and vermilion deep #B8402A, mixed toward violet shadow
  by 1 − t and by the facing (a low sunset light from the west, direction (−0.6, 0.3, 0.75), lights the west faces;
  faces turned away fall into violet shadow); wet gloss — a highlight on a cell top whose shown flow is above 0,
  scaled by F / F_max; water — turquoise #2EE6D6 brightened by F / F_max, the dashes moving along the ribbon with
  presentation time; sediment, basin, canyon and ridge as Q1; outlet notches glow #FFC857; clouds soft (a radial
  falloff in alpha); the sky as Q1 with weather wisps from a fixed hash (Q3). The twins: ridges a crest (filled when
  held, a broken crest when worn); basin a hatched hollow (its drop pip filled when dry); outlets a notch in the edge;
  clouds a puffed volume (a fixed one with its anchor bar); canyon a dashed outline (filled on target, hollow when
  missed) with a chevron to its target drain; flow by ribbon width and dash count as well as brightness; deposits by
  stipple; heights by strata band count and the kernel's words; ledger by segment length with ticks; actions by a row
  of bars; failures by the broken shape of Q3, so no information is carried by hue only. Palette: sky low #1C1030,
  sky high #070A1C, sunset #FF5A36, bedrock #1A1424, vermilion #E2532D, vermilion deep #B8402A, violet shadow
  #3A2350, sediment #D9A066, water #2EE6D6, pool #1A9FB0, rain #7FE9F0, cloud #E8E4F0, cloud shade #9A93B8, ridge
  #F2C9A0, basin #5B3A8C, canyon #F5E6D3, outlet #FFC857, gauge plate #1E1A33, ground #E2532D, reserve #D9A066,
  exported #2EE6D6, tick #E0E6EE, actions lit #F2A23A, actions unlit #2A2440, broken #FF4FD8 (a magenta, not feature
  513's #FF6B5E, which lies too close to vermilion), glow #FFF4E8. The CPU palette (`ErosionPainterPalette`) and the
  shader constants are the same values (a source test compares them). Colour bounds for the frame checks are in
  luminance and channel differences on 0 … 1 values, as feature 513: at least 0.15 … 0.3 brighter, at least 0.05
  different, at least 0.08 of one channel above another, and a backdrop patch within 0.06 of its gradient colour (Q5).
  Impact: FR-R02G2303-002, 006, 010; SC-R02G2303-001.
- Q: What do the three quality tiers change, what limits hold, what happens on a shader failure, and which epoch is
  drawn? → A: `level-0` (richest): each cell top a 4 × 4 grid of sub-quads whose outer ring forms a bevelled rim of
  0.15·s meeting each neighbour at the mean of the two heights (a softened mesa edge), dashes per streak 1 + ⌊3 · F /
  F_max⌋, rain streaks 6 per cloud, 64 weather particles (hashed drifting wisps and drops in the layer z 1.45 … 1.6
  over the grid square, never in the outer tenth of the frame), 2 glow shells around the outlet notches, the pools and,
  on a won level, the canyon outlines; `level-1`: 2 × 2 sub-quads with the same rim, dashes 1 + ⌊F / F_max⌋, 4 rain
  streaks, 32 particles, 1 shell; `level-2` (the design's "Tier 0, D3-safe"): one flat quad per cell top with
  vertical walls, 1 dash, 2 rain streaks, no particles, no glow. The sky, the bedrock, the inner part of every top at
  its exact z(h), the element centres, the streak paths and widths, the markers, pips, gauges, actions bars and
  colours are the same at every tier. Levels are ordered richest first; the Core's `qualityTiers` equals the
  presenter's levels; `qualityProfile` gives element share = particles over the best tier's (1, 0.5, 0), iteration
  share = sub-quads per side over the best tier's (1, 0.5, 0.25) and effect passes = glow shells (2, 1, 0); the
  presenter logs each tier change with its reason. Limits, checked on the 16 × 16 extreme level with every cell
  streaming, 14 clouds and 32 canyon cells: board-mesh vertices at most 48 000 (`level-0`), 24 000 (`level-1`) and
  12 000 (`level-2`), glow-mesh vertices at most 2 000, draw calls 2, 2 and 1 (board, glow); every vertex, normal and
  uniform finite and inside the fitted box (bounds of this feature; feature 513 stated none). The presenter draws from
  an immutable `ErosionPainterSceneSnapshot` (the level's grid, start heights, floor, ceiling, outlets, ridges with
  guards, basin, canyon cells with target drains and heights, tolerances, editable cells, rain sites and fixed rain;
  the arrangement; from the kernel's report the start heights, every epoch's heights, drains, flow, eroded, deposited
  and exported, the final heights and drains, the ledger, basin water and the first failure; the shown epoch, the fit
  scale s, stage, failure, actions left, budget, level number and presentation time) made by the adapter; it never
  holds the kernel. Shown epoch e runs 0 … n with n = the report's epochs (at least 1); e = 0 draws the start heights
  (the arrangement applied) with no water; e ≥ 1 draws the heights after epoch e (epoch e + 1's start heights, the
  final heights for e = n) with the drains and flow of epoch e, the deposits summed over epochs 1 … e, the ledger
  ground Σ shown heights, the report's reserve and the exported ground summed over epochs 1 … e; a ridge is held when
  its shown height is at least its guard, a canyon cell is on target when its drain on the shown heights (the epoch's
  drains, the final drains for e = n, epoch 1's for e = 0) is its target and its height is within the depth tolerance,
  the basin is dry when no basin cell is a pit with flow above 0 in epoch e (always at e = 0). All are the report's
  integers; nothing is re-simulated. The shown epoch is presentation state of the adapter (`erosion.show [epoch]`,
  never in the digest), equal to n — which is the failing epoch for a flood or ridge run — at opening and after every
  action, undo, redo, `level.next`, reset and restore, and never advanced by time. If a program fails to compile or
  link, the scene draws the `level-2` geometry unlit with the shared unlit mesh renderer, keeps `fallbackReason` and
  keeps running; tier changes go to its `tierLog`; a zero-size view draws nothing; a memory warning releases the
  meshes, rebuilt on the next frame. Reduce Motion stops the dashes, the falling rain, the weather and the sky drift
  (`u_motion` 0); Reduce Flashing caps the glow gain (`u_glowLimit`); no lightning or flash is drawn at any tier. A
  failure (only on a failed play, never for the predicted failure while playing, as feature 513) marks the failing
  element in the broken colour: flood — a broken ring around the flooded basin pit and its pool; ridge — the worn
  ridge's crest and guard line; drainage — the first mismatching canyon cell's outline and chevron; depth — the
  canyon cell's ghost frame at its target; the failure text names it, as the kernel's `failureDescription` does.
  Impact: FR-R02G2303-003, 004, 007, 010; SC-R02G2303-001, 002, 003.
- Q: What does the adapter accept, how does it open levels and what does it store? → A: the adapter
  (`ErosionPainterExperienceCore`, experience id `r02-g23.erosion-painter`) prepares certified level (seed mod 100) +
  1 from its table of certified candidate indices (each R02-G23-02 witness's `skipped`; the whole catalog only if that
  candidate no longer certifies), begun with its tutorial dismissed so the play is `playing`; seed 0 opens level 1, as
  for the other round-two games. Controls: `cell.raise [column, row]`, `cell.lower [column, row]`, `cell.spillway
  [column, row]`, `cell.rain [column, row]` (place a cloud), `cell.clear [column, row]` (clear a placed cloud; the only
  thing a cell can have cleared, as Mycelium Architect's `cell.clear`; lower-case ids only, as every manifest),
  `erosion.run`, `play.undo`, `play.redo`, `level.next` (the next certified level with a fresh play, 100 wraps to 1
  until progression at R02-G23-05) and `erosion.show [epoch]`, whole numbers only (`r02-g23.not-whole` otherwise). The
  declared ranges are column and row 0 … 15 (`ErosionPainterLevel.sides` upper bound − 1) and epoch 0 … 32
  (`epochRange` upper bound), so the engine refuses only values outside them (`action.out-of-range`); the kernel
  refuses a cell off the board or not editable, a raise above the ceiling or without reserve, a lower or spillway
  below the floor, rain on an outlet, a rained cell or off the rain sites, the cloud limit, a clear without a placed
  cloud and nothing to undo or redo with `r02-g23.action`, no action left with `r02-g23.budget` and anything outside
  `playing` with `r02-g23.stage`; `erosion.show` refuses an epoch above the epochs run with `r02-g23.epoch` without
  touching the kernel and is accepted in every stage; every action is applied with the play's fingerprint, so
  `r02-g23.stale` cannot arise; a refused action changes nothing, the shown epoch included. Digest (domain
  `r02-g23.erosion-painter.v1`): the level number and the play's fingerprint (never the record history, the shown
  epoch, the tier or a time). Snapshot schema 1: `{level, records}` with sorted keys; restore replays the records on a
  fresh play of that level (`ErosionPainterPlay.replay`), shows the epochs run and throws
  `ErosionPainterRestoreRefusal` for a damaged payload, a level outside 1 … 100 or a trace the kernel refuses.
  Outcome `won` or `failed` while the play is in that stage, else nil. The scenario manifest
  `Packages/ExperiencesRound02/ErosionPainter/scenario-manifest.json` (kind `game`, round 2, schema 1, the ten
  controls) has the nine standard scenarios, `full-playthrough` (levels 1, 2 and 3 won with `level.next` between),
  `hero` (the certified plan of level 1 without the run, then `erosion.show` of the last epoch, every canyon cell on
  target), `acceptance-001` … `acceptance-080` (row r opens level (7 · (r − 1) + 76) mod 100 + 1 with seed level − 1,
  so the 80 rows visit 80 distinct levels; eight families of ten after the matrix's areas; the command cycles through
  simulate erosion, raise terrain, lower terrain, place rain and dig spillway, the illegal condition through
  CPU-GPU visual discrepancy (an `erosion.show` one above the epochs run, `r02-g23.epoch`), terrain LOD alters scoring
  (column 16, `action.out-of-range`), material mass leaks (a raise on the first non-editable cell, `r02-g23.action`),
  unbounded erosion (rain on the fixed rain cell, `r02-g23.action`) and grid edge inflow bug (rain on the outlet,
  `r02-g23.action`)) and the fixtures `fixture-level-1-solved`, `fixture-run-fails` (the start arrangement's run: a
  certified start never wins) and `fixture-undo-redo`; every certified action comes from the generated level's
  minimal plan. The minimal control panel (labelled buttons, no segmented picker): a cell cursor with column −/+ and
  row −/+, Raise, Lower, Spillway, Rain, Clear rain, Epoch −/+, Run, Undo, Redo, Next level, and a text line with the
  kernel's cell, progress, ledger and failure words. Vertex streams as feature 513: `a_uv.x` = material code + 0.25 ·
  value (a fraction 0 … 1 for valued materials: a streak's F / F_max, a top's t, a sediment share, a ledger segment's
  fill) + 0.5 when broken; flats cut out by signed distance; a solid carries its unit normal. Programs are GLSL ES 3.00
  with at most 16 vec4 uniforms, no texture samplers and only bounded loops; particles, dashes and wisps come from a
  fixed hash, never a random source. Impact: FR-R02G2303-003, 005, 008, 010; SC-R02G2303-002, 004.
- Q: How are rendered frames checked, and how is the candidate registered and packaged? → A: the Core's CPU reference
  projects through the same camera the grid centre, the top centre of the highest shown cell, every outlet notch,
  every ridge crest, every basin cell centre, every cloud centre, the midpoint of the streak of largest flow, the
  ledger plate's left margin (x = −0.925) and the first actions bar, and gives the palette. Simulator tests render
  offscreen at 1,152 × 768 at levels 1, 21, 41, 61 and 81 at each tier, with the shown epoch at the epochs run, and
  check, at points at least 6 pixels from every element drawn after them (the position tolerance): that the highest
  cell's top has red above blue by at least 0.08 (vermilion strata); that every outlet notch is brighter than the
  backdrop at that point by at least 0.3; that every cloud centre has luminance at least 0.45; that the largest
  streak's midpoint has green and blue each above red by at least 0.08 (turquoise); that every ridge crest differs from
  the terrain beside it by at least 0.1 in luminance and every basin centre by at least 0.05; that the first actions bar
  (lit) has red above blue by at least 0.08; that the ledger plate's left margin differs from the backdrop by at least
  0.03 (the plate #1E1A33 sits only about 0.048 above the sky there); that a failed run's broken mark reads magenta
  (red and blue each above green by 0.2) on at least half its points; and that the median of a 9 × 9 pixel backdrop patch in a lower corner matches the gradient colour at its height
  within 0.06; in the unlit fallback each sampled element matches its flat palette colour within 0.1. The presenter's
  `probes(_:)` are the two lower backdrop corners (0.02, 0.98) and (0.98, 0.98), class `dark` (sky heights 0.21 …
  0.40, luma about 17 … 19 of 255 at every aspect 0.4 … 2.5; an upper corner lies in the sunset band at luma about 50).
  `Catalog/registrations.json` gains `r02-g23.erosion-painter` (tier free; capabilities of at most
  40 characters: "Carve a target canyon with rain", "Erosion in exact whole units", "100 solver-certified levels",
  "Every action can be undone", "Three quality levels, same rules"; quality tiers `level-0` … `level-2`; the palette
  #070A1C, #E2532D, #2EE6D6, #3A2350, #1C1030; the scenario manifest above; no permissions; a summary of at most 300
  characters; content facts: 100 levels and the pinned catalog digest
  4237a40d4bf37d5afd9d7508ffc636bd6cc40b8bf237fa70fee0a4cb5b0aae83), and the bundled catalog is rebuilt from it with
  `available: false`. The package gains `ErosionPainterExperience` (iOS only, `Packages/ExperiencesRound02/
  ErosionPainter/Experience`: experience, presenter, terrain scene, controls) and `ErosionPainterExperienceTests`
  (`…/ErosionPainter/ExperienceTests`) with the dependencies of Mycelium Architect's; the adapter, snapshot, tier,
  palette, geometry, shaders and scenarios live in `ErosionPainter/Core/Presentation/` inside `ErosionPainterCore`,
  which gains VisualCoreScenes, VisualCoreExperience, VisualCoreDiagnostics and VisualCorePersistence (and its tests
  the first three), so the kernel's source scans and files stay unchanged and the Core still runs with `swift test` on
  the host. `project.yml` links `ErosionPainterCore` and `ErosionPainterExperience`; `ExperienceRegistry.candidates`
  gains `erosionPainter` (examples none at schema 1, `openingSeed` 0, the scenario manifest in debug and automation
  builds), outside `all` until X-R02-G23; `AppModelTests` switches its synthetic unregistered candidate to
  `r02-g24.crystal-quarry`. New names avoid the dependency audit's denylist. Impact: FR-R02G2303-006, 008, 009;
  SC-R02G2303-001, 004, 005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Watch rain carve shining rivulets through sunset mesas (Priority: P1) 🎯

A player opens Erosion Painter and sees a small table-land from above at a slight angle: a terrain heightfield in mesa
strata, banded in sunset vermilion and darkening into violet shadow on its lower slopes, under a dusk sky of drifting
algorithmic weather. Protected ridges stand as crested markers, the flood basin lies as a hatched hollow, the outlets
glow as notches in the grid's edge, and a faint outline traces the ghost profile of the canyon the rain should carve.
Rain clouds hang as soft volumes above their cells with falling streaks. When the erosion runs, turquoise water
streaks flow along each cell's drain, brighter where more water flows; the ground sinks where it was cut and takes a
sediment tint where ground was deposited, epoch by epoch, as the mesas dissolve into rivulets. Beside the terrain,
gauges show the material ledger (ground, reserve, exported), the canyon cells on target, the ridges held, the basin's
dryness and the actions left.

**Why this priority**: the hero scene is the game's identity and the first thing a player sees.

**Independent Test**: on the simulator the experience opens a certified level and renders a frame whose terrain,
water streaks, ridges, basin, canyon outline, outlets, clouds, gauges and actions bars are where a CPU reference of
the same snapshot says they are, in the stated colours.

**Acceptance Scenarios**:

1. **Given** a certified level, **When** the experience opens it, **Then** a frame is rendered whose terrain, ridge,
   basin, outlet, cloud, water-streak, gauge and actions-bar pixels match the CPU reference within stated bounds.
2. **Given** an action from the rule kernel, **When** the next frame is drawn, **Then** the edited heights, clouds,
   the predicted run's terrain, drains and flow and the gauges show the new report, and the win or failure shown
   matches the kernel exactly.
3. **Given** a shown epoch, **When** it changes, **Then** exactly the heights, drains, flow and deposits of that epoch
   of the kernel's report are drawn, while the digest is unchanged.

### User Story 2 - The picture never decides the game (Priority: P1)

Whatever the quality tier, frame rate, presentation time, shown epoch, weather or rendering failure, the drawn image
never changes the kernel's state or verdict; the renderer reads only the kernel's immutable snapshot, and the drawn
heights, drains, flows, deposits, ledger and canyon states are the kernel's exact integers.

**Why this priority**: the rules are exact integers; a picture that decided anything would break them.

**Independent Test**: changing tier, presentation time, shown epoch and frame count never changes the kernel's
digest; a failed shader leaves the logical state intact and shows a fallback.

### User Story 3 - Three quality tiers (Priority: P2)

On older hardware the scene uses a coarser terrain tessellation, fewer water streaks, no weather particles and no glow
but keeps the same objective, heights, drains, colours and indicators; the selected tier and its reason are logged.

**Why this priority**: the app runs on three device classes.

**Independent Test**: tiers 0, 1 and 2 draw the cells, ridges, basin, outlets, canyon outline, clouds, gauges and
actions bars at the same places; only the tessellation, streak density, weather particles and glow change.

### User Story 4 - A registered candidate (Priority: P2)

The experience is part of the one app's catalog as a candidate: tests and debug builds can open it, players do not see
it as available, and the experience package, registry, catalog and content checks pass.

**Why this priority**: later features build on the candidate; players must not see it before X-R02-G23.

**Independent Test**: the package, registry and catalog checks pass; the app's unit tests open the candidate.

### Edge Cases

- **A shader that fails to compile or link:** the scene shows the documented fallback (the minimal tier, unlit), keeps
  the program name and reason, and the logical state is unchanged.
- **Zero-size or very small views, rotation and resize:** a zero-size view draws nothing and reports no error; for every
  aspect ratio from 0.4 to 2.5 the camera fits the terrain at its highest possible height, the clouds above it, the
  gauges and the actions bars with a margin of at least 5 % on each side.
- **Extreme levels:** grids of 4 × 4 and 16 × 16, heights 0 and 60 (deposits above the ceiling included), epochs 1 and
  32, 1 and 32 canyon cells, flows 0 and up to 112, 1 and 3 outlets, 0 and 14 clouds, reserves 0 and 64, budgets 1 and
  24: every vertex and uniform stays finite and inside the fitted box.
- **Colour-blind players:** ridges, basin, outlets, clouds and canyon differ by shape (a crested ridge marker, a
  hatched hollow, a notch in the edge, a puffed cloud volume, a dashed canyon outline) as well as colour; a canyon cell
  on target is filled and a missed one hollow; water streaks carry flow by width and streak count as well as
  brightness; gauges carry the ledger by segment length with labelled ticks, ridges held and canyon cells on target by
  filled or hollow pips, basin dryness by a filled or hollow drop, actions by a row of bars; every cell, drain, epoch,
  measure and failure can be named in words by the kernel, so no information is carried by hue only.
- **A failure (flood, ridge, drainage, depth):** the failing element is marked in the broken colour (the flooded basin
  pit, the worn ridge cell below its guard, the canyon cell whose drain mismatches its target, the canyon cell whose
  depth misses its target beyond the tolerance); the shown epoch is the failing epoch for flood and ridge; the failure
  shown names it, as the kernel's reason does.
- **A won level:** every canyon cell shows filled, the streaks run to the outlet and, at the richer tiers, the outlet
  and canyon glow; the frame checks use the same positions.
- **Memory warning:** caches are released and rebuilt on the next frame.
- **Reduce Motion:** nothing moves by itself (the shown epoch never advances by time; water streaks, falling rain and
  weather are still); Reduce Flashing caps the glow and any lightning-like weather brightening to the shared limit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2303-001**: The experience MUST render the terrain heightfield (an adaptive tessellated mesh in mesa strata
  colours), the water streaks along each cell's drain, the sediment tint, the protected ridges, the flood basin, the
  target canyon's outline and ghost profile, the outlets, the rain clouds with falling streaks, the raster-free
  procedural sky, the gauges and the actions bars entirely from generated geometry and shader code, with no image
  assets.
- **FR-R02G2303-002**: Materials MUST show vermilion strata bands with violet shadow, turquoise water streaks whose
  brightness follows the flow, a sediment tint where ground was deposited, glowing outlet notches, soft cloud volumes
  and a dusk sky with algorithmic weather, computed in shaders; every element also has its shape or pattern.
- **FR-R02G2303-003**: The renderer MUST read only an immutable snapshot of the kernel state; no rendering result, tier,
  time, shown epoch, weather or failure may change the kernel's state, digest or verdict; drawn heights, drains, flows,
  deposits, ledger, ridge, basin and canyon states MUST be the kernel's values at the shown epoch.
- **FR-R02G2303-004**: The experience MUST offer three quality tiers that change only tessellation, streak density,
  weather particles and glow, never the heights, drains, colours, objective or indicators; the selected tier and the
  reason MUST be logged.
- **FR-R02G2303-005**: The experience MUST adapt the kernel to the shared experience contract (preparation from a seed,
  actions for raise, lower, spillway, rain and clear rain on a cell, running the epochs, undo, redo, next level and the
  shown epoch, digest, snapshot and restore), opening certified levels of R02-G23-02.
- **FR-R02G2303-006**: A CPU reference of the scene's projection and palette MUST exist so rendered frames can be
  checked on the simulator within stated bounds.
- **FR-R02G2303-007**: Shader failures, resizes, memory warnings, Reduce Motion and Reduce Flashing MUST be handled as
  the edge cases state.
- **FR-R02G2303-008**: The experience MUST be registered in the catalog as a candidate and linked into the one app; the
  experience package, registry, catalog, content and dependency checks MUST pass; it MUST NOT be shown as available.
- **FR-R02G2303-009**: Existing tests MUST pass unchanged except where a test names the next unregistered candidate or
  lists the registered entries, and the kernel's source scans (feature 521's invariant tests read the files directly in
  `Core/`, feature 522's generator test the files in `Core/Content/`) stay unchanged because the presentation sources
  live in a separate `Core/Presentation/` folder outside both; every new public name is documented; the reference
  regression passes; the Cores keep running on the host.
- **FR-R02G2303-010**: No information MUST be carried by hue alone (the non-colour twins of the edge cases), and the
  presenter MUST expose its tier log, fallback reason and frame probes for diagnostics, with no telemetry leaving the
  device.

### Key Entities

- **Scene snapshot**: the level's grid, start heights, floor and ceiling, outlets, ridges with guards, basin cells,
  canyon cells with target drains and heights, editable cells, rain sites and fixed rain; the arrangement (edits and
  placed clouds); from the kernel's report the per-epoch heights, drains, flow, eroded, deposited and exported
  material, the ledger, the canyon, ridge and basin states, the first failure and the outcome; the shown epoch, fit
  scale, stage, actions left, budget, level number and presentation time.
- **Terrain geometry**: the heightfield mesh and strata, the water streaks, sediment tint, ridge markers, basin
  hatching, canyon outline and ghost profile, outlet notches, cloud volumes and rain streaks, the sky, the gauges and
  the actions bars.
- **Quality tier**: 0, 1 or 2, with its tessellation, streak density, weather particles and glow.
- **Candidate registration**: catalog entry, quality tier names, palette, capabilities, content facts, scenario manifest
  and app link.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2303-001**: On the simulator, frames of 5 certified levels (1, 21, 41, 61, 81) at each tier match the CPU
  reference: terrain, ridge, basin, outlet, cloud, streak, gauge and actions-bar positions within the stated tolerance
  and palette colours within the stated distance.
- **SC-R02G2303-002**: Across 200 seeded snapshots, tier changes, time steps, shown-epoch changes and forced shader
  failures never change the kernel digest or verdict.
- **SC-R02G2303-003**: All generated vertex positions, normals and uniforms are finite and within stated bounds for
  every extreme setting.
- **SC-R02G2303-004**: The candidate passes the experience package, registry, catalog and content checks and opens in
  the app's unit tests; it is not listed as available.
- **SC-R02G2303-005**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds; the Cores still run with `swift test` on the host.
- **SC-R02G2303-006** {device}: after ImplementationLock-100, the frame time at each tier on D1/D2/D3 is measured and
  recorded (no device run before then).

## Assumptions

- Gestures (brush height with two-finger scale, tap cloud cells, run/pause epochs) are R02-G23-04; hints and
  progression R02-G23-05; accessibility and polish R02-G23-06; persistence R02-G23-07. This feature gives the
  experience a minimal control panel (a cell cursor with column and row −/+, raise, lower, spillway, rain, clear rain,
  epoch −/+, run, undo, redo, next level, each labelled) so it can be exercised on the simulator.
- The visual design is the project's own archived design; all geometry and shading are original code. "Mesas
  dissolving into shining rivulets under spectacular algorithmic weather" is read as a banded vermilion table-land whose
  heights fall epoch by epoch as turquoise streaks run along the kernel's drains, under a procedural dusk sky with
  drifting weather; "adaptive tessellated heightfield and flowing shader streaks" as the terrain mesh (subdivided more
  at the richer tiers, its heights always the kernel's per-cell integers) and the water streaks moving along each
  drain; "procedural heightfields channel glowing water and sediment; deterministic heightfields, erosion
  approximation, instanced scenery and raster-free sky" as the heights, streaks and sediment tint drawn from the
  kernel's report, instanced ridge markers, outlet notches and clouds, and a sky computed per fragment without any
  texture (the judged erosion stays the kernel's integer rules). No physical accuracy is claimed; the shading is a
  mobile approximation.
- The shown epoch is presentation state of the adapter (never in the digest), equal to the epochs run (or the failing
  epoch) at opening and after every action, undo, redo, next level, reset and restore, and never advanced by time; it
  replaces feature 513's shown pulse.
- Like Mycelium Architect, the candidate's scenario manifest has the standard scenarios, `full-playthrough`, `hero`,
  fixtures and the 80 acceptance scenarios of the archived matrix (R2-G23-QA-001 … 080), and its registration carries
  the content facts (100 levels and the pinned catalog digest of R02-G23-02).
- `AppModelTests`' synthetic unregistered candidate moves to the next round-two game, `r02-g24.crystal-quarry`.
- New type names avoid the dependency audit's denylist (no ProjectM, MilkDrop or preset-library names).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Required geometry (adaptive tessellated heightfield and flowing shader streaks) | FR-R02G2303-001, 002 |
| Signature shader (glowing water and sediment, instanced scenery, raster-free sky) and palette | FR-R02G2303-002 |
| Frame architecture (snapshot → adapter → scene → GL) | FR-R02G2303-003, 005 |
| Quality tiers 0/1/2, tier log | FR-R02G2303-004, 010 |
| Renderer purity, stability (INV-08, INV-10; CPU-GPU discrepancy) | FR-R02G2303-003; SC-R02G2303-002, 003 |
| Real render captures | FR-R02G2303-006 |
| Accessibility (non-colour clues, Reduce Motion, Reduce Flashing), observability | FR-R02G2303-007, 010 |
| "Register it in the catalog" (override) | FR-R02G2303-008 |
| No Stage One breakage | FR-R02G2303-009 |

## Negative Requirements / Excluded scope

- No second renderer, no image assets, no texture samplers, no network, no telemetry, no store listing, no
  advertising, no gestures beyond the minimal control panel, no physical erosion simulation in the renderer, no device
  run before ImplementationLock-100, no availability before X-R02-G23.
