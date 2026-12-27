# Feature Specification: R03-G24-03 — Snowflake Foundry: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g24-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented; close pending (2026-12-27)

**Ledger gate**: R03-G24-03 (migration ledger, game feature of experience R03-G24; depends on R03-G24-01 and
R03-G24-02) · FR-R03G2403-###, SC-R03G2403-###, T-R03G2403-###

**Input**: the archived R03-G24-03 `/speckit-specify` prompt (round3.md line 25827) with the canonical overrides of the
invocation. Feature contract: seeded generation, difficulty bands, uniqueness and reachability checks and a complete
catalog of 96 or 100 levels. Product intent (round3.md line 25598 onwards): configure six symmetric branching rules
to make a target ice form.

Canonical overrides:

- **Packaging (ADR-0009).** R03-G24 (`r03-g24.snowflake-foundry`) is an experience inside the single VisualCore app.
  This feature extends `SnowflakeFoundryCore` in `Packages/ExperiencesRound03` (`Package.swift:126-129`) and adds no
  app target, bundle identifier, XcodeGen scheme or store listing. R03-G24 is premium; entitlement comes from the
  shared purchase controller, and nothing in this feature touches it. No advertising, tracking or accounts of any kind.
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic).
  **Owner-only items:** none. No device work before ImplementationLock-100. This gate's simulator run
  uses the iOS 27.2 runtime (`sim-27.2`); the iOS 26.5 run (`sim-26.5`) belongs to X-R03-G24 (CLAUDE.md rule 7).
- **CI group.** `SnowflakeFoundry` is in group a of `round03-host-tests` (.github/workflows/ci.yml:295-296, moved
  there by R03-G23-02); group a's latest local mirror took 335.4 s (`R03-G25-02.ci-mirror-a`, exit 0), 96.6 s under
  the 432 s warning line. The new tests join that filter. The curricula of Aurora Geode (R03-G23-03) and Geode
  Locksmith (R03-G25-03) join the same group in parallel, so `ci-mirror-a` is measured on the tree that holds
  whichever of them have landed; above 432 s the evidence note records it, and at 459 s or more `SnowflakeFoundry`
  moves to group e (.github/workflows/ci.yml:332-333, holding only `PendulumTimeglass`) with `ci-mirror-e` and
  `ci-mirror-a-r2` recorded, or to a new group g alone should group e's mirror then reach 459 s (as R03-G21-03 did for
  its group; group f holds Color Vaults, .github/workflows/ci.yml:336-337).
- **Reference regression** (the seven-step ProjectM regression in two chunks) runs only if VisualCore changes, which
  it does if the lift L1 is accepted (clarify Q2).
- **Prior completions** (traceability to the 2 earlier features of this game; facts read on 2026-12-26):
  - R03-G24-01 (recorded in e50cf3c2b): `SnowflakeFoundryLevel` (SnowflakeFoundryLevel.swift:164; version 1; id a
    slug of at most 32 characters; six facet bounds d0 … d5, each 1 … 6, every facet touching a mould cell; 1 … 3
    seeds in row-major order; ticks 1 … 8; six dials 0 … 2 (0 inert, 1 freeze, 2 thaw); sorted `locked` dials, at most
    5; a target of 1 … 127 mould cells holding every seed; budget 1 … 40; the `certifiedImpossible` flag; a start that
    already solves refused `startSolved`; reason codes "r3-g24.<code>"; `freeDials` :342, `startRule` :349),
    `SnowflakeFoundryCell` = the shared `HexCell` (:88), `SnowflakeFoundryRule` (:94, `line` :105),
    `SnowflakeFoundryEdit` (:116), `SnowflakeFoundryJudgement` (:132), `SnowflakeFoundryMould` (the count-only
    synchronous growth: dial k − 1 decides a cell with k ice neighbours, seeds always ice; `frames` :128, `judge` :155,
    `physicalJudge` :165, `moves` :174, `applied` :190, `domainSizes` :208, `rule(_:values:)` :218, `firstViolation`
    :233, `dialID` :250, `readoutHash` :267, `judgementDigest` :276, internal `growth` :363; all in
    SnowflakeFoundryMould.swift), `SnowflakeFoundryPlay` (SnowflakeFoundryPlay.swift:113, `ActionRejected` :52) and
    `SnowflakeFoundryPuzzle` (rules id "r03-g24-snowflake-foundry", SnowflakeFoundryPuzzle.swift:25).
  - R03-G24-02 (recorded in 5c969cae7): `SnowflakeFoundrySolver.solve(_:start:budget:)` (SnowflakeFoundrySolver.swift
    :129; the solving rule of fewest edits over the shared unit-cost `CheapestDialSearch`, the count of solving rules
    of the free dials with a refutation certificate; the fewest edits are the Hamming distance over the free dials;
    `defaultBudget` 2,000 above the 1,093-node tree of six free dials, `maxBudget` 100,000,000, `certificateLimit`
    65,536, :114-118), the results `solved`, `trivial`, `unsolvable`, `undecided` (:95), `SnowflakeFoundryWitness`
    (target, moves, changedEntries, solutionCount, work, contrast through the shared `PuzzleContrast.first`,
    certificate, contradictsFlag; :53), `SnowflakeFoundrySolverError` (:21), `SnowflakeFoundryPuzzle.isBoard`
    (SnowflakeFoundrySolver.swift:236) and `SnowflakeFoundryReplay` (`digest` :27, `actions(for:in:)` :39, `verify`
    :68, `verifyCertificate` :96, `pipelineParts` :114).
