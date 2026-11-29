# Data model: R02-G24-03

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarrySceneSnapshot` | level, play state, report, lift fraction f, view (1) | immutable |
| `CrystalQuarryTier` | name, index, bevel segments, sparkle, dust, glow (2) | richest first |
| `CrystalQuarryPalette` | the 27 colours of spec clarification Q2 (quarry low … glow) | equal in Swift and GLSL |
| `CrystalQuarryElement` | kind (3), index, cell, centre, lifted | painter's order of research R4 |
| `CrystalQuarryReferencePoint` | kind (4), index, centre | projected by the CPU reference (Q5) |
| `CrystalQuarryExperienceCore` | level number, play, lift state, opening number, quality tier | controls of Q4 (5) |

1. Snapshot: the level (lattice W × H, seeds, bedrock seeds, planes in ascending order, nodes with kinds, seams with
   critical flags, energy, budget); the play state (stage, plan with splits and lifts, selected plane, actions left);
   the report (chunks and pieces [row][column], piece names, steps with cost, energy before and crossed seams, energy
   spent and left, lifted and supported pieces, support graph, exposed nodes and seams, first failure); the view state:
   fit scale s, failure, budget, level number, lift fraction f, time. It never holds the kernel; f is 0 … 1.
2. Tiers `level-0`, `level-1`, `level-2`: bevelSegments 3, 1, 0; sparkle 48, 24, 0; dust 64, 32, 0; glowShells 2, 1, 0;
   bevel width 0.06·s at the two bevelled tiers.
3. Element kinds: backdrop, floor, front, top, side, bevel, chunkEdge, fracture, groove, seam, gem, plane, liftOutline,
   sparkle, dust, gauge, pip, actionsBar, glow.
4. Reference kinds: largestChunk, gem, criticalRing, selectedPlane, fracture, lifted, gaugeMargin, actionsBar.
5. Adapter: digest domain `r02-g24.crystal-quarry.v1` (level number + play fingerprint; never records, lift fraction,
   tier or time); snapshot schema 1 `{level, records}` with sorted keys; restore through `CrystalQuarryPlay.replay`.

Derived from the report (all integers, research R3): `pieceOf(cell)` (the piece name holding a cell), `isLifted(piece)`,
`isSupported(piece)`, `isExposed(node)` (in `exposedNodes`), `isExposed(seam:)` (in `exposedSeams`), the fracture
edges (unit edges between two pieces of one chunk), the chunk edges (unit edges between two chunks), the largest chunk
(most cells; ties lowest index), the drawn energy segments (spent, max(left, 0), over the level's energy), the pip
rows (one per target, filled when exposed; one per remaining non-bedrock piece, filled when supported), the failing
element of a failed play (energy: the step's fracture line and the split piece's outline; gem `cleaved`: the crossed
critical seam and the step's fracture line; gem `carried`: the lifted piece's outline and the critical gem's ring;
collapse: the unsupported piece's outline and a cross; buried: the target's star outline).

The material table (30 codes, backdrop 0, floor, floor edge, slate, bevel, bedrock, chunk edge, fracture, fracture
ghost, groove, seam, seam core, target, target facet, critical disc, critical ring, plain gem, plane line, selected
plane, lift outline, sparkle, dust, gauge plate, energy spent, energy left, tick, pip filled, pip hollow, actions lit,
actions unlit 29; the collapse cross is the lift-outline code broken; `a_uv.x` = code + 0.25 · value + 0.5 when broken)
exists twice, in the geometry (`CrystalQuarryMaterial`) and in the shaders (`CrystalQuarryShaderMaterial`), and a test
pins the two equal, as feature 523's `theShaderAndGeometryMaterialTablesAgree`.
