# Feature Specification: R03-G03-03 — Prism Symphony: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g03-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G03-03 (migration ledger, game feature of experience R03-G03) · FR-R03G0303-###,
SC-R03G0303-###, T-R03G0303-###

**Input**: the archived R03-G03-03 `/speckit-specify` prompt (round3.md, line 3462) with the canonical overrides of
the invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and
96- or 100-level complete catalog." Math foundation: "discrete hue index h in Z_12; edge transfer h_next=(h+δ) mod 12;
secondary glyph code." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PrismSymphonyCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, scheme or store listing. The experience is premium; entitlement comes from the shared
  purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G03-01 (pass 2026-12-03): `PrismSymphonyLevel` (prisms with allowed transfers, three voices, chord junctions,
    listed and implied neighbour pairs, budget, stored form, fingerprint), `PrismSymphonyField` (exact judge),
    `PrismSymphonyPlay` (turns, sets, block reasons), `PrismSymphonyPuzzle` (shared puzzle contract).
  - R03-G03-02 (pass 2026-12-03): `PrismSymphonySolver` (witness of fewest turns, fewest sets, solving count over the
    whole space, contrast, work budget, refutation certificate) and `PrismSymphonyReplay` (digest, actions, witness and
    certificate checks).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner`); R02-F23
  (`PuzzleValidator`); R03-G03-02's `ProductSearch`, `RefutationChecker` and `FingerprintChain`; VisualCoreMath
  (`SeededRandom`, `SeedDerivation`, `StableHash`, `HueStep`, `ChordKind`).
- **Reuse (owner ruling 2026-12-03):** Harmonic Helix and Ripple Clockwork each wrote their own band-filling loop
  (derived seeds per level and attempt, a rejection tally, an exhausted-band refusal, ordering by moves then
  fingerprint, duplicate keys). Prism Symphony would be the third copy, so the game-free part is lifted into
  VisualCoreSimulation as a proposal and Ripple Clockwork adopts it with its stored curriculum byte-identical.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels belong to R03-G03-04 (hero renderer), which renders levels of this
  curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation. The facts were checked read-only:
`PrismSymphonySolver.solve` searches the whole product of the adjustable prisms' indices and reports the total solving
count (`PrismWitness.solvingSettings`) with a certificate whose entries tile the space, so a level of at most 65,536
settings always has a certificate; `SeedDerivation.derive(_:index:)` and `LevelVarietyPlanner` exist in
VisualCoreSimulation; Ripple Clockwork's compiler fills each band with seeds `derive(seed, index)` per level and
`derive(levelSeed, attempt)` per attempt, tallies rejection reasons, throws `exhausted` with the band, level and
counts, and sorts the generated levels by moves, then fingerprint. The prompt's input-model, camera, gesture,
geometry, normal and shading choices do not arise in a data-only feature; they belong to R03-G03-04 and later.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `PrismSymphonyCore`
    (`PrismSymphonyCurriculum.json`, schema 1, sorted keys, LF). The app decodes it, checks the schema and the digest,
    and refuses a mismatch with `r3-g03.curriculum`. A host test recompiles from the manifest, one band per test case,
    and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: What are the band shapes? → A: (turns are the fewest-turn witness range of generated levels; budget = turns +
  slack; every adjustable prism of a band has a list of the stated length)

  | Band | Adjustable (list) | Fixed | Shared | Junctions | Chord kinds | Fixed roots | Listed pairs | Turns | Slack |
  |---|---|---|---|---|---|---|---|---|---|
  | 1 | 2 (4) | 0–1 | 0 | 1 | major, minor | 0 | 0 | 2–4 | 4 |
  | 2 | 3 (5) | 0–2 | 0–1 | 2 | + diminished | 0 | 0 | 3–6 | 3 |
  | 3 | 4 (5) | 1–2 | 1 | 2–3 | as band 2 | 0 | 0–2 | 4–8 | 3 |
  | 4 | 5 (5) | 1–3 | 1–2 | 3 | + suspended | 1 | 1–3 | 5–10 | 2 |
  | 5 | 6 (5) | 2–3 | 1–2 | 3–4 | + augmented, quartal | 1–2 | 2–4 | 6–12 | 2 |

  - Setting counts are at most 16, 125, 625, 3,125 and 15,625, all within the 65,536 certificate limit, and the
    largest fewest-turn distances are 4, 6, 8, 10 and 12, so every turn range is reachable. Bands 1–4 (80 levels) have
    at most 4,096 settings and are checked by brute force.
  - **Rejected:** lists of 7 or more in band 5 (setting counts above the certificate limit); a fixed root before band
    4 (roots are taught with the suspended chord, whose root is ambiguous otherwise).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band.
  - Ideas: band 1 `oneChord`, `turnBack`; band 2 `twoChords`, `sharedPrism`; band 3 `neighbours`, `practice`; band 4
    `fixedRoot`, `practice`; band 5 `newChords`, `practice`. A `practice` level repeats its band's idea with a harder
    start.
  - Idea use: `oneChord` by every level; `turnBack` by a witness with a −1 turn; `twoChords` by 2 or more junctions
    or a diminished junction; `sharedPrism` by a prism on 2 or more voices; `neighbours` by a listed pair; `fixedRoot`
    by a junction with a root or a suspended junction; `newChords` by the augmented or quartal kind.
  - An authored level is a fixed recipe (prisms, voices, junctions, pairs, target and start settings). Authored levels
    pass every check; a failing one refuses the whole compilation.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by turns, then fingerprint. Level ids
  are `ps-001` … `ps-100`.
  - The digest is the SHA-256 hex of `"<catalog id>\n"` followed by one line per level:
    `<fingerprint> <turns> <target indices joined by ",">\n`.
  - The geometry key is the fingerprint of the level with its id set to `ps-key` and every prism's start index set
    to 0.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: What exactly is lifted into VisualCore, and who adopts it? → A: The band-filling loop, game-free.
  - `CurriculumBandFiller` (VisualCoreSimulation) takes the band index, levels per band, authored count, attempts and
    manifest seed and a candidate closure (a seeded random source and the keys seen so far → an accepted candidate
    with its sort value, fingerprint and key, or a rejection reason). It derives the seeds exactly as Ripple Clockwork
    does, tallies rejections, throws `vc.curriculum.exhausted` with band, level and counts, records keys and
    fingerprints, and returns the generated candidates sorted by (sort value, fingerprint).
  - Ripple Clockwork adopts it; its stored curriculum, digest and every pinned test value stay byte-identical. Harmonic
    Helix keeps its own loop (its generation predates the shared seeds and differs in shape); adopting it is out of
    scope.
  - **Rejected:** a generic compiler that also owns authored levels and final entries (each game's entry and resource
    formats differ, and that layer would need game types).

## Product meaning

A player of Prism Symphony meets 100 levels in a fixed order. Three voices of light carry hues around a 12-step
colour wheel; each glass prism they pass shifts their hue by its transfer, and a chord junction sounds only when the
three hues form its chord. The first levels teach one idea at a time: one chord from two prisms, turning a prism
backwards round its list, two chords in a row, a prism shared by two voices, neighbours that must differ, a chord at a
fixed root, then the rarer chord kinds. Every level is winnable within its move budget, has exactly one solving
setting of its prisms, and differs from every other level. The same catalog appears on every device because it is
compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 levels (Priority: P1)

The player opens Prism Symphony and finds 100 levels in 5 bands of 20, from two adjustable prisms and one chord to
six adjustable prisms, shared prisms, neighbour pairs and several chords. Each level is winnable within its budget.

**Why this priority**: without a catalog there is nothing to play; the renderer, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `PrismSymphonyReplay.verify` and its turns
   are played through the public play, **Then** both give `solved` and the turns are at most the level's budget.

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

Every catalog level has exactly one solving setting in the whole space of its prisms, proven by the solver's
refutation certificate and re-checked from the level alone; a contrasting wrong turn that the level blocks; and a turn
count within its band's range. No two levels share a fingerprint or a geometry.

**Why this priority**: an ambiguous or trivial level breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`PrismSymphonyReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solving count of 1, a certificate, a contrast and turns in the band's range.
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

