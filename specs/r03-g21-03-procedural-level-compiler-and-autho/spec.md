# Feature Specification: R03-G21-03 — Phase Garden: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g21-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G21-03 (migration ledger, game feature of experience R03-G21) · FR-R03G2103-###,
SC-R03G2103-###, T-R03G2103-###

**Input**: the archived R03-G21-03 `/speckit-specify` prompt (round3.md line 22632) with the canonical overrides of the
invocation. Feature contract: seeded generation, difficulty bands, uniqueness and reachability checks and a complete
catalog of 96 or 100 levels. Product intent (round3.md line 22403 onwards): bring time-shifted flowers into bloom at
the same instant and keep them there for the hold.

Canonical overrides:

- **Packaging (ADR-0009).** R03-G21 is an experience inside the single VisualCore app. This feature extends
  `PhaseGardenCore` in `Packages/ExperiencesRound03` and adds no app target, bundle identifier, XcodeGen scheme or
  store listing. R03-G21 is premium; entitlement comes from the shared purchase controller, and nothing in this
  feature touches it. No advertising, tracking or accounts of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
  Simulator runs use the iOS 27.2 and iOS 26.5 runtimes (`sim-27.2`, `sim-26.5`).
- **CI group.** `PhaseGarden` is in group c of `round03-host-tests` (.github/workflows/ci.yml:316). The new tests join
  that filter; if group c's measured mirror passes 432 s (warning) the evidence note records it, and at 459 s or more
  the game moves to group e (.github/workflows/ci.yml:332-333, holding only `PendulumTimeglass`, mirror 143.3 s),
  recorded with the measurement as R03-G19-04 did for group e (.github/workflows/ci.yml:329); should group e's
  mirror then reach 459 s, `PhaseGarden` moves to a new group f alone (as R03-G20-03 analyze A8; analyze A11).
- **Reference regression** (the seven-step ProjectM regression in two chunks) runs only if VisualCore changes, which it
  does because the lift L1 is accepted (§Clarifications, clarify session).
- **Prior completions** (traceability to the 2 earlier features of this game; facts read on 2026-12-26):
  - R03-G21-01 (recorded in 2ba888512): `PhaseGardenLevel` (version 1; id a slug of at most 32 characters; 2 … 4
    flowers, each a period 3 … 12, a phase below its period and a stamina 0 … 6; at most 12 links (from, to, nudge
    1 … 3), sorted; a gust loop of 2 … 8 slots, each 0 (calm) or k (a gust on flower k − 1); sorted `locked` slots,
    never every slot; hold 0 … 6; horizon 1 … 120; budget 1 … 40; the `certifiedImpossible` flag; a start that is
    already synced refused; reason codes "r3-g21.<code>"; PhaseGardenLevel.swift:36-85, :142-248, :304),
    `GustLoop` (:94), `GustEdit` (:124), `PhaseGardenRun` (per tick every phase +1 and the slot's gust +1, blooms at
    the period in index order, cascades nudge flowers not yet bloomed, a bloomed flower resets to 0, a flower that
    blooms while not every flower blooms counts a lone bloom; the first common bloom T gives `synced(T)` at T + hold
    unless T + hold passes the horizon (`unsynced`) or a flower's lone count passes its stamina before (`wilted`, the
    lowest index); PhaseGardenRun.swift header and :61-163; `moves` every free slot × every other value, :172;
    `applied` :188; `domainSizes` :207; `gusts(_:values:)` :216; `firstViolation` :231; `slotID` :248; `flowerID`
    :265; `readoutHash` :289; `judgementDigest` :322), `PhaseGardenPlay` and `PhaseGardenPuzzle`
    (rules id "r03-g21-phase-garden", PhaseGardenPuzzle.swift:24).
  - R03-G21-02 (recorded in 65d21c83a): `PhaseGardenSolver.solve(_:start:budget:)` (PhaseGardenSolver.swift:160; the
    count of syncing loops over the free slots with a refutation certificate, the fewest edits = the Hamming distance
    to the target; `defaultBudget` 500,000, `maxBudget` 100,000,000, `certificateLimit` 65,536, :145-149), the
    results `solved`, `trivial`, `unsolvable`, `undecided` (:124), `BloomWitness` (target, moves, changedEntries,
    solutionCount, work, contrast through the shared `PuzzleContrast.first`, certificate, contradictsFlag; :75),
    `BloomSolverError` (:42), `PhaseGardenPuzzle.isBoard` (PhaseGardenSolver.swift:266) and `PhaseGardenReplay`
    (`digest` :43, `actions(for:in:)` :57, `verify` :81, `verifyCertificate` :112, `pipelineParts` :133).
