# Feature Specification: R03-G10-03 — Standing Wave Garden: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g10-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-24

**Status**: Draft

**Ledger gate**: R03-G10-03 (migration ledger, game feature of experience R03-G10) · FR-R03G1003-###,
SC-R03G1003-###, T-R03G1003-###

**Input**: the archived R03-G10-03 `/speckit-specify` prompt (round3.md line 10917) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision". Product intent:
"Change boundary lengths so growing peaks lift tiny seeds into sockets."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `StandingWaveGardenCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience `r03-g10.standing-wave-garden` is
  premium; entitlement comes from the shared purchase controller, and nothing in this feature touches it. No
  advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G10-01 (pass 2026-12-24): `StandingWaveGardenLevel` (version, id, width 8 … 96; 1 … 4 walls with a position
    and a sorted allowed position list in 2 … W − 2, consecutive walls' lists at least 2 cells apart; one bed more than
    walls, each with a mode 1 … 6, a sorted allowed mode list and an amplitude 1 … 4; 1 … 12 seeds at strictly
    increasing positions, each with a socket −64 ≤ lo ≤ hi ≤ 64; 0 … 12 thorns, each on one seed with a band in
    −64 … 64; budget 1 … 60; at most 1,000,000 settings; the `certifiedImpossible` flag; reason codes
    "r3-g10.<code>"; canonical stored form and fingerprint), `GardenSetting` (wall positions and modes, with its digest
    `line` "w=…;m=…"), `StandingWaveGardenField` (the height h = A · S[q mod 48] with q = 24 · m · (X − a) / L rounded
    half away from zero over the pinned 48-entry table, height 0 on a wall, inclusive sockets, swept thorns, the
    judgement `solved`, `seedOutsideSocket`, `thornSnagged` or `impossible`, the sound prefix form, `variables`,
    `domain`, `setting(_:values:)`, `stepped`, `dialSteps`, the judgement digest over at most 4,096 boards),
    `StandingWaveGardenPlay` (wall and mode steps of 1 move; a wall stops at both ends, a mode wraps; undo, redo,
    restart, commit) and `StandingWaveGardenPuzzle` (shared puzzle contract; dial order `bed0.mode`,
    `wall0.position`, `bed1.mode`, …).
  - R03-G10-02 (pass 2026-12-24): `StandingWaveGardenSolver` (`solve(_:start:budget:)` over the adjustable dials with
    the shared `ProductSearch` and the prefix judgement; result `solved`, `trivial`, `unsolvable` or `undecided`; the
    witness `GardenWitness` with target, moves, changed variables, `solutionCount`, `isUnique`, work and a refutation
    certificate of at most 65,536 entries; a contrast `GardenContrast`; `defaultBudget` 4,000,000 nodes) and
    `StandingWaveGardenReplay` (`digest`, `actions(for:)`, `verify`, `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`); `CurriculumAcceptance` with `CurriculumSolveSummary`; `CurriculumBandAssembly`,
  `CurriculumBandFiller`, `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` and
  `CurriculumDraw` (`start`, `competitor`); `CanonicalJSON`; `SeededRandom` with its choice helpers (`int`,
  `partialShuffle`) and `SeedDerivation`; VisualCoreMath (`StableHash`, `RingTurns`, `CyclicProfile`).
- **Reuse (owner ruling 2026-12-03).** A read-only audit of the nine committed round-three compilers (2026-12-24) found
  game-free blocks that Polar Waveglass's compiler already holds as the third to ninth copy and that a Standing Wave
  Garden compiler would copy once more: the uniqueness-repair loop (Bessel Fountain, Phase Prism, Polar Waveglass, and
  an older form in Color Alchemy Spires and Gradient Locksmith); the domain-index vector of a setting (Bessel
  Fountain, Phase Prism, Polar Waveglass); the acceptance call built from a solver witness (seven copies); the least
  fingerprint over a level's symmetry images (Gradient Locksmith, Phase Prism, Polar Waveglass); the whole-catalog
  driver that joins the bands and refuses a cross-band duplicate geometry key (eight copies); and the stored-document
  decode that maps the shared document errors, rebuilds the catalog and refuses a digest mismatch (nine copies).
  These six are lifted into VisualCoreSimulation as a proposal (clarification 6); Polar Waveglass adopts them with its
  stored curriculum byte-identical, and Standing Wave Garden uses them.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (rippling 3D membrane meshes, glowing resonant crest lines, analytic
  oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G10-04 (scene
  compiler) and R03-G10-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or
  screenshot is claimed here.

## Clarifications

### Session 2026-12-24 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit a8558af4e and on a
plain Python model of the committed field (the pinned table, the phase index, walls at rest, inclusive sockets, swept
thorns, walls that stop and modes that wrap). The model reproduces all 71 committed facts it was checked against: the
setting counts of the ten R03-G10-01 fixtures (675, 10, 20, 675, 1, 15, 24, 200, 40, 118,098); `fx-small` unique at 4
steps (bed0.mode −1, wall0 +1, wall1 +1, bed2.mode +1) with contrast bed0.mode +1 → seedOutsideSocket(0, 18);
`cx-one-mode` unsolvable (10 refuted); `tuned` unique at 3 steps; `cx-thorn` unsolvable (675 refuted); `swg-still`
trivial; `swg-rest` 2 solutions; `swg-four` unsolvable (118,098); and the kind, count, moves, pruned and plain work of
the 22 pinned solver levels of R03-G10-02. Rule facts used below:

- **Mirror.** The reflection X → W − X (walls and seeds mirrored, beds reversed) maps every height exactly only when
  no seed lies on a rounding tie of the phase index. Ties arise only in beds of length 16, 32, 48, 64 and 80, because
  rounding half away from zero is not symmetric: 288 of the 26,226 (length, mode, position) triples change height
  under the mirror, all on ties. Of 900 random levels, every tie-free level whose modes are all odd mapped onto
  itself with the same windows, and every tie-free one whose modes are all even mapped with windows and thorns negated;
  with mixed parity 53 of 300 mapped.
- **A thorn is a socket clip.** Over 1,081,665 (band, height) pairs, a thorn band containing 0 is always brushed, a
  band with lo > 0 is brushed exactly when h ≥ lo and a band with hi < 0 exactly when h ≤ hi. Reversing a level's
  thorn order changes no solution set (300 levels).
- **Exact sockets.** Heights never exceed 64 in size (4 · 16). With every socket exact (lo = hi = the target's
  height), the solving settings are exactly the settings with the target's height vector (5,590 of 5,590 targets over
  every setting of 200 random levels). A second setting with the same height vector is an **identical-outcome twin**:
  no socket and no thorn can separate it. Twins arise from a mode alone, a wall alone and, in 7 … 9 of 300 drafts per
  band, only from a wall and a mode changing together.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G10-04 and later. D3 resource caps do not arise.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `StandingWaveGardenCore`
    (`StandingWaveGardenCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it, checks the schema and the digest, and refuses a mismatch with `r3-g10.curriculum`. A host test
    recompiles from the manifest, one band per test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, by the rules below and the "Band shapes" table.
  - Drawn in this order within the band's shape: the wall count, the width, the dial count; which dials turn (bed modes
    and walls in garden order, within the shape's wall-dial and mode-dial caps); the target wall positions (every bed
    at least 4 cells); for an adjustable wall a contiguous allowed list of the drawn size containing the target; per
    bed a target mode 1 … 6 and amplitude, and for an adjustable mode a sorted allowed list of the drawn size
    containing the target; the seeds (one strictly inside every bed whose mode turns, the rest drawn among the free
    cells, sorted).
  - **Twin exclusion at draw time:** every setting of the draft is enumerated (at most 3,072 by the band table) and
    the draft is redrawn when any setting other than the target has the target's height vector.
  - **Early-band guards:** bands that do not yet teach an idea redraw a draft that would use it (a seed inside an
    adjustable wall's span before band 4; a socket wholly below 0 before band 2; a socket containing 0 before band 3).
  - **Sockets:** each the target's height widened below and above by half-widths drawn from the shape, clamped to
    −64 … 64.
  - **Thorns (aimed):** per drawn thorn a seed and a height hc that the seed reaches in some setting whose other seeds
    sit in their sockets and that lies beyond the target's height (none: the thorn is skipped); the band runs from
    between the target's height and hc up to hc plus 0 … 4 (mirrored below 0), and the seed's socket is widened to hc
    so that the thorn alone refutes that setting. **Rejected:** thorns drawn a fixed gap beyond the target (the model
    found only 13 of 137 … 22 of 289 such thorns refuting anything: decoration, not a rule).
  - **Start:** the target moved by drawn offsets on the domain indices through the shared `CurriculumDraw.start`
    (64 tries): a mode by −⌊|allowed| / 2⌋ … ⌊|allowed| / 2⌋ positions (cyclic), a wall by −(|allowed| − 1) …
    |allowed| − 1; the shared draw takes every index modulo its list size (plan-time correction of 2026-12-24: the
    committed `CurriculumDraw.start` wraps, and any index of a wall's list is a valid start position, so the draw
    stays shared; the wall's distance is still measured on the line by `dialSteps`, walls never wrap in play). A
    draw equal to the target or that already solves is skipped; the first whose `dialSteps` to the target lies in the
    band's move range is the start; none: `noCandidate`.
  - **Uniqueness repair:** while the solver reports more than one solving setting, the competitor is the first
    solution other than the target in `witness.certificate.solutions` (odometer order, `CurriculumDraw.competitor`);
    the lowest seed whose competitor height differs from the target's has its socket narrowed to exclude the
    competitor's height (the target's stays inside). A thorn at that height would make the same cut, so the repair
    never adds one. At most 16 rounds; a candidate still ambiguous, or one with no differing seed (a twin the draw rule
    missed), is rejected as `ambiguous`; one without a certificate as `uncertified`.
  - **Fallback (planning probe):** if a band's `ambiguous`, `uncertified` or `noCandidate` rejections keep it from
    filling within its attempts, the probe narrows that band in this order: fewer dials, fewer seeds, shorter allowed
    lists; the narrowed values are recorded in research and in the table here. No band is ever widened beyond the
    R03-G10-01 limits.
  - **Rejected:** sockets drawn independently of a target (most draws are unsolvable); repair alone without the twin
    rule (in the model's probe without it, 13, 23, 36, 43 and 77 candidates per band of 100 were ambiguous).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (width, walls with start positions and allowed lists, beds with start modes,
    allowed lists and amplitudes, seeds with sockets, thorns, the target) and a note of at most 80 characters.
    Authored levels pass every check and have at most 3,072 settings, like the band table (so the brute force of
    FR-R03G1003-006 covers them); a failing one refuses the whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `swg-001` … `swg-100` (`CurriculumText.levelID(prefix: "swg", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the target's `GardenSetting.line` ("w=…;m=…").
  - The geometry key is the `CanonicalJSON` fingerprint of the level without id and budget, thorns sorted by
    (seed, lo, hi), taken as the smallest over the level and its mirror image (X → W − X; walls, seeds and allowed
    positions mirrored, beds and their lists reversed; windows and thorns kept when every allowed mode of the level
    is odd and negated, lo … hi becoming −hi … −lo, when every one is even; a level with modes of both parities has
    no mirror image), **the mirror counted only when it is an exact isomorphism**: every setting of the level and its
    image gives the same height vector (seeds in mirrored order, heights negated for even modes), which the key
    checks by enumeration (at most 3,072 settings). Listing thorns
    in another order is the same puzzle too. Walls and seeds are ordered by position and have no other freedom.
    **Rejected:** a mirror counted unconditionally (counterexample 3 merges a solvable level with an unsolvable one).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: World w (1 … 10) of the archive is the first or
  second half of band ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the stored 0-based index)
  and its tier, equal to the world.
  - The archive's distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4) become the band dial counts 1, 2,
    2 … 3, 3 and 3 … 4; its depth caps per world (14, 18, … 50 moves) stay upper limits that every band's moves
    (at most 12) respect.
  - The archived per-level seeds and "harmonic field config" indices name nothing in the committed rules; they are
    provenance only. Generation seeds come from the manifest seed through `SeedDerivation`.
  - **Rejected:** one generator seed per archived level (it would tie the catalog to 100 unrelated strings and defeat
    the band's attempt loop).
- Q: What is lifted into VisualCore? → A: Six game-free compiler steps, as a proposal; exact names and shapes are
  settled at clarify and plan.
  - The uniqueness-repair loop: given a probe closure (unique, not solved, invalid, uncertified, or ambiguous with the
    goal and the certificate's solutions) and a repair closure, at most a fixed number of rounds, returning the
    repaired recipe or a `CurriculumRejection`.
  - The domain-index vector: a setting's values as indices into their domain lists, nil if any value is outside.
  - The acceptance from a witness: the kind, the witness's certified, unique, target, move-count and contrast facts,
    the band's moves and slack, the largest budget and a rebudget-and-replay closure, through the committed
    `CurriculumAcceptance.verdict`.
  - The least fingerprint over a sequence of images (the min over their `CanonicalJSON` fingerprints).
  - The whole-catalog driver: the bands compiled in order, entries joined, rejections summed, a geometry key repeated
    across bands refused as `exhausted(band:level:["duplicate": 1])`.
  - The stored-document decode: `CurriculumDocument.decoded`, the shared errors mapped through a failure protocol, the
    entries converted and the catalog rebuilt by closures, the digest compared.
  - Polar Waveglass adopts all six with its draw order unchanged, so its stored curriculum and digest stay
    byte-identical; Standing Wave Garden uses them; the other compilers keep their copies in this feature (adoption is
    optional work admitted only by analyze).
  - **Rejected:** a generic compiler (each game's recipe, twin rule, repair and witness differ); a tenth copy of these
    steps in `StandingWaveGardenCore`.

### Session 2026-12-24 (clarify; resolved autonomously from the committed code)

- Q: What exactly are the six lifted steps, named and shaped against the committed shared signatures? → A: Six
  additions to VisualCoreSimulation, each with `///` docs, tests and baseline lines (proposal; plan fixes the files):
  - `CurriculumRepair.repaired<Recipe>(_ recipe: Recipe, maxRounds: Int, probe: (Recipe) ->
    Result<CurriculumProbe, CurriculumRejection>, repair: (Recipe, _ competitor: [Int]) -> Recipe?) ->
    Result<Recipe, CurriculumRejection>` with `enum CurriculumProbe { case settled; case ambiguous(goal: [Int],
    solutions: [[Int]]) }`. Each round calls `probe` (a failure, such as "invalidLevel" or "uncertified", is returned
    as is; `settled` returns the recipe); for `ambiguous`, the round limit, `CurriculumDraw.competitor(goal:solutions:)`
    and `repair` each give "ambiguous" when they fail. This is Polar Waveglass's `repaired` (compiler :409-438) with
    the game's level build, solve, domain vector and repair moved into the closures, so its results are unchanged.
  - `CurriculumDraw.indices(values: [Int], domains: [[Int]]) -> [Int]?`: the index of each value in its domain list;
    nil when the counts differ or a value is missing (Polar Waveglass's `domainVector` :442-455 after it reads the
    values of its variables).
  - `CurriculumAcceptance.accept<Witness>(_ witness: Witness?, kind: CurriculumSolveKind, summary: (Witness) ->
    CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int, largestBudget: Int, replays: (Witness) -> Bool) ->
    Result<Witness, CurriculumRejection>`: for `solved` with a witness, the committed `verdict` over
    `summary(witness)` and `replays(witness)`, giving the witness on acceptance; otherwise the not-solved summary
    (certified nil, not unique, target nil, 0 moves, no contrast) through `verdict`, falling back to the kind's raw
    value (Polar Waveglass's `accept` :476-512 after its target and solve checks, which stay in the game).
  - `CanonicalJSON.leastFingerprint<Value: Encodable>(_ images: [Value]) -> String?`: the smallest
    `fingerprint` of the images as strings; nil for none (Polar Waveglass's `geometryKey` :524-533 over its images).
  - `CurriculumBandAssembly.joinBands<Entry, Failure: CurriculumFillFailure>(bandCount: Int, as: Failure.Type,
    band: (Int) throws(Failure) -> (entries: [Entry], rejections: [String: Int]), key: (Entry) -> String,
    position: (Entry) -> (band: Int, level: Int)) throws(Failure) -> (entries: [Entry], rejections: [String: Int])`:
    bands in order, entries joined, rejections summed, a key repeated across the catalog thrown as
    `Failure.exhausted(band:level:rejections: ["duplicate": 1])` for the later entry (Polar Waveglass's `compile`
    :664-680).
  - `protocol CurriculumStoreFailure: Error { static var resource: Self; static func schema(_ found: Int) -> Self;
    static var digest: Self }` and `CurriculumDocument.decodeCatalog<Catalog, Failure: CurriculumStoreFailure>(_ data:
    Data, schema: Int, as: Failure.Type, build: (CurriculumDocument<Entry>) throws(Failure) -> Catalog,
    digest: (Catalog) -> String) throws(Failure) -> Catalog`: the committed `decoded(_:schema:)`, its two errors
    mapped, the catalog built by the game, and `.digest` when `digest(catalog)` differs from the stored digest
    (Polar Waveglass's `decode` :472-486; the game's error enum conforms through its existing `resource`,
    `schema(_:)` and `digest` cases).
  - Polar Waveglass's compiler and curriculum call all six; its stored curriculum, digest and every test stay
    unchanged, which proves the behaviour. Rejected: protocols over game settings (each game's setting differs);
    lifting the authored check, the candidate pipeline or the entry placement in this feature (each is mostly game
    glue; the audit rated them partial and they stay optional work admitted only by analyze).
- Q: Exactly how does the compiler call the shared acceptance with `StandingWaveGardenSolver`? → A: After two game
  checks (the target is a board of the level and `StandingWaveGardenField.judge` gives `solved`, else "targetFails";
  a thrown level or solver error gives "invalidLevel"), `StandingWaveGardenSolver.solve(level, start: nil, budget:
  4_000_000)` and the lifted `accept`: the witness of `.solved`, nil for `.trivial`, `.unsolvable` and `.undecided`;
  `summary` with `certified` = the witness's certificate is not nil, `unique` = `solutionCount == 1`,
  `targetMatches` = witness target equals the hidden target, `moveCount` = witness moves, `hasContrast` = contrast
  is not nil; `largestBudget` = 60; `replays` rebuilds the level with budget `moveCount + slack` and returns
  `StandingWaveGardenReplay.verify`. Rejected: a garden-only acceptance list (it would copy the shared order and keys).
- Q: Where do generation seeds come from? → A: The manifest seed (UInt64) through the committed shared
  `CurriculumBandFiller` (FR-R03G1003-012): `SeedDerivation.derive(seed, index:)` by the global level index
  (band · 20 + position), then `derive(_:index:)` per attempt, feeding `SeededRandom(seed:)`
  (`CurriculumBandFiller.swift:107-111`); the archived per-level seeds are provenance only. Rejected: system random,
  the clock, one stored seed per level.
- Q: What is the stored JSON schema? → A: The committed generic `CurriculumDocument<Entry>` (schema 1, `id`, `seed` as
  16 lowercase hex digits through `CurriculumText.seedHex`, `entries`, `digest`, `rejections`) encoded with
  `CanonicalJSON.encoder` like Polar Waveglass's resource, at
  `Packages/ExperiencesRound03/StandingWaveGarden/Core/Resources/StandingWaveGardenCurriculum.json` and copied as a
  target resource; an entry holds the band, index, authored flag, idea, note, world and tier, the level in its
  committed Codable form (which carries the start), the witness (target line, steps, move count, changed variables,
  solution count, work) and the contrast (its step and judgement text). Decoding uses the lifted `decodeCatalog`; a
  schema other than 1 or a digest mismatch is refused with `r3-g10.curriculum`. Rejected: a garden-only document type.
- Q: Which input, camera, gesture, geometry, shading, persistence and D3 questions apply here, and how is the twin
  rule computed? → A: None of the former. The compiler is pure CPU logic; geometry and normals belong to R03-G10-04,
  shading to R03-G10-05, input, camera and gesture timing to R03-G10-06, persistence to R03-G10-08 and device
  resource caps to the D1–D3 campaign after ImplementationLock-100. The twin rule and the exact-mirror check read
  `StandingWaveGardenField.readout(level, setting).heights` for every setting of the level's adjustable dials (at
  most 3,072 by the band table, each O(seeds)); the only other memory bound is the solver's (65,536 certificate
  entries). Rejected: a second height function in the compiler (the field is the one truth).

## Product meaning

A player of Standing Wave Garden meets 100 gardens in a fixed order. Each garden is a row of membrane beds between
movable walls; moving a wall changes the boundary lengths, so the standing waves' crests slide under tiny seeds and
lift them, and a bed's mode sets how many half-waves ring across it. A garden is solved when every seed sits in its
socket at once and no seed's rise brushes a thorn. The first gardens teach one idea at a time: one wall, one mode; a
thorn and a seed pressed down by a trough; two walls and a seed that must stay at rest; a seed that a wall can cross
and two modes; then four walls in a practice band. Every garden solves within its move budget, has exactly one
solving setting, and differs from every other garden even when mirrored or listed in another order. The same catalog
appears on every device because it is compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 gardens (Priority: P1)

The player opens Standing Wave Garden and finds 100 gardens in 5 bands of 20, from one wall or one mode to four walls
with several dials, narrow sockets and thorns. Each garden solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `StandingWaveGardenReplay.verify` and its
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

### User Story 3 - Each garden is unique, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its adjustable dials, proven by the
solver's refutation certificate and re-checked from the level alone; a contrasting wrong step that the field judges;
and a move count within its band's range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial garden breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`StandingWaveGardenReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored gardens written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated gardens fill the rest and use only ideas already taught.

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
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The repair
loop, domain-index vector, acceptance call, least fingerprint, catalog driver and stored-document decode are shared,
and Polar Waveglass's stored catalog stays unchanged.

**Why this priority**: the compiler must fail closed, and a further copy of Polar Waveglass's game-free steps would
violate the reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; recompile Polar Waveglass's curriculum through the lifted steps and compare bytes and digest
with its stored resource.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g10.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** Polar Waveglass's curriculum, **When** it is recompiled and reloaded through the lifted steps, **Then**
   its bytes and pinned digest equal the stored resource.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial` (the start draw skips such draws first).
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **An identical-outcome twin** (another setting with the target's every height, counterexample 1): no socket or
  thorn separates it; redrawn at draw time, and `ambiguous` if one ever reaches the repair.
- **A neighbouring wall or mode inside a generous socket:** extra solutions (counterexample 2); the repair narrows the
  socket of the lowest seed that tells them apart.
- **A mirror that is not exact** (a seed on a rounding tie in a bed of length 16, 32, 48, 64 or 80): the mirror image
  is not the same puzzle (counterexample 3); the geometry key ignores the mirror for such a level.
- **A seed on a wall:** height 0 whatever the modes; a socket around 0 makes it a resting seed (idea `restingSeed`),
  allowed from band 3.
- **A wall start offset beyond its list:** the shared draw wraps the index modulo the list size (any listed position
  is a valid start); walls never wrap in play, so the dial distance is the plain index difference.
- **A thorn with no height to aim at** (no reachable setting puts the seed beyond its target with the other seeds in
  their sockets): the thorn is skipped, so a band's thorn count is an upper bound.
- **A candidate with more than one solving setting after the repair rounds, or with no differing seed:** rejected as
  `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate (the band table keeps every space at most 3,072 settings).
- **A candidate whose move count is outside the band's range:** rejected as `outOfBand`; one whose moves plus the
  band's slack exceed 60: `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key, exact mirror and thorn order included):**
  rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast`.
- **A candidate the level refuses, or whose hidden target does not solve:** rejected as `invalidLevel` or
  `targetFails`; `unverified` when the witness does not replay.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 60
  with their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1003-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1003-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1003-003**: Each band MUST state its shape: wall count, width, dials and how many may be wall or mode
  dials, allowed list sizes, the largest amplitude, seeds, thorns, socket half-widths, the ideas it allows, move range
  and budget slack, as in the band table and the rules of clarification 2.
- **FR-R03G1003-004**: A generated level MUST be built from a hidden target setting: walls, beds and seeds are drawn
  under the twin exclusion; each socket lies around the target's height; each thorn is aimed beyond the target's
  rise; and the start is the target moved by drawn offsets at a move count in the band's range.
- **FR-R03G1003-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance.verdict`
  with every check, after the R03-G10-02 solver returns `solved` within its work budget, with the hidden target as its
  target, moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `StandingWaveGardenReplay.verify` accepts.
- **FR-R03G1003-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `StandingWaveGardenReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public physical judgement
  (`StandingWaveGardenField.physicalJudge`) MUST agree on the levels small enough for a short test (at most 4,096
  settings, which by the band table is every level).
- **FR-R03G1003-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G1003-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1003-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1003-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check.
- **FR-R03G1003-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1003-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g10.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` and `CurriculumBandFiller`, the start draw and competitor pick the shared
  `CurriculumDraw`, the text helpers the shared `CurriculumText` and the envelope the shared `CurriculumDocument`; the
  six steps of clarification 6 MUST be lifted into VisualCoreSimulation with `///` docs, API baseline and tests, and
  adopted by Polar Waveglass with its stored curriculum and digest byte-identical. The R03-G10-01 and R03-G10-02 code
  keeps its behaviour; new game code goes into new files of `StandingWaveGardenCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G10-01. Moves are the witness's step count; budget = moves + slack, at most 60.
"Dials" counts adjustable dials, with the most of them that may be walls or modes; "Wall list" and "Mode list" are
the allowed list sizes of an adjustable dial; amplitudes are 1 … 4 in every band; "Half-width" is the drawn widening
of each socket below and above the target's height before repair; "Allowed" names the ideas a band may use beyond
`wallDial` and `modeDial` (the early-band guards of clarification 2).

| Band | Walls | Width | Dials (walls ≤ / modes ≤) | Wall list | Mode list | Seeds | Thorns | Half-width | Moves | Slack | Largest space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 12–24 | 1 (1 / 1) | 2–4 | 2–3 | 1–2 | 0 | 0–3 | 1–3 | 4 | 4 | — |
| 2 | 1–2 | 16–32 | 2 (1 / 1) | 3–6 | 2–4 | 2–3 | 1–2 | 1–4 | 2–5 | 3 | 24 | thorn, trough |
| 3 | 2 | 24–48 | 2–3 (2 / 1) | 5–8 | 2–4 | 3–5 | 1–3 | 1–4 | 3–7 | 3 | 256 | + restingSeed, twoWalls |
| 4 | 2–3 | 32–64 | 3 (2 / 2) | 4–8 | 3–5 | 4–6 | 1–3 | 1–5 | 4–9 | 2 | 320 | + bedChange, twoModes |
| 5 | 3–4 | 48–96 | 3–4 (3 / 2) | 5–8 | 3–6 | 5–8 | 2–4 | 1–5 | 5–12 | 2 | 3,072 | + fourWalls |

Grounding (specify-time probe on the plain field model, seeds 3000 + band, 100 acceptances per band, twin rule and
aimed thorns on; planning repeats it on the Swift compiler):

| Band | Attempts | Ambiguous | No candidate | Repaired | Largest space | Moves (median) | Most thorns |
|---|---|---|---|---|---|---|---|
| 1 | 102 | 0 | 2 | 4 | 4 | 1–3 (1) | 0 |
| 2 | 100 | 0 | 0 | 16 | 24 | 2–5 (3) | 2 |
| 3 | 101 | 0 | 1 | 27 | 192 | 3–7 (4) | 3 |
| 4 | 100 | 0 | 0 | 28 | 256 | 4–9 (5) | 3 |
| 5 | 100 | 0 | 0 | 33 | 1,512 | 5–12 (7) | 4 |

The twin rule redrew 38, 38, 51, 47 and 65 drafts per band; the repair needed at most 3 rounds (cap 16); the largest
solver work was 343 nodes and the largest certificate 287 entries. Of the thorns placed, 39 of 43, 38 of 43, 37 of 44
and 51 of 57 in bands 2 … 5 refute a setting the sockets alone would accept; about a third of those bands' levels
carry one. No `untaught`, `trivial`, `outOfBand` or `noContrast` rejection occurred. The largest space is 8³ · 6 =
3,072 settings (band 5 bound), inside the judgement digest's 4,096 boards and far inside the 1,000,000 of the level
rule; the solver visits fewer than 1 + 2 · 3,072 nodes, far inside its 4,000,000, and its certificate stays below
65,536 entries. Every band's largest move count is reachable (band 1: a list of 4 gives 3; band 5: three walls of 8
give 21). The medians rise strictly (1, 3, 4, 5, 7; over the first 18 of each band 1, 3, 4, 6, 7.5). The probe's draw
order is a proposal; the Swift compiler's own draws and attempt counts are measured at planning and recorded in
research §Tuning.

### Ideas (clarification 3)

Two authored levels open each band: band 1 `wallDial`, `modeDial`; band 2 `thorn`, `trough`; band 3 `restingSeed`,
`twoWalls`; band 4 `bedChange`, `twoModes`; band 5 `fourWalls`, `practice`. A `practice` level repeats its band's
ideas with a harder start. Idea use: `wallDial` by an adjustable wall; `modeDial` by an adjustable mode; `thorn` by at
least one thorn; `trough` by a seed whose socket lies wholly below 0 (hi < 0); `restingSeed` by a seed whose socket
contains 0 (lo ≤ 0 ≤ hi); `twoWalls` by 2 or more adjustable walls; `bedChange` by a seed lying strictly between the
first and last allowed positions of an adjustable wall, or on one of them, so that it can stand on that wall or change
bed; `twoModes` by 2 or more adjustable modes; `fourWalls` by 4 walls. An idea is introduced at the first level of the
band whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together, so the first may
already use the second's idea); `practice` is a tag only and is used by no level. Every idea a band's shape can
produce is introduced by that band's authored levels or earlier ones, so a generated level uses an untaught idea only
by a generator fault (rejected as `untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), wall counts, widths, dials with wall-dial
  and mode-dial caps, wall and mode list sizes, the largest amplitude, seeds, thorns, socket half-widths, allowed
  ideas, `moves` (a range within 1 … 32) and `slack` (0 … 10); the values are the table above.
- **Authored level:** a fixed recipe (width, walls with start positions and allowed lists, beds with start modes,
  allowed lists and amplitudes, seeds with sockets, thorns, the target), an `idea` tag and a `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target, steps as (control id,
  direction) pairs, move count, changed variables, solution count, solver work), contrast (its step and judgement
  `canonicalText`), idea tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level with an identical-outcome twin;
- two levels with the same fingerprint or geometry key (exact mirror and thorn order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** walls, widths, dials and caps, list sizes, amplitude, seeds, thorns, half-widths, allowed ideas,
  move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, idea, variety.
- **Lifted steps (VisualCoreSimulation, proposal):** the repair loop, the domain-index vector, the acceptance from a
  witness, the least fingerprint over images, the catalog driver and the stored-document decode.

## Success Criteria *(mandatory)*

- **SC-R03G1003-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1003-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with `physicalJudge` agree on every level.
- **SC-R03G1003-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels; a thorn-reordered
  twin and an exact mirror twin of a catalog level are each refused as duplicates, and the level of counterexample 3
  and its inexact mirror get different keys.
- **SC-R03G1003-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1003-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1003-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1003-007**: At least 6 invalid inputs are refused with `r3-g10.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G1003-008**: The host and simulator tests pass; the CI job runs them; Polar Waveglass's curriculum
  recompiles and reloads byte-identically through the lifted steps; the API baseline changes only by the lifted steps;
  the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `StandingWaveGardenReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G10-04 and R03-G10-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 65,536 entries; at most 16 repair rounds; at most 3,072 settings per level by the band table; levels within
  the ranges of R03-G10-01 (width 8 … 96, 1 … 4 walls, modes 1 … 6, amplitudes 1 … 4, 1 … 12 seeds, 0 … 12 thorns,
  windows and bands in −64 … 64, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the plain model of the committed field (2026-12-24), which agrees with the R03-G10-01 and
R03-G10-02 fixtures; the compiler tests reproduce them with the Swift solver.

1. **An identical-outcome twin no repair separates.** (a) Width 40, one wall allowed 18 … 22 (start 20), both beds at
   mode 1 fixed and amplitude 4, seeds at 1 and 39: all 5 settings give heights (8, 8), so with exact sockets all 5
   solve, the solver reports the level trivial from a start at 18, and the repair finds no differing seed. (b) Width
   12, one wall allowed 5 … 7, bed 0 with modes {1, 3, 5} and amplitude 4, bed 1 at mode 2 fixed and amplitude 2,
   seeds at 1 and 9: modes 1 and 5 both give (32, 0) at wall 6 and mode 3 gives (64, 0); with exact sockets 2 of the 9
   settings solve, (6; 1, 2) and (6; 5, 2), and from the start (5; 3, 2) both cost 2 steps, so the witness lands on
   the target only by the tie-break. A compiler that relied on repair alone rejects such drafts as `ambiguous` or,
   with a lucky tie-break, would accept a level with two solutions; the twin rule refuses them at draw time.
2. **A neighbouring wall or mode inside a generous socket.** The `fx-small` fixture with every socket set to its
   solution's height (42, 22, 30, 52) widened by ± w: the solution count is 1 for w 0 … 3, 4 for w 4 … 5, 7 for
   w 6 … 7, 30 at w 8, 36 at w 9, 64 for w 10 … 11, 108 for w 12 … 17, and all 675 from w 92. A compiler with a fixed
   generous socket would accept an ambiguous level; the repair restores uniqueness in 1 round at w 4, 3 at w 6, 6 at
   w 8 and 7 at w 16 (final sockets 40 … 44, 6 … 25, 14 … 46, 36 … 59), keeping the target every time.
3. **A mirror key that merges a solvable level with an unsolvable one.** Width 34, one wall allowed 16 … 18 (start
   16), bed 0 with modes {1, 3} and amplitude 4, bed 1 at mode 1 fixed and amplitude 4, one seed at 1 with socket
   16 … 16. The level has exactly 1 solution, (16; 1, 1). Its naive mirror has 0 solutions: in a bed of length 16 the
   phase index is 2 at x = 1 (1.5 rounds up) but 23 at x = 15 (22.5 rounds up, where the mirror needs 22). A geometry
   key that always took the mirror would give both the same key and refuse the solvable level as a duplicate of an
   unsolvable one, or accept an unsolvable twin as a distinct level; the exact-mirror check keeps their keys apart.

A fourth case is guarded by the committed `cx-thorn` fixture: its thorn (band 8 … 12) is clear of the seed's final
height 22 but not of its rise 0 … 22, so 0 of its 675 settings solve; aimed thorns lie beyond the target's rise by
construction, so a generated thorn never snags the target. Polar Waveglass's third case (a twin only a shard can
separate) has no analogue here: a thorn is exactly a socket clip, and exact sockets separate every pair of settings
whose heights differ.

## Rejection as a duplicate

The feature is rejected if `StandingWaveGardenCore` already holds a level catalog or compiler. It does not:
R03-G10-01 has test fixtures and R03-G10-02 a solver with small test levels, `Core/` holds Field, Level, Play,
Puzzle, Replay and Solver only, and `Package.swift` declares no resources for `StandingWaveGardenCore` (checked
2026-12-24). This feature never adds a second solver, a second judgement, a second acceptance verdict or a second
catalog format beside R03-F07's records, uses the shared band assembly, filler, manifest check, draw, curriculum text
and envelope instead of copies, and the six lifted steps replace, never sit beside, the private copies in Polar
Waveglass's compiler and curriculum.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- Polar Waveglass's curriculum tests pass with its stored resource unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/`: the six lifted steps (new files or extensions of the committed
  curriculum files, settled at plan), with their tests in `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCompiler.swift`: band shapes, the seeded
  generator, the twin exclusion, aimed thorns, the uniqueness repair, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCurriculum.swift`: the manifest and the
  catalog with its digest; `StandingWaveGardenCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/Resources/StandingWaveGardenCurriculum.json`: the stored
  catalog.
- `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenCompilerTests.swift`,
  `StandingWaveGardenCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCompiler.swift` and `PolarWaveglassCurriculum.swift`:
  modify (call the lifted steps).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `StandingWaveGardenCore`).
- `docs/api/` baseline: modify (the lifted steps only).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest steps): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search. Solutions are counted by setting
  (R03-G10-01 clarification 5), so an identical-outcome twin is a second solution.
- A short probe in planning measures solver work, certificate size and repair rounds per band on the Swift compiler
  and may narrow the ranges by the fallback order of clarification 2 (never widen them).
- The math foundation's "u(t) = Σ A_i sin(ω_i t + φ_i)" is the scene's time animation of the membranes; the rules
  judge the exact integer field of R03-G10-01, whose "quantized ω_i ratios and phases" are the integer modes and the
  48-step phase table, so time adds no rule here.
- The twin rule is exact by enumeration for every level of the band table (at most 3,072 settings).
- Teaching notes are short English strings; localization follows the app's shared string handling later.
