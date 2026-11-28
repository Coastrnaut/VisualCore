# Research: R02-G23-03

- **R1 One fit rule per level, one height rule for all.** Decision: s = 1.9 / max(W, H); cell (c, r) at
  ((c + 0.5 − W/2)·s, 0.05 + (H/2 − r − 0.5)·s); a height h at z(h) = 0.02 + 0.02 · min(h − floor, 64). Rationale:
  every grid fills the same square, one unit of height is 0.02 at every level, nothing a player does changes the
  scale, and the CPU reference uses the same functions. A deposit above floor + 64 (no catalog level reaches it) draws
  at the cap; its words give the exact height.
- **R2 Presentation sources outside the kernel scans.** Decision: the adapter, snapshot, geometry, shaders and scenarios
  live in `Core/Presentation/`; feature 521's invariant scans and feature 522's `Core/Content` scan keep their file
  lists: both list one directory without recursion (`contentsOfDirectory` of `Core/` and of `Core/Content/`,
  checked 2026-11-28), so a subfolder stays outside them. Rationale: shaders legitimately contain `sin(`/`cos(` and the
  snapshot uses Doubles; the kernel's no-clock, no-float rules must keep applying to the kernel only (features 503 and
  513's lesson).
- **R3 Drawn values are judged values.** Decision: at shown epoch e the heights drawn are the report's (e = 0 the start
  heights with the arrangement applied and no water; e ≥ 1 epoch e + 1's start heights, the final heights for e = n),
  the drains and flow are epoch e's, the sediment is the deposited ground summed over epochs 1 … e, the ledger is
  ground Σ shown heights, the report's reserve and the exported ground summed over epochs 1 … e; ridge held, canyon on
  target and basin dry follow spec clarification Q3 from those integers. Nothing is re-simulated. Rationale: renderer
  purity (INV-08, INV-10) and the archived "CPU-GPU visual discrepancy" row.
- **R4 Painter's order for everything.** Decision: sky backdrop, bedrock plate, then the terrain cell by cell back to
  front (rows 0 … H − 1; within a row from the outer columns toward the column under the eye), each cell with its top,
  rims or walls, skirt, sediment stipple, basin hatching, canyon outline, chevron and ghost frame, ridge crest and guard
  line, its half of every water streak (and at `level-2` the fall strip of a streak arriving from a higher neighbour),
  its pool and the rain streaks falling onto it; then the outlet notches, the clouds and weather particles, the gauges
  and actions bars, then the additive glow; depth testing off and no culling (the window surface has no depth buffer).
  Rationale: features 493, 503 and 513; with the eye at (0, −2.3, 3.0) a nearer cell always lies over a farther one,
  and a cloud at z = 1.42 lies above every top (highest 1.3).
- **R5 Tessellated mesa tops.** Decision: each top is an n × n grid of sub-quads (4, 2, 1 by tier); at `level-0` and
  `level-1` its outer ring of width 0.15·s bends to meet each neighbour at the mean of the two heights (and the board
  edge at its own height, then the skirt to z = 0); the inner part is flat at z(h) at every tier; at `level-2` a flat
  quad with vertical walls down to each lower neighbour. Normals come from the bent quads; walls face outward.
  Rationale: "adaptive tessellated heightfield" with the judged heights kept exact at every element centre.
- **R6 Streaks and pools.** Decision: a ribbon 0.006 above the surface from the cell's top centre to the neighbour's or
  to the outlet notch, split at the shared edge, width (0.06 + 0.18 · F / F_max)·s, brightness 0.45 + 0.55 · F / F_max,
  dashes 1 + ⌊3 · F / F_max⌋, 1 + ⌊F / F_max⌋ and 1 by tier cut in the shader from the ribbon's length coordinate in
  `a_uv.y`; F_max is the shown epoch's largest flow, at least 1; a pit with F > 0 holds a pool disc of radius 0.3·s.
  Rationale: flow carried by width and dash count as well as brightness (FR-R02G2303-010).