- **Shared features reused (never forked):** R03-F07 `LevelVarietyPlanner.planCurriculum` (LevelVariety.swift:215);
  R02-F23 `PuzzleValidator.certify` (PuzzleValidator.swift:26); `CurriculumAcceptance` (`verdict` :66, `accept`
  :109), `CurriculumBandAssembly` (`assemble` :53, `joinBands` :95), `CurriculumBandFiller` (`fill` :108, `fillOne`
  :156), `CurriculumRepair.repaired` (:41) with `CurriculumProbe` (:9), `CurriculumDraw.competitor` (:73),
  `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28), `CurriculumText` (`isSlug` :18,
  `catalogDigest` :72), `CurriculumDocument` (:24) with `CurriculumStore.decodeCatalog` (:37),
  `CanonicalJSON.leastFingerprint` (CanonicalJSON.swift:51), `PuzzleWalk.walk` (PuzzleWalk.swift:30),
  `SeededRandom` and `SeedDerivation.derive` (SeedDerivation.swift:26, :31), and `HexCell` (`rotated(by:)`,
  HexCell.swift:59; lifted by R03-G25-01). `IndexPermutations` (R03-G21-03's lift) is not needed: seeds and target
  cells are stored sorted, so no relabeling arises.
- **Procedural art acceptance.** This feature produces data only. Every dendrite, facet and spire stays code-drawn by
  the scene features of R03-G24 (R03-G24-04 onwards), whose screenshots are captured from the GL renderer, never
  mockups; none belongs to this feature.
- **Source provenance.** Rules and solver: the committed code above. Every predicted number below comes from the plan's
  draw-exact model (clarify Q4; `lead-scripts/g2403`, prediction digest `9e69f069…ad93e`, catalog digest
  `b1f46071…5aa02`, research D0, D6), which replaced the draft's numbers at the checklist step. The bands and ideas were
  first shaped with a draft Python probe written for this specification (rules re-implemented from the R03-G24-01 header
  text; it reproduces the committed fixture facts: fx-small, solo, locked, thaw and wide have one solving rule, plain
  and tight two, `SnowflakeFoundryTestFixtures.swift:82-160`). That probe used Python's own random source and was not
  draw-exact. The manifest seed is the first archived manifest row's seed `9189efbd1b22` (round3.md line 26418), read as
  0x00009189efbd1b22.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: 96 or 100 levels? → A: 100 (5 bands of 20), matching the round-three curricula before it and the archived
  manifest's 100 rows (round3.md lines 26418 … 26517).
- Q2: How is a level built? → A: from a hidden rule (FR-R03G2403-004): the draft draws a mould, seeds, ticks and a
  hidden rule; the hidden rule's final ice is the target; an exact count over every rule of the free dials finds the
  competitors; the repair locks dials at their hidden values until one rule remains; a seeded walk moves the start
  away from the hidden rule.
- Q3: Which symmetry makes two levels the same? → A: the 12 symmetries of the hexagonal lattice (six sixth-turns,
  each with or without a mirror) and the translations that keep every bound in 1 … 6. Growth counts ice neighbours
  only, so each symmetry maps a level's growth onto its image's growth under the same rule; the dials are not
  permuted. The geometry key is the least fingerprint over all images (clarify Q1 for the translations).
- Q4: How is uniqueness reached? → A: by locks. A dial whose neighbour count never decides a cell, or whose two values
  act alike (0 and 2 on counts met only at empty cells, 0 and 1 on counts met only at ice cells), lets several rules
  grow the same form; such dials are locked at their hidden values. The probe shows that without locks a Snowflake
  Foundry level often has many solving rules (counterexample 1: 243).
- Q5: How many open points? → A: five, settled in the clarify session below.

### Lessons applied up front (from R03-G21-03, R03-G20-03 and earlier curricula)

- A plain oracle case serial at about 12.8 s ran 32 … 39 s under the parallel runner (R03-G20-03). Every host test
  case here is sized to at most 10 s serial by arithmetic from a short measurement and split by level ranges when it
  would pass 30 s under the parallel runner.
- The Swift compile of R03-G20-03 took about 2.8 times the Python model; the plan measures one band before it fixes
  any split.
- New catalog files keep the shared helpers' order of refusals and the RECORD rule for pins: a pin reads "RECORD"
  until two agreeing exit-0 host runs print the same value (R03-G21-03; R03-G24-02's non-failing RECORD helper).
- A resource needs a `resources:` line in `Package.swift` before the first build, since SwiftPM generates
  `Bundle.module` only for a target with resources (R03-G21-03 plan; `SnowflakeFoundryCore` has none today).

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each
specify open point (O1 … O5); rejected alternatives recorded.

- Q1 (O1): Does the geometry key include translations? → A: yes, every translation that keeps all bounds in 1 … 6,
  combined with the 12 lattice symmetries (growth and judgement are translation-invariant; a translated fx-small is the
  same puzzle; the image count stays at 12 × the valid translations). Rejected: the 12 symmetries about 0 only
  (translated copies would pass as new levels).
- Q2 (O2): Is the lattice symmetry group lifted now? → A: yes, `HexSymmetry` in VisualCoreMath (lift L1) before the
  curriculum, with `///` docs, API baseline lines, tests against brute-force images for all 12 symmetries and the
  reference regression; it is lifted by whichever of R03-G24-03 and R03-G25-03 (Geode Locksmith, the second game on
  `HexCell`) reaches implement first, and the other adopts it. Rejected: a private copy in Snowflake Foundry (rule 13);
  two lifts of one group.
