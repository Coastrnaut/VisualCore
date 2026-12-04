# Feature Specification: R03-G04-03 — Harmonic Archipelago: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g04-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-03 (migration ledger, game feature of experience R03-G04) · FR-R03G0403-###,
SC-R03G0403-###, T-R03G0403-###

**Input**: the archived R03-G04-03 `/speckit-specify` prompt (round3.md) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `HarmonicArchipelagoCore` in `Packages/ExperiencesRound03` and adds
  no app target, bundle identifier, scheme or store listing. The experience is premium; entitlement comes from the
  shared purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G04-01 (pass 2026-12-04): `HarmonicArchipelagoLevel` (2 … 8 islands with a fixed or adjustable oscillator of
    mode list and phase ring, 1 … 8 bridges with optional fixed modes, ordered stepping stones, storm volumes,
    clearance, drift, budget, hold 7, stored form, fingerprint), `HarmonicArchipelagoField` (exact integer judge over
    the membrane ticks 0 … 6), `HarmonicArchipelagoPlay` (tunes, sets, commit, block reasons) and
    `HarmonicArchipelagoPuzzle` (shared puzzle contract).
  - R03-G04-02 (pass 2026-12-04): `HarmonicArchipelagoSolver` (witness of fewest tunes, fewest moves, solving count
    over the whole space, contrast, work budget, refutation certificate of at most 65,536 entries), the constraint
    evaluators `bridgeHolds` and `clearanceHolds`, and `HarmonicArchipelagoReplay` (digest, tune and set actions,
    witness and certificate checks).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner`); R02-F23
  (`PuzzleValidator`); R03-G03-03's `CurriculumBandFiller` and `StoredJSONValue`; R03-G03-02's `ProductSearch`,
  `RefutationChecker` and `FingerprintChain`; VisualCoreMath (`SeededRandom`, `SeedDerivation`, `StableHash`,
  `GridPoint`, `StandingMode`, `RingTurns`).
- **Reuse (owner ruling 2026-12-03):** Harmonic Helix, Ripple Clockwork and Prism Symphony each carry the same small
  curriculum text helpers: the id slug check, the seed written as 16 lowercase hex digits, integers joined by commas
  and the catalog digest over "<id>\n" and one line per level. Harmonic Archipelago would be the fourth copy, so
  these are lifted into VisualCoreSimulation as a proposal and the three earlier games adopt them with their stored
  curricula and digests byte-identical.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels belong to R03-G04-04 (hero renderer), which renders levels of this
  curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-04

These were answered autonomously under the owner's standing delegation. The facts were checked read-only:
`HarmonicArchipelagoSolver.solve` searches the whole product of the adjustable islands' controls, reports the solving
count (`ArchipelagoWitness.solvingSettings`) and a certificate of at most 65,536 entries; the play's budget counts
tunes and sets alike (commit, undo, redo and restart are free); a bridge's walkway at membrane tick t is the sum of
standing modes A · sin(π n k / M) · cos(θ + n · Ω · t), so at drift 0 every tick has the same walkway and the phase
step enters only through cos(θ); the judgement digest is defined only for levels of at most 4,096 settings;
`CurriculumBandFiller.fill(band:perBand:authored:attempts:seed:seen:candidate:)` derives the seeds, tallies rejections,
throws `vc.curriculum.exhausted` and sorts by (order, fingerprint); and Harmonic Helix, Ripple Clockwork and Prism
Symphony each define the same `isSlug`, `hex(UInt64)` and seed parsing (16 characters, radix 16), Ripple Clockwork and
Prism Symphony the same `joined`, and all three a digest of "<id>\n" plus one line per entry. The prompt's input-model,
camera, gesture, geometry, normal and shading choices do not arise in a data-only feature; they belong to R03-G04-04
and later.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `HarmonicArchipelagoCore`
    (`HarmonicArchipelagoCurriculum.json`, schema 1, sorted keys, LF). The app decodes it, checks the schema and the
    digest, and refuses a mismatch with `r3-g04.curriculum`. A host test recompiles from the manifest, one band per
    test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: What are the band shapes? → A: (overtones are the bridges with fixed modes; every tuned (adjustable) island of a
  band has a mode list and a phase ring of the stated lengths; fixed islands have one mode and one step; bridges form a
  spanning tree of the islands, so bridges = islands − 1; tunes are the fewest-tune witness range of generated levels;
  budget = tunes + slack; 16 segments per bridge in bands 1–4 and 8 in band 5, after the probe of research D6)

  | Band | Islands | Tuned (modes, steps) | Stones/bridge | Volumes | Clearance | Overtones | Drift | Tunes | Slack |
  |---|---|---|---|---|---|---|---|---|---|
  | 1 | 2 | 1 (3, 4) | 2–3 | 0 | 0 | 0 | 0 | 1–3 | 4 |
  | 2 | 3 | 2 (3, 4) | 2–3 | 1–2 | 0 | 0 | 0 | 2–5 | 3 |
  | 3 | 4 | 2–3 (3, 4) | 2–3 | 1–3 | on | 0 | 0 | 3–7 | 3 |
  | 4 | 5 | 3 (4, 4) | 2–3 | 2–4 | on | 1–2 | 0 | 4–9 | 2 |
  | 5 | 6 | 4 (3, 4) | 2–3 | 2–4 | on | 1–2 | 8–32 | 5–11 | 2 |

  - Setting counts are at most 12, 144, 1,728, 4,096 and 20,736; bands 1–4 (80 levels) are within the judgement
    digest's 4,096 and are checked by brute force. The largest tune distances (Σ over controls of half the ring) are
    3, 6, 9, 12 and 12, so every tune range is reachable.
  - A drawn phase offset is never a multiple of 32,768 / steps, so no two phase steps of one island give the same
    cos(θ) at drift 0 (the mirror pair s and −s of an offset 0 would always tie).
  - **Rejected:** 32 segments in band 5 (the clearance check of a pair grows with segments², and band 5 has up to 10
    pairs); phase rings of 8 or 16 before device testing shows the controls are comfortable (setting counts above
    65,536 in band 5); drift before band 5 (a moving membrane is the hardest idea).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band.
  - Ideas: band 1 `oneBridge`, `tuneBack`; band 2 `sharedIsland`, `storm`; band 3 `clearance`, `practice`; band 4
    `overtone`, `practice`; band 5 `drift`, `practice`. A `practice` level repeats its band's idea with a harder
    start.
  - Idea use: `oneBridge` by every level; `tuneBack` by a witness with a −1 tune; `sharedIsland` by an island on 2 or
    more bridges; `storm` by a volume; `clearance` by a clearance above 0; `overtone` by a bridge with fixed modes;
    `drift` by a drift above 0.
  - An authored level is a fixed recipe (islands, bridges, stones, volumes, clearance, drift, target and start
    settings). Authored levels pass every check; a failing one refuses the whole compilation.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by tunes, then fingerprint. Level ids
  are `ha-001` … `ha-100`.
  - The digest is the SHA-256 hex of `"<catalog id>\n"` followed by one line per level:
    `<fingerprint> <tunes> <target mode indices joined by ",">|<target phase steps joined by ",">\n`.
  - The geometry key is the fingerprint of the level with its id set to `ha-key` and every island's start mode index
    and start step set to 0.
  - Stones are spheres centred on raised samples of the target's walkway (at drift above 0, on the mean of the 7
    ticks' positions with a radius covering all 7); a uniqueness repair (at most 3 rounds) adds a stone where the
    certificate's first competing solution's walkway is farther than twice the radius, or a volume on that solution's
    walkway clear of the target's at every tick.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: What exactly is lifted into VisualCore, and who adopts it? → A: The curriculum text helpers, game-free.
  - `CurriculumText` (VisualCoreSimulation): `isSlug(_:maxLength:)` (1 … maxLength characters of [a-z0-9-]),
    `seedHex(_:)` (16 lowercase hex digits), `seed(hex:)` (exactly 16 UTF-8 characters read in radix 16, else nil),
    `joined(_:)` (decimal integers joined by ",") and `catalogDigest(id:lines:)` (SHA-256 hex of "<id>\n" and each
    line followed by "\n").
  - Harmonic Helix, Ripple Clockwork and Prism Symphony forward their private helpers to it; their stored curricula,
    digests and every pinned test value stay byte-identical. Band filling uses the existing `CurriculumBandFiller`
    unchanged.
  - **Rejected:** a generic curriculum type with entries and resource loading (each game's entry fields and errors
    differ, and that layer would need game types); leaving the helpers copied (a fourth copy).

## Product meaning

A player of Harmonic Archipelago meets 100 levels in a fixed order. Each island drives a standing wave; a bridge of
glowing membrane between two islands takes the sum of both islands' waves, and the player tunes each adjustable
island's mode and phase until every bridge passes its stepping stones in order, misses the storm volumes and keeps
clear of the other bridges at every tick of the membrane. The first levels teach one idea at a time: one bridge from
one tuned island, tuning backwards round a ring, an island shared by two bridges, a storm to avoid, two bridges that
must not cross, a bridge with its own fixed overtones, then drifting membranes. Every level is winnable within its
move budget, has exactly one solving setting of its islands, and differs from every other level. The same catalog
appears on every device because it is compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 levels (Priority: P1)

The player opens Harmonic Archipelago and finds 100 levels in 5 bands of 20, from one bridge and one tuned island to
five bridges over six islands with storms, clearance, fixed overtones and drift. Each level is winnable within its
budget.

**Why this priority**: without a catalog there is nothing to play; the renderer, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `HarmonicArchipelagoReplay.verify` and its
   tunes are played through the public play followed by a commit, **Then** both give `solved` and the tunes are at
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

### User Story 3 - Each level is unique, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its islands' controls, proven by the
solver's refutation certificate and re-checked from the level alone; a contrasting wrong tune that the level blocks;
and a tune count within its band's range. No two levels share a fingerprint or a geometry.

**Why this priority**: an ambiguous or trivial level breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`HarmonicArchipelagoReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solving count of 1, a certificate, a contrast and tunes in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored levels written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated levels fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated levels alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and shared curriculum text (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The band
filling is the shared `CurriculumBandFiller`, and the curriculum text helpers are a shared VisualCore piece that the
three earlier round-three games also use, with their stored catalogs unchanged.

**Why this priority**: the compiler must fail closed, and a fourth copy of the same helpers would violate the reuse
ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; reload and re-digest the three earlier games' stored curricula through the shared helpers and
compare bytes and digests.

**Acceptance Scenarios**:

1. **Given** a manifest whose band counts do not sum to 100, **When** compiled, **Then** it is refused with
   `r3-g04.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** the stored curricula of Harmonic Helix, Ripple Clockwork and Prism Symphony, **When** they are decoded
   and their digests recomputed through the shared helpers, **Then** their bytes and pinned digests are unchanged.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate with more than one solving setting:** rejected as `ambiguous` (the generator may first add a stepping
  stone on the target's walkway or a storm volume clear of it that the competing solution breaks; a candidate still
  ambiguous after that is rejected).
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose tune count is outside the band's range:** rejected as `outOfBand`; one whose tunes plus the
  band's slack exceed 50: rejected as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key):** rejected as `duplicate`.
- **A candidate with no contrast:** rejected as `noContrast` (every single tune from the target still solves).
- **A candidate the level refuses or whose hidden target does not solve at every tick 0 … 6:** rejected as
  `invalidLevel` or `targetFails`; `noCandidate` when the generator finds no fitting draw; `unverified` when the
  witness does not replay.
- **Mirror settings.** A phase half a ring away flips an even mode's wave; when the stones lie on the base line both
  settings may solve. Stones are placed at raised samples of the target's walkway, and a remaining tie is cut by the
  repair or rejected as `ambiguous`.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's tune range:** allowed; authored levels are checked against tunes 1 … 50 with
  their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0403-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 gives every band 20 levels).
- **FR-R03G0403-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0403-003**: Each band MUST state its shape: island counts, adjustable islands with their mode-list lengths
  and step counts, bridges and their segment counts, shared islands, stones, storm volumes, clearance, fixed modes,
  drift, tune range and budget slack. The bands grow from one bridge over one tuned island to five bridges over four
  tuned islands, as in the table of clarification 2.
- **FR-R03G0403-004**: A generated level MUST be built from a hidden target setting: the islands, oscillators and
  bridges are drawn, the target's walkways at the ticks 0 … 6 place the stepping stones in order along each bridge,
  the storm volumes and the clearance are drawn clear of the target's walkways, and the start setting is drawn at a
  tune distance in the band's range.
- **FR-R03G0403-005**: Every catalog level MUST be accepted only when the R03-G04-02 solver returns `solved` within its
  work budget, with tunes in the band's range and at most the level's budget, a contrast, and a stored witness that
  `HarmonicArchipelagoReplay.verify` accepts.
- **FR-R03G0403-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `HarmonicArchipelagoReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public judge MUST agree on the levels small enough for a short
  test (at most 4,096 settings, the judgement digest's limit).
- **FR-R03G0403-007**: No two catalog levels MAY share a fingerprint or a geometry key (the level with its id and
  start settings normalized; clarification 4).
- **FR-R03G0403-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined in clarification 3.
- **FR-R03G0403-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0403-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, tune
  count, target settings; clarification 4), pinned in tests. The catalog is stored as a JSON resource (schema 1)
  that a host test recompiles byte for byte; the app loads only a resource whose schema and digest check.
- **FR-R03G0403-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` so the renderer can
  vary its look without changing the rules.
- **FR-R03G0403-012**: Invalid manifests and authored levels MUST be refused with a typed error (`r3-g04.curriculum`)
  naming the first bad value. Band filling MUST use the shared `CurriculumBandFiller`; the curriculum text helpers of
  clarification 5 MUST live in VisualCoreSimulation with `///` docs, API baseline and tests, and Harmonic Helix,
  Ripple Clockwork and Prism Symphony MUST adopt them with their stored curricula and digests byte-identical. The
  R03-G04-01 and R03-G04-02 code keeps its behaviour; new game code goes into new files of `HarmonicArchipelagoCore`.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), islands, adjustable islands, mode-list
  lengths, step counts, stones per bridge, volumes, clearance, fixed-mode bridges, drift, `tunes` (a range within
  1 … 30) and `slack` (0 … 10); the values are the table of clarification 2.