### User Story 5 - Refusals, reports and a shared band filler (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The band
filling itself is a shared VisualCore piece that Ripple Clockwork also uses, with its stored catalog unchanged.

**Why this priority**: the compiler must fail closed, and a third copy of the same loop would violate the reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; recompile Ripple Clockwork's curriculum through the shared filler and compare bytes.

**Acceptance Scenarios**:

1. **Given** a manifest whose band counts do not sum to 100, **When** compiled, **Then** it is refused with
   `r3-g03.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** Ripple Clockwork's manifest, **When** compiled through the shared filler, **Then** its stored curriculum
   and pinned digest are unchanged.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate with more than one solving setting:** rejected as `ambiguous` (the generator may first add listed
  neighbour pairs or fix a junction's root to cut extra solutions; a candidate still ambiguous after that is rejected).
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose turn count is outside the band's range:** rejected as `outOfBand`; one whose turns plus the
  band's slack exceed 50: rejected as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key):** rejected as `duplicate`.
- **A candidate with no contrast:** rejected as `noContrast` (every single turn from the target still solves).
- **A candidate the level refuses or whose hidden target does not solve:** rejected as `invalidLevel` or
  `targetFails`; `noCandidate` when the generator finds no fitting draw; `unverified` when the witness does not replay.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's turn range:** allowed; authored levels are checked against turns 1 … 50 with
  their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0303-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 gives every band 20 levels).
- **FR-R03G0303-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0303-003**: Each band MUST state its shape: adjustable and fixed prism counts, allowed-list lengths,
  shared prisms, junction count and chord kinds, fixed roots, listed neighbour pairs, turn range and budget slack. The
  bands grow from one chord over two prisms to several chords over six, as in the table of clarification 2.
- **FR-R03G0303-004**: A generated level MUST be built from a hidden target setting: the voices' paths and transfers
  are drawn, the target's hues define the chords that the junctions require (kind and, where the band asks, root), and
  the start setting is drawn at a turn distance in the band's range.
- **FR-R03G0303-005**: Every catalog level MUST be accepted only when the R03-G03-02 solver returns `solved` within its
  work budget, with turns in the band's range and at most the level's budget, a contrast, and a stored witness that
  `PrismSymphonyReplay.verify` accepts.
- **FR-R03G0303-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `PrismSymphonyReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public judge MUST agree on the levels small enough for a short
  test.
