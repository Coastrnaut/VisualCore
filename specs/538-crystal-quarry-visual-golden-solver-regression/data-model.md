# Data model: R02-G24-08

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryGolden.Frame` | name, level, tier, time, actions, commits, lift fraction | 17 frames in fixed order |
| Golden description | identity, positions, counts, values, palette, materials | JSON, sorted keys; SHA-256 digest |
| Golden manifest | schema 1, frames {name: {description, digest}} | rewritten only with `CRYSTAL_QUARRY_WRITE_GOLDEN=1` |
| Solver fixture | level number, generated level, witness | the 100 certified levels |
| Alteration | kind (16), level (1, 41, 81), chosen cell, plane or value | fails naming level and part |
| Memory cycle | index 1 … 12, footprint after the cycle | bound applied when the class runs alone |

**Frames.** For each of levels 1, 21, 41, 61, 81 and each tier 0, 1, 2: the fresh play with all of the witness's
planning actions made (no `commit`; stage `playing`, the predicted report drawn as ghosts), lift fraction 0; then
`hero` at tier 0 (the level the scenario manifest's hero scenario opens, `levelNumber(forSeed: manifestSeed)` = 1,
after its entries: the certified plan and the commit, won), lift fraction 1; then `failed` at tier 0 (level 1 after an
immediate `commit` of the start plan, failing `buried`), lift fraction 1. Names `level-NN-tier-T`, `hero`, `failed`.
Time 0, the authored orbit, no preview, no inspected cell.

**Description.** Identity: name, level, tier, width 1,152, height 768, quantum 8. Positions (pixel coordinates rounded
to 1/8 pixel, null for a point behind the eye or a missing element), from `referencePoints(_:)`: largestChunk, gems
(node order), criticalRings (critical node order), selectedPlane, firstFracture (null without a fracture), lifted
(lift order), gaugeMargin, firstActionsBar (null without a budget). Counts: pieces, lifted, supported, chunkEdges,
fractureEdges, grooves (after a commit only), targetGems, criticalGems, plainGems, targetsExposed, targets,
seamsExposed, seams, planes, gaugeTicks (`gaugeTicks(_:)`), pipsFilled, pips, actionsBarsLit, actionsBars, broken
(the layout's broken fracture edges, plus one each for a broken seam, a broken node, a broken lifted outline, a broken
remaining outline and a collapse cross; 0 on an open or won level). Values: stage, liftFraction, selectedPlane
({direction, offset, index}), fitScale (an integer in millionths, rounded), energySpent, energyLeft, energy,
actionsLeft, budget. Palette: every colour of `CrystalQuarryPalette.all` (internal, 27 today) as {name: [r, g, b]} in
8-bit sRGB. Materials: every case of `CrystalQuarryMaterial` (internal, 30 today, codes 0 … 29) as [{code, name}].
The tier-only parts (bevel segments, sparkle points, dust motes, glow shells) are not described.

**Alteration kinds.** The lattice size; a chunk seed's cell; the bedrock set; a cleavage plane; a node's cell; a node's
kind; a seam's endpoint; a seam's critical flag; the energy; the action budget; the tutorial flag (each rebuilt
through the public level initialiser, the first accepted copy of a fixed candidate list whose fingerprint changes; a
refused construction is itself a named failure); a plan action; a witness action (one the commit does not win with),
a per-action fingerprint or a per-action plan digest; the counterexample's `plans` count. Cells, planes and values are
chosen from the fixed seed 2_539 (indices tried from seed mod count, around; no random source).
