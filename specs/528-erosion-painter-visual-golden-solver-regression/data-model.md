# Data model: R02-G23-08

| Entity | Fields | Rules |
|---|---|---|
| `ErosionPainterGolden.Frame` | name, level, tier, time, actions, run, shown epoch | 17 frames in fixed order |
| Golden description | identity, positions, counts, values, palette, materials | JSON, sorted keys; SHA-256 digest |
| Golden manifest | schema 1, frames {name: {description, digest}} | rewritten only with `EROSION_PAINTER_WRITE_GOLDEN=1` |
| Solver fixture | level number, generated level, witness | the 100 certified levels |
| Alteration | kind (16), level (1, 41, 81), chosen cell or value | fails naming level and part |
| Memory cycle | index 1 … 12, footprint after the cycle | bound applied when the class runs alone |

**Frames.** For each of levels 1, 21, 41, 61, 81 and each tier 0, 1, 2: the fresh play with the witness's arrangement
actions made (no `run`) and the epochs run shown (the epochs run); then `hero` at tier 0 (the level the scenario
manifest's hero scenario opens, the certified plan made and `heroEpoch` shown); then `failed` at tier 0 (level 1 after an
immediate `run`, the epochs run shown). Names `level-NN-tier-T`, `hero`, `failed`. Time 0, the authored orbit, no
preview, no inspected cell.

**Description.** Identity: name, level, tier, width 1,152, height 768, quantum 8. Positions (pixel coordinates rounded
to 1/8 pixel, null for a point behind the eye or a missing element): gridCentre, highestTop, outlets (outlet order),
ridges (ridge order), firstBasin, clouds (drawing order), largestStreak, ledgerMargin, firstActionsBar. Counts: editable,
edited, canyonOnTarget, canyon, ridgesHeld, ridges, basin, outlets, fixedClouds, placedClouds, streaks, wetPools (at the
shown epoch), actionsBarsLit, actionsBars, pipsFilled, pips, broken. Values: shownEpoch, epochsRun, ground, reserve,
exported, actionsLeft. Palette: every colour of `ErosionPainterPalette.all` (26 today) as {name: [r, g, b]} in 8-bit
sRGB. Materials: every case of `ErosionPainterMaterial` (29 today, codes 0 … 28) as [{code, name}].

**Alteration kinds.** A starting height; an editable cell; a canyon cell's target height or drain; a ridge's guard; a
basin cell; an outlet; a rain site; a fixed cloud; the erosion rate; the capacity; the epochs; the rain amount; the
reserve; the depth or drainage tolerance; the action budget or the cloud limit (each rebuilt through the level
initialiser, the first accepted copy whose fingerprint changes; a refused construction is itself a named failure); a
plan action; a witness action, per-action fingerprint or per-action digest; the counterexample's arrangements count.
Cells and values are chosen from the fixed seed 2_528.