- Q3 (O3): How are the facet, crowd and hexad ideas kept out of early bands? → A: by the band shapes (regular moulds and
  pre-locked crowded dials in bands 1 … 2; dial 5 pre-locked in bands 3 … 4), with idea refusals as the backstop.
  Rejected: refusals alone (an earlier probe accepted 0 of 400 attempts in bands 1 … 2 and 1 of 400 in band 4).
- Q4 (O4): Where do the exact predictions come from? → A: the plan writes the independent Python model draw for draw
  with the Swift compiler (xoshiro256** through SplitMix64, `SeedDerivation`, `PuzzleWalk`), records its prediction and
  catalog digests and the authored search indices, and replaces this draft's probe numbers; band shapes may only narrow.
  The checklist item on measurable outcomes stays open until then. Rejected: pinning the probe's numbers.
- Q5 (O5): Which CI host group runs the curriculum suites? → A: group a; `ci-mirror-a` is measured after R03-G23-03's
  curriculum lands; at 459 s or more `SnowflakeFoundry` moves to group e, and to a new group alone should group e then
  reach 459 s (group g: f, the letter named at clarify, has held Color Vaults since ca378e829). Never moved before a
  measurement. Rejected: a new group up front.

## Product meaning

Each level is a hexagonal mould with one to three seed crystals and a target ice form. The player sets six dials —
one per count of ice neighbours — to inert, freeze or thaw, until the frost grown over the level's ticks is exactly
the target. A level has exactly one solving rule, the player can reach it in the stated number of dial edits, and
every band teaches one or two new ideas, first through two authored levels, then through 18 generated ones of rising
length.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 moulds (Priority: P1)

A player opens Snowflake Foundry and finds 100 levels in 5 bands of 20, ordered by difficulty.

**Why this priority**: the experience is not shippable without its catalog.

**Independent Test**: compile the catalog and count levels per band and their move counts.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled, **Then** there are 100 levels, 20 per band, ids `sf-001` …
   `sf-100` in order.
2. **Given** a band, **When** its generated levels are read in order, **Then** their move counts never decrease, and
   the medians of the five bands rise strictly.

### User Story 2 - The same catalog everywhere (Priority: P1)

The same build gives the same 100 levels on the host, on iOS 27.2 (both in this gate) and on iOS 26.5 (at X-R03-G24).

**Why this priority**: the store build and every test must play the same moulds.

**Independent Test**: compare the catalog digest on every platform and compile a second time, range by range.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled twice, **Then** the bytes are identical.
2. **Given** the stored resource, **When** the app loads it, **Then** its digest equals the pinned value.

### User Story 3 - Each mould is unique, reachable, proven and fair (Priority: P1)

Every level has exactly one solving rule, reachable in its move count within the budget.

**Why this priority**: an ambiguous or unreachable level breaks the puzzle's promise.

**Independent Test**: re-check every level with the solver's certificate and with independent plain oracles.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** it returns `solved` with count 1 and the stored
   target rule, and the certificate re-checks to 1.
2. **Given** a catalog level, **When** every rule of its free dials is judged by the plain fixtures, **Then** exactly
   one solves, and a plain breadth-first search from the start reaches it in exactly the move count.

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

- A hidden rule that grows nothing, or fewer cells than the band's growth floor, is refused `bare` (a lone seed under
  a dial 0 of inert or thaw never grows; model: 598 … 674 of 1,000 attempts per band are `bare`).
- A walk that comes back to the hidden rule gives a start that already solves, which the level refuses
  (`invalidLevel`, `startSolved`; counterexample 3b).
- A walk that edits one dial twice gives fewer edits than the band allows (`outOfBand`, counterexample 3b).
- A flagged level (`certifiedImpossible`) never enters the catalog; the shared acceptance refuses it as `unsolvable`
  when no rule solves it and as `unverified` when one does, since its replay ends `impossible` (counterexample 3c).
- A turned, mirrored or translated copy of an earlier level is refused `duplicate` in its own band and `untaught` one
  band earlier (the idea gate runs before the duplicate check; counterexample 3a).
- The repair may reach the band's most locks with a competitor still alive: `ambiguous` (counterexample 2).
- Two solving rules that differ in one dial whose values act alike (the committed `plain` fixture: `100121` and
  `120121`; `tight`: `110220` and `111220`) need that dial locked; one lock makes each unique.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2403-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order.
- **FR-R03G2403-002**: Compilation MUST be a pure, deterministic function of the manifest (id "snowflake-foundry",
  seed, bands) and the authored levels, with no clock, no system random source and no file input.
- **FR-R03G2403-003**: Each band MUST state its shape as in §Band shapes (bounds range, regular flag, seeds, ticks,
  growth floor, pre-locked dials, most locks, walk, moves, slack, attempts, ideas), within the bounds of R03-G24-01;
  a manifest is checked before any level is built.
