# Feature Specification: R03-G11-03 — Sinewave Sculptor: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g11-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G11-03 (migration ledger, game feature of experience R03-G11) · FR-R03G1103-###,
SC-R03G1103-###, T-R03G1103-###

**Input**: the archived R03-G11-03 `/speckit-specify` prompt (round3.md line 11982) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision". Product intent:
"Add harmonics to shape a luminous loop into a specified silhouette."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `SinewaveSculptorCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. The experience `r03-g11.sinewave-sculptor` is
  premium; entitlement comes from the shared purchase controller, and nothing in this feature touches it. No
  advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G11-01 (pass): `SinewaveSculptorLevel` (version 1; id a slug of 1 … 32 characters; 1 … 6 harmonics, each
    with a frequency −6 … 6 other than 0 and distinct from the earlier ones, a sorted allowed amplitude list within
    0 … 8 holding the start amplitude and a value above 0, and a sorted allowed phase list within 0 … 23 holding the
    start phase; reach — the sum of the largest allowed amplitudes — at most 16; 1 … 8 windows and 0 … 8 voids, each
    an inclusive box within −512 … 512; budget 1 … 60; at most 1,000,000 settings; the `certifiedImpossible` flag;
    reason codes "r3-g11.<code>"; canonical stored form and fingerprint), `LoopSetting` (every harmonic's amplitude
    and phase, with its digest `line`), `SinewaveSculptorLoop` (24 integer samples x_j = Σ a · C[f · j + p],
    y_j = Σ a · C[f · j + p − 6] over the pinned 24-entry cosine table C = 32, 31, 28, 23, 16, 8, 0, −8, …; the
    windows met in order by distinct samples from any start through the shared `CyclicOrder`; void contacts by closed
    edges through the shared `GridBox2.meetsSegment`; the judgement `solved`, `missedWindow`, `voidTouched` or
    `impossible`; the sound prefix form; `variables` in the order `harmonic0.amplitude`, `harmonic0.phase`, …;
    `domain`, `setting(_:values:)`, `stepped`, `dialSteps`; the judgement digest over at most 4,096 settings),
    `SinewaveSculptorPlay` (amplitude steps stop at both ends, phase steps wrap on their allowed list; undo, redo,
    restart, commit) and `SinewaveSculptorPuzzle` (shared puzzle contract, rules id "r03-g11-sinewave-sculptor").
  - R03-G11-02 (pass): `SinewaveSculptorSolver` (`solve(_:start:budget:)` over the adjustable dials with the shared
    `CheapestDialSearch.run` and `ProductSearch`; result `solved`, `trivial`, `unsolvable` or `undecided`; the witness
    `SculptorWitness` with target, moves, changed variables, `solutionCount`, `isUnique`, work, a refutation
    certificate of at most 65,536 entries, a contrast `SculptorContrast` and `contradictsFlag`; `defaultBudget`
    4,000,000 nodes) and `SinewaveSculptorReplay` (`digest`, `actions(for:)`, `verify`, `verifyCertificate`,
    `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`); `CurriculumAcceptance` (`verdict`, and `accept` lifted at R03-G10-03) with
  `CurriculumSolveSummary`; `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller`, `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog` and the
  `CurriculumStoreFailure` protocol), `CurriculumRepair.repaired` with `CurriculumProbe`, and `CurriculumDraw`
  (`start`, `competitor`, `indices`); `CanonicalJSON` (with `leastFingerprint`); `SeededRandom` and `SeedDerivation`;
  VisualCoreMath (`StableHash`, `RingTurns`, `CyclicOrder`, `GridBox2`, `CyclicProfile`).
- **Reuse (owner ruling 2026-12-03).** A read-only audit of the eleven committed round-three compilers (2026-12-25)
  found two game-free blocks that this compiler would copy once more: the idea gate — an idea's introduction band
  and "every idea of a level is introduced in its band or earlier" — copied in Color Alchemy Spires, Gradient
  Locksmith, Bessel Fountain, Phase Prism, Polar Waveglass and Standing Wave Garden (six copies, differing only in
  the idea enum and its band table); and the identical-outcome twin search over a level's whole setting space — the
  first setting other than the target whose outcome key equals the target's — in Standing Wave Garden only (this
  game would be the second copy). Both are lifted into VisualCoreSimulation as a proposal (clarification 6); Standing
  Wave Garden adopts both with its stored curriculum byte-identical, and Sinewave Sculptor uses them. The other
  per-game blocks (`checkAuthored`, `finalEntries`, `rebudgeted`) are game glue around the shared steps and stay
  per game.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (smooth 3D Fourier curves like molten jewellery, analytic oscillators,
  Fourier curve meshes and emissive colour) belong to R03-G11-04 (scene compiler) and R03-G11-05 (lighting and
  post-processing), which render levels of this curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 6114df2c3 and on
the independent exact model of the committed R03-G11-01 rules and R03-G11-02 search (the model that produced every
expectation of the R03-G11-02 solver tests and reproduces every R03-G11-01 pin). Rule facts used below:

- **Exact symmetries of the loop.** The pinned table is antisymmetric over half a turn (C[m + 12] = −C[m]) and even
  (C[−m] = C[m]), so three maps carry every setting's 24 samples exactly:
  - adding 6 to every phase rotates every sample by a quarter turn, (x, y) → (−y, x);
  - negating every frequency and phase reflects every sample, (x, y) → (x, −y), sample order unchanged;
  - adding f · s to the phase of every harmonic (frequency f) for one s renumbers the samples, j → j + s, which
    neither the in-order window match (any start) nor the void contacts (every edge) can see.
  On the model, a level and its quarter-turn image (phases and allowed lists + 6, boxes rotated) have the same
  judgement at all 12 corresponding settings and the same unique solution at 4 steps (counterexample 3), and its
  reflection agrees at every setting.
- **Identical-outcome twins.** A second setting whose 24 samples are a cyclic renumbering of the target's has the
  same judgement under every possible set of windows and voids: no window or void can separate it. Twins arise from
  the renumbering above when the allowed phase lists hold both phases (counterexample 1) and from a silent harmonic
  (amplitude 0), whose phase changes no sample (counterexample 2). Over the probe below, 4, 4, 1, 5 and 0 drafts per
  band of 100 acceptances had a twin.
- **Windows alone usually decide.** With windows drawn narrowly around the target's samples the solver almost always
  finds the target alone (a first probe placed no void in bands 3 … 5), so voids would be decoration. Windows are
  therefore drawn generously and voids are aimed at the settings the windows still admit.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G11-04 and later. D3 resource caps do not arise.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `SinewaveSculptorCore`
    (`SinewaveSculptorCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema and the digest, and refuses a mismatch with
    `r3-g11.curriculum`. A host test recompiles from the manifest, one band per test case, and requires byte equality
    with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, by the rules below and the "Band shapes" table.
  - Drawn in this order within the band's shape: the harmonic count; the frequencies (harmonic 0 at frequency 1, the
    others distinct from {−6 … 6} without 0 and 1, positive only before band 3); per harmonic a target amplitude
    (harmonic 0: 3 … 6; the others 1 … 4, or 1 … 3 with four or more harmonics) and a target phase 0 … 23; which dials
    turn (amplitude or phase dials, the band's dial count); for an adjustable amplitude a contiguous allowed list of
    the drawn size holding the target (0 allowed from band 3 only); for an adjustable phase a contiguous run of the
    drawn size on the ring holding the target. A draft whose reach exceeds 16 or whose space exceeds 4,096 settings
    is redrawn.
  - **Twin exclusion at draw time:** every setting of the draft is enumerated (at most 4,096) and the draft is
    redrawn when any setting other than the target has samples that are a cyclic renumbering of the target's.
  - **Windows:** the band's window count of distinct target samples taken in cyclic order from a drawn start, each
    window the sample widened by a drawn half-width on both axes, clamped to −512 … 512.
  - **Voids (aimed):** for each drawn void, a setting other than the target that the windows alone accept, and one
    of its samples whose point does not meet any target edge; the void is a box of half-width 0 … 3 around it,
    narrowed until it meets no target edge. No such setting or sample: the void is skipped, so a band's void count
    is an upper bound. A void therefore never touches the target's loop and refutes at least one setting.
  - **Start:** a move count drawn from the band's range, then the target moved by drawn offsets on the domain indices
    through the shared `CurriculumDraw.start` (64 tries): a phase by −⌊|list| / 2⌋ … ⌊|list| / 2⌋ (cyclic), an
    amplitude by −(|list| − 1) … |list| − 1 (the shared draw wraps the index modulo the list size; the amplitude's
    distance is still measured on the line by `dialSteps`, amplitudes never wrap in play). A draw equal to the
    target, one that already solves, or one whose `dialSteps` differs from the drawn count is skipped; none left:
    `noCandidate`.
  - **Uniqueness repair** (the shared `CurriculumRepair.repaired`): while the solver reports more than one solving
    setting, the competitor is the first solution other than the target (`CurriculumDraw.competitor`); a point void
    is added at its first sample that meets no target edge. At most 16 rounds and at most 8 voids; in a band that
    allows no void (band 1), a candidate that needs repair is rejected as `ambiguous`; one with no such sample (a
    twin the draw rule missed) as `ambiguous`; one without a certificate as `uncertified`.
  - **Fallback (planning probe):** if a band's rejections keep it from filling within its attempts, the probe narrows
    that band in this order: fewer dials, shorter allowed lists, fewer harmonics; the narrowed values are recorded in
    research and in the table here. No band is ever widened beyond the R03-G11-01 limits.
  - **Rejected:** windows and voids drawn independently of a target (most draws are unsolvable); narrow windows only
    (voids then never matter); repair alone without the twin rule (a twin cannot be separated).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (harmonics with frequencies, start amplitudes and phases and allowed lists,
    windows, voids, the target) and a note of at most 80 characters. Authored levels pass every check and have at most
    4,096 settings, like the band table; a failing one refuses the whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `ss-001` … `ss-100` (`CurriculumText.levelID(prefix: "ss", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the target's `LoopSetting.line`.
  - The geometry key is the shared `CanonicalJSON.leastFingerprint` over the images of the level without id and
    budget under the exact symmetries above: the 4 quarter turns, each with and without the reflection, and the 24
    renumberings (every phase and allowed phase list shifted by f · s), with the harmonics sorted by frequency and the
    voids sorted (void order changes no solution set; window order does). 192 images, each O(harmonics + boxes).
  - **Rejected:** a fingerprint-only key (counterexample 3: a quarter-turn copy is the same puzzle with another
    fingerprint); a key that also reversed the window order (the windows are met in order, so a reversed order is
    another puzzle).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  12570 … 12673) carry a tier 1 … 10 equal to their world; world w is the first or second half of band ⌈w / 2⌉, so each
  catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the world.
  - The archived per-level seeds and "harmonic field config" indices name nothing in the committed rules; they are
    provenance only. Generation seeds come from the manifest seed through `SeedDerivation`.
  - **Rejected:** one generator seed per archived level (it would tie the catalog to 100 unrelated strings).
- Q: What is lifted into VisualCore? → A: Two game-free compiler steps, as a proposal; their shapes are
  settled in the clarify session below.
  - The idea gate: given an idea's introduction band, whether every idea of a set is introduced in a band or earlier.
  - The twin search: given the settings of a space in order, a target and an outcome key per setting, the first
    setting other than the target whose key equals the target's (Standing Wave Garden's key is the height vector,
    this game's the least cyclic renumbering of the samples).
  - Standing Wave Garden adopts both with its stored curriculum and digest byte-identical; the other five compilers
    keep their idea-gate copies in this feature (adoption is optional work admitted only by analyze).
  - **Rejected:** a generic compiler (each game's recipe, twin rule, repair and witness differ); a seventh copy of the
    idea gate or a second copy of the twin search in `SinewaveSculptorCore`.

### Session 2026-12-25 (clarify; recommended option taken under the owner's delegation)

Facts checked read-only at commit 738586ccc: `CurriculumAcceptance.accept(_:kind:summary:moves:slack:largestBudget:
replays:)` and `CurriculumSolveSummary(kind:certified:unique:targetMatches:moveCount:hasContrast:)`;
`CurriculumBandFiller` derives level seed `SeedDerivation.derive(seed, index:)` and one `SeededRandom` per attempt;
Standing Wave Garden's private `firstTwin(_:target:heights:)` scans its height table in odometer order; the six
`isTaught(_:band:)` copies are `for idea in ideas where introduction(of: idea) > band { return false }`;
`SculptorWitness` has `target`, `moves`, `changedVariables`, `solutionCount`, `isUnique`, `work`, `contrast`
(optional), `certificate` (optional `ProductRefutation`) and `contradictsFlag`; `SculptorSolverResult` is `solved`,
`trivial` (with a witness), `unsolvable(work:certificate:)` or `undecided(work:)`; the play's control ids are
`harmonic<i>.amplitude` and `harmonic<i>.phase`; `SinewaveSculptorLoop.variables` lists only adjustable dials.

- Q: What exact shapes do the two lifted steps take? → A: Two generic static functions in one new file
  `VisualCoreSimulation/CurriculumIdeas.swift`.
  - `CurriculumIdeas.isTaught<Idea: Hashable>(_ ideas: Set<Idea>, band: Int, introduction: (Idea) -> Int) -> Bool`:
    false at the first idea whose introduction exceeds `band`; true for the empty set. O(|ideas|).
  - `CurriculumIdeas.firstTwin<Setting: Equatable, Key: Equatable>(_ settings: some Sequence<Setting>, target:
    Setting, key: (Setting) -> Key) -> Setting?`: the key of the target is computed once; the first setting in order
    other than the target with an equal key; nil when none. O(n) key calls.
  - Standing Wave Garden's `isTaught` and `firstTwin` become one-line calls; its stored curriculum bytes and digest
    are unchanged (a host test recompiles them). This game's key is the least cyclic renumbering of the 24 samples
    (the lexicographically least of the 24 rotations of the sample list).
  - **Rejected:** a protocol the idea enums adopt (six enums would change for one comparison); the twin search on
    `CurriculumDraw` (it is not a draw); a key closure called again for the target per setting.
- Q: How does the compiler call the shared acceptance with `SinewaveSculptorSolver`? → A: Through
  `CurriculumAcceptance.accept` with the witness of `solved` (the kind `solved`), else the kind of the result and no
  witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.isUnique, targetMatches: witness.target == hidden target, moveCount: witness.moveCount, hasContrast:
    witness.contrast != nil)`; `largestBudget` 60; `replays` is `SinewaveSculptorReplay.verify(level, witness:)` on
    the level rebudgeted to moves + slack. The solver runs from the drawn start with its `defaultBudget`
    (4,000,000 nodes).
  - The idea gate (`untaught`) and the duplicate check (`duplicate`) run after acceptance, as in the garden.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q: Where do the generation seeds come from? → A: The manifest seed is the archive's first-row seed
  `621364d4137a` read as the UInt64 0x0000621364d4137a; per level and attempt the shared `CurriculumBandFiller`
  derives `SeedDerivation.derive(seed, index:)` and its attempt seeds; nothing else draws randomness.
  - The stored document records the seed as the canonical 16 lowercase hex digits (`CurriculumText.seedHex`).
  - **Rejected:** a seed per archived row (clarification 5 above); the wall clock or the system random source.
- Q: What is the stored JSON schema? → A: Schema 1 of the shared `CurriculumDocument`, encoded with
  `CanonicalJSON.encoder` (sorted keys, no whitespace) plus one LF, resource name `SinewaveSculptorCurriculum`.
  - Document keys: `digest`, `entries`, `id` ("sinewave-sculptor"), `rejections`, `schema`, `seed`.
  - Entry keys: `authored`, `band`, `changedVariables`, `contrast` ({`move`: [control, direction], `reason`: the
    judgement's `canonicalText`}; absent when nil), `idea` and `note` (absent when nil), `index`, `level` (the
    level's canonical JSON object, so its fingerprint survives a round trip), `moveCount`, `moves` (rows [control,
    direction], direction ±1, control `harmonic<i>.amplitude` or `harmonic<i>.phase`), `palette`, `solutionCount`,
    `target` ({`amplitudes`, `phases`}), `tier`, `variety`, `work` and `world`.
  - Decode order through `CurriculumDocument.decodeCatalog`: unreadable or no schema → `r3-g11.curriculum`
    (resource); schema other than 1 → schema error with the value found; a missing field or a noncanonical seed →
    resource; then each level re-validated, each witness verified, and the digest recomputed and compared.
  - **Rejected:** a binary format; storing only seeds and regenerating on device (solver work at launch).
- Q: Which input, camera, geometry, persistence and D3 choices arise in this data-only feature? → A: Only persistence
  of the catalog and a D3 size cap.
  - Input model, camera and gesture timing, geometry, normals and shading: none (R03-G11-04 and later).
  - Persistence: the stored catalog above; player progress is not touched (later features).
  - D3 caps: the resource stays under 1 MB and is decoded once per app run; the twin search enumerates at most
    4,096 settings × 24 rotations of 24 samples per draft and the key 192 images per level, all at compile time in
    the test target, never on device.
  - **Rejected:** compiling or searching on device.

## Product meaning

A player of Sinewave Sculptor meets 100 loops in a fixed order. Each loop is drawn by a few harmonics, small circles
of fixed frequency whose amplitude and phase are dials; the player turns the dials until the luminous loop passes
through every window in order and none of its edges touches a void. The first loops teach one idea at a time: one
amplitude dial, one phase dial; a void and two dials; a counter-rotating harmonic and a harmonic that can fall silent;
three dials and long chains of windows; then four and five harmonics in a practice band. Every loop solves within its
move budget, has exactly one solving setting, and differs from every other loop even when turned, mirrored or
renumbered. The same catalog appears on every device because it is compiled from a fixed seed and checked against a
pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 loops (Priority: P1)

The player opens Sinewave Sculptor and finds 100 loops in 5 bands of 20, from two harmonics with one dial to five
harmonics with four dials, long window chains and voids. Each loop solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `SinewaveSculptorReplay.verify` and its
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

### User Story 3 - Each loop is unique, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its adjustable dials, proven by the
solver's refutation certificate and re-checked from the level alone; a contrasting wrong step that the loop judges;
and a move count within its band's range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial loop breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`SinewaveSculptorReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored loops written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated loops fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated loops alone would introduce ideas at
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
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The idea gate
and the twin search are shared, and Standing Wave Garden's stored catalog stays unchanged.

**Why this priority**: the compiler must fail closed, and a seventh copy of the idea gate or a second copy of the twin
search would violate the reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; recompile Standing Wave Garden's curriculum through the lifted steps and compare bytes and
digest with its stored resource.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g11.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** Standing Wave Garden's curriculum, **When** it is recompiled and reloaded through the lifted steps,
   **Then** its bytes and pinned digest equal the stored resource.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial` (the start draw skips such draws first).
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **An identical-outcome twin** (a renumbering or a silent harmonic's phase, counterexamples 1 and 2): no window or
  void separates it; redrawn at draw time, and `ambiguous` if one ever reaches the repair.
- **A neighbouring setting inside a generous window chain:** extra solutions; the repair adds a point void on the
  competitor's loop that the target's loop does not meet.
- **A competitor whose every sample lies on the target's loop:** no point void can separate it; rejected as
  `ambiguous`.
- **A target harmonic at amplitude 0 with an adjustable phase:** a twin by construction; excluded by the twin rule.
- **A phase list that is the whole ring (24 entries):** allowed by R03-G11-01 but not by the band table (at most 8
  entries), so every space stays within 4,096 settings.
- **An amplitude start offset beyond its list:** the shared draw wraps the index modulo the list size (any listed
  amplitude is a valid start); amplitudes never wrap in play, so the dial distance is the plain index difference.
- **A void with no setting to aim at** (the windows admit only the target): the void is skipped, so a band's void
  count is an upper bound.
- **A candidate with more than one solving setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose move count is outside the band's range:** rejected as `outOfBand`; one whose moves plus the
  band's slack exceed 60: `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key, every exact symmetry and void order
  included):** rejected as `duplicate`.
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

- **FR-R03G1103-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1103-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1103-003**: Each band MUST state its shape: harmonic count, whether negative frequencies and silent
  amplitudes are allowed, dial count, allowed list sizes, windows, voids, window half-widths, the ideas it allows,
  move range and budget slack, as in the band table and the rules of clarification 2.
- **FR-R03G1103-004**: A generated level MUST be built from a hidden target setting: harmonics and dials are drawn
  under the twin exclusion; each window lies around a target sample, met in order; each void is aimed at a setting the
  windows alone admit and never meets a target edge; and the start is the target moved by drawn offsets at a move
  count in the band's range.
- **FR-R03G1103-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G11-02 solver returns `solved` within its work budget, with the hidden target as its target,
  moves in the band's range and at most the level's budget, a contrast, and a stored witness that
  `SinewaveSculptorReplay.verify` accepts.
- **FR-R03G1103-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `SinewaveSculptorReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public physical judgement (`SinewaveSculptorLoop.physicalJudge`)
  MUST agree on every level (at most 4,096 settings by the band table).
- **FR-R03G1103-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G1103-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1103-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1103-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check.
- **FR-R03G1103-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1103-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g11.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` (`joinBands`) and `CurriculumBandFiller`, the repair the shared
  `CurriculumRepair`, the start draw, competitor pick and domain vector the shared `CurriculumDraw`, the key the shared
  `CanonicalJSON.leastFingerprint`, the text helpers the shared `CurriculumText` and the envelope the shared
  `CurriculumDocument`; the two steps of clarification 6 MUST be lifted into VisualCoreSimulation with `///` docs, API
  baseline and tests, and adopted by Standing Wave Garden with its stored curriculum and digest byte-identical. The
  R03-G11-01 and R03-G11-02 code keeps its behaviour; new game code goes into new files of `SinewaveSculptorCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G11-01. Moves are the witness's step count; budget = moves + slack, at most 60.
"Dials" counts adjustable dials (amplitude or phase); "Amp list" and "Phase list" are the allowed list sizes of an
adjustable dial; "Voids" counts the aimed voids drawn (the uniqueness repair may add point voids beyond it, at most 8
voids in all, none in band 1); "Half-width" is the drawn widening of each window on both axes; "Allowed" names the
ideas a band may use beyond `amplitudeDial` and `phaseDial`.

| Band | Harmonics | Frequencies | Dials | Amp list | Phase list | Windows | Voids | Half-width | Moves | Slack | Largest space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 1 and one of 2 … 6 | 1 | 2–4 | 3–6 | 2–3 | 0 | 6–16 | 1–3 | 4 | 6 | — |
| 2 | 2–3 | positive | 2 | 2–4 | 3–6 | 2–4 | 0–2 | 10–28 | 2–5 | 3 | 36 | + void, twoDials |
| 3 | 3 | ± | 2 | 2–4, 0 allowed | 3–8 | 3–4 | 0–3 | 10–28 | 3–7 | 3 | 64 | + counterRotation, silence |
| 4 | 3 | ± | 3 | 3–5, 0 allowed | 4–8 | 3–6 | 0–3 | 8–24 | 4–9 | 2 | 512 | + threeDials, windowChain |
| 5 | 4–5 | ± | 3–4 | 3–5, 0 allowed | 4–8 | 4–8 | 0–4 | 8–24 | 6–12 | 2 | 4,096 | + fourHarmonics |

Grounding (specify-time probe on the exact model, seeds 3000 + band, 100 acceptances per band, twin rule, aimed voids
and repair on; planning repeats it on the Swift compiler):

| Band | Attempts | Twin | No candidate | Ambiguous | Repaired | With voids | Largest space | Moves (median) | Most voids |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 170 | 4 | 66 | 0 | 1 | 1 | 6 | 1–3 (2) | 1 |
| 2 | 152 | 4 | 48 | 0 | 14 | 28 | 36 | 2–5 (3) | 4 |
| 3 | 230 | 1 | 127 | 1 | 9 | 29 | 56 | 3–7 (4) | 7 |
| 4 | 146 | 5 | 29 | 0 | 15 | 35 | 392 | 4–9 (6) | 6 |
| 5 | 261 | 0 | 89 | 2 | 10 | 50 | 1,960 | 6–11 (8) | 7 |

The probe still let the repair place a point void in band 1 once; the compiler rejects that candidate as `ambiguous`
(band 1 allows no void). Band 5's other 70 redraws were drafts over reach 16 or 4,096 settings. The repair needed at
most 4 rounds (cap 16); the largest solver work was 1,762 nodes, far inside the 4,000,000 budget, and every space is
within the 4,096 settings of the judgement digest and far inside the 1,000,000 of the level rule. The medians rise
strictly (2, 3, 4, 6, 8). No `untaught`, `trivial`, `outOfBand` or `noContrast` rejection occurred. The probe's draw
order is a proposal; the Swift compiler's own draws and attempt counts are measured at planning and recorded in
research §Tuning. "Largest space" in the band table is the bound by the shape (band 5: 8 · 8 · 8 · 8 = 4,096).

### Ideas (clarification 3)

Two authored levels open each band: band 1 `amplitudeDial`, `phaseDial`; band 2 `void`, `twoDials`; band 3
`counterRotation`, `silence`; band 4 `threeDials`, `windowChain`; band 5 `fourHarmonics`, `practice`. A `practice`
level repeats its band's ideas with a harder start. Idea use: `amplitudeDial` by an adjustable amplitude; `phaseDial`
by an adjustable phase; `void` by at least one void; `twoDials` by 2 or more adjustable dials; `counterRotation` by a
negative frequency; `silence` by an allowed amplitude list holding 0; `threeDials` by 3 or more adjustable dials;
`windowChain` by 5 or more windows; `fourHarmonics` by 4 or more harmonics. An idea is introduced at the first level of
the band whose authored levels carry its tag (the band's 2 authored levels introduce its ideas together); `practice`
is a tag only and is used by no level. Every idea a band's shape can produce is introduced by that band's authored
levels or earlier ones, so a generated level uses an untaught idea only by a generator fault (rejected as
`untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "sinewave-sculptor"), `seed` (UInt64; the standard manifest uses
  0x0000621364d4137a), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), harmonic counts, the frequency rule
  (positive only or both signs), dial counts, amplitude and phase list sizes, whether 0 is an allowed amplitude,
  windows, voids, window half-widths, allowed ideas, `moves` (a range within 1 … 32) and `slack` (0 … 10); the values
  are the table above.