- **Authored level:** a fixed recipe (islands, bridges, stones, volumes, clearance, drift, target and start settings),
  an `idea` tag (`oneBridge`, `tuneBack`, `sharedIsland`, `storm`, `clearance`, `overtone`, `drift`, `practice`)
  and a `note`.
- **Catalog entry:** index, band, level, witness (target, tunes, fewest moves, solving count), contrast, idea tag
  (authored levels) and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose tunes exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key;
- a level that uses an idea before its introduction.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; measured in planning).

### Key Entities

- **Curriculum manifest:** id, seed, bands.
- **Band shape:** island counts, controls, bridges, stones, volumes, clearance, fixed modes, drift, tune range, slack,
  attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.
- **Shared curriculum text (VisualCoreSimulation):** slug check, seed hex, joined integers, catalog digest.

## Success Criteria *(mandatory)*

- **SC-R03G0403-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0403-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with the public judge agree on every level of at most
  4,096 settings.
- **SC-R03G0403-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels.
- **SC-R03G0403-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0403-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0403-006**: Within each band the generated levels' tune counts never decrease, and the band median of tunes
  rises strictly from band 1 to band 5.
- **SC-R03G0403-007**: At least 6 invalid inputs are refused with `r3-g04.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0403-008**: The host and simulator tests pass; the CI job runs them; the three earlier games' stored
  curricula and digests are byte-identical through the shared helpers; the API baseline changes only by the shared
  curriculum text; the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `HarmonicArchipelagoReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G04-04 renders levels; later features show the catalog, teaching notes
  and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 1,000,000 per candidate; certificates
  at most 65,536 entries; levels within the ranges of R03-G04-01 (2 … 8 islands, modes 1 … 8, steps 1, 4, 8 or 16,
  1 … 8 bridges, 0 … 24 stones, 0 … 16 volumes, drift 0 … 512, budget 1 … 50).

