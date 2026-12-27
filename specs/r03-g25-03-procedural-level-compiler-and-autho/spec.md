# Feature Specification: R03-G25-03 — Geode Locksmith: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g25-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented; close pending (2026-12-27)

**Ledger gate**: R03-G25-03 (migration ledger, game feature of experience R03-G25) · FR-R03G2503-###,
SC-R03G2503-###, T-R03G2503-###

**Input**: the archived R03-G25-03 `/speckit-specify` prompt (round3.md line 26892) with the canonical overrides of the
invocation. Feature contract: seeded generation, difficulty bands, uniqueness and reachability checks and a complete
catalog of 96 or 100 levels. Product intent (round3.md line 26663 onwards): cut and rotate nested geode rings to align
hidden crystalline keys. Math foundation (archived): "vertex planes n·x<=d; polytope clipping with epsilon-scaled
robust predicates"; solver basis: "exact discrete state BFS + convex clipping check on candidate action".

Canonical overrides:

- **Packaging (ADR-0009).** R03-G25 (`r03-g25.geode-locksmith`, premium) is an experience inside the single
  VisualCore app. This feature extends `GeodeLocksmithCore` in `Packages/ExperiencesRound03` and adds no app target,
  bundle identifier, XcodeGen scheme or store listing. Entitlement comes from the shared purchase controller (tier:
  premium); nothing in this feature touches it, unlocks or gates a level. No advertising, tracking or accounts of any
  kind. The source's price, "no IAP", per-round device campaign and prior-round device prerequisites are superseded.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No install, launch or test on a physical device
  before ImplementationLock-100; any later device observation of the catalog is tagged for after it. The one
  simulator run of this gate uses the iOS 27.2 runtime (`sim-27.2`); iOS 26.5 (`sim-26.5`) is run at X-R03-G25.
- **CI group.** `GeodeLocksmith` is in group a of `round03-host-tests` (.github/workflows/ci.yml:296; moved from group
  c at R03-G23-02, :292-295); group a's local mirror took 335.4 s on R03-G25-02's final tree (commit `12823e877`).
  The new tests join that filter. If group a's measured mirror passes 432 s (warning) the evidence note records it;
  at 459 s or more `GeodeLocksmith` moves to group e (holding only `PendulumTimeglass`, ci.yml:332-333), or alone to
  the next free group letter, read at the edit (g on 2026-12-26), should group e's mirror then reach 459 s, recorded
  with the measurement as R03-G19-04 did. Aurora
  Geode and Snowflake Foundry share group a and their curricula (R03-G23-03, R03-G24-03) are specified the same day,
  so the plan measures group a on the tree that holds whichever of them is installed first (clarify Q4).
- **Reference regression** (the seven-step ProjectM regression in two chunks) runs only if VisualCore changes, which
  it does if this gate implements the shared `HexSymmetry` lift first (clarify Q1).
- **Prior completions** (traceability to the 2 earlier features of this game; facts read on 2026-12-26):
  - R03-G25-01 (recorded in `1f7d07319`): `GeodeLocksmithLevel` (GeodeLocksmithLevel.swift:166; version 1; id a slug
    of at most 32 characters; R rings, 2 or 3, about an empty core; 1 … 36 crystals at distance 1 … R, row-major,
    every ring holding one; R turns 0 … 5; a cut normal 0 … 5 and offset −R … R; sorted `locked` rings, at most R; a
    target of 1 … 36 cells at distance 1 … R; budget 1 … 40; the `certifiedImpossible` flag; a solved start refused
    `startSolved`; reason codes "r3-g25.<code>", :38-85; `maxBudget` 40 :180; `freeRings` :356; `startState` :363;
    `fingerprint` :307; `decode` :317), `GeodeLocksmithState` (:94, `line` :111, "turns/normal/offset"),
    `GeodeLocksmithEdit` (:122), `GeodeLocksmithJudgement` (:134), and `GeodeLocksmithGeode` (GeodeLocksmithGeode.swift:
    a ring's crystals turned by `HexCell.rotated(by:)`, the cut n·(q, r) ≤ offset over the six `normals` :77 through
    the shared `HalfSpace`, the key the placed crystals on the cut's side; `physicalJudge` :147 gives `missing`, then
    `excess`, then `solved`; `moves` :157, `applied` :176, `domainSizes` :203, `state(_:values:)` :214,
    `firstViolation` :231, `judgementDigest` :283; the level-free kernel `keyCells(rings:crystals:state:)` :374 and
    `judgement(key:target:)` :386, internal, used by the level's own start check), the play (`GeodeLocksmithPlay`
    GeodeLocksmithPlay.swift:121, `ActionRejected` :57 with nine reasons :59-79) and the puzzle contract
    (`GeodeLocksmithPuzzle` GeodeLocksmithPuzzle.swift:18, rules id "r03-g25-geode-locksmith").
  - R03-G25-02 (recorded in `92f08f36a`): `GeodeLocksmithSolver.solve(_:start:budget:)` (GeodeLocksmithSolver.swift:127;
    the shared rings-and-lines `CheapestDialSearch.run` over the normal (a ring of 6), the offset (a line of 2R + 1)
    and one ring of 6 per free ring; the solving state nearest the start in edits, its ±1 edits, the count of solving
    states and a refutation certificate; `defaultBudget` 20,000, `maxBudget` 100,000,000, `certificateLimit` 65,536,
    :114-119; a valid level visits at most 10,885 nodes), the results `solved`, `trivial`, `unsolvable`, `undecided`
    (:95), `GeodeLocksmithWitness` (target, moves, changedEntries, solutionCount, work, contrast, certificate,
    contradictsFlag; `isUnique` :88; :52), `GeodeLocksmithContrast` (:35), `GeodeLocksmithPuzzle.isBoard` (:271),
    the internal `editDistance` and `wraps`, and `GeodeLocksmithReplay` (`digest` :22, `actions(for:in:)` :31,
    `verify` :62, `verifyCertificate` :89, `pipelineParts` :109). Its test oracles are reused here:
    `GeodeLocksmithFixtures.allStates` (GeodeLocksmithTestFixtures.swift:179), `GeodeLocksmithPlain.judgeText` (:324,
    written without the kernel), `GeodeLocksmithSolverFixtures.plainCount` and `breadthFirst`
    (GeodeLocksmithSolverTests.swift:203, :211; `PuzzleShortestPath.search`) and `checkPin` (the RECORD rule,
    GeodeLocksmithTestFixtures.swift:30).
