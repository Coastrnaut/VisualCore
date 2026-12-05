# Feature Specification: R03-G06-03 — Gradient Locksmith: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g06-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G06-03 (migration ledger, game feature of experience R03-G06) · FR-R03G0603-###,
SC-R03G0603-###, T-R03G0603-###

**Input**: the archived R03-G06-03 `/speckit-specify` prompt (round3.md) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `GradientLocksmithCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, scheme or store listing. The experience `r03-g06.gradient-locksmith` is premium;
  entitlement comes from the shared purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G06-01 (pass 2026-12-05): `GradientLocksmithLevel` (a lock of 2 … 6 concentric wheels of S = 3 … 12 painted
    sectors, wheel 0 the fixed core, free, fixed and geared wheels with a driver nearer the core and a sign ±1, gear
    chains of at most 4 links, 1 … 60 pins (seam, spoke, δ 1 … 11), budget 1 … 60, hold 8, the
    `certifiedImpossible` flag, stored form and fingerprint), `GradientLocksmithLock` (the exact integer judgement:
    the hue a wheel shows at a spoke, pins outer = inner + δ, the exclusion of equal hues at unpinned seam places,
    `prefixOffsets`, `firstViolation`), `GradientLocksmithPlay` (turn ±1, undo, redo, restart, commit; a turn costs 1
    move) and `GradientLocksmithPuzzle` (shared puzzle contract), plus the shared `DriveTree`, `CanonicalJSON` and
    `SnapshotHistory`.
  - R03-G06-02 (pass 2026-12-05): `GradientLocksmithSolver` (the free wheels searched by the shared `ProductSearch`,
    each constraint judged at its decision depth, the witness of fewest turns with its contrast, the opening count
    over the whole space, a work budget, a refutation certificate of at most 65,536 entries), the board rule
    `GradientLocksmithPuzzle.isBoard`, `GradientLocksmithReplay` (digest, actions, witness and certificate checks) and
    the shared `PuzzleReplay` (VisualCoreSimulation).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner` with
  `planCurriculum`); R02-F23 (`PuzzleValidator`); R03-G03-03's `CurriculumBandFiller` and `StoredJSONValue`;
  `CurriculumText` (R03-G04-03 and R03-G05-03: `isSlug`, `seedHex`, `seed(hex:)`, `joined`, `catalogDigest`,
  `levelID`, `isWithin`, `resourceData`); R03-G06-01's `CanonicalJSON`; VisualCoreMath (`SeededRandom`,
  `SeedDerivation`, `StableHash`, `HueStep`, `RingTurns`, `DriveTree`).
- **Reuse (owner ruling 2026-12-03):** Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires each hold the same stored-catalog envelope: a document of schema, id, seed (as 16 hex digits),
  entries, rejection totals and digest, encoded with sorted keys plus one LF, and decoded by reading the schema first,
  then the document, then the seed's round trip, with the refusals "resource" and "schema". Gradient Locksmith would
  be the sixth copy, so the envelope is lifted into VisualCoreSimulation as a proposal, and the five earlier games
  adopt it with their stored curricula, digests and pinned test values byte-identical.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (iridescent concentric tori, saturated light rings, GLSL hue
  transforms, procedural glass polygons, spline light tubes and glow) belong to R03-G06-04 (hero renderer), which
  renders levels of this curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-05 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. The facts were checked read-only:
