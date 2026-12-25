# Feature Specification: R03-G15-03 — Interference Orchard: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g15-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G15-03 (migration ledger, game feature of experience R03-G15) · FR-R03G1503-###,
SC-R03G1503-###, T-R03G1503-###

**Input**: the archived R03-G15-03 `/speckit-specify` prompt (round3.md line 16242) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision." Product intent:
"Coordinate emitter phases so growth spots light up on distant trees."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `InterferenceOrchardCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G15 is premium; entitlement
  comes from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05, R03-G11-03, R03-G12-03, R03-G13-03 and R03-G14-03 wait
  for a hosted CI run; nothing here depends on any of them.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G15-01 (pass 2026-12-24): `InterferenceOrchardLevel` (version 1; id a slug of 1 … 32 characters; a grid of
    width and height 1 … 8; 1 … 4 emitters on distinct cells, each with a start power 0 … 3 (0 is off) and a start
    phase 0 … 11; sorted pinned emitters leaving 1 … 3 turnable; 1 … 12 spots on distinct cells off the emitters,
    each growth or dormant, at least one growth; wave number 1 … 6; 1 ≤ light threshold ≤ scorch cap ≤ 192; budget
    1 … 60; a start that solves is refused (`startSolved`); the `certifiedImpossible` flag; reason codes
    "r3-g15.<code>"; canonical stored form and fingerprint), `OrchardSetting` (`powers`, `phases`, `line`),
    `InterferenceOrchardField` (a spot's intensity is Σ power · C[(k · d + 2 · phase) mod 24] over the emitters, C the
    pinned 24-step cosine table scaled by 16, k the wave number and d the Manhattan distance; a spot is scorched above
    the scorch cap, lit from the light threshold to the cap and dark below the threshold; solved when every growth spot
    is lit, every dormant spot dark and no spot scorched; `physicalJudge`, `judge`, `variables`,
    `setting(_:values:)`, `firstViolation`, `violates`, `dialID`), `InterferenceOrchardPlay` (turn, undo, redo,
    restart, commit) and `InterferenceOrchardPuzzle` (the shared puzzle contract with `DialTurn` moves; control 2k is
    emitter k's power dial, which stops at 0 and 3, and 2k + 1 its phase dial, which wraps).
  - R03-G15-02 (pass 2026-12-25): `InterferenceOrchardSolver.solve(_:start:budget:)` (the shared `CheapestDialSearch`
    over a power line of 4 and a phase ring of 12 per turnable emitter; result `solved`, `trivial`,
    `unsolvable(work:certificate:)` or `undecided(work:)`; `OrchardWitness` with `target`, `moves`, `changedEntries`,
    `solutionCount`, `work`, a contrast `OrchardContrast?`, a certificate `ProductRefutation?` of at most 131,072
    entries and `contradictsFlag`; `defaultBudget` 4,000,000; work 53, 2,549 or 122,357 nodes for 1, 2 or 3 turnable
    emitters), `InterferenceOrchardPuzzle.isBoard` and `InterferenceOrchardReplay` (`digest`, `actions(for:in:)`,
    `verify`, `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller` (with `fillOne`, lifted at R03-G14-03),
  `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`),
  `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas` (`isTaught`);
  `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`StableHash`,
  `CyclicProfile.weightedSum`, `GridPoint.manhattanDistance`, `RingTurns`).