- **Shared features reused (never forked):** R03-F07 `LevelVarietyPlanner.planCurriculum` (LevelVariety.swift:215);
  R02-F23 `PuzzleValidator.certify` (PuzzleValidator.swift:26); `CurriculumAcceptance` (`verdict` :66, `accept` :109),
  `CurriculumBandAssembly` (`assemble` :53, `joinBands` :95), `CurriculumBandFiller` (`fill` :108, `fillOne` :156),
  `CurriculumRepair.repaired` (:41) with `CurriculumProbe`, `CurriculumDraw.start` (:41) and `competitor` (:73),
  `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28), `CurriculumText` (`isSlug` :18,
  `catalogDigest` :72, `levelID` :95, `resourceData` :111), `CurriculumDocument` (:24) with
  `CurriculumDocument.decodeCatalog` (CurriculumStore.swift:37), `CanonicalJSON.leastFingerprint`
  (CanonicalJSON.swift:51), `RingTurns.costRows(from:sizes:wraps:)` (RingTurns.swift:173), `HexCell.rotated(by:)` and
  `HexCell.ring(_:)` (HexCell.swift:59, :87), `SeededRandom` and `SeedDerivation.derive`.
- **Procedural art acceptance.** This feature produces data only. Every ring, crystal, cut and key stays code-drawn by
  the scene features of R03-G25 (R03-G25-04 onwards); their acceptance is actual screenshots captured from the GL
  renderer, never mockups, and they belong to those features, not to this one.
- **Source provenance.** Rules and solver: the committed code above. Bands, ideas and every predicted number: the
  independent Python model of this specification (rules and solver modelled from the committed code's documented
  behaviour and checked against the R03-G25-02 spec's model table: all 7 solvable fixtures and cx-cleave give the
  same verdict, edits, count, work, certificate split, target, witness and contrast, and the fx-small, cx-short and
  cx-flag fingerprints `ed55e530…`, `b249cc15…`, `4beb07fb…` match; `SeededRandom`, `SeedDerivation` copied unchanged
  from the R03-G21-03 model, golden values checked; the compiler, catalog, oracle and counterexamples written for this
  feature), prediction digest `e4c1ebf5276167eb4e82a7a539e225cfb8ddabc4e8237eb22be0862a35fa9fe5` (two agreeing
  runs). The manifest seed is the first archived manifest row's seed `8d2ea7afd36b` (round3.md line 27483), read as
  0x00008d2ea7afd36b.
- **The archived basis, as the committed kernel has it.** There is no polytope clipping and no epsilon: R03-G25-01
  made the cut one integer half-plane n·(q, r) ≤ offset over the cells of 2 or 3 hexagonal rings, and the solver is
  an exhaustive product search with a certificate (not a breadth-first search). This feature compiles levels for that
  kernel; the archived words are kept only as provenance.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: 96 or 100 levels? → A: 100 (5 bands of 20), matching the round-three curricula before it and the archived
  manifest's 100 rows (round3.md lines 27483 … 27582, tiers 1 … 10, ten rows each).
- Q2: How is a level built? → A: from a hidden state (FR-R03G2503-004): the draft draws each ring's crystals, the
  hidden ring turns and the hidden cut; the target is the hidden state's key; an exact counter judges every state of
  the free coordinates; ring locks separate the hidden state from its competitors; the start is drawn around the
  hidden state at an edit distance inside the band.
- Q3: Which symmetry makes two levels the same? → A: the hexagon's twelve symmetries (six turns about the core, each
  with and without the mirror (q, r) → (r, q)). A turn by k maps every cell by `rotated(by: k)` and normal index n to
  n + k; the mirror maps ring turns t to −t, normals by [2, 1, 0, 5, 4, 3] and keeps every edit distance, so solution
  counts and move counts are preserved (the model checks both on two images of `gl-041`). The geometry key is the
  least fingerprint over the twelve images of: the ring count, every ring's crystals as placed at the target state,
  the locked rings, the target cells and the target cut. Keying the placed crystals also identifies two levels that
  differ only by re-basing a ring (its stored crystals turned one way and its turns the other).
- Q4: How is uniqueness reached? → A: the exact counter and ring locks (`CurriculumRepair`). The rules have no cut
  lock, so a competitor that differs from the hidden state only in the cut cannot be separated and the draft is
  refused `ambiguous` (counterexample 1b); a ring whose crystals repeat under a half turn gives two turns that solve
  and is separated by locking it (counterexample 2). The committed `r03-g25-tight` fixture has two solving states and
  would be refused (counterexample 1).
- Q5: How many open points? → A: five, settled in the clarify session below.

### Lessons applied up front (from R03-G21-03, R03-G20-03 and earlier curricula)

- A plain-oracle case serial at about 12.8 s ran 32 … 39 s under the parallel runner (R03-G20-03 reconcile R9).
  Every host test case here is sized to at most 10 s serial by arithmetic from a short measurement and split by level
  ranges when it would pass 30 s under the parallel runner.
- The Swift band-5 compile of R03-G20-03 took about 2.8 times the Python model; the plan measures one band in Swift
  before it fixes any split (model: the whole catalog compiles in 3.0 s, band 5 in 1.7 s).
- New catalog files keep the shared helpers' order of refusals and the RECORD rule for pins (R03-G20-03 Q9;
  R03-G21-03's non-failing RECORD helper and pin set).
- The level refuses a solved start (`startSolved`), so the counter and the repair probe cannot build a level at the
  hidden state; they judge on the internal level-free kernel (`keyCells`, `judgement`), as R03-G21-03 judged on a
  level-free sketch (planning finding carried over).

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation (O1 … O5); O1 is reconciled with R03-G24-03's clarify
Q2; rejected alternatives recorded.

- Q1 (O1): Is the hexagon mirror lifted into VisualCoreMath, and how? → A: yes, as part of one lift of the hexagon's
  twelve symmetries, `HexSymmetry` in VisualCoreMath (it provides the six turns and the mirror (q, r) → (r, q)),
  reconciled with R03-G24-03 clarify Q2: whichever of R03-G24-03 and R03-G25-03 reaches implement first lifts it with
  `///` docs, API baseline lines, brute-force tests for all twelve images over the cells of radius 0 … 3 and the
  seven-step reference regression in two chunks, in its own install window before the compiler; the other adopts it.
  Rejected: a bare `HexCell.mirrored()` lifted on its own (two lifts for one group); a private mirror in the Geode
  Locksmith compiler (rule 13).