`GradientLocksmithLevel.init` refuses a painting that a turn maps onto itself, neighbouring equal sectors, a start that
already opens (`startSolved`) and an unmet pin or equal-hue unpinned place between two fixed wheels;
`GradientLocksmithSolver.solve` searches the free wheels' offsets (S^F settings, at most 12⁵), reports the opening count
over the whole space (`LockWitness.openingSettings`), the witness of fewest turns (`turnCount`), a contrast and a
certificate of at most 65,536 entries; the play's budget counts turns (undo, redo, restart and commit are free);
`CurriculumBandFiller.fill` derives the seeds, tallies rejections, throws `vc.curriculum.exhausted` and sorts by
(order, fingerprint); and the five earlier games' curriculum files each define the same private `Probe`,
`StoredCurriculum` (schema, id, seed, entries, rejections, digest) and the same encode and decode steps. The prompt's
input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature; they belong to
R03-G06-04 and later. D3 resource caps do not arise either (no device work before ImplementationLock-100).

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `GradientLocksmithCore`
    (`GradientLocksmithCurriculum.json`, schema 1, sorted keys, LF). The app decodes it, checks the schema and the
    digest, and refuses a mismatch with `r3-g06.curriculum`. A host test recompiles from the manifest, one band per
    test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: What are the band shapes? → A: The table of "Band shapes" below, with these rules.
  - Every painting is drawn hue by hue so that neighbouring sectors differ (sector S − 1 next to sector 0 included)
    and no turn of 1 … S − 1 maps it onto itself; a periodic draw is redrawn.
  - A hidden target setting is drawn: one offset in 0 … S − 1 per free and per geared wheel, fixed wheels at 0. Every
    seam place of the target must show two different hues; a target that does not is redrawn.
  - Pins are drawn at seam places of the target, each with δ = the outer hue minus the inner hue at the target (mod
    12, so 1 … 11), sorted by seam and spoke. Between two fixed wheels every place keeps the target's distinct hues.
  - The start is the target turned back by drawn turns of the free wheels, every geared wheel following its root by
    its sign (second-pass clarification 2), so each geared wheel's stored start is derived; the turn count
    (Σ `RingTurns.distance` over the free wheels) must lie in the band's move range.
  - **Uniqueness repair:** while the solver reports a second opening setting, a pin is added at a seam place where
    that competing setting shows another difference than the target (so the competitor fails and the target still
    opens), up to the band's pin maximum; a candidate still ambiguous is rejected as `ambiguous`.
  - **Fallback (planning probe):** if a band's `undecided` or `uncertified` rejections keep it from filling within its
    attempts, the probe narrows that band in this order: fewer free wheels, then fewer sectors, then fewer wheels; the
    narrowed values are recorded in research and the table here. No band is ever widened beyond the R03-G06-01 limits.
  - **Rejected:** 5 free wheels (12⁵ = 248,832 settings: a certificate may exceed 65,536 entries); pins drawn
    independently of a target (most draws open nowhere and teach nothing); a fixed core with no pin on seam 0 in
    band 1 (the first lock must read from the core outward).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas and idea-use rules of the "Ideas" section below.
  - An authored level is a fixed recipe (sectors, wheels with paintings, kinds, drivers, signs and target offsets,
    pins, start offsets) and a note of at most 80 characters. Authored levels pass every check; a failing one refuses
    the whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `gl-001` … `gl-100` (`CurriculumText.levelID(prefix: "gl", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target>`, the target as its offsets wheel by wheel joined by "," (`CurriculumText.joined`).
  - The geometry key is the least, over the S spoke rotations k and the 12 hue shifts c, of the `CanonicalJSON`
    fingerprint of the lock without id, budget or starts: the sector count, each wheel's painting rotated by k with
    every hue plus c (mod 12), kind, driver and sign, and the pins with their spokes plus k (mod S), sorted. Rotating
    every wheel and pin together, or adding one hue step to every sector, gives the same puzzle, so such a twin is a
    duplicate.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: What exactly is lifted into VisualCore, and who adopts it? → A: The stored-catalog envelope.
  - A game-free `CurriculumDocument` in VisualCoreSimulation (proposal): the encoding of (schema, id, seed, entries,
    rejections, digest) for any `Codable` entry type, with sorted keys and one LF, through the game's encoder; and the
    decoding that reads the schema first and returns the id, seed, entries, rejections and stored digest, or a typed
    refusal (`resource` or `schema(n)`) that each game maps to its own error. The digest itself stays the game's.
  - Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires forward their
    private copies to it; their stored curricula, digests and every pinned test value stay byte-identical.
  - **Rejected:** a generic curriculum type with entries, digest and loading (each game's digest line, entry fields
    and errors differ); leaving the envelope copied (a sixth copy).

### Session 2026-12-05 (clarify, second pass; resolved autonomously from the committed code)

The actual public API this feature builds on, read from the committed source (commit a7d3ae7d0):

- `GradientLocksmithSolver.solve(_ level: GradientLocksmithLevel, start: LockOffsets? = nil, budget: Int =
  defaultBudget) throws(LockSolverError) -> LockSolverResult`; `defaultBudget` 1,000,000, `maxBudget` 100,000,000,
  `certificateLimit` 65,536. `LockSolverResult` is `.solved(LockWitness)`, `.trivial(LockWitness)`,
  `.unsolvable(work:certificate: ProductRefutation?)` or `.undecided(work:)`. `LockWitness` carries `target`,
  `turns: [LockMove]`, `changedWheels`, `openingSettings`, `work`, `contrast: LockContrast?` and
  `certificate: ProductRefutation?` (whose `solutions: [[Int]]` lists the opening free-wheel settings).
- `GradientLocksmithReplay.digest(_:actions:) -> String`, `actions(for:)`, `verify(_:witness:) -> Bool`,
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` and `pipelineParts(_:)`.
- `CurriculumBandFiller.fill<Value>(band:perBand:authored:attempts:seed:seen:candidate:)
  throws(CurriculumFillError) -> CurriculumBandFill<Value>`, the candidate closure
  `(inout SeededRandom, Set<String>) -> Result<CurriculumCandidate<Value>, CurriculumRejection>`;
  `CurriculumBandFill` has `generated`, `rejections` and `seen`; `CurriculumFillError` is `.shape(String)` or
  `.exhausted(band:level:rejections:)`.
- `LevelVarietyPlanner.planCurriculum(_ spec: VarietySpec, seed: UInt64, bands: Int, perBand: Int) -> [LevelVariety]`.
- The five stored-catalog envelopes (Color Alchemy Spires, Harmonic Archipelago, Harmonic Helix, Prism Symphony,
  Ripple Clockwork): a private `Probe { schema }` and `StoredCurriculum: Codable { schema, id, seed (hex String),
  entries, rejections: [String: Int], digest }`, encoded with the game's `<Game>Level.encoder` (all
  `outputFormatting = [.sortedKeys]`) plus one 0x0A, decoded probe first (unreadable → `.resource`, other schema →
  `.schema(n)`), then the document (`.resource`), then the seed hex round trip (`.resource`), then the entries and the
  game's digest check (`.digest`).

- Q: How are geared wheels placed in the hidden target and the start? → A: Every non-fixed wheel's target offset is
  drawn; the start is the target turned back by the drawn free-wheel turns with each geared follower moving by its
  sign, so a geared wheel's stored start is derived, never drawn.
  - A level built this way satisfies `GradientLocksmithPuzzle.isBoard` at the target (testable: the target is a board
    of the level and the solver's witness target equals it once the level is unique).
  - **Rejected:** geared targets fixed by their roots' targets (the start would then be over-constrained and the
    generator would reject most draws).
- Q: Which competing setting does the uniqueness repair use? → A: The first opening setting other than the target in
  `witness.certificate.solutions` (its odometer order); the repair pin goes to the first seam place, by
  (seam, spoke), where that setting's outer-minus-inner hue differs from the target's, with δ from the target.
  - Without a listed competitor (certificate nil past 65,536 entries) the candidate is rejected as `uncertified`.
  - **Rejected:** a random repair place (not reproducible from the code alone).
- Q: What shape does the lifted `CurriculumDocument` take? → A: A generic `CurriculumDocument<Entry: Codable>` with
  `encode(using: JSONEncoder) throws -> Data` (sorted keys come from the game's encoder, plus one LF) and a decode
  returning the fields or a typed `CurriculumDocumentError` (`resource`, `schema(Int)`) that each game maps to its own
  errors; the seed travels as `CurriculumText.seedHex`. The digest check stays in each game.
  - Proof: the five games' committed resources decode and re-encode byte-identically, and their pinned tests pass
    unchanged.
  - **Rejected:** the document checking digests (each game's digest line differs).
- Q: Which seam rules hold for fixed wheels? → A: A fixed wheel never turns, so its target and start are 0; a seam
  between two fixed wheels must already show distinct hues at every spoke (no pin there); a seam with one fixed side
  is pinned and repaired like any other.

## Product meaning

A player of Gradient Locksmith meets 100 locks in a fixed order. Each lock is a glass core ringed by painted wheels;
turning a wheel moves its colours past its neighbours', and a lock opens when every lit pin sees its exact colour step
and no other seam place shows one colour on both sides. The first locks teach one idea at a time: one wheel and one
pin, the shorter way round, two wheels and a pin between them, a wheel that turns with its driver, one that turns
against it, a fixed ring in the middle, a chain of gears, then large locks of six wheels and twelve sectors. Every
lock opens within its turn budget, has exactly one opening setting, and differs from every other lock even when
turned or repainted. The same catalog appears on every device because it is compiled from a fixed seed and checked
against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 locks (Priority: P1)

The player opens Gradient Locksmith and finds 100 locks in 5 bands of 20, from one wheel over the core to six-wheel
locks with gears, fixed rings and twelve sectors. Each lock opens within its budget.

**Why this priority**: without a catalog there is nothing to play; the renderer, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `GradientLocksmithReplay.verify` and its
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

### User Story 3 - Each lock is unique, proven and fair (Priority: P1)

Every catalog level has exactly one opening setting in the whole space of its free wheels, proven by the solver's
refutation certificate and re-checked from the level alone; a contrasting wrong turn that the lock blocks; and a turn
count within its band's range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial lock breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`GradientLocksmithReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with an opening count of 1, a certificate, a contrast and turns in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored locks written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated locks fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated locks alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and the shared stored-catalog envelope (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The band
filling is the shared `CurriculumBandFiller`, the text helpers are the shared `CurriculumText`, and the stored-catalog
envelope copied in five games is lifted into VisualCore and used by all six, with the five earlier stored catalogs
unchanged.

**Why this priority**: the compiler must fail closed, and a sixth copy of the same envelope would violate the reuse
ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; reload and re-digest the five earlier games' stored curricula through the shared envelope and
compare bytes and digests.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with `r3-g06.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** the stored curricula of Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
   Alchemy Spires, **When** they are decoded, re-encoded and their digests recomputed through the shared envelope,
   **Then** their bytes and pinned digests are unchanged.

---

### Edge Cases

- **A candidate whose start already opens:** the level refuses it (`startSolved`); rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate with more than one opening setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose turn count is outside the band's range:** rejected as `outOfBand`; one whose turns plus the
  band's slack exceed 60: rejected as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key):** rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (every accepted turn from the target still opens).
- **A candidate the level refuses, or whose hidden target does not open:** rejected as `invalidLevel` or
  `targetFails`; `noCandidate` when the generator finds no fitting draw; `unverified` when the witness does not
  replay.
- **A periodic painting:** a turn would map it onto itself and the level refuses it; the generator redraws it.
- **A seam place equal at the target:** the exclusion forbids it, so such a target never opens; the generator redraws.
- **A competitor that shows the target's differences at every place of a seam:** no pin on that seam separates them;
  the repair tries the other seams the competitor changes, and rejects the candidate when none separates.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against turns 1 … 60
  with their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0603-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 gives every band 20 levels).
- **FR-R03G0603-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0603-003**: Each band MUST state its shape: sectors, wheels, free wheels, geared wheels (with or against
  their driver, chains), fixed rings, pins, move range and budget slack. The bands grow from one wheel over the core to
  six-wheel locks with gears, a fixed ring and up to twelve sectors, as in the band table and the rules of
  clarification 2.
- **FR-R03G0603-004**: A generated level MUST be built from a hidden target setting: the paintings, kinds, drivers and
  signs are drawn; the target offsets are drawn so that every seam place shows two different hues; the pins are drawn
  at target places with the target's δ; and the start is the target turned by drawn turns at a turn count in the
  band's range.
- **FR-R03G0603-005**: Every catalog level MUST be accepted only when the R03-G06-02 solver returns `solved` within
  its work budget, with turns in the band's range and at most the level's budget, a contrast, and a stored witness
  that `GradientLocksmithReplay.verify` accepts.
- **FR-R03G0603-006**: Every catalog level MUST have exactly one opening setting in the whole space, proven by the
  solver's refutation certificate, which `GradientLocksmithReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public judgement MUST agree on the levels small enough for a
  short test (at most 4,096 settings, the judgement digest's limit).
- **FR-R03G0603-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G0603-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G0603-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0603-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, turn
  count, target offsets), pinned in tests. The catalog is stored as a JSON resource (schema 1) that a host test
  recompiles byte for byte; the app loads only a resource whose schema and digest check.
- **FR-R03G0603-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` so the renderer can
  vary its look without changing the rules.
- **FR-R03G0603-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g06.curriculum`) naming the first bad value. Band filling MUST use the shared `CurriculumBandFiller` and the
  text helpers the shared `CurriculumText`; the stored-catalog envelope copied in five games (clarification 5) MUST be
  lifted into VisualCoreSimulation with `///` docs, API baseline and tests, and Harmonic Helix, Ripple Clockwork, Prism
  Symphony, Harmonic Archipelago and Color Alchemy Spires MUST adopt it with their stored curricula and digests
  byte-identical. The R03-G06-01 and R03-G06-02 code keeps its behaviour; new game code goes into new files of
  `GradientLocksmithCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G06-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
Wheels include the core; "geared" counts geared wheels and their signs; "fixed rings" counts fixed wheels besides the
core.

| Band | Sectors | Wheels | Free | Geared | Fixed rings | Pins | Moves | Slack |
|---|---|---|---|---|---|---|---|---|
| 1 | 4–6 | 2 | 1 | 0 | 0 | 1–2 | 1–3 | 4 |
| 2 | 5–7 | 3 | 2 | 0 | 0 | 2–4 | 2–5 | 3 |
| 3 | 6–8 | 4 | 2 | 1 (with or against a free wheel) | 0 | 3–6 | 3–7 | 3 |
| 4 | 7–10 | 5 | 2–3 | 1–2 (chains of up to 2 links) | 0–1 | 4–8 | 4–9 | 2 |
| 5 | 9–12 | 6 | 3–4 | 1–2 (chains of up to 3 links) | 0–1 | 5–10 | 5–12 | 2 |

A free wheel's turn count is at most ⌊S / 2⌋, so every band's largest move count is reachable with its most free
wheels and sectors (band 1: 1 · 3; band 2: 2 · 3; band 3: 2 · 4; band 4: 3 · 5; band 5: 4 · 6, and 3 · 4 = 12 already at
S 9). With at most 4 free wheels a lock has at most 12⁴ = 20,736 settings and the search at most 22,621
nodes, so every certificate stays within 65,536 entries.

### Ideas (clarification 3)

Two authored levels open each band: band 1 `onePin`, `turnBack`; band 2 `twoWheels`, `outerSeam`; band 3 `gearWith`,
`gearAgainst`; band 4 `fixedRing`, `chain`; band 5 `bigLock`, `practice`. A `practice` level repeats its band's ideas
with a harder start. Idea use: `onePin` by every level; `turnBack` by a witness with a −1 turn; `twoWheels` by 2 or
more free wheels; `outerSeam` by a pin on a seam other than seam 0; `gearWith` by a geared wheel of sign +1;
`gearAgainst` by a geared wheel of sign −1; `fixedRing` by a fixed wheel other than the core; `chain` by a geared wheel
whose driver is geared; `bigLock` by 6 wheels or 11 or 12 sectors. Every idea a band's shape can produce is introduced
by that band's authored levels or earlier ones, so a generated level uses an untaught idea only by a generator fault
(rejected as `untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), sectors, wheels, free wheels, geared
  wheels and chain length, fixed rings, pins, `moves` (a range within 1 … 30) and `slack` (0 … 10); the values are the
  table above.