- **FR-R03G2403-004**: A generated level MUST be built from a hidden rule, drawing in this order from its attempt's
  `SeededRandom`: the six bounds (one draw for a regular band, then repeated; six draws otherwise), the seed count,
  each seed as an index into the mould cells not yet chosen (row-major), the ticks, the six hidden dials (each
  0 … 2), then the walk length and the walk through `PuzzleWalk` from the hidden rule. The target is the hidden
  rule's final ice. The band's pre-locked dials are locked at their hidden values before the count; the repair MUST
  use `CurriculumRepair` with the competitor of `CurriculumDraw.competitor`, locking the free dial where the
  competitor differs that leaves the fewest solving rules (the lowest such dial on a tie). Every draw is taken even
  when its range holds one value (`SeededRandom.int` consumes one draw then). A mould whose facet touches no cell is
  refused `mould` before the seed draws (never by a standard shape: every mould with bounds 2 … 4 or 3 … 6 touches all
  six facets). Research D3 is the normative draw list.
- **FR-R03G2403-005**: Every catalog level MUST be accepted only through `CurriculumAcceptance` with every check,
  after `SnowflakeFoundrySolver.solve` returns `solved` within its budget, with the hidden rule as its target, moves
  in the band's range and at most the budget (moves + slack), a contrast, and a witness
  `SnowflakeFoundryReplay.verify` accepts. The compiler's counter MAY pre-check (Hamming distance over the free dials)
  before the solve.
- **FR-R03G2403-006**: Every catalog level MUST have exactly one solving rule: the certificate re-checked by
  `SnowflakeFoundryReplay.verifyCertificate` to a count of 1, the plain count (`plainCount`,
  SnowflakeFoundrySolverTests.swift:206, over the `SnowflakeFoundryPlain` fixture, SnowflakeFoundryTestFixtures.swift
  :224) equal to 1, the plain breadth-first depth (`breadthFirst`, SnowflakeFoundrySolverTests.swift:215) equal to the
  move count, and `PuzzleValidator.certify` with depth = moves giving one solved state and shortest = moves (at most
  729 rules and 1,093 search nodes per level, the six-free-dial tree). `plainCount` grows the ice with its own
  independent code; `breadthFirst` and `certify` are independent of the solver but judge with the committed growth,
  which `plainCount` and the plan's model check.
- **FR-R03G2403-007**: No two catalog levels MAY share a geometry key (least fingerprint over the twelve canonical
  lattice images of §Rejection as a duplicate, equal exactly for levels that are symmetric or translated copies of one
  another) or the fingerprint of their level rebuilt with id "sf-key" and budget 40.
- **FR-R03G2403-008**: The first 2 levels of each band MUST be authored teaching levels, each with an idea tag and a
  note of at most 80 characters; no level MAY use an idea before the band that introduces it (`CurriculumIdeas`).
  Position 0 of each band MUST use the band's first idea and MUST NOT use its second (lock without freeze, twin
  without thaw, facet without crowd, long without trio, wide without hexad); position 1 MUST use the second idea
  (§Authored levels). A recipe whose level breaks either rule is refused `recipe(index:reason: "idea")`.
- **FR-R03G2403-009**: Each level slot MUST bound its attempts (at most 10,000); a band that cannot be filled MUST fail
  with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G2403-010**: The catalog MUST have a digest over "snowflake-foundry" and one line per level (fingerprint,
  move count, target rule line) through `CurriculumText.catalogDigest`, pinned by the RECORD rule, and MUST be stored
  as a JSON resource (`SnowflakeFoundryCurriculum.json`, schema 1) through `CurriculumDocument`, which host tests
  recompile byte for byte; the app loads only a resource whose schema, entries and digest check. `load()` over all 100
  entries MUST take at most 1.0 s (host, debug build, run alone and serially), because it runs while a player waits;
  the run-check `load-measure` measures it once at implement and no test asserts it. What `load()` checks and what
  only the host tests check is listed in §Stored catalog refusals. Above 1.0 s the repeated key and fingerprint check
  moves from the decoder to a host test over all 100 stored entries, and the measurement is repeated.
- **FR-R03G2403-011**: Each level MUST carry a variety record from `LevelVarietyPlanner.planCurriculum` and its
  archived world and tier: world = index / 10 + 1 and tier = world (0-based index; the archived manifest's 100 rows
  carry tiers 1 … 10, ten rows each, round3.md lines 26418 … 26517). Proposal for the variety names, fixed when the
  resource is written: scope "r03-g24", palettes hoarfrost, glacier, aurora-ice, dawn-rime, polar-night, ranges
  dendriteGlow 0.8 … 1.2, facetSheen 0.85 … 1.15, growthPace 0.9 … 1.1. The variety record is outside the digest; a
  later change of a name is a resource change that the byte-for-byte recompile catches.
- **FR-R03G2403-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`SnowflakeFoundryCurriculumError`, reason code `r3-g24.curriculum`) naming the first bad value. Band assembly MUST
  use `CurriculumBandAssembly` and `CurriculumBandFiller`; the start `PuzzleWalk.walk`; the key
  `CanonicalJSON.leastFingerprint`. R03-G24-01/02 code keeps its behaviour and every pin; new game code goes into new
  files of `SnowflakeFoundryCore`.