- **Shared features reused (never forked):** R03-F07 `LevelVarietyPlanner.planCurriculum` (LevelVariety.swift:215);
  R02-F23 `PuzzleValidator.certify` (PuzzleValidator.swift:26); `CurriculumAcceptance` (`verdict` :66, `accept`
  :109), `CurriculumBandAssembly` (`assemble` :53, `joinBands` :95), `CurriculumBandFiller` (`fill` :108, `fillOne`
  :156), `CurriculumRepair.repaired` (:41) with `CurriculumProbe`, `CurriculumDraw.competitor` (:73),
  `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28), `CurriculumText` (`isSlug` :18,
  `catalogDigest` :72, `levelID` :95, `resourceData` :111), `CurriculumDocument` (:24) with
  `CurriculumStore.decodeCatalog` (:37), `CanonicalJSON.leastFingerprint` (CanonicalJSON.swift:51), `PuzzleWalk.walk`
  (PuzzleWalk.swift:30), `SeededRandom` and `SeedDerivation.derive`.
- **Procedural art acceptance.** This feature produces data only. Every flower, gust and bloom stays code-drawn by the
  scene features of R03-G21; screenshots belong to those later features, not to this one.
- **Source provenance.** Rules and solver: the committed code above. Bands, ideas and every predicted number: the
  independent Python model of this specification (rules and solver ported from the R03-G21-01/02 models unchanged;
  the compiler, catalog, oracle and counterexamples written for this feature), prediction digest
  `517c0d2abad0d7067c8b2f14b241f425acffc12917f0183391d426bcefe4bc9b`. The manifest seed is the first archived manifest
  row's seed `d30d11b5683c` (round3.md line 23223), read as 0x0000d30d11b5683c.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: 96 or 100 levels? → A: 100 (5 bands of 20), matching the round-three curricula before it.
- Q2: How is a level built? → A: from a hidden loop (FR-R03G2103-004): the draft draws periods, links, hold, a draft
  loop, a sync tick and phases; an exact counter finds the earliest common bloom T_min over every loop of the free
  slots; the hidden loop is drawn among the loops that sync at T_min, the horizon becomes T_min + hold, every
  stamina is tightened to the hidden loop's lone counts, and locks separate the hidden loop from the rest.
- Q3: Which symmetry makes two levels the same? → A: relabeling the flowers (the bloom set at each tick does not
  depend on flower order; only the wilting flower's index in the text changes). Rotating the loop is not a symmetry
  (the gust of tick t is slot t mod loop from tick 0). The geometry key is the least fingerprint over all n!
  relabelings.
- Q4: How is uniqueness reached? → A: earliest sync (a loop that blooms together later is late, not a second
  answer), tight stamina, and the best-separating lock repair. The model shows that without these a Phase Garden
  level has many answers (counterexample 1: the committed fx-small level has 68 syncing loops).
- Q5: How many open points? → A: two (§Open points for clarify), each with a recommended option.

### Session 2026-12-26 (clarify; open points resolved by the lead under the owner's standing delegation)

- Q: Does band 5 use four flowers? → A: No. Every band has at most 3 flowers; band 5 is three flowers with loop 8
  (§Band shapes). Rejected: four flowers at loop 6 (the model accepted no such level in 1,000 attempts, so a band
  could not be filled; FR-R03G2103-009 would report it exhausted). Testable: the catalog test asserts n ≤ 3 for all
  100 levels and n = 3 in bands 2 … 5.
- Q: Is the flower-relabeling helper lifted into VisualCore now? → A: Yes (owner reuse ruling 2026-12-03, CLAUDE.md
  rule 13): `IndexPermutations` in VisualCoreMath (every permutation of 0 ..< n in ascending lexicographic order, and
  the next one after a given order), lifted in its own install window before the curriculum, with `///` docs, API
  baseline lines, its tests and the seven-step reference regression in two chunks; Wavefront Weaver's and Neon Mosaic
  Route's private copies (`WavefrontWeaverCompilerTests.swift:309`, `NeonMosaicRouteCurriculumTests.swift:206`) adopt
  it and their test targets pass unchanged. A third copy, the brute-force oracle in `TileArrangementsTests.swift:19`
  (VisualCoreMathTests), stays: it is a test oracle inside VisualCore, not a copy across games, and keeps that suite
  independent of the code under test (plan A1, open point O1). Rejected: a third private copy in Phase Garden (rule 13
  forbids it); deferring the lift (a later game would copy it again). Testable: the lift's tests compare it with a
  brute-force enumeration for n = 0 … 6 (1 + 1 + 2 + 6 + 24 + 120 + 720 orders) and the adopters' runs pass.