- Q2 (O2): Does the geometry key fold all twelve images or the six turns only? → A: all twelve; the mirror is an exact
  symmetry of the rules (§Clarifications Q3), and a turns-only key would let a mirrored copy pass as new. Rejected: six
  turns.
- Q3 (O3): How is a level's start drawn? → A: `CurriculumDraw.start` (the state is a vector of rings and one line, the
  shape the dial draw serves in nine committed compilers; its distance closure fixes the edit distance directly; the
  model fills every slot within 9 attempts). Rejected: `PuzzleWalk.walk` (not modelled; a walk folds back).
- Q4 (O4): Which CI host group runs the curriculum suites? → A: `GeodeLocksmith` stays in group a; the 432 s / 459 s
  rule is applied on the tree that holds the first of the three same-day curricula installed (Aurora Geode, Snowflake
  Foundry, Geode Locksmith), with group e, then the next free group letter, as the fallback. Never moved before a
  measurement.
  Rejected: a new group up front.
- Q5 (O5): Which variety names are used? → A: scope "r03-g25"; palettes amethyst, citrine, agate, quartz, obsidian;
  ranges facetGlow 0.8 … 1.2, shellIridescence 0.85 … 1.15, sparkleRate 0.9 … 1.1 (renderer hints only, outside the
  digest, fixed when the resource is written). The scope
  keeps them apart from Aurora Geode's palettes, four of which have the same names. Rejected: a second name set.

### Session 2026-12-26 (checklist)

Rulings of the lead on the plan's open points, written into the requirements above and below, and corrections found by
the checklist:

- O1: iOS 26.5 is read at X-R03-G25; this gate has one iOS 27.2 pass (US2, SC-R03G2503-004, §Exit gates).
- O2: `HexSymmetry` is lifted by whichever of R03-G24-03 and R03-G25-03 implements first; this gate expects to adopt.
- O3: the largest number of discovered states is the model's count and is not asserted (FR-R03G2503-006).
- O4: the CI probe makes 40 attempts in bands 4 and 5 (§Nonfunctional guardrails).
- O5, O6: the two games keep their own table of six normals; no row reruns the other games' curricula.
- O7: the notes and variety names are final; `gl-082`'s note was false at its start and is corrected.
- The decoder's load time is a measured requirement of at most 1.0 s (FR-R03G2503-010, SC-R03G2503-009).
- Copies of `gl-041` name the shape they are judged with (SC-R03G2503-003); 34 tampers and 20 manifest refusals
  (SC-R03G2503-007); the pin must equal the model's digest (SC-R03G2503-004).

### Session 2026-12-26 (analyze)

Points P1 … P16 of the tasks step are ruled as recommended there. In this spec that changes the load fallback (FR-010,
SC-007, SC-009), the "idea" refusal (FR-008), the authored recompile, the meaning of "compiling twice" (SC-004), the
duplicate rule across bands and the CI group wording. The full list is in tasks.md §Analyze amendments.

## Product meaning

Each level is a small geode: two or three hexagonal rings of crystals about an empty core and one straight cut. The
player turns free rings and tilts or slides the cut until the crystals on the cut's side are exactly the target key.
A level has exactly one opening state, the player can reach it in the stated number of edits within the budget, and
every band teaches two new ideas through two authored levels, followed by 18 generated levels of rising length that
use the ideas taught so far (§Ideas states how often).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 geodes (Priority: P1)

A player opens Geode Locksmith and finds 100 levels in 5 bands of 20, ordered by difficulty.

**Why this priority**: the experience is not shippable without its catalog.

**Independent Test**: compile the catalog and count levels per band and their move counts.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled, **Then** there are 100 levels, 20 per band, ids `gl-001` …
   `gl-100` in order.
2. **Given** a band, **When** its generated levels are read in order, **Then** their move counts never decrease, and
   the medians of the generated levels of the five bands rise strictly.

### User Story 2 - The same catalog everywhere (Priority: P1)

The same build gives the same 100 levels on the host and on iOS 27.2 (here) and on iOS 26.5 (read at X-R03-G25).

**Why this priority**: the store build and every test must play the same geodes.

**Independent Test**: compare the catalog digest on the host and on iOS 27.2 and compile twice.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled twice, **Then** the bytes are identical.
2. **Given** the stored resource, **When** the app loads it, **Then** its digest equals the pinned value.

### User Story 3 - Each geode is unique, reachable, proven and fair (Priority: P1)

Every level has exactly one opening state, reachable in its move count within the budget.

**Why this priority**: an ambiguous or unreachable lock breaks the puzzle's promise.

**Independent Test**: re-check every level with the solver's certificate and with independent plain oracles.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** it returns `solved` with count 1 and the stored
   target state, and the certificate re-checks to 1.