### Band shapes (confirmed unchanged by the plan's model; a later change may only narrow them)

Moves are the witness's edit count; budget = moves + slack. "Bounds" is the range of every facet bound, "Reg" a
regular mould (all six bounds equal, one draw), "Seeds" the seed count, "Grow" the least target cells beyond the
seeds, "Pre" the dials locked before the count, "L" the most locks after the repair (pre-locks included), "Tries" the
attempts per slot.

| Band | Name | Bounds | Reg | Seeds | Ticks | Grow | Pre | L | Walk | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-frost | 2–3 | yes | 1 | 1–3 | 3 | 3, 4, 5 | 5 | 1–2 | 1–2 | 4 | 2,000 | lock, freeze |
| 2 | twin-seeds | 2–4 | yes | 1–2 | 2–4 | 4 | 3, 4, 5 | 4 | 2–3 | 2–3 | 4 | 2,000 | + twin, thaw |
| 3 | facet-walls | 2–4 | no | 1–2 | 3–5 | 5 | 5 | 3 | 3–4 | 3–4 | 3 | 4,000 | + facet, crowd |
| 4 | long-growth | 3–4 | no | 1–3 | 4–7 | 6 | 5 | 2 | 4–5 | 4–5 | 3 | 6,000 | + long, trio |
| 5 | full-dendrite | 3–6 | no | 1–3 | 4–8 | 8 | — | 1 | 5–6 | 5–6 | 2 | 10,000 | + wide, hexad |

Grounding (model, 1,000 attempts per band): accepted 198, 243, 144, 75, 31; every slot of the catalog fills within its
tries (worst 22, 24, 17, 46, 117). The structural ideas are gated by the shapes: bands 1 … 2 have regular moulds (no
facet idea), pre-lock the crowded dials 3 … 5 (no crowd or hexad idea) and at most 2 seeds; bands 3 … 4 pre-lock dial 5
(no hexad idea); ticks stay below 6 and seeds below 3 until band 4, bounds below 5 until band 5. Band 4's bounds were
narrowed from 3–5 to 3–4 after the draft probe accepted only 21 of 1,000 (208 refused `untaught`, the wide idea).

### Ideas

| Idea | Band | Used by a level when |
|---|---|---|
| lock | 1 | the level has a locked dial |
| freeze | 1 | the witness sets some dial to 1 |
| twin | 2 | the level has 2 or more seeds |
| thaw | 2 | a non-seed ice cell thaws in the target run |
| facet | 3 | the mould is irregular (not all six bounds equal) |
| crowd | 3 | dial 3 or 4 (four or five ice neighbours) is free |
| long | 4 | ticks ≥ 6 |
| trio | 4 | the level has 3 seeds |
| wide | 5 | some bound ≥ 5 |
| hexad | 5 | dial 5 (six ice neighbours) is free |

### Authored levels