- **Authored level:** a fixed recipe (harmonics with frequencies, start amplitudes and phases and allowed lists,
  windows, voids, the target), an `idea` tag and a `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target, steps as (control id,
  direction) pairs, move count, changed variables, solution count, solver work), contrast (its step and judgement
  `canonicalText`), idea tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level with an identical-outcome twin;
- two levels with the same fingerprint or geometry key (every exact symmetry and void order included);
- a level that uses an idea before its introduction;
- a void that meets the target's loop;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** harmonics, frequency rule, dials, list sizes, silence rule, windows, voids, half-widths, allowed
  ideas, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, idea, variety.
- **Lifted steps (VisualCoreSimulation, proposal):** `CurriculumIdeas.isTaught(_:band:introduction:)` and
  `CurriculumIdeas.firstTwin(_:target:key:)`.

## Success Criteria *(mandatory)*

- **SC-R03G1103-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1103-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with `physicalJudge` agree on every level.
- **SC-R03G1103-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels; a quarter-turn
  copy, a reflected copy, a renumbered copy and a void-reordered copy of a catalog level are each refused as
  duplicates.
- **SC-R03G1103-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1103-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1103-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1103-007**: At least 6 invalid inputs are refused with `r3-g11.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G1103-008**: The host and simulator tests pass; the CI job runs them; Standing Wave Garden's curriculum
  recompiles and reloads byte-identically through the lifted steps; the API baseline changes only by the lifted steps;
  the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `SinewaveSculptorReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G11-04 and R03-G11-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 65,536 entries; at most 16 repair rounds; at most 4,096 settings per level by the band table; levels within
  the ranges of R03-G11-01 (1 … 6 harmonics, frequencies −6 … 6 without 0, amplitudes 0 … 8, phases 0 … 23, reach at
  most 16, 1 … 8 windows, 0 … 8 voids, boxes within −512 … 512, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25), which agrees with the R03-G11-01 and
R03-G11-02 pins; the compiler tests reproduce them with the Swift solver.

1. **A renumbering twin no window separates.** Harmonic 0 at frequency 1, amplitude 6, phases {0, 1}; harmonic 1 at
   frequency 2, amplitude 2, phases {0, 2}. The settings (phases 0, 0) and (1, 2) give the same 24 samples renumbered
   by one: (256, 0), (242, 80), (200, 152), … against (242, 80), (200, 152), (138, 202), …. With point windows at the
   target's samples 0, 8 and 16 both settings solve (2 solutions), and from the start (1, 2) the solver reports
   `trivial`. A compiler without the twin rule would reject such drafts as `ambiguous` at best; the rule redraws them.
2. **A silent harmonic.** Harmonic 0 at frequency 1, amplitude 5 fixed, phase 0; harmonic 1 at frequency 3 with
   amplitudes {0, 2} and phases {0, 4}. At amplitude 0 the phases 0 and 4 give identical samples, so with point
   windows at four target samples of the silent setting the solver finds 2 solutions, ((5, 0), (0, 0)) and
   ((5, 0), (0, 4)). The twin rule excludes a silent target with an adjustable phase; the `silence` idea appears only
   with a target amplitude above 0.
3. **A quarter-turn copy with another fingerprint.** Harmonic 0 at frequency 1, amplitudes {4, 5, 6}, phases
   {0, 1, 2, 3}; harmonic 1 at frequency −2, amplitude 3, phase 5; windows (186 … 198, 183 … 195),
   (−267 … −255, 66 … 78), (63 … 75, −267 … −255). The level has exactly 1 solution, (6, 3; 2, 5), at 4 steps. Its
   image with every phase and phase list + 6 and every window turned a quarter (x, y) → (−y, x) also has exactly 1
   solution, (6, 3; 8, 11), at 4 steps and agrees at every one of the 12 settings, yet its fingerprint differs. A
   fingerprint-only key would accept both as distinct levels; the symmetry key refuses the second as a duplicate.

A fourth case is guarded by the R03-G11-02 counterexamples (an edge that cuts a void between two clear samples, a
phase that must wrap): the aimed voids are checked against the target's closed edges, not its samples, so a void can
never refute the target.

## Rejection as a duplicate

The feature is rejected if `SinewaveSculptorCore` already holds a level catalog or compiler. It does not: `Core/`
holds Level, Loop, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for
`SinewaveSculptorCore` (checked 2026-12-25). This feature never adds a second solver, a second judgement, a second
acceptance verdict or a second catalog format beside R03-F07's records, uses the shared band assembly, filler, repair,
manifest check, draw, key, curriculum text and envelope instead of copies, and the two lifted steps replace, never sit
beside, the private copies in Standing Wave Garden's compiler.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- Standing Wave Garden's curriculum tests pass with its stored resource unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumIdeas.swift`: the two lifted steps, with their tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumIdeasTests.swift`.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorCompiler.swift`: band shapes, the seeded
  generator, the twin exclusion, aimed voids, the uniqueness repair, the symmetry key and the acceptance call.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorCurriculum.swift`: the manifest and the catalog
  with its digest; `SinewaveSculptorCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/Resources/SinewaveSculptorCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorCompilerTests.swift`,
  `SinewaveSculptorCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCompiler.swift`: modify (call the lifted
  steps).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `SinewaveSculptorCore`).
- `docs/api/` baseline: modify (the lifted steps only).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest steps): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search. Solutions are counted by setting, so an
  identical-outcome twin is a second solution.
- A short probe in planning measures solver work, certificate size and repair rounds per band on the Swift compiler
  and may narrow the ranges by the fallback order of clarification 2 (never widen them).
- The math foundation's "u(t) = Σ A_i sin(ω_i t + φ_i)" is the loop of R03-G11-01 sampled at 24 integer points, whose
  "quantized ω_i ratios and phases" are the integer frequencies and the 24-step phase ring; "3D path sampling" is the
  scene's portrayal (R03-G11-04), so depth adds no rule here.
- The twin rule is exact by enumeration for every level of the band table (at most 4,096 settings).
- Teaching notes are short English strings; localization follows the app's shared string handling later.