- **Authored level:** a fixed recipe (sectors, wheels with paintings, kinds, drivers, signs and target offsets, pins,
  start offsets), an `idea` tag and a `note`.
- **Catalog entry:** index, band, level, witness (target, turns, changed wheels, opening count), contrast, idea tag
  (authored levels) and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose turns exceed its budget;
- a level with more than one opening setting, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key;
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not open.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; measured in planning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** sectors, wheels, free, geared and chain length, fixed rings, pins, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.
- **Stored-catalog envelope (VisualCoreSimulation):** schema, id, seed, entries, rejections, digest; encoding and
  checked decoding.

## Success Criteria *(mandatory)*

- **SC-R03G0603-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0603-002**: 100% of levels have exactly one opening setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with the public judgement agree on every level of at most
  4,096 settings.
- **SC-R03G0603-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels, and a rotated or
  repainted twin of a catalog level is refused as a duplicate.
- **SC-R03G0603-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0603-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0603-006**: Within each band the generated levels' turn counts never decrease, and the band median of turns
  rises strictly from band 1 to band 5.
- **SC-R03G0603-007**: At least 6 invalid inputs are refused with `r3-g06.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0603-008**: The host and simulator tests pass; the CI job runs them; the five earlier games' stored
  curricula and digests are byte-identical through the shared envelope; the API baseline changes only by the shared
  envelope; the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `GradientLocksmithReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G06-04 renders levels; later features show the catalog, teaching notes
  and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 1,000,000 per candidate; certificates
  at most 65,536 entries; levels within the ranges of R03-G06-01 (S 3 … 12, 2 … 6 wheels, 1 … 60 pins, budget
  1 … 60), at most 4 free wheels.

