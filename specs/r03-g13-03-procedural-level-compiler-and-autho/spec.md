# Feature Specification: R03-G13-03 — Spectrum Garden: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g13-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G13-03 (migration ledger, game feature of experience R03-G13) · FR-R03G1303-###,
SC-R03G1303-###, T-R03G1303-###

**Input**: the archived R03-G13-03 `/speckit-specify` prompt (round3.md line 14112) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof". Product intent:
"Balance light wavelengths to make responsive flowers bloom in a pattern."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `SpectrumGardenCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G13 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05, R03-G11-03 and R03-G12-03 wait for a hosted CI run;
  nothing here depends on any of them.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G13-01 (pass): `SpectrumGardenLevel` (version 1; id a slug of 1 … 32 characters; rows and columns 2 … 6 on
    the shared `CellGrid`; sorted, distinct lamp and flower beds, none in both, every other bed soil; the panes are
    `grid.pairs(between: lamps, and: flowers)` and every lamp and flower lies in one; one hue 0 … 11 per lamp, which
    is the start setting; sorted pinned lamps; one bloom hue 0 … 11 per flower; the pattern (marked flowers, at least
    one); one transfer 0 … 11 per pane; budget 1 … 60; 1 … 5 turnable lamps; a start that solves is refused
    (`startSolved`); the `certifiedImpossible` flag; reason codes "r3-g13.<code>"; canonical stored form and
    fingerprint), `SpectrumGardenLight` (a flower's mix is the sum over its panes of lamp hue + transfer mod 12; it
    blooms when the mix equals its bloom hue; solved when every marked flower blooms and every unmarked flower stays
    closed; `judge`, `physicalJudge`, `readout`, `turns`, `turned`, the sound prefix form `variables`,
    `setting(_:values:)`, `firstViolation`, `violates`; bed ids through `bedID`), `SpectrumGardenPlay` (turn, undo,
    redo, restart, commit) and `SpectrumGardenPuzzle` (the shared puzzle contract with `DialTurn` moves).
  - R03-G13-02 (pass 2026-12-25): `SpectrumGardenSolver.solve(_:start:budget:)` (the shared `CheapestDialSearch` over
    the turnable lamps with ring cost; result `solved`, `trivial`, `unsolvable(work:certificate:)` or
    `undecided(work:)`; `GardenWitness` with `target`, `moves`, `changedVariables`, `solutionCount`, `work`, a
    contrast `GardenContrast?`, a certificate `ProductRefutation?` of at most 65,536 entries and `contradictsFlag`;
    `defaultBudget` 4,000,000) and `SpectrumGardenReplay` (`digest`, `actions(for:in:)`, `verify`,
    `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller`, `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas` (`isTaught`, `firstTwin`);
  `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`StableHash`,
  `CellGrid` with `pairs`, `GridSymmetry` with `CellGrid.symmetries` and `image(of:under:)`, `HueStep`).
- **Reuse (owner ruling 2026-12-03).** Two game-free steps this compiler needs exist nowhere in the shared packages,
  and every later game on the round-three "spectral constraint grid" (Prism Symphony, Color Alchemy Spires, Gradient
  Locksmith) would copy them; both are lifted as a proposal (clarification 7):
  - the independence test of a 0/1 incidence table over Z₁₂: whether its columns are independent modulo 2 and
    modulo 3 (Z₁₂ ≅ Z₄ × Z₃, and a column dependence over Z₁₂ exists exactly when one exists over GF(2) or GF(3)),
    with the rank of an integer matrix modulo a prime, in VisualCoreMath;
  - the transposing maps of a rectangular grid: where each cell of a rows × columns `CellGrid` goes in the columns ×
    rows grid under the four symmetries that swap rows and columns, beside `GridSymmetry` (which today returns nil
    for them on a non-square grid).
  The spine pattern, the placement and pin rules and the geometry key are game rules and stay in
  `SpectrumGardenCore`.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (coloured petal geometry and lens-flare-like bloom, GLSL hue
  transforms, procedural glass polygons, spline light tubes and glow) belong to R03-G13-04 (scene compiler) and
  R03-G13-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or screenshot is
  claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 405c7bd42 and on
the independent exact model of the committed R03-G13-01 rules and R03-G13-02 solver (the model that produced every
expectation of the R03-G13-02 solver tests). Rule facts used below:

- **The garden is linear over Z₁₂.** With A the 0/1 flower × lamp table (each adjacent lamp–flower pair is exactly
  one pane), the mixes are A · h + c (mod 12), where c holds the transfer sums. A setting other than the target with
  the same mixes everywhere (a *twin*) exists exactly when the turnable lamps' columns of A are dependent modulo 2 or
  modulo 3; the model's rank test agreed with a `firstTwin` walk over the mix vectors on 300 of 300 random levels. A
  twin cannot be separated by any bloom or pattern: the solution count is then 0 or a multiple of the kernel's size
  (counterexample 1: always 0 or 12).
- **The marked flowers decide uniqueness.** If the marked rows (restricted to the turnable lamps) leave a free
  direction, an unmarked flower can exclude at most one of its 12 values, so 11 would be needed and a flower has at
  most 4 neighbours. The aimed-stray repair therefore never succeeded on randomly drawn patterns (0 repaired
  acceptances; it re-admits the setting the old bloom had excluded, counterexample 3). Only torsion kernels (of size 2
  or 3) are repairable; on grid boards they did not occur in 200,000 random placements, and the smallest real one is
  a 10-bed ring around soil (authored level 9).
- **Spine patterns make uniqueness constructive.** If the marked rows have full rank modulo 2 and modulo 3, exactly
  one setting meets every marked bloom — the target — and every unmarked bloom ≠ its target mix keeps the target
  solving. The fewest turns are then the ring distance from the start to the target, so the drawn move count is the
  solver's count (no mismatch in 500 generated levels).
- **Exact symmetries.** Each preserves the solution set and the fewest turns (brute force over every setting, 60
  random levels each): the board maps of `GridSymmetry` (8 on a square, 4 on a rectangle) and the 4 transposing maps
  of a rectangle onto columns × rows; a lamp gauge (a lamp's hue + c, each of its panes − c); a flower gauge (one
  incoming pane + c, its bloom + c; adding c to every incoming pane is not exact for a flower of 2 or more panes,
  broken on 25 of 27 trials); and global negation of every hue, transfer and bloom. Multiplying by 5 or 7 keeps the
  solutions but changes the fewest turns (15 of 60) and is not a symmetry.