- Q: How are the plain-oracle proofs sized? → A: Each oracle case covers a slot range whose serial time by
  arithmetic from the model's state counts and a short measured rate is at most 10 s, so it stays under 30 s under
  the parallel runner (R03-G20-03's measured factor was about 3: 12.8 s serially, 32 … 39 s in parallel); bands
  1 … 4 one case each, band 5 in four ranges of 5 (7.6 … 25 s serially in all, at most 6.3 s per range).
  Rejected: one case per band (band 5 alone could pass 30 s in parallel). Testable: every printed
  `PROBE oracle-seconds` line in the host runs is below 30 s.

### Lessons applied up front (from R03-G20-03 and earlier curricula)

- A plain oracle case serial at about 12.8 s ran 32 … 39 s under the parallel runner (R03-G20-03 reconcile R9). Every
  host test case here is sized to at most 10 s serial by arithmetic from a short measurement and split by level ranges
  when it would pass 30 s under the parallel runner.
- The Swift band-5 compile of R03-G20-03 took about 2.8 times the Python model; the plan measures one band before it
  fixes any split.
- New catalog files keep the shared helpers' order of refusals and the RECORD rule for pins (R03-G20-03 Q9).

## Product meaning

Each level is a small garden of time-shifted flowers and one loop of gusts. The player edits gust slots until every
flower blooms in the same tick and the garden then holds for the hold. A level has exactly one syncing loop, the
player can reach it in the stated number of edits, and every band teaches one or two new ideas, first through two
authored levels, then through 18 generated ones of rising length.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 gardens (Priority: P1)

A player opens Phase Garden and finds 100 levels in 5 bands of 20, ordered by difficulty.

**Why this priority**: the experience is not shippable without its catalog.

**Independent Test**: compile the catalog and count levels per band and their move counts.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled, **Then** there are 100 levels, 20 per band, ids `pg-001` …
   `pg-100` in order.
2. **Given** a band, **When** its generated levels are read in order, **Then** their move counts never decrease, and
   the medians of the five bands rise strictly.

### User Story 2 - The same catalog everywhere (Priority: P1)

The same build gives the same 100 levels on the host, on iOS 27.2 and on iOS 26.5.

**Why this priority**: the store build and every test must play the same gardens.

**Independent Test**: compare the catalog digest on every platform and compile twice.

**Acceptance Scenarios**:

1. **Given** the manifest, **When** it is compiled twice, **Then** the bytes are identical.
2. **Given** the stored resource, **When** the app loads it, **Then** its digest equals the pinned value.

### User Story 3 - Each garden is unique, reachable, proven and fair (Priority: P1)

Every level has exactly one syncing loop, reachable in its move count within the budget.

**Why this priority**: an ambiguous or unreachable level breaks the puzzle's promise.

**Independent Test**: re-check every level with the solver's certificate and with independent plain oracles.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** it returns `solved` with count 1 and the stored
   target, and the certificate re-checks to 1.
2. **Given** a catalog level, **When** every loop of its free slots is judged by the plain fixtures, **Then** exactly
   one syncs, and a plain breadth-first search from the start reaches it in exactly the move count.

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

- A draft whose loop syncs before every slot has been read (T_min < loop) is refused `blocked`: some slot would not
  matter, so a second answer always exists (model: 3,813 of 5,830 catalog rejections are `blocked`).
- A walk that comes back to the hidden loop gives a start that is already synced, which the level refuses
  (`invalidLevel`, counterexample 3b).
- A walk that folds back on itself gives fewer edits than the band allows (`outOfBand`, counterexample 3a).
- A flagged level (`certifiedImpossible`) never enters the catalog; the shared acceptance refuses it as `unverified`
  (counterexample 3c).
- A relabeled copy of an earlier level is refused `duplicate` in its own band and `untaught` one band earlier (the
  idea gate runs before the duplicate check).
- The repair may reach the band's most locks with the competitor still alive: `ambiguous` (counterexample 2).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2103-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order.
- **FR-R03G2103-002**: Compilation MUST be a pure, deterministic function of the manifest (id "phase-garden", seed,
  bands) and the authored levels, with no clock, no system random source and no file input.
- **FR-R03G2103-003**: Each band MUST state its shape as in §Band shapes (flowers, loop, period range, most stamina,
  link range, hold range, sync range, draft cap, pre-locks, most locks, walk, moves, slack, attempts, ideas), within
  the bounds of R03-G21-01; a manifest is checked before any level is built.
- **FR-R03G2103-004**: A generated level MUST be built from a hidden loop, drawing in this order from its attempt's
  `SeededRandom`: periods (one per flower), the link count, per link a pair index over the unused ordered pairs (from,
  to) ascending and a nudge 1 … 3, the hold, the draft loop (one value 0 … n per slot), the sync tick among the
  feasible ones of the band's range, one phase combination among the feasible ones, the pre-locked slots; then the
  hidden loop among the loops synced at T_min (odometer order), the walk length, and the walk through `PuzzleWalk`.
  The repair MUST use `CurriculumRepair` with the competitor of `CurriculumDraw.competitor`, locking the free slot
  where the competitor differs that leaves the fewest solutions (the lowest such slot on a tie). Every draw is taken
  even when its range holds one value (`SeededRandom.int` consumes one draw then; band 1's link count 0 is drawn). A
  phase is an option of flower i at sync tick s when the flower, run alone under the draft loop up to s, blooms last
  at s and at most the band's most stamina times before s; s is feasible when every flower has an option and some
  combination of options (odometer order) syncs by the cap under the fast judgement (research D2, D4); the sync tick
  is drawn among the feasible ticks ascending, the combination among that tick's syncing combinations.
- **FR-R03G2103-005**: Every catalog level MUST be accepted only through `CurriculumAcceptance` with every check,
  after `PhaseGardenSolver.solve` returns `solved` within its budget, with the hidden loop as its target, moves in the
  band's range and at most the budget (moves + slack), a contrast, and a witness `PhaseGardenReplay.verify` accepts.
  The compiler's counter MAY pre-check (Hamming distance) before the solve.
- **FR-R03G2103-006**: Every catalog level MUST have exactly one syncing loop: the certificate re-checked by
  `PhaseGardenReplay.verifyCertificate` to a count of 1, the plain count (`plainCount`,
  PhaseGardenSolverTests.swift:180, over the `IndependentGarden` fixture, PhaseGardenTestFixtures.swift:162) equal
  to 1, the plain breadth-first depth (`plainReach`, PhaseGardenSolverTests.swift:191) equal to the move count, and
  `PuzzleValidator.certify` with depth = moves giving one solved state and shortest = moves (model: at most 4,096
  loops and 4,096 explored states per level).
- **FR-R03G2103-007**: No two catalog levels MAY share a geometry key (least fingerprint over the flower relabelings)
  or the fingerprint of their level rebuilt with id "pg-key" and budget 40.
- **FR-R03G2103-008**: The first 2 levels of each band MUST be authored teaching levels, each with an idea tag and a
  note of at most 80 characters; no level MAY use an idea before the band that introduces it (`CurriculumIdeas`).
  Position 0 of each band MUST use the band's first idea and MUST NOT use its second (gust without lock, trio
  without stamina, pollen without cascade, hold without endurance, octave without swarm); position 1 MUST use the
  second idea (§Authored levels; the model's search rule, `catalog.py:16-20`, :27). A recipe whose level breaks either
  rule is refused `recipe(index:reason: "idea")`.
- **FR-R03G2103-009**: Each level slot MUST bound its attempts (at most 10,000); a band that cannot be filled MUST fail
  with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G2103-010**: The catalog MUST have a digest over "phase-garden" and one line per level (fingerprint, move
  count, target line) through `CurriculumText.catalogDigest`, pinned by the RECORD rule, and MUST be stored as a JSON
  resource (proposal: `PhaseGardenCurriculum.json`, schema 1) through `CurriculumDocument`, which host tests
  recompile byte for byte; the app loads only a resource whose schema, entries and digest check.
- **FR-R03G2103-011**: Each level MUST carry a variety record from `LevelVarietyPlanner.planCurriculum` and its
  archived world and tier: world = index / 10 + 1 and tier = world (0-based index; the archived manifest's 100 rows
  carry tiers 1 … 10, ten rows each, round3.md lines 23223 … 23322). The variety names are fixed when the resource is
  written (plan open point O4): scope "r03-g21", palettes dawn, meadow, lilac, amber, nightbloom, ranges petalGlow
  0.8 … 1.2, ghostTrail 0.85 … 1.15, swayPace 0.9 … 1.1 (research D11). The variety record is outside the digest; a
  later change of a name is a resource change that the byte-for-byte recompile catches.
- **FR-R03G2103-012**: Invalid manifests and authored levels MUST be refused with a typed error (proposal:
  `PhaseGardenCurriculumError`, reason code `r3-g21.curriculum`) naming the first bad value. Band assembly MUST use
  `CurriculumBandAssembly` and `CurriculumBandFiller`; the start `PuzzleWalk.walk`; the key
  `CanonicalJSON.leastFingerprint`. R03-G21-01/02 code keeps its behaviour and every pin; new game code goes into new
  files of `PhaseGardenCore`.

### Band shapes (proposal; the probe test may only narrow them)

Moves are the witness's edit count; budget = moves + slack. "Sync" is the drawn sync tick range, "cap" the draft
loop's horizon, "pre" the slots locked before the counter, "L" the most locks after the repair, "n" the
flowers, "St" the most stamina, "Tries" the attempts per slot.

| Band | Name | n | Loop | Periods | St | Links | Hold | Sync | Cap | Pre | L | Walk | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-bloom | 2 | 3 | 3–7 | 0 | 0 | 0–1 | 3–6 | 24 | 0 | 1 | 1–2 | 1–2 | 4 | 2,000 | gust, lock |
| 2 | three-flowers | 3 | 4 | 4–7 | 1 | 0 | 0–1 | 4–9 | 30 | 0 | 2 | 2–3 | 2–3 | 4 | 2,000 | + trio, stamina |
| 3 | pollen-links | 3 | 5 | 6–10 | 1 | 1–2 | 0–1 | 6–14 | 30 | 0 | 2 | 3–4 | 3–4 | 3 | 4,000 | + pollen, cascade |
| 4 | long-hold | 3 | 7 | 8–12 | 2 | 1–2 | 0–3 | 8–20 | 36 | 1 | 3 | 4–5 | 4–5 | 3 | 6,000 | + hold, endurance |
| 5 | full-loop | 3 | 8 | 8–12 | 2 | 1–3 | 1–3 | 8–24 | 40 | 2 | 3 | 5–6 | 5–6 | 2 | 10,000 | + octave, swarm |

Grounding (model probe, 1,000 attempts per band): accepted 248, 437, 123, 43, 5. Band 5 is the costly band (0.5 %
accepted in the probe; 5,341 attempts in the catalog, at most 1,293 for one slot). Four flowers (n = 4) were tried in
the model and gave no accepted level at loop 6, so every band has at most 3 flowers (§Clarifications, clarify
session). Band 1 uses two flowers so that the gust and the lock are taught before the trio idea; the product's three
flowers hold from band 2 on (80 of 100 levels).

### Ideas

| Idea | Band | Used by a level when |
|---|---|---|
| gust | 1 | the witness sets some slot to a gust (value ≥ 1) |
| lock | 1 | the level has a locked slot |
| trio | 2 | the level has 3 or more flowers |
| stamina | 2 | some flower blooms alone in the target run |
| pollen | 3 | the level has a link |
| cascade | 3 | a cascade bloom happens in the target run |
| hold | 4 | hold ≥ 2 |
| endurance | 4 | some stamina ≥ 2 |
| octave | 5 | loop ≥ 8 |
| swarm | 5 | 3 or more links |

### Authored levels

The first two levels of each band (model `out.txt` §authored; search index k, moves and budget as found). Position 0
uses the band's first idea and lacks its second (FR-R03G2103-008); position 1 uses the second. Notes are proposals
of at most 80 characters, each true of its level; the lead may reword them at implement under the same rule.

| Id | Idea | Lacks | k | Moves | Budget | Note |
|---|---|---|---|---|---|---|
| pg-001 | gust | lock | 34 | 1 | 5 | Change one gust so both flowers bloom on the same tick. |
| pg-002 | lock | — | 4 | 1 | 5 | A locked slot cannot change: edit a free slot instead. |
| pg-021 | trio | stamina | 26 | 2 | 6 | Three flowers now: bring all three into bloom on one tick. |
| pg-022 | stamina | — | 0 | 2 | 6 | A flower may bloom alone only as often as its stamina allows. |
| pg-041 | pollen | cascade | 11 | 3 | 6 | Pollen: a blooming flower nudges its linked flower ahead. |
| pg-042 | cascade | — | 41 | 3 | 6 | A nudge can tip a flower into bloom in the same tick. |
| pg-061 | hold | endurance | 72 | 4 | 7 | After the shared bloom, the garden must hold for 3 more ticks. |
| pg-062 | endurance | — | 634 | 4 | 7 | One flower has stamina 2: it may bloom alone twice. |
| pg-081 | octave | swarm | 166 | 5 | 7 | The loop now has eight gust slots. |
| pg-082 | swarm | — | 921 | 5 | 7 | Three pollen links: one bloom can nudge two flowers. |

### Input schema (proposal)

Manifest: `id` (slug, "phase-garden"), `seed` (UInt64), `bands` (5), each with the fields of §Band shapes. Authored
recipe: band, position (0 or 1; position 0 without the band's second idea), idea tag, note (≤ 80 characters), and the
attempt seed index k that finds it (search seeds derive(derive(seed, 1000 + i), k), i = 2 · band + position). Stored
entry: id, band, position (stored as `slot`: 0 or 1 for an authored level, the filler position 2 … 19 for a generated
one, whatever its place in band order; analyze A1), authored flag, idea tag, note, the level (canonical form of
R03-G21-01), target loop, witness edits, move count, variety record, world and tier.

### Stored catalog refusals

The decoder refuses, in order: a schema other than 1; a catalog id other than "phase-garden"; an entry count other
than 100; a band count other than 20 in any band; an id not `pg-` + three digits in order; a level that does not
decode (any R03-G21-01 refusal); a flagged level; a target that does not decode as a loop of the level; a witness
whose replay does not reach the target; a move count that differs from the witness; a budget below the moves; a
repeated key or fingerprint; a digest mismatch. Proposal: at least one tamper per refusal, 30 in all, each refused.

Not re-checked at load (shipped bytes are fixed; host tests prove them): uniqueness (`rangeIsUniqueAndProven`,
`plainOraclesAndCertifyAgree`), ideas and the authored tags and notes, band move order, world, tier, variety,
attempt, repairs and rejections (curriculum tests and `rangeRecompilesByteForByte`, which recompiles every entry
and compares canonical bytes).

### Impossible states

A stored level that is already synced at its start; a level with every slot locked; a flagged level in the catalog; a
witness edit on a locked slot; a target whose run does not sync; a band whose generated moves decrease; a level whose
plain count is not 1. Each is refused by the decoder or caught by a test.

### Nonfunctional guardrails

- Every host test case MUST finish within 30 s under the parallel runner; cases are sized to at most 10 s serial and
  split by level ranges (band 5 is the costly band: solver work 39,936 nodes over 20 levels in the model; at the
  measured 190 µs to 625 µs per node that is 7.6 s to 25 s serially, so the band-5 oracle runs in four ranges of 5).
  Measured at plan in Swift (research D6): every proof or oracle case at most 0.74 s serial; band 5 in all 1.20 s of
  proofs and 2.25 s of oracles.
- The compile (model: 13,063,985 counter runs including its authored search, band 5 10,397,987, 31 s in Python for
  band 5; the Swift compile runs one candidate per authored recipe: about 9.57 million runs, about 60 s serial,
  research D7, analyze A8) is recompiled byte for byte in 16 `RecompileRange` cases (14 planned, two split by
  `recompile-measure`): bands 1 … 3 whole, bands 4 and 5 by slot ranges through `compileSlot`
  (`CurriculumBandFiller.fillOne` with the band's stored authored entries and stored generated entries of lower
  generation slot as the seen set; an entry's `slot` is its generation position, analyze A1) and band 5's slot 19 in
  two attempt ranges; every case is measured serially (`recompile-measure` with `--no-parallel`, analyze A4) before
  the table is fixed and split again above 10 s serial.
- The one exemption from the 30 s rule is the write path `writeCurriculum` (plan open point O3): it compiles the
  whole catalog only under `VC_WRITE_CURRICULUM=1`, as a tool run alone in the foreground bounded by `timeout 540`,
  returns at once without the variable, and is never part of a host, simulator or CI pass.
- Memory, by arithmetic (plan §Technical Context): the counter's ties at most 4,096 loops of 8 Ints (256 KB), a
  certificate at most the solver's cap of 65,536 entries (about 8 MB; the catalog's levels have at most 4,096
  loops), `plainReach` at most 4,096 keys, at most 6 key images per level; every test case below 16 MB of live data.
  No memory figure is asserted; device memory belongs to the device campaign.
- Order independence: `Set` and `Dictionary` values (ideas, seen keys, rejections, variety) serve membership and
  lookup only; every listing that reaches the resource or the digest has a defined order (odometer, slot, index,
  sorted links) and is encoded by `CanonicalJSON` with sorted keys, so no byte depends on the process's hash seed.
- No soak, no long replay, no wall-clock assertion on CI.

### Key Entities

- **Curriculum manifest**: id, seed, five band shapes.
- **Band shape**: the fields of §Band shapes.
- **Authored recipe**: band, position, idea tag, note, search index.
- **Catalog entry**: level, target, witness, moves, ideas, variety, world, tier.
- **Catalog**: 100 entries and their digest.
- **Rejection report**: band, slot and counts by reason.

## Success Criteria *(mandatory)*

- **SC-R03G2103-001**: The catalog holds 100 levels, 20 per band, and 100 % of witnesses verify within their budget.
- **SC-R03G2103-002**: 100 % of levels have exactly one syncing loop, proven by a certificate re-checked to 1 and by
  the plain count; the plain breadth-first depth equals the move count on 100 of 100 (model: at most 4,096 loops and
  4,096 explored states).
- **SC-R03G2103-003**: No two levels share a key or a fingerprint; two relabeled copies of authored level `pg-061` are
  refused as `duplicate` in band 4 and `untaught` in band 3 (model: new fingerprints, same key, one solution each).
- **SC-R03G2103-004**: The catalog digest matches the pinned value on the host, iOS 27.2 and iOS 26.5 (3 of 3), and
  compiling twice gives identical bytes.
- **SC-R03G2103-005**: The first 2 levels of each band are the authored ones in order; 0 levels use an idea early.
- **SC-R03G2103-006**: Generated moves never decrease within a band, and band medians rise strictly (model: 1, 2, 3,
  4, 5).
- **SC-R03G2103-007**: At least 6 invalid manifests or recipes, 1 unfillable band, the 3 counterexamples and 30 of 30
  tampered resources are each refused as stated.
- **SC-R03G2103-008**: R03-G21-01/02 pins and the shared VisualCore declarations stay unchanged (accepted lifts add
  lines only), and the new tests run on every change within the CI group's time budget.

## Model predictions (for the tests; the Swift values are the evidence)

Prediction digest `517c0d2abad0d7067c8b2f14b241f425acffc12917f0183391d426bcefe4bc9b`; catalog digest
`4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`. The model runs in about 52 s in Python.

| Band | Attempts (worst slot) | Rejections | Generated moves | Median | Most loops | Most solver work | Most explored |
|---|---|---|---|---|---|---|---|
| 1 | 58 (9) | ambiguous 20, blocked 19, duplicate 1 | 1 × 11, 2 × 7 | 1 | 27 | 25 | 19 |
| 2 | 42 (5) | ambiguous 13, blocked 6, outOfBand 5 | 2 × 17, 3 × 1 | 2 | 64 | 85 | 64 |
| 3 | 116 (24) | ambiguous 32, blocked 45, outOfBand 21 | 3 × 17, 4 × 1 | 3 | 1,024 | 1,361 | 376 |
| 4 | 363 (71) | ambiguous 128, blocked 163, outOfBand 54 | 4 × 17, 5 × 1 | 4 | 4,096 | 1,489 | 1,909 |
| 5 | 5,341 (1,293) | ambiguous 1,569, blocked 3,580, outOfBand 174 | 5 × 17, 6 × 1 | 5 | 4,096 | 5,461 | 4,096 |

Authored moves are 1, 2, 3, 4, 5 per band (both levels). All 100 pass the independent re-check; 100 distinct keys.

## Replay, invalid actions, UI and limits

Replay uses `PhaseGardenReplay.digest` and `verify` unchanged. Invalid actions keep the R03-G21-01 rejections
(`PhaseGardenPlay`). The UI shows band, position and the authored note; it is built by later scene features. Limits:
budget ≤ 40, loops ≤ 4,096 per level in the catalog, attempts ≤ 10,000 per slot.

## Counterexamples (real cases the compiler must catch)

1. **Many answers without the method.** The committed fx-small level has 68 syncing loops (sync ticks 7 and 8);
   making its target 020202 unique needs 3 locks (slots 0, 2, 4).
2. **Ambiguous after the repair.** Band 1, level index 2, attempt 3: periods 6, 3, phases 2, 0, hold 1, loop 3;
   seven loops sync at T_min = 3; the hidden loop 012; one lock (slot 2) leaves 012 and 102; band 1 allows one lock,
   so the draft is refused `ambiguous`.
3. **Walk failures and a flag.** (a) Level index 22, attempt 1: the walk s1=1, s1=2 from 1332 ends 1 edit away
   (`outOfBand`). (b) A band-2 probe walk s0=0, s0=1, s0=3 returns to 3013 (`invalidLevel`, startSolved). (c) The
   committed cx-flag level solves in 2 edits but is flagged, so its witness commit is judged impossible
   (`unverified`).

## Rejection as a duplicate

A candidate is a duplicate when its geometry key or its "pg-key" fingerprint is in its band's seen set or, across
bands, in another band (`joinBands`). The key covers periods, phases, stamina, links, locked slots with their values,
loop length, hold and horizon; free slots' gusts, budget and id are not keyed.

## Exit gates

Host: every new test passes and the R03-G21-01/02 tests are unchanged. Simulators: the catalog digest on iOS 27.2 and
iOS 26.5. CI: `ci-mirror-c` below 459 s (a value above 432 s noted in the evidence note), or, at 459 s or more or
stopped at 540 s, the move to group e recorded with `ci-mirror-e` and `ci-mirror-c-r2` (and, should `ci-mirror-e`
reach 459 s, group f with `ci-mirror-f`; analyze A11); the pushed run read with `ci-read`. API baseline updated for
L1 (clarify), with the seven-step reference regression in two chunks, and both adopters' test targets passing
unchanged.

Evidence types: exact command exit (a `migration_ledger.py run-check` record of plan §Run-checks), independent
replay proof (certificate re-check, plain count, plain depth, `certify`, witness replay, the lead's model), source
hash (the commit a check ran on, the pinned digest) and simulator xcresult (iOS 27.2, iOS 26.5). Final render
screenshots are not applicable (this feature draws nothing; they belong to the scene features of R03-G21); signed
device samples come only after ImplementationLock-100. A ticked box is never evidence by itself.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenCurriculum.swift` (manifest, bands, ideas, error).
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenCurriculum+Authored.swift` (ten recipes).
- `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenCompiler.swift` (draft, counter, settle, walk, finish).
- `Packages/ExperiencesRound03/PhaseGarden/Core/Resources/PhaseGardenCurriculum.json` and the resources line for
  `PhaseGardenCore` in `Packages/ExperiencesRound03/Package.swift` (the target has none today, Package.swift:156-159).
- Tests in `Packages/ExperiencesRound03/PhaseGarden/CoreTests/`: `PhaseGardenCompilerTests.swift`,
  `PhaseGardenCurriculumTests.swift`, `PhaseGardenOracleTests.swift`, `PhaseGardenProbeTests.swift`.
- L1 (accepted at clarify): `Packages/VisualCore/Sources/VisualCoreMath/IndexPermutations.swift` and its tests
  in `Packages/VisualCore/Tests/VisualCoreMathTests/`; the two copies adopt it
  (`WavefrontWeaverCompilerTests.swift:309`, `NeonMosaicRouteCurriculumTests.swift:206`).

## Open points for clarify

None remain: Q1 and Q2 of the specify draft were settled at clarify (§Clarifications, session "clarify").

## Assumptions

The R03-G21-01/02 rules and solver are final. The Swift compiler mirrors the model's draw order exactly. Times are
from the Python model and must be measured in Swift.

## Dependencies

R03-G21-01, R03-G21-02, the shared curriculum helpers of VisualCoreSimulation, R03-F07, R02-F23.

## Out of scope

Scene, sound and UI; device runs; any change to rules or solver.