## Counterexamples (real cases the compiler must catch)

1. **A lock with two opening settings.** A band-2 lock whose pins all sit on seam 0 constrains free wheel 1 only:
   free wheel 2 can stop at any offset where its seam with wheel 1 shows no equal hues, so several settings open and
   hints would call the player's open lock wrong. The solver's count rejects it, or the repair pins a place on seam 1
   that the competing setting breaks.
2. **A rotated or repainted twin.** Turning every wheel's painting and every pin by one spoke, or adding one hue step
   to every sector, gives a new fingerprint but the same puzzle. A duplicate check on fingerprints alone would accept
   the twin; the geometry key, the least over all spoke rotations and hue shifts, rejects it.
3. **A generated lock easier than the tutorial before it.** A random start may sit one turn from the target in band 4.
   The band's move range rejects it, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `GradientLocksmithCore` already holds a level catalog or compiler. It does not: R03-G06-01
has test fixtures and R03-G06-02 a solver with small test levels (checked 2026-12-05). This feature never adds a second
solver, a second judgement or a second catalog format beside R03-F07's records, uses the shared band filler and
curriculum text instead of copies, and the lifted envelope replaces, never sits beside, the private copies it comes
from.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The curriculum tests of Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy
  Spires pass with their stored resources unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumDocument.swift`: the lifted envelope, with tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumDocumentTests.swift`.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithCompiler.swift`: band shapes, the seeded
  generator, the uniqueness repair, the geometry key and the acceptance checks.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithCurriculum.swift`: the manifest, the authored
  levels and the catalog with its digest.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/Resources/GradientLocksmithCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithCompilerTests.swift` and
  `GradientLocksmithCurriculumTests.swift`.
- `Packages/ExperiencesRound03/{HarmonicHelix,RippleClockwork,PrismSymphony,HarmonicArchipelago,ColorAlchemySpires}/
  Core/*Curriculum.swift`: modify (adopt the lifted envelope).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `GradientLocksmithCore`).
- `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithProbeTests.swift`: the planning probe
  (research D6; plan amendment A3).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the five earlier games do.
- Uniqueness means one opening setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, certificate size and repair rounds per band and may narrow the
  ranges by the fallback order of clarification 2 (never widen them).
- The math foundation's "secondary glyph code" is a mark the renderer may draw beside each pin for its δ; it adds no
  rule here.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