2. **Given** a catalog level, **When** every board is judged by the plain fixtures, **Then** exactly one opens the
   lock, and a breadth-first search from the start reaches the stored target in exactly the move count.

### User Story 4 - An authored teaching sequence (Priority: P2)

The first two levels of each band each teach one idea with a short note.

**Why this priority**: the bands' ideas must be introduced before they are combined.

**Independent Test**: read the first two levels of each band, their idea tags and notes, and the idea use of every
level.

**Acceptance Scenarios**:

1. **Given** band k, **When** its first two levels are read, **Then** they are the authored levels in order, each
   using its tag.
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

- A draft whose hidden cut holds no crystal has an empty target, which the level refuses (`target`); the compiler
  rejects it `invalidLevel` before the counter (model probe: 35 of 1,000 band-3 attempts, 5 in band 4, 2 in band 5).
- A competitor that differs only in the cut (two cuts keep the same crystals) has no ring to lock: `ambiguous` at once
  (model: 55 catalog rejections are `ambiguous`, counterexample 1b).
- A ring whose crystals repeat under a half turn opens at two turns; locking it separates them only if the band
  allows another lock (counterexample 2).
- A start draw equal to the hidden vector, or one that already opens the lock, is skipped; a draw whose edit
  distance lies outside the band is skipped; sixteen misses reject the draft `noStart` (counterexample 3a).
- A flagged level (`certifiedImpossible`) never enters the catalog; the shared acceptance refuses it as `unverified`
  (counterexample 3c), and an unsolvable flagged level as `unsolvable` (3d).
- A turned or mirrored copy of an earlier level is refused `duplicate` in its own band. One band earlier the shared
  acceptance decides first: a 4-move copy of `gl-041` is `outOfBand` under band 2's own shape (moves 2–3), and
  `untaught` when it is judged with band 3's shape at band 2's index (the idea gate runs before the duplicate check).
- The hidden offset never equals R (every band's offset range stops below it): at offset R every crystal lies on the
  cut's side for all six normals, so such a draft could never be unique.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2503-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order.
- **FR-R03G2503-002**: Compilation MUST be a pure, deterministic function of the manifest (id "geode-locksmith",
  seed, bands) and the authored levels, with no clock, no system random source and no file input.
- **FR-R03G2503-003**: Each band MUST state its shape as in §Band shapes (rings, crystal counts per ring, hidden offset
  range, pre-locks, most locks, start half widths, moves, slack, attempts, ideas), within the bounds of R03-G25-01; a
  manifest is checked (`CurriculumManifestCheck.validate`) before any level is built.
- **FR-R03G2503-004**: A generated level MUST be built from a hidden state, drawing in this order from its attempt's
  `SeededRandom`: per ring index 0 … R − 1 its crystal count, then that many cells one by one, each an index into the
  ring's unused cells (`HexCell.ring(_:)` order, row-major); per ring its hidden turn 0 … 5; the hidden normal 0 … 5;
  the hidden offset in the band's range; the pre-lock count and, one by one, the pre-locked rings among the unlocked
  ones. Every draw is taken even when its range holds one value (`SeededRandom.int` consumes one draw then). The
  target is the hidden state's key. The counter MUST judge every state of the free coordinates (normal, offset, free
  rings inside out, odometer order) on the level-free kernel and list the opening states; the repair MUST use
  `CurriculumRepair` with the competitor of `CurriculumDraw.competitor`, locking at its hidden turn the free ring
  where the competitor differs that leaves the fewest opening states (the inner ring on a tie), at most 3 rounds,
  while fewer than the band's most locks are locked and two rings are free; otherwise `ambiguous`. The start MUST be
  drawn by `CurriculumDraw.start` around the hidden vector (half widths per band, `moves` the band's range, 16 tries,
  `distance` the ring-and-line distance of `RingTurns.costRows(from:sizes:wraps:)`, `solves` the kernel judgement).
- **FR-R03G2503-005**: Every catalog level MUST be accepted only through `CurriculumAcceptance` with every check,
  after `GeodeLocksmithSolver.solve` returns `solved` within its default budget, with the hidden state as its
  target, moves in the band's range and at most the budget (moves + slack), a contrast, and a witness
  `GeodeLocksmithReplay.verify` accepts at the stored budget.
- **FR-R03G2503-006**: Every catalog level MUST have exactly one opening state: the certificate re-checked by
  `GeodeLocksmithReplay.verifyCertificate` to a count of 1, the plain count (`plainCount` over `allStates` and
  `GeodeLocksmithPlain.judgeText`) equal to 1, the breadth-first depth (`breadthFirst`) equal to the move count,
  its end state equal to the stored target, and `PuzzleValidator.certify` with depth = moves giving one solved state
  and shortest = moves. The independent judgement is the plain count's; `breadthFirst` and `certify` are separate
  searches over the committed puzzle rules. At most 9,072 boards per level; the number of states a search discovers
  depends on when it tests the goal (the model's count: at most 4,147) and is never asserted.
- **FR-R03G2503-007**: No two catalog levels MAY share a geometry key (§Clarifications Q3) or the fingerprint of their
  level rebuilt with id "gl-key" and budget 40.
- **FR-R03G2503-008**: The first 2 levels of each band MUST be authored teaching levels, each with an idea tag and a
  note of at most 80 characters; no level MAY use an idea before the band that introduces it (`CurriculumIdeas`).
  Position 0 of each band MUST use the band's first idea and MUST NOT use its second (turn without shift, tilt
  without lock, pair without thin, shell without crowd, halfturn without hollow); position 1 MUST use the second
  idea (§Authored levels). The second idea is the idea of the band's position-1 recipe. A recipe whose level breaks
  either rule is refused `recipe(index:reason: "idea")`; a recipe whose candidate is rejected is refused with the
  rejection's own reason.