- **Free placement fails.** With lamps and flowers drawn on free beds, 925 of 1,117 band-1 drafts and 2,985 of 3,000
  band-5 drafts had an isolated bed; placing flowers next to drawn lamps removes this.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G13-04 and later. D3 resource caps do not arise beyond the resource size below.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `SpectrumGardenCore`
    (`SpectrumGardenCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema and the digest, and refuses a mismatch with
    `r3-g13.curriculum`. A host test recompiles from the manifest, one band per test case, and requires byte equality
    with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, in this order, within the "Band shapes" table (the
  tuned generator of the model, changes C1 … C9 of research):
  1. **Board:** the size, the turnable count m, the pinned count p and the flower count F are drawn from the band.
  2. **Placement (C1):** m + p lamp beds are drawn; each lamp without a flower neighbour gets one flower from its free
     neighbours (lamps in bed order); the remaining flowers are drawn from the free beds next to any lamp. A lamp with
     no free neighbour or too few free beds: `isolated`.
  3. **Pins (C4):** lamps are visited in a drawn order and pinned only while every flower keeps a turnable neighbour;
     fewer than p pins or any flower lit only by pinned lamps (an *inert* flower): `inert`.
  4. **Panes and target:** one transfer per pane in pair order (all 0 in bands 1 and 2, else 0 … 11); one target hue
     0 … 11 per lamp; a pinned lamp's start hue is its target hue.
  5. **Twin test:** the turnable columns must be independent modulo 2 and modulo 3 (the lifted test); else `twin`.
  6. **Spine pattern (C2):** the marked count k is drawn from the band; flowers are walked in a drawn order and kept
     while they raise the rank (mod 2 or mod 3) of the marked rows until both ranks equal m, then padded with the next
     flowers in that order up to k. Marked blooms are the target mixes; each unmarked bloom is drawn from the 11 hues
     other than its target mix.
  7. **Uniqueness repair** (the shared `CurriculumRepair.repaired`, kept as a safety net): while the solver counts
     more than one solution, the competitor is the first certificate solution other than the target
     (`CurriculumDraw.competitor`) and the first unmarked flower, in flower order, whose competitor mix differs from
     its target mix and has not been aimed gets bloom := the competitor's mix. At most 8 rounds; none left:
     `ambiguous`; no certificate: `uncertified`. It is expected never to fire on generated levels.
  8. **Start (C9):** a move count n is drawn from the band; the shared `CurriculumDraw.start` (64 tries) moves each
     turnable lamp by an offset of −6 … 6 so the ring distances sum to n; a draw equal to the target or one that
     solves is skipped; none left: `noCandidate`.
  9. **Solve and accept:** the level is built (a refusal is `invalidLevel`), the solver runs from the start with its
     `defaultBudget`, and acceptance follows clarification 4.
  - **Rejected:** random patterns with repair (counterexample 3); free placement (C1 measurement); a `firstTwin` walk
    on every draft (correct, but 248,832 mix vectors per 5-lamp draft; it stays a test oracle); a flower gauge that
    shifts every incoming pane.
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (size, lamps, flowers, start hues, pinned lamps, blooms, pattern, transfers,
    budget and the hidden target) with an idea tag and a note of at most 80 characters. Authored levels pass every
    check; a failing one refuses the whole compilation. Authored level 9 alone is built by one repair round (its
    torsion kernel), which is the idea it teaches.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.solutionCount == 1, targetMatches: witness.target == hidden target, moveCount: witness.moves.count,
    hasContrast: witness.contrast != nil)`; `largestBudget` 60; `replays` is `SpectrumGardenReplay.verify` on the
    level rebudgeted to moves + slack. A move count other than the drawn n is rejected (`turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `sg-001` … `sg-100` (`CurriculumText.levelID(prefix: "sg", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the target's `GardenSetting.line`.
  - The geometry key is the least, over the board maps (8, with the 4 transposing maps on a rectangle) and the two
    signs, of the canonical form of (size, lamps, flowers, pinned, pattern, e), where e per flower is its bloom minus
    its incoming transfers minus the hidden-target hues of its lamps (mod 12; refined at clarify): the form the lamp
    and flower gauges cannot change. At most 16 images, each O(beds). Two levels on the same beds with the same pins
    and pattern are judged alike at every offset from the target exactly when their e vectors are equal (inert
    flowers excluded by rule 3).
  - **Rejected:** a fingerprint-only key or a key over the board maps alone (counterexample 2: a rotated, gauged and
    negated copy has another fingerprint and another raw image).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  14703 … 14802) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "spectral constraint grid config" indices name nothing in the committed rules;
    they are provenance only.
  - The manifest seed is the first-row seed `0d20d4eac3c6` read as the UInt64 0x00000d20d4eac3c6; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q: What is lifted into VisualCore? → A: Two game-free steps, as a proposal; their names and shapes are settled at
  clarify.
  - The modular independence test: the rank of an integer matrix modulo a prime, and whether the columns of an
    integer matrix are independent over Zₙ for n = 12 (by its prime factors 2 and 3).
  - The transposing maps: for a rectangular `CellGrid`, the image of a cell in the transposed grid under each of the
    four row–column swapping symmetries.
  - Each comes with `///` docs, an API baseline update and tests; no existing game changes.
  - **Rejected:** a generic compiler (each game's recipe, repair and witness differ); a private rank routine or
    transpose table in `SpectrumGardenCore`.

### Session 2026-12-25 (clarify; recommended option taken under the owner's delegation)

Facts checked read-only at commit 1134f33ae: `CurriculumAcceptance.accept(_:kind:summary:moves:slack:largestBudget:
replays:)` returns `Result<Witness, CurriculumRejection>` and its verdict names, in order, `trivial`, `unsolvable`,
`undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`, `overBudget`, `noContrast`, `unverified`;
`CurriculumBandFiller.fill(band:perBand:authored:attempts:seed:seen:candidate:)` draws one `SeededRandom` per attempt
from `SeedDerivation`; `CurriculumRepair.repaired(_:maxRounds:probe:repair:)` with `CurriculumProbe.settled` or
`.ambiguous(goal:solutions:)`; `CurriculumDraw.start(target:sizes:halfWidths:moves:tries:random:distance:solves:)`
and `competitor(goal:solutions:)`; `CurriculumIdeas.isTaught(_:band:introduction:)`;
`CanonicalJSON.leastFingerprint(_:) -> String?` over `Encodable` images; `GridSymmetry` with
`CellGrid.symmetries` (8 on a square, else identity, halfTurn, mirrorRows, mirrorColumns) and
`image(of:under:) -> Int?`, nil for a row–column swap on a rectangle; `DialTurn` (VisualCoreMath) is `Codable`;
`GardenContrast` has `move`; Neon Mosaic Route's `MosaicCurriculumEntry` and `MosaicCurriculumError` (`manifest`,
`shape`, `recipe`, `exhausted`, `schema`, `digest`, `resource`) are the pattern of the earlier compilers; no rank or
modular-independence routine exists in VisualCore.

- Q: What exact shapes do the two lifted steps take? → A: Two new VisualCoreMath files, no existing file changed.
  - `ModularRank.rank(_ rows: [[Int]], modulo prime: Int) -> Int?`: the rank of the matrix over GF(p) by Gaussian
    elimination on entries reduced into 0 ..< p; nil when `prime` is below 2 or not prime, or the rows are ragged.
    `ModularRank.columnsIndependent(_ rows: [[Int]], modulo n: Int) -> Bool?`: true when no non-zero column
    combination over Zₙ vanishes, decided as rank == column count over GF(p) for every distinct prime p of n (exact by
    the Chinese remainder theorem: a kernel over Z_{p^k} scales to one over GF(p) and back); nil for n below 2 or
    ragged rows; an empty column set is independent. Cost O(rows · columns · min(rows, columns)) per prime.
  - `CellGrid.transposed` (the columns × rows grid) and `CellGrid.transposedImage(of:under:) -> Int?`: the cell in
    `transposed` that `cell` moves to under `quarterTurn`, `threeQuarterTurn`, `transpose` or `antiTranspose`, with the
    formulas documented on `GridSymmetry`; nil for the other four symmetries or a cell outside the grid. On a square
    grid it equals `image(of:under:)`. O(1).
  - Tests check the rank against brute force on random small matrices modulo 2, 3, 5 and 7, the independence test
    against a walk of every Z₁₂ vector on tables of up to 5 columns, and the transposed images against the documented
    formulas and adjacency on every grid size 2 … 6.
  - **Rejected:** a game-only rank routine (the next "spectral constraint grid" games would copy it); widening
    `image(of:under:)` to return cells of another grid (it would change a committed contract).
- Q: How does the compiler call the shared steps, and which reasons can it report? → A: As in the earlier compilers.
  - The band fill is `CurriculumBandFiller.fill` with the band's attempts and the seen set seeded with the authored
    levels' keys and fingerprints, carried across bands; the start is `CurriculumDraw.start(target:, sizes: 12 per
    turnable lamp, halfWidths: 6 each, moves: n…n, tries: 64, …)` with the ring distance as `distance` and
    `physicalJudge == .solved` as `solves`; the repair is `CurriculumRepair.repaired(_, maxRounds: 8, …)`, its probe
    building and solving the recipe's level and its repair the aimed stray of clarification 2; the idea gate is
    `CurriculumIdeas.isTaught(ideas, band:, introduction:)`.
  - Reasons: the shared verdict's names above, then the game's `isolated`, `inert`, `twin`, `noCandidate`,
    `invalidLevel`, `turnsMismatch`, `untaught`, `duplicate`. Errors: `GardenCurriculumError` with `manifest`,
    `shape(band:reason:)`, `recipe(index:reason:)`, `exhausted(band:level:rejections:)`, `schema`, `digest` and
    `resource`, all with reason code `r3-g13.curriculum`.
  - **Rejected:** a game-specific acceptance verdict; a reason set that folds `twin` into `ambiguous` (counterexample
    1 must be named).
- Q: How is the geometry key encoded? → A: `CanonicalJSON.leastFingerprint` over key texts {rows, columns, lamps,
  flowers, pinned, pattern, excess}, one per image.
  - `excess` lists, per flower in flower order, its bloom minus its incoming transfers minus the hidden-target hues
    of its lamps, mod 12: 0 for every marked flower and non-zero for every unmarked one. Measured from the target
    rather than the start, so two starts of one garden share the key (the judgement at offset x from the target is
    "A · x equals the excess" on every flower, which no lamp or flower gauge changes).
  - Images: for each symmetry of `grid.symmetries`, and on a rectangle also the 4 transposing maps into the
    transposed grid, the beds mapped and sorted (the excess re-listed in the mapped flower order), each with the
    excess as is and negated: at most 16 images, each O(beds).
  - **Rejected:** the model's excess over the start hues (exact, but two starts of one garden would both ship); keying
    the raw fields (counterexample 2).
- Q: Which fields does a stored catalog entry hold? → A: `index`, `band`, `world`, `tier`, `authored`, `level`,
  `target` (`GardenSetting`), `turns` (`[DialTurn]`), `moveCount`, `solutionCount`, `work`, `contrast` (the contrast
  turn and its judgement `canonicalText`, or nil), `idea`, `note`, `palette` and `variety`, in the shared
  `CurriculumDocument` envelope with the catalog id, the rejection totals and the digest.
  - **Rejected:** storing the certificate (re-derived by the tests; it would multiply the resource size).
- Q: Which recipe fields does an authored level take, and how is level 9's repair recorded? → A: A `GardenRecipe`
  (rows, columns, lamps, flowers, pinned, transfers, target, unmarked blooms, pattern, start, slack, idea, note);
  marked blooms are computed from the target. Level 9's recipe carries its pre-repair bloom for flower 7, and the
  compiler runs the same `CurriculumRepair` call on authored recipes, so the test asserts that exactly one round was
  made for level 9 and none for the other nine.
  - **Rejected:** storing the post-repair bloom (the `aimed` idea would then be unobservable).

## Product meaning

A player of Spectrum Garden meets 100 gardens in a fixed order. Each garden is a small grid of beds holding lamps and
flowers; glass panes between a lamp and a flower shift its light by a fixed step on the 12-hue ring, and a flower
blooms when the light it gathers adds up to its own hue. The player turns the free lamps until exactly the marked
flowers bloom and every other flower stays closed. The first gardens teach one idea at a time: a single lamp, turning
down through hue 0; two lamps sharing a flower, a flower that must stay closed; a coloured pane, a pinned lamp; three
lamps on one flower, a pinned lamp at the heart; then a garden with a hidden twin that an aimed flower rules out, and
five free lamps. Every garden solves within its move budget, has exactly one solving setting, and differs from every
other garden even when turned, mirrored, re-tinted or negated. The same catalog appears on every device because it is
compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 gardens (Priority: P1)

The player opens Spectrum Garden and finds 100 gardens in 5 bands of 20, from a 3 × 3 garden with one or two lamps
to 6 × 6 gardens with five free lamps. Each garden solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `SpectrumGardenReplay.verify` and its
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

### User Story 3 - Each garden is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its turnable lamps, proven by the solver's
refutation certificate and re-checked from the level alone; the target is reachable from the start in the stated
number of turns; a contrasting wrong turn that the garden judges; and a move count within its band's range. No two
levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial garden breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`SpectrumGardenReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored gardens written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated gardens fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated gardens alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and shared steps (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The modular
independence test and the transposing maps are shared steps with their own tests.

**Why this priority**: the compiler must fail closed, and a private rank routine or transpose table would violate the
reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; run the lifted steps' tests against brute-force oracles.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g13.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** random 0/1 tables of up to 8 rows and 5 columns, **When** the lifted independence test runs, **Then** it
   agrees with a `firstTwin` walk over every setting on every table.

---

### Edge Cases

- **A candidate whose start already solves:** refused by the level (`startSolved`) and counted as `invalidLevel`;
  the start draw skips such draws first.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **A twin draft** (two turnable lamps lighting the same flowers, or a sum or difference dependence;
  counterexample 1): no bloom or pattern separates it; rejected as `twin` before the pattern is drawn.
- **A torsion kernel** (columns dependent modulo 2 or 3 only, the odd ring of authored level 9): the twin test
  rejects it in generation; authored level 9 resolves it by one repair round, which the test asserts.
- **A free direction left by the marked flowers:** impossible with a spine pattern; a draft whose flowers cannot
  reach full rank is rejected as `twin` (the spine exists exactly when the turnable columns are independent).
- **An inert flower** (lit only by pinned lamps): rejected as `inert`; it would teach nothing and makes the
  geometry key incomplete.
- **An isolated lamp or flower:** placement draws flowers next to lamps; a lamp with no free neighbour is rejected as
  `isolated` before the level is built.
- **A candidate with more than one solving setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose move count differs from the drawn n:** rejected as `turnsMismatch`; one outside the band's range
  as `outOfBand`; one whose moves plus the band's slack exceed 60 as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key, every board map, gauge and sign included):**
  rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast`.
- **A candidate whose hidden target does not solve:** `targetFails`; `unverified` when the witness does not replay.
- **A start offset that crosses hue 0:** the ring distance counts the shorter way; the start draw keeps offsets in
  −6 … 6, so the drawn distance is the ring distance.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 56
  with their own slack (checklist CHK020).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1303-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1303-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1303-003**: Each band MUST state its shape: sizes, turnable and pinned counts, flower count, marked count,
  whether transfers are drawn, the ideas it allows, move range and budget slack, as in the band table and the rules of
  clarification 2.
- **FR-R03G1303-004**: A generated level MUST be built from a hidden target setting: lamps and adjacent flowers are
  placed, pins keep every flower lit by a turnable lamp, the turnable columns pass the twin test, the pattern is a
  spine whose marked rows have full rank modulo 2 and modulo 3, marked blooms equal the target mixes and unmarked
  blooms differ from them, and the start is the target moved by drawn offsets at a move count in the band's range.
- **FR-R03G1303-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G13-02 solver returns `solved` within its work budget, with the hidden target as its target,
  moves equal to the drawn count, in the band's range and at most the level's budget, a contrast, and a stored witness
  that `SpectrumGardenReplay.verify` accepts.
- **FR-R03G1303-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `SpectrumGardenReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public physical judgement (`SpectrumGardenLight.physicalJudge`)
  MUST agree on every level of bands 1 … 4 (at most 12⁴ = 20,736 settings) and on 4 levels of band 5 (248,832 each;
  checklist CHK014: a brute force of all 20 band-5 levels would cost about 5 million judgements per test run).
- **FR-R03G1303-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 5).
- **FR-R03G1303-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1303-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1303-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check.
- **FR-R03G1303-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1303-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g13.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` (`joinBands`) and `CurriculumBandFiller`, the repair the shared
  `CurriculumRepair`, the start draw and competitor pick the shared `CurriculumDraw`, the idea gate the shared
  `CurriculumIdeas.isTaught`, the key the shared `CanonicalJSON.leastFingerprint` over `GridSymmetry` images, the text
  helpers the shared `CurriculumText` and the envelope the shared `CurriculumDocument`; the two steps of
  clarification 7 MUST be lifted into VisualCoreMath with `///` docs, API baseline and tests. The R03-G13-01 and
  R03-G13-02 code keeps its behaviour; new game code goes into new files of `SpectrumGardenCore`.

### Band shapes (the planning probe may only narrow them)

Every level keeps the ranges of R03-G13-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
"Marked" is the drawn range; the spine raises it to at least the turnable count.

| Band | Sizes | Turnable | Pinned | Flowers | Marked | Transfers | Moves | Slack | Largest space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 3 × 3 | 1–2 | 0 | 2 | 2 | 0 | 2–4 | 4 | 144 | bloom, wrap |
| 2 | 3 × 4 | 2–3 | 0 | 3–4 | 2–3 | 0 | 4–8 | 4 | 1,728 | + shared, stray |
| 3 | 4 × 4 | 3 | 1–2 | 4–5 | 3 | 0–11 | 7–11 | 3 | 1,728 | + pane, pinned |
| 4 | 4 × 5, 5 × 5 | 4 | 1–3 | 5–6 | 4 | 0–11 | 10–15 | 3 | 20,736 | + triple, hub |
| 5 | 5 × 5, 5 × 6, 6 × 6 | 5 | 2–4 | 6–8 | 5 | 0–11 | 13–20 | 2 | 248,832 | + crowd |

Grounding (specify-time probe on the exact model, seed 0x0d20d4eac3c6, 100 acceptances per band, then a band-filler
mirror at 20 per band with 2,000 attempts per level; planning repeats it on the Swift compiler):

| Band | Attempts per 100 | Main rejections | Moves med/min/max | Work med/max | Certificate med | Fill attempts per level med/max |
|---|---|---|---|---|---|---|
| 1 | 296 | duplicate 146, untaught 38, twin 9 | 3/2/4 | 25/25 | 23 | 2/4 |
| 2 | 113 | twin 7, isolated 3, untaught 3 | 6/4/8 | 37/301 | 34 | 1/2 |
| 3 | 163 | inert 49, isolated 10, untaught 4 | 9/7/11 | 37/1,741 | 34 | 1/5 |
| 4 | 173 | inert 35, isolated 33, twin 5 | 12/10/15 | 49/445 | 45 | 1/3 |
| 5 | 225 | inert 67, isolated 50, twin 7 | 17/13/20 | 61/1,765 | 56 | 1.5/6 |

The repair fired 0 times in 500 generated acceptances; `ambiguous`, `targetFails`, `turnsMismatch`, `outOfBand`,
`overBudget`, `noContrast`, `unverified`, `invalidLevel`, `undecided` and `uncertified` never occurred. The largest
solver work was 2,029 nodes against the 4,000,000 budget, and every certificate stayed under 2,100 entries against
65,536. The medians rise strictly (3, 6, 9, 12, 17). The probe's draw order is a proposal; the Swift compiler's own
draws and attempt counts are measured at planning and recorded in research §Tuning.

### Ideas

Two authored levels open each band: band 1 `bloom`, `wrap`; band 2 `shared`, `stray`; band 3 `pane`, `pinned`; band 4
`triple`, `hub`; band 5 `aimed`, `crowd`. Idea use: `bloom` by every level; `wrap` by a witness that crosses hue 0;
`shared` by a marked flower lit by 2 or more turnable lamps; `stray` by an unmarked flower lit by a turnable lamp;
`pane` by a transfer other than 0; `pinned` by a pinned lamp; `triple` by a flower lit by 3 or more turnable lamps;
`hub` by a pinned lamp with 3 or more panes; `aimed` by a level whose construction used a repair round (authored
level 9 only); `crowd` by 5 turnable lamps. An idea is introduced at the first level of the band whose authored levels
carry its tag (the band's 2 authored levels introduce its ideas together). Every idea a band's shape can produce is
introduced by that band's authored levels or earlier ones, so a generated level uses an untaught idea only when its
draw produced one (band 1 `shared`, band 3 `hub`), which is rejected as `untaught`.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "spectrum-garden"), `seed` (UInt64; the standard manifest uses
  0x00000d20d4eac3c6), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), sizes, turnable, pinned, flower and marked
  ranges, whether transfers are drawn, allowed ideas, `moves` (a range within 1 … 56) and `slack` (0 … 10); the values
  are the table above.