- **FR-R03G0303-007**: No two catalog levels MAY share a fingerprint or a geometry key (the level without its id and
  start settings).
- **FR-R03G0303-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined in clarification 3.
- **FR-R03G0303-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0303-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, turn
  count, target indices; clarification 4), pinned in tests. The catalog is stored as a JSON resource (schema 1)
  that a host test recompiles byte for byte; the app loads only a resource whose schema and digest check.
- **FR-R03G0303-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` so the renderer can
  vary its look without changing the rules.
- **FR-R03G0303-012**: Invalid manifests and authored levels MUST be refused with a typed error (`r3-g03.curriculum`)
  naming the first bad value. The game-free band filling of clarification 5 (per-level and per-attempt seeds,
  rejection tally, exhausted refusal, ordering, duplicate keys) MUST live in VisualCoreSimulation with `///` docs,
  API baseline and tests, and Ripple Clockwork MUST adopt it with its stored curriculum and digest byte-identical. The
  R03-G03-01 and R03-G03-02 code keeps its behaviour; new game code goes into new files of `PrismSymphonyCore`.

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), adjustable prisms, fixed prisms,
  allowed-list lengths, shared prisms, junctions and their chord kinds, fixed-root count, listed pairs, `turns` (a
  range within 1 … 30) and `slack` (0 … 10); the values are the table of clarification 2.