- **FR-R03G2503-009**: Each level slot MUST bound its attempts (at most 10,000); a band that cannot be filled MUST fail
  with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G2503-010**: The catalog MUST have a digest over "geode-locksmith" and one line per level (fingerprint, move
  count, target state line) through `CurriculumText.catalogDigest`, pinned by the RECORD rule, and MUST be stored as
  a JSON resource (proposal: `GeodeLocksmithCurriculum.json`, schema 1) through `CurriculumDocument`, which host tests
  recompile byte for byte; the app loads only a resource whose schema, entries and digest check. Because `load()` runs
  while a player waits, `load()` over all 100 entries MUST take at most 1.0 s on the host in a debug build, measured
  serially by the `load-measure` run-check from its printed line and never asserted by a test. Above 1.0 s two
  re-checks, `GeodeLocksmithReplay.verify` and the repeated key or fingerprint (S12), move out of the decoder. They
  form one named internal check (`isProven`) that a host test then runs over all 100 stored entries. The decoder keeps
  every other step, the contrast and the digest, and the measurement is repeated.
- **FR-R03G2503-011**: Each level MUST carry a variety record from `LevelVarietyPlanner.planCurriculum` and its
  archived world and tier: world = index / 10 + 1 and tier = world (0-based index; the archived manifest's 100 rows
  carry tiers 1 … 10, ten rows each, round3.md lines 27483 … 27582). The variety names are fixed when the resource is
  written (clarify Q5). The variety record is outside the digest; a later change of a name is a resource change
  that the byte-for-byte recompile catches.
- **FR-R03G2503-012**: Invalid manifests and authored levels MUST be refused with a typed error (proposal:
  `GeodeLocksmithCurriculumError`, reason code `r3-g25.curriculum`) naming the first bad value. Band assembly MUST use
  `CurriculumBandAssembly` and `CurriculumBandFiller`; the start `CurriculumDraw.start`; the key
  `CanonicalJSON.leastFingerprint`. R03-G25-01/02 code keeps its behaviour and every pin; new game code goes into new
  files of `GeodeLocksmithCore`.

### Band shapes (the probe test may only narrow them)

Moves are the witness's edit count; budget = moves + slack. "Crystals" are the drawn counts per ring index (inner
first), "Offset" the hidden offset range, "Pre" the rings locked before the counter, "L" the most locks after the
repair, "Half" the start draw's half widths (normal, offset, each free ring), "Tries" the attempts per slot.

| Band | Name | R | Crystals | Offset | Pre | L | Half | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-cut | 2 | 2–3, 3–5 | 0–1 | 0 | 0 | 0, 1, 1 | 1–2 | 4 | 2,000 | turn, shift |
| 2 | tilted-cut | 2 | 2–3, 3–6 | 0–1 | 0 | 1 | 1, 1, 2 | 2–3 | 4 | 2,000 | + tilt, lock |
| 3 | two-turns | 2 | 2–4, 4–7 | −2–1 | 0 | 1 | 2, 2, 2 | 3–4 | 3 | 4,000 | + pair, thin |
| 4 | third-shell | 3 | 2–3, 3–5, 4–7 | −2–2 | 0 | 1 | 2, 2, 2 | 4–5 | 3 | 6,000 | + shell, crowd |
| 5 | deep-geode | 3 | 2–4, 4–7, 5–9 | −2–2 | 0 | 2 | 3, 2, 3 | 5–6 | 2 | 10,000 | + halfturn, hollow |

Grounding (model probe, 1,000 attempts per band, idea gate on): accepted 304, 433, 665, 608, 880. Band 1 is the
costly band per level (no lock allowed, 58.6 % of probe attempts `ambiguous`), but every band fills in at most 9
attempts per slot in the catalog. Band 1 holds the normal still (half width 0) so that tilt is taught in band 2;
two rings hold until band 4, which brings the third shell (40 of 100 levels).

### Ideas

| Idea | Band | Used by a level when |
|---|---|---|
| turn | 1 | the witness turns a ring |
| shift | 1 | the witness slides the cut's offset |
| tilt | 2 | the witness turns the cut's normal |
| lock | 2 | the level has a locked ring |
| pair | 3 | the witness turns two different rings |
| thin | 3 | the target state's offset is below 0 |
| shell | 4 | the level has 3 rings |
| crowd | 4 | the level has 12 or more crystals |
| halfturn | 5 | the witness turns some free ring three sixth-turns |
| hollow | 5 | some free ring has no crystal on the cut's side at the target state |

Reach (model): of the 18 generated levels of its own band, turn is used by 17 and shift by 16; tilt by 9, lock by 2;
pair by 5, thin by 8; shell by 18, crowd by 13; halfturn by 7, hollow by none. Lock returns in 31 levels of bands 3 …
5. Hollow is taught by `gl-082` alone and is practised by no generated level; the gate promises only that no level uses
an idea early, never a number of repetitions.

### Authored levels

The first two levels of each band (model `out.txt` §authored; search index k, moves and budget as found). Position 0
uses the band's first idea and lacks its second (FR-R03G2503-008); position 1 uses the second. Each note is at most
80 characters (the longest has 73) and was checked against its level's rings, locks, target and witness at the
checklist step. The notes and the variety names of clarify Q5 are final from that step on.

