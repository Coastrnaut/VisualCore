# Feature Specification: R03-G22-03 — Moire Observatory: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g22-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented; close pending (reconciled 2026-12-26 with the installed code, tasks.md §Reconcile amendments)

**Ledger gate**: R03-G22-03 (migration ledger, game feature of experience R03-G22; depends on R03-G22-01 and
R03-G22-02) · FR-R03G2203-###, SC-R03G2203-###, T-R03G2203-###

**Input**: the archived R03-G22-03 `/speckit-specify` prompt (round3.md line 23697) with the canonical overrides of the
invocation. Feature contract: seeded generation, difficulty bands, uniqueness and reachability checks and a complete
catalog of 96 or 100 levels. Product intent (round3.md line 23468 onwards): rotate layered lattices until
interference reveals hidden constellation points.

Canonical overrides:

- **Packaging (ADR-0009).** R03-G22 (`r03-g22.moire-observatory`, premium; docs/catalog/experience-catalog.json) is
  an experience inside the single VisualCore app. This feature extends `MoireObservatoryCore` in
  `Packages/ExperiencesRound03` and adds no app target, bundle identifier, XcodeGen scheme or store listing.
  Entitlement comes from the shared purchase controller; nothing in this feature unlocks or gates a level. No
  advertising, tracking or accounts of any kind.
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure
  logic). **Owner-only items:** none. No device work before ImplementationLock-100. This gate's simulator run
  uses iOS 27.2 (`sim-27.2`); the iOS 26.5 run (`sim-26.5`) belongs to X-R03-G22 (lead's ruling, 2026-12-26).
- **CI group.** `MoireObservatory` is in group c of `round03-host-tests` (.github/workflows/ci.yml:315-316, with
  `PhaseGarden` and its stored curriculum). Group c's latest local mirror took 397.6 s on the current filter
  (`R03-G21-03.ci-mirror-c`). The new tests join that filter; if the measured mirror passes 432 s (warning) the evidence
  note records it, and at 459 s or more `MoireObservatory` moves to group e (ci.yml:332-333, holding only
  `PendulumTimeglass`), recorded with the measurement as R03-G21-03 planned (its plan A7); should group e's mirror then
  reach 459 s, `MoireObservatory` moves to a new group of its own under the next free letter. Both filters are read from
  ci.yml at run time: R03-G20-04 plans to add Time-Lock Labyrinth to group e, R03-G21-04 may move Phase Garden, and
  group f has held Color Vaults since 2026-12-26.
  **State at reconcile:** `5063511ad` moved Time-Lock Labyrinth to group e; group c, with Phase Garden's scene suites
  and this gate's 175 tests, then took 454.5 s (`R03-G20-04.ci-mirror-c-r2`), above the warning line and below the move
  line. The lead moved early: `1769e6c06` puts Phase Garden and Moire Observatory into a new group g (filter
  `PhaseGarden|MoireObservatory`; tasks.md A38, A39). Group g's seconds: after ci-mirror-g.
- **Reference regression** (the seven-step ProjectM regression in two chunks) runs only if VisualCore changes. This
  draft proposes no VisualCore change (clarify Q4); an accepted lift would bring the regression, `///` docs and API
  baseline lines with it.
- **Prior completions** (traceability to the 2 earlier features of this game; facts read on 2026-12-26):
  - R03-G22-01 (sealed and recorded in 329a7ab61): `MoireObservatoryLevel` (version 1; id a slug of at most 32
    characters; sky width and height 2 … 12; 2 … 4 layers, each a period 2 … 6, a rotation 0 … 7 on the normal ring
    and an offset 0 … period − 1; sorted `locked` layers, never every layer; 1 … 8 targets and 0 … 8 forbidden points,
    row-major sorted, none both; allowance 0 … 8; budget 1 … 40; the `certifiedImpossible` flag; a start that already
    reveals refused `startSolved`; reason codes "r3-g22.<code>"; MoireObservatoryLevel.swift header and the
    initializer), `MoirePoint`, `MoireSetting`, `MoireDial`, `MoireDialEdit`, `freeLayers`, `startSetting`, the
    canonical form and `fingerprint`; `MoireObservatorySky` (the normal ring (1, 0) (2, 1) (1, 1) (1, 2) (0, 1)
    (−1, 2) (−1, 1) (−2, 1), `normals` MoireObservatorySky.swift:112; a layer lights (x, y) when
    `RingTurns.wrapped(a·x + b·y + o, count: p) == 0`; stars are the points every layer lights, strays the stars that
    are not targets; `stars` :146, `judge` :180, `physicalJudge` :189 (missing, then forbidden, then strays, else
    solved), `moves` :199, `applied` :219, `domainSizes` :248, `setting(_:values:)` :262, `firstViolation` :275,
    `violates` :285, `readoutHash` :314, `judgementDigest` :343); `MoireObservatoryPlay` and its `ActionRejected`
    (MoireObservatoryPlay.swift:114, :54); `MoireObservatoryPuzzle` (rules id "r03-g22-moire-observatory",
    MoireObservatoryPuzzle.swift:25).
  - R03-G22-02 (recorded in 2299049c2): `MoireObservatorySolver.solve(_:start:budget:)`
    (MoireObservatorySolver.swift:173; the revealing setting of fewest dial edits, which is the Hamming distance over
    the dials of the free layers, the count of revealing settings, a refutation certificate over the shared
    `ProductSearch`, a contrast through `PuzzleContrast.first`; `defaultBudget` 40,000 :158, `maxBudget` 100,000,000
    :160, `certificateLimit` 65,536 :162; node bound 1 + Σ 8^k · 8 · (1 + p_(k+1)) over the free layers, 32,761 for four
    free layers of period 6), the results `solved`, `trivial`, `unsolvable`, `undecided`, `MoireWitness` (target, moves,
    changedEntries, solutionCount, work, contrast, certificate, contradictsFlag, `isUnique`), `MoireSolverError`,
    `MoireObservatoryPuzzle.isBoard` (MoireObservatorySolver.swift:293) and `MoireObservatoryReplay` (`digest` :43,
    `actions(for:in:)` :57, `verify` :100, `verifyCertificate` :133, `pipelineParts` :154). Its plan's residual risk
    advises compiling curricula with fewer than four free layers of period 6 (a worst-level solve took 1.2 … 4.5 s in
    debug builds); this draft keeps every level at three free layers or fewer (§Band shapes).
- **Shared features reused (never forked):** R03-F07 `LevelVarietyPlanner.planCurriculum` (LevelVariety.swift:215);
  R02-F23 `PuzzleValidator.certify` (PuzzleValidator.swift:26); `CurriculumAcceptance` (`verdict` :66, `accept`
  :109), `CurriculumBandAssembly` (`assemble` :53, `joinBands` :95), `CurriculumBandFiller` (`fill` :108, `fillOne`
  :156), `CurriculumRepair.repaired` (:41) with `CurriculumProbe` (:9), `CurriculumDraw` (`start` :41, `competitor`
  :73), `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28), `CurriculumText` (`isSlug` :18,
  `catalogDigest` :72, `levelID` :95, `resourceData` :111), `CurriculumDocument` (:24) with
  `CurriculumStore.decodeCatalog` (:37), `CanonicalJSON.leastFingerprint` (CanonicalJSON.swift:51), `GridSymmetry`
  (GridSymmetry.swift:15) with `CellGrid.symmetries` (:39), `CellGrid.image(of:under:)` (:49) and
  `CellGrid.transposedImage(of:under:)` (CellGrid+Transpose.swift:30), `SeededRandom` and `SeedDerivation.derive`
  (SeedDerivation.swift:26, :31). All in `Packages/VisualCore/Sources/VisualCoreSimulation` or `VisualCoreMath`.
- **Procedural art acceptance.** This feature produces data only. Every lattice, fringe and star stays code-drawn by
  the scene features of R03-G22 (R03-G22-04 onwards), whose acceptance is actual screenshots captured from the GL
  renderer, not mockups; no screenshot belongs to this feature.
- **Source provenance.** Rules and solver: the committed code above. The archived "u(t) = Σ A_i sin(ω_i t + φ_i)",
  "held for 8 fixed ticks" and "adaptive swept-segment collision" were recorded as superseded by R03-G22-02 (clarify
  answer C5, commit 27c0aa878): the committed kernel has no time, curve or motion, and "bounded integer-frequency
  enumeration" is the enumeration of the integer dials. Bands and ideas: written for this feature; every predicted
  number comes from the lead's independent Python model (§Model predictions). The manifest seed is the first archived
  manifest row's seed `2882fa558351` (round3.md line 24288), read as 0x00002882fa558351.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: 96 or 100 levels? → A: 100 (5 bands of 20), matching the round-three curricula before it and the archived
  manifest's 100 rows (round3.md lines 24288 … 24387).
- Q2: How is a level built? → A: from a hidden setting (FR-R03G2203-004): the draft draws the sky, the periods, the
  pre-locked layers, every layer's hidden rotation and one anchor point; each offset is then the one that makes its
  layer light the anchor, so the hidden setting always shows at least one star. Targets are drawn among its stars,
  the allowance is its stray count (tight), and a repair adds separating points or a lock until one setting reveals.
- Q3: Which rotations may a free layer hide? → A: only rotations that no other rotation of the same period aliases.
  Two rotations whose normals agree up to a unit modulo p light the same point sets for matching offsets, on every
  sky: period 2 {0, 3, 5} {1, 4, 7} {2, 6}; period 3 {1, 3, 6} {2, 5, 7}; periods 4 {1, 7} {3, 5} and 5 {1, 5}
  {3, 7}; period 6 none (checked at specify on skies 4 × 4 … 12 × 12). A free layer of period 2 therefore never has a
  unique answer, and every band's free layers have period 3 or more (counterexample 1).
- Q4: Which symmetry makes two levels the same? → A: relabeling the layers and the eight symmetries of the sky (the
  four of a rectangle plus the four row-column swaps, which turn a w × h sky into an h × w one). The ring is closed
  under all eight: every image of a layer's lit points is the lit set of some ring rotation and offset (checked at
  specify for 5,120 layer images on four skies, none unmatched). Layers carry no cross-references, so sorting the
  layer entries is the canonical form under relabeling; the key is the least fingerprint over at most 8 sorted images.
- Q5: How many open points? → A: five, settled in the clarify session below, each with a recommended option; no
  clarification marker remains.

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each specify open point
(O1 … O5); rejected alternatives recorded.

- Q1 (O1): Does band 5 keep four layers with one pre-locked on skies 9 … 12, although specify did not probe it?
  → A: yes. If the plan's model accepts no level in 1,000 attempts, sides narrow to 9 … 10 and periods to 3 … 5
  before the layer count changes, and the change is recorded in research and the band table (the quartet idea needs
  four layers). Rejected: three layers in band 5 (drops the quartet idea); widening the attempt budget (hides a
  shape that does not fit).
- Q2 (O2): How is a level's start drawn? → A: `CurriculumDraw.start` (one shift per domain index; the Hamming
  distance is the game's distance, since a Moire edit sets one dial to any value). Rejected: `PuzzleWalk.walk`
  (R03-G21-03's walk folds back and does not control the distance directly).
- Q3 (O3): Which symmetries does the geometry key fold? → A: all eight sky symmetries, with the layer entries sorted
  (sorting replaces the n! relabelings, so no `IndexPermutations` call is needed). Rejected: layer relabeling only (a
  mirrored or transposed sky would count as a new puzzle).
- Q4 (O4): Is the dial image under a grid symmetry lifted into VisualCore? → A: no; it stays in
  `MoireObservatoryCompiler`, reusing `GridSymmetry` and `CellGrid` for the points, so this gate changes no
  VisualCore code and needs no reference regression or API baseline change. A generic integer-vector image is lifted
  only when a second game needs it (rule 13). Rejected: a speculative lift with one caller.
- Q5 (O5): Do the archived per-world caps bind the curriculum? → A: the solver depth caps 14 … 50 hold by
  construction (moves ≤ 6) and are asserted; controls per world and gesture travel belong to the scene and
  interface features (R03-G22-04 onwards) and are recorded as deferred there, not as curriculum rules. Rejected:
  encoding interface caps in the level compiler.

### Session 2026-12-26 (checklist; the lead's rulings on the plan's open points, written into this spec)

- O1: moves 4, 5 and 6 in bands 3, 4 and 5; medians 2, 3, 4, 5, 6 (§Band shapes, US1, SC-R03G2203-006). This replaces
  the specify proposal 3–4, 4–5, 5–6 with medians 1 … 5.
- O2: `PlainBits` is the plain oracle of all 100 levels, `IndependentSky` its reference on the levels of at most 1,024
  settings and on the anchored settings of every level (US3, FR-R03G2203-006, SC-R03G2203-002).
- O3: `certify` on all 100 levels, in measured ranges. O4: band 4's most locks stay 1.
- O5: drafted veils and the reason `sparse` (FR-R03G2203-004, §Edge Cases).
- O7: mo-001's note says "on every marked star", as the level has four targets.
- iOS 26.5 runs at X-R03-G22, not at this gate (US2, SC-R03G2203-004, §Exit gates).
- The decoder's load time is a measured requirement of at most 1.0 s (FR-R03G2203-010, SC-R03G2203-009).
- The clarify answer Q1 needs no narrowing: band 5 fills within 113 of 10,000 attempts per slot.

### Session 2026-12-26 (analyze; the lead's rulings on the tasks step's points)

- P3: a recipe whose candidate is refused reports the rejection's own reason (FR-R03G2203-008, FR-R03G2203-012).
- P5: above the load budget only the geometry key leaves the decoder (FR-R03G2203-010, SC-R03G2203-009).
- P7: the anchored settings are defined, at most 512 a level (FR-R03G2203-006).
- At most three free layers is a manifest check, not only a property of the standard bands (FR-R03G2203-003).

### Lessons applied up front (from R03-G20-03, R03-G21-03 and earlier curricula)

- A plain oracle case of about 12.8 s serial ran 32 … 39 s under the parallel runner (R03-G20-03). Every host test case
  here is sized to at most 10 s serial by arithmetic from a short measurement and split by level ranges when it would
  pass 30 s under the parallel runner.
- R03-G20-03's Swift band-5 compile took about 2.8 times its Python model (R03-G21-03 lessons); the plan measures one
  band before it fixes any split, and the whole-catalog write is a tool run, never part of a host, simulator or CI
  pass.
- New catalog files keep the shared helpers' order of refusals and the RECORD rule for pins (a non-failing helper
  prints the value; it is written in after two agreeing exit-0 host runs; a sealed gate never holds "RECORD").

## Product meaning

Each level is a small sky of points, 2 … 4 line lattices and a constellation of marked stars. The player turns and
slides the free lattices until a star shines on every marked point, no veiled point shines and the stray stars stay
within the allowance. A level has exactly one revealing setting, the player can reach it in the stated number of dial
edits, and every band teaches two new ideas, first through two authored levels, then through 18 generated ones of
rising length.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 skies (Priority: P1)

A player opens Moire Observatory and finds 100 levels in 5 bands of 20, ordered by difficulty.

**Why this priority**: the experience is not shippable without its catalog.

**Independent Test**: compile the catalog and count levels per band and their move counts.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled, **Then** there are 100 levels, 20 per band, ids `mo-001` …
   `mo-100` in order.
2. **Given** a band, **When** its generated levels are read in order, **Then** their move counts never decrease, and
   the medians of the five bands (each over its 20 levels) are 2, 3, 4, 5, 6.

### User Story 2 - The same catalog everywhere (Priority: P1)

The same build gives the same 100 levels on the host, on iOS 27.2 and on iOS 26.5 (the last proven at X-R03-G22).

**Why this priority**: the store build and every test must play the same skies.

**Independent Test**: compare the catalog digest on the host and iOS 27.2 (iOS 26.5 at X-R03-G22) and compile twice.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled twice, **Then** the bytes are identical.
2. **Given** the stored resource, **When** the app loads it, **Then** its digest equals the pinned value.

### User Story 3 - Each sky is unique, reachable, proven and fair (Priority: P1)

Every level has exactly one revealing setting, reachable in its move count within the budget.

**Why this priority**: an ambiguous or unreachable level breaks the puzzle's promise.

**Independent Test**: re-check every level with the solver's certificate and with independent plain oracles.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** it returns `solved` with count 1 and the stored
   target, and the certificate re-checks to 1.
2. **Given** a catalog level, **When** every setting of its free layers is judged by the plain bit oracle of the
   tests (`PlainBits`), **Then** exactly one reveals, and its plain breadth-first search from the start reaches it in
   exactly the move count.
3. **Given** a catalog level of at most 1,024 settings, **When** the independent sky of the tests (`IndependentSky`,
   MoireObservatoryTestFixtures.swift:189) counts and searches the same space, **Then** it gives the same count and
   depth as `PlainBits`.

### User Story 4 - An authored teaching sequence (Priority: P2)

The first two levels of each band each teach one idea with a short note.

**Why this priority**: the bands' ideas must be introduced before they are combined.

**Independent Test**: read the first two levels of each band, their idea tags and notes, and the idea use of every
level.

**Acceptance Scenarios**:

1. **Given** band k, **When** its first two levels are read, **Then** they are the authored levels in order, each
   using its tag, and position 0 lacks the band's second idea.
2. **Given** any level, **When** its ideas are computed, **Then** none is introduced after its band.

### User Story 5 - Refusals and reports (Priority: P2)

A bad manifest, a bad authored level, an unfillable band or a tampered resource fails closed with a report.

**Why this priority**: the catalog is shipped data; any corruption must be caught before play.

**Independent Test**: feed bad manifests, recipes and tampered resources and read the typed errors.

**Acceptance Scenarios**:

1. **Given** a manifest with a bad value, **When** it is checked, **Then** a typed error names the first bad value.
2. **Given** a band that cannot be filled within its attempts, **When** it is compiled, **Then** the error names the
   band and its rejection counts and no partial catalog is returned.
3. **Given** a tampered resource, **When** the app decodes it, **Then** it is refused.

### Edge Cases

- A free layer drawn at an aliased rotation always has a second revealing setting (§Clarifications Q3); the draw
  pool excludes these rotations, and a test proves the pool against the alias classes of every period.
- A competitor that shows exactly the hidden setting's star set cannot be separated by any point; the repair locks
  the lowest free layer where it differs when the band allows a lock, else the draft is refused `ambiguous` (the
  specify probe saw this case in 31 … 75 % of the drafts of its shapes).
- The hidden setting shows more stars than the band's targets plus its most allowance: refused `strays`; fewer than
  the band's least targets: refused `sparse` (model: 316 of the catalog's 946 rejections).
- With allowance 0 every revealing setting shows exactly the targets, so no point can separate a competitor. The
  repair cannot act in bands 1 and 2 (no lock allowed), and their forbidden points come only from drafted veils. A
  veil never changes the hidden setting's judgement.
- A start draw equal to the target, revealing, or at a distance outside the band is skipped by `CurriculumDraw.start`;
  when no try gives one the draft is refused `outOfBand`.
- A flagged level (`certifiedImpossible`) never enters the catalog; the solver reports `contradictsFlag` and
  `MoireObservatoryReplay.verify` is false, so the shared acceptance refuses it as `unverified` (counterexample 2).
- A mirrored, turned or relabeled copy of an earlier level is refused `duplicate` in its own band. Judged with the same
  shape but the band index one lower, it is refused `untaught` when it uses a later idea (the idea gate runs before the
  duplicate check). Under the earlier band's own shape a copy from band 3, 4 or 5 is already refused `outOfBand`,
  because its move count lies outside that band's range.
- A repair may reach the band's most targets, forbidden points and locks with the competitor still revealing:
  `ambiguous`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2203-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order.
- **FR-R03G2203-002**: Compilation MUST be a pure, deterministic function of the manifest (id "moire-observatory",
  seed, bands) and the authored recipes, with no clock, no system random source and no file input.
- **FR-R03G2203-003**: Each band MUST state its shape as in §Band shapes (layers, pre-locks, most locks, sides, periods,
  targets, most allowance, most forbidden points, moves, slack, attempts, ideas), within the bounds of R03-G22-01, with
  every free layer of period 3 or more and at most three free layers (layers − pre-locks ≤ 3, refused as "prelocked"); a
  manifest is checked through `CurriculumManifestCheck.validate` before any level is built.
- **FR-R03G2203-004**: A generated level MUST be built from a hidden setting, drawing in this order from its attempt's
  `SeededRandom` (fixed at plan, research D3): width, height, one period per layer, the pre-locked
  layers (one combination index), per layer its hidden rotation (a free layer from its period's unaliased rotations
  ascending, a locked layer from 0 … 7), the anchor point (x, then y); each offset is then
  `RingTurns.wrapped(−(a·x + b·y), count: p)` for the layer's normal (a, b), drawn from nothing; then the target count
  and the targets among the hidden stars (row-major, without replacement), the allowance set to the hidden setting's
  stray count; last the veils: a count in 0 … min(2, the band's most forbidden points), then that many forbidden
  points among the dark points, the points the hidden setting does not light (row-major, without replacement). Before
  the target count a draft with more stars than the most targets plus the most allowance is refused `strays`, one with
  fewer stars than the least targets `sparse`. Every draw is taken even when its range holds one value. The repair MUST
  use `CurriculumRepair` with the
  competitor of `CurriculumDraw.competitor` and add the separator that leaves the fewest revealing settings: a target
  (a hidden stray the competitor does not light; the allowance drops by one) or a forbidden point (a competitor star
  the hidden setting does not light), targets before forbidden points and the lowest row-major point on a tie; only
  when no point separates, a lock on the lowest free layer where the competitor differs, if the band allows one. The
  start MUST be drawn by `CurriculumDraw.start` over the free layers' domain-index vectors (half width 1, 32 tries;
  the repair at most 16 rounds).
- **FR-R03G2203-005**: Every catalog level MUST be accepted only through `CurriculumAcceptance` with every check,
  after `MoireObservatorySolver.solve` returns `solved` within its default budget, with the hidden setting as its
  target, moves in the band's range and at most the budget (moves + slack), a contrast, and a witness
  `MoireObservatoryReplay.verify` accepts. The compiler's counter MAY pre-check (the Hamming distance) before the
  solve.
- **FR-R03G2203-006**: Every catalog level MUST have exactly one revealing setting: the certificate re-checked by
  `MoireObservatoryReplay.verifyCertificate` to a count of 1; on all 100 levels the plain count of the test-side bit
  oracle `PlainBits` over every setting equal to 1 with the stored target, its plain breadth-first distance of the
  target equal to the move count, and `PuzzleValidator.certify` with depth = moves giving one solved state and shortest
  = moves. `PlainBits` MUST build its own lit masks from the plain residue rule and MUST call no compiler, solver or sky
  code. Its reference is `IndependentSky`: on every level of at most 1,024 settings (bands 1 and 3, 40 levels) the count
  over `IndependentSky.allSettings` (MoireObservatoryTestFixtures.swift:270) and the depth of `IndependentSky.reachable`
  (:320), and on all 100 levels `IndependentSky.judgement` of the target-anchored settings, the start and the target,
  MUST equal `PlainBits`. The target-anchored settings of a level are every combination of its free layers' eight
  rotations, each with the one offset that lights the first target: 8^f for f free layers, at most 512 (33,280 over the
  catalog).
- **FR-R03G2203-007**: No two catalog levels MAY share a geometry key (least fingerprint over the sky symmetries of
  the level with its layer entries sorted, §Rejection as a duplicate) or the fingerprint of their level rebuilt with
  id "mo-key" and budget 40.
- **FR-R03G2203-008**: The first 2 levels of each band MUST be authored teaching levels, each with an idea tag and a
  note of at most 80 characters; no level MAY use an idea before the band that introduces it (`CurriculumIdeas`).
  Position 0 of each band MUST use the band's first idea and MUST NOT use its second (turn without slide, trio without
  veil, lock without stray, wide without fine, quartet without cluster); position 1 MUST use the second idea (§Authored
  levels). A recipe whose level breaks either rule is refused `recipe(index:reason: "idea")`; one whose candidate the
  compiler rejects is refused with the rejection's own reason, for example "strays".
- **FR-R03G2203-009**: Each level slot MUST bound its attempts (at most 10,000); a band that cannot be filled MUST fail
  with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G2203-010**: The catalog MUST have a digest over "moire-observatory" and one line per level (fingerprint, move
  count, target line) through `CurriculumText.catalogDigest`, pinned by the RECORD rule, and MUST be stored as a JSON
  resource (`MoireObservatoryCurriculum.json`, schema 1) through `CurriculumDocument`, which host tests recompile byte
  for byte; the app loads only a resource whose schema, entries and digest check. Because `load()` runs while a player
  waits, `load()` over all 100 entries MUST take at most 1.0 s on the host in a debug build, measured serially by the
  `load-measure` run-check from its printed line and never asserted by a test. Above 1.0 s only the recomputed geometry
  key moves into a named host test over the stored entries; the decoder keeps every other refusal (the contrast,
  `verify`, equal "mo-key" levels, the digest), so it still refuses every tamper but a symmetric copy of another level.
- **FR-R03G2203-011**: Each level MUST carry a variety record from `LevelVarietyPlanner.planCurriculum` and its
  archived world and tier: world = index / 10 + 1 and tier = world (0-based index; the archived manifest's 100 rows
  carry tiers 1 … 10, ten rows each, round3.md lines 24288 … 24387). Variety names (fixed when the resource
  is written): scope "r03-g22", palettes dusk, aurora, nebula, ember, deepfield, ranges fringeGlow 0.8 … 1.2,
  shimmer 0.85 … 1.15, driftPace 0.9 … 1.1. The variety record is outside the digest; a later change of a name is a
  resource change that the byte-for-byte recompile catches.
- **FR-R03G2203-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`MoireObservatoryCurriculumError`, reason code `r3-g22.curriculum`) naming the first bad value. Band assembly MUST
  use `CurriculumBandAssembly` and `CurriculumBandFiller`; the key `CanonicalJSON.leastFingerprint` with
  `GridSymmetry` and `CellGrid` for the point images. R03-G22-01/02 code keeps its behaviour and every pin; new game
  code goes into new files of `MoireObservatoryCore`.

### Band shapes (fixed at plan; the model narrowed the moves of bands 3 … 5)

Moves are the witness's dial edits; budget = moves + slack. "Pre" is the layers locked before the counter, "L" the
most locks after the repair, "Side" the range of width and height, "T" the target count (all stars when the most
allowance is 0), "A" the most allowance, "F" the most forbidden points (drafted veils, at most min(2, F), and repair
separators together), "Tries" the attempts per slot. Bands 3, 4 and 5 hold one move count each, because
`CurriculumDraw.start` changes each dial with probability 2/3 and wider ranges gave medians 2, 3, 3, 4, 5, not
strictly rising (research D4).

| Band | Name | Layers | Pre | L | Side | Periods | T | A | F | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 2 | 0 | 0 | 4–6 | 3–4 | all (≤ 4) | 0 | 0 | 1–2 | 3 | 2,000 | turn, slide |
| 2 | three-lattices | 3 | 0 | 0 | 5–7 | 3–4 | all (≤ 4) | 0 | 3 | 2–3 | 3 | 4,000 | + trio, veil |
| 3 | locked-sky | 3 | 1 | 1 | 6–8 | 3–4 | 2–4 | 2 | 4 | 4 | 3 | 6,000 | + lock, stray |
| 4 | wide-field | 3 | 0 | 1 | 9–12 | 3–6 | 2–4 | 3 | 5 | 5 | 2 | 8,000 | + wide, fine |
| 5 | full-observatory | 4 | 1 | 1 | 9–12 | 3–6 | 2–8 | 4 | 6 | 6 | 2 | 10,000 | + quartet, cluster |

Grounding (a rough specify-time probe in Python with its own random source, anchor offsets and unaliased rotations, no
walk, no idea gate; rates only, no level predicted): unique after the repair in 50 of 100 band-1 drafts, 20 of 100
band-2 drafts (three free layers), 20 of 150 band-3 drafts with two free layers and 13 of 150 band-4 drafts with three
free layers; the probe's band 3 drew periods 3 … 5 with up to 2 locks and its band 4 sides 8 … 10, slightly wider and
smaller than the table. A first probe without the repair, the anchor and the alias rule found at most 2 % of drafts
unique, and with unaliased rotations but no anchor 20 … 58 % of drafts showed no star at all. Band 5 was not probed
at specify. The plan's model replaces these rates: of 1,000 grounding attempts per band it accepts 275, 164, 146, 75
and 38.
Band 5 keeps the shape of clarify Q1 unnarrowed (model: 38 of 1,000 grounding attempts accepted; worst catalog slot
113 of 10,000 attempts). Band 4's one repair lock leaves two free layers and so never gives five moves: no band-4
level holds a lock, and the catalog is identical with L = 0 (research D4; kept at 1 by the lead's ruling on O4).
Every level has at most three free layers, so a solve visits at most 1 + 8 · 7 · (1 + 8 + 64) = 4,089 nodes
(R03-G22-02's bound), and its plain count enumerates at most 48³ = 110,592 settings. Targets stay at most 4 before band
5 so that no earlier level uses the cluster idea.

### Ideas

| Idea | Band | Used by a level when |
|---|---|---|
| turn | 1 | the witness edits a rotation |
| slide | 1 | the witness edits an offset |
| trio | 2 | the level has 3 or more layers |
| veil | 2 | the level has a forbidden point |
| lock | 3 | the level has a locked layer |
| stray | 3 | allowance ≥ 1 |
| wide | 4 | width or height ≥ 9 |
| fine | 4 | some period ≥ 5 |
| quartet | 5 | the level has 4 layers |
| cluster | 5 | 5 or more targets |

What the generated levels practise (model): every idea but cluster is used by at least 14 of its band's 20 levels. In
band 5 only 2 levels have five or more targets (mo-082 and mo-100), so cluster is mostly taught by its authored level.
A veil decides uniqueness in 1 of the 59 levels that have one (mo-061); elsewhere it only changes which reason a wrong
setting shows, since forbidden points are judged before strays. Slide is used by 14 and turn by 17 of band 1's 20.
Hidden rotations of free layers are 0, 2, 4 or 6 in every layer of period 3 … 5 (6 of 260 free layers show 1, 3 or 7,
all of period 6), a consequence of the alias rule.

### Authored levels

The first two levels of each band, found at plan by the model's search over attempt seeds. Position 0 uses the band's
first idea and lacks its second (FR-R03G2203-008); position 1 uses the second. Notes hold at most 80 characters (the
longest has 63) and each is true of its level (sky, moves and points from the model's `out.txt`); they become bytes at
`resource-write` and may be reworded before it under the same rule. mo-062's note compares lattices at the same turn.

| Id | Idea | Lacks | k | Moves | Budget | Level facts | Note |
|---|---|---|---|---|---|---|---|
| mo-001 | turn | slide | 20 | 1 | 4 | 5 × 6, 4 targets | Turn a lattice until its lines cross on every marked star. |
| mo-002 | slide | — | 19 | 2 | 5 | 5 × 5, two slides | Slide a lattice: its lines shift sideways without turning. |
| mo-021 | trio | veil | 0 | 3 | 6 | 5 × 7, no forbidden point | Three lattices now: a star shines only where all three cross. |
| mo-022 | veil | — | 6 | 3 | 6 | 7 × 7, 1 forbidden point | A veiled point must stay dark: no star may shine there. |
| mo-041 | lock | stray | 4 | 4 | 7 | 8 × 8, allowance 0 | A locked lattice never moves: tune the others around it. |
| mo-042 | stray | — | 7 | 4 | 7 | 6 × 6, allowance 2 | A few stray stars may shine, up to the allowance shown. |
| mo-061 | wide | fine | 263 | 5 | 7 | 9 × 9, periods 3, 3, 4 | The sky is wider now: the same rules over more points. |
| mo-062 | fine | — | 0 | 5 | 7 | 10 × 9, periods 6, 5, 5 | A period of five or six spaces a lattice's lines further apart. |
| mo-081 | quartet | cluster | 6 | 6 | 8 | 12 × 10, 3 targets | Four lattices: every one must cross on each marked star. |
| mo-082 | cluster | — | 7 | 6 | 8 | 10 × 12, 8 targets | Five or more marked stars: reveal the whole constellation. |

### Input schema

Manifest: `id` (slug, "moire-observatory"), `seed` (UInt64), `shapes` (5), each with the fields of §Band shapes, and
`authored` (10 recipes).
Authored recipe: band, position (0 or 1; position 0 without the band's second idea), idea tag, note (≤ 80
characters), and the attempt seed index k that finds it (search seeds derive(derive(seed, 1000 + i), k),
i = 2 · band + position, as R03-G21-03). Stored entry: id, band, position (stored as `slot`: 0 or 1 for an authored
level, the filler position 2 … 19 for a generated one, whatever its place in band order), authored flag, idea tag,
note, the level (canonical form of R03-G22-01), target setting, witness edits, move count, variety record, world and
tier.

### Stored catalog refusals

The decoder refuses, in order: a schema other than 1; a catalog id other than "moire-observatory"; an entry count other
than 100; a band count other than 20 in any band; an id not `mo-` + three digits in order; a level that does not decode
(any R03-G22-01 refusal); a flagged level; a target that is not a board of the level (`MoireObservatoryPuzzle.isBoard`)
or does not reveal; a witness whose replay does not reach the target; a move count that differs from the witness; a
budget below the moves; an unknown idea tag; a contrast that is not the first breaking edit from the target with its
judgement; a witness `MoireObservatoryReplay.verify` refuses, its changed entries recomputed from start and target; an
authored flag other than positions 0 and 1 of each band, or an idea and note not present exactly there; a repeated key
or "mo-key" fingerprint; a digest mismatch. A document that does not read is refused before all of them. 30 tampers
cover every refusal at least once, each refused with its stated error. The stored level object is re-encoded canonically
before it is decoded (`StoredJSONValue`, as Phase Garden), so the order of its keys is no refusal; the byte comparison
with a fresh compile catches it.

Not re-checked at load (shipped bytes are fixed; host tests prove them): uniqueness, ideas and the authored tags and
notes, band move order, world, tier, variety, attempts, repairs and rejections (curriculum, oracle and recompile tests).

### Impossible states

A stored level that already reveals at its start; a level with every layer locked; a flagged level in the catalog; a
witness edit on a locked layer; a target that does not reveal; a free layer of period 2 or at an aliased rotation in
a catalog target; a band whose generated moves decrease; a level whose plain count is not 1. Each is refused by the
level, the decoder or the compiler, or caught by a test.

### Nonfunctional guardrails

- Every host test case MUST finish within 30 s under the parallel runner; cases are sized to at most 10 s serial by
  arithmetic from a short Swift measurement and split by level ranges. A catalog level has at most 76,800 settings
  (model); `IndependentSky` costs about 0.5 ms per setting in a debug build (38 s of CPU for one level of 73,728
  settings, research D6), so it counts only levels of at most 1,024 settings and `PlainBits` (0.013 s for the same
  level) counts all 100. Installed: 22 oracle cases, the longest 7.6 s serial (`oracle-measure`) and 21.8 s under the
  parallel runner (`host-core-r2`).
- The compile is recompiled byte for byte in host cases of at most 10 s serial each (whole bands or slot ranges
  through `CurriculumBandFiller.fillOne`, as R03-G21-03's `RecompileRange` cases). Installed: one case per band, the
  longest 1.87 s serial (`recompile-measure`).
- The one exemption from the 30 s rule is the write path (`writeCurriculum`): it compiles the whole catalog
  only under `VC_WRITE_CURRICULUM=1`, as a tool run alone in the foreground bounded by `timeout 540`, returns at once
  without the variable, and is never part of a host, simulator or CI pass.
- Memory, by arithmetic: a certificate of at most 4,089 entries for three free layers (the solver's cap is 65,536;
  model 218), `PlainBits` at most 76,800 distances (600 KB), `IndependentSky` at most 1,024 settings, at most 8 key
  images per level: every such case below 16 MB of live data. The one exception is `PuzzleValidator.certify`, which
  keeps every discovered state with its whole move list: 76,800 states of up to 34 moves are about 130 MB for one
  level, released before the next, so each case certifies its levels one at a time. This is test memory only; the app
  never calls `certify`. No memory figure is asserted; device memory belongs to the device campaign.
- Order independence: `Set` and `Dictionary` values (ideas, seen keys, rejections, variety) serve membership and
  lookup only; every listing that reaches the resource or the digest has a defined order (odometer, slot, index,
  row-major) and is encoded by `CanonicalJSON` with sorted keys, so no byte depends on the process's hash seed.
- No soak, no long replay, no wall-clock assertion on CI.

### Key Entities

- **Curriculum manifest**: id, seed, five band shapes.
- **Band shape**: the fields of §Band shapes.
- **Authored recipe**: band, position, idea tag, note, search index.
- **Catalog entry**: level, target, witness, moves, contrast, idea tag and note (authored only), variety, world, tier.
- **Catalog**: 100 entries and their digest.
- **Rejection report**: band, slot and counts by reason.

## Success Criteria *(mandatory)*

- **SC-R03G2203-001**: The catalog holds 100 levels, 20 per band, and 100 % of witnesses verify within their budget.
- **SC-R03G2203-002**: 100 % of levels have exactly one revealing setting, proven by a certificate re-checked to 1
  and by the plain count of `PlainBits`; its plain breadth-first depth equals the move count on 100 of 100;
  `IndependentSky` agrees with `PlainBits` on 40 of 40 levels of at most 1,024 settings and on the anchored settings,
  the start and the target of 100 of 100; `certify` passes on 100 of 100.
- **SC-R03G2203-003**: No two levels share a key or a fingerprint; a mirrored and a transposed copy of authored level
  `mo-061` (new fingerprints, the same key), both judged with band 4's shape, are refused as `duplicate` with band 4's
  index and `untaught` with band 3's.
- **SC-R03G2203-004**: The catalog digest matches the pinned value on the host and iOS 27.2 (2 of 2 at this gate; iOS
  26.5 is the third platform, run at X-R03-G22), and compiling twice gives identical bytes; the pinned digest equals
  the lead's model's `ab7c5836…`, asserted by the pin-set suite.
- **SC-R03G2203-005**: The first 2 levels of each band are the authored ones in order; 0 levels use an idea early.
- **SC-R03G2203-006**: Generated moves never decrease within a band, and the medians over all 20 levels of a band are
  2, 3, 4, 5, 6 (strictly rising).
- **SC-R03G2203-007**: At least 6 invalid manifests or recipes, 1 unfillable band, the 3 counterexamples and 30 of 30
  tampered resources are each refused as stated (if the fallback of FR-R03G2203-010 applies, 29 by the decoder and the
  mirrored copy by the named host test).
- **SC-R03G2203-008**: R03-G22-01/02 pins and the shared VisualCore declarations stay unchanged, and the new tests run
  on every change within the CI group's time budget (group c below 459 s, or the recorded move; the move to group g is
  recorded, its seconds: after ci-mirror-g).
- **SC-R03G2203-009**: `load()` over all 100 entries takes at most 1.0 s on the host in a debug build (`load-measure`),
  or the geometry key is compared in the host tests as FR-R03G2203-010 says and the measurement is repeated below 1.0 s.
  Measured: 0.102 s, so the fallback is not used.

## Model predictions (supplied at plan; the Swift values are the evidence)

The lead's independent Python model (rules and solver of the R03-G22-01/02 models unchanged; compiler, catalog, oracle
and counterexamples written for this feature; it reproduces 24 of 24 committed pins) fills every band and re-checks 100
of 100 levels. Catalog digest `ab7c5836…`, prediction digest `4953f192…`.

| Band | Attempts | Worst slot | Rejections | Median moves | Most settings | Most explored |
|---|---|---|---|---|---|---|
| 1 | 65 | 9 | ambiguous 23, duplicate 4, strays 20 | 2 | 768 | 145 |
| 2 | 117 | 15 | ambiguous 75, strays 24 | 3 | 24,576 | 2,344 |
| 3 | 131 | 27 | ambiguous 86, sparse 16, strays 11 | 4 | 1,024 | 1,024 |
| 4 | 138 | 36 | ambiguous 66, outOfBand 19, sparse 17, strays 18 | 5 | 76,800 | 49,360 |
| 5 | 585 | 113 | ambiguous 279, outOfBand 3, sparse 283, strays 2 | 6 | 76,800 | 76,800 |

A solve visits at most 281 nodes. Attempts are those of the 18 generated levels; the ten recipes add one candidate
each. A Swift value that differs is traced entry by entry; the model is never fitted to the Swift code. The installed
compiler reproduces the catalog digest, the attempts and every rejection count (`resource-write`).

## Replay, invalid actions, UI and limits

Replay uses `MoireObservatoryReplay.digest` and `verify` unchanged; a stored witness becomes play actions through
`MoireObservatoryReplay.actions(for:in:)`. Invalid actions keep the R03-G22-01 rejections (`ActionRejected`,
MoireObservatoryPlay.swift:54). The UI shows band, position and the authored note; it is built by later scene and
interface features. Limits: budget ≤ 40, at most three free layers and 110,592 settings per catalog level, attempts
≤ 10,000 per slot.

## Counterexamples (real cases the compiler must catch)

1. **Aliased rotations give a second answer.** The committed `r03-g22-pair` (MoireObservatoryTestFixtures.swift:87-92)
   has two revealing settings, `3/2,1/0` and `3/2,7/0`: its free layer has period 4, and normals (2, 1) and (−2, 1)
   agree modulo 4, so rotations 1 and 7 light the same points. A compiler that drew the hidden rotation from all of
   0 … 7 would build such levels; the draw pool excludes aliased rotations and the counter still checks every level.
2. **A dishonest impossibility flag.** The committed solver-test level `r03-g22-cx-flag`
   (MoireObservatorySolverTests.swift:72; the data of `r03-g22-locked` with `certifiedImpossible` true) solves in 1
   edit with `contradictsFlag` true and `verify` false; the shared acceptance must refuse it as `unverified`.
3. **A witness longer than the budget.** The committed `r03-g22-fx-b3` (MoireObservatorySolverTests.swift:64;
   fx-small's data with budget 3) has a 4-edit witness whose fourth edit the play refuses (`budgetExhausted`), so
   `verify` is false and the shared acceptance at that budget (slack −1) refuses it as `unverified`; its budget check
   only compares moves + slack with the largest budget 40 (`overBudget`). A recipe carries no budget: the compiler
   always stores budget = moves + slack with slack 0 or more, and with slack 3 the same level is accepted.

## Rejection as a duplicate

A candidate is a duplicate when its geometry key or its "mo-key" fingerprint is in its band's seen set or, across
bands, in another band (`joinBands`). The key image is, for each sky symmetry: the image sky's width and height, the
sorted layer entries (period, locked flag and, for a locked layer, its image rotation and offset), the image targets
and forbidden points re-sorted row-major, and the allowance. Free layers' start dials, budget and id are not keyed.

The feature itself is rejected as a duplicate when it would copy another game's compiler or curriculum code instead
of the shared `Curriculum*` helpers, when a Moire Observatory curriculum already exists in `MoireObservatoryCore`, or
when it re-implements the solver, the sky or the replay rather than calling R03-G22-01/02.

## Exit gates

Host: every new test passes, the R03-G22-01/02 tests are unchanged and the measured `load()` meets its budget
(SC-R03G2203-009). Simulator: the catalog digest on iOS 27.2 (`core-27-x`); iOS 26.5 runs at X-R03-G22. CI:
`ci-mirror-c` below 459 s (a value above 432 s noted in the evidence note), or, at 459 s or more or stopped at 540 s,
the move to group e recorded with `ci-mirror-e` and the next `ci-mirror-c-rN` (and, should `ci-mirror-e` reach 459 s,
a new group with `ci-mirror-new`; done instead: the move to group g of tasks.md A38, checked by `ci-mirror-g`); the
pushed run read with `ci-read`, or its read deferred and stated in the record
(owner, 2026-12-26). No API baseline change and no reference regression (no lift, clarify Q4).

Evidence types: exact command exit (a `migration_ledger.py run-check` record), independent replay proof (certificate
re-check, plain count, plain depth, `certify`, witness replay, the lead's model), source hash (the commit a check ran
on, the pinned digest) and simulator xcresult (iOS 27.2; iOS 26.5 at X-R03-G22). Final render screenshots are not
applicable (this feature draws nothing; they belong to the scene features of R03-G22); signed device samples come only
after ImplementationLock-100. A ticked box is never evidence by itself.

## Files (installed; curriculum commit `d8ea3ce4c`)

- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryCurriculum.swift` (manifest, bands, ideas,
  error).
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryCurriculum+Authored.swift` (ten recipes).
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryCompiler.swift` (draft, counter, repair, start,
  finish, geometry key).
- `Packages/ExperiencesRound03/MoireObservatory/Core/Resources/MoireObservatoryCurriculum.json` and the resources
  line for `MoireObservatoryCore` in `Packages/ExperiencesRound03/Package.swift` (now :153-157).
- Tests in `Packages/ExperiencesRound03/MoireObservatory/CoreTests/`: `MoireObservatoryCompilerTests.swift`,
  `MoireObservatoryCurriculumTests.swift`, `MoireObservatoryOracleTests.swift`, `MoireObservatoryProbeTests.swift`,
  `MoireObservatoryRecompileTests.swift` and `MoireObservatoryCurriculumPinSetTests.swift` (the file set R03-G21-03
  ended with).
- `README.md` and `docs/automatedtesting.md`: the new files and tests, updated with the gate record;
  `.github/workflows/ci.yml` for the group move (`1769e6c06`).

## Assumptions

The R03-G22-01/02 rules and solver are final. The Swift compiler mirrors the model's draw order exactly. Every count
above is the model's unless named a specify probe's or a run-check's; the measured Swift values are in plan §Measured
against predicted.

## Dependencies

R03-G22-01, R03-G22-02, the shared curriculum helpers of VisualCoreSimulation, `GridSymmetry` and `CellGrid` of
VisualCoreMath, R03-F07, R02-F23.

## Out of scope

Scene, sound and UI; device runs; any change to the level rules, the sky, the solver or the replay.