- **Reuse (owner ruling 2026-12-03).** Every game-free step this compiler needs already exists in the shared packages
  (the band filler and its single-slot step, the repair loop, the start draw, the competitor pick, the idea gate, the
  least fingerprint over images, the catalog envelope). The spot placement, the threshold draw, the repair rule and
  the geometry key are game rules and stay in `InterferenceOrchardCore`. A shared step that turns out to be missing at
  planning is lifted, never copied (proposal: none expected).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (overlapping oscillatory beams painting trees with spectral cells,
  analytic oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G15-04
  (scene compiler) and R03-G15-05 (lighting and post-processing), which render levels of this curriculum; no mock-up
  or screenshot is claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit a9b1fc5aa and on
an independent exact model of the committed R03-G15-01 rules and R03-G15-02 solver (the model that produced every
expectation of the R03-G15-02 solver tests, 115 of 115 tests green on the first run). A specify-time probe of the
proposed generator ran on that model (`.autonomy/private/lead-scripts/g1503/probe.py`, Python's generator seeded
from 0xe5e5; authored recipes from the manifest seed 0x3e65615476de). Rule facts used below:

- **Uniqueness is rare by chance.** With the spots drawn first and no repair, most drafts have several solving
  settings: the probe's aimed repair ran in 25 of 40 band-1 levels, 15 of 40 band-2, 38 of 40 band-3, 35 of 40 band-4
  and 20 of 20 band-5 levels (up to 6 rounds). A uniqueness repair is therefore required, not a safety net.
- **An off emitter is a silent twin.** A turnable emitter at power 0 contributes nothing whatever its phase, so a
  target with a turnable emitter off always has 12 solving settings (the committed fixture `r03-g15-cx-off` has
  exactly 12); no spot can separate them (counterexample 1). Drawing every turnable target power from 1 … 3 removes
  this.
- **A hidden target exists.** Another setting may give every free cell of the grid the same class (lit, dark or
  scorched) as the target, so no spot can tell them apart (counterexample 3); the repair then finds no spot to add.
- **Exact symmetries.** The intensity depends on the emitters only through Manhattan distances, so every map that
  preserves them preserves the solution set and every move distance: the 8 rotations and reflections of the grid
  (a transposition swaps width and height), any translation of all emitters and spots together (the grid only bounds
  the cells), and any reordering of the emitters with their dials. A common phase shift of every emitter changes the
  intensities and is not a symmetry; nor is any change of the wave number.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G15-04 and later. D3 resource caps do not arise beyond the resource size below. The source's
"adaptive swept-segment collision" has no counterpart in the committed rules (there is no path): the committed
judgement of lit, dark and scorched spots is the whole win rule, and this feature adds no rule.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `InterferenceOrchardCore`
    (`InterferenceOrchardCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema and the digest, and refuses a mismatch with
    `r3-g15.curriculum`. Host tests recompile from the manifest (bands 1 … 4 one test case each, band 5 one test case
    per generated slot through `CurriculumBandFiller.fillOne`, as R03-G14-03 does) and require byte equality with the
    resource.
  - **Rejected:** compiling at launch (up to 122,357 solver nodes per three-emitter candidate, several candidates per
    level, on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, in this order, within the "Band shapes" table:
  1. **Shape:** width and height are drawn from the band's side range, the emitter count P from its range; the band
     fixes the turnable count m. Emitters 0 ..< m are turnable and m ..< P pinned. The emitter cells are drawn
     distinct, and the wave number k from the band's range.
  2. **Target:** one power 1 … 3 and one phase 0 … 11 per emitter (a turnable power 0 would be `silent`); a pinned
     emitter's start is its target.
  3. **Thresholds:** the target intensity of every free cell (a cell that holds no emitter) is computed; the light
     threshold T is drawn from the distinct positive values among them (none: `dark`), and the scorch cap S from the
     distinct values at least T. A cell is then lit, dark or scorched at the target.
  4. **Spots (constructive):** the first spot is a growth spot drawn from the lit cells; the others, up to the band's
     drawn spot count, are drawn from the lit cells and, where the band allows dormant spots, the dark ones; a spot
     on a lit cell is growth and on a dark cell dormant. A scorched cell is never a spot. Too few cells: `crowded`.
  5. **Aimed repair** (the shared `CurriculumRepair.repaired`, at most 8 rounds): while another setting solves, the
     competitor is the first solving setting other than the target in the solver's entry order. A spot is added at
     the first free cell, scanning the free cells in row order from a drawn offset, that is not a spot, is not
     scorched at the target, is allowed by the band (a dark cell only where dormant spots are allowed) and has a
     different class under the competitor; it is growth on a lit cell and dormant on a dark one. No such cell, or the
     band's largest spot count reached: `ambiguous`; no certificate: `uncertified`.
  6. **Start:** a move count n is drawn from the band; the shared `CurriculumDraw.start` (64 tries) draws, per turnable
     emitter, a power index shift in −h … h (h = 0 in band 1, else 3; index taken modulo 4) and a phase shift in
     −6 … 6; the distance is the sum of the power line distances and the phase ring distances; a draw equal to the
     target or one that solves is skipped; none at distance n: `noCandidate`.
  7. **Solve and accept:** the level is built (a refusal is `invalidLevel`), the solver runs from the start with its
     `defaultBudget`, and acceptance follows clarification 4.
  - **Rejected:** random spots without repair (most drafts have several solutions); thresholds drawn as free numbers
    (most draws light no cell or every cell); an exhaustive search for the smallest separating spot set (correct, but
    a search over all cell subsets per draft; the aimed repair reaches unique levels through the screen the compiler
    runs anyway).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (grid, wave number, thresholds, emitter cells, the hidden target, pinned
    emitters, spots with growth flags, start, slack) with an idea tag and a note of at most 80 characters. Authored
    levels pass every check; a failing one refuses the whole compilation. Their concrete recipes are in the table
    below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.solutionCount == 1, targetMatches: witness.target == hidden target, moveCount: witness.moves.count,
    hasContrast: witness.contrast != nil)`; `largestBudget` 60; `replays` is `InterferenceOrchardReplay.verify` on the
    level rebudgeted to moves + slack. A move count other than the drawn n is rejected (`turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `io-001` … `io-100` (`CurriculumText.levelID(prefix: "io", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the target's `OrchardSetting.line`.
  - The geometry key is the least, over the 8 rotations and reflections of the grid, of the canonical form of the
    level translated so that its emitters and spots start at column 0 and row 0: the wave number, the thresholds, the
    emitters as (pinned, target power, target phase, x, y) sorted and the spots as (x, y, growth) sorted. The grid size
    is not part of the key. Measured from the target, so two starts of one level share the key.
  - **Rejected:** a fingerprint-only key (counterexample 2: a mirrored, shifted copy has another fingerprint); a key
    that keeps the grid size (a copy in a larger grid would pass).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  16833 … 16932) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "harmonic field config" indices name nothing in the committed rules; they are
    provenance only.
  - The manifest seed is the first-row seed `3e65615476de` read as the UInt64 0x00003e65615476de; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q: Is anything lifted into VisualCore? → A: No (proposal; confirmed at clarify against the committed shared code).
  - Every game-free step is already shared (see Reuse above); the API baseline is not expected to change.
  - **Rejected:** a shared "classify a cell" or "separating cell" helper (which cell separates two settings, and its
    growth flag, are game rules).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Five questions, each answered with the recommended option under the owner's standing delegation. The facts were read
from the committed code at commit a3fbc7c91: `CurriculumRepair.repaired(_:maxRounds:probe:repair:)` with
`CurriculumProbe.settled` and `.ambiguous(goal:solutions:)`; `CurriculumRejection(reason:)` with a free reason string;
`CurriculumDraw.start(target:sizes:halfWidths:moves:tries:random:distance:solves:)` (each index shifted and taken
modulo its size) and `competitor(goal:solutions:)`; `CurriculumBandFiller.fillOne` (R03-G14-03);
`InterferenceOrchardField.table`, `intensities`, `contribution`, `physicalJudge`, `dialID` ("a<k>" and "p<k>") and
`OrchardSetting.line` ("a0=1,p0=3;a1=…"); `CyclicProfile.weightedSum(table:weights:indices:)` and
`GridPoint.manhattanDistance(to:)`.

- Q: Must any shared piece be lifted into VisualCore? → A: No.
  - Every game-free step is committed: the repair loop, the probe answer, the free rejection reason (so `silent`,
    `dark` and `crowded` need no shared change), the start draw, the competitor pick, the band filler with `fillOne`,
    the acceptance verdict, the idea gate, the least fingerprint and the catalog envelope. A free cell's intensity
    (the field reads only spots) is computed as the field does: `CyclicProfile.weightedSum` over
    `InterferenceOrchardField.table` with the powers and the indices (k · d + 2 · phase) mod 24, d by
    `GridPoint.manhattanDistance`; the tests pin equality with `InterferenceOrchardField.intensities` on built levels.
  - The API baseline does not change (SC-R03G1503-008).
  - **Rejected:** a shared "intensity at any cell" helper (it is one call of the shared weighted sum; the cell walk is
    the game's); a shared spot-separation helper (which cell separates two settings, and its flag, are game rules).
- Q: How does the compiler draw a candidate, call the shared repair, and which rejection reasons does it report? →
  A: As R03-G14-03 does, with one Interference Orchard screen.
  - **Draw order** (every value from the given `SeededRandom` through `int(_:)`): width, height (`int(side)`), P
    (`int(emitters)`); the emitter cells as a Fisher–Yates prefix of the grid's cells in row order (position i swapped
    with `int(i … cells − 1)`); k (`int(waveNumbers)`); per emitter in order its target power `int(1 … 3)` then its
    target phase `int(0 … 11)`; T as the distinct positive free-cell intensities ascending, `[int(0 … count − 1)]`
    (none: `dark`); S likewise among the distinct free-cell intensities at least T; the first spot from the lit free
    cells in row order, `[int(…)]`; each further spot from the remaining lit cells and, where the band allows, dark
    cells, in row order, `[int(…)]` (too few: `crowded`); the spots are then stored in row order. Row order is
    y ascending, then x ascending, everywhere in this spec. The repair offset is
    drawn `int(0 … free cells − 1)` once per candidate after the draft; n `int(moves)` after the repair.
  - **Probe:** the target must solve (`targetFails` otherwise; read as R03-G14-03 does: the level built at the target is
    refused with `startSolved` exactly when `physicalJudge` solves it; any other refusal is `invalidLevel`); then an
    exact screen enumerates the turnable settings in the solver's entry order (the first turnable emitter's power
    outermost, the last one's phase innermost; power 0 … 3, phase 0 … 11 ascending), judged on per-emitter intensity
    tables at the spots plus the pinned sum, with an exit at the first failing spot. The first solving setting other
    than the target, or none: `settled`; one: `ambiguous(goal:solutions:)` with it as the only solution (domain
    indices [power, phase] per turnable emitter). The screen only steers the repair; acceptance rests on the solver's
    count and certificate.
  - **Repair:** clarification 2, step 5 (the first allowed free cell from the offset whose class differs under the
    competitor becomes a spot, growth on a lit cell and dormant on a dark one; the band's largest spot count or no
    such cell: nil, so `ambiguous`).
  - **Reasons**, in the order they can arise: `silent`, `dark`, `crowded`, then the repair's (`targetFails`,
    `ambiguous`), `noCandidate`, `invalidLevel`, the shared acceptance verdicts (`trivial`, `unsolvable`, `undecided`,
    `uncertified`, `outOfBand`, `overBudget`, `noContrast`, `unverified`), `turnsMismatch`, `untaught`, `duplicate`.
    Every refusal of a manifest, band or stored catalog is an `OrchardCurriculumError` with reason code
    `r3-g15.curriculum` (cases `manifest`, `shape`, `recipe`, `exhausted(band:level:rejections:)`, `schema`,
    `digest`, `resource`), as `SonataCurriculumError` does.
  - **Rejected:** a separate uniqueness count beside the solver (two counters could disagree); a probe solved from the
    level's own start (the start is drawn after the repair).
- Q: How is the geometry key encoded? → A: `CanonicalJSON.leastFingerprint` over 8 texts, one per rotation and
  reflection (x, y) → (±x, ±y) and (±y, ±x) of every emitter and spot cell, each image translated so that the least x
  and the least y over its emitters and spots are 0, of the object `{"emitters": [[pinned 0 or 1, target power,
  target phase, x, y], …] sorted, "spots": [[x, y, growth 0 or 1], …] sorted, "thresholds": [T, S], "wave": k}`.
  - Sorting removes the emitter order; the grid size, id, budget, slack, start, idea and note are not keyed. Two
    levels with equal keys are duplicates whatever their grids, starts and budgets (counterexample 2 has equal keys).
    The duplicate check also compares the fingerprint of the level rebuilt with id "io-key" and budget 60, as
    R03-G14-03 does.
  - **Rejected:** a key over the grid size (a shifted copy in a larger grid would pass); a key over the start setting
    (two starts of one orchard would count as different levels).
- Q: Which fields does a stored entry hold? → A: The R03-G14-03 layout with Interference Orchard names: `attempt`,
  `authored`, `band`, `contrast` ({reason, turn}: the turn as the row [dial id, direction] with the dial id of
  `InterferenceOrchardField.dialID` and direction +1 or −1, the reason as the judgement's `canonicalText`), `idea` and
  `note` (absent when nil), `index`, `level` (the level's canonical JSON object), `moveCount`, `palette`, `repairs`,
  `slot`, `solutionCount`, `target` (the setting as {phases, powers}), `tier`, `turns` (rows [dial id, direction]),
  `variety`, `work` and `world`; document keys `digest`, `entries`, `id`, `rejections`, `schema` (1), `seed` (16
  lowercase hex digits). The decoder refuses a level that `InterferenceOrchardLevel` refuses, an unknown idea, a turn
  row that does not name a turnable dial, a direction other than ±1, and a digest mismatch.
  - **Rejected:** storing the certificate (up to 110,592 entries per band-5 level; the tests recompute it); storing
    only the recipe (the app would have to solve at launch to show a hint).
- Q: How are the 10 authored recipes checked? → A: Each recipe is rebuilt as a level and runs the candidate checks
  with 0 repair rounds (so a second solving setting is `ambiguous`), moves 1 … 27 and its own slack, then the idea
  and duplicate checks; a failure refuses compilation with `recipe(index:reason:)`; recipes are never checked against
  the band shape. The tests require the table's moves, a single solution, the listed contrast turn and judgement, and
  ideas within the band's.
  - **Rejected:** checking authored levels against the band shape (the 10 recipes were drawn with their bands'
    generators and fit them, but an author may later write a teaching level outside a generated shape, as R03-G14-03
    allows); skipping a failing recipe.

### Authored recipes (proposal; found on the exact model)

Found by drawing with the band's generator from the manifest seed and keeping the first accepted level that teaches
the idea (`authored.json` beside the probe). Cells are (x, y); spots marked g (growth) or d (dormant); target and
start as powers / phases; budget = moves + the band's slack. Spots are listed in row order (y, then x), the
order they are stored in, which the judgement indices refer to. Each solves uniquely in the stated moves with a
certificate and a contrast (its first turn and judgement); its ideas are the band's and earlier ones only. The recipes
are the levels after the model's repair rounds, so the compiler's authored check runs 0 rounds.

| # | Idea | Grid, k, T/S | Emitters | Target | Pinned | Spots | Start | Moves | Budget | Contrast |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | light | 2×4, 1, 48/48 | (0,3) | [3] / [11] | — | (1,2)g | [3] / [7] | 4 | 8 | a0−1 `unripe::0:` |
| 2 | wrap | 4×4, 2, 48/48 | (2,0) | [3] / [9] | — | (3,2)g | [3] / [0] | 3 | 7 | a0−1 `unripe::0:` |
| 3 | power | 3×4, 2, 50/50 | (0,3), (2,3) | [3, 1] / [10, 9] | 1 | (2,2)g, (1,3)g | [1, 1] / [8, 9] | 4 | 8 | a0−1 `unripe::0,1:` |
| 4 | pinned | 4×5, 4, 42/42 | (3,4), (3,2) | [3, 2] / [9, 11] | 1 | (0,0)g, (2,3)g | [3, 2] / [5, 11] | 4 | 8 | a0−1 `unripe::0,1:` |
| 5 | pair | 6×4, 4, 50/78 | (0,3), (0,2), (1,0) | [3, 2, 1] / [5, 7, 0] | 2 | (0,0)g, (2,2)g, (3,2)g, (3,3)g | [3, 0, 1] / [5, 1, 0] | 8 | 11 | a0−1 `unripe::1,2,3:` |
| 6 | dormant | 4×6, 1, 24/24 | (1,0), (1,2) | [3, 3] / [6, 7] | — | (0,5)d, (3,5)g | [3, 3] / [5, 3] | 5 | 8 | a0−1 `unripe::1:` |
| 7 | scorch | 6×7, 1, 17/18 | (2,0), (1,5), (5,6) | [2, 1, 2] / [8, 9, 2] | 2 | (0,1)d, (3,4)g, (0,6)g | [3, 1, 2] / [9, 3, 2] | 8 | 11 | a0+1 `unripe:1,2::` |
| 8 | wake | 7×5, 2, 16/16 | (6,4), (0,1), (5,3) | [1, 3, 3] / [3, 2, 9] | 2 | (5,0)g, (6,1)d, (1,2)d | [2, 3, 3] / [7, 4, 9] | 7 | 10 | a0+1 `unripe::0:2` |
| 9 | trio | 7×7, 5, 86/86 | (2,3), (0,5), (1,0) | [3, 3, 1] / [5, 7, 1] | — | (2,0)g, (0,3)g, (5,3)d, (0,4)d | [3, 3, 2] / [2, 3, 10] | 11 | 13 | a0−1 `unripe::0,1:` |
| 10 | crowd | 6×8, 3, 18/20 | (5,1), (4,2), (0,2), (1,7) | [2, 1, 2, 2] / [11, 8, 10, 10] | 3 | (0,1)d, (1,2)d, (4,3)d, (5,3)g, (1,4)g, (3,4)d, (2,5)d, (0,6)g, (0,7)d | [3, 0, 3, 2] / [1, 2, 5, 10] | 16 | 18 | a0+1 `unripe:3,4,7::` |

Notes (at most 80 characters each):

1. "Turn the phase until the tree's spot lights up."
2. "Phases wrap: turning past 11 comes back to 0."
3. "Power stops at 0 and 3; turn it up to reach the far tree."
4. "A pinned emitter cannot be turned; tune the other around it."
5. "Two free emitters: their waves add at every tree."
6. "A dormant tree must stay dark while the others light."
7. "Too much light scorches a tree; hold the sum under the cap."
8. "Light that wakes a dormant tree is light in the wrong place."
9. "Three free emitters, one orchard."
10. "A crowded orchard: every tree must be just right."

- Authored 7's and 10's contrasts scorch spots and authored 8's wakes a dormant spot, so each contrast idea is shown by
  the band that introduces it. The tests rebuild all 10 and require these moves, unique solutions, contrasts and ideas.
- **Rejected:** hand-written recipes not checked on a model (a fair-looking orchard is ambiguous in most drafts).

## Product meaning

A player of Interference Orchard meets 100 orchards in a fixed order. Each orchard is a grid of cells with a few
emitters and some fruit trees; the light at a tree is the sum of the emitters' waves, each a power times a cosine of
the distance travelled and the emitter's phase. The player turns each free emitter's power (which stops at 0 and 3)
and phase (which wraps around twelve steps) until every growth tree is lit, every dormant tree stays dark and no tree
is scorched. The first orchards teach one idea at a time: a single emitter and a single tree, a phase turn past zero;
a power turn, an emitter that cannot be turned; two free emitters, a dormant tree; a scorched tree, a woken tree;
three free emitters, a crowded orchard. Every orchard solves within its move budget, has exactly one solving setting,
and differs from every other orchard even when turned, mirrored, shifted or with its emitters listed in another
order. The same catalog appears on every device because it is compiled from a fixed seed and checked against a pinned
digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 orchards (Priority: P1)

The player opens Interference Orchard and finds 100 orchards in 5 bands of 20, from one emitter and one tree to
three free emitters and a crowded grove. Each orchard solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `InterferenceOrchardReplay.verify` and its
   turns are played through the public play followed by a commit, **Then** both give `solved` and the turns are at
   most the level's budget.

---

### User Story 2 - The same catalog everywhere (Priority: P1)

The catalog is a pure function of the manifest (id, seed, bands) and the authored levels. Compiling twice, or on
another platform, gives the same bytes and the same digest.

**Why this priority**: progress, hints and replays refer to levels by index and fingerprint.

**Independent Test**: compile twice and compare the digest with a pinned constant on the host and both simulators.

**Acceptance Scenarios**:

1. **Given** the stored catalog, **When** it is loaded on the host, iOS 27.2 and iOS 26.5, **Then** its digest equals
   the pinned value on all three.
2. **Given** the manifest with a different seed, **When** compiled, **Then** the generated levels differ and the
   authored ones do not.

---

### User Story 3 - Each orchard is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its turnable emitters, proven by the
solver's refutation certificate and re-checked from the level alone; the target is reachable from the start in the
stated number of turns; a contrasting wrong turn that the field judges; and a move count within its band's range. No
two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial orchard breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`InterferenceOrchardReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`, `unsolvable`
   or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored orchards written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated orchards fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated orchards alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals and reports (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason.

**Why this priority**: the compiler must fail closed.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g15.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** an authored recipe with a turnable emitter at target power 0, **When** compiled, **Then** it is refused
   (`silent`) before any spot is drawn.

---

### Edge Cases

- **A candidate whose start already solves:** refused by the level (`startSolved`) and counted as `invalidLevel`;
  the start draw skips such draws first.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **A silent draft** (a turnable emitter at target power 0; counterexample 1): no spot separates its 12 phases;
  rejected as `silent` before the thresholds are drawn (generation draws powers 1 … 3, so only an authored or test
  recipe reaches this check).
- **No positive target intensity at any free cell:** no light threshold can be drawn; rejected as `dark`.
- **A hidden target** (another setting with the same class at every free cell; counterexample 3): the aimed repair
  finds no cell and the candidate is rejected as `ambiguous`.
- **Too few lit (and, where allowed, dark) cells for the drawn spots:** rejected as `crowded`.
- **A candidate with more than one solving setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 131,072 entries:** cannot occur (at most 110,592 settings);
  `uncertified` stays a guarded reason, and uniqueness is never accepted without a certificate.
- **A candidate whose move count differs from the drawn n:** rejected as `turnsMismatch`; one outside the band's range
  as `outOfBand`; one whose moves plus the band's slack exceed 60 as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key: rotation, reflection, translation and emitter
  order included):** rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (with one solution, every turn from the target unsolves,
  so this needs a level with no legal turn, which the level rules exclude).
- **A candidate whose hidden target does not solve:** `targetFails`; `unverified` when the witness does not replay.
- **A start offset that crosses phase 0:** the ring distance counts the shorter way; the start draw keeps phase
  shifts in −6 … 6, so the drawn phase distance is the ring distance. A power shift taken modulo 4 may land farther
  than drawn; the distance closure measures the actual line distance.
- **A scorch cap equal to the light threshold:** valid (the committed rule allows T = S); only that exact intensity is
  lit. The probe drew it often (authored 1 … 4, 6, 8 and 9).
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 27 with
  their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1503-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1503-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1503-003**: Each band MUST state its shape: grid side range, emitter and turnable counts, wave numbers,
  drawn and largest spot counts, whether dormant spots are allowed, the power shift of the start draw, the ideas it
  allows, move range and budget slack, as in the band table and the rules of clarification 2.
- **FR-R03G1503-004**: A generated level MUST be built from a hidden target setting: turnable powers 1 … 3,
  thresholds drawn from the target's own free-cell intensities, spots drawn on lit (and allowed dark) cells, the
  aimed repair while another setting solves, and a start at a drawn move count in the band's range.
- **FR-R03G1503-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G15-02 solver returns `solved` within its work budget, with the hidden target as its target,
  moves equal to the drawn count, in the band's range and at most the level's budget, a contrast, and a stored witness
  that `InterferenceOrchardReplay.verify` accepts.
- **FR-R03G1503-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `InterferenceOrchardReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public physical judgement
  (`InterferenceOrchardField.physicalJudge`) MUST agree on every level of bands 1 … 4 (at most 48² = 2,304 settings)
  and on 4 levels of band 5 (110,592 each).
- **FR-R03G1503-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 5).
- **FR-R03G1503-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1503-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1503-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that host tests recompile byte for byte (bands 1 … 4 one test case each, band 5 one test case
  per generated slot from the stored earlier slots); the app loads only a resource whose schema and digest check.
- **FR-R03G1503-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1503-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g15.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` (`joinBands`) and `CurriculumBandFiller` (`fill`, `fillOne`), the repair the
  shared `CurriculumRepair`, the start draw and competitor pick the shared `CurriculumDraw`, the idea gate the shared
  `CurriculumIdeas.isTaught`, the key the shared `CanonicalJSON.leastFingerprint`, the text helpers the shared
  `CurriculumText` and the envelope the shared `CurriculumDocument`. The R03-G15-01 and R03-G15-02 code keeps its
  behaviour; new game code goes into new files of `InterferenceOrchardCore`.

### Band shapes (the planning probe may only narrow them)

Every level keeps the ranges of R03-G15-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
"Spots" is the drawn count; the repair may add spots up to "Most spots". "Dormant" says whether dormant spots may be
drawn or added. "a shift" is the start draw's power index half width.

| Band | Side | Emitters | Turnable | Pinned | k | Spots | Most spots | Dormant | a shift | Moves | Slack | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2–4 | 1 | 1 | 0 | 1–3 | 1 | 3 | no | 0 | 2–4 | 4 | 48 | light, wrap |
| 2 | 3–5 | 2 | 1 | 1 | 1–4 | 2 | 4 | no | 3 | 3–6 | 4 | 48 | + power, pinned |
| 3 | 4–6 | 2–3 | 2 | 0–1 | 1–5 | 2 | 5 | yes | 3 | 5–9 | 3 | 2,304 | + pair, dormant |
| 4 | 5–7 | 3 | 2 | 1 | 1–6 | 3 | 5 | yes | 3 | 7–12 | 3 | 2,304 | + scorch, wake |
| 5 | 6–8 | 3–4 | 3 | 0–1 | 1–6 | 4 | 10 | yes | 3 | 10–16 | 2 | 110,592 | + trio, crowd |

Grounding (specify-time probe on the exact model, Python's generator seeded from 0xe5e5, 40 acceptances per band in
bands 1 … 4 and 20 in band 5, before duplicates were checked; the probe clamped power shifts to 0 … 3 instead of
taking them modulo 4, and bands 3 and 4 allowed up to 6 and 8 spots, of which the accepted levels used at most 5;
planning repeats it on the Swift compiler):

| Band | Attempts per accepted level | Main rejections | Moves med/min/max | Repair rounds | Spots after repair |
|---|---|---|---|---|---|
| 1 | 19.0 | ambiguous 399, dark 262, untaught 60 | 3/2/4 | 0: 15, 1: 17, 2: 8 | 1: 15, 2: 17, 3: 8 |
| 2 | 8.9 | ambiguous 141, crowded 79, dark 53, untaught 42 | 4/3/6 | 0: 25, 1: 12, 2: 3 | 2: 25, 3: 12, 4: 3 |
| 3 | 9.9 | ambiguous 271, untaught 55, dark 29 | 7/5/9 | 0: 2, 1: 11, 2: 16, 3: 11 | 2 … 5 |
| 4 | 7.8 | ambiguous 188, untaught 68, dark 17 | 9/7/12 | 0: 5, 1: 15, 2: 20 | 3 … 5 |
| 5 | 5.2 | ambiguous 84, dark 1 | 12/10/16 | 2 … 6 | 6 … 10 |

`ambiguous` is mostly hidden targets (counterexample 3) and band-1 orchards whose single tree cannot pin both dials.
`silent`, `targetFails`, `turnsMismatch`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `invalidLevel`,
`undecided` and `uncertified` never occurred. Solver work is 53, 2,549 or 122,357 nodes by the turnable count
(R03-G15-02), so a band-5 attempt costs at most 122,357 nodes per solve against the 4,000,000 budget, and its
certificate has 110,592 entries against 131,072. The medians rise strictly (3, 4, 7, 9, 12); 12 of the 20 band-5
levels have a scorching contrast and 5 a waking one. The probe's draw order is a proposal; the Swift compiler's own
draws and attempt counts are measured at planning and recorded in research §Tuning.

### Ideas

Two authored levels open each band: band 1 `light`, `wrap`; band 2 `power`, `pinned`; band 3 `pair`, `dormant`; band
4 `scorch`, `wake`; band 5 `trio`, `crowd`. Idea use: `light` by every level; `wrap` by a witness whose phase turns
cross phase 0; `power` by a witness that turns a power dial; `pinned` by a pinned emitter; `pair` by 2 or more
turnable emitters; `dormant` by a dormant spot; `scorch` by a contrast whose judgement lists a scorched spot; `wake` by
a contrast whose judgement lists a woken dormant spot; `trio` by 3 turnable emitters; `crowd` by 6 or more spots. An
idea is introduced at the first level of the band whose authored levels carry its tag (the band's 2 authored levels
introduce its ideas together). Every idea a band's shape can produce is introduced by that band's authored levels or
earlier ones, except the two contrast ideas, which any band can produce by chance and which are rejected as
`untaught` before band 4.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "interference-orchard"), `seed` (UInt64; the standard manifest uses
  0x00003e65615476de), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), side, emitter, turnable, wave-number,
  spot and most-spot ranges, whether dormant spots are allowed, the power shift, allowed ideas, `moves` (a range
  within 1 … 27) and `slack` (0 … 10); the values are the table above.
- **Authored level:** a fixed recipe (grid, wave number, thresholds, emitter cells, hidden target, pinned emitters,
  spots with growth flags, start, slack), an `idea` tag and a `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target, turns as (dial id, direction)
  pairs, move count, changed entries, solution count, solver work), contrast (its turn and judgement `canonicalText`),
  repair rounds, idea tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level with a turnable emitter off at the hidden target;
- a level with a spot scorched at the hidden target, a growth spot dark there or a dormant spot lit there;
- two levels with the same fingerprint or geometry key (rotation, reflection, translation and emitter order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test case runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Band-5 compile cost.** A band-5 solve enumerates 110,592 settings (122,357 nodes; Surface Sonata's equal-sized
  solve took about 2.5 s in the debug test build), and the probe needed about 5 attempts per level, mostly
  `ambiguous`, with up to 6 repair rounds. As in R03-G14-03, the repair's probe is an exact screen that only steers
  the repair (the solver runs once per surviving candidate and alone decides acceptance), and band 5's recompilation
  runs as one test case per generated slot; planning measures both (research §Tuning). A narrower band-5 shape stays
  the fallback, never a wider one.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** side, emitter, turnable, wave-number, spot and most-spot ranges, dormant flag, power shift, allowed
  ideas, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, repair rounds, idea, variety.

## Success Criteria *(mandatory)*

- **SC-R03G1503-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1503-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with `physicalJudge` agree on every level of bands 1 … 4
  and on 4 levels of band 5.
- **SC-R03G1503-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels; a mirrored copy, a
  shifted copy in a larger grid, a copy with its emitters reordered and a copy with all three of a catalog level are
  each refused as duplicates.
- **SC-R03G1503-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1503-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1503-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1503-007**: At least 6 invalid inputs are refused with `r3-g15.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G1503-008**: The host and simulator tests pass; the CI job runs them; the API baseline does not change; the
  reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `InterferenceOrchardReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G15-04 and R03-G15-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 131,072 entries; at most 8 repair rounds; at most 110,592 settings per level; levels within the ranges of
  R03-G15-01 (grid sides 1 … 8, 1 … 4 emitters, 1 … 3 turnable, powers 0 … 3, phases 0 … 11, 1 … 12 spots, wave number
  1 … 6, thresholds 1 … 192, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25); the compiler tests reproduce them with the
Swift solver.

1. **A silent emitter no spot can rescue.** The committed fixture `r03-g15-cx-off` (4×4, emitters (0,2) and (2,0),
   powers [3, 2], phases [8, 0], emitter 1 pinned, spots (0,0) and (3,1) growth and (2,3) dormant, k 2, T 12, S 28,
   budget 6) solves at the 12 settings of emitter 0 at power 0, one per phase (R03-G15-02: 12 solutions). A recipe
   whose hidden target turns a turnable emitter off is refused as `silent` before any threshold or spot is drawn.
2. **A mirrored, shifted copy.** Authored 6 (`dormant`: 4×6, emitters (1,0) and (1,2), start powers [3, 3] phases
   [5, 3], spots (3,5) growth and (0,5) dormant, k 1, T 24, S 24) and its copy mirrored x → 3 − x and shifted one
   column right in a 5×6 grid (emitters (3,0) and (3,2), spots (1,5) growth and (4,5) dormant, all else equal) both
   solve uniquely in 5 turns to powers [3, 3] phases [6, 7], with different fingerprints. The geometry key is equal
   for both, so the second is refused as `duplicate`.
3. **A hidden target.** A 3×3 grid, emitters (0,0) and (2,0) both turnable, k 3, T 20, S 34; hidden target powers
   [2, 1], phases [8, 1]. The setting powers [1, 1], phases [8, 11] gives every one of the 7 free cells the same class
   as the target (lit at (1,1) and (2,1), dark at the other five), so no spot can tell them apart and the aimed
   repair finds no cell: `ambiguous`. As a level with all 7 free cells as spots ((1,1) and (2,1) growth, the other
   five dormant) and start powers [3, 3] phases [2, 1], it has 2 solving settings; the cheapest is the hidden target,
   9 turns away.

## Rejection as a duplicate

The feature is rejected if `InterferenceOrchardCore` already holds a level catalog or compiler. It does not: `Core/`
holds Field, Level, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for
`InterferenceOrchardCore` (checked 2026-12-25). This feature never adds a second solver, a second judgement, a second
acceptance verdict or a second catalog format beside R03-F07's records, and uses the shared band assembly, filler,
repair, manifest check, draw, idea gate, key, curriculum text and envelope instead of copies.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The API baseline is unchanged (`check_public_api.py`).
- The reference regression in two chunks passes.
- A hosted CI run of the resource commit passes (the new resource and the band-5 compilation time).
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardCompiler.swift`: band shapes, the seeded
  generator, the threshold draw, spot placement, the repair call, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardCurriculum.swift`: the manifest and the
  catalog with its digest; `InterferenceOrchardCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/Resources/InterferenceOrchardCurriculum.json`: the stored
  catalog.
- `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardCompilerTests.swift`,
  `InterferenceOrchardCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `InterferenceOrchardCore`).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, attempts and compile time per band on the Swift compiler and may
  narrow the ranges (never widen them).
- The math foundation's "u(t)=Σ A_i sin(ω_i t+φ_i)" is the committed integer field of R03-G15-01 (a cosine table with
  phases in twelfths, read at the travelled distance); "quantize ω_i ratios and phases" is its wave number 1 … 6,
  power 0 … 3 and phase 0 … 11. "Bounded integer-frequency enumeration" is the R03-G15-02 solver with its
  certificate.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