| Id | Idea | Lacks | k | Moves | Budget | Witness | Note |
|---|---|---|---|---|---|---|---|
| gl-001 | turn | shift | 0 | 1 | 5 | g1− | Turn one ring a single step until the key matches the target. |
| gl-002 | shift | — | 0 | 2 | 6 | shift− g2+ | Slide the cut one step, then turn the outer ring. |
| gl-021 | tilt | lock | 10 | 3 | 7 | cut+ shift+ g1− | The cut can tilt: turn its direction, then slide it and turn a ring. |
| gl-022 | lock | — | 7 | 3 | 7 | cut− shift+ g2+ | The inner ring is locked: only the cut and the outer ring can move. |
| gl-041 | pair | thin | 12 | 4 | 7 | cut− g1− g2− g2− | Both rings must turn this time, and the cut tilts once. |
| gl-042 | thin | — | 5 | 4 | 7 | cut+ cut+ g2− g2− | A thin cut: only two crystals stay on its side. |
| gl-061 | shell | crowd | 1 | 4 | 7 | shift− g1+ g1+ g2+ | A third shell surrounds the geode: three rings now hold crystals. |
| gl-062 | crowd | — | 1 | 4 | 7 | cut− g1+ g2+ g2+ | Fourteen crystals crowd the shells; the key keeps nine of them. |
| gl-081 | halfturn | hollow | 0 | 6 | 8 | cut+ shift+ g2+ g2+ g2+ g3+ | The middle ring must make a half turn: three steps either way. |
| gl-082 | hollow | — | 20 | 6 | 8 | cut+ cut+ cut+ g3+ g3+ g3+ | No inner crystal is in the key: tilt the cut until none lies on its side. |

### Input schema