## Counterexamples (real cases the compiler must catch)

1. **A level with two solving settings.** An island whose even mode is tuned half a ring of phase away flips its
   wave; if every stone sits where both the wave and its mirror pass (near the base line), both settings solve. Hints
   would point at one and call the other wrong. The certificate's count of 2 rejects it, or an added stone on a
   raised sample of the target's walkway cuts the mirror.
2. **A bridge that only holds at tick 0.** With drift above 0 the membrane moves between ticks; a storm volume clear
   of the target's walkway at tick 0 may touch it at tick 4. A generator that checked only tick 0 would store an
   unwinnable level; judging the target over all 7 ticks rejects it as `targetFails`.
3. **A generated level easier than the tutorial before it.** A random start may sit one tune from the target in
   band 4. The band's tune range rejects it, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `HarmonicArchipelagoCore` already holds a level catalog or compiler. It does not:
R03-G04-01 has test fixtures and R03-G04-02 a solver with small test levels. This feature never adds a second solver,
a second judge or a second catalog format beside R03-F07's records, uses the shared band filler instead of a fourth
copy of its loop, and the shared curriculum text replaces, never sits beside, the helpers it is lifted from.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The curriculum tests of Harmonic Helix, Ripple Clockwork and Prism Symphony pass with their stored resources
  unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumText.swift` and its tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoCompiler.swift`: band shapes, the seeded
  generator, the uniqueness repair and the acceptance checks.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoCurriculum.swift`: the manifest, the
  authored levels and the catalog with its digest.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/Resources/HarmonicArchipelagoCurriculum.json`: the stored
  catalog.
- `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoCompilerTests.swift` and
  `HarmonicArchipelagoCurriculumTests.swift`.
- `Packages/ExperiencesRound03/{HarmonicHelix,RippleClockwork,PrismSymphony}/Core/*Curriculum.swift`: modify (adopt
  the shared curriculum text).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `HarmonicArchipelagoCore`).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the three earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest tunes): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- The math foundation's frequency ratios are the islands' integer mode numbers and its phases the quantized phase
  steps of R03-G04-01; the solver's bounded enumeration is R03-G04-02's.
