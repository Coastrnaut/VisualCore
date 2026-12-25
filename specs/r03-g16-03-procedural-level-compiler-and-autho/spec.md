# Feature Specification: R03-G16-03 — Color Vaults: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g16-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G16-03 (migration ledger, game feature of experience R03-G16) · FR-R03G1603-###,
SC-R03G1603-###, T-R03G1603-###

**Input**: the archived R03-G16-03 `/speckit-specify` prompt (round3.md line 17307) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof." Product intent:
"Route light through nested chambers with subtractive filter gates."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `ColorVaultsCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G16 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G15-03 waits for its hosted CI run and R03-G17/G18 run their
  earlier features; nothing here depends on any of them.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G16-01 (pass 2026-12-25): `ColorVaultsLevel` (version 1; id a slug of 1 … 32 characters; 2 … 12 chambers
    given by their parents, parent 0 = −1 and every other parent an earlier chamber, depth at most 3, at most 3
    chambers inside one chamber; source hue 0 … 11; a shift 0 … 11 per gate, 0 for chamber 0; a subtractive filter per
    gate, start 0 … 11 and width 0 … 6, none on chamber 0; sorted pinned gates leaving 1 … 4 turnable; a target per
    chamber, −1 none, 0 … 11 a hue or 12 dark, none on chamber 0 and at least one; budget 1 … 60; a start that solves
    is refused (`startSolved`); the `certifiedImpossible` flag; reason codes "r3-g16.<code>"; canonical stored form
    and fingerprint), `VaultSetting` (`shifts`, `line`), `ColorVaultsField` (a chamber's hue is its parent's hue plus
    its gate's shift on the shared `HueStep` ring; it is lit when its parent is lit and its hue lies off its filter's
    arc, `HueStep.isOnArc`; solved when every hue target is lit with its hue, every dark target is dark and no wall,
    a parent–child or sibling pair of `DriveTree.adjacentPairs()`, joins two lit chambers of one hue; `physicalJudge`,
    `judge`, `variables`, `setting(_:values:)`, `firstViolation`, `violates`, `gateID` "g<k>"), `ColorVaultsPlay`
    (turn, undo, redo, restart, commit) and `ColorVaultsPuzzle` (the shared puzzle contract with `DialTurn` moves;
    control k is gate k, every shift wraps).
  - R03-G16-02 (pass 2026-12-25): `ColorVaultsSolver.solve(_:start:budget:)` (the shared `CheapestDialSearch` over a
    ring of 12 shifts per turnable gate, dead ends by the prefix-sound `firstViolation`; result `solved`, `trivial`,
    `unsolvable(work:certificate:)` or `undecided(work:)`; `VaultWitness` with `target`, `moves`, `changedEntries`,
    `solutionCount`, `work`, a contrast `VaultContrast?`, a certificate `ProductRefutation?` of at most 32,768 entries
    and `contradictsFlag`; `defaultBudget` 4,000,000; at most 22,621 nodes for 4 turnable gates without pruning),
    `ColorVaultsPuzzle.isBoard` and `ColorVaultsReplay` (`digest`, `actions(for:in:)`, `verify`,
    `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller` (with `fillOne`), `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas` (`isTaught` and `firstTwin`);
  `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`HueStep`,
  `DriveTree`, `RingTurns`, `DialTurn`, `StableHash`).
- **Reuse (owner ruling 2026-12-03).** Every game-free step this compiler needs already exists in the shared packages
  (the band filler and its single-slot step, the repair loop, the start draw, the competitor pick, the idea gate, the
  twin search, the least fingerprint over images, the catalog envelope). The tree draw, the clash-free target draw,
  the chamber targets, the repair rule, the observable key of the twin test and the geometry key are game rules and
  stay in `ColorVaultsCore`. A shared step that turns out to be missing at planning is lifted, never copied
  (none: clarify Q1 found every step committed).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (colourful refracted-looking pools inside faceted rooms, GLSL hue
  transforms, procedural glass polygons, spline light tubes and glow) belong to R03-G16-04 (scene compiler) and
  R03-G16-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or screenshot is
  claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 709e30494 and on
the independent exact model of the committed R03-G16-01 rules and R03-G16-02 solver (the model that produced every
expectation of the R03-G16-02 solver tests, `.autonomy/private/lead-scripts/g1602/model.py`; its level fingerprints
equal the pinned Swift ones for the fixtures checked). A specify-time probe of the proposed generator ran on that model
(lead scratchpad `g1603/`: `compiler.py`, `probe.py`, `authored.py`, `catalog.py`, `cx.py`, `validate.py`; Python's
generator seeded from 0xc716 ^ band for the probe; authored recipes from the manifest seed 0xcbccb57a181b). Rule facts
used below:

- **Uniqueness is rare by chance in the larger bands.** With the targets drawn first and no repair, many drafts have
  several solving settings: the probe's aimed repair ran in 0 of 40 band-1 levels, 8 of 40 band-2, 30 of 40 band-3,
  26 of 40 band-4 and 15 of 20 band-5 levels (up to 3 rounds). A uniqueness repair is therefore required, not a
  safety net.
- **A twin no target can separate.** Two settings that show the same thing in every inner chamber (the same hue
  where lit, dark where dark) cannot be told apart by any target, because clashes too depend only on what is shown. A
  turnable gate behind a dark parent has 12 such twins; a turnable gate whose own chamber is dark on a filter arc of
  width w has w of them (counterexample 1: the committed fixture `r03-g16-cx-still`, width 6, 6 solving settings).
  The shared `CurriculumIdeas.firstTwin` over the turnable settings, with what each inner chamber shows as the key,
  finds them before any target is drawn (`twin`, the main rejection of bands 3 … 5).
- **Without a twin the aimed repair always succeeds** where dark targets are allowed and the band's largest target
  count is not reached: some inner chamber then shows something else under the competitor, and a target there (its
  hue where lit, dark where dark) refutes it and keeps the hidden target. The probe never rejected a twin-free draft
  as `ambiguous`.
- **Exact symmetries.** The rules use absolute hues only through differences, so adding r to the source, every filter
  start and every hue target keeps every judgement, the solution set, the move counts and the turn directions (a hue
  rotation). Negating every hue and shift (source −s, shift −δ, hue target −t, filter start a → −a − w + 1) keeps the
  solution set and the move counts and reverses the turn directions, except a gate at ring distance 6, which the
  shared ring plan turns +1 either way (a hue reflection). Relabelling chambers in another order that keeps every
  parent earlier (sibling order) keeps everything but the order of the witness turns and which contrast is found
  first. A change of the tree, a filter width or a pinned gate is not a symmetry.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G16-04 and later. D3 resource caps do not arise beyond the resource size below. The source's
