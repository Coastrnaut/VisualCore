# Feature Specification: R03-G23-03 — Aurora Geode: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g23-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G23-03 (migration ledger, game feature of experience R03-G23; depends on R03-G23-01 and
R03-G23-02) · FR-R03G2303-###, SC-R03G2303-###, T-R03G2303-###

**Input**: the archived R03-G23-03 `/speckit-specify` prompt (round3.md line 24762, heading 24758) with the canonical
overrides of the invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability
checks and 96- or 100-level complete catalog." Product intent (round3.md line 24535): tune internal light sources to
project a matching aurora outside the crystal. Solver basis: "exact discrete state BFS + convex clipping check on
candidate action", which R03-G23-02 built as `AuroraGeodeSolver` (below).

Canonical overrides:

- **Packaging (ADR-0009).** Aurora Geode is experience R03-G23 (`r03-g23.aurora-geode`, premium) inside the single
  VisualCore app. This feature extends `AuroraGeodeCore` in `Packages/ExperiencesRound03` (target
  `Packages/ExperiencesRound03/Package.swift:136 … 139`, path `AuroraGeode/Core`, no resources today) and adds no app
  target, bundle identifier, XcodeGen scheme or store listing. Entitlement is the shared premium purchase through the
  shared purchase controller; nothing in this feature unlocks or gates a level. No advertising, tracking or accounts
  of any kind.
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded. **Device-only items:** none (pure logic and one data resource). **Owner-only
  items:** none. No install, launch or test on a physical device before ImplementationLock-100. Simulator runs use the
  iOS 27.2 and iOS 26.5 runtimes (`sim-27.2`, `sim-26.5`).