Manifest: `id` (slug, "geode-locksmith"), `seed` (UInt64), `shapes` (5 bands), each with the fields of §Band shapes,
and `authored` (10 recipes).
Authored recipe: band, position (0 or 1; position 0 without the band's second idea), idea tag, note (≤ 80
characters), and the attempt seed index k that finds it (search seeds derive(derive(seed, 1000 + i), k), i = 2 · band
+ position). Generated slot: level seed derive(seed, 20 · band + position), attempt k seeded derive(levelSeed, k).
Stored entry: id, band, position (stored as `slot`: 0 or 1 for an authored level, the filler position 2 … 19 for a
generated one, whatever its place in band order), index, accepted attempt (or the recipe's search index), authored
flag, idea tag, note, the level (canonical form of R03-G25-01), target state (`line`), witness edits, move count,
solution count, solver work, repair rounds, contrast (edit and judgement text), variety record (palette and values),
world and tier.

### Stored catalog refusals

The decoder refuses, in order: a schema other than 1; a catalog id other than "geode-locksmith"; an entry count other
than 100; a band count other than 20 in any band; an id not `gl-` + three digits in order; a level that does not
decode (any R03-G25-01 refusal, `startSolved` included); a flagged level; a target state that is not a board of the
level or does not open it (`isBoard`, `physicalJudge`); a witness whose replay does not reach the target; a move count
that differs from the witness; a budget below the moves; a repeated key or fingerprint; a digest mismatch. Beside
these 13 steps it refuses bytes that are no catalog document, a seed text that is not canonical, an unknown idea, a
malformed edit row, a contrast other than the recomputed first one, a witness `GeodeLocksmithReplay.verify` refuses (a
detour included), and an authored flag, idea or note whose presence does not match the position. Tampers: two per step
and one for each of these 8 further refusals, 34 in all, each refused (contract catalog-resource.md). Only if the load
fallback of FR-R03G2503-010 fires are numbers 23, 24 and 32 (two repeated keys and the detour) refused by the host
test's `isProven` instead of the decoder.

Not re-checked at load (shipped bytes are fixed; host tests prove them): uniqueness (certificate, plain count,
`certify`), which ideas a level uses and which tag and note an authored entry carries (their presence is checked), band
move order, world, tier, variety, attempt, repairs, solution count and work (curriculum tests and the byte-for-byte
recompile, which recompiles every entry and compares canonical bytes); the seed and the rejection tally (outside the
digest and the per-entry recompile: a curriculum test compares the seed with the manifest's and the tally's sum with
the sum of the generated entries' attempts, 74 in the model, and `resource-diff` compares the whole file).

### Impossible states

A stored level that already opens at its start; a level whose target is empty; a flagged level in the catalog; a
witness edit on a locked ring; a target state whose key differs from the target; a band whose generated moves
decrease; a level whose plain count is not 1; two levels with one geometry key. Each is refused by the level, the
decoder or the compiler, or caught by a test.

### Nonfunctional guardrails

- Every host test case MUST finish within 30 s under the parallel runner; cases are sized to at most 10 s serial by
  arithmetic from a short Swift measurement and split by level ranges. Model sizes: the counter judges 871,092 states
  for the whole catalog (band 5 407,484, authored search included); solver work at most 211 nodes per level (the
  certificate at most 177 entries); the plain count judges at most 9,072 boards per level (40 levels of 9,072 or
  1,512, 60 of 1,080 or 180); the model's breadth-first search discovers at most 4,147 states per level (the model's
  count; the shared Swift search tests the goal earlier and discovers fewer, at equal depth).
- The compile (model: 3.0 s in Python for the catalog, band 5 1.7 s) is recompiled byte for byte in seven cases: bands
  1 … 3 whole, bands 4 and 5 each in two slot ranges (research D7): `compileSlot` for slots 2 … 19, and `checkAuthored`
  with `entry` for the authored positions, which `compileSlot` refuses. `recompile-measure` measures
  every recompile and oracle case serially before the table is fixed; a case above 10 s is split again.
- The CI probe makes 100 attempts in bands 1 … 3 and 40 in bands 4 and 5; `probe-full` makes 1,000 per band in release.
- The write path `writeCurriculum` compiles the whole catalog only under `VC_WRITE_CURRICULUM=1`, as a tool run alone
  in the foreground bounded by `timeout 540`, returns at once without the variable, and is never part of a host,
  simulator or CI pass.
- Memory, by arithmetic: the counter keeps at most the opening states of one draft (at most 9,072 vectors of 5 Ints),
  a certificate at most 9,072 entries (the solver's cap is 65,536), the breadth-first oracle at most 9,072 states;
  every test case below 16 MB of live data. No memory figure is asserted; device memory belongs to the device
  campaign.
- Order independence: `Set` and `Dictionary` values (ideas, seen keys, rejections, variety) serve membership and lookup
  only; every listing that reaches the resource or the digest has a defined order (row-major cells, ring index,
  odometer, slot, index) and is encoded by `CanonicalJSON` with sorted keys, so no byte depends on the process's hash
  seed.
- No soak, no long replay, no wall-clock assertion on CI.

### Key Entities

- **Curriculum manifest**: id, seed, five band shapes.
- **Band shape**: the fields of §Band shapes.
- **Authored recipe**: band, position, idea tag, note, search index.
- **Catalog entry**: level, target state, witness, moves, ideas, variety, world, tier.
- **Catalog**: 100 entries and their digest.
- **Rejection report**: band, slot and counts by reason.

## Success Criteria *(mandatory)*

- **SC-R03G2503-001**: The catalog holds 100 levels, 20 per band, and 100 % of witnesses verify within their budget.
- **SC-R03G2503-002**: 100 % of levels have exactly one opening state, proven by a certificate re-checked to 1 and by
  the plain count; the breadth-first depth equals the move count and ends at the stored target on 100 of 100 (at most
  9,072 boards per level; discovered states are not asserted).
- **SC-R03G2503-003**: No two levels share a key or a fingerprint; a turned (k = 2) and a mirrored copy of authored
  level `gl-041` are refused through `finish` with band 3's shape as `duplicate` at band 3's index and `untaught` at
  band 2's index, and as `outOfBand` with band 2's own shape (model: new fingerprints, same key, one solution and 4
  moves each).
- **SC-R03G2503-004**: The catalog digest matches the pinned value on the host and on iOS 27.2 (2 of 2 in this gate;
  iOS 26.5 is read at X-R03-G25), the pinned value equals the model's catalog digest, and compiling twice gives
  identical bytes: the byte recompile in seven ranges, one slot compiled twice, and a second whole compile
  (`resource-rewrite`) that leaves the committed file unchanged (`resource-diff`). Only tool runs compile it whole.
- **SC-R03G2503-005**: The first 2 levels of each band are the authored ones in order; 0 levels use an idea early.
- **SC-R03G2503-006**: Generated moves never decrease within a band, and the medians of the generated moves rise
  strictly (model: 2, 3, 4, 5, 6; the same over all 20 levels of a band).
- **SC-R03G2503-007**: One invalid value for each of the 20 named manifest fields (3 of the manifest, 13 of a shape, 4
  of a recipe), 1 unfillable band, the 3 counterexamples and 34 of 34 tampered resources are each refused as stated:
  all 34 by the decoder, or, only if the load fallback of FR-R03G2503-010 fired, 31 by the decoder and numbers 23, 24
  and 32 by the host test's `isProven`.
- **SC-R03G2503-008**: R03-G25-01/02 pins and the shared VisualCore declarations stay unchanged (an accepted lift adds
  lines only), and the new tests run on every change within the CI group's time budget.
- **SC-R03G2503-009**: `load()` over all 100 entries takes at most 1.0 s on the host in a debug build
  (`load-measure`), or the two re-checks named in FR-R03G2503-010 run in a host test and the repeated measurement is
  at most 1.0 s.

## Model predictions (for the tests; the Swift values are the evidence)

Prediction digest `e4c1ebf5276167eb4e82a7a539e225cfb8ddabc4e8237eb22be0862a35fa9fe5`; catalog digest
`e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4`. The model runs in about 83 s in Python (the
1,000-attempt probes 79 s, the catalog 3.0 s, the oracles 1.2 s).

| Band | Attempts (worst slot) | Rejections | Generated moves | Median | Most boards | Most solver work | Most discovered |
|---|---|---|---|---|---|---|---|
| 1 | 50 (9) | ambiguous 25, untaught 7 | 1 × 3, 2 × 15 | 2 | 1,080 | 169 | 113 |
| 2 | 45 (7) | ambiguous 17, untaught 10 | 2 × 7, 3 × 11 | 3 | 1,080 | 181 | 249 |
| 3 | 24 (3) | ambiguous 5, untaught 1 | 3 × 8, 4 × 10 | 4 | 1,080 | 145 | 401 |
| 4 | 25 (3) | ambiguous 7 | 4 × 6, 5 × 12 | 5 | 9,072 | 211 | 2,409 |
| 5 | 20 (2) | ambiguous 1, noStart 1 | 5 × 7, 6 × 11 | 6 | 9,072 | 211 | 4,147 |

"Most discovered" is the model's count: its search tests the goal when a state is expanded. The shared Swift search
tests it on discovery and discovers at most 33, 106, 203, 1,253 and 2,589 states (research D6); depths are equal.

Authored moves are 1, 2 (band 1), 3, 3, 4, 4, 4, 4, 6, 6. Locks: band 1 none, band 2 3 levels, bands 3 … 5 11, 10
and 10 levels with one lock (no level needs two). Crystals 5 … 19, target cells 2 … 14. Idea use: turn 95, shift 73,
tilt 60, lock 34, pair 34, thin 26, shell 40, crowd 34, halfturn 9, hollow 1. All 100 pass the independent re-check;
100 distinct keys, 100 distinct stored fingerprints.

## Replay, invalid actions, UI and limits

Replay uses `GeodeLocksmithReplay.digest` and `verify` unchanged. Invalid actions keep the R03-G25-01 rejections
(`ActionRejected`: levelEnded, staleTick, unknownRing, stepOutOfRange, lockedRing, cutOutOfRange, budgetExhausted,
nothingToUndo, nothingToRedo), each leaving the state unchanged. The UI shows band, position and the authored note;
it is built by later scene and interaction features. Limits: budget ≤ 8 in the catalog (≤ 40 by the level), at most
9,072 boards and 19 crystals per catalog level, attempts ≤ 10,000 per slot, 16 start draws per attempt, 3 repair
rounds.

## Counterexamples (real cases the compiler must catch)

1. **Many answers without the method.** The committed `r03-g25-tight` level opens at two states (`12/0/0` and
   `12/0/1`; solver count 2), so it would be refused `ambiguous`. (1b) Band 1, level index 2, attempt 0: R 2, crystals
   `1.-2 2.-2 -1.-1 1.-1 2.-1 1.0 0.1`, hidden `33/1/1`, target `0.-1 -1.0 -2.1 -1.1 -2.2 -1.2`; the states `33/0/0`
   and `33/1/1` both open it: the ring turns agree, only the cut differs, so no ring lock separates them
   (`ambiguous`).
2. **Ambiguous after the repair.** Band 2, level index 30, attempt 0: R 2, crystals `-1.-1 0.-1 2.-1 2.0 0.1`, hidden
   `00/3/0`, target `0.-1 2.-1 2.0 0.1`; four states open it (ring g1 holds `0.-1` and `0.1`, the same under a half
   turn: `00/3/0`, `30/3/0`, …); locking g1 leaves `00/3/0` and `00/4/1`, which differ only in the cut, and band 2
   allows one lock, so the draft is refused `ambiguous`.
3. **Start failures and a flag.** (a) Band 5, level index 90, attempt 0 (R 3, 16 crystals, hidden `100/3/2`): 16
   start draws give no start at an edit distance of 5 or 6 (`noStart`). (b) Band 1, level index 6, attempt 0: the
   witness `g1+ g2+` turns two rings, an idea of band 3 (`untaught`). (c) The committed `r03-g25-cx-flag` level
   solves in 3 edits (`cut+ cut+ g1+`, count 1) but is flagged, so its witness is judged impossible (`unverified`).
   (d) The committed `r03-g25-cx-cleave` level is flagged and unsolvable (work 97, 80 certificate entries):
   `unsolvable`.

## Rejection as a duplicate

A candidate is a duplicate when its geometry key or its "gl-key" fingerprint is in its band's seen set, or when its key
is another band's. Across bands `joinBands` compares the key only, which is enough: equal "gl-key" fingerprints mean
equal levels, a unique level has one target state, and so the keys are equal too. The key covers the ring count, every
ring's crystals as placed at the target state, the locked rings, the target cells and the target cut, under the twelve
symmetries of the hexagon; the start, budget and id are not keyed. This feature itself is rejected as a duplicate (and
not built) if a committed Geode Locksmith compiler or stored curriculum already exists, or if its rules could be reused
unchanged by another game's compiler: the ring-and-cut counter, the ring-lock repair and the dihedral key are specific
to the geode, while every shared step (draw, repair loop, acceptance, filler, assembly, store, digest) is reused, not
copied.

## Exit gates

Host: every new test passes, the R03-G25-01/02 tests are unchanged and the measured `load()` meets its budget
(SC-R03G2503-009). Simulator: the catalog digest on iOS 27.2 (iOS 26.5 at X-R03-G25). CI: `ci-mirror-a`
below 459 s (a value above 432 s noted in the evidence note), or, at 459 s or more or stopped at 540 s, the move to
group e recorded with `ci-mirror-e` and `ci-mirror-a-r2` (and, should `ci-mirror-e` reach 459 s, the next free group
letter with its mirror, `ci-mirror-f`); the pushed run read with `ci-read` or its read deferred as the owner ruled on
2026-12-26. If this gate lifts L1: API baseline updated, its tests, and the seven-step reference regression in two
chunks.

Evidence types: exact command exit (a `migration_ledger.py run-check` record of the plan's run-checks), independent
replay proof (certificate re-check, plain count, plain depth, `certify`, witness replay, the lead's model), source
hash (the commit a check ran on, the pinned digest) and simulator xcresult (iOS 27.2). Final render
screenshots are not applicable (this feature draws nothing; they belong to the scene features of R03-G25); signed
device samples come only after ImplementationLock-100. A ticked box is never evidence by itself.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithCurriculum.swift` (manifest, bands, ideas, entries,
  decoder, error).
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithCurriculum+Authored.swift` (ten recipes).
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithCompiler.swift` (draft, counter, repair, start,
  finish, ideas, key).
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/Resources/GeodeLocksmithCurriculum.json` and the resources line for
  `GeodeLocksmithCore` in `Packages/ExperiencesRound03/Package.swift` (the target has none today,
  Package.swift:115-118).
- Tests in `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/`: `GeodeLocksmithCompilerTests.swift`,
  `GeodeLocksmithCurriculumTests.swift`, `GeodeLocksmithCurriculumPinSetTests.swift`,
  `GeodeLocksmithOracleTests.swift`, `GeodeLocksmithProbeTests.swift`, `GeodeLocksmithRecompileTests.swift`.
- L1 (clarify Q1, only if this gate implements before R03-G24-03): `HexSymmetry` in
  `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` (the twelve images, mirror included) and its tests
  in `Packages/VisualCore/Tests/VisualCoreMathTests/HexSymmetryTests.swift`, with the API baseline lines
  (`docs/api/visualcore-public-api.txt`); otherwise this gate adopts R03-G24-03's lift and changes no VisualCore file.
- Documents at close: `docs/automatedtesting.md` entry and the README row of R03-G25.

## Assumptions

The R03-G25-01/02 rules and solver are final. The Swift compiler mirrors the model's draw order exactly. Times are
from the Python model and must be measured in Swift. The model's solver reproduces the R03-G25-02 table, so its
catalog predictions are expected to hold; any Swift difference is a finding, settled before a pin is recorded.

## Dependencies

R03-G25-01, R03-G25-02, the shared curriculum helpers of VisualCoreSimulation, `HexCell` and `RingTurns` of
VisualCoreMath, R03-F07, R02-F23.

## Out of scope

Scene, shaders, sound and UI; device runs; any change to rules or solver; the archived per-level JSON files
(`L001-witness.json` … ) beyond the one stored resource.