The first two levels of each band, found by the plan's draw-exact model with the search rule of R03-G21-03 (research
D6): k is the search index, the budget is moves + slack. Position 0 uses the band's first idea and lacks its second
(FR-R03G2403-008); position 1 uses the second. The model's probe found candidates for every position (position 0: 11,
38, 28, 22, 10 of 1,000 attempts; position 1: 187, 174, 116, 37, 21). Notes have at most 80 characters; the checklist
step checked each against its level's witness and growth. sf-042's first draft ("Dials for four and five neighbours
are free") was false, since its five-neighbour dial is locked, and is replaced (plan O1). A later rewording needs the
same check and must come before `resource-write`.

| Id | Idea | Lacks | k | Moves | Budget | Note |
|---|---|---|---|---|---|---|
| sf-001 | lock | freeze | 7 | 1 | 5 | A locked dial cannot change: turn a free one to inert. |
| sf-002 | freeze | — | 0 | 1 | 5 | Set a dial to freeze so frost spreads where that many neighbours touch. |
| sf-021 | twin | thaw | 67 | 2 | 6 | Two seeds now: their frost meets and counts more neighbours. |
| sf-022 | thaw | — | 9 | 2 | 6 | A thaw dial melts grown ice back; seeds never melt. |
| sf-041 | facet | crowd | 28 | 3 | 6 | The mould is uneven: its walls stop the frost on some sides first. |
| sf-042 | crowd | — | 8 | 3 | 6 | The four-neighbour dial is free now: crowded cells can freeze or thaw. |
| sf-061 | long | trio | 39 | 4 | 7 | Six ticks or more: early choices echo through a longer growth. |
| sf-062 | trio | — | 31 | 4 | 7 | Three seeds grow at once; find the one rule all three obey. |
| sf-081 | wide | hexad | 36 | 5 | 7 | A wide mould gives long arms room to branch. |
| sf-082 | hexad | — | 12 | 6 | 8 | The sixth dial is free: a cell ringed by ice can freeze or thaw. |

### Input schema

Manifest: `id` (slug, "snowflake-foundry"), `seed` (UInt64), `bands` (5), each with the fields of §Band shapes.
Authored recipe: band, position (0 or 1; position 0 without the band's second idea), idea tag, note (≤ 80
characters), and the attempt seed index k that finds it (search seeds derive(derive(seed, 1000 + i), k), i = 2 ·
band + position, as R03-G21-03). Stored entry: id, band, `slot` (0 or 1 for an authored level, the filler position
2 … 19 for a generated one), authored flag, idea tag, note, the level (canonical form of R03-G24-01), target rule
line, witness edits ([{dial, value}] in order), move count, variety record (palette and values), world and tier.

### Stored catalog refusals

`load()` checks exactly S0 … S15 of contract `catalog-resource.md` and refuses, in order: bytes that are not a catalog
document (unreadable or without a schema); a schema other than 1; a missing or mistyped field; a catalog id other than
"snowflake-foundry"; an entry count other than 100; a band count other than 20 in any band; an index or an id `sf-` +
three digits out of order; a level that does not decode (any R03-G24-01 refusal, a start that already solves and an
unknown extra key included); a flagged level; a target that is not a board of the level (`isBoard`); a target that
does not solve (`physicalJudge`); a witness whose replay does not reach the target; a move count that differs from the
witness; a budget below the moves; an unknown idea, a wrong contrast, a witness `verify` refuses, or an authored flag,
tag or note out of place; a repeated key or fingerprint; a digest mismatch. At least one tamper per refusal step, 28
in all, one test case each, each refused.

Checked only by the host tests, never at load (shipped bytes are fixed): uniqueness and the shortest length
(certificate and oracle tests); which ideas a level uses, that none is early, and which tag and note text an authored
level has; the band's shape, move order and medians, world, tier, palette and variety (curriculum tests); slot,
attempt, repairs, solution count and work (byte-for-byte recompile); the rejection counts (their total against the
generated attempts). If the load budget forces the fallback of FR-R03G2403-010, the repeated key or fingerprint joins
this list and its tamper (number 27) is refused by that host test's check, no longer by the decoder.

### Impossible states

A stored level that already solves at its start; a level with every dial locked; a flagged level in the catalog; a
witness edit on a locked dial; a target rule whose growth is not the target; a band whose generated moves decrease; a
level whose plain count is not 1; a level whose moves exceed its free dials. Each is refused by the decoder or
caught by a test.

### Nonfunctional guardrails

- Every host test case MUST finish within 30 s under the parallel runner; cases are sized to at most 10 s serial and
  split by level or attempt ranges (the full probe of 1,000 attempts per band runs as 13 range cases, research D9).
  Per level the work is bounded by arithmetic: at most 729 growths for the count, each at most 8 ticks × 127 cells × 6
  neighbours (about 6,100 neighbour reads), so at most about 4.4 million reads per level, and at most 1,093 solver
  nodes; the whole compile is estimated at about 33 s serial in a debug build, band 5 about 31 s of it (research D2,
  D8), so no test case compiles the whole catalog.
- The compile is recompiled byte for byte in host tests: nine cases, one for each of bands 1 … 4 and five slot ranges
  of band 5 (research D8), through `CurriculumBandFiller.fillOne`. A write path that compiles
  the whole catalog only under `VC_WRITE_CURRICULUM=1`, as a tool run alone in the foreground bounded by `timeout
  540`, returns at once without the variable and is never part of a host, simulator or CI pass (as R03-G21-03).
- Memory, by arithmetic: a level's rules at most 729 of 6 Ints, a certificate at most 729 entries (the solver's cap is
  65,536), one growth at most 9 frames of 127 flags, 12 key images per level, each at most about 2 KB; every test case
  below 16 MB of live data. No memory figure is asserted; device memory belongs to the device campaign.
- Order independence: `Set` and `Dictionary` values (ideas, seen keys, rejections, variety) serve membership and
  lookup only; every listing that reaches the resource or the digest has a defined order (row-major cells, dial
  index, slot) and is encoded by `CanonicalJSON` with sorted keys, so no byte depends on the process's hash seed.
- No soak, no long replay, no wall-clock assertion on CI.

### Key Entities

- **Curriculum manifest**: id, seed, five band shapes.
- **Band shape**: the fields of §Band shapes.
- **Authored recipe**: band, position, idea tag, note, search index.
- **Catalog entry**: level, target rule, witness, moves, ideas, variety, world, tier.
- **Catalog**: 100 entries and their digest.
- **Rejection report**: band, slot and counts by reason: the compiler's `mould`, `bare`, `ambiguous`, `walk`,
  `invalidLevel`, `outOfBand`, `untaught`, `duplicate` and the shared acceptance's `trivial`, `unsolvable`,
  `undecided`, `uncertified`, `targetFails`, `overBudget`, `noContrast`, `unverified`. The standard manifest meets only
  `bare`, `ambiguous`, `invalidLevel`, `outOfBand` and `untaught` (model).

## Success Criteria *(mandatory)*

- **SC-R03G2403-001**: The catalog holds 100 levels, 20 per band, and 100 % of witnesses verify within their budget.
- **SC-R03G2403-002**: 100 % of levels have exactly one solving rule, proven by a certificate re-checked to 1 and by
  the plain count; the plain breadth-first depth equals the move count on 100 of 100 (at most 729 rules and 1,093
  search nodes per level).
- **SC-R03G2403-003**: No two levels share a key or a fingerprint; a sixth-turn, a mirror and a translation of the
  committed fx-small level each get a new fingerprint and the same key, and two such copies of authored level
  `sf-061` are refused as `duplicate` in band 4 and `untaught` in band 3.
