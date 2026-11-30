# Data model: R02-G25-08

| Entity | Fields | Rules |
|---|---|---|
| `StarlightSurveyorsGolden.Frame` | name, level, tier, time, actions, commits, crystal fraction | 17, fixed order |
| Golden description | identity, positions, counts, values, palette, materials | sorted-key JSON; SHA-256 |
| Golden manifest | schema 1, frames {name: {description, digest}} | written only with the write switch |
| Solver fixture | level number, generated level, witness | the 100 certified levels |
| Alteration | kind (16), level (1, 41, 81), chosen star, lens, axis, pair, setting or value | names level and part |
| Memory cycle | index 1 … 12, footprint after the cycle | bound applied when the class runs alone |

**Frames.** For each of levels 1, 21, 41, 61, 81 and each tier 0, 1, 2: the fresh play after the witness's actions
less the final lock and `commit` (`certifiedActions(n)` without its last element; stage `playing`, every earlier
checkpoint locked and drawn as ghost markers, the last checkpoint's pairs passing in the preview), crystal fraction 0;
then `hero` at tier 0 (the level the scenario manifest's hero scenario opens, `levelNumber(forSeed: manifestSeed)` =
1, after its entries: the witness plan and the commit, won), crystal fraction 1; then `failed` at tier 0 (level 1 after
an immediate `commit`, failing `unfinished`), crystal fraction 0. Names `level-NN-tier-T`, `hero`, `failed`. Time 0,
the authored view orbit, no preview of steps, no grabbed ring, no inspection.

**Description.** Identity: name, level, tier, width 1,152, height 768, quantum 8. Positions (pixel coordinates rounded
to 1/8 pixel, stored in eighths, null for a point `project` does not map), from `referencePoints(_:)` by kind in order:
designatedStars (drawn pairs inside the viewport, pair order), brightStars and plainStars (level order, those the sky
places), lensPoints (four per lens, lens order), bezelPoints (4), plateCorners (4), pips (checkpoint order),
actionsBar (the first bar; null without a budget), gaugeMargin. Counts: elements {kind: count} for each of the 28
kinds of `StarlightSurveyorsElement.Kind` (`paintOrder(_:)`, zero kept), drawnPairs, ghostPairs, heldLenses,
lockedCheckpoints, checkpoints, broken (pieces of `instrumentPieces` and `spritePieces` with the broken mark: the
failure's lens, gap line, glare cross, designated star, edge or tray marker, or the `unfinished` pip; 0 on an open or
won frame). Values: stage, crystalFraction (an integer in millionths, rounded), pose ({x, y, z, zoom}), failure (the
failure's case name in stage `failed` or `result`, else null), actionsLeft, budget. Palette: every colour of
`StarlightSurveyorsPalette.all` (internal, 26 today) as {name: [r, g, b]} in 8-bit sRGB. Materials: every case of
`StarlightSurveyorsMaterial` (internal, 32 today, codes 0 … 31) as [{code, name}]. The tier-only parts (ring and tube
segments and sides, sparkle and stardust drawn per tier, glow shells, star detail) are not described.

**Alteration kinds.** A star's position (a coordinate ±1); a star's kind (a plain star made bright); a lens (its centre
±1, else its radius); the near depth (±1); the zoom list (a missing setting inserted); the starting zoom (another
listed setting); a start angle (one 5° step, x and z wrapping); the turnable gimbals (a missing gimbal added, else one
removed); a checkpoint (a pair's lens replaced by one its checkpoint does not use, else the last checkpoint repeated,
reported as "2 checkpoints, witness 1" on level 1); the action budget (±1); the tutorial flag (each rebuilt through
the public level initialiser, the first accepted copy of a fixed candidate list whose fingerprint changes and whose
other parts stay as stored; a refused construction is itself a named failure); a plan action (the solution's first
move replaced by another legal move from the start); a witness action (the final lock removed, so the commit fails
`unfinished`); a per-action fingerprint; a per-action state digest; the counterexample's `states` count. Stars,
lenses, axes, pairs, settings and values are chosen from the fixed seed 2_549 (indices tried from seed mod count,
around; no random source).
