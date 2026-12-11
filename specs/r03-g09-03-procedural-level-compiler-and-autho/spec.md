# Feature Specification: R03-G09-03 — Polar Waveglass: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g09-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-03 (migration ledger, game feature of experience R03-G09) · FR-R03G0903-###,
SC-R03G0903-###, T-R03G0903-###

**Input**: the archived R03-G09-03 `/speckit-specify` prompt (round3.md line 9852) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PolarWaveglassCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, XcodeGen scheme or store listing. The experience `r03-g09.polar-waveglass` is premium;
  entitlement comes from the shared purchase controller, and nothing in this feature touches it. No advertising of
  any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G09-01 (pass 2026-12-11): `PolarWaveglassLevel` (base 1 … 255; 1 … 4 lenses, each with petals 1 … 6 and a
    sorted allowed petal list, amplitude 1 … 4 and a sorted allowed amplitude list, twist 0 … 23 and a
    twist-adjustable flag; 1 … 12 gates with strictly increasing spokes 0 … 23 and windows 1 ≤ lo ≤ hi ≤ 511; 0 … 24
    distinct shards with sector 0 … 23 and band 1 ≤ lo ≤ hi ≤ 511; the radius floor base − 16 · Σ largest allowed
    amplitude ≥ 1; budget 1 … 60; at most 1,000,000 settings; the `certifiedImpossible` flag; 17 load-time refusal
    codes plus `encoding`, reason codes "r3-g09.<code>"; canonical stored form and fingerprint), `PolarSetting` (with
    its digest `line`), `PolarWaveglassRim` (the 24 radii r(j) = base + Σ amplitude · C[(petals · j − twist) mod 24]
    over the pinned table `CyclicProfile.cosineTable(steps: 24, scale: 16)`, strict crests, the swept interval of
    each shard's sector, the judgement `solved`, `gateMissed`, `crestOutsideWindow`, `strayCrest`, `shardCrossed` or
    `impossible`, the sound prefix form, `variables`, `domain`, `setting(_:values:)`, `stepped`, `dialSteps`),
    `PolarWaveglassPlay` (dial steps of 1 move, undo, redo, restart, commit) and `PolarWaveglassPuzzle` (shared
    puzzle contract).
  - R03-G09-02 (pass 2026-12-11): `PolarWaveglassSolver` (the adjustable dials searched by the shared
    `ProductSearch` with the prefix judgement; the solving setting of fewest dial steps with its moves, the count of
    solving settings over the whole space, a contrast, a work budget `defaultBudget` of 4,000,000 nodes and a
    refutation certificate of at most 65,536 entries), the board rule `PolarWaveglassPuzzle.isBoard`, and
    `PolarWaveglassReplay` (digest, actions, witness and certificate checks).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner` with
  `planCurriculum`); R02-F23 (`PuzzleValidator`); `CurriculumAcceptance` and `CurriculumSolveSummary` (lifted by
  R03-G08-03); `CurriculumBandAssembly`, `CurriculumBandFiller`, `CurriculumRejection`, `CurriculumManifestCheck`,
  `CurriculumText` and `CurriculumDocument`; `CanonicalJSON`; `SeededRandom` with its choice helpers
  (`int`, `partialShuffle`, `pick`) and `SeedDerivation`; VisualCoreMath (`StableHash`, `RingTurns`,
  `CyclicProfile`).
- **Reuse (owner ruling 2026-12-03):** the acceptance verdict is already shared (`CurriculumAcceptance.verdict`,
  committed in VisualCoreSimulation and called by six compilers, checked 2026-12-11), so Polar Waveglass calls it with
  every check and copies nothing. Two game-free steps of Phase Prism's compiler would be copied a second time here:
  the start draw on domain-index vectors (one cyclic offset per variable, the target and solving draws skipped, the
  first whose dial distance lies in the band's moves kept) and the competitor pick (the first certificate solution
  other than the target's vector). Both are lifted into VisualCoreSimulation as a proposal (clarification 6); Phase
  Prism adopts them with its stored curriculum byte-identical.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (glasslike polar waves blooming into petal geometry, analytic
  oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G09-04 (scene
  compiler) and R03-G09-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or
  screenshot is claimed here.

## Clarifications

### Session 2026-12-11 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 5cab74a38 and on a
plain model of the committed rim (24 spokes, the pinned table 16, 15, 14, 11, 8, 4, 0, −4, …, 15, strict crests,
inclusive sweeps). The model reproduces the committed fixtures: `r03-g09-fx-small` has 216 settings and one solution
3 steps away; `r03-g09-cx-one-lens` has 48 settings, 46 missing a gate, 2 outside a window and none solving;
`r03-g09-cx-two-lenses` has 1,152 settings and one solution, the second lens at twist 3, 3 steps away. Rim facts
used below: C[m] = C[−m] and C[m + 12] = −C[m]; one lens alone never has an identical-rim twin under another twist
(0 of the 576 single-lens dial values share their 24 radii with another); two lenses share their 24 radii with a
different unordered pair of dial values only when both lenses show the same petal count (exhaustive over every
petal, amplitude and twist pair: 3,487 twin classes, none mixing distinct and equal petals); lenses of even petals
only give a rim that repeats every 12 spokes. The prompt's input-model, camera, gesture, geometry, normal and shading
choices do not arise in a data-only feature; they belong to R03-G09-04 and later. D3 resource caps do not arise.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `PolarWaveglassCore`
    (`PolarWaveglassCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it, checks the schema and the digest, and refuses a mismatch with `r3-g09.curriculum`. A host test
    recompiles from the manifest, one band per test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, by the rules below and the "Band shapes" table.
  - Drawn in this order within the band's shape: the lens count; distinct target petal counts (one per lens); which
    dials turn (at most the shape's twist dials); per lens a target amplitude and twist and, for a turning petal or
    amplitude dial, a sorted allowed list of the drawn size containing the target; the base, 16 · Σ largest allowed
    amplitude + 8 … 32 (above 255: redraw).
  - **Twin exclusion at draw time:** the target's petal counts are pairwise distinct (two lenses of one petal count
    can trade amplitude and twist without changing a single radius); no two lenses may hold each other's target
    values in their domains (the swap is a second setting with the identical rim); the target rim has 1 … 12 crests
    (0 crests, for example an even petal count at an odd twist, which makes a plateau, or a flat rim: redraw).
  - **Gates** are exactly the target's crests in spoke order (the stray-crest rule makes any other choice
    unsolvable); each window is the target's crest radius widened below and above by half-widths drawn from the
    shape.
  - **Shards:** a drawn count of distinct sectors, each with a band strictly above or strictly below the interval the
    target's rim sweeps there (gap 1 … 6, height 0 … 8, inside 1 … 511).
  - **Start:** the target turned by drawn offsets on the domain indices (at most 64 draws): every twist by −6 … 6,
    every petal or amplitude dial by −⌊|allowed| / 2⌋ … ⌊|allowed| / 2⌋ positions (cyclic). A draw equal to the
    target or that already solves is skipped; the first whose `dialSteps` to the target lies in the band's move range
    is the start; none: `noCandidate`. After 64 failed crystal draws the attempt is `noCandidate`.
  - **Uniqueness repair:** while the solver reports more than one solving setting, the first solving setting other
    than the target in `witness.certificate.solutions` (odometer order) is the competitor. The separators, in order:
    the lowest gate whose competitor radius differs from the target's has its window narrowed to exclude the
    competitor's radius (the target's stays inside); else the first sector (0 … 23) whose swept interval differs gets
    a shard covering only the competitor's excess (above the target's top or below its bottom), within the shape's
    shard maximum and 24. At most 16 rounds. A candidate still ambiguous, one with no separator (identical radii, or
    a shard needed beyond the shape's maximum) is rejected as `ambiguous`; one without a listed competitor
    (certificate nil) as `uncertified`.
  - **Fallback (planning probe):** if a band's `undecided`, `uncertified` or `ambiguous` rejections keep it from
    filling within its attempts, the probe narrows that band in this order: fewer dials, fewer lenses, shorter allowed
    lists; the narrowed values are recorded in research and in the table here. No band is ever widened beyond the
    R03-G09-01 limits.
  - **Rejected:** gates drawn independently of a target (most draws are unsolvable or need a stray crest); random
    windows and shards with repair only (identical-rim twins cannot be repaired at all).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (base, lenses with start values, allowed lists and twist flags, the target,
    gates, shards) and a note of at most 80 characters. Authored levels pass every check; a failing one refuses the
    whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `pw-001` … `pw-100` (`CurriculumText.levelID(prefix: "pw", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the target's `PolarSetting.line` ("p=…;a=…;t=…").
  - The geometry key is the `CanonicalJSON` fingerprint of the level without id and budget, lenses sorted by their
    canonical encoding, gates sorted by spoke and shards sorted by (sector, lo, hi), taken as the smallest over the
    level's images under the symmetries that are exact puzzle isomorphisms: the reflection j → −j (gate spoke
    s → −s, shard sector k → −k − 1, every twist t → −t, all mod 24), always; and the rotation by k spokes (spoke
    s → s + k, sector k' → k' + k, twist t → t + petals · k), when for every lens petals · k mod 24 is the same for
    all its allowed petal counts (always so for a fixed petal dial). Listing lenses or shards in another order is the
    same puzzle too.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: World w (1 … 10) of the archive is the first or
  second half of band ⌈w / 2⌉, so each catalog entry records its world (⌈i / 10⌉ for the position i = 1 … 100,
  that is index / 10 + 1 for the stored 0-based index) and its tier, equal to the world.
  - The archive's distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4) become the band dial counts 1, 2,
    2 … 3, 3 and 3 … 4; its depth caps per world (14, 18, … 50 moves) stay upper limits that every band's moves
    (at most 12) respect.
  - The archived per-level seeds and "harmonic field config" indices name nothing in the committed rules; they are
    provenance only. Generation seeds come from the manifest seed through `SeedDerivation`.
  - **Rejected:** one generator seed per archived level (it would tie the catalog to 100 unrelated strings and defeat
    the band's attempt loop).
- Q: What is lifted into VisualCore? → A: Two game-free compiler steps, as a proposal (`CurriculumDraw`, clarify).
  - A start draw on domain-index vectors: given the target's indices, the domain sizes, a half-offset per variable,
    the move range and a `SeededRandom`, one cyclic offset per variable in order, the target and solving draws
    skipped (a closure judges a draw), the first draw whose dial distance (the game's own, as a closure) lies in the
    range returned, nil after a fixed number of tries.
  - The competitor pick: the first vector of a certificate's solutions other than the goal vector.
  - Phase Prism adopts both with its draw order unchanged, so its stored curriculum and digest stay byte-identical;
    Polar Waveglass uses them; the planning reuse audit checks the other seven compilers for further copies.
  - **Rejected:** a generic compiler (each game's recipe, twin rules, repair and witness differ); a second copy of
    either step in `PolarWaveglassCore`.

### Session 2026-12-11 (clarify; resolved autonomously from the committed code)

- Q: Exactly how does the compiler call the shared acceptance verdict? → A: Through the committed
  `CurriculumAcceptance.verdict(_:moves:slack:largestBudget:replays:)` with a `CurriculumSolveSummary` built from
  `PolarWaveglassSolver.solve`: kind solved/trivial/unsolvable/undecided as the result case; `certified` = the
  witness's certificate is not nil; `unique` = `solutionCount == 1`; `targetMatches` = witness target equals the hidden
  target; `moveCount` = witness moves; `hasContrast` = contrast is not nil; `largestBudget` = 60 (the level budget
  limit); `replays` rebuilds the level with budget `moveCount + slack` and returns `PolarWaveglassReplay.verify`.
  Rejected: a Polar-only acceptance list (it would copy the shared order and keys).
- Q: What are the exact names and shape of the lifted start draw and competitor pick? → A: A new `CurriculumDraw`
  enum in `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumDraw.swift`:
  `start(target: [Int], sizes: [Int], halfWidths: [Int], moves: ClosedRange<Int>, tries: Int,
  random: inout SeededRandom, distance: ([Int]) -> Int?, solves: ([Int]) -> Bool) -> [Int]?` (per try, one
  `random.int(-h...h)` per variable in order, index (t + shift) mod size; a draw equal to the target or that `solves`
  is skipped; the first whose `distance` lies in `moves` is returned) and `competitor(goal: [Int], solutions: [[Int]])
  -> [Int]?`. Phase Prism's `drawStart` and `competitor` forward to them (64 tries, its half widths) and its stored
  curriculum digest and every test stay unchanged, which proves the draw order. The other compilers keep
  their copies in this feature (Gradient Locksmith holds an exact copy of the competitor pick and Bessel Fountain the
  same pick before converting, found at planning; their adoption is optional work admitted only by analyze).
  Rejected: generic over game settings (each game's setting type differs); leaving the copy in each compiler.
- Q: Where do generation seeds come from? → A: The manifest seed (UInt64) through the committed shared
  `CurriculumBandFiller` (FR-R03G0903-012): `SeedDerivation.derive(seed, index:)` by the global level index
  (band · 20 + position), then `derive(_:index:)` per attempt, feeding `SeededRandom(seed:)`
  (`CurriculumBandFiller.swift:107-111`; plan-time correction of 2026-12-11, the label form first written here does
  not exist in the filler); the archived per-level seeds are provenance only (specify session). Rejected: system random,
  the clock, one stored seed per level.
- Q: What is the stored JSON schema? → A: The committed generic `CurriculumDocument<Entry>` (schema 1, `id`, `seed` as
  16 lowercase hex digits (`CurriculumText.seedHex`; plan-time correction), `entries`, `digest`, `rejections`) encoded
  with `CanonicalJSON.encoder` like Phase Prism's resource, at
  `Packages/ExperiencesRound03/PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json` and copied as a target
  resource; an entry holds the band, index, authored flag, idea, world and tier, the level in its committed Codable
  form (which carries the start), the witness (move count, work) and the contrast (plan research D-section). Decoding
  uses `CurriculumDocument.decoded(_:schema:)`; a schema other than 1 or a digest mismatch is refused with
  `r3-g09.curriculum`. Rejected: a Polar-only document type.
- Q: Which input, camera, gesture, geometry, shading, persistence and D3 questions apply here? → A: None. The
  compiler is pure CPU logic; geometry and normals belong to R03-G09-04, shading to R03-G09-05, input, camera and
  gesture timing to R03-G09-06, persistence to R03-G09-08 and device resource caps to the D1–D3 campaign after
  ImplementationLock-100. The only memory bound here is the solver's (65,536 certificate entries; largest band space
  5,184 settings).

## Product meaning

A player of Polar Waveglass meets 100 glass disks in a fixed order. Each disk's rim is the sum of a few lenses, and
it is solved when its crests sit exactly on the gates, each crest inside its window, and no rim segment sweeps
through a shard. The first disks teach one idea at a time: one twist dial, then an amplitude dial and a narrow
window; a petal dial that changes how many crests bloom, and the first shards; two lenses bending the iris, one of
them fixed; two twist dials and three lenses; then four lenses in a practice band. Every disk solves within its
move budget, has exactly one solving setting, and differs from every other disk even when mirrored, rotated or
listed in another order. The same catalog appears on every device because it is compiled from a fixed seed and
checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 disks (Priority: P1)

The player opens Polar Waveglass and finds 100 disks in 5 bands of 20, from a single lens with one twist dial to four
lenses with several dials, narrow windows and shards. Each disk solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `PolarWaveglassReplay.verify` and its
   steps are played through the public play followed by a commit, **Then** both give `solved` and the steps are at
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

### User Story 3 - Each disk is unique, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its adjustable dials, proven by the
solver's refutation certificate and re-checked from the level alone; a contrasting wrong step that the rim judges;
and a move count within its band's range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial disk breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`PolarWaveglassReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored disks written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated disks fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated disks alone would introduce ideas at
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
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The start draw
and competitor pick are shared, and Phase Prism's stored catalog stays unchanged.

**Why this priority**: the compiler must fail closed, and a second copy of Phase Prism's game-free steps would
violate the reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; recompile Phase Prism's curriculum through the lifted steps and compare bytes and digest with
its stored resource.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g09.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** Phase Prism's curriculum, **When** it is recompiled through the lifted start draw and competitor pick,
   **Then** its bytes and pinned digest equal the stored resource.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial` (the start draw skips such draws first).
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **Two lenses of one petal count:** their amplitude and twist pairs can give the identical rim (for example twists
  12 apart with amplitudes 3, 1 and 4, 2), so no gate or shard separates them; excluded at draw time.
- **Two lenses that can swap values:** the swap is a second setting with the identical rim (counterexample 1);
  excluded at draw time.
- **A target rim with no crest or more than 12:** an even petal count at an odd twist gives a plateau, not a crest;
  redrawn (a level needs 1 … 12 gates and every crest must be a gate).
- **Lenses of even petals only:** the rim repeats every 12 spokes, so its crests come in opposite pairs; gates taken
  from the target's crests are consistent by construction.
- **A neighbouring twist or amplitude inside a window:** a second solution (counterexample 2); the repair narrows the
  window.
- **A mirror-symmetric gate set:** the mirrored twist solves too (counterexample 3); the repair adds a shard.
- **A candidate with more than one solving setting after the repair rounds, or with no separator:** rejected as
  `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose move count is outside the band's range:** rejected as `outOfBand`; one whose moves plus the
  band's slack exceed 60: `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key, mirror and admitted rotations included):**
  rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (every accepted single step from the target still
  solves).
- **A candidate the level refuses, or whose hidden target does not solve:** rejected as `invalidLevel` or
  `targetFails`; `unverified` when the witness does not replay.
- **A base above 255:** the shape's amplitudes would break the radius floor; redrawn.
- **A twist start across 0:** the dial distance takes the shorter way round the ring of 24 (`RingTurns.distance`), so
  a start at twist 22 for a target at 1 is 3 moves.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 60
  with their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0903-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G0903-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0903-003**: Each band MUST state its shape: lenses, dials and how many may be twist dials, allowed list
  sizes, the largest amplitude, shards, window half-widths, move range and budget slack, as in the band table and
  the rules of clarification 2.
- **FR-R03G0903-004**: A generated level MUST be built from a hidden target setting: lenses and the target are drawn
  under the twin exclusion; the gates are the target's crests with windows around its crest radii; shards lie clear
  of the target's sweeps; and the start is the target turned by drawn offsets at a move count in the band's range.
- **FR-R03G0903-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance.verdict`
  with every check, after the R03-G09-02 solver returns `solved` within its work budget, with the hidden target as
  its target, moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `PolarWaveglassReplay.verify` accepts.
- **FR-R03G0903-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `PolarWaveglassReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public physical judgement
  (`PolarWaveglassRim.physicalJudge`) MUST agree on the levels small enough for a
  short test (at most 4,096 settings).
- **FR-R03G0903-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G0903-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G0903-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0903-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check.
- **FR-R03G0903-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G0903-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g09.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` and `CurriculumBandFiller`, the text helpers the shared `CurriculumText`
  and the envelope the shared `CurriculumDocument`; the start draw and competitor pick (clarification 6) MUST be
  lifted into VisualCoreSimulation with `///` docs, API baseline and tests, and adopted by Phase Prism with its
  stored curriculum and digest byte-identical. The R03-G09-01 and R03-G09-02 code keeps its behaviour; new game code
  goes into new files of `PolarWaveglassCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G09-01. Moves are the witness's step count; budget = moves + slack, at most 60.
"Dials" counts adjustable dials (a petal or amplitude dial with a list of the given size, or a twist dial on the ring
of 24); "Twist" is the most of them that may be twist dials; "Amp." is the largest allowed amplitude of any lens;
"Half-width" is the drawn widening of each window below and above the target's crest radius before repair.

| Band | Lenses | Dials | Twist | List sizes | Amp. | Shards | Half-width | Moves | Slack | Largest space |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 1 (twist or amplitude) | 1 | 2–4 | 4 | 0 | 0–3 | 1–3 | 4 | 24 |
| 2 | 1 | 2 | 1 | 2–3 | 4 | 1–3 | 0–3 | 2–5 | 3 | 72 |
| 3 | 2 | 2–3 | 1 | 2–3 | 4 | 1–4 | 0–3 | 3–7 | 3 | 216 |
| 4 | 2–3 | 3 | 2 | 2–3 | 4 | 2–6 | 0–3 | 4–9 | 2 | 1,728 |
| 5 | 3–4 | 3–4 | 2 | 2–3 | 3 | 2–8 | 0–3 | 5–12 | 2 | 5,184 |

Grounding (specify-time probe on the plain rim model, seeds 3000 + band, 100 acceptances per band; planning repeats
it on the Swift compiler):

| Band | Attempts | Ambiguous | No candidate | Repaired | Largest space | Moves (median) | Most shards |
|---|---|---|---|---|---|---|---|
| 1 | 119 | 19 | 0 | 1 | 24 | 1–3 (1) | 0 |
| 2 | 104 | 4 | 0 | 10 | 72 | 2–5 (2) | 3 |
| 3 | 100 | 0 | 0 | 5 | 216 | 3–7 (5) | 4 |
| 4 | 100 | 0 | 0 | 3 | 1,728 | 4–9 (6) | 6 |
| 5 | 100 | 0 | 0 | 1 | 5,184 | 5–12 (7) | 8 |

Band 1's and band 2's ambiguous drafts needed a shard beyond the band's maximum (none in band 1). Without the two
twin rules (distinct petals, no swap) band 5 met 8 identical-rim twins in 108 drafts, which no repair can separate.
The largest space is 24 · 24 · 3 · 3 = 5,184 settings (band 5), far inside the 1,000,000 of the level rule; the
solver visits fewer than 1 + 2 · 5,184 nodes, far inside its 4,000,000, and its certificate stays below 65,536
entries. A twist dial costs at most 6 moves from its drawn offset and a list dial at most 1, so every band's largest
move count is reachable (band 1: 6 ≥ 3; band 5: 2 · 6 + 2 = 14 ≥ 12). With 4 lenses of amplitude at most 3 the base
is at most 16 · 12 + 32 = 224 ≤ 255. The medians rise strictly (1, 2, 5, 6, 7).

Measured on the Swift compiler (2026-12-11, research §Tuning): every band fills under its 2,000 attempts with no
narrowing; the stored catalog (seed "PWGLASS2") has 13 rejections in total and generated medians 1, 3, 5, 6, 7. The
first seed tried ("PWGLASS1") tied bands 1 and 2 at 2 and was replaced before the pin.

### Ideas (clarification 3)

Two authored levels open each band: band 1 `twistDial`, `amplitudeDial`; band 2 `petalDial`, `shard`; band 3
`twoModes`, `fixedLens`; band 4 `twinTwists`, `threeModes`; band 5 `fourModes`, `practice`. A `practice` level
repeats its band's ideas with a harder start. Idea use: `twistDial` by an adjustable twist; `amplitudeDial` by an
adjustable amplitude; `petalDial` by an adjustable petal count; `shard` by at least one shard; `twoModes` by 2 or
more lenses; `fixedLens` by a lens with no adjustable dial; `twinTwists` by 2 or more adjustable twists;
`threeModes` by 3 or more lenses; `fourModes` by 4 lenses. An idea is introduced at the first level of the band whose
authored levels carry its tag (the band's 2 authored levels introduce its ideas together, so the first may already
use the second's idea); `practice` is a tag only and is used by no level. Every idea a band's shape can produce is
introduced by that band's authored levels or earlier ones, so a generated level uses an untaught idea only by a
generator fault (rejected as `untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), lenses, dials, twist dials, list sizes,
  largest amplitude, shards, window half-widths, `moves` (a range within 1 … 32) and `slack` (0 … 10); the values
  are the table above.
- **Authored level:** a fixed recipe (base, lenses with start values, allowed lists and twist flags, target, gates,
  shards), an `idea` tag and a `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target, steps as (control id,
  direction) pairs, move count, changed variables, solution count, solver work), contrast (its step and judgement
  `canonicalText`), idea tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key (mirror and admitted rotations included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; planning estimates under 250 KB, and the
  generated file's byte count is recorded in the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** lenses, dials, twist dials, list sizes, largest amplitude, shards, half-widths, move range, slack,
  attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, idea, variety.
- **Start draw and competitor pick (VisualCoreSimulation, proposal):** a domain-index target, domain sizes,
  half-offsets, a move range and a random source; a goal vector and a certificate's solutions.

## Success Criteria *(mandatory)*

- **SC-R03G0903-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0903-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with `physicalJudge` agree on every level of at most
  4,096 settings.
- **SC-R03G0903-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels, and a reordered
  twin, a mirror twin and an admitted rotation twin of a catalog level are each refused as duplicates.
- **SC-R03G0903-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0903-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0903-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G0903-007**: At least 6 invalid inputs are refused with `r3-g09.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G0903-008**: The host and simulator tests pass; the CI job runs them; Phase Prism's curriculum recompiles
  byte-identically through the lifted steps; the API baseline changes only by the lifted steps; the reference
  regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `PolarWaveglassReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G09-04 and R03-G09-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 65,536 entries; at most 16 repair rounds; levels within the ranges of R03-G09-01 (base 1 … 255, 1 … 4
  lenses, petals 1 … 6, amplitude 1 … 4, twist 0 … 23, 1 … 12 gates, at most 24 shards, radii 1 … 511, budget
  1 … 60), at most 5,184 settings by the band table.

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the plain model of the committed rim (2026-12-11), which agrees with the R03-G09-01 fixtures;
the compiler tests reproduce them with the Swift solver.

1. **Two lenses that can swap.** Base 100; two lenses with allowed petals {2, 3}, amplitude 2 and twist 0 fixed;
   target petals 2 and 3. The target's crests are spokes 0, 9 and 15 with radii 164, 122 and 122. Even with exact
   windows (lo = hi) the level has 2 solutions, the target and its swap, whose 24 radii are identical, so no gate
   window and no shard can separate them. With both twist dials free and target twists 0 and 5 (2,304 settings,
   crests at spokes 1, 10 and 17) there are again exactly 2, the target and its swap. A compiler that relied on repair
   alone finds no separator and rejects every such draw as `ambiguous`; the swap rule refuses it at draw time.
2. **A neighbouring twist or amplitude inside the window.** Base 100; one lens of 3 petals (fixed), amplitude
   allowed 1 … 4 and an adjustable twist; target amplitude 3, twist 0, crests at spokes 0, 8 and 16 with radius 148.
   With windows 148 ± w the solution count is 1 for w 0 … 2, 3 for w 3 … 11 (twists 1 and 23 keep the crests on the
   same spokes at radius 145), 5 for w 12 … 15 (amplitude 4 at twists 1 and 23, radius 160) and 7 for w = 16
   (amplitudes 2 and 4 at twist 0, radii 132 and 164). A compiler with a fixed generous window would accept an
   ambiguous level; from w = 16 the repair narrows gate 0's window in 4 rounds to 146 … 159, leaving 1 solution.
3. **A mirror twin through a symmetric gate set.** Base 100; lens 0 with petals 2, amplitude 4 and twist 0, all
   fixed; lens 1 with petals 1 and amplitude 1 fixed and an adjustable twist starting at 0; target twist 3. The gates
   are spokes 0 and 12 with exact windows 175 and 153. Twist 21 (the reflection of 3) gives the same two crest radii
   and also solves, 3 steps from the start as the target is, so no window can separate them. Their rims differ in
   every sector: in sector 0 the target sweeps 170 … 175 and the twin 164 … 175, so a shard in sector 0 with band
   164 … 169 leaves exactly 1 solution. A compiler that only narrowed windows would reject or, worse, accept a level
   whose witness depends on a tie.

A fourth case is guarded by the band ranges: a generated band-4 disk whose start lies one step from its target is
rejected as `outOfBand`, so difficulty does not collapse. A tempting rule that the probe refuted: a twist shift by
24 / petals does not give the same rim for one lens (no two twists of one lens share their 24 radii), so no such
exclusion is needed.

## Rejection as a duplicate

The feature is rejected if `PolarWaveglassCore` already holds a level catalog or compiler. It does not: R03-G09-01 has
test fixtures and R03-G09-02 a solver with small test levels, and `Package.swift` declares no resources for
`PolarWaveglassCore` (checked 2026-12-11). This feature never adds a second solver, a second judgement, a second
acceptance verdict or a second catalog format beside R03-F07's records, uses the shared band assembly, filler,
manifest check, curriculum text and envelope instead of copies, and the lifted start draw and competitor pick
replace, never sit beside, the private copies in Phase Prism's compiler.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- Phase Prism's curriculum tests pass with its stored resource unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumDraw.swift`: the lifted start draw and competitor
  pick, with their tests in `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCompiler.swift`: band shapes, the seeded generator,
  the twin exclusion, the uniqueness repair, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCurriculum.swift`: the manifest and the catalog
  with its digest; `PolarWaveglassCurriculum+Authored.swift` beside it: the 10 authored levels (analyze 2026-12-11).
- `Packages/ExperiencesRound03/PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassCompilerTests.swift`,
  `PolarWaveglassCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCompiler.swift`: modify (call the lifted steps).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `PolarWaveglassCore`).
- `docs/api/` baseline: modify (the lifted steps only).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest steps): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, certificate size and repair rounds per band on the Swift compiler
  and may narrow the ranges by the fallback order of clarification 2 (never widen them).
- The math foundation's "u(t) = Σ A_i sin(ω_i t + φ_i)" is the scene's time animation of the rim; the rules judge the
  exact integer rim of R03-G09-01, whose "quantized ω_i ratios and phases" are the integer petal counts and the 24
  twist steps, so time adds no rule here.
- The exclusion of identical-rim twins is proven exhaustively for two lenses; for three or four lenses the twin rules
  plus the repair's "no separator" rejection cover any remaining twin (none met in the probe).
- Teaching notes are short English strings; localization follows the app's shared string handling later.