- **SC-R03G2403-004**: The catalog digest matches the pinned value on the host and iOS 27.2 in this gate and on iOS
  26.5 at X-R03-G24 (2 of 3 here, 3 of 3 by X-R03-G24), and a second compilation gives identical bytes: the resource
  is the first, the nine recompile ranges, which together cover all 100 entries, are the second.
- **SC-R03G2403-005**: The first 2 levels of each band are the authored ones in order; 0 levels use an idea early.
- **SC-R03G2403-006**: Generated moves never decrease within a band, and band medians rise strictly (1, 2, 3, 4,
  5; model).
- **SC-R03G2403-007**: At least 6 invalid manifests or recipes, 1 unfillable band, the 3 counterexamples and 28 of 28
  tampered resources are each refused as stated: all 28 by the decoder, or, only if the load fallback of
  FR-R03G2403-010 ran, 27 by the decoder and number 27 (a repeated key) by the host-test check of the stored entries.
- **SC-R03G2403-008**: R03-G24-01/02 pins and the shared VisualCore declarations stay unchanged (an accepted lift adds
  lines only), and the new tests run on every change within the CI group's time budget.
- **SC-R03G2403-009**: `load()` of the stored 100 entries takes at most 1.0 s on the host (debug build, serial, one
  `PROBE load-seconds` line of `load-measure`).

## Model predictions (the plan's draw-exact model, research D6; the Swift values are the evidence)

1,000 attempts per band with the shapes above, empty seen set:

| Band | Accepted | Rejections | Moves of accepted | Position 0 / 1 candidates |
|---|---|---|---|---|
| 1 | 198 | bare 674, untaught 128 | 1 × 172, 2 × 26 | 11 / 187 |
| 2 | 243 | bare 635, outOfBand 72, ambiguous 37, invalidLevel 13 | 2 × 221, 3 × 22 | 38 / 174 |
| 3 | 144 | bare 638, outOfBand 125, ambiguous 84, invalidLevel 9 | 3 × 132, 4 × 12 | 28 / 116 |
| 4 | 75 | bare 598, outOfBand 241, ambiguous 81, invalidLevel 5 | 4 × 69, 5 × 6 | 22 / 37 |
| 5 | 31 | bare 624, outOfBand 215, ambiguous 130 | 5 × 29, 6 × 2 | 10 / 21 |

The compiled catalog (digest `b1f46071…5aa02`):

| Band | Attempts, worst slot | Generated moves | Authored moves | Free dials | Mould cells | Target cells |
|---|---|---|---|---|---|---|
| 1 | 103, 22 | 1 × 16, 2 × 2 | 1, 1 | 1 … 3 | 19 … 37 | 5 … 24 |
| 2 | 106, 24 | 2 × 17, 3 × 1 | 2, 2 | 2 … 3 | 19 … 61 | 6 … 42 |
| 3 | 117, 17 | 3 × 15, 4 × 3 | 3, 3 | 3 … 5 | 24 … 52 | 13 … 40 |
| 4 | 188, 46 | 4 × 16, 5 × 2 | 4, 4 | 4 … 5 | 40 … 56 | 11 … 38 |
| 5 | 658, 117 | 5 × 17, 6 × 1 | 5, 6 | 5 … 6 | 50 … 94 | 20 … 59 |

## Replay, invalid actions, UI and limits