"constraint propagation + backtracking with uniqueness proof" is the committed R03-G16-02 solver with its refutation
certificate; this feature adds no rule and no second search.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `ColorVaultsCore`
    (`ColorVaultsCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema and the digest, and refuses a mismatch with
    `r3-g16.curriculum`. Host tests recompile from the manifest (each band in one test case through `compileBand`;
    one generated slot per band also through `CurriculumBandFiller.fillOne`) and require byte equality with the
    resource.
  - **Rejected:** compiling at launch (cheap here, but the catalog must be the verified, digest-pinned one on every
    device, as in every earlier curriculum); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, in this order, within the "Band shapes" table
  (a summary; the exact draws are clarify Q2's draw order, the single source of the draw order):
  1. **Shape:** the chamber count n is drawn from the band's range. Chamber k (1 … n − 1, in order) hangs inside a
     chamber drawn from the earlier chambers, in index order, that lie at depth 2 or less and hold fewer than 3
     chambers. The band fixes the turnable count m; the turnable gates are a Fisher–Yates prefix of length m of the
     gates 1 … n − 1, the rest pinned (both sorted). The source hue is drawn 0 … 11; per gate a filter width from the
     band's range, then (width above 0 only) a filter start 0 … 11; a gate of width 0 stores start 0.
  2. **Target (constructive and clash-free):** per gate in chamber order a shift 0 … 11 drawn from the shifts that
     leave the chamber dark or give it a hue other than its lit parent's and its earlier lit siblings'; so the hidden
     target never clashes, and a pinned gate's start is its target. The twin test (`CurriculumIdeas.firstTwin` over the
     turnable settings in the solver's entry order, the key what every inner chamber shows, computed as in clarify Q1)
     must find no twin (`twin`).
  3. **Targets:** the first target is a hue target on a lit inner chamber (none lit: `dark`); the others, up to the
     band's drawn target count, are drawn from the remaining lit chambers and, where the band allows dark targets, the
     dark ones; a lit chamber gets its hue, a dark one the dark target. Too few chambers: `crowded`.
  4. **Aimed repair** (the shared `CurriculumRepair.repaired`, at most 8 rounds): while another setting solves, the
     competitor is the first solving setting other than the target in the solver's entry order, found by the screen of
     clarify Q2 (a setting solves when the recipe's level built at it is refused with `startSolved`). A target is
     added at the first inner chamber, scanning chambers 1 … n − 1 in order from a drawn offset (wrapping), that has
     no target, is allowed by the band (a dark chamber only where dark targets are allowed) and shows something else
     under the competitor; its hue where lit at the target, dark where dark. No such chamber, or the band's largest
     target count reached: `ambiguous`. A missing certificate is the acceptance's `uncertified` (step 6), not the
     repair's.
  5. **Start:** a move count n′ is drawn from the band; the shared `CurriculumDraw.start` (64 tries) draws, per
     turnable gate, a shift offset in −6 … 6 taken modulo 12; the distance is the sum of the ring distances; a draw
     equal to the target or one that solves is skipped; none at distance n′: `noCandidate`.
  6. **Solve and accept:** the level is built (a refusal is `invalidLevel`), the solver runs from the start with its
     `defaultBudget`, and acceptance follows clarification 4.
  - **Rejected:** random targets without repair (most band-3 … 5 drafts have several solutions); drawing the hidden
    target freely and rejecting clashes (most deep vaults clash somewhere; the constructive draw costs nothing); an
    exhaustive search for the smallest separating target set (correct, but a search over chamber subsets per draft;
    the aimed repair reaches unique levels through the screen the compiler runs anyway).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (parents, source, filters, pinned gates, the hidden target, chamber targets,
    start, slack) with an idea tag and a note of at most 80 characters. Authored levels pass every check; a failing
    one refuses the whole compilation. Their concrete recipes are in the table below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.solutionCount == 1, targetMatches: witness.target == hidden target, moveCount: witness.moves.count,
    hasContrast: witness.contrast != nil)`; `largestBudget` 60; `replays` is `ColorVaultsReplay.verify` on the level
    rebudgeted to moves + slack (the flag kept). A move count other than the drawn n′ is rejected (`turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then the fingerprint of the
  level rebuilt with id "cv-key" and budget 60. Level ids
  are `cv-001` … `cv-100` (`CurriculumText.levelID(prefix: "cv", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the stored level's fingerprint and the target's `VaultSetting.line` (clarify
    Q5).
  - The geometry key is `CanonicalJSON.leastFingerprint` over 2 images, one per hue orientation (as drawn, and
    reflected), of the vault's canonical tree: hues taken relative to the source (so the source is not keyed), every
    chamber a node [pinned 0 or 1, target shift, filter start (0 for width 0), filter width, target (−1, 12 or a
    relative hue)] with its children sorted by their `CanonicalJSON.fingerprint` (clarify Q3). The start, budget,
    slack, id, idea and note are not keyed. Measured from the target, so two starts of one vault share the key.
  - **Rejected:** a fingerprint-only key (a hue-rotated, reflected copy with its siblings reordered has another
    fingerprint but the same key, SC-R03G1603-003); a key over the start (two starts of one vault would count as
    different levels).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  17898 … 17997) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "spectral constraint grid config" indices name nothing in the committed rules;
    they are provenance only. The archive's per-world caps on distinct controls (1, 1, 1, 2, 2, 2, 3, 3, 3, 4) are
    met by taking each band's turnable count at most the cap of its first world (1, 1, 2, 3, 3); the chosen counts
    1, 1, 2, 2, 3 stay at or below it. Its solver-depth caps (14 … 50 moves) are above every band's largest move count.
  - The manifest seed is the first-row seed `cbccb57a181b` read as the UInt64 0x0000cbccb57a181b; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q: Is anything lifted into VisualCore? → A: No (confirmed against the committed shared code, clarify Q1).
  - Every game-free step is already shared (see Reuse above), the twin search included; the API baseline does not
    change.
  - **Rejected:** a shared "observable chamber state" or "separating chamber" helper (what a chamber shows and which
    chamber separates two settings are game rules).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Five questions, each answered with the recommended option under the owner's standing delegation. The facts were read
from the committed code at commit f89d2c667: `CurriculumRepair.repaired(_:maxRounds:probe:repair:)` with
`CurriculumProbe.settled` and `.ambiguous(goal:solutions:)`; `CurriculumRejection(reason:)` with a free reason string;
`CurriculumDraw.start(target:sizes:halfWidths:moves:tries:random:distance:solves:)` (each index shifted and taken
modulo its size) and `competitor(goal:solutions:)`; `CurriculumIdeas.isTaught(_:band:introduction:)` and
`firstTwin(_:target:key:)`; `CurriculumBandFiller.fill` and `fillOne`, `CurriculumBandAssembly.assemble` and
`joinBands`, `CurriculumAcceptance.accept`, `CurriculumManifestCheck.validate`; `CurriculumDocument` with
`decodeCatalog(_:schema:as:build:digest:)` and `CurriculumStoreFailure`; `CurriculumText.catalogDigest`, `levelID`
and `resourceData`; `CanonicalJSON.fingerprint` (sorted keys, unescaped slashes, no LF) and `leastFingerprint`;
`SeededRandom.int(_:)` (inclusive ranges); `HueStep(wrapping:)`, `adding(_:)` and `isOnArc(from:width:)`;
`RingTurns.distance(from:to:count:)`; and of `ColorVaultsCore`: `ColorVaultsLevel` (`fingerprint`, the SHA-256 of
`canonicalData()` with its LF; `decode`; the initializer's last check `startSolved`, thrown exactly when
`ColorVaultsField.physicalJudge` solves the start), `VaultSetting.line`, `ColorVaultsField.hues`, `lit`,
`physicalJudge`, `gateID` and `control(_:id:)`, `VaultJudgement.canonicalText`, `ColorVaultsSolver.solve`,
`VaultWitness`, `ColorVaultsPuzzle.isBoard` and `ColorVaultsReplay.verify`. The model run (the lead scratchpad
`g1603/` scripts, rerun on the clarify date) reproduced every model number of this spec.

- Q: Must any shared piece be lifted into VisualCore? → A: No.
  - Every game-free step is committed: the repair loop, the probe answer, the free rejection reason (so `twin`,
    `dark`, `crowded` and `turnsMismatch` need no shared change), the start draw, the competitor pick, the band filler
    with `fillOne`, the band assembly with `joinBands`, the acceptance verdict, the idea gate, the twin search
    (`firstTwin`), the least fingerprint, the manifest check, the curriculum text and the catalog envelope with its
    decoder. Nothing is missing.
  - A draft's hues and light are needed before any level exists (a level needs a target and a start that does not
    solve), so the compiler computes them as the field does: chamber 0 shows `HueStep(wrapping: source)` and is lit;
    chamber k shows hue[parent].adding(shift k) and is lit when its parent is lit and its hue is not
    `isOnArc(from: HueStep(wrapping: filter start), width: filter width)`; the tests pin equality with
    `ColorVaultsField.hues` and `lit` on built levels. Whether a setting solves is always the field's own
    `physicalJudge`, read through the level initializer (clarify Q2).
  - The API baseline does not change (SC-R03G1603-008).
  - **Rejected:** a shared "observable chamber state" or "separating chamber" helper (what a chamber shows and which
    chamber separates two settings are game rules); a second judgement in the compiler (the solving test stays the
    field's).
- Q: How does the compiler draw a candidate, call the shared repair, and which rejection reasons does it report? →
  A: As the model's `compiler.py` does, with `SeededRandom.int(_:)` for every draw.
  - **Draw order:** n `int(chambers)`; for k = 1 … n − 1 the parent `open[int(0 … count − 1)]`, open the earlier
    chambers in index order with depth (parent steps to chamber 0) at most 2 and fewer than 3 inner chambers; the
    turnable gates as a Fisher–Yates prefix of length m of the list [1 … n − 1] (position i swapped with
    `int(i … n − 2)`), both lists then sorted; the source `int(0 … 11)`; per gate k in order its width `int(widths)`
    then, for a width above 0 only, its filter start `int(0 … 11)`; per gate k in order its target shift
    `allowed[int(0 … count − 1)]` over the clash-free shifts 0 … 11 ascending (clarification 2 step 2); the twin test
    (no draw); the first target `lit[int(0 … count − 1)]` over the lit inner chambers ascending (none: `dark`); the
    pool of the other lit chambers and, where the band allows, the dark ones, ascending (fewer than the drawn count − 1:
    `crowded`), then per further target `pool.remove(at: int(0 … count − 1))`; the repair offset `int(0 … n − 2)`
    (drawn once; every repair round scans chamber 1 + (offset + j) mod (n − 1) for j = 0 … n − 2);
    after the repair n′ `int(moves)`; then `CurriculumDraw.start` (target the turnable target shifts, sizes 12, half
    widths 6, moves n′ … n′, 64 tries; distance the sum of `RingTurns.distance(from:to:count: 12)`; a draw solves when
    the level built at it is refused with `startSolved`); nil: `noCandidate`. The pinned gates keep their target.
  - **Twin test:** `CurriculumIdeas.firstTwin` over the turnable settings in the solver's entry order (the first
    turnable gate outermost, the last innermost, shifts 0 … 11 ascending; pinned gates at their target), the key per
    inner chamber its hue's raw value where lit and 12 where dark (clarify Q1); a twin: `twin`.
  - **Probe** (`CurriculumRepair.repaired`, `maxRounds` 8): the recipe's level (id "cv-key", budget 60) built at the
    hidden target must be refused with `startSolved` (built: `targetFails`; another refusal: `invalidLevel`); then a
    screen walks the turnable settings in the solver's entry order, the target skipped, and a setting solves exactly
    when that level built at it is refused with `startSolved`. None: `settled`; the first: `ambiguous(goal:
    solutions:)` with the target's shifts as goal and that setting's shifts as the only solution. The screen only
    steers the repair (the model's `screen`, at most 1,728 settings); acceptance rests on the solver's count and
    certificate.
  - **Repair:** clarification 2 step 4 against the competitor; nil (no chamber, or the band's largest target count
    reached) and spent rounds give the shared `ambiguous`.
  - **Reasons**, in the order they can arise: `twin`, `dark`, `crowded`, then the repair's (`targetFails`,
    `invalidLevel`, `ambiguous`), `noCandidate`, `invalidLevel` (the level at the drawn start, or a thrown
    `VaultSolverError`), `targetFails` (`physicalJudge` of the target, before the solve), the shared acceptance
    verdicts (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`,
    `overBudget`, `noContrast`, `unverified`), `turnsMismatch`, `untaught`, `duplicate`. Every refusal of a manifest,
    band or stored catalog is a `VaultCurriculumError` with reason code `r3-g16.curriculum` (cases `manifest`,
    `shape`, `recipe`, `exhausted(band:level:rejections:)`, `schema`, `digest`, `resource`), as
    `OrchardCurriculumError` does.
  - **Rejected:** probing with the solver (its level needs a start that does not solve, which is drawn only after the
    repair, and a separate count beside the acceptance solve could disagree with it); drawing the targets before the
    twin test (the model rejects a twin before any target draw, so a twin draft spends no target draws).
- Q: How are the geometry key and the duplicate fingerprint formed? → A: The key is `CanonicalJSON.leastFingerprint`
  over 2 images, as drawn and hue-reflected, each a tree of nodes {"gate": [pinned 0 or 1, target shift, filter start
  (0 for width 0), filter width, target (−1, 12 or a hue)], "inner": the child nodes} rooted at chamber 0 ([0, 0, 0,
  0, −1]), every hue relative to the source.
  - As drawn: a filter start a gives a − source and a hue target t gives t − source (mod 12). Reflected: the shift δ
    gives −δ, the filter start a of width w gives −(a − source) − w + 1 and a hue target t gives −(t − source) (mod 12);
    dark and none stay 12 and −1. A gate of width 0 keys filter start 0 in both images, after the transform (clear glass
    has no arc to move). `leastFingerprint` returns `String?` (nil only for no images); with 2 images `geometryKey`
    unwraps it with `?? CanonicalJSON.fingerprint(image 0)`, as Interference Orchard's. A node's children are sorted
    ascending by their `CanonicalJSON.fingerprint`, which removes the sibling order. The start, budget, slack, id, idea
    and note are not keyed.
  - The duplicate check compares the key and the fingerprint of the level rebuilt with id "cv-key" and budget 60
    (`ColorVaultsLevel.fingerprint`), as the model's `keyfp` does; the final fingerprints differ by id alone. Each
    band's seen set starts with its authored keys and fingerprints; `joinBands` refuses a key repeated across bands.
    The model's one seen set over the whole catalog rejected 2 candidates as `duplicate`, both in band 1.
  - The model's key values are not the Swift ones (the model hashes its own text plus an LF and sorts siblings by
    their text); only the equalities carry over: 100 distinct keys, and authored 6 with its four copies one key.
  - **Rejected:** keying absolute hues (a hue rotation would pass); keying chamber indices (a relabelled vault would
    pass); keying the start (two starts of one vault would count as different levels).
- Q: Which stored format, and which refusals? → A: The R03-G15-03 layout with Color Vaults names: the resource
  `ColorVaultsCurriculum.json` of `ColorVaultsCore` (`resourceName` "ColorVaultsCurriculum", read through
  `CurriculumText.resourceData`), a `CurriculumDocument` of schema 1 encoded with `CanonicalJSON.encoder` plus one
  LF; document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits).
  - An entry holds `attempt`, `authored`, `band`, `contrast` ({reason, turn}: the turn as the row [gate id,
    direction] with the gate id of `ColorVaultsField.gateID` "g<k>" and direction +1 or −1, the reason the judgement's
    `canonicalText`), `idea` and `note` (absent when nil), `index`, `level` (the level's canonical JSON object as a
    `StoredJSONValue`), `moveCount`, `palette`, `repairs`, `slot`, `solutionCount`, `target` ({"shifts": […]}),
    `tier`, `turns` (rows [gate id, direction]), `variety`, `work` and `world`. The changed entries are recomputed;
    no certificate is stored.
  - Decode order (`decodeCatalog`): unreadable bytes or a missing schema → `resource`; schema other than 1 →
    `schema(n)`; a missing or mistyped field or a noncanonical seed → `resource`; then per entry a level that
    `ColorVaultsLevel.decode` refuses, an unknown idea, a row that does not name a turnable gate
    (`ColorVaultsField.control(_:id:)` on a gate not pinned) with direction ±1, a move count other than the rows'
    count, a target that is not a board (`ColorVaultsPuzzle(level:).isBoard(_:)`), a contrast whose reason is not the
    `canonicalText` of the failing `physicalJudge` of the turned target, a witness that `ColorVaultsReplay.verify`
    refuses (counterexample 2's budget; counterexample 3's flag), a slot outside 0 ..< 20, a negative attempt or
    repair count, a world other than index / 10 + 1 or a tier other than the world → `resource`; added to that
    layout, an entry count other than 100 or an entry whose index is not its position or whose band (0-based) is not
    index / 20 → `resource`; a stored digest that differs from the recomputed one → `digest`.
  - Not re-derived at load: `palette`, `variety`, `work`, `solutionCount`, `attempt` and `repairs` beyond the range
    checks above; the host tests' byte equality of the resource with a fresh compile covers them (FR-R03G1603-010).
  - **Rejected:** storing the certificate (the tests recompute it); storing only the recipes (the app would solve at
    launch to show a hint); trusting the entry count to the tests alone (a short catalog with a matching digest would
    load).
- Q: What feeds the digest, and how is it pinned? → A: `CurriculumText.catalogDigest` over the id "color-vaults" and
  per entry "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level (id cv-NNN, the drawn
  start, budget moves + slack) and the target's `VaultSetting.line` (the shifts of gates 1 … n − 1, pinned ones
  included, joined by ",").
  - The model predicts the 10 authored lines, which hold no draw: cv-001's begins fe5eb271c82c0a18254a and ends
    " 3 3", cv-082's ends " 14 10,7,3,5,7,2,11,11,6,6". It cannot predict a generated line or the catalog digest (its
    own, b2004ea34f06f7b6f0d66ed2741d82f2ed783704cfd6cd6228546dbf0752c7bc, comes from Python's generator).
  - RECORD rule: the digest pin reads "RECORD" until the `resource-write` run writes the resource and two host runs
    agree on its digest; while it reads "RECORD" the test prints `PROBE curriculum-digest <value>` and does not fail;
    the lead pins it before the simulator runs, and the gate is not sealed with a "RECORD" pin.
  - **Rejected:** pinning the model's digest (other draws); a digest over the stored bytes (the variety's JSON
    numbers would enter it).

### Authored recipes (proposal; found on the exact model)

Found by drawing with the band's generator from the manifest seed (one Python generator for all ten, in this order)
and keeping the first accepted level that teaches the idea, preferring one that needed no repair (`authored.json`
beside the probe). Parents, target, start are listed for chambers 1 … n − 1 (chamber 0 is the outer vault: parent −1,
shift 0). Filters are start/width per gate; targets k:h<hue> (a hue) or k:x (dark). Budget = moves + the band's slack.
Each solves uniquely in the stated moves with a certificate and a contrast (its first turn and judgement); its ideas are
the band's and earlier ones only. The recipes are the levels after the model's repair rounds, so the compiler's
authored check runs 0 rounds.

| # | Idea | Parents | Source | Filters | Pinned | Target | Targets | Start | Moves | Budget | Contrast |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | hue | [0] | 3 | 11/3 | — | [3] | 1:h6 | [0] | 3 | 7 | g1+1 `unmatched:1::` |
| 2 | wrap | [0] | 8 | 5/2 | — | [3] | 1:h11 | [11] | 4 | 8 | g1+1 `unmatched:1::` |
| 3 | nest | [0, 1, 1, 3] | 5 | 0/0, 0/2, 0/0, 3/2 | 2, 3, 4 | [4, 6, 7, 2] | 1:h9, 3:h4 | [9, 6, 7, 2] | 5 | 9 | g1+1 `unmatched:1,3::` |
| 4 | pinned | [0, 0] | 9 | 0/0, 5/3 | 2 | [1, 11] | 1:h10, 2:h8 | [6, 11] | 5 | 9 | g1+1 `unmatched:1::` |
| 5 | pair | [0, 0, 1, 1] | 8 | 3/3, 10/3, 0/0, 10/4 | 2, 4 | [10, 1, 9, 11] | 1:h6, 3:h3 | [3, 1, 1, 11] | 9 | 12 | g1+1 `unmatched:1,3::` |
| 6 | shade | [0, 0, 0] | 5 | 10/3, 11/3, 0/1 | 2 | [4, 8, 7] | 1:h9, 3:x | [2, 8, 1] | 8 | 11 | g1+1 `unmatched:1::` |
| 7 | clash | [0, 0, 2, 1] | 7 | 0/0, 2/4, 8/3, 6/1 | 2, 3 | [10, 11, 9, 3] | 1:h5, 2:h6, 4:h8 | [4, 11, 9, 10] | 11 | 14 | g1+1 `unmatched:1,4::1-2` |
| 8 | leak | [0, 0, 0, 1, 4] | 5 | 4/4, 2/1, 10/4, 2/1, 6/2 | 3, 4, 5 | [5, 1, 6, 11, 10] | 2:h6, 4:h9, 5:x | [3, 7, 6, 11, 10] | 8 | 11 | g1+1 `unmatched:4:5:` |
| 9 | trio | [0, 1, 2, 1, 4, 4, 0, 4] | 3 | 0/0, 3/4, 3/4, 11/1, 1/5, 2/5, 0/0, 2/1 | 2, 3, 4, 5, 8 | [4, 9, 9, 11, 11, 4, 10, 8] | 3:x, 4:h6, 6:h10, 7:h1 | [10, 9, 9, 11, 11, 3, 5, 8] | 12 | 14 | g1+1 `unmatched:4,6::` |
| 10 | crowd | [0, 0, 0, 1, 1, 4, 3, 7, 2, 4] | 0 | 3/2, 8/6, 0/0, 3/6, 2/3, 0/4, 0/1, 4/1, 4/4, 8/3 | 2, 3, 4, 5, 6, 9, 10 | [10, 7, 3, 5, 7, 2, 11, 11, 6, 6] | 3:h3, 5:h5, 6:x, 7:h2, 8:h1, 9:h1 | [6, 7, 3, 5, 7, 2, 5, 3, 6, 6] | 14 | 16 | g1+1 `unmatched:5::` |

Notes (at most 80 characters each):

1. "Turn the gate until its chamber shows the marked hue."
2. "Shifts wrap: turning past 11 comes back to 0."
3. "A gate recolours every chamber nested behind it."
4. "A pinned gate cannot be turned; work around its colour."
5. "Two free gates: the inner chamber adds both shifts."
6. "A filter can darken a chamber; a dark mark must stay dark."
7. "Neighbouring lit chambers may never share a hue."
8. "Light that reaches a dark mark is light in the wrong place."
9. "Three free gates, one vault."
10. "A crowded vault: every marked chamber must be just right."

- Authored 7's contrast clashes chambers 1 and 2 and authored 8's leaks light into the dark chamber 5, so each
  contrast idea is shown by the band that introduces it. The tests rebuild all 10 and require these moves, unique
  solutions, contrasts and ideas.
- Each witness turns gate by gate in chamber order (for example authored 7: g1 +1 six times, then g4 +1 five times).
- Authored 10 needed 3,021 draws and 2 repair rounds before a draft reached 6 targets; it is written as repaired.
- **Rejected:** hand-written recipes not checked on a model (a fair-looking vault is ambiguous in most larger drafts).

## Product meaning

A player of Color Vaults meets 100 vaults in a fixed order. Each vault is a nest of glass chambers inside one outer
vault that holds a source light of one hue; every inner chamber is entered through a gate whose glass shifts the hue
by some steps of a twelve-step ring and whose filter swallows a band of hues, darkening the chamber and everything
inside it. The player turns the free gates until every marked chamber shows its hue (or stays dark, where marked dark)
and no two lit chambers that share a wall show the same hue. The first vaults teach one idea at a time: one gate and
one mark, a turn past zero; a gate that recolours the chambers inside it, a gate that cannot turn; two free gates, a
chamber that must stay dark; a clash between neighbours, light leaking into a dark chamber; three free gates, a
crowded vault. Every vault solves within its move budget, has exactly one solving setting, and differs from every
other vault even when its hues are rotated or mirrored or its chambers listed in another order. The same catalog
appears on every device because it is compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 vaults (Priority: P1)

The player opens Color Vaults and finds 100 vaults in 5 bands of 20, from one chamber and one gate to twelve chambers
with three free gates. Each vault solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `ColorVaultsReplay.verify` and its turns
   are played through the public play followed by a commit, **Then** both give `solved` and the turns are at most the
   level's budget.

---

### User Story 2 - The same catalog everywhere (Priority: P1)

The catalog is a pure function of the manifest (id, seed, bands) and the authored levels. Compiling twice, or on
another platform, gives the same bytes and the same digest.

**Why this priority**: progress, hints and replays refer to levels by index and fingerprint.

**Independent Test**: compile twice and compare the digest with a pinned constant on the host and both simulators.

**Acceptance Scenarios**:

1. **Given** the stored catalog, **When** it is loaded on the host, iOS 27.2 and iOS 26.5, **Then** its digest equals
   the pinned value on all three.
2. **Given** the manifest with a different seed, **When** band 1 is compiled, **Then** at least one of its 18
   generated levels differs and its 2 authored levels are identical.

---

### User Story 3 - Each vault is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its turnable gates, proven by the solver's
refutation certificate and re-checked from the level alone; the target is reachable from the start in the stated
number of turns; a contrasting wrong turn that the field judges; and a move count within its band's range. No two
levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial vault breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`ColorVaultsReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`, `unsolvable`
   or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored vaults written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated vaults fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated vaults alone would introduce ideas at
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
   `r3-g16.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** an authored recipe whose hidden target has a twin (counterexample 1), **When** compiled, **Then** it is
   refused (`twin`) before its level is solved.

---

### Edge Cases

- **A candidate whose start already solves:** refused by the level (`startSolved`) and counted as `invalidLevel`;
  the start draw skips such draws first.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted (it cannot
  occur in practice: a legal level needs at most 22,621 nodes against 4,000,000).
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **A twin draft** (a turnable gate behind a dark parent, or whose own chamber is dark on a filter arc of width 2 or
  more; counterexample 1): no target separates the twins; rejected as `twin` before any target is drawn.
- **No lit inner chamber at the hidden target:** no first hue target can be drawn; rejected as `dark`.
- **Too few lit (and, where allowed, dark) chambers for the drawn targets:** rejected as `crowded`.
- **A candidate with more than one solving setting after the repair rounds** (the band's largest target count
  reached, or the only separating chamber dark where dark targets are not allowed): rejected as `ambiguous`.
- **A candidate whose certificate would exceed 32,768 entries:** cannot occur (at most 20,736 settings in any level,
  1,728 in the catalog's shapes); `uncertified` stays a guarded reason, and uniqueness is never accepted without a
  certificate.
- **A candidate whose move count differs from the drawn n′:** rejected as `turnsMismatch`; one outside the band's
  range as `outOfBand`; one whose moves plus the band's slack exceed 60 as `overBudget` (cannot occur with the
  standard shapes: at most 16 + 2).
- **A candidate equal to an earlier level (geometry key, or fingerprint of its "cv-key" level at budget 60: hue
  rotation, hue reflection and chamber order included):** rejected as `duplicate`; a key repeated across bands fails
  the compilation through `joinBands` (clarify Q3).
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (with one solution, every turn from the target unsolves,
  and every turn of a turnable gate is legal, so this cannot occur for a unique level).
- **A candidate whose hidden target does not solve:** `targetFails`; `unverified` when the witness does not replay.
- **A start offset that crosses shift 0:** the ring distance counts the shorter way; the start draw keeps offsets in
  −6 … 6, so the drawn distance is the ring distance; at distance 6 the witness turns +1 (the shared ring plan).
- **A witness that needs more turns than its level's budget** (counterexample 2): the play refuses the turn past the
  budget, `ColorVaultsReplay.verify` is false, and a stored entry carrying such a level is refused.
- **A level marked `certifiedImpossible` that the solver solves** (counterexample 3): its commit ends `impossible`,
  the witness does not replay, and it is rejected as `unverified`; the compiler never sets the flag.
- **A filter of width 0:** clear glass; its start is stored as 0 by the generator and keyed as 0.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **A stored catalog with another schema, entry count or digest:** refused (`schema(n)`, `resource`, `digest`;
  clarify Q4); the app never loads a partial or tampered catalog.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 24 with
  their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1603-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1603-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1603-003**: Each band MUST state its shape: chamber range, turnable count, filter-width range, drawn and
  largest target counts, whether dark targets are allowed, the ideas it allows, move range and budget slack, as in
  the band table and the rules of clarification 2.
- **FR-R03G1603-004**: A generated level MUST be built from a hidden target setting: a drawn tree within the level
  rules, a clash-free target drawn gate by gate, no twin, targets on lit (and allowed dark) chambers, the aimed repair
  while another setting solves, and a start at a drawn move count in the band's range.
- **FR-R03G1603-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G16-02 solver returns `solved` within its work budget, with the hidden target as its target,
  moves equal to the drawn count, in the band's range and at most the level's budget, a contrast, and a stored witness
  that `ColorVaultsReplay.verify` accepts.
- **FR-R03G1603-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `ColorVaultsReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force MUST agree on every level: the brute force is
  `VaultSolverFixtures.brute`, which judges every setting (at most 12³ = 1,728) with the independent plain judgement
  `VaultFixtures.plainJudge` and must find exactly one solving setting, equal to the solver's target, which the public
  `ColorVaultsField.physicalJudge` also judges `solved`; `certify` (a `PuzzleLevel` with uniqueness `.goal` and
  `FairnessBudget(maxLength: 24)`) must be `.valid` with one solved state and a shortest length equal to the solver's
  move count.
- **FR-R03G1603-007**: No two catalog levels MAY share a geometry key or the fingerprint of their level rebuilt with
  id "cv-key" and budget 60 (clarification 5, clarify Q3).
- **FR-R03G1603-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1603-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1603-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that host tests recompile byte for byte (each band in one test case, and one generated slot
  per band through `CurriculumBandFiller.fillOne` from the stored earlier slots); the app loads only a resource whose
  schema, entries and digest check (resource `ColorVaultsCurriculum.json`, the fields and refusals of clarify Q4).
- **FR-R03G1603-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1603-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`VaultCurriculumError`, `r3-g16.curriculum`) naming the first bad value, through the shared
  `CurriculumManifestCheck`. Band assembly MUST use the shared `CurriculumBandAssembly` (`joinBands`) and
  `CurriculumBandFiller` (`fill`, `fillOne`), the repair the shared `CurriculumRepair`, the start draw and competitor
  pick the shared `CurriculumDraw`, the idea gate the shared `CurriculumIdeas.isTaught`, the twin test the shared
  `CurriculumIdeas.firstTwin`, the key the shared `CanonicalJSON.leastFingerprint`, the text helpers the shared
  `CurriculumText` and the envelope the shared `CurriculumDocument` with `decodeCatalog`. The R03-G16-01 and
  R03-G16-02 code keeps its behaviour; new game code goes into new files of `ColorVaultsCore`.

### Band shapes (the planning probe may only narrow them)

Every level keeps the ranges of R03-G16-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
"Targets" is the drawn count; the repair may add targets up to "Most". "Dark" says whether dark targets may be drawn
or added. Pinned = chambers − 1 − turnable. "Space" is 12^turnable.

| Band | Name | Chambers | Turnable | Pinned | Widths | Targets | Most | Dark | Moves | Slack | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 2 | 1 | 0 | 0–3 | 1 | 1 | no | 2–5 | 4 | 12 | hue, wrap |
| 2 | nested-glass | 3–5 | 1 | 1–3 | 0–3 | 2 | 4 | no | 3–6 | 4 | 12 | + nest, pinned |
| 3 | twin-gates | 4–7 | 2 | 1–4 | 0–4 | 2 | 5 | yes | 5–9 | 3 | 144 | + pair, shade |
| 4 | clash-vaults | 5–9 | 2 | 2–6 | 0–5 | 3 | 6 | yes | 7–12 | 3 | 144 | + clash, leak |
| 5 | grand-vault | 7–12 | 3 | 3–8 | 0–6 | 4 | 8 | yes | 10–16 | 2 | 1,728 | + trio, crowd |

Grounding (specify-time probe on the exact model, Python's generator seeded from 0xc716 ^ band, 40 acceptances per
band in bands 1 … 4 and 20 in band 5, before duplicates were checked; band 5 first allowed 10 targets, of which the
accepted levels used at most 7, so its largest count is narrowed to 8; planning repeats it on the Swift compiler):

| Band | Attempts per accepted level | Main rejections | Moves med/min/max | Repair rounds | Targets after repair |
|---|---|---|---|---|---|
| 1 | 1.2 | twin 5, untaught 5 | 4/2/5 | 0: 40 | 1: 40 |
| 2 | 1.5 | untaught 9, twin 7, crowded 3 | 5/3/6 | 0: 32, 1: 8 | 2: 32, 3: 8 |
| 3 | 1.9 | twin 28, untaught 10 | 7/5/9 | 0: 10, 1: 28, 2: 2 | 2: 10, 3: 28, 4: 2 |
| 4 | 2.7 | twin 61, noCandidate 7, untaught 1 | 10/7/12 | 0: 14, 1: 20, 2: 6 | 3: 14, 4: 20, 5: 6 |
| 5 | 5.2 | twin 81, noCandidate 3 | 12/10/16 | 0: 5, 1: 10, 2: 4, 3: 1 | 4: 5, 5: 10, 6: 4, 7: 1 |

`twin` is the cost of deep vaults with wide filters: a turnable gate behind a dark chamber or itself dark on a wide
arc (counterexample 1). The `untaught` rejections were contrast clashes in bands 1 … 3 (5, 9 and 8), leaks in band 3
(3) and one 6-target band-4 level (`crowd`). Every twin is caught by the twin test before any target is drawn;
`ambiguous`, `targetFails`, `turnsMismatch`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `invalidLevel`,
`undecided` and `uncertified` never occurred. Solver work was 13, 25 or 37 nodes (1 + 12 · turnable) on every
accepted level and the certificate 12, 23 or 34 entries, far inside the 4,000,000 budget and the 32,768 limit; a
whole band compiles in under a second on the model. The medians rise strictly (4, 5, 7, 10, 12); 5 of the 40 band-4
levels have a clashing contrast and 2 a leaking one. The probe's draw order is a proposal; the Swift compiler's own
draws and attempt counts are measured at planning and recorded in research §Tuning.

A full model compilation (`catalog.py`: the 10 authored recipes first, then 18 generated levels per band with one seen
set of keys and fingerprints) filled every band: 26, 33, 35, 34 and 89 attempts; rejections twin 114, untaught 9,
duplicate 2 (band 1, whose single-chamber vaults have the fewest keys), crowded 1, noCandidate 1; 100 distinct keys
and 100 distinct fingerprints; generated medians 3.5, 4.5, 7, 10.5 and 13; every entry re-checked against the level
rules and re-solved (`validate.py`: 100 of 100). Its digest is the model's own (Python draws), not the catalog's.

### Ideas

Two authored levels open each band: band 1 `hue`, `wrap`; band 2 `nest`, `pinned`; band 3 `pair`, `shade`; band 4
`clash`, `leak`; band 5 `trio`, `crowd`. Idea use: `hue` by every level; `wrap` by a witness turn from shift 11 by +1
or from shift 0 by −1 (replayed from the level's start); `nest` by a target on a chamber nested strictly inside the
chamber of a turnable gate; `pinned` by a pinned gate; `pair` by 2 or more turnable gates; `shade` by a dark target;
`clash` by a contrast whose judgement lists a clashing wall; `leak` by a contrast whose judgement lists a leaking dark
target; `trio` by 3 turnable gates; `crowd` by 6 or more targets. An idea is introduced at the first level of the band
whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together). Bands are numbered
1 … 5 in prose; every band index in code, the stored `band` field and the introduction indices are 0 … 4 (band 1 is
index 0). Every idea a band's
shape can produce is introduced by that band's authored levels or earlier ones, except the two contrast ideas (a
clash from band 1, a leak from band 3) and `crowd` (band 4 can reach 6 targets after repairs), which are rejected as
`untaught` before their band.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "color-vaults"), `seed` (UInt64; the standard manifest uses
  0x0000cbccb57a181b), `shapes` (5 entries), `authored` (10 recipes).
- **Band:** the fields of `VaultBandShape` (contracts/curriculum.md): `name`, `chambers`, `turnable`, `widths`,
  `targets`, `mostTargets`, `dark`, `moves` (a range within 1 … 24), `slack` (0 … 10), `ideas` and `attempts`
  (1 … 10,000); the values are the table above. The level count per band (20) and the authored count per band (2)
  are manifest constants (`perBand`, `authoredPerBand`), not band fields.
- **Authored level:** a fixed recipe (parents, source, filter starts and widths, pinned gates, hidden target shifts,
  chamber targets, start shifts, slack), an `idea` tag and a `note`.
- **Catalog entry** (clarify Q4): `attempt`, `authored`, `band`, `contrast` ({reason, turn}), `idea` and `note`
  (authored levels), `index`, `level` (canonical JSON object), `moveCount`, `palette`, `repairs`, `slot`,
  `solutionCount`, `target` ({"shifts": […]}), `tier`, `turns` (rows [gate id, direction]), `variety`, `work`,
  `world`; the changed entries are recomputed and no certificate is stored.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level whose hidden target has a twin (the same thing shown in every inner chamber by another setting);
- a level whose hidden target clashes, leaves a hue target astray or leaks light into a dark target;
- two levels with the same "cv-key" fingerprint or geometry key (hue rotation, hue reflection and chamber order
  included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test case runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Compile cost.** The largest catalog level has 1,728 settings (at most 1,885 nodes without pruning); the model's
  solves took 13, 25 or 37 nodes and the twin test and the screen walk at most 1,728 settings per draft, so the whole
  catalog compiles in well under a second on the model. Unlike R03-G15-03 (122,357 nodes per band-5 solve), no band
  needs a per-slot split for time; planning measures the Swift compile and splits only if a case nears 30 s.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).
- **No ads, privacy, licensing, paid content.** No advertising, analytics or identifiers; the app reads only the
  bundled resource and stores or sends nothing. Every level is generated by this code from a fixed seed or written
  as a recipe found and checked on the lead's model; no external, copied or purchased puzzle content. R03-G16 is
  premium through the shared purchase controller; this feature adds no purchase path or gate.

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** chamber, filter-width, target and most-target ranges, turnable count, dark flag, allowed ideas,
  move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, seed, entries, rejection totals, digest; stored as schema 1 (clarify Q4).
- **Catalog entry:** index, band, world, tier, level, target, turns, move count, solution count, work, contrast,
  repair rounds, slot, attempt, idea and note, palette, variety.
- **Curriculum error:** `VaultCurriculumError` (`manifest`, `shape`, `recipe`, `exhausted`, `schema`, `digest`,
  `resource`), reason code `r3-g16.curriculum`.

## Success Criteria *(mandatory)*

- **SC-R03G1603-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1603-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and the brute force of FR-R03G1603-006 (`VaultSolverFixtures.brute` with the
  plain judgement, `physicalJudge` solving the target) agree on all 100 levels.
- **SC-R03G1603-003**: 0 duplicate "cv-key" fingerprints and 0 duplicate geometry keys among the 100 levels; a
  hue-rotated copy, a hue-reflected copy, a copy with its chambers relabelled and a copy with all three of a catalog
  level are each refused as duplicates (model: authored 6 and its four copies have five fingerprints, one key, one
  solution each and 8 moves each). Tests: the `geometryKey` and "cv-key" `fingerprint` equalities directly, and
  `checkAuthored` with a seen set holding authored 6's keys (`seenKeys(of:)`) refuses the hue-rotated and
  hue-reflected copies `duplicate`; the relabelled and all-three copies put the eight turns on other gates, teach
  another idea set and stop at the idea gate, which comes first (`untaught`), while their geometry key is held
  (implement round 1, host run of 2026-12-25).
- **SC-R03G1603-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1603-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1603-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1603-007**: At least 6 invalid inputs are refused with `r3-g16.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G1603-008**: The host and simulator tests pass; the CI job runs them; the API baseline does not change; the
  reference regression passes 7 of 7.

### Model predictions (for the tests; the Swift values are the evidence)

- Authored recipes 1 … 10: the moves, budgets and contrasts of the table above; solution count 1; solver work 13, 13,
  13, 13, 25, 25, 25, 25, 37, 37 and certificates 12, 12, 12, 12, 23, 23, 23, 23, 34, 34 entries.
- Every generated level: work 1 + 12 · turnable and a certificate of 1 + 11 · turnable entries (model, 90 of 90).
- The catalog digest: unknown until the Swift compiler runs. The model cannot compute it (Python's generator stands
  in for `SeededRandom`, and the Swift seeds come from `SeedDerivation`); the first `resource-write` run of the Swift
  compiler produces it, the curriculum tests pin it by the RECORD rule of clarify Q5, and the gate record cites it, as
  R03-G15-03 did. The 10 authored digest lines hold no draw, so the model predicts them (clarify Q5).
- Level fingerprints: the model's canonical encoding gives the pinned Swift fingerprints of the committed fixtures
  (for example `r03-g16-fx-small` f3d2fc99…), so the tests may compare authored-level fingerprints with the model's.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `ColorVaultsReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature, so UX clarity, accessibility and GLSL3 portability do not arise here (no
  view, no shader). R03-G16-04 and R03-G16-05 render levels and own the GLSL checks; later features show the
  catalog, teaching notes and progress and own their UX and accessibility checks.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 32,768 entries; at most 8 repair rounds; at most 1,728 settings per catalog level (20,736 for any level);
  levels within the ranges of R03-G16-01 (2 … 12 chambers, depth at most 3, at most 3 chambers in one, 1 … 4
  turnable gates, shifts and hues 0 … 11, filter widths 0 … 6, targets −1 … 12, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25; `cx.py`); the compiler tests reproduce
them with the Swift solver. All three are committed R03-G16-02 test levels.

1. **A twin no target can rescue (several solutions).** The committed fixture `r03-g16-cx-still` (2 chambers, source
   0, gate 1 turnable with filter start 0 and width 6, a dark target on chamber 1, start shift 10, budget 8) solves at
   the 6 shifts 0 … 5, every one leaving chamber 1 dark; the solver returns `solved` with solution count 6, the
   cheapest target shift 0 two turns away (g1 +1, g1 +1, crossing 11 → 0), work 13, a certificate of 12 entries and
   the contrast g1 −1 `unmatched::1:`. As a recipe with hidden target shift 3, `CurriculumIdeas.firstTwin` returns
   shift 0, so it is refused as `twin` before its level is solved; were it solved, the screen's competitor is shift
   0, the repair finds no chamber (chamber 1 already carries the only target) and the acceptance verdict is
   `ambiguous`. The width-2 variant (filter width 2, hidden target 1) has exactly 2 solving settings (shifts 0 and 1),
   twin 0 and the same refusals.
2. **A witness out of reach of its budget.** The committed fixture `r03-g16-deep` (4 chambers in a chain, source 5,
   gates 1 and 3 turnable, gate 2 pinned at 11, hue targets 6 on chamber 2 and 8 on chamber 3, start shifts
   [11, 11, 8], budget 8) has one solving setting, shifts [2, 11, 2], reached by 9 turns (g1 +1 three times, then g3 +1
   six times), work 25, certificate 23 entries, contrast g1 +1 `unmatched:2,3::`. Its witness does not replay at the
   stored budget 8 (the play refuses the ninth turn, `budgetExhausted`), so a stored catalog entry carrying this level
   is refused by the decoder (`resource`) and the acceptance at budget 8 is `unverified`. The compiler itself stores
   budget = moves + slack: with band 3's moves 5 … 9 and slack 3 the same vault is accepted at budget 12, and with band
   1's moves 2 … 5 it is `outOfBand`.
3. **A flagged-impossible vault that solves.** The committed fixture `r03-g16-cx-flag` (the data of
   `r03-g16-cx-shade` marked `certifiedImpossible`: 5 chambers, source 0, gate 1 turnable, gates 2, 3 and 4 pinned,
   a hue target 11 on chamber 3 and a dark target on chamber 4, start judged `unmatched:3::`, budget 6) is solved by
   the solver: solution count 1, target shift 2 for gate 1, 5 turns g1 −1, work 13, certificate 12, contrast
   g1 +1 `unmatched:3::`, `contradictsFlag` true. Every check of the shared verdict passes until the replay: the
   commit ends `impossible`, so `ColorVaultsReplay.verify` is false and the candidate is rejected as `unverified`
   (the same level without the flag is accepted). The compiler never sets the flag, and the decoder refuses a stored
   flagged level for the same reason.

## Rejection as a duplicate

The feature is rejected if `ColorVaultsCore` already holds a level catalog or compiler. It does not: `Core/` holds
Field, Level, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for `ColorVaultsCore`
(checked 2026-12-25). This feature never adds a second solver, a second judgement, a second acceptance verdict or a
second catalog format beside R03-F07's records, and uses the shared band assembly, filler, repair, manifest check,
draw, idea gate, twin search, key, curriculum text and envelope instead of copies.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The API baseline is unchanged (`check_public_api.py`).
- The reference regression in two chunks passes.
- A hosted CI run of the resource commit passes (the new resource and the compilation time).
- The gate is sealed and recorded.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), independent replay
  proof (certificate re-check, brute force and `certify` on all 100 levels, witness replay), source hash (the commit
  each check ran on, the pinned catalog digest) and simulator xcresult (iOS 27.2, 26.5). The final render screenshot
  belongs to R03-G16-04/05 and signed device samples to the device campaign after ImplementationLock-100; no figure
  here is a device measurement, and no box is ticked on a Markdown checkbox alone.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsCompiler.swift`: band shapes, the seeded generator, the
  clash-free target draw, the twin test, target placement, the repair call, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsCurriculum.swift`: the manifest and the catalog with its
  digest; `ColorVaultsCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/ColorVaults/Core/Resources/ColorVaultsCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsCompilerTests.swift`,
  `ColorVaultsCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `ColorVaultsCore`).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, attempts and compile time per band on the Swift compiler and may
  narrow the ranges (never widen them).
- Four turnable gates (allowed by R03-G16-01) are not used by the catalog: band 5 keeps the archive's first-world cap
  of 3 controls (clarification 6). A later backlog band may use 4.
- In 85 of the 100 model levels every turnable gate's own chamber carries a target; in the other 15 one or two gates
  are fixed only through targets on chambers nested inside them (16 such gates). The bands do not force either kind
  (proposal; the scene and teaching features may ask for more of the second kind later).
- The math foundation's "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12" is the committed hue ring
  of R03-G16-01 (`HueStep.adding`), and its "secondary glyph code" is `HueGlyph`, which plays no part in the
  curriculum. "Constraint propagation + backtracking with uniqueness proof" is the R03-G16-02 solver with its
  certificate.
- Source provenance: the product intent, the math foundation, the solver basis and the feature contract are quoted
  from the archived R03-G16 design (round3.md §16, line 17078) and its R03-G16-03 prompt (line 17307); the manifest
  seed and the world and tier mapping from the archived 100-row manifest (§5.16.8, lines 17898 … 17997); every rule
  fact from the committed R03-G16-01/02 sources; every number above from the model scripts named in the
  clarifications.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- The compiler's draft hues and light are the field's rule computed through the shared `HueStep` before a level
  exists; whether a setting solves is always the field's `physicalJudge` (clarify Q1, Q2).
