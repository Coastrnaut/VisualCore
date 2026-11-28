# Data model: R02-G22-08

| Entity | Fields | Rules |
|---|---|---|
| `MyceliumArchitectGolden.Frame` | name, level, tier, time, actions, run, shown pulse | 17 frames in fixed order |
| Golden description | identity, positions, counts, values, palette, materials | JSON, sorted keys; SHA-256 digest |
| Golden manifest | schema 1, frames {name: {description, digest}} | rewritten only with `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1` |
| Solver fixture | level number, generated level, witness | the 100 certified levels |
| Alteration | kind (16), level (1, 41, 81), chosen cell or value | fails naming level and part |
| Memory cycle | index 1 … 12, footprint after the cycle | bound applied when the class runs alone |

**Frames.** For each of levels 1, 21, 41, 61, 81 and each tier 0, 1, 2: the fresh play with the witness's arrangement
actions made (no `run`) and the full growth shown (the pulses run); then `hero` at tier 0 (the level the scenario
manifest's hero scenario opens, the certified plan made and `heroPulse` shown); then `failed` at tier 0 (level 1 after an
immediate `run`, the full growth shown). Names `level-NN-tier-T`, `hero`, `failed`. Time 0, the authored orbit, no
preview, no inspected cell.

**Description.** Identity: name, level, tier, width 1,152, height 768, quantum 8. Positions (pixel coordinates rounded
to 1/8 pixel, null for a point behind the eye or a missing element): root, terminals (terminal order), firstSite,
gaugeLeft (the weight gauge plate's left end), firstActionsBar, firstTerminalPip. Counts: sites, rocks, toxins,
fixedNutrients, placedNutrients, blockers, seeds, grownCells (at the shown pulse), blooms (shown), openTerminals,
actionsBarsLit, actionsBars, terminalPipsLit, terminalPips, broken. Values: shownPulse, pulsesRun, weight, weightLimit,
actionsLeft. Palette: every colour of `MyceliumArchitectPalette.all` (24 today) as {name: [r, g, b]} in 8-bit sRGB.
Materials: every case of `MyceliumArchitectMaterial` (24 today, codes 0 … 23) as [{code, name}].

**Alteration kinds.** A terminal's cell; a toxin cell; a rock cell; a fixed nutrient; a placement site; the root's cell;
the growth strength or reach; the curvature or obstacle penalty; the pulses; the nutrient budget; the weight limit; the
action budget; the seed limit or a starting seed (each rebuilt through the level initialiser, the first accepted copy
whose fingerprint changes; a refused construction is itself a named failure); a plan action; a witness action,
per-action fingerprint or per-action digest; the counterexample's arrangements count. Cells and values are chosen from
the fixed seed 2_518.