- **CI group.** Since R03-G23-02, `AuroraGeode` is in group a of `round03-host-tests` (`.github/workflows/ci.yml:296`,
  its dated comment `:292 … 294`). The latest local group-a mirror took 335.42 s (`R03-G25-02.ci-mirror-a`,
  2026-12-26; R03-G23-02's own `ci-mirror-a` 379.67 s). The new tests join that filter. If the group-a mirror passes
  432 s (warning) the evidence note records it; at 459 s or more `AuroraGeode` moves to group e
  (`.github/workflows/ci.yml:332 … 333`, holding only `PendulumTimeglass`, `R03-G19-04.ci-mirror-e` 143.35 s), recorded
  with the measurement; should group e then reach 459 s, `AuroraGeode` moves to a new group f alone (the R03-G21-03
  rule). Snowflake Foundry and Geode Locksmith (group a too) have their -03 gates ahead: whichever gate edits `ci.yml`
  second re-reads the committed filters (one writer of `ci.yml` at a time).
- **Reference regression.** No VisualCore change is proposed (§Reuse, clarify Q4), so rule 13 asks no reference
  regression; the two chunks `reference-1` and `reference-2` still run as the round-three standard, as R03-G23-02 did,
  and `vc-unchanged` shows VisualCore byte-identical. Should clarify accept a lift, the seven-step regression in two
  chunks, `///` docs and API baseline lines become required.
- **Prior completions** (traceability to the 2 earlier features of this game; facts read on 2026-12-26):
  - R03-G23-01 (sealed and recorded by `0eb0a7d39`): `AuroraGeodeLevel` (version 1, `AuroraGeodeLevel.swift:165`; id a
    slug; width and height 4 … 10 (`minSide`, `maxSide` :169 … 171); four corner cuts NE, NW, SW, SE, each 0 …
    min(w, h) − 2, every side at least 1 long; 1 … 4 sources (`maxSources` :173), each an interior point and an aim
    0 … 7, points distinct; sorted `locked` sources, never all; eight target masks, one per compass facet, bits 0 … 2
    for the bands aim − 1, aim, aim + 1, only on present facets, not all zero; budget 1 … 40 (`maxBudget` :179); the
    `certifiedImpossible` flag (:212); a start that already lights the target refused `r3-g23.startSolved`
    (:254 … 256); reason codes "r3-g23.<code>" (:80); `freeSources` :334, `startSetting` :342), `AuroraGeodeSource`
    (:88), `AuroraGeodeSetting` (:113, `line` :124), `AuroraGeodeEdit` (:144) and `AuroraGeodeCrystal`
    (`AuroraGeodeCrystal.swift`: `facets` :129, `interior` :137 (row-major by y, then x), `isInterior` :153, `exits`
    :164 (the facets a ray from a point first meets, every facet on a corner tie), `aurora` :185, `judge` :193,
    `physicalJudge` :202 (dark first, then stray, else solved), `moves` :213, `applied` :236, `domainSizes` :266,
    `setting(_:values:)` :282, `firstViolation` :296, `sourceID` :313); `AuroraGeodePlay` and `AuroraGeodePuzzle`
    (rules id "r03-g23-aurora-geode", `AuroraGeodePuzzle.swift:26`; `moves` :42, `apply` :50, `isSolved` :57).
  - R03-G23-02 (recorded in `13335b7f8`; solver commit `0135a624e`, 110 tests in 9 suites):
    `AuroraGeodeSolver.solve(_:start:budget:)` (`AuroraGeodeSolver.swift:170`; `ProductSearch.run` over the
    constraint form, then `PuzzleShortestPath.search` from the start; `defaultBudget` 1,000,000, `maxBudget`
    100,000,000, `certificateLimit` 65,536, :151 … 155), the results `solved`, `trivial`, `stranded`, `unsolvable`,
    `undecided` (:130), `AuroraGeodeWitness` (:79; target, moves, solutionCount, searchWork, states, contrast,
    certificate, contradictsFlag; `isUnique` = solutionCount == 1 :123, `work` :126), `AuroraGeodeContrast` (:62),
    `AuroraGeodeSolverError` (reason code "r3-g23.solver", :48 … 57), `AuroraGeodePuzzle.isBoard` (:263) and
    `AuroraGeodeReplay` (`digest` :32, `actions(for:in:)` :43, `verify` :74, `verifyCertificate` :103,
    `pipelineParts` :125). Its bound "any valid level with at most two free sources costs at most 840,465 work, below
    the default budget" and its warning that four free sources (`r03-g23-wide`) are never decided at any accepted
    budget fix this feature's size rule (FR-R03G2303-003).
- **Shared features reused (never forked; all committed, read on 2026-12-26):** R03-F07
  `LevelVarietyPlanner.planCurriculum` (`LevelVariety.swift:215`); R02-F23 `PuzzleValidator.certify`
  (`PuzzleValidator.swift:26`); `CurriculumAcceptance` (`verdict` :66, `accept` :109), `CurriculumBandAssembly`
  (`assemble` :53, `joinBands` :95), `CurriculumBandFiller` (`fill` :108 and :194, `fillOne` :156 and :221),
  `CurriculumRepair.repaired` (:41) with `CurriculumProbe` (:9), `CurriculumDraw.competitor` (:73) and `indices`
  (:94), `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28), `CurriculumText` (`isSlug` :18,
  `catalogDigest` :72, `levelID` :95, `resourceData` :111), `CurriculumDocument` (:24) with
  `CurriculumStore.decodeCatalog` (:37), `CanonicalJSON.leastFingerprint` (`CanonicalJSON.swift:51`),
  `PuzzleWalk.walk` (`PuzzleWalk.swift:30`), `SeededRandom` (`SeededRandom.swift:23`) and `SeedDerivation.derive`
  (`SeedDerivation.swift:31`), all in VisualCoreSimulation; and in VisualCoreMath `CellGrid` with
  `image(of:under:)` (`GridSymmetry.swift:49`), `transposedImage(of:under:)` (`CellGrid+Transpose.swift:30`) and
  `stepImage(axis:sign:under:)` (`GridSymmetry+Step.swift:21`), `GridSymmetry` (`GridSymmetry.swift:15`) and
  `IndexPermutations.all(count:)` (`IndexPermutations.swift:17`, lifted by R03-G21-03).
- **Procedural art acceptance.** This feature produces data only: levels, witnesses and a JSON resource. Every
  crystal, facet, light and aurora stays code-drawn by the scene features of R03-G23 (R03-G23-04 onwards), whose
  acceptance is actual screenshots captured from the GL renderer, never mockups; no screenshot belongs to this feature.
- **Source provenance.** Rules and solver: the committed code above. Band shapes, ideas, authored levels and every
  predicted number: the independent Python model of this specification (handed over with this draft; `run_all.py`,
  about 15 s): `rules.py`, `search.py`, `solver.py`, `levels.py` and `data.py` are the R03-G23-02 specify model
  unchanged (it reproduced all 27 pins of R03-G23-01 and the R03-G23-02 pins), `rng.py` the R03-G21-03 port of
  `SeededRandom`, `SeedDerivation` and `PuzzleWalk` (golden values checked), and `compiler.py`, `catalog.py`,
  `stats.py`, `cx.py`, `symcheck.py` and `probe.py` are written for this feature. Prediction digest
  `e26f3115799714682ebbeca51e489804cc0eecea4871f1de4edee6ffe0476d22`. The manifest seed is the first archived
  manifest row's seed `c05be896f1c7` (round3.md line 25353), read as 0x0000c05be896f1c7.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: 96 or 100 levels? → A: 100 (5 bands of 20), matching every round-three curriculum before it and the archived
  manifest's 100 rows (round3.md lines 25353 … 25452, tiers 1 … 10, ten rows each).
- Q2: What does "unique" mean when light sources are interchangeable? → A: One **placement**: exactly one set of
  (point, aim) values of the free sources lights the target aurora. The solver counts settings, and two free sources
  that swap places light the same aurora, so a unique placement has exactly f! solving settings (f the free sources):
  the committed fixtures `r03-g23-fx-small` and `r03-g23-plain` have 2 solving settings each and one placement
  (R03-G23-01 research S5). A strict count of 1 would refuse every level with two free sources (clarify Q1).
- Q3: How is a level built? → A: From a hidden setting (FR-R03G2303-004): the draft draws the crystal, the sources
  and the pre-locks; the target is the hidden setting's own aurora; an exact placement counter (FR-R03G2303-005)
  finds every other placement, and locks separate the hidden one; a seeded walk moves the free sources away; the
  R03-G23-02 solver proves the result.
- Q4: Why not probe with the solver itself? → A: Cost. In a first version of the model the repair probed with the
  solver's enumeration: band 5 alone spent 31,967,970 enumeration nodes on 5,467 probes, about 36 … 81 minutes in a
  debug build at R03-G23-02's measured 67 … 152 µs per node. The aurora is the union of the sources' fans, so a
  placement solves exactly when every fan lies inside the target and their union equals it; the counter checks that
  over at most 8 · 81 candidates per source and pairs of candidates (clarify Q3). The solver then runs once per
  surviving candidate (137 runs, 309,127 work for the whole compile in the model), and the counter equals the
  solver's count on all 137.
- Q5: Which symmetry makes two levels the same? → A: The crystal's lattice symmetries (all eight `GridSymmetry`
  cases: the four of the rectangle through `CellGrid.image(of:under:)`, the four row-column swaps into the transposed
  crystal through `transposedImage(of:under:)`, as Time-Lock Labyrinth's key) and every relabeling of the sources
  (`IndexPermutations.all(count:)`). Aims and facets map through the compass vector's image (each compass step the
  sum of two `stepImage` axis steps); a reflection also reverses the band order (band b → 2 − b). The model checked
  5,904 symmetry images: every image of a solved level is solved and validates (`symcheck.py`).
- Q6: Is a level with the same goal (crystal, aurora, locks) but another start a duplicate? → A: No, but a band may
  hold at most 2 levels with the same goal (`repeatGoal`). Single-source goals are scarce: uncut crystals of sides
  4 … 6 have only 5 unique single-source goals without a corner spill and 14 with one (model), so a goal-only key
  could not fill band 1 (it exhausted band 1's position 5 in an earlier model run); with the start keyed and no cap,
  band 1 of the final shapes holds 13 goals over 20 levels, one of them 4 times (clarify Q2).
- Q7: How many open points? → A: five, settled in the clarify session below; no
  clarification marker remains in this draft.

### Lessons applied up front (from R03-G21-03, R03-G20-03 and R03-G23-02)

- **Price the compile before fixing the method.** R03-G21-03's band-5 compile took about 60 s serial in Swift; a
  solver-probed Aurora Geode compile would take about an hour (Q4), so the cheap exact counter drives the repair and
  the solver only proves.
- **Every host test case is sized by arithmetic to at most 10 s serial** from a short measurement, and split by level
  ranges when it could pass 30 s under the parallel runner (R03-G20-03's measured factor was about 3). The plan
  measures one band in Swift before any split is fixed.
- **The RECORD rule for pins** (R03-G21-02, R03-G23-02): a non-failing helper prints `PROBE <name> <hex>` while the
  pin reads "RECORD", the value is written in after two agreeing exit-0 host runs, then compared on every run; the
  absence check is `git grep --no-index -L`, never BSD `grep -L`.
- **Run-check argv are argument lists only** (no `bash -c`, no `python3 -c`, no pipes); no absolute paths in argv.
- **No wall-clock assertion**; times are printed as probes. No soak or long replay.
- **New catalog files keep the shared helpers' order of refusals** (R03-G20-03 Q9) and R03-G23-01/02 files are not
  edited (`g2301-unchanged`, `g2302-unchanged`).

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation (the specify draft's O1 … O5); rejected alternatives are
recorded.

- Q1 (O1): What does "unique" mean for a level? → A: one placement of the free sources: solutionCount = f! for f
  interchangeable free sources. Rejected: solutionCount == 1 (refuses every level with two free sources, the committed
  fixtures included); at most one free source per level (drops the twin idea and caps band 5 at one source's reach).
- Q2 (O2): What makes two levels duplicates? → A: the same key, which includes the start and folds the 8 lattice
  symmetries and source relabelings; and at most 2 levels per goal per band (`repeatGoal`). Rejected: a goal-only key
  (cannot fill band 1); no goal cap (band 1 repeats one goal 4 times).
- Q3 (O3): Which probe drives the repair? → A: the compiler's exact placement counter over the public `exits`; the
  solver proves every surviving draft once, and a test asserts that the counter equals the solver on every solve the
  compile makes. Rejected: the solver as the probe (about an hour of debug-build compile by arithmetic).
- Q4 (O4): Is a VisualCore lift needed? → A: none; the key composes the committed `CellGrid` images, `stepImage` and
  `IndexPermutations`. The compass ring, the band reversal and the fan masks have no second user; they are lifted when a
  second game needs them. Rejected: lifting them now (one caller).
- Q5 (O5): Which variety names are used? → A: scope "r03-g23"; palettes amethyst, citrine, quartz, tourmaline, obsidian;
  ranges causticGlow 0.8 … 1.2, facetSheen 0.85 … 1.15, shimmerPace 0.9 … 1.1 (renderer hints, outside the digest, fixed
  when the resource is written; the scope keeps them apart from Geode Locksmith's). Rejected: a later rename after the
  resource is stored.

## Product meaning

Each level is a crystal with a few light sources inside it and a target aurora on its faces. The player turns and
walks the free sources until every face shows exactly its target bands. A level has exactly one placement of the
free sources that lights the target, the player can reach it in the stated number of edits, and every band teaches
two new ideas, first through two authored levels, then through 18 generated ones of rising length.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 crystals (Priority: P1)

A player opens Aurora Geode and finds 100 levels in 5 bands of 20, ordered by difficulty.

**Why this priority**: the experience is not shippable without its catalog.

**Independent Test**: compile the catalog and count levels per band and their move counts.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled, **Then** there are 100 levels, 20 per band, ids `ag-001` …
   `ag-100` in order.
2. **Given** a band, **When** its generated levels are read in order, **Then** their move counts never decrease, and
   the medians of the five bands rise strictly (model: 1, 2, 3, 4, 5).

### User Story 2 - The same catalog everywhere (Priority: P1)

The same build gives the same 100 levels on the host, on iOS 27.2 and on iOS 26.5.

**Why this priority**: the store build and every test must play the same crystals.

**Independent Test**: compare the catalog digest on every platform and compile twice.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled twice, **Then** the bytes are identical.
2. **Given** the stored resource, **When** the app loads it, **Then** its digest equals the pinned value.

### User Story 3 - Each crystal is unique, reachable, proven and fair (Priority: P1)

Every level has exactly one placement of its free sources that lights the target, reachable in its move count within
the budget, and is decided by the solver at its default budget.

**Why this priority**: an ambiguous or unreachable level breaks the puzzle's promise.

**Independent Test**: re-check every level with the solver's certificate and with independent plain oracles.

**Acceptance Scenarios**:

1. **Given** a catalog level with f free sources, **When** the solver runs, **Then** it returns `solved` with
   solutionCount = f! (1 or 2), every certificate solution a relabeling of the stored target, and
   `AuroraGeodeReplay.verifyCertificate` re-checks the count.
2. **Given** a catalog level, **When** every setting of its free sources is judged by the plain test fixtures, **Then**
   exactly f! settings solve and form one placement, and a plain breadth-first search from the start reaches a solving
   setting in exactly the move count.

### User Story 4 - An authored teaching sequence (Priority: P2)

The first two levels of each band each teach one idea with a short note.

**Why this priority**: the bands' ideas must be introduced before they are combined.

**Independent Test**: read the first two levels of each band, their idea tags and notes, and the idea use of every
level.

**Acceptance Scenarios**:

1. **Given** band k, **When** its first two levels are read, **Then** they are the authored levels in order, each
   using its tag, position 0 without the band's second idea.
2. **Given** any level, **When** its ideas are computed, **Then** none is introduced after its band.

### User Story 5 - Refusals and reports (Priority: P2)

A bad manifest, a bad authored level, an unfillable band or a tampered resource fails closed with a report.

**Why this priority**: the catalog is shipped data; any corruption must be caught before play.

**Independent Test**: feed bad manifests, recipes and tampered resources and read the typed errors.

**Acceptance Scenarios**:

1. **Given** a manifest with a bad value, **When** it is checked, **Then** a typed error names the first bad value.
2. **Given** a band that cannot be filled within its attempts, **When** it is compiled, **Then** the error names the
   band and its rejection counts by reason and no partial catalog is returned.
3. **Given** a tampered resource, **When** the app decodes it, **Then** it is refused.

### Edge Cases

- **One source, many placements.** A single source's aurora is often lit the same from several points: 900 of 1,000
  band-1 probe attempts are `ambiguous`, and band 1 allows no lock (one source must stay free; counterexample 2a).
- **Swapped twins.** With two free sources every placement solves twice (the sources swapped); the level is unique
  when f! = 2 settings form one placement (Q2; `r03-g23-fx-small`).
- **A walk that comes back.** A walk may return to a solving setting by another path; the level then refuses its
  start (`invalidLevel`, startSolved; counterexample 3b).
- **A walk that folds.** Turns that cancel or steps that come back give fewer edits than the band allows; the
  lower-bound pre-check refuses it before the solve (`outOfBand`; counterexample 3a).
- **A flagged level** (`certifiedImpossible`) never enters the catalog: its witness's commit ends `impossible`, so the
  replay fails and the shared acceptance refuses it as `unverified` (counterexample 3c).
- **Cuts that leave no side.** A draft whose cuts leave a side shorter than 1 is refused `shape` (112 of band 4's
  rejections in the model).
- **A third level with the same goal** in a band is refused `repeatGoal` (5 in band 1 in the model); a relabeled or
  mirrored copy of an earlier level is refused `duplicate` in its own band and, across bands, by `joinBands`.
- **The repair runs out.** Locks may reach the band's most with another placement still alive: `ambiguous`
  (counterexample 2b).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2303-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order.
- **FR-R03G2303-002**: Compilation MUST be a pure, deterministic function of the manifest (id "aurora-geode", seed,
  bands) and the authored recipes, with no clock, no system random source and no file input.
- **FR-R03G2303-003**: Each band MUST state its shape as in §Band shapes (sides, most cut, sources, pre-locks, most
  locks, walk, moves, slack, attempts, ideas) within the bounds of R03-G23-01, and every shape MUST keep at most 2
  free sources (sources − pre-locks ≤ 2), so every level is decided at the solver's default budget (R03-G23-02's
  two-free-source bound, 840,465 work); a manifest is checked before any level is built.
- **FR-R03G2303-004**: A generated level MUST be built from a hidden setting, drawing in this order from its
  attempt's `SeededRandom`: width, height, the four cuts NE, NW, SW, SE (each 0 … min(most cut, min(w, h) − 2)), the
  source count, per source a point index over the interior points not yet taken (`AuroraGeodeCrystal.interior` order)
  and an aim 0 … 7, the pre-lock count and per pre-lock an index over the sources not yet locked (ascending); after
  the repair, the walk length and the walk through `PuzzleWalk.walk` over `AuroraGeodePuzzle` of a shell level
  (start the hidden setting, the final locks, targets band 0 on the east facet alone, which no setting lights because
  every source lights three bands). Every draw is taken even when its range holds one value. The target is
  `AuroraGeodeCrystal.aurora` of the hidden setting on the shell level.
- **FR-R03G2303-005**: The repair MUST run through `CurriculumRepair.repaired` over the compiler's exact placement
  counter: the candidates are every (interior point not held by a locked source, aim 0 … 7) whose fan, read with the
  public `AuroraGeodeCrystal.exits` for the three bands, lies inside the target; the placements are the sets of f
  candidates on distinct points whose fans together with the locked fans light exactly the target, listed as sorted
  candidate indices in lexicographic order. While another placement remains, the competitor is the first one
  (`CurriculumDraw.competitor`), and the repair locks, at its hidden value, the free source whose hidden value the
  competitor does not use and whose lock leaves the fewest other placements (the lowest index on a tie), while fewer
  than the band's most locks are set and at least 2 sources are free; otherwise `ambiguous`.
- **FR-R03G2303-006**: Every catalog level MUST be accepted only through `CurriculumAcceptance` with every check, after
  a lower-bound pre-check (per free source a turn when its aim differs plus the compass distance between its start and
  target points, minimised over the relabelings, inside the band's moves; else `outOfBand` before the solve) and after
  `AuroraGeodeSolver.solve` returns `solved` within its default budget with a certificate, `unique` meaning
  solutionCount = f! and every certificate solution a relabeling of the hidden placement, the witness target's free
  placement equal to the hidden one, moves in the band's range and at most the budget (moves + slack), a contrast, and
  a witness `AuroraGeodeReplay.verify` accepts on the level rebudgeted to moves + slack. A `stranded` result maps to
  `unsolvable` (it cannot fire: the walk keeps the hidden setting reachable).
- **FR-R03G2303-007**: Every catalog level MUST have exactly one placement: the certificate re-checked by
  `AuroraGeodeReplay.verifyCertificate` to f!, the plain count over the test fixtures
  (`AuroraGeodeFixtures.allSettings`, `AuroraGeodeTestFixtures.swift:158`, judged with `AuroraGeodeReference.aurora`,
  :327) equal to f! with one placement, the plain breadth-first depth (`AuroraGeodeReference.successors` :417) to the
  nearest solving setting equal to the move count, and `PuzzleValidator.certify` with depth = moves giving the f!
  solved states and shortest = moves. The compiler's counter MUST agree with the solver's count on every solve the
  compile makes (model: 137 of 137).
- **FR-R03G2303-008**: No two catalog levels MAY share a geometry key (the least fingerprint, through
  `CanonicalJSON.leastFingerprint`, over the eight lattice symmetries and every source relabeling of the level rebuilt
  with id "ag-key" and budget 40) or the fingerprint of that rebuilt level; and no band MAY hold more than 2 levels
  with the same goal (the least goal image over the same symmetries: size, cuts, targets, the locked sources sorted,
  the number of free sources), refused `repeatGoal`.
- **FR-R03G2303-009**: The first 2 levels of each band MUST be authored teaching levels, each with an idea tag and a
  note of at most 80 characters; no level MAY use an idea before the band that introduces it (`CurriculumIdeas`).
  Position 0 of each band MUST use the band's first idea and MUST NOT use its second (turn without spill, twin without
  anchor, bevel without prism, trio without overlap, wide without trek); position 1 MUST use the second idea
  (§Authored levels). A recipe whose level breaks either rule is refused `recipe(index:reason: "idea")`.
- **FR-R03G2303-010**: Each level slot MUST bound its attempts (at most 10,000); a band that cannot be filled MUST fail
  with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G2303-011**: The catalog MUST have a digest over "aurora-geode" and one line per level (fingerprint, move
  count, target `line`) through `CurriculumText.catalogDigest`, pinned by the RECORD rule, and MUST be stored as a JSON
  resource (proposal: `AuroraGeodeCurriculum.json`, schema 1) through `CurriculumDocument`, which host tests
  recompile byte for byte; the app loads only a resource whose schema, entries and digest check. Each entry MUST carry
  a variety record from `LevelVarietyPlanner.planCurriculum` and its archived world and tier: world = index / 10 + 1
  and tier = world (0-based index; the archived rows carry tiers 1 … 10, ten each). The variety names are proposals
  fixed when the resource is written (clarify Q5); the variety is outside the digest.
- **FR-R03G2303-012**: Invalid manifests and authored recipes MUST be refused with a typed error (proposal:
  `AuroraGeodeCurriculumError`, reason code `r3-g23.curriculum`) naming the first bad value. Band assembly MUST use
  `CurriculumBandAssembly` and `CurriculumBandFiller`; the manifest check `CurriculumManifestCheck`; the start
  `PuzzleWalk.walk`; the key `CanonicalJSON.leastFingerprint` with `CellGrid` images and `IndexPermutations`.
  R03-G23-01/02 code keeps its behaviour and every pin; new game code goes into new files of `AuroraGeodeCore`.

### Band shapes (proposal; the probe test may only narrow them)

Moves are the witness's edit count (turns and steps); budget = moves + slack. "Sides" is the drawn width and height
range, "Cut" the most cut per corner, "n" the sources, "Pre" the sources locked before the repair, "L" the most locked
sources after it, "Tries" the attempts per slot. Free sources = n − locks ≤ 2 in every band.

| Band | Name | Sides | Cut | n | Pre | L | Walk | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 4–7 | 0 | 1 | 0 | 0 | 1–3 | 1–2 | 3 | 4,000 | turn, spill |
| 2 | two-lights | 4–6 | 0 | 2 | 0 | 1 | 2–4 | 2–3 | 3 | 4,000 | + twin, anchor |
| 3 | bevels | 5–7 | 2 | 2 | 0 | 1 | 3–5 | 3–4 | 3 | 6,000 | + bevel, prism |
| 4 | triad | 4–6 | 2 | 3 | 1 | 2 | 4–7 | 4–5 | 2 | 8,000 | + trio, overlap |
| 5 | deep-geode | 5–8 | 2 | 3 | 1 | 2 | 5–9 | 5–6 | 2 | 10,000 | + wide, trek |

Grounding (model probe, 1,000 attempts per band from `derive(0x2303 ^ band, k)`): accepted 92, 57, 99, 38, 14.
Band 5 is the costly band (2,482 attempts in the catalog, at most 417 for one slot; 65 % of the compile's solver
work). The walk ranges reach past the move ranges because a seeded walk often folds (counterexample 3a). Three free
sources were tried and gave `uncertified` and `undecided` probes, and four are never decided (R03-G23-02), hence
FR-R03G2303-003.

### Ideas

| Idea | Band | Used by a level when |
|---|---|---|
| turn | 1 | the witness turns some source |
| spill | 1 | some band of the target setting meets two facets at once (a corner) |
| twin | 2 | two sources are free |
| anchor | 2 | the level has a locked source |
| bevel | 3 | some corner is cut |
| prism | 3 | all four corners are cut (eight facets) |
| trio | 4 | the level has 3 sources |
| overlap | 4 | in the target setting two sources light the same band of the same facet |
| wide | 5 | width or height is at least 8 |
| trek | 5 | the witness steps one source at least 4 times |

Use in the model catalog: spill 89, turn 88, anchor 72, bevel 60, trio 40, twin 28, prism 25, overlap 24, trek 10,
wide 6.

### Authored levels

The first two levels of each band (model `catalog.py` §authored; search index k, moves and budget as found). Position
0 uses the band's first idea and lacks its second (FR-R03G2303-009); position 1 uses the second. Notes are proposals of
at most 80 characters, each true of its level; the lead may reword them at implement under the same rule. Literals:
width × height, cuts NE, NW, SW, SE, start `line`, locked sources, targets E … SE.

| Id | Idea | Lacks | k | Moves | Budget | Level | Note |
|---|---|---|---|---|---|---|---|
| ag-001 | turn | spill | 149 | 2 | 5 | 5×4, 0,0,0,0, `1.1/0`, –, 0,0,0,0,7,0,0,0 | Aim the light west: all three bands must reach the west face. |
| ag-002 | spill | — | 3 | 1 | 4 | 4×4, 0,0,0,0, `1.1/6`, –, 6,0,4,0,0,0,1,0 | A band that meets a corner lights both faces at once. |
| ag-021 | twin | anchor | 39 | 2 | 5 | 5×4, 0,0,0,0, `2.3/3,2.2/7`, –, 3,0,5,0,7,0,5,0 | Two free lights: either one may paint either half of the aurora. |
| ag-022 | anchor | — | 7 | 3 | 6 | 5×5, 0,0,0,0, `2.4/0,4.3/7`, 1, 6,0,1,0,2,0,5,0 | A locked light stays put: work the other light around it. |
| ag-041 | bevel | prism | 4 | 3 | 6 | 7×5, 1,1,1,0, `1.2/7,1.4/1`, 0, 4,1,3,4,0,1,3,0 | A cut corner is a face too: the bevel wants its own bands. |
| ag-042 | prism | — | 66 | 3 | 6 | 7×5, 1,2,1,2, `1.2/5,4.4/5`, –, 1,0,6,4,3,6,4,0 | All four corners cut: the crystal now has eight faces. |
| ag-061 | trio | overlap | 47 | 4 | 6 | 4×5, 1,2,1,1, `1.1/1,2.1/7,3.4/7`, 2, 6,4,1,7,7,6,1,1 | Three lights, one locked: share the aurora between the free two. |
| ag-062 | overlap | — | 100 | 4 | 6 | 6×6, 1,2,2,1, `2.3/4,5.4/2,4.3/4`, 0,2, 2,0,4,1,2,4,0,1 | Two lights may paint the same band; it still counts once. |
| ag-081 | wide | trek | 657 | 5 | 7 | 8×5, 1,1,2,2, `3.1/3,7.2/2,7.4/3`, 1, 5,2,6,0,0,7,5,7 | A wider crystal: the lights have farther to go. |
| ag-082 | trek | — | 3 | 5 | 7 | 5×6, 2,2,1,2, `1.4/4,3.5/3,4.4/1`, 0,2, 1,7,2,3,6,0,0,0 | One light must cross the crystal: four steps before it settles. |

Witnesses (model): ag-001 s0 turn 4, s0 step 2; ag-002 s0 turn 0; ag-021 s0 turn 0, s1 turn 4; ag-022 s0 turn 4,
s0 step 7, s0 step 7; ag-041 s1 turn 2, s1 step 7, s1 step 7; ag-042 s1 turn 1, s1 step 4, s1 step 5; ag-061 s0 turn
4, s1 turn 3, s1 step 1, s1 step 3; ag-062 s1 turn 0, s1 step 3, s1 step 4, s1 step 5; ag-081 s0 turn 5, s0 step 4,
s2 turn 7, s2 step 5, s2 step 6; ag-082 s1 turn 2, s1 step 5, s1 step 5, s1 step 6, s1 step 7.

### Input schema (proposal)

Manifest: `id` (slug, "aurora-geode"), `seed` (UInt64), `bands` (5), each with the fields of §Band shapes; a band
whose sources minus pre-locks exceed 2, whose ranges leave R03-G23-01's bounds, or whose most locks reach its sources
is refused. Authored recipe: band, position (0 or 1; position 0 without the band's second idea), idea tag, note
(≤ 80 characters), and the attempt seed index k that finds it (search seeds derive(derive(seed, 1000 + i), k),
i = 2 · band + position). Stored entry: id, band, position (stored as `slot`: 0 or 1 for an authored level, the filler
position 2 … 19 for a generated one, whatever its place in band order), authored flag, idea tag, note, the level
(canonical form of R03-G23-01), the target setting, the witness edits, the move count, the attempt index, the variety
record, world and tier.

### Stored catalog refusals

The decoder refuses, in order: a schema other than 1; a catalog id other than "aurora-geode"; an entry count other
than 100; a band count other than 20 in any band; an id not `ag-` + three digits in order; a level that does not
decode (any R03-G23-01 refusal); a flagged level; a level with more than 2 free sources; a target that is not a board
of the level (`isBoard`) or does not light the targets (`physicalJudge`); a witness whose replay does not reach the
target; a move count that differs from the witness; a budget below the moves; a repeated key or fingerprint; a
digest mismatch. Proposal: at least one tamper per refusal, 30 in all, each refused.

Not re-checked at load (shipped bytes are fixed; host tests prove them): uniqueness, ideas, the authored tags and
notes, band move order, goals, world, tier, variety, attempt, repairs and rejections (the proof, oracle and curriculum
tests and the byte-for-byte recompile).

### Impossible states

A stored level that already lights its target at the start; a level with every source locked; more than 2 free
sources; a flagged level in the catalog; a witness edit on a locked source; a target that does not light the
target aurora; two catalog levels with one key; a third level of a band with one goal; a band whose generated moves
decrease; a level with more than one placement; a counter count that differs from the solver's. Each is refused by
the decoder or the level loader, or caught by a test.

### Nonfunctional guardrails

- Every host test case MUST finish within 30 s under the parallel runner; cases are sized to at most 10 s serial and
  split by level ranges. By arithmetic from R03-G23-02's probe (fx-small 2,366 work in 159 ms, 67 µs per unit; worst
  10,000 in 1,516 ms, 152 µs per unit): re-solving all 100 stored levels costs 257,172 work (bands 2,566; 5,597;
  30,098; 43,656; 175,255), 17 … 39 s serially, band 5 alone 11.7 … 26.6 s, so the band-5 proofs run in at least
  three ranges; the largest single level (38,168 work) takes 2.6 … 5.8 s. The plan measures before it fixes ranges.
- The compile (model: 137 solver runs, 309,127 work, 20.7 … 47.0 s serially by the same arithmetic, band 5 201,690;
  5,452,848 calls of `exits` by the counter, cost to be measured) is recompiled byte for byte in `RecompileRange`
  cases by band and slot range through `compileSlot` (`CurriculumBandFiller.fillOne` with the band's stored authored
  entries and stored generated entries of lower slot as the seen set and goal counts), each measured serially before
  the table is fixed and split again above 10 s.
- The one exemption from the 30 s rule is the write path `writeCurriculum`: it compiles the whole catalog only under
  `VC_WRITE_CURRICULUM=1`, as a tool run alone in the foreground bounded by `timeout 540`, returns at once without the
  variable, and is never part of a host, simulator or CI pass.
- Memory, by arithmetic: at most 8 · 81 = 648 candidates and 648 · 647 / 2 = 209,628 candidate pairs per counter
  call (model: at most 192 candidates); a certificate at most the solver's cap of 65,536 entries (model at most
  21,374); breadth-first states at most 18,940 per level in the model; every test case below 16 MB of live data. No
  memory figure is asserted; device memory belongs to the device campaign.
- Order independence: `Set` and `Dictionary` values (ideas, seen keys, goals, rejections, variety) serve membership
  and lookup only; every listing that reaches the resource or the digest has a defined order (draw order, slot,
  index, sorted locks, sorted candidate indices) and is encoded by `CanonicalJSON` with sorted keys.
- No soak, no long replay, no wall-clock assertion on CI.

### Key Entities

- **Curriculum manifest**: id, seed, five band shapes.
- **Band shape**: the fields of §Band shapes.
- **Authored recipe**: band, position, idea tag, note, search index.
- **Draft**: crystal, hidden setting, pre-locks; the target is its aurora.
- **Placement**: one set of (point, aim) values of the free sources; f! settings.
- **Catalog entry**: level, target, witness, moves, attempt, ideas, variety, world, tier.
- **Catalog**: 100 entries and their digest.
- **Rejection report**: band, slot and counts by reason.

## Success Criteria *(mandatory)*

- **SC-R03G2303-001**: The catalog holds 100 levels, 20 per band, and 100 % of witnesses verify within their budget.
- **SC-R03G2303-002**: 100 % of levels have exactly one placement, proven by a certificate re-checked to f! and by the
  plain count; the plain breadth-first depth equals the move count on 100 of 100; every level has at most 2 free
  sources and is decided at the default budget (model: most work 38,168, largest certificate 21,374).
- **SC-R03G2303-003**: No two levels share a key or a fingerprint and no band holds more than 2 levels of one goal
  (model: 100 keys, 95 goals); a mirrored copy and a source-relabeled copy of authored level `ag-062` are refused as
  `duplicate` in band 4 and `untaught` in band 3.
- **SC-R03G2303-004**: The catalog digest matches the pinned value on the host, iOS 27.2 and iOS 26.5 (3 of 3), and
  compiling twice gives identical bytes.
- **SC-R03G2303-005**: The first 2 levels of each band are the authored ones in order; 0 levels use an idea early.
- **SC-R03G2303-006**: Generated moves never decrease within a band, and band medians rise strictly (model: 1, 2, 3,
  4, 5).
- **SC-R03G2303-007**: At least 6 invalid manifests or recipes, 1 unfillable band, the 3 counterexamples and 30 of 30
  tampered resources are each refused as stated; the counter equals the solver's count on every compile solve.
- **SC-R03G2303-008**: R03-G23-01/02 pins and files and the VisualCore sources stay unchanged, and the new tests run
  on every change within the CI group's time budget.

## Model predictions (for the tests; the Swift values are the evidence)

Prediction digest `e26f3115799714682ebbeca51e489804cc0eecea4871f1de4edee6ffe0476d22`; catalog digest
`264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455` (the line format of FR-R03G2303-011; pinned only by
the RECORD rule). The model runs in about 7 s for the catalog and about 15 s in all in Python.

| Band | Attempts (worst slot) | Rejections | Generated moves | Median | Most search work | Most states | Most certificate |
|---|---|---|---|---|---|---|---|
| 1 | 236 (57) | ambiguous 210, outOfBand 2, invalidLevel 1, repeatGoal 5 | 1 × 15, 2 × 3 | 1 | 169 | 51 | 160 |
| 2 | 309 (57) | ambiguous 278, outOfBand 11, invalidLevel 1, duplicate 1 | 2 × 18 | 2 | 2,913 | 73 | 2,661 |
| 3 | 197 (45) | ambiguous 115, outOfBand 58, invalidLevel 2, untaught 4 | 3 × 15, 4 × 3 | 3 | 10,529 | 2,734 | 10,106 |
| 4 | 872 (200) | ambiguous 430, outOfBand 308, shape 112, invalidLevel 4 | 4 × 18 | 4 | 7,905 | 3,274 | 7,437 |
| 5 | 2,482 (417) | ambiguous 1,885, outOfBand 572, invalidLevel 7 | 5 × 15, 6 × 3 | 5 | 21,977 | 18,940 | 21,374 |

Authored moves: 2, 1 (band 1); 2, 3; 3, 3; 4, 4; 5, 5. Sources: 1 in band 1, 2 in bands 2 and 3, 3 in bands 4 and 5;
free sources 1 on 72 levels and 2 on 28; budgets 4 … 8; 34 square crystals; 8 … 40 interior points; contrasts 99
`dark`, 1 `stray`; witnesses 107 turns and 204 steps. All 100 pass the independent re-check; 100 distinct keys.

## Replay, invalid actions, UI and limits

Replay uses `AuroraGeodeReplay.digest`, `actions(for:in:)` and `verify` unchanged; a stored witness replays as its
edits on ticks 1 … n and a commit on tick n + 1. Invalid actions keep the R03-G23-01 refusals and cues of
`AuroraGeodePlay` (unknown source, value out of range, locked source, outside the crystal, occupied, unchanged,
budget exhausted, stale tick, nothing to undo or redo, level ended), without changing state. The UI shows band,
position and the authored note; it is built by later scene and interface features. Limits: budget ≤ 40 (model ≤ 8),
at most 2 free sources and 3 sources per level, attempts ≤ 10,000 per slot, the solver's default budget per solve.

## Counterexamples (real cases the compiler must catch)

1. **Many answers without the method.** The committed `r03-g23-cx-detour` (R03-G23-02 data, 3 sources, s1 locked)
   has 6 solving settings, 3 placements of its two free sources: a raw count would call it 6 answers, the placement
   rule 3, and either way it is ambiguous. The committed `r03-g23-fx-small` has 2 solving settings and one placement
   (the swap): `isUnique` (solutionCount == 1) would refuse it, the placement rule accepts it.
2. **Ambiguous without a lock to spend.** (a) Band 1, position 2, attempt 0: a 7 × 4 uncut crystal, one source at
   (2, 1) aimed SE (`2.1/7`), target E {2} and S {0, 1} (4,0,0,0,0,0,3,0): 15 placements light it, and band 1
   allows no lock, so the draft is refused `ambiguous`. (b) Band 4, position 2, attempt 3: 6 × 6, cuts 2,2,2,1, hidden
   `3.3/5,3.2/0,2.4/5`, s1 pre-locked: 107 placements (214 settings); the competitor `1.2/0,3.2/0,2.4/5` uses s2's
   hidden value, so the repair locks s0 (12 other placements left before, 7 after); band 4 allows 2 locks and one
   source must stay free, so the draft is refused `ambiguous`.
3. **Walk failures and a flag.** (a) Band 3, position 2, attempt 8: the walk s1 step 4, s1 turn 4, s1 step 1, s1
   turn 2 from `1.3/5,3.1/1` ends at `1.3/5,3.2/2`, 2 edits away (`outOfBand` at the pre-check; the solver agrees).
   (b) Band 1, position 2, attempt 441: the walk s0 turn 5, s0 turn 0, s0 turn 4 returns to the hidden aim at
   `1.3/4`, which solves (`invalidLevel`, startSolved). (c) The committed `r03-g23-cx-flag` solves in 2 edits but is
   flagged, so its witness commit ends `impossible` and `verify` is false (`unverified`).

## Rejection as a duplicate

A candidate is a duplicate when its geometry key or its "ag-key" fingerprint is in its band's seen set or, across
bands, in another band (`joinBands`). The key covers size, cuts, targets and every source's point and aim with the
locks, up to the eight lattice symmetries and the source relabelings; budget and id are not keyed. A candidate is a
`repeatGoal` when two levels of its band already have its goal (size, cuts, targets, locked sources and free count up
to the same symmetries). This feature itself is rejected as a duplicate of earlier work if it adds a second solver,
a second judgement path beside the committed crystal rules (the counter reads only the public `exits`), a private
copy of a shared curriculum helper, or a second catalog for Aurora Geode.

## Exit gates

Host: every new test passes and the 110 R03-G23-01/02 tests are unchanged (`g2301-unchanged`, `g2302-unchanged`).
Simulators: the catalog digest on iOS 27.2 and iOS 26.5 (`core-27`, `core-26`, `--only-testing AuroraGeodeCoreTests`
through `scripts/xcodebuild_package.py`). CI: `ci-mirror-a` below 459 s (a value above 432 s noted in the evidence
note), or, at 459 s or more or stopped at 540 s, the move to group e recorded with `ci-mirror-e` and `ci-mirror-a-r2`
(and group f should `ci-mirror-e` reach 459 s); the pushed run read with `ci-read` (deferrable by the owner ruling of
2026-12-26, stated honestly). VisualCore unchanged (`vc-unchanged`), the reference chunks `reference-1` and
`reference-2`, documented declarations of `AuroraGeodeCore` (0 undocumented), the catalog check and the README row.

Evidence types: exact command exit (a `migration_ledger.py run-check` record), independent replay proof (certificate
re-check, plain count, plain depth, `certify`, witness replay, the lead's model), source hash (the commit a check ran
on, the pinned digest) and simulator xcresult (iOS 27.2, iOS 26.5). Final render screenshots are not applicable (this
feature draws nothing; they belong to the scene features of R03-G23); signed device samples come only after
ImplementationLock-100. A ticked box is never evidence by itself.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCurriculum.swift` (manifest, bands, ideas, entries,
  catalog decode, error).
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCurriculum+Authored.swift` (ten recipes).
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCompiler.swift` (draft, counter, repair, walk, pre-check,
  finish, key, goal).
- `Packages/ExperiencesRound03/AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json` and the resources line for
  `AuroraGeodeCore` in `Packages/ExperiencesRound03/Package.swift` (the target has none today, :136 … 139).
- Tests in `Packages/ExperiencesRound03/AuroraGeode/CoreTests/`: `AuroraGeodeCompilerTests.swift`,
  `AuroraGeodeCurriculumTests.swift`, `AuroraGeodeCurriculumPinSetTests.swift`, `AuroraGeodeOracleTests.swift`,
  `AuroraGeodeProbeTests.swift`, `AuroraGeodeRecompileTests.swift`.
- `README.md` (row and date), `docs/automatedtesting.md` (entry); `.github/workflows/ci.yml` only if the group move
  runs.

## Assumptions

The R03-G23-01/02 rules and solver are final. The Swift compiler mirrors the model's draw order exactly. Times are
from the Python model and R03-G23-02's probe and must be measured in Swift. The archived "cap solver depth at 14 …
50 moves" per world is an upper bound the catalog stays far below (moves ≤ 6, budget ≤ 8).

## Dependencies

R03-G23-01, R03-G23-02, the shared curriculum helpers of VisualCoreSimulation, `CellGrid`, `GridSymmetry` and
`IndexPermutations` of VisualCoreMath, R03-F07, R02-F23.

## Out of scope

Scene, sound and UI; device runs; any change to rules or solver; any change to VisualCore.