Replay uses `SnowflakeFoundryReplay.digest` and `verify` unchanged. Invalid actions keep the R03-G24-01 rejections
(`ActionRejected`: levelEnded, staleTick, unknownDial, valueOutOfRange, lockedDial, unchanged, budgetExhausted,
nothingToUndo, nothingToRedo, with their cues). The UI shows band, position and the authored note; it is built by
later scene features. Limits: budget ≤ 40 (the catalog's at most 8), moves ≤ 6, rules ≤ 729 per level, attempts
≤ 10,000 per slot.

## Counterexamples (real cases the compiler must catch)

1. **Many answers without the method.** Mould 2,2,2,2,2,2 (19 cells), seed 0.0, 1 tick, hidden rule `100000`: the
   target is the seed and its six neighbours, and every rule with dial 0 = 1 grows it (243 solving rules); only dial
   0 is ever read. Uniqueness needs dials 1 … 5 locked (band 1's pre-locks 3, 4, 5 and two repair locks), leaving one
   free dial and one move.
2. **Ambiguous after the repair.** A band-5 draft: mould 5,4,6,4,6,6 (92 cells), seeds -1.-1, 0.-1 and -1.5, 8
   ticks, hidden rule `210011`, target 38 cells; six rules solve (`010001`, `010010`, `010011`, `210001`, `210010`,
   `210011`: dial 0 inert or thaw act alike, and dials 4 and 5 need only one freeze between them); one lock leaves
   three; band 5 allows one lock, so the draft is refused `ambiguous` (three locks, dials 0, 4 and 5, would be needed).
3. **Copies, walk failures and a flag.** (a) fx-small (mould 2,3,3,2,3,3, seeds 0.0 and 1.1, 4 ticks, rule `112021`)
   turned one sixth-turn is mould 3,2,3,3,2,3 with seeds 0.0 and -1.2; mirrored, mould 3,3,2,3,3,2 with seeds 0.0 and
   1.1; translated by 1.0, mould 3,4,3,1,2,3 with seeds 1.0 and 2.1; each grows the image of the target under the
   same rule with one solving rule, a new fingerprint and the same key (`duplicate`). (b) On fx-small, the walk k1=2,
   k1=0 from `112021` ends at `012021`, 1 edit away (`outOfBand` for a band of 2 moves); the walk k1=2, k1=0, k1=1
   (never straight back) returns to `112021`, a start that solves (`invalidLevel`, `startSolved`). (c) The committed
   cx-symmetry level (`certifiedImpossible`, SnowflakeFoundryTestFixtures.swift:95; 612 rules missing, 117 excess)
   has no solving rule; the solver returns `unsolvable` and the shared acceptance refuses it `unsolvable`. The
   committed `locked` fixture (:128) with the flag set has one solving rule; the solver returns `solved` with
   `contradictsFlag`, `verify` is false and the acceptance refuses it `unverified`.

## Rejection as a duplicate

**A level** is a duplicate when its geometry key or its "sf-key" fingerprint is in its band's seen set or, across
bands, in another band (`joinBands`). The key image covers the bounds, the seeds, the ticks, the target cells and
the locked dials with their values; the free dials' start values, the budget and the id are not keyed. Images: for
each of the 12 lattice symmetries g (cells turned by `HexCell.rotated(by:)` 0 … 5 times, each with and without the
mirror (q, r) → (r, q)), the bounds permuted with the facet normals (a sixth-turn moves bound i to i + 1 mod 6; the
mirror swaps bounds 0 and 2 and bounds 3 and 5), moved by one canonical translation: of all translations t that keep
every bound d_i + n_i·t in 1 … 6, the one whose six bounds are least in lexicographic order. The key is the least
`CanonicalJSON` fingerprint over these twelve images. It covers every translation (clarify Q1) without hashing each:
the valid translates of an image are the same set for every translated copy, and the bounds fix t, so two levels share
the key exactly when one is a symmetric or translated copy of the other. Hashing every valid translation instead (up
to 27 per symmetry, 17,376 images for the catalog) took 1.9 s on the host and breaks the load budget (research D4,
D8).

**This feature** is rejected as a duplicate if it writes its own band filler, acceptance, repair, walk, document or
digest instead of the shared VisualCoreSimulation helpers, or keeps a private copy of a lattice-symmetry helper that
a second hexagonal game would copy (rule 13; clarify Q2).

## Exit gates

Host: every new test passes and the R03-G24-01/02 tests are unchanged. Simulator: the catalog digest on iOS 27.2 (iOS
26.5 at X-R03-G24). CI: `ci-mirror-a` below 459 s (a value above 432 s noted in the evidence note), or, at 459 s or
more or stopped at 540 s, the move to group e (or the new group g) recorded with its mirrors; the pushed run read with
`ci-read` (or deferred and stated honestly under the owner's ruling of 2026-12-26). If L1 is accepted: API baseline
updated, the seven-step reference regression in two chunks, and the adopters' test targets passing unchanged.

Evidence types: exact command exit (a `migration_ledger.py run-check` record of the plan's run-checks), independent
replay proof (certificate re-check, plain count, plain depth, `certify`, witness replay, the lead's model), source
hash (the commit a check ran on, the pinned digest) and simulator xcresult (iOS 27.2 here, iOS 26.5 at X-R03-G24). Final
render screenshots are not applicable (this feature draws nothing; they belong to the scene features of R03-G24); signed
device samples come only after ImplementationLock-100. A ticked box is never evidence by itself.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCurriculum.swift` (manifest, bands, ideas,
  error, entry).
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCurriculum+Authored.swift` (ten recipes).
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCompiler.swift` (draft, counter, repair, walk,
  key, finish).
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/Resources/SnowflakeFoundryCurriculum.json` and the resources
  line for `SnowflakeFoundryCore` in `Packages/ExperiencesRound03/Package.swift` (the target has none today,
  Package.swift:126-129).
- Tests in `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/`: `SnowflakeFoundryCompilerTests.swift`,
  `SnowflakeFoundryCurriculumTests.swift`, `SnowflakeFoundryOracleTests.swift`,
  `SnowflakeFoundryCurriculumProbeTests.swift`, `SnowflakeFoundryRecompileTests.swift`,
  `SnowflakeFoundryCurriculumPinSetTests.swift`.
- L1 (clarify Q2): `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` (the 12 symmetries of the
  hexagonal lattice about 0.0 applied to a `HexCell`, with the permutation each induces on the six directions) and
  `Packages/VisualCore/Tests/VisualCoreMathTests/HexSymmetryTests.swift`; API baseline lines in
  `docs/api/visualcore-public-api.txt`.

## Assumptions

The R03-G24-01/02 rules and solver are final. The Swift compiler mirrors the plan's model's draw order exactly.
Counts are the plan's model's and times are estimates; both must be measured in Swift.

## Dependencies

R03-G24-01, R03-G24-02, the shared curriculum helpers of VisualCoreSimulation, `HexCell` (R03-G25-01), R03-F07,
R02-F23.

## Out of scope

Scene, sound and UI; device runs; any change to rules or solver.