- **Authored level:** a fixed recipe (size, lamps, flowers, start hues, pinned lamps, blooms, pattern, transfers,
  budget, hidden target), an `idea` tag and a `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target, turns as (lamp id, direction)
  pairs, move count, changed lamps, solution count, solver work), contrast (its turn and judgement `canonicalText`),
  idea tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level with a twin (dependent turnable columns modulo 2 or 3), except authored level 9 after its repair round;
- a level with an inert flower;
- two levels with the same fingerprint or geometry key (every board map, gauge and sign included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** sizes, turnable, pinned, flowers, marked, transfer rule, allowed ideas, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, idea, variety.
- **Lifted steps (VisualCoreMath, proposal):** the modular independence test and the transposing grid maps.

## Success Criteria *(mandatory)*

- **SC-R03G1303-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1303-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with `physicalJudge` agree on every level of bands 1 … 4
  and on 4 levels of band 5.
- **SC-R03G1303-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels; a rotated copy, a
  mirrored copy, a lamp-gauged copy, a flower-gauged copy and a negated copy of a catalog level are each refused as
  duplicates.
- **SC-R03G1303-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1303-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1303-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1303-007**: At least 6 invalid inputs are refused with `r3-g13.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G1303-008**: The host and simulator tests pass; the CI job runs them; the lifted steps agree with their
  brute-force oracles; the API baseline changes only by the lifted steps; the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `SpectrumGardenReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G13-04 and R03-G13-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 65,536 entries; at most 8 repair rounds; at most 248,832 settings per level; levels within the ranges of
  R03-G13-01 (rows and columns 2 … 6, hues 0 … 11, 1 … 5 turnable lamps, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25); the compiler tests reproduce them with the
Swift solver.

1. **A twin draft no bloom can rescue.** 3 × 3; lamps [1, 3]; flowers [0, 4]; start hues [2, 7]; no pins; blooms
   [1, 8]; pattern [0, 4]; transfers [3, 8, 5, 1]; budget 8. Both lamps light the same two flowers, so the settings
   (h₁ + c, h₃ − c) give identical mixes. The solver counts 12 solutions and reaches [2, 0] in 5 turns, not the hidden
   target [5, 9]. Over all 144 bloom pairs and 3 patterns (409 valid levels) the count is 0 or 12, never 1. The
   compiler rejects it as `twin` before the pattern is drawn.
2. **A rotated, gauged and negated copy.** Authored level 5 (4 × 4; lamps [0, 6, 10, 13]; flowers [1, 2, 9, 14];
   start hues [0, 5, 4, 1]; pinned [10]; blooms [7, 3, 8, 0]; pattern [1, 2, 9]; transfers [4, 7, 2, 9, 5, 3]; budget
   13) and its quarter-turn copy with a lamp gauge of + 5 and + 7, a one-pane flower gauge of + 4 and negation (lamps
   [3, 4, 9, 10]; flowers [5, 7, 8, 11]; start hues [7, 11, 1, 7]; pinned [9]; blooms [4, 5, 8, 9]; pattern
   [5, 7, 11]; transfers [1, 3, 5, 5, 2, 5]; budget 13) both solve uniquely in 10 turns, with different fingerprints
   and different board-map images. The geometry key is equal for both, so the second is refused as `duplicate`.
3. **An aimed stray that makes no progress.** 3 × 3; lamps [4, 7]; flowers [1, 5, 8]; no pins; pattern [1, 5];
   transfers [0, 0, 0]; hidden target [2, 10]; blooms [2, 2, 8]. Lamp 7 lights only the unmarked flower 8, so 11
   settings (2, v), v ≠ 8, solve. Aiming flower 8 at the competitor (2, 0) (bloom 8 → 0) removes it but re-admits
   (2, 8): still 11 solutions, and `ambiguous`. As a level (start hues [5, 1], blooms [2, 2, 0], budget 10) the solver
   reaches [2, 1] in 3 turns and never the target. A random pattern with repair cannot work; the spine replaces it.

A fourth case is guarded by the order of the checks: on the twin geometry of counterexample 1, a start drawn 8 turns
from the hidden target is 4 turns from another solution, which `targetFails` and `turnsMismatch` would catch; with the
twin test first it never reaches the solver.

## Rejection as a duplicate

The feature is rejected if `SpectrumGardenCore` already holds a level catalog or compiler. It does not: `Core/` holds
Level, Light, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for
`SpectrumGardenCore` (checked 2026-12-25). This feature never adds a second solver, a second judgement, a second
acceptance verdict or a second catalog format beside R03-F07's records, uses the shared band assembly, filler,
repair, manifest check, draw, idea gate, key, grid symmetries, curriculum text and envelope instead of copies, and the
two lifted steps exist nowhere in the shared packages (no rank or modular-independence routine in VisualCoreMath or
VisualCoreSimulation; `GridSymmetry.image(of:under:)` returns nil for row–column swaps on a rectangle).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The lifted steps' VisualCore tests pass and the API baseline is updated.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/ModularRank.swift`: the modular independence
  test, with tests in `Packages/VisualCore/Tests/VisualCoreMathTests/ModularRankTests.swift`.
- `Packages/VisualCore/Sources/VisualCoreMath/CellGrid+Transpose.swift` (renamed at plan, research D1): the
  transposing maps, with tests in `Packages/VisualCore/Tests/VisualCoreMathTests/CellGridTransposeTests.swift`.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenCompiler.swift`: band shapes, the seeded generator,
  placement, pins, twin test, spine pattern, the repair call, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenCurriculum.swift`: the manifest and the catalog with
  its digest; `SpectrumGardenCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/Resources/SpectrumGardenCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenCompilerTests.swift`,
  `SpectrumGardenCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `SpectrumGardenCore`).
- `docs/api/` baseline: modify (the lifted steps only).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, certificate size and attempts per band on the Swift compiler and may
  narrow the ranges (never widen them).
- The math foundation's "edge transfer h_next = (h + δ) mod 12" is the pane transfer of R03-G13-01; its "secondary
  glyph code" is the non-colour readout of R03-G13-01 (`readout`) and adds no rule here. "Constraint propagation +
  backtracking with uniqueness proof" is the R03-G13-02 solver with its certificate; the spine adds a constructive
  proof that the solver confirms.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