- **R7 Materials in uv, flats by signed distance.** Decision: as feature 513: `a_uv.x` = material code + 0.25 · value +
  0.5 when broken; `a_uv.y` carries a local coordinate (backdrop height, streak length, hatching and stipple plane
  coordinate); flats (outlines, frames, pips, bars, notches, rings) cut out by signed distance. Sediment stipple and
  basin hatching are overlay quads 0.002 above the inner top with their own material codes, the stipple valued by
  min(d / 4, 1); the top's value is t = (h − floor) / (ceiling − floor). Rationale: the shared renderer binds only
  position, normal and uv; a top cannot carry three values in one float.
- **R8 Decoration only.** Decision: moving dashes, falling rain, weather wisps and particles, sky drift, wet gloss and
  glow are decoration; Reduce Motion stops the moving ones (`u_motion` 0); Reduce Flashing caps the glow
  (`u_glowLimit`); no lightning or flash at any tier. Rationale: renderer purity and accessibility.
- **R9 Shape is the non-colour twin.** Decision: every element kind has its own shape (spec edge cases); on-target and
  missed canyon cells differ by filled and hollow outlines and pips; held ridges and worn ones by a whole or broken
  crest; the dry basin by a filled drop. Rationale: FR-R02G2303-010.
- **R10 Camera.** Decision: eye (0, −2.3, 3.0) looking at (0, −0.2, 0.35), fitted to x −1.05 … 1.05, y −1.45 … 1.05,
  z 0 … 1.6 with a 5 % margin for aspect 0.4 … 2.5. Rationale: the terrain at its highest, the clouds and weather
  layer, the gauges and the actions bars fit every phone and tablet aspect.
- **R11 The shown epoch.** Decision: `erosion.show [epoch]` declares 0 … 32 so the engine refuses only values outside;
  the adapter refuses an epoch above the epochs run with `r02-g23.epoch` without touching the kernel, accepts it in
  every stage, keeps it out of the digest and resets it to the epochs run (the failing epoch for flood or ridge) after
  every action, undo, redo, `level.next`, reset and restore; time never advances it. Rationale: presentation state, as
  feature 513's shown pulse.
- **R12 Reuse of R02-G22-03 patterns.** Decision: adapter structure, certified-candidate table (each witness's
  `skipped`; level 1's is 133), snapshot, presenter, fallback, tier log, frame probes, scenario manifest and
  registration follow `MyceliumArchitect…` as recorded at R02-G22-03 one for one, without the later gates' additions
  (picker, gestures, hints, progress, sound, golden frames). Rationale: proven at X-R02-G22.
- **R13 Quality profile.** Decision: one `QualityLevel` per tier, best first; element share = particles / 64 (1, 0.5,
  0), iteration share = sub-quads per side / 4 (1, 0.5, 0.25), effect passes = glow shells (2, 1, 0); the Core's tier
  names equal the presenter's levels (X gate rule, declared now).
- **R14 Bounds of this feature.** Decision: on the 16 × 16 extreme (every cell streaming, 14 clouds, 32 canyon cells,
  heights 0 and 60 with deposits above the ceiling) the board mesh has at most 48,000, 24,000 and 12,000 vertices by
  tier, the glow at most 2,000, draw calls 2, 2 and 1, and every vertex, normal and uniform is finite and inside the
  fitted box. Rationale: feature 513 stated none; these limits make SC-R02G2303-003 checkable on the host.
- **R15 Broken colour.** Decision: #FF4FD8 (magenta), not feature 513's #FF6B5E, which lies too close to vermilion
  #E2532D; the failing element is drawn with the broken offset only for a failed play. Rationale: the failure must
  stand out from the strata in luminance and hue, and its shape (broken ring, broken crest, broken outline, ghost
  frame) carries it as well.
- **R16 Acceptance scenarios.** Decision: row r opens level (7 · (r − 1) + 76) mod 100 + 1 with seed level − 1, so the
  80 rows visit 80 distinct levels; the command cycles simulate erosion, raise, lower, place rain, dig spillway; the
  illegal condition cycles the five matrix conditions mapped to `r02-g23.epoch`, `action.out-of-range` (column 16),
  and three `r02-g23.action` refusals (raise on the first non-editable cell, rain on the fixed rain cell, rain on the
  outlet). Rationale: spec clarification Q4; every refusal is reachable on every catalog level (one outlet and one
  fixed rain cell each, and a non-editable cell always exists: the bands have 3 … 6 editable cells of 36 … 100).
