# Data model: R02-G23-03

| Entity | Fields | Rules |
|---|---|---|
| `ErosionPainterSceneSnapshot` | level, arrangement, report, epochs run n, shown epoch, view (1) | immutable |
| `ErosionPainterTier` | name, index, subdivisions, bevelled, dashes, rain, particles, glow (2) | richest first |
| `ErosionPainterPalette` | the 26 colours of spec clarification Q2 (sky low … glow) | equal in Swift and GLSL |
| `ErosionPainterElement` | kind (3), index, cell, centre | painter's order of research R4 |
| `ErosionPainterReferencePoint` | kind (4), index, centre | projected by the CPU reference (Q5) |
| `ErosionPainterExperienceCore` | level number, play, shown epoch, opening number, quality tier | controls of Q4 (5) |

1. Snapshot: the level (grid W × H, start heights, floor, ceiling, outlets, ridges with guards, basin, canyon cells
   with target drains and heights, drainage and depth tolerances, editable cells, rain sites, fixed rain); the
   arrangement (edits, placed clouds); the report (start heights; per epoch heights, drains, flow, eroded, deposited,
   exported; final heights and drains; ledger; basin water; failure); the view state: fit scale s, stage, failure,
   actions left, budget, level number, time. It never holds the kernel; the shown epoch is 0 … n.
2. Tiers `level-0`, `level-1`, `level-2`: subdivisions 4, 2, 1; bevelled true, true, false; dashFactor 3, 1, 0 (dashes
   1 + ⌊dashFactor · F / F_max⌋); rainStreaks 6, 4, 2; particles 64, 32, 0; glowShells 2, 1, 0.
3. Element kinds: backdrop, bedrock, top, wall, skirt, sediment, basin, canyon, ridge, streak, pool, rain, outlet,
   cloud, weather, gauge, pip, actionsBar, glow.
4. Reference kinds: gridCentre, highestTop, outlet, ridge, basin, cloud, streak, ledgerMargin, actionsBar.
5. Adapter: digest domain `r02-g23.erosion-painter.v1` (level number + play fingerprint; never records, shown epoch,
   tier or time); snapshot schema 1 `{level, records}` with sorted keys; restore through `ErosionPainterPlay.replay`.

Derived at the shown epoch e (all integers of the report, research R3): shown heights, shown drains, shown flow and
F_max = max(1, largest flow); sediment d per cell = Σ deposited over epochs 1 … e; shown ledger = (Σ shown heights,
report reserve, Σ exported over epochs 1 … e); ridge held ⇔ shown height ≥ guard; canyon cell on target ⇔ shown drain =
target drain and |shown height − target height| ≤ depth tolerance; basin dry ⇔ no basin cell is a pit with flow > 0 in
epoch e (always at e = 0).

The material table (29 codes, backdrop 0, bedrock, top, wall, skirt, sediment, basin, canyon outline, canyon ghost,
chevron, ridge crest, guard line, water, fall, pool, rain, outlet, cloud, anchor, weather, gauge plate, ground,
reserve, exported, tick, pip filled, pip hollow, actions lit, actions unlit 28; the flood ring is the pool code
broken; `a_uv.x` = code + 0.25 · value + 0.5 when broken) exists twice, in the geometry (`ErosionPainterMaterial`) and
in the shaders (`ErosionPainterShaderMaterial`), and a test pins the two equal, as feature 513's
`theShaderAndGeometryMaterialTablesAgree`.