- **Authored level:** a fixed recipe (prisms, voices, junctions with kinds and roots, listed pairs, target and start
  settings), an `idea` tag (`oneChord`, `turnBack`, `twoChords`, `sharedPrism`, `neighbours`, `fixedRoot`,
  `newChords`, `practice`) and a `note`.
- **Catalog entry:** index, band, level, witness (target, turns, solving count), contrast, idea tag (authored levels)
  and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose turns exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key;
- a level that uses an idea before its introduction.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; measured in planning).

### Key Entities

- **Curriculum manifest:** id, seed, bands.
- **Band shape:** prism counts, list lengths, shared prisms, junctions, chord kinds, roots, pairs, turn range, slack,
  attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.
- **Shared band filler (VisualCoreSimulation):** seeds, attempt loop, rejection tally, ordering, duplicate keys.

## Success Criteria *(mandatory)*

- **SC-R03G0303-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0303-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with the public judge agree on every level of at most 4,096
  settings (bands 1–4, 80 levels).
- **SC-R03G0303-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels.
- **SC-R03G0303-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0303-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0303-006**: Within each band the generated levels' turn counts never decrease, and the band median of turns
  rises strictly from band 1 to band 5.
- **SC-R03G0303-007**: At least 6 invalid inputs are refused with `r3-g03.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0303-008**: The host and simulator tests pass; the CI job runs them; Ripple Clockwork's stored curriculum
  and digest are byte-identical through the shared filler; the API baseline changes only by the shared filler and
  the shared stored JSON value (plan §Analysis amendments); the
  reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `PrismSymphonyReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G03-04 renders levels; later features show the catalog, teaching notes
  and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 1,000,000 per candidate; certificates
  at most 65,536 entries; levels within the ranges of R03-G03-01 (1 … 24 prisms, lists 1 … 11, paths 1 … 12,
  1 … 6 junctions, 0 … 32 listed pairs, budget 1 … 50).

## Counterexamples (real cases the compiler must catch)

1. **A level with two solving settings.** Two prisms on one voice with transfers that can trade (3 then 5, or 5 then
   3) give the same hue at the next junction, so both orders sound the chord. Hints would point at one setting and
   call the other wrong. The certificate's count of 2 rejects it, or a neighbour pair added between the two positions
   cuts one.
2. **A chord that only sounds by accident.** A junction drawn with any root may sound at a root the band has not taught
   (a suspended set read as a quartal one). Deriving the junction's kind from the target's hues and checking the
   band's taught kinds catches it.
3. **A generated level easier than the tutorial before it.** A random start may sit one turn from the target in band 4.
   The band's turn range rejects it, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `PrismSymphonyCore` already holds a level catalog or compiler. It does not: R03-G03-01 has
test fixtures and R03-G03-02 a solver. This feature never adds a second solver, a second judge or a second catalog
format beside R03-F07's records, and the shared band filler replaces, never sits beside, the loop it is lifted from.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- Ripple Clockwork's curriculum tests pass with its stored resource unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandFiller.swift` and its tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyCompiler.swift`: band shapes, the seeded generator and
  the acceptance checks.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyCurriculum.swift`: the manifest, the authored levels
  and the catalog with its digest.
- `Packages/ExperiencesRound03/PrismSymphony/Core/Resources/PrismSymphonyCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyCompilerTests.swift` and
  `PrismSymphonyCurriculumTests.swift`.
- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkCompiler.swift`: modify (adopt the shared filler).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `PrismSymphonyCore`).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as Ripple Clockwork does.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
- Harmonic Helix keeps its own loop unless planning shows it fits the shared filler unchanged; adopting it is not
  required by this feature.
